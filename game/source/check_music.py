"""Independent FFmpeg BS.1770 / true-peak check of mastered FLAC, game Vorbis and web AAC.
Also compares envelopes, mono compatibility, octave-band balance and exact loop lengths.
Run after master_music.py, before installing the staged files.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re
import subprocess

import imageio_ffmpeg
import numpy as np
import soundfile as sf
from scipy import signal

ROOT = Path(__file__).resolve().parents[2]
FFMPEG = imageio_ffmpeg.get_ffmpeg_exe()
RATE = 44100


def measure(path):
    p = subprocess.run([FFMPEG, '-hide_banner', '-nostats', '-i', str(path), '-map', '0:a:0',
                        '-af', 'loudnorm=I=-14.8:TP=-1.5:LRA=14:print_format=json', '-vn', '-f', 'null', '-'],
                       capture_output=True, text=True, check=True)
    values = json.loads(re.findall(r'\{[^{}]+\}', p.stderr)[-1])
    return {key: float(values['input_' + key]) for key in ('i', 'tp', 'lra', 'thresh')}


def read(path):
    x, rate = sf.read(path, dtype='float32')
    assert rate == RATE and x.ndim == 2 and x.shape[1] == 2
    return x


def db(value): return 10 * np.log10(np.maximum(value, 1e-20))


def envelope(x):
    size = int(RATE * 0.4)
    return np.mean(x[:len(x) // size * size].reshape(-1, size, 2) ** 2, axis=(1, 2))


def octave_bands(x):
    f, p = signal.welch(x, RATE, nperseg=16384, axis=0)
    centers = 1000 * 2 ** (np.arange(-16, 13) / 3)
    power = p.sum(axis=1)
    return centers, np.array([power[(f >= c * 2 ** (-1 / 6)) & (f < c * 2 ** (1 / 6))].sum() for c in centers])


def hum_metrics(x):
    """Persistent narrow peaks around common mains frequencies, DC and sub-bass energy."""
    f, _, power = signal.spectrogram(x, RATE, nperseg=RATE, noverlap=RATE // 2, axis=0, mode='psd')
    power = power.sum(axis=1)
    average = power.mean(axis=-1)
    total = average[(f >= 18) & (f < 19500)].sum()
    sub = db(average[(f >= 18) & (f < 40)].sum() / total)
    mains = {}
    for hz in (50, 60, 100, 120, 150):
        k = int(np.argmin(abs(f - hz)))
        local = np.median(power[np.r_[k - 6:k - 2, k + 3:k + 7]], axis=0)
        contrast = db(power[k] / np.maximum(local, 1e-20))
        mains[str(hz)] = {'median_contrast_db': round(float(np.median(contrast)), 2),
                          'fraction_above_12db': round(float((contrast > 12).mean()), 4)}
    return {'dc_max': float(np.max(np.abs(x.mean(axis=0)))), 'sub_18_40_relative_db': round(float(sub), 2),
            'mains': mains}


def compare(stereo, iem):
    assert stereo.shape == iem.shape
    a, b = envelope(stereo), envelope(iem)
    active = a > np.max(a) * 1e-4
    delta = db(b[active]) - db(a[active])
    delta -= np.median(delta)
    centers, a = octave_bands(stereo)
    _, b = octave_bands(iem)
    # Separate meaningful bands from the extremely quiet AAC noise floor.
    important = (centers >= 28) & (centers <= 16000) & (a > a.max() * 1e-4)
    offsets = db(b) - db(a)
    offsets -= np.median(offsets[important])
    mono = [float(db(np.mean(x.mean(axis=1) ** 2) / np.mean(x ** 2))) for x in (stereo, iem)]
    return {'envelope_p95_db': round(float(np.percentile(abs(delta), 95)), 3),
            'envelope_correlation': round(float(np.corrcoef(db(envelope(stereo)[active]), db(envelope(iem)[active]))[0, 1]), 5),
            'audible_third_octave_max_db': round(float(np.max(abs(offsets[important]))), 3),
            'third_octave_centers_hz': np.round(centers, 2).tolist(),
            'third_octave_relative_db': np.round(offsets, 3).tolist(),
            'mono_fold_db': [round(v, 3) for v in mono]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path, default=ROOT / 'dist/hudba-master')
    args = parser.parse_args()
    root = args.output
    report = json.loads((root / 'measurements.json').read_text())
    paths = sorted(p for folder in ('stereo', 'iem', 'web', 'game', 'bonus') for p in (root / folder).iterdir() if p.suffix in ('.flac', '.m4a', '.ogg'))
    print(f'Independent FFmpeg analysis: {len(paths)} files', flush=True)
    meters = {}
    with ThreadPoolExecutor(max_workers=4) as pool:
        for path, values in zip(paths, pool.map(measure, paths)):
            name = str(path.relative_to(root))
            meters[name] = values
            print(f'{name:40} {values["i"]:6.2f} LUFS {values["tp"]:6.2f} dBTP LRA {values["lra"]:4.1f}', flush=True)
    pairs = {}
    for name, result in report.items():
        x, y = read(root / 'stereo' / (name + '.flac')), read(root / 'iem' / (name + '.flac'))
        pairs[name] = compare(x, y)
        pairs[name]['hum'] = {'stereo': hum_metrics(x), 'iem': hum_metrics(y)}
        if 'game_stereo' in result:
            x, y = read(root / 'game' / f'music_{name}.ogg'), read(root / 'game' / f'phones_music_{name}.ogg')
            assert len(x) == result['game_stereo']['frames']
            pairs[name]['game'] = compare(x, y)
            offset = round(result['loop_offset_seconds'] * RATE)
            pairs[name]['loop_jump_dbfs'] = [round(float(20 * np.log10(max(np.max(abs(a[-1] - a[offset])), 1e-12))), 2) for a in (x, y)]
            continuity = []
            for audio in (x, y):
                seam = np.max(abs(audio[-1] - audio[offset]))
                local = np.max(abs(np.diff(audio[offset - 2205:offset + 2205], axis=0)), axis=1)
                continuity.append({'seam_jump': float(seam), 'local_p95_step': float(np.percentile(local, 95)),
                                   'local_max_step': float(np.max(local)), 'seam_percentile': float((local <= seam).mean() * 100)})
            pairs[name]['loop_continuity'] = continuity
        print(name, 'envelope p95', pairs[name]['envelope_p95_db'], 'octave error', pairs[name]['audible_third_octave_max_db'], 'mono', pairs[name]['mono_fold_db'], flush=True)
    (root / 'independent-qc.json').write_text(json.dumps({'ffmpeg': meters, 'pairs': pairs}, indent=2) + '\n')
    bad = [name for name, value in meters.items() if value['tp'] > -0.99 or abs(value['i'] + 14.8) > 0.6]
    for name in report:
        if abs(meters[f'stereo/{name}.flac']['i'] - meters[f'iem/{name}.flac']['i']) > 0.3: bad.append(name + ' volume match')
        if 'game_stereo' in report[name] and abs(meters[f'game/music_{name}.ogg']['i'] - meters[f'game/phones_music_{name}.ogg']['i']) > 0.3: bad.append(name + ' game volume match')
    if bad: raise ValueError(f'Independent QC failed: {bad}')
    print('INDEPENDENT MASTER QC PASS', flush=True)


if __name__ == '__main__': main()
