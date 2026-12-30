"""Master the supplied stereo soundtrack and render its IEM binaural counterparts.

Python 3.12 with numpy, scipy, soundfile, pyloudnorm, pedalboard, dawdreamer
and imageio-ffmpeg. IEM_VST must point to IEM Suite 1.16 VST2 plugins.
Original MP4 audio is decoded into float PCM, preserving AAC overshoots.
Outputs are staged in dist/hudba-master; --install copies verified game and web assets.
"""
import argparse
from concurrent.futures import ProcessPoolExecutor, as_completed
import json
import shutil
import subprocess
from pathlib import Path

import imageio_ffmpeg
import numpy as np
import pedalboard as pb
import pyloudnorm as pyln
import soundfile as sf
from scipy import signal

import spatial_audio as spatial

ROOT = Path(__file__).resolve().parents[2]
RATE = 44100
TARGET = -14.8
CEILING = -1.7
FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
METER = pyln.Meter(RATE, filter_class='DeMan')
# Name, original video, existing full-mix/loop points (first, quiet tail, end),
# subtle source-specific EQ: low shelf at 90 Hz, presence at 2.4 kHz, air at 7.5 kHz.
TRACKS = {
    'menu': ('menu', (0.05, 170.35, 174.2), (-0.65, 0.35, 0.45)),
    'reef': ('utes', (0.05, 120.4, 121.95), (-0.55, 0.45, 0.45)),
    'garden': ('sasanky', (0.05, 120.1, 121.5), (-0.35, 0.55, 0.65)),
    'wreck': ('vrakoviste', (0.1, 165.85, 171.85), (-0.60, 0.35, 0.40)),
    'vents': ('sopouchy', (0.05, 163.2, 167.55), (-0.65, 0.40, 0.45)),
    'boss': ('boss', (0.05, 156.1, 157.8), (-0.45, 0.20, 0.25)),
    'fight': ('pod-soubojem', None, (-0.55, 0.35, 0.40)),
    'iron-tides': ('iron_tides', (0.05, 162.68, 167.2), (-0.45, 0.30, 0.35)),
}
GAME = {'iron-tides': 'mud'}      # the seabed a song belongs to, when it is called otherwise
BANDS = [25, 50, 100, 150, 300, 600, 1200, 2500, 4000, 6000, 8000, 11000, 15000, 19500]


def ffmpeg(args, data=None):
    return subprocess.run([FFMPEG, '-hide_banner', '-v', 'error', '-y', *args], input=data,
                          stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=True).stdout


def decode(path):
    data = ffmpeg(['-i', str(path), '-map', '0:a:0', '-vn', '-ar', str(RATE), '-ac', '2', '-f', 'f32le', '-'])
    return np.frombuffer(data, dtype='<f4').reshape(-1, 2).copy()


def raw_args():
    return ['-f', 'f32le', '-ar', str(RATE), '-ac', '2', '-i', '-']


def loudness(x):
    return float(METER.integrated_loudness(x))


def true_peak(x):
    # Four-times reconstruction, with overlapping blocks to avoid boundary artifacts.
    maximum = 0.0
    for start in range(0, len(x), 524288):
        left = max(0, start - 64)
        right = min(len(x), start + 524288 + 64)
        signal_up = signal.resample_poly(x[left:right], 4, 1, axis=0, window=('kaiser', 8.6))
        maximum = max(maximum, float(np.max(np.abs(signal_up))))
    return 20 * np.log10(max(maximum, 1e-12))


def gain(db):
    return 10 ** (db / 20)


def equalize(x, settings):
    # Subsonic cleanup and broad, linked stereo EQ, no aggressive multiband processing.
    x = signal.sosfilt(signal.butter(2, 18, 'highpass', fs=RATE, output='sos'), x, axis=0).astype(np.float32)
    bass, presence, air = settings
    board = pb.Pedalboard([
        pb.LowShelfFilter(cutoff_frequency_hz=90, gain_db=bass, q=0.707),
        pb.PeakFilter(cutoff_frequency_hz=2400, gain_db=presence, q=0.75),
        pb.HighShelfFilter(cutoff_frequency_hz=7500, gain_db=air, q=0.707),
    ])
    return board(x.T.copy(), RATE).T.copy()


def limit(x, ceiling):
    peak = true_peak(x)
    if peak <= ceiling: return x, 0.0
    # Stereo-linked lookahead at 4x rate; gain compensation disabled, no clipping.
    filters = (f'aresample={RATE * 4},alimiter=limit={gain(ceiling):.9f}:attack=5:release=100:'
               f'level=0:latency=1,aresample={RATE}')
    data = ffmpeg([*raw_args(), '-af', filters, '-f', 'f32le', '-'], x.astype('<f4').tobytes())
    y = np.frombuffer(data, dtype='<f4').reshape(-1, 2).copy()
    if y.shape != x.shape:
        raise ValueError(f'Limiter changed duration: {x.shape} -> {y.shape}')
    actual = true_peak(y)
    if actual > ceiling: y *= gain(ceiling - actual)
    return y, max(0.0, peak - ceiling)


