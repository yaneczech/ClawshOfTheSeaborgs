"""Offline stereo -> binaural. Python 3.11+, dawdreamer 0.9, scipy, soundfile, imageio-ffmpeg.
IEM_VST points at the VST directory of the IEM Plug-in Suite 1.16.0. Names of songs as arguments, none means all.

The song plays from two loudspeakers at +-45 degrees in a room. No plain stereo is mixed in above the bass:
the two versions of the same thing cancelled each other and the music sounded as if under a blanket.
One equalizer, the same for both ears, gives back what the head model takes away and leaves the directions alone.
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


def scene():
    """[loudspeaker, time, ear], already equalized."""
    direct = [response(ANGLE), response(-ANGLE)]
    start = min(np.argmax(abs(ir).max(1) > abs(ir).max() * .1) for ir in direct)
    room = [response(spot=.53), response(spot=.40)]
    quiet = ROOM * np.linalg.norm(direct[0]) / np.linalg.norm(room[0])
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


def render(path, irs):
    x, rate = sf.read(path, dtype='float64')
    assert rate == SR and x.shape[1] == 2
    high = signal.sosfilt(signal.butter(2, BASS, 'highpass', fs=SR, output='sos'), x, axis=0)
    y = x - high
    for side in range(2):
        for ear in range(2): y[:, ear] += signal.oaconvolve(high[:, side], irs[side, :, ear])[:len(x)]
    y *= loudness(x) / loudness(y)
    # Soft knee only for outlying peaks. Keep the master length and loop cue.
    mask = abs(y) > .84
    y[mask] = np.sign(y[mask]) * (.84 + .10 * np.tanh((abs(y[mask]) - .84) / .10))
    dest = BANK / ('phones_' + path.stem + '.ogg')
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-',
                    '-c:a', 'libvorbis', '-q:a', '7', str(dest)], input=y.astype('<f4').tobytes(), check=True)
    decoded, sr = sf.read(dest, dtype='float64')
    assert decoded.shape == x.shape and sr == SR
    edges = [150, 300, 600, 1200, 2500, 4000, 6000, 8000, 11000, 15000]
    bands = []
    for sound in (decoded, x):
        f, p = signal.welch(sound, SR, nperseg=8192, axis=0)
        bands.append([10 * np.log10(p[(f >= a) & (f < b)].sum()) for a, b in zip(edges, edges[1:])])
    print(dest.name, 'loudness', round(20 * np.log10(loudness(decoded) / loudness(x)), 2), 'softened', round(mask.mean() * 100, 3), '% against stereo',
          ' '.join(f'{v:+.1f}' for v in np.subtract(*bands)), flush=True)


if __name__ == '__main__':
    irs = scene()
    for path in sorted(BANK.glob('music_*.ogg')):
        if len(sys.argv) < 2 or path.stem.removeprefix('music_') in sys.argv[1:]: render(path, irs)
