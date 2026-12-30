"""Synthesises every sound of the game; the music and the sounds of a fight are recordings, see game/README.md.
Run: Blender --background --factory-startup --python game/source/build_audio.py
Most generated cues use oscillators and noise. The layered mechanical effects also use CC0 recordings, see recording() and zdroje.md."""
import hashlib, os, subprocess, tempfile, wave
import numpy as np
SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)

def t(sec): return np.arange(int(sec * SR)) / SR
def env(x, attack, decay): return np.minimum(1, x / max(attack, 1e-4)) * np.exp(-x / decay)
def band(sig, lo, hi):
    n = len(sig); f = np.fft.rfftfreq(n, 1 / SR); s = np.fft.rfft(sig)
    s *= 1 / (1 + (lo / np.maximum(f, 1)) ** 4) / (1 + (f / hi) ** 4)
    return np.fft.irfft(s, n)
def noise(sec, lo=20, hi=20000):
    x = band(rng.standard_normal(int(sec * SR)), lo, hi); return x / (np.std(x) + 1e-9) * 0.3
def sweep(sec, a, b, curve=1.0):
    x = t(sec); f = a * (b / a) ** ((x / sec) ** curve); return np.sin(2 * np.pi * np.cumsum(f) / SR)
def room(sig, sec=0.5, wet=0.2, hi=6000):
    out = np.concatenate([sig, np.zeros(int(sec * SR))]); n = len(out)
    x = t(sec); ir = band(rng.standard_normal(len(x)) * np.exp(-x * 6 / sec), 150, hi)
    ir /= np.sqrt(np.sum(ir ** 2)); size = n + len(ir)
    return out + wet * np.fft.irfft(np.fft.rfft(out, size) * np.fft.rfft(ir, size), size)[:n]
def at(base, sig, sec, gain=1.0):
    i = int(sec * SR); need = i + len(sig)
    if need > len(base): base = np.concatenate([base, np.zeros(need - len(base))])
    base[i:need] += sig * gain; return base
# Blows and tools were replaced by layered recordings (VSCO 2 Community Edition and freesound.org, all CC0; see zdroje.md); this script must not write over them.
RECORDED = "block boom brace bubble bump burst buzz chain chainsaw clang cock crate crunch equip erupt harpoon hit ignite lob magnet pop powerdown punch rocket roll scrape slash snap snapclaw snip spit splash squeak steam stuck tear thud tunnel ult whoosh".split()
def save(name, sig, peak=0.85):
    if name in RECORDED: return
    sig = np.asarray(sig, float)
    if sig.ndim == 1:
        cut = min(len(sig), 400); sig[-cut:] *= np.linspace(1, 0, cut)
    sig = np.tanh(sig / np.max(np.abs(sig)) * 1.25) / np.tanh(1.25) * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1 if sig.ndim == 1 else 2); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((sig * 32767).astype("<i2").tobytes())

def bar(f, sec=0.9, bright=1.0):              # struck wood / tin bar
    x = t(sec)
    return (np.sin(2*np.pi*f*x) * env(x, .001, .28) + bright*.35*np.sin(2*np.pi*f*3.93*x) * env(x, .001, .07)
            + bright*.16*np.sin(2*np.pi*f*9.3*x) * env(x, .001, .025))
def tin(f, sec=0.6):                          # enamelled shell
    x = t(sec); return sum(np.sin(2*np.pi*f*r*x + r) * env(x, .0008, d) * g for r, d, g in
        [(1, .10, 1), (1.51, .13, .7), (2.33, .09, .6), (3.17, .07, .5), (4.71, .05, .35), (6.9, .03, .25)])
def thump(sec, a, b, d): x = t(sec); return sweep(sec, a, b, .35) * env(x, .002, d)

