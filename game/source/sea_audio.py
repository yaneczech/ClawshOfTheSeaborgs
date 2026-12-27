"""Generate Clawsh Foley and soundscapes from local CC0 HQ previews (see zdroje.md).
Usage: python sea_audio.py /folder/containing/{numeric_id}.mp3 (pass folder only).
Requires numpy, scipy, soundfile, imageio-ffmpeg. Existing WAV masters are read only.
"""
import hashlib
import subprocess
import sys
from pathlib import Path
import numpy as np
from scipy import signal
import soundfile as sf
import imageio_ffmpeg

root = Path(__file__).resolve().parents[1]/'assets/audio'
cache = Path(sys.argv[1])
sr = 44100
rng = np.random.default_rng(2160)

# Verified CC0 HQ previews listed in assets/audio/zdroje.md.
SOURCES = {
    119465: "db33b2f6a3ed368e49e2f74cbf17b8e37e3bb8f18ac33d0a4699b787de3d708c",
    398937: "130dde07a111cbd3003f5ce55df4a0863d27f9117c11d3ecc02a8a8f7bc3089f",
    520514: "5a8783ac13f17af146e56a09288f4af6822acd950ed836ec573e02d620126e61",
    547522: "f4c0705be2c1c707f6f2f8543ff079e5fd0433933b221c4c9546a5222f4b7af6",
    630436: "58806f5cc141d7b6c45a1c97923fb809f5ff18144910f2f57eb636f4242d4644",
}
for number, sha in SOURCES.items():
    if hashlib.sha256((cache/f'{number}.mp3').read_bytes()).hexdigest() != sha:
        raise ValueError(f'Unexpected source for Freesound {number}')


def read(path, seconds=100):
    with sf.SoundFile(path) as f:
        x = f.read(seconds*f.samplerate, always_2d=True, dtype='float32').mean(axis=1)
        if f.samplerate != sr:
            x = signal.resample_poly(x, sr, f.samplerate)
        return x


