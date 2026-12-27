"""Offline stereo -> binaural. Python 3.12, dawdreamer 0.9, scipy, soundfile.
IEM_VST points at the extracted IEM Plug-in Suite 1.16.0 VST directory.
Capture static impulse responses so the same IEM scene applies to all tracks.
"""
import os
from pathlib import Path
import dawdreamer as daw
import numpy as np
import soundfile as sf
from scipy import signal

SR = 44100
BANK = Path(__file__).resolve().parents[1] / 'assets/audio'
VST = Path(os.environ['IEM_VST']).resolve()


def response(room, side):
    engine = daw.RenderEngine(SR, 512)
    data = np.zeros((2, SR), np.float32)
    data[0 if room else side, 16384] = 1
    src = engine.make_playback_processor('input', data)
    def plugin(name):
        return engine.make_plugin_processor(name, str(VST / (name+'.vst')))
    enc = plugin('RoomEncoder' if room else 'StereoEncoder')
    dec = plugin('BinauralDecoder')
    if room:
        enc.set_parameter(8, .53 if not side else .40)  # two source positions
        enc.set_parameter(18, .80)
        enc.set_parameter(23, 0)  # reflections only
    else:
        enc.set_parameter(9, .6)
        print('Width', enc.get_parameter_text(9))
    assert enc.get_num_output_channels() == dec.get_num_input_channels() == 64
    engine.load_graph([(src, []), (enc, ['input']), (dec, [enc.get_name()])])
    engine.render(1.)
    ir = engine.get_audio().T[16384:16384+12000].copy()
    print(room, side, np.argmax(abs(ir),axis=0), np.linalg.norm(ir,axis=0))
    assert ir.shape == (12000,2) and np.linalg.norm(ir) > 1e-5
    return ir


def scene():
    direct, room = [np.array([response(reflections, s) for s in range(2)]) for reflections in (False,True)]
    start = np.argmax(abs(direct[0,:,0]))
    assert start < 1024
    direct = direct[:,start:start+1024]
    return direct, room

def rms(x):
    return np.sqrt(np.mean(x*x, dtype=np.float64))


def render(path, filters):
    x, rate = sf.read(path, dtype='float32')
    assert rate == SR and x.shape[1] == 2
    # Keep the low end centred as in the master. Blend a little unprocessed
    # stereo into the direct binaural image, with quiet room reflections.
    high = signal.sosfilt(signal.butter(2, 145, 'highpass', fs=SR, output='sos'), x, axis=0).astype('f')
    y = x.copy()
    for ir, gain in zip(filters, (.55, .105)):
        wet = np.zeros_like(x)
        for side in range(2):
            for ear in range(2):
                wet[:,ear] += signal.oaconvolve(high[:,side], ir[side,:,ear])[:len(x)]
        y += gain * (wet * (rms(high)/rms(wet)) - (high if gain > .5 else 0))
    y *= rms(x)/rms(y)
    # Soft knee only for outlying peaks. Keep the master length and loop cue.
    mask = abs(y) > .84
    y[mask] = np.sign(y[mask])*(.84+.10*np.tanh((abs(y[mask])-.84)/.10))
    dest = BANK / ('phones_'+path.stem+'.ogg')
    import imageio_ffmpeg, subprocess
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(), '-v','error','-y','-f','f32le',
                    '-ar', str(SR), '-ac','2','-i','-', '-c:a','libvorbis','-q:a','7',str(dest)],
                   input=y.astype('<f4').tobytes(), check=True)
    decoded, sr = sf.read(dest, dtype='float32')
    assert decoded.shape == x.shape and sr == SR
    print(dest.name, len(x), 'level delta dB', round(20*np.log10(rms(decoded)/rms(x)),3),
          'peak', abs(decoded).max(), 'difference', rms(decoded-x), flush=True)


if __name__ == '__main__':
    filters = scene()
    for path in sorted(BANK.glob('music_*.ogg')):
        render(path, filters)