def effects():
    x = t(.05); save("hover", bar(1250, .09, .4) * .5, .3)
    save("click", at(bar(700, .16), noise(.012, 2000, 9000), 0, .6), .6)
    save("select", at(bar(620, .3), bar(930, .4), .055), .6)
    save("deny", at(tin(170, .25), tin(150, .3), .09), .5)
    save("undo", at(at(bar(930, .2), bar(740, .2), .06), bar(560, .3), .12), .55)
    save("turn", room(at(at(thump(.5, 190, 70, .16), tin(330, .5), .0, .35), bar(495, .6), .08, .5), .5, .3), .75)
    save("step", noise(.05, 900, 5000) * env(t(.05), .001, .010) + .25 * thump(.05, 300, 140, .012), .5)
    x = t(.34); save("whoosh", (noise(.34, 300, 1600) * np.sin(np.pi * x/.34)**2 + .5*noise(.34, 1500, 6000) * np.sin(np.pi * np.minimum(1, x/.24))**4), .6)
    x = t(.75); save("steam", noise(.75, 1500, 11000) * env(x, .012, .22) + .6*noise(.75, 200, 900) * env(x, .004, .09), .75)
    x = t(.4); save("lob", thump(.4, 160, 420, .13) + .5 * noise(.4, 500, 3000) * env(x, .003, .05), .65)
    x = t(1.3); boom = 1.5*thump(1.3, 150, 34, .32) + 1.3*noise(1.3, 40, 700)*env(x, .002, .25) + .7*noise(1.3, 900, 9000)*env(x, .001, .07)
    for i in range(16): boom = at(boom, noise(.02, 1500, 7000) * env(t(.02), .001, .005), .15 + rng.random()*.8, .5*rng.random())
    save("boom", room(boom, .9, .35), .95)
    x = t(.45); save("scrape", noise(.45, 400, 3200) * (0.55 + .45*np.sign(np.sin(2*np.pi*46*x))) * np.sin(np.pi*x/.45), .55)
    x = t(.3); save("thud", 1.3*thump(.3, 170, 55, .08) + .6*noise(.3, 150, 1600)*env(x, .001, .03), .8)
    x = t(.8); save("tunnel", room((noise(.8, 120, 700)*np.sin(np.pi*x/.8)**2 + .6*sweep(.8, 260, 80)*np.sin(np.pi*x/.8)**2), .6, .6, 1500), .7)
    save("bump", room(at(1.2*thump(.35, 210, 60, .09), tin(410, .4), 0, .55), .3, .15), .85)
    x = t(.22); save("hit", at(tin(520, .35)*.8, noise(.05, 1200, 9000)*env(t(.05), .0005, .012), 0, 1.4) + .7*np.pad(thump(.2, 240, 90, .05), (0, int(.35*SR)-int(.2*SR))), .8)
    x = t(1.0); spl = noise(1.0, 350, 4500)*env(x, .008, .2) + .7*thump(1.0, 300, 90, .1)
    for i in range(14): f = 500 + rng.random()*1300; spl = at(spl, sweep(.07, f, f*1.7)*env(t(.07), .003, .022), .1 + rng.random()*.6, .35)
    save("splash", spl, .8)
    crunch = 1.0*thump(.5, 200, 60, .08)
    for i in range(26): crunch = at(crunch, noise(.03, 700, 8000)*env(t(.03), .0005, .007), (rng.random()**2)*.26, .5+rng.random()*1.2)
    save("crunch", at(crunch, tin(290, .5), 0, .4), .85)
    x = t(.9); fire = noise(.9, 200, 1800)*np.minimum(1, x/.10)*np.exp(-x/.28)
    for i in range(12): fire = at(fire, noise(.012, 2500, 9000), .1 + rng.random()*.6, .7*rng.random())
    save("ignite", fire, .7)
    save("block", room(at(tin(760, .7), tin(1130, .6), 0, .5), .4, .2), .75)
    save("chain", room(at(bar(784, .5), bar(1175, .7), .07), .5, .25), .65)
    dig = np.zeros(int(.7*SR))
    for i in range(22): dig = at(dig, noise(.05, 200, 2200)*env(t(.05), .001, .014), rng.random()*.5, .4+rng.random())
    save("emerge", at(dig, thump(.4, 90, 210, .15), .25, 1.2), .75)
    x = t(1.4); brass = sum(np.sin(2*np.pi*f*k*x + k)/k**1.2 for f in (110, 165, 220.6, 277) for k in range(1, 9))
    save("ult", room(at(.10*brass*np.minimum(1, x/.05)*np.exp(-x/.5), 1.2*thump(.9, 180, 38, .25), .0), .9, .35), .9)
    x = t(.5); f = 185 + 16*np.sin(2*np.pi*7*x); ph = 2*np.pi*np.cumsum(f)/SR
    save("buzz", band(sum(np.sin(ph*k)/k for k in range(1, 14)), 200, 3500)*np.sin(np.pi*x/.5), .5)
    x = t(.3); save("slash", noise(.3, 2500, 12000)*np.exp(-((x-.07)/.035)**2) + .7*np.pad(tin(980, .3), (int(.08*SR), 0))[:len(x)], .7)
    x = t(.3); save("spit", noise(.3, 500, 4000)*env(x, .003, .04) + .7*thump(.3, 700, 180, .06), .6)
    def tune(seq, step, inst=bar, base=293.66):
        out = np.zeros(10)
        for i, notes in enumerate(seq):
            for n in notes: out = at(out, inst(base*2**(n/12), 1.4), i*step, .8)
        return out
    win = tune([[0, 7], [4], [7, 12], [], [12, 16, 19], [], [12, 16, 19, 24]], .115)
    save("win", room(at(win, thump(.6, 160, 50, .18), .46, 1.1), 1.2, .35), .85)
    save("lose", room(at(tune([[0, 7], [], [-2, 5], [], [-4, 3], [], [-9, -5, 0]], .19, bar, 220), thump(.9, 110, 34, .3), 1.14, 1.4), 1.4, .4), .8)
    save("reward", room(tune([[0], [4], [7], [11], [14, 19]], .07, bar, 587.3), .9, .35), .65)
    ratchet = np.zeros(10)
    for i in range(5): ratchet = at(ratchet, noise(.02, 1800, 9000)*env(t(.02), .0005, .004) , i*.05, 1.0)
    save("equip", room(at(ratchet, tin(640, .5), .27, .9), .3, .2), .7)