def take(x, start, duration, speed=1):
    a = round(start*sr)
    y = x[a:a+round(sr*duration)].copy()
    if speed != 1:
        y = signal.resample(y, round(len(y)/speed))
    ramp = min(len(y)//3, 300)
    y[:ramp] *= np.linspace(0,1,ramp)
    y[-ramp:] *= np.linspace(1,0,ramp)
    return y / max(.00001, abs(y).max())


def mix(*layers):
    y = np.zeros(max(round(t*sr)+len(x) for t,x in layers))
    for t,x in layers:
        a = round(t*sr)
        y[a:a+len(x)] += x
    return y


def save(name, y, energy):
    # Match integrated energy, so a shorter or heavier variation isn't louder.
    y *= min(.93/abs(y).max(), energy/np.linalg.norm(y))
    sf.write(root/(name+'.wav'), y, sr, subtype='PCM_16')


def master(name):
    return read(root/(name+'.wav'))


water, iron, servo, bubbles, legs = [read(cache/(str(i)+'.mp3')) for i in
                                    (630436,119465,520514,547522,398937)]
metal = [take(legs,p,.24) for p in (7.36, 11.02, 64.04, 65.22, 66.45, 68.84, 80.21)]
motor = [take(servo,p,.38) for p in (.34,1.34,2.52,3.75,7.14)]
air = [take(bubbles,p,.5) for p in (.12,1.09,2.35,5.55)]
for name, bank in [('motor',motor),('fizz',air),('groan',[take(iron,.14,.93,s) for s in (.46,.71,.95)])]:
    for j,x in enumerate(bank):
        save(name+str(j),x,6)
step = master('step')
# speed, spacing of second leg, servo, water, weight
profiles = dict(crab=(1.35,.034,.15,.06,.98), shrimp=(1.72,.019,.08,.54,.79),
                lobster=(.83,.054,.5,.08,1.12), hermit=(.72,.073,.12,.08,1),
                boxer=(1.6,.026,.55,.08,.92), fiddler=(1.15,.063,.2,.11,1),
                crayfish=(1.03,.049,.4,.32,1), isopod=(.65,.042,.33,.06,1.18),
                giant=(.51,.067,.4,.08,1.55))
for idx,(kind,(speed,gap,whirr,wet,level)) in enumerate(profiles.items()):
    for j in range(4):
        hit = metal[(idx+j)%len(metal)]
        tap = take(hit,max(0,np.argmax(abs(hit))/sr-.016),.082,speed)
        y = mix((0,step*.6),(.006,tap), (gap,tap*.46),
                (.009,whirr*take(motor[j],.052,.13,speed)),(0,wet*take(air[j],.12,.13)))
        if kind in ('giant','isopod','hermit'):
            y = mix((0,y),(.006,.62*take(master('thud' if kind!='hermit' else 'scrape'),.01,.17,.81)))
        save('walk_'+kind+str(j),y,np.linalg.norm(step)*level)

for name,count in dict(hit=5,tear=4,snap=3,bump=4,clang=4,bubble=3,boom=3,click=2).items():
    dry = master(name)
    for j in range(count):
        speed = [1,.93,1.08,.87,1.14][j]
        y = take(dry,0,len(dry)/sr,speed)
        if name == 'tear':
            y = mix((0,.24*motor[j]),(.03,y),(.06,.45*metal[j]),
                    (.09,.28*take(master('buzz'),0,.16,speed)),(.14,.28*air[j]))
        elif name == 'click':
            y = mix((0,y),(.004,.25*take(motor[j],.08,.037)))
        elif name == 'bubble':
            y = mix((0,y),(.02,.53*air[j]))
        elif name == 'boom':
            y = mix((0,y),(.045,.5*take(master('thud'),0,.35,speed*.65)))
        else:
            y = mix((0,y),(.008,.37*metal[j]),(.02,.18*motor[j]))
        save(name+str(j),y,np.linalg.norm(dry))

# Different short signals derived from existing UI/board effects.
for name,src,rate,echo in [('danger','deny',.76,.72),('target','cock',1.45,0),
                            ('ready','ignite',1.24,1.45),('found','pop',1.45,0),
                            ('joined','select',1.2,1.52),('left','select',1.1,.76),
                            ('unlock','reward',1.08,1.38),('shield','block',1.2,0)]:
    x = master(src)
    layers = [(0,take(x,0,.32,rate))]
    if echo: layers.append((.135,.66*take(x,0,.32,echo)))
    save(name,mix(*layers),5.5)

# Steady beds with distinct colour and sparse stereo details. Equal-power loop join.
for j,(name,lo,hi) in enumerate([('reef',240,6700),('garden',140,1650),('vents',55,490),
                                  ('wreck',76,720),('boss',45,310),('menu',128,970)]):
    n = sr*73
    bed = signal.sosfilt(signal.butter(3,[lo,hi],fs=sr,btype='bandpass',output='sos'),
                         rng.normal(size=(n,2)),axis=0)
    bed /= bed.std()
    bed *= .5
    for ch in range(2):
        sample = water[(j+ch*11)*sr:][:n]
        filtered = signal.sosfilt(signal.butter(2,hi,fs=sr,output='sos'),sample)
        bed[:,ch] += np.tanh(filtered/max(1e-6, filtered.std()))*(1.55 if j==0 else .7)
    if name == 'boss':
        t = np.arange(n)/sr
        bed += (np.sin(2*np.pi*63*t)*(.5+.45*np.cos(2*np.pi*.67*t))**6)[:,None]
    pool = [air, air, [master('steam')], [iron,master('chain')], [master('shadow'),iron], motor][j]
    for k in range(7 if j!=1 else 16):
        sound = pool[k%len(pool)]
        part = take(sound,0,min(len(sound)/sr,1.4),rng.uniform(.43,.88))
        p = rng.integers(0,n-len(part))
        angle = rng.uniform(.28,1.29)
        bed[p:p+len(part)] += 3*part[:,None]*[np.sin(angle),np.cos(angle)]
    a = np.linspace(0,np.pi/2,sr)[:,None]
    bed[:sr] = bed[:sr]*np.sin(a)+bed[-sr:]*np.cos(a)
    bed = bed[:-sr]
    bed *= .073/bed.std()
    subprocess.run([imageio_ffmpeg.get_ffmpeg_exe(),'-v','error','-y','-f','f32le',
                    '-ar',str(sr),'-ac','2','-i','-','-c:a','libvorbis','-q:a','3',
                    str(root/('sea_'+name+'.ogg'))],input=bed.astype('<f4').tobytes(),check=True)