def normalize(x, target=TARGET, ceiling=CEILING):
    initial = loudness(x)
    adjustment = target - initial
    for _ in range(3):
        y, reduction = limit(x * gain(adjustment), ceiling)
        measured = loudness(y)
        difference = target - measured
        if abs(difference) < 0.08: break
        adjustment += difference
    return y, {'gain_db': round(adjustment, 3), 'peak_control_db': round(reduction, 3)}


def loop(x, points):
    first, quiet, end = [round(t * RATE) for t in points]
    result = x[:end].copy()
    count = end - quiet
    result[-RATE // 2:] *= np.linspace(1, 0, RATE // 2, dtype=np.float32)[:, None]
    beginning = x[first:first + count].copy()
    beginning[:220] *= np.linspace(0, 1, 220, dtype=np.float32)[:, None]
    result[quiet:] += beginning
    return result


def binaural(x, irs):
    # Reuse the game's actual IEM virtual speakers, room and common tonal correction.
    y = spatial.spatialize(x, irs).astype(np.float32)
    level = loudness(y) - loudness(x)
    if np.max(np.abs(band_values(y) - band_values(x) - level)) > 0.6:
        y = spatial.tonal_match(x, y, max_db=1.5).astype(np.float32)
    return y


def band_values(x):
    freq, power = signal.welch(x, RATE, nperseg=8192, axis=0)
    power = power.sum(axis=1)
    return np.array([10 * np.log10(max(power[(freq >= a) & (freq < b)].sum(), 1e-20))
                     for a, b in zip(BANDS, BANDS[1:])])


def stats(x):
    rms = np.sqrt(np.mean(x ** 2))
    peak = true_peak(x)
    return {'frames': len(x), 'lufs': round(loudness(x), 3), 'dbtp': round(peak, 3),
            'crest_db': round(peak - 20 * np.log10(rms), 3),
            'lr_correlation': round(float(np.corrcoef(x[::16].T)[0, 1]), 4),
            'sample_peak_dbfs': round(float(20 * np.log10(np.max(np.abs(x)))), 3)}


def compare(stereo, phones):
    delta = loudness(phones) - loudness(stereo)
    bands = band_values(phones) - band_values(stereo) - delta
    return {'lufs_difference': round(delta, 3), 'relative_band_db': np.round(bands, 2).tolist(),
            'max_band_error_db': round(float(np.max(np.abs(bands))), 3)}


def encode_vorbis(x, dest):
    ffmpeg([*raw_args(), '-c:a', 'libvorbis', '-q:a', '8', str(dest)], x.astype('<f4').tobytes())
    return decode(dest)


def encode_web(x, dest, existing, number, cover):
    args = raw_args()
    if existing.exists():
        args += ['-i', str(existing), '-map', '0:a:0', '-map', '1:v:0?', '-map_metadata', '1',
                 '-c:v', 'copy']
    else:
        args += ['-i', str(cover), '-map', '0:a:0', '-map', '1:v:0', '-c:v', 'mjpeg',
                 '-metadata', 'title=Iron Tides of the Deep', '-metadata', 'artist=Clawsh of the Seaborgs',
                 '-metadata', 'album_artist=Clawsh of the Seaborgs',
                 '-metadata', 'album=Clawsh of the Seaborgs: Soundtrack',
                 '-metadata', 'genre=Soundtrack', '-metadata', 'date=2026']
    args += ['-c:a', 'aac', '-b:a', '256k', '-disposition:v:0', 'attached_pic',
             '-metadata', f'track={number}/8', '-movflags', '+faststart', str(dest)]
    ffmpeg(args, x.astype('<f4').tobytes())
    return decode(dest)


def checked_export(x, encode):
    # Codec reconstruction can introduce new overshoots. Check the actual decoded product.
    for _ in range(3):
        decoded = encode(x)
        excess = true_peak(decoded) - (-1.0)
        if excess <= 0.01: return decoded
        x = x * gain(-excess - 0.12)
    raise ValueError('Codec output exceeds -1 dBTP')


def process_song(name, item, number, output, source_dir, bonus, irs):
    original_name, points, eq = item
    source = bonus if name == 'iron-tides' else source_dir / (original_name + '.mp4')
    original = decode(source)
    stereo, stereo_gain = normalize(equalize(original, eq))
    phones, phones_gain = normalize(binaural(stereo, irs))
    assert stereo.shape == phones.shape == original.shape
    result = {'source': str(source), 'source_stats': stats(original), 'eq_db': eq,
              'stereo': stats(stereo), 'iem': stats(phones), 'master_gain': stereo_gain,
              'iem_gain': phones_gain, 'comparison': compare(stereo, phones)}
    sf.write(output / 'stereo' / (name + '.flac'), stereo, RATE, subtype='PCM_24')
    sf.write(output / 'iem' / (name + '.flac'), phones, RATE, subtype='PCM_24')
    if points:
        s, _ = normalize(loop(stereo, points))
        h, _ = normalize(loop(phones, points))
        s_dec = checked_export(s, lambda x: encode_vorbis(x, output / 'game' / f'music_{GAME.get(name, name)}.ogg'))
        h_dec = checked_export(h, lambda x: encode_vorbis(x, output / 'game' / f'phones_music_{GAME.get(name, name)}.ogg'))
        assert s_dec.shape == h_dec.shape == s.shape
        result['game_stereo'] = stats(s_dec)
        result['game_iem'] = stats(h_dec)
        result['game_comparison'] = compare(s_dec, h_dec)
        offset = round((points[0] + points[2] - points[1]) * RATE)
        result['loop_offset_seconds'] = offset / RATE
        result['loop_jump'] = [round(float(np.max(np.abs(x[-1] - x[offset]))), 6) for x in (s_dec, h_dec)]
    else:
        # Bonus versions ready for future use; these are not automatically looped in-game.
        for prefix, x in [('music_', stereo), ('phones_music_', phones)]:
            checked_export(x, lambda y: encode_vorbis(y, output / 'bonus' / (prefix + name.replace('-', '_') + '.ogg')))
    existing = ROOT / 'docs/web/hudba' / (name + '.m4a')
    cover = output / 'iron-tides.jpg'
    if name == 'iron-tides': ffmpeg(['-ss', '2', '-i', str(source), '-frames:v', '1', '-vf', 'scale=800:800', '-q:v', '3', str(cover)])
    web = checked_export(stereo, lambda x: encode_web(x, output / 'web' / (name + '.m4a'), existing, number, cover))
    result['web'] = stats(web)
    print(name, 'source', result['source_stats'], 'stereo', result['stereo'], 'IEM', result['iem'],
          'band match', result['comparison'], 'game', result.get('game_comparison'), flush=True)
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--source', type=Path, default=ROOT / 'dist/ukazky/hudba-clawsh')
    parser.add_argument('--bonus', type=Path, default=ROOT / 'dist/ukazky/minimal/iron_tides.mp4')
    parser.add_argument('--output', type=Path, default=ROOT / 'dist/hudba-master')
    parser.add_argument('--only', nargs='*', choices=TRACKS)
    parser.add_argument('--install', action='store_true')
    parser.add_argument('--install-only', action='store_true')
    parser.add_argument('--jobs', type=int, default=1)
    args = parser.parse_args()
    output = args.output.resolve()
    for folder in ('stereo', 'iem', 'web', 'game', 'bonus'): (output / folder).mkdir(parents=True, exist_ok=True)
    report_file = output / 'measurements.json'
    report = json.loads(report_file.read_text()) if report_file.exists() else {}
    if not args.install_only:
        irs = spatial.scene()
        selected = [(name, item, number, output, args.source, args.bonus, irs)
                    for number, (name, item) in enumerate(TRACKS.items(), 1)
                    if not args.only or name in args.only]
        if args.jobs == 1:
            for call in selected:
                report[call[0]] = process_song(*call)
                report_file.write_text(json.dumps(report, indent=2, ensure_ascii=False) + '\n')
        else:
            with ProcessPoolExecutor(max_workers=args.jobs) as pool:
                jobs = {pool.submit(process_song, *call): call[0] for call in selected}
                for job in as_completed(jobs):
                    report[jobs[job]] = job.result()
                    report_file.write_text(json.dumps(report, indent=2, ensure_ascii=False) + '\n')
    if args.install or args.install_only:
        if set(report) != set(TRACKS): raise ValueError('Master all tracks before installing')
        for name, result in report.items():
            for version in ('stereo', 'iem', 'web', 'game_stereo', 'game_iem'):
                if version in result and result[version]['dbtp'] > -0.99: raise ValueError(f'{name} {version} peak')
            for version in ('comparison', 'game_comparison'):
                if version in result and (abs(result[version]['lufs_difference']) > 0.6 or result[version]['max_band_error_db'] > 1.5):
                    raise ValueError(f'{name} {version} does not match: {result[version]}')
        for path in (output / 'game').glob('*.ogg'): shutil.copy2(path, ROOT / 'game/assets/audio' / path.name)
        for path in (output / 'web').glob('*.m4a'): shutil.copy2(path, ROOT / 'docs/web/hudba' / path.name)
        shutil.copy2(output / 'iron-tides.jpg', ROOT / 'docs/web/iron-tides.jpg')


if __name__ == '__main__':
    main()