def bubbles(count, sec, lo=300, hi=1500):
    out = np.zeros(int(sec*SR))
    for i in range(count):
        f = lo+rng.random()*(hi-lo); d = .03+.05*rng.random()
        out = at(out, sweep(d, f, f*1.7)*env(t(d), .003, d*.4), rng.random()**1.5*(sec-.1), .3+.5*rng.random())
    return out

def ratchet(count, gap, sec=0):
    out = np.zeros(int(max(sec, count*gap+.05)*SR))
    for i in range(count): out = at(out, noise(.02, 1500, 9000)*env(t(.02), .0005, .004)+.25*tin(900+i*40, .02), i*gap)
    return out

def machines():
    """What only cyborgs do: tear, snap on, saw, shoot a harpoon."""
    x = t(1.2); rip = noise(1.2, 900, 7000)*env(x, .004, .10)*(1+.8*np.sign(np.sin(2*np.pi*58*x)))
    rip += 1.3*thump(1.2, 260, 48, .16)
    f = 330*np.exp(-x*1.4); shriek = np.sin(2*np.pi*np.cumsum(f)/SR+3.5*np.sin(2*np.pi*np.cumsum(f*2.76)/SR))
    rip += .55*shriek*env(x, .002, .22)
    for i in range(14): rip = at(rip, tin(700+rng.random()*2200, .2), .06+rng.random()*.5, .22*rng.random())
    save("tear", room(rip, .8, .3), .95)
    save("snap", room(at(at(ratchet(4, .032), at(1.3*thump(.3, 230, 62, .07), tin(560, .6), 0, .9), .15, 1.2), at(bar(784, .5), bar(1175, .7), .07), .24, .55), .4, .2), .9)
    x = t(.26); f = 1150+520*np.sin(np.minimum(x/.09, 1)*np.pi*.5)-900*np.maximum(0, x-.12)/.14     # a rubber duck
    s = np.sign(np.sin(2*np.pi*np.cumsum(f)/SR))*.4+np.sin(4*np.pi*np.cumsum(f)/SR)*.4; save("squeak", band(s, 700, 5200)*np.minimum(1, x/.006)*np.minimum(1, (.26-x)/.05)*(1-.55*np.exp(-((x-.125)/.012)**2)), .6)
    save("pop", at(sweep(.12, 260, 900)*env(t(.12), .002, .03), bubbles(6, .3), .02, .6), .65)
    save("clang", room(at(tin(300, .8), tin(431, .7), .004, .7)+np.pad(.8*thump(.3, 200, 70, .06), (0, len(at(tin(300, .8), tin(431, .7), .004, .7))-int(.3*SR))), .5, .25), .8)
    x = t(1.15); rev = 55+75*np.minimum(1, x/.18)-45*np.maximum(0, (x-.75)/.4); ph = 2*np.pi*np.cumsum(rev)/SR
    saw = sum(np.sin(ph*k+k*k)/k**.7 for k in range(1, 26))*.22; saw += noise(1.15, 1200, 7000)*(1+np.sin(ph))*.9*np.exp(-((x-.55)/.28)**2)
    save("chainsaw", saw*np.minimum(1, x/.03)*np.minimum(1, (1.15-x)/.2), .75)
    x = t(.7); shot = noise(.7, 400, 6000)*env(x, .001, .05)+1.4*thump(.7, 240, 60, .08)+.5*noise(.7, 1500, 9000)*env(x, .02, .22)
    save("harpoon", at(shot, ratchet(10, .028), .12, .4), .85)
    save("cock", at(ratchet(3, .055), tin(480, .25), .16, .5), .55)
    x = t(1.0); claw = 1.5*noise(1.0, 600, 14000)*env(x, .0004, .012)+1.6*thump(1.0, 190, 36, .24)+.5*noise(1.0, 60, 900)*env(x, .002, .2)
    save("snapclaw", room(at(claw, bubbles(18, .8), .06, .5), .7, .3), .92)
    save("snip", at(at(noise(.05, 1800, 9000)*env(t(.05), .001, .012), tin(620, .3), .05, .9), 1.1*thump(.25, 260, 90, .05), .05), .75)
    x = t(1.5); f = 420*np.exp(-x*1.9)+30; down = sum(np.sin(2*np.pi*np.cumsum(f*k)/SR)/k**1.3 for k in (1, 2, 3, 5))
    save("powerdown", room(down*np.minimum(1, (1.5-x)/.4), .6, .3), .7)
    scurry = np.zeros(int(1.0*SR))
    for i in range(16): scurry = at(scurry, bar(520+(i % 4)*70+i*12, .08)*.6, i*.055, .7)
    save("flee", at(scurry, sweep(.35, 500, 1300)*env(t(.35), .02, .12), 0, .45), .6)
    save("fall", room(at(sweep(1.3, 760, 90, .8)*np.exp(-t(1.3)*1.1), bubbles(20, 1.4, 150, 700), .5, .8), 1.4, .5, 2500), .7)
    save("brace", room(at(1.1*thump(.25, 150, 60, .06), tin(240, .4), .02, .6), .3, .15), .6)
    x = t(1.1); save("current", (noise(1.1, 150, 900)+.4*noise(1.1, 900, 3000))*np.sin(np.pi*x/1.1)**2+.5*np.pad(bubbles(12, 1.0), (0, int(1.1*SR)-int(1.0*SR))), .55)
    x = t(.9); save("shadow", room((sweep(.9, 130, 88)+.5*sweep(.9, 196, 132))*np.sin(np.pi*x/.9)**2, .8, .4), .55)
    save("crate", room(at(at(1.6*thump(.7, 170, 38, .16)+noise(.7, 100, 2500)*env(t(.7), .001, .06), tin(180, .5), .01, .6), bubbles(16, .8), .1, .6), .6, .25), .9)
    # The full range: roll, punch, magnet, bubble gun, rocket, armour, vent, anemone.
    x = t(1.0); roll = noise(1.0, 60, 700)*(1+.8*np.sin(2*np.pi*(5+5*x)*x*2))*np.minimum(1, x/.08)*np.minimum(1, (1-x)/.15)*.7
    for i in range(9): roll = at(roll, tin(210+rng.random()*160, .3), i*.105, .35)
    save("roll", room(roll, .4, .2), .8)
    hit = at(at(1.7*thump(.4, 210, 44, .11), noise(.2, 300, 9000)*env(t(.2), .0005, .018), 0), tin(190, .5), .004, .5); save("punch", room(hit, .35, .2), .92)
    x = t(1.1); hum = sum(np.sin(2*np.pi*55*k*x+.6*np.sin(2*np.pi*7*x))/k for k in range(1, 9))*np.minimum(1, x/.25)*np.exp(-np.maximum(0, x-.6)*7); hum *= 1+.7*np.sign(np.sin(2*np.pi*(14+30*x)*x))*.5
    save("magnet", room(at(.6*hum, tin(520, .5), .62, .9), .4, .2), .75)
    blow = at(sweep(.7, 170, 520)*env(t(.7), .12, .25), bubbles(16, .8, 300, 1500), .05, .8); save("bubble", room(blow, .5, .25), .75)
    x = t(1.3); burn = (noise(1.3, 80, 1400)+.5*noise(1.3, 1400, 8000)*np.exp(-x*2))*np.minimum(1, x/.03)*np.exp(-x*1.6)*(1+.4*np.sin(2*np.pi*31*x)); save("rocket", room(at(burn, 1.2*thump(.4, 160, 45, .1), 0), .5, .25), .85)
    x = t(1.1); bang = 1.6*noise(1.1, 60, 9000)*env(x, .0005, .06)+1.8*thump(1.1, 150, 32, .3)
    for i in range(12): bang = at(bang, tin(600+rng.random()*2400, .3), .05+rng.random()*.45, .2*rng.random())
    save("burst", room(bang, .8, .3), .95)
    x = t(1.9); blow = (noise(1.9, 50, 1100)*1.2+noise(1.9, 1100, 7000)*.4)*np.minimum(1, x/.05)*np.exp(-x*1.5)+1.7*np.pad(thump(.9, 95, 28, .35), (0, int(1.9*SR)-int(.9*SR))); save("erupt", room(at(blow, bubbles(40, 1.6, 120, 800), .1, .7), 1.0, .35), .95)
    x = t(.5); goo = noise(.5, 200, 1600)*np.abs(np.sin(2*np.pi*(9-6*x)*x))**3*np.exp(-x*3); save("stuck", room(at(goo, sweep(.25, 420, 140)*env(t(.25), .005, .08), .02, .8), .3, .2), .75)

