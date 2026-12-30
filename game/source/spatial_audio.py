"""Offline stereo -> binaural. Python 3.11+, dawdreamer 0.9, scipy, soundfile, imageio-ffmpeg.
IEM_VST points at the VST directory of the IEM Plug-in Suite 1.16.0. Names of songs as arguments, none means all. --sea renders the looped ambience beds.

The song plays from two loudspeakers at +-45 degrees in a room. No plain stereo is mixed in above the bass:
the two versions of the same thing cancelled each other and the music sounded as if under a blanket.
Common equalization for both ears restores the original tonal balance without changing interaural cues.
A measured correction for each song compensates for its own stereo content, including the bass crossover.
"""
import os
import subprocess
import sys
from pathlib import Path
import dawdreamer as daw
import imageio_ffmpeg
import numpy as np
import soundfile as sf
from scipy import signal

SR = 44100
N = 32768
BANK = Path(__file__).resolve().parents[1] / 'assets/audio'
ANGLE = 45
ROOM = .12          # reflections against the direct sound
BASS = 145          # below this the song stays as it is, in the middle
# What was still missing against the stereo songs, measured on all six (Hz, dB).
TOUCH = [(110, 0), (215, -2.7), (430, -1.5), (850, 1.6), (1750, 1.2), (3200, 1.5), (4900, 1.5), (6900, 2.7), (9400, 1.7), (12800, 2.6)]


def response(angle=None, spot=None):
    """What both ears hear of one click, from a loudspeaker at `angle` or as reflections from a `spot` in the room."""
    engine = daw.RenderEngine(SR, 512)
    data = np.zeros((2, SR), np.float32)
    data[0, 16384] = 1
    name = 'StereoEncoder' if spot is None else 'RoomEncoder'
    src = engine.make_playback_processor('input', data)
    enc = engine.make_plugin_processor(name, str(Path(os.environ['IEM_VST']) / (name + '.vst')))
    dec = engine.make_plugin_processor('BinauralDecoder', str(Path(os.environ['IEM_VST']) / 'BinauralDecoder.vst'))
    if spot is None:
        enc.set_parameter(6, (angle + 180) / 360)
        enc.set_parameter(9, .5)          # no width, a single point
    else:
        enc.set_parameter(8, spot)
        enc.set_parameter(18, .80)
        enc.set_parameter(23, 0)          # reflections only
    assert enc.get_num_output_channels() == dec.get_num_input_channels() == 64
    engine.load_graph([(src, []), (enc, ['input']), (dec, [name])])
    engine.render(1.)
    return engine.get_audio().T[16384:16384 + 12000].astype(float)


def smooth(power, octaves=1 / 3):
    f = np.arange(len(power))
    total = np.concatenate([[0], np.cumsum(power)])
    low = np.clip((f * 2 ** (-octaves / 2)).astype(int), 0, len(power) - 1)
    high = np.clip(np.ceil(f * 2 ** (octaves / 2)).astype(int) + 1, 1, len(power))
    return (total[high] - total[low]) / (high - low)