def ambience():
    n = 24*SR; out = np.zeros((n, 2)); f = np.fft.rfftfreq(n, 1/SR); x = np.arange(n)/SR
    for ch in range(2):                       # the weight of water: circular filtering keeps the loop seamless
        for middle, width, gain, turns in ((95, .7, .11, 2), (420, .6, .025, 3)):
            s = np.fft.rfft(rng.standard_normal(n))*np.exp(-((np.log(np.maximum(f, 1)/middle))/width)**2)
            w = np.fft.irfft(s, n); out[:, ch] += w/np.std(w)*gain*(1+.4*np.sin(2*np.pi*x*(turns+ch)/24))
    def put(sig, sec, pan, g):
        i = (int(sec*SR)+np.arange(len(sig))) % n
        out[i, 0] += sig*g*np.sqrt(1-pan); out[i, 1] += sig*g*np.sqrt(pan)
    for i in range(9): put(bubbles(int(rng.integers(4, 12)), .9, 350, 1300), rng.random()*24, rng.random(), .07)
    for i in range(70): put(noise(.012, 2500, 9000)*env(t(.012), .0005, .003), rng.random()*24, rng.random(), .05)   # shrimps far away
    for i in range(3):                        # something big, a long way off
        sec = 3.2; y = t(sec); v = 120+45*np.sin(np.pi*y/sec)+6*np.sin(2*np.pi*4*y); put(np.sin(2*np.pi*np.cumsum(v)/SR)*np.sin(np.pi*y/sec)**2, 2+i*7.7, .2+.3*i, .05)
    save("ambience", out, .55)

def stage():
    """The fiddler: a hand in the face, and a wall of loudspeakers with the audience behind it."""
    hit = at(noise(.16, 900, 7000)*env(t(.16), .0004, .012)*1.5+.9*thump(.16, 320, 120, .03), noise(.1, 2500, 9000)*env(t(.1), .0004, .006), .011, .7)
    save("slap", room(hit, .3, .22), .85)
    x = t(1.5); stab = sum(2*((f*x+k*.17) % 1)-1 for k, f in enumerate((82.4, 82.9, 123.5, 164.8, 165.6, 246.9)))
    stab = band(stab, 60, 1700)/3*np.minimum(1, x/.004)*np.exp(-x*3.4)*(1-.55*np.maximum(0, np.sin(2*np.pi*4*x))**2)
    out = at(1.9*thump(1.5, 120, 34, .32), stab, 0, 1.0)
    for i in range(90): when = .05+rng.random()**1.6*1.1; out = at(out, noise(.03, 800, 5200)*env(t(.03), .0004, .006), when, (.7-.5*when)*rng.random())
    save("clap", room(out, .8, .28), .95)

def yard():
    """The crayfish: a ram that lets go, and a tow truck in reverse."""
    x = t(.45); ram = noise(.45, 1500, 7000)*np.minimum(1, x/.01)*np.exp(-x*11)*.45
    save("kick", room(at(at(1.8*thump(.45, 190, 48, .10), tin(260, .4), .003, .55), ram, .02, .8), .35, .2), .92)
    x = t(.12); beep = np.sign(np.sin(2*np.pi*1180*x))*.35*np.minimum(1, np.minimum(x, .12-x)/.006); out = np.zeros(int(.95*SR))
    for i in range(3): out = at(out, band(beep, 500, 4200), .02+i*.21, 1.0)
    x = t(.6); out = at(out, noise(.6, 90, 900)*np.minimum(1, x/.1)*np.minimum(1, (.6-x)/.08)*(1+.6*np.sin(2*np.pi*(22+30*x)*x)), 0, .5)
    save("tow", room(out, .4, .18), .7)