def scene(angle=ANGLE, room_level=ROOM):
    """[loudspeaker, time, ear], already equalized."""
    direct = [response(angle), response(-angle)]
    start = min(np.argmax(abs(ir).max(1) > abs(ir).max() * .1) for ir in direct)
    room = [response(spot=.53), response(spot=.40)]
    quiet = room_level * np.linalg.norm(direct[0]) / np.linalg.norm(room[0])
    irs = np.array([(d + r * quiet)[start:] for d, r in zip(direct, room)])
    spectrum = np.fft.rfft(irs, N, axis=1)
    middle, sides = spectrum[0] + spectrum[1], spectrum[0] - spectrum[1]
    # Most of the music sits in the middle.
    power = smooth((.75 * abs(middle) ** 2 + .25 * abs(sides) ** 2).sum(1) / 2)
    f = np.fft.rfftfreq(N, 1 / SR)
    power[f > 16000] = power[np.searchsorted(f, 16000)]
    power[f < 100] = power[np.searchsorted(f, 100)]
    touch = np.interp(np.log(np.maximum(f, 1)), np.log([hz for hz, db in TOUCH]), [db for hz, db in TOUCH])
    most = np.log(10) / 20 * 16
    gain = np.clip(-.5 * np.log(power) + touch * np.log(10) / 20, -most, most)
    # Minimum phase: nothing sounds before the click.
    cepstrum = np.fft.irfft(gain, N)
    cepstrum[1:N // 2] *= 2
    cepstrum[N // 2 + 1:] = 0
    equalizer = np.fft.irfft(np.exp(np.fft.rfft(cepstrum)), N)[:4096]
    return np.array([[signal.fftconvolve(ir[:, ear], equalizer)[:12000] for ear in range(2)] for ir in irs]).transpose(0, 2, 1)


def loudness(x):
    """K weighted, without gates: both versions have the same pauses."""
    shelf = signal.sosfilt([[1.5308412, -2.6509799, 1.1690790, 1, -1.6636551, .7125954]], x, axis=0)
    return np.sqrt(np.mean(signal.sosfilt(signal.butter(2, 38, 'highpass', fs=SR, output='sos'), shelf, axis=0) ** 2))


def tonal_match(original, spatial, loop=False, max_db=4):
    """Apply the same smooth, minimum-phase correction to both ears."""
    f, ref = signal.welch(original, SR, nperseg=N, axis=0)
    _, actual = signal.welch(spatial, SR, nperseg=N, axis=0)
    ref = smooth(ref.sum(axis=1), 1 / 4)
    actual = smooth(actual.sum(axis=1), 1 / 4)
    floor = max(ref.max(), actual.max()) * 1e-10
    gain = .5 * np.log(np.maximum(ref, floor) / np.maximum(actual, floor))
    gain[f < 28] = gain[np.searchsorted(f, 28)]
    gain[f > 18000] = gain[np.searchsorted(f, 18000)]
    # Broad tonal correction only, not a sharp inverse of the HRTF.
    gain = np.clip(gain, -np.log(10) * max_db / 20, np.log(10) * max_db / 20)
    cepstrum = np.fft.irfft(gain, N)
    cepstrum[1:N // 2] *= 2
    cepstrum[N // 2 + 1:] = 0
    eq = np.fft.irfft(np.exp(np.fft.rfft(cepstrum)), N)[:4096]
    if loop:
        padded = np.concatenate((spatial[-len(eq):], spatial), axis=0)
        return signal.oaconvolve(padded, eq[:, None], axes=0)[len(eq):len(eq)+len(original)]
    return signal.oaconvolve(spatial, eq[:, None], axes=0)[:len(original)]


def spatialize(x, irs, loop=False):
    """Spatialize decoded stereo PCM, keeping the original length and tonal balance."""
    assert x.ndim == 2 and x.shape[1] == 2
    # Pre-roll from the loop end keeps the ambience seamless at the boundary.
    pre = SR if loop else 0
    source = np.concatenate((x[-pre:], x), axis=0) if loop else x
    high = signal.sosfilt(signal.butter(2, BASS, 'highpass', fs=SR, output='sos'), source, axis=0)
    y = source - high
    for side in range(2):
        for ear in range(2): y[:, ear] += signal.oaconvolve(high[:, side], irs[side, :, ear])[:len(source)]
    y = tonal_match(x, y[pre:], loop)
    y *= loudness(x) / loudness(y)
    return y


def render(path, irs, loop=False):
    x, rate = sf.read(path, dtype='float64')
    assert rate == SR
    y = spatialize(x, irs, loop)
    # Uniform headroom preserves transients and avoids nonlinear soft clipping.
    true_peak = np.max(np.abs(signal.resample_poly(y, 4, 1, axis=0)))
    y *= min(1.0, 10 ** (-1.0 / 20) / true_peak)
    dest = BANK / ('phones_' + path.stem + '.ogg')
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-',
                    '-c:a', 'libvorbis', '-q:a', '5' if loop else '8', str(dest)], input=y.astype('<f4').tobytes(), check=True)
    decoded, sr = sf.read(dest, dtype='float64')
    assert decoded.shape == x.shape and sr == SR
    edges = [25, 50, 100, 150, 300, 600, 1200, 2500, 4000, 6000, 8000, 11000, 15000, 19500]
    bands = []
    for sound in (decoded, x):
        f, p = signal.welch(sound, SR, nperseg=8192, axis=0)
        bands.append([10 * np.log10(p[(f >= a) & (f < b)].sum()) for a, b in zip(edges, edges[1:])])
    level = 20 * np.log10(loudness(decoded) / loudness(x))
    print(dest.name, 'trim', round(-level, 2), 'dB; relative tonal balance',
          ' '.join(f'{v:+.1f}' for v in np.subtract(*bands) - level), flush=True)


if __name__ == '__main__':
    sea = '--sea' in sys.argv[1:]
    prefix = 'sea_' if sea else 'music_'
    names = [name for name in sys.argv[1:] if name != '--sea']
    irs = scene(80, .20) if sea else scene()
    for path in sorted(BANK.glob(prefix + '*.ogg')):
        if not names or path.stem.removeprefix(prefix) in names:
            render(path, irs, loop=sea)