def workshop():
    """The isopod: a pump that takes a breath, plates that meet, and a hug nobody asked for."""
    x = t(.34); pump = band(np.sign(np.sin(2*np.pi*(70+190*x/.34)*x)), 120, 1500)*.30*np.minimum(1, x/.05)*np.minimum(1, (.34-x)/.02)
    crack = sum((at(np.zeros(int(.4*SR)), noise(.05, 700, 6000)*env(t(.05), .0004, .010), .004+k*.017, .9-.1*k) for k in range(6)))
    out = at(at(pump, 2.0*thump(.5, 150, 40, .12), .33, 1.0), tin(190, .5), .335, .5); out = at(out, crack, .33, .9)
    save("press", room(at(out, noise(.35, 2500, 9000)*np.exp(-t(.35)*12)*.25, .42, 1.0), .35, .2), .92)
    x = t(.75); breath = noise(.75, 150, 1800)*(x/.75)**2*np.minimum(1, (.75-x)/.03)*.9
    hum = band(np.sign(np.sin(2*np.pi*(60+50*x)*x)), 60, 700)*.25*np.minimum(1, x/.1)*np.minimum(1, (.75-x)/.05)
    save("hug", room(at(breath, hum, 0, 1.0), .4, .25), .8)

def fence():
    """The spiny lobster: it rasps with the root of its feeler, as the real one does, and then the lance slides out."""
    def rasp(sec, slow, fast):                # a pick over a file: every tooth is a click that rings in the shell
        out = np.zeros(int((sec+.08)*SR)); when = 0.0
        while when < sec:
            k = when/sec; tooth = noise(.014, 700, 5200)*env(t(.014), .0003, .0030)+.5*tin(520+60*rng.random(), .014)
            out = at(out, tooth, when, .35+.65*k); when += 1/(slow+(fast-slow)*k)*(1+.12*rng.standard_normal())
        return out
    def slide(sec): x = t(sec); return (noise(sec, 1800, 9500)*.5+sweep(sec, 900, 3400)*.20)*(x/sec)**1.5*np.minimum(1, (sec-x)/.012)
    def ring(sec, f): x = t(sec); return sum(np.sin(2*np.pi*f*k*x)*np.exp(-x*d)*g for k, d, g in ((1, 9, .5), (2.76, 13, .32), (5.4, 20, .2)))
    def stab(high): return at(at(1.5*thump(.30, 210, 60, .06), noise(.05, 1200, 9000)*env(t(.05), .0004, .010), 0, .9), ring(.45, high), .004, .5)
    save("lunge", room(at(at(rasp(.13, 60, 120)*.6, slide(.10), .15, .9), stab(1240), .25, 1.0), .35, .2), .9)
    save("skewer", room(at(at(at(rasp(.40, 34, 150), slide(.09), .40, 1.0), stab(1130), .47, 1.0), stab(860), .55, .9), .45, .22), .95)
    # It has long thin legs and no claws: the steps of the shrimp, lower, and over them those of the lobster from afar.
    def heard(name):
        with wave.open(os.path.join(OUT, name + ".wav")) as w: return np.frombuffer(w.readframes(w.getnframes()), "<i2")/32768.0
    def slower(x, k): return np.interp(np.arange(0, len(x)-1, k), np.arange(len(x)), x)
    for j in range(4):
        out = at(slower(heard(f"walk_shrimp{j}"), .84), slower(heard(f"walk_lobster{(j+1) % 4}"), 1.3), .026, .38)
        loud = min(.93/np.abs(out).max(), .86*np.linalg.norm(heard("step"))/np.linalg.norm(out)); cut = 300; out[-cut:] *= np.linspace(1, 0, cut)
        with wave.open(os.path.join(OUT, f"walk_spiny{j}.wav"), "wb") as w: w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((out*loud*32767).astype("<i2").tobytes())

def natural(name, sig, peak, rms_db):
    """Keep the recorded transients intact; these cues need no waveshaping."""
    sig = np.asarray(sig, float).copy()
    sig[-400:] *= np.linspace(1, 0, 400)
    sig *= min(peak / np.max(np.abs(sig)), 10 ** (rms_db / 20) / np.sqrt(np.mean(sig * sig)))
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((sig * 32767).astype("<i2").tobytes())

def local_recording(name):
    with wave.open(os.path.join(OUT, name + ".wav")) as w:
        assert w.getnchannels() == 1 and w.getframerate() == SR
        return np.frombuffer(w.readframes(-1), "<i2") / 32768.0

def texture(sig, lo, hi, rms):
    sig = band(sig, lo, hi)
    return sig * rms / max(np.sqrt(np.mean(sig * sig)), 1e-8)

def outboard():
    """Hydrophone recording of a departing motorboat, water cavitation and a small motor starting under load."""
    harbor = recording(249755, "f102d3440ba883a63561bda33c7ea6663d01798fb24237d09f7da3b3eb89cd09")
    for i, start in enumerate((35.8, 36.9, 38.0)):
        x = t(.76)
        shape = np.minimum(1, x/.065) * np.clip((.76-x)/.18, 0, 1)**1.4
        # Preserve the irregular blade and water sound in the real recording.
        wake = cut(harbor, start, start+.76, .07)
        wake = texture(np.pad(wake, (0, max(0, len(x)-len(wake))))[:len(x)], 110, 5100, .15)
        phase = 2*np.pi*np.cumsum(24+42*(1-np.exp(-x/.085))*np.clip((.76-x)/.18, 0, 1))/SR
        bearing = .032*np.sin(phase)+.055*np.sin(2*phase)+.020*np.sin(4*phase)
        rotor = (0.82+.18*np.cos(2*phase)) * wake
        servo = texture(local_recording(f"motor{i}"), 180, 4000, .055)
        water = texture(local_recording(f"bubble{i}")[:len(x)], 400, 4600, .050)
        water *= np.sin(np.pi*x/.76)**2
        out = at((rotor+bearing+water)*shape, servo, .012, .8)[:len(x)]
        cue = room(out, .10, .055, 2800)
        natural(f"propeller{i}", cue, .90, -19.0)
        if i == 0: natural("propeller", cue, .90, -19.0)

def recoil():
    """Real spring-loaded lever, a spring catch and a damped steel stop."""
    lever = recording(94127, "ccb35e9bf81114b01c5f2dea996c64ac5450f5ed0999b142c04829c65c0bdf29")
    spring = recording(667279, "db52b882dfc8990368e0c0ad2b8808cdbfed981927a53aba38cba193e2fd28f5")
    for i, start in enumerate((.11, 1.26, 4.42)):
        x = t(.45)
        # Slowing the lever slightly makes it feel like a larger mechanism.
        snap = cut(lever, .055, .38, .08)
        snap = np.interp(np.arange(0, len(snap)-1, .82+.04*i), np.arange(len(snap)), snap)
        catch = texture(cut(spring, start, start+.18, .04), 500, 7000, .105)
        stop = texture(local_recording(f"clang{i}")[:int(.26*SR)], 160, 4200, .085)
        body = .16*thump(.45, 160, 64, .060)
        out = at(body, texture(snap, 170, 6800, .19), 0.0)
        out = at(out, catch, .008, .85)
        out = at(out, stop, .088, .65)[:len(x)]
        out *= np.minimum(1, (.45-x)/.055)
        cue = room(out, .12, .055, 3500)
        natural(f"catapult{i}", cue, .90, -21.5)
        if i == 0: natural("catapult", cue, .90, -21.5)

def subwoofer():
    """The bass box: one note of something electric that drops, and a cone that rattles enough to be heard on a laptop."""
    x = t(.36); way = 2*np.pi*np.cumsum(60+55*np.exp(-x/.025))/SR
    cone = sum(g*np.sin(h*way)*env(x, .003, d) for h, g, d in ((2, .40, .075), (3, .28, .065), (5, .14, .045), (7, .24, .055), (9, .16, .035)))
    save("bass", room((np.sin(way)*env(x, .004, .085)+cone)*np.minimum(1, (.36-x)/.04), .12, .05, 1400), .80)

def recording(number, sha):
    """A CC0 recording from freesound.org: SOUNDS=/folder/with/{number}.mp3, the public HQ previews (see zdroje.md).
    Needs afconvert of macOS."""
    source = os.path.join(os.environ["SOUNDS"], f"{number}.mp3")
    assert hashlib.sha256(open(source, "rb").read()).hexdigest() == sha, f"another recording: {number}"
    with tempfile.TemporaryDirectory() as folder:
        plain = os.path.join(folder, "plain.wav")
        subprocess.run(["afconvert", "-f", "WAVE", "-d", f"LEI16@{SR}", "-c", "1", source, plain], check=True)
        with wave.open(plain) as w: return np.frombuffer(w.readframes(-1), "<i2")/32768

def cut(x, start, end, fade=.02):
    x = x[int(start*SR):int(end*SR)].copy(); n = len(x); i = np.arange(n)
    x *= np.minimum(1, i/60)*np.minimum(1, (n-i)/(fade*SR)); return x/np.max(np.abs(x))

def plumber():
    """The plunger: a toy cannon and a rod in the air (186950 by ReadeOnly), then a real plunger (164683)
    and a suction cup (386885 by michorvath) grab hold of something."""
    shot = cut(recording(186950, "63730e66693e4cff2541a49fd180c5bdc57242ed46f9dcb4b5ac5478eb4bf70e"), .055, .30, .10)
    x = t(.30); rush = noise(.30, 500, 3800)*np.minimum(1, x/.03)*np.exp(-x/.075)
    save("plunger", at(at(np.zeros(1), shot, 0, 1.0), rush, .012, .85), .80)
    bell = cut(recording(164683, "defb4ff71d83534c44f0cd8cf06e0845b9a036cd0b64eb5ee2312c4f404d34da"), .245, .46, .06)
    lips = cut(recording(386885, "aa612cc000f53ddc0009b90211b8e5e24086eb469d4025f852258c62b557bcec"), .205, .36, .05)
    save("suck", at(at(np.zeros(1), bell, 0, 1.0), lips, .018, .60), .80)

def cafe():
    """The espresso: a real slurp (freesound.org 568043 by benkenart, CC0) and a cup put down on its saucer."""
    x = recording(568043, "bb1fc769b44d077eee12ed057a71c8a2d213587ce35cc528ba801f080d710d98")
    x = x[int(.46*SR):int(1.13*SR)].copy(); n = len(x)
    loud = np.sqrt(np.convolve(x*x, np.ones(1800)/1800, "same"))
    x *= (loud+.012)**-.45      # its quiet beginning has to be heard under the music, too
    x *= np.minimum(1, np.arange(n)/900)*np.minimum(1, (n-np.arange(n))/1400); x /= np.max(np.abs(x))
    china = sum(g*np.sin(2*np.pi*q*t(.32))*env(t(.32), .001, d) for q, g, d in ((2350, .45, .07), (3820, .30, .05), (5600, .16, .03)))
    save("slurp", at(x, room(china, .10, .06, 5000), .74, .42), .80)

def tunnel():
    """The langoustine: tweezers, a dive into the sand with a way out of it, and ten light legs."""
    pinch = np.zeros(len(t(.45)))
    for when, f, g in ((.015, 2100, 1.0), (.092, 2650, .85)):
        tooth = noise(.025, 2800, 11000)*env(t(.025), .0003, .003)+.22*tin(f, .025)*np.exp(-t(.025)/.004)
        pinch = at(pinch, tooth, when, g)
    save("pinch", at(pinch, bar(1680, .24, .45)*env(t(.24), .0005, .048), .18, .38), .65)
    x = t(.55); k = x/.55
    sand = (noise(.55, 1800, 8500)*(1-k)**2+noise(.55, 500, 3000)*.65)*env(x, .015, .27)*(1-k)
    for i in range(24):
        when = rng.random()*.50
        sand = at(sand, noise(.025, 1000, 7500)*env(t(.025), .0005, .005), when, (.5+.5*rng.random())*(1-when/.55)**1.4)
    out = at(np.zeros(len(t(1.4))), sand, 0)
    x = t(.20); out = at(out, noise(.20, 180, 650)*np.sin(np.pi*x/.20)**2, .55, .10)
    x = t(.65); burst = noise(.65, 900, 8500)*env(x, .004, .085)+.85*thump(.65, 280, 95, .075)+.22*thump(.65, 560, 190, .035)
    for i in range(18): burst = at(burst, noise(.025, 1500, 8000)*env(t(.025), .0005, .006), .025+rng.random()**1.5*.40, .35*rng.random())
    save("burrow", at(out, burst, .75), .80)      # comes out at 0.75 s, as in battle_view
    with wave.open(os.path.join(OUT, "step.wav")) as w: step = np.frombuffer(w.readframes(w.getnframes()), "<i2")/32768.0
    for j in range(4):
        out = np.zeros(len(t(.22)))
        for i in range(6):
            leg = noise(.022, 1800, 8500)*env(t(.022), .0004, .0035)+.15*tin(1300+500*rng.random(), .022)*np.exp(-t(.022)/.005)
            out = at(out, leg, .005+i*.027+rng.random()*.006, .6+.4*rng.random())
        natural(f"walk_scampi{j}", out, .40, 20*np.log10(.55*np.linalg.norm(step)/np.sqrt(len(out))))

only = os.environ.get("ONLY", "fx,machines,ambience,stage,yard,workshop,fence,outboard,recoil,subwoofer,plumber,cafe,tunnel").split(",")
if "fx" in only: effects()
if "machines" in only: machines()
if "ambience" in only: ambience()
if "stage" in only: stage()
if "yard" in only: yard()
if "workshop" in only: workshop()
if "fence" in only: fence()
if "outboard" in only: outboard()
if "recoil" in only: recoil()
if "subwoofer" in only: subwoofer()
if "plumber" in only and "SOUNDS" in os.environ: plumber()
if "cafe" in only and "SOUNDS" in os.environ: cafe()
if "tunnel" in only: tunnel()
print("AUDIO DONE", ",".join(only))
