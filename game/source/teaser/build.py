"""Cuts the recorded shots into the teaser: picture, titles, sounds of the game and its music. See build.sh.
LANGUAGE=en python build.py <folder with shots> <logo.png> <encoder> <out.mp4>        (needs numpy and Pillow)
STILLS=<file.jpg> makes only a sheet of every cut, HITS=<file.jpg> only the frames around every blow."""
import math, os, re, subprocess, sys, wave
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

FILM, LOGO, ENCODER, OUT = sys.argv[1:5]
W, H, FPS, SR = 1920, 1080, 60, 44100
BEAT = 60/120        # of every song
TONGUE = os.environ.get("LANGUAGE", "cs")
FONT = "game/assets/fonts/SairaCondensed-Black.ttf"
WORDS = {
    "cs": {"calm": "Na dně moře býval klid.", "motor": "Pak si humr koupil motorovku.", "tear": "Urvi", "snap": "Nacvakni", "fall": "Shoď", "table": "Každý tah vidíš předem", "bang": "Třesk!",
        "came": "A pak přišel…", "boss": "Šéf", "floors": "4 mořská dna", "crew": "5 korýšů", "gear": "12 modulů", "campaign": "Kampaň", "drill": "Cvičiště", "net": "Hra po síti",
        "motto": "Urvi soupeři klepeto a pusť se s ním do něj.", "where": "Mac a Windows"},
    "en": {"calm": "The sea floor used to be quiet.", "motor": "Then the lobster bought a chainsaw.", "tear": "Rip", "snap": "Snap on", "fall": "Shove", "table": "See every move before you make it", "bang": "Tantrum!",
        "came": "And then came…", "boss": "The boss", "floors": "4 sea floors", "crew": "5 crustaceans", "gear": "12 modules", "campaign": "Campaign", "drill": "Training", "net": "Network game",
        "motto": "Rip off your rival’s claw. Then hit them with it.", "where": "Mac and Windows"},
}[TONGUE]
# Ink, paper and neon of the logo; a loud title is coloured like its claw.
INK, PLUM, NEON, AQUA = (8, 7, 20), (160, 24, 122), (255, 46, 160), (34, 226, 255)
CLAW, ICE, HOT = ((255, 90, 31), (255, 178, 31)), ((255, 255, 255), (126, 232, 242)), ((255, 70, 150), (255, 150, 70))

# Every cut: the shot, its beats, what happens when, words and blows.
#   times:  (beat, mark in the log, seconds after it); in between the film runs faster or slower to fit
#   words:  (first beat, last beat, which, size, colour, x, y)
#   blows:  (beat, how hard); the picture jumps, shakes and tears its colours apart
MID, LOW = W/2, 905
OPEN = [
    ("calm", 6, [(0, "in", 0), (6, "in", 2.65)], [(.7, 5.8, "calm", 88, None, MID, 880)], []),
    ("motor", 6, [(0, "in", .3), (3, "in", 1.6), (6, "in", 2.9)], [(.4, 5.9, "motor", 88, None, MID, 880)], [(3, .5)]),
]
FIGHT = [
    ("tear", 4, [(0, "tear", -.72), (1.6, "tear", -.06), (2, "tear", 0), (2.7, "tear", .2), (4, "tear", 1.0)], [(2, 4, "tear", 330, CLAW, 560, LOW)], [(0, .5), (2, 1)]),
    ("snap", 2, [(0, "snap", -.12), (1, "snap", .38), (2, "snap", .55)], [(1, 2, "snap", 290, CLAW, MID, LOW)], [(1, .6)]),
    ("snap", 4, [(0, "hurt", -.45), (1, "hurt", -.03), (1.8, "hurt", .1), (4, "hurt", 1.3)], [(0, 3.8, "snap", 290, CLAW, MID, LOW)], [(1, 1)]),
    ("fall", 4, [(0, "slide", -.64), (1, "slide", -.16), (2, "slide", .12), (4, "slide", 1.25)], [(1, 3.8, "fall", 330, CLAW, 560, LOW)], [(1, 1)]),
    ("saw", 4, [(0, "hurt", -.85), (2, "hurt", -.03), (2.7, "hurt", .1), (4, "hurt", .8)], [], [(2, 1)]),
    ("table", 6, [(0, "in", .1), (4, "hurt", -.1), (6, "hurt", .9)], [(.4, 5.7, "table", 118, ICE, MID, 890)], [(4, .6)]),
    ("plow", 4, [(0, "hurt", -.6), (1, "hurt", -.1), (1.7, "hurt", .08), (4, "hurt", 1.3)], [(1, 3.8, "bang", 330, HOT, MID, LOW)], [(1, 1.2)]),
    ("boom", 2, [(0, "hurt", -.62), (1, "hurt", -.18), (1.5, "hurt", .0), (2, "hurt", .25)], [], [(1, 1.2)]),
    ("upper", 2, [(0, "hurt", -.55), (1, "hurt", -.12), (2, "hurt", .3)], [], [(1, 1.2)]),
    # The music holds its breath for a bar and falls in again with the giant.
    ("kanji", 4, [(0, "in", 0), (4, "in", 2.2)], [(.5, 3.8, "came", 100, None, MID, 930)], []),
    ("boss", 4, [(0, "in", .12), (4, "in", 2.2)], [(0, 3.9, "boss", 370, HOT, MID, 880)], [(0, 1.3)]),
    ("reef", .5, [(0, "in", 0), (.5, "in", .4)], [(0, .5, "floors", 210, ICE, MID, LOW)], [(0, .5)]),
    ("vents", .5, [(0, "in", 0), (.5, "in", .4)], [(-.5, .5, "floors", 210, ICE, MID, LOW)], [(0, .3)]),
    ("garden", .5, [(0, "in", 0), (.5, "in", .4)], [(-1, .5, "floors", 210, ICE, MID, LOW)], [(0, .3)]),
    ("wreck", .5, [(0, "in", 0), (.5, "in", .4)], [(-1.5, .5, "floors", 210, ICE, MID, LOW)], [(0, .3)]),
    ("crew", 3, [(0, "in", -.1), (3, "in", 1.25)], [(0, 2.9, "crew", 230, ICE, MID, LOW)], [(0, .5)]),
    ("gear", 3, [(0, "in", -.1), (3, "in", 1.4)], [(0, 2.9, "gear", 230, ICE, MID, LOW)], [(0, .5)]),
    ("hammer", 1, [(0, "hurt", -.28), (.5, "hurt", -.08), (1, "hurt", .12)], [(0, 1, "campaign", 250, CLAW, MID, LOW)], [(.5, .9)]),
    ("torch", 1, [(0, "hurt", -.3), (1, "hurt", .22)], [(-1, 1, "campaign", 250, CLAW, MID, LOW)], [(0, .6)]),
    ("eel", 1, [(0, "hurt", -.12), (1, "hurt", .3)], [(0, 1, "drill", 250, CLAW, MID, LOW)], [(0, .9)]),
    ("hook", 1, [(0, "hurt", -.12), (1, "hurt", .4)], [(-1, 1, "drill", 250, CLAW, MID, LOW)], [(0, .6)]),
    ("mortar", 1, [(0, "hurt", -.12), (1, "hurt", .3)], [(0, 1, "net", 250, CLAW, MID, LOW)], [(0, .9)]),
    ("whirl", 1, [(0, "hurt", -.14), (1, "hurt", .25)], [(-1, 1, "net", 250, CLAW, MID, LOW)], [(0, .9)]),
    ("tear", .5, [(0, "tear", -.02), (.5, "tear", .16)], [], [(0, .9)]),
    ("fall", .5, [(0, "slide", -.14), (.5, "slide", .06)], [], [(0, .9)]),
    ("upper", .5, [(0, "hurt", -.13), (.5, "hurt", .06)], [], [(0, .9)]),
    ("boom", .5, [(0, "hurt", -.17), (.5, "hurt", .02)], [], [(0, 1.2)]),
]
LAST = [("duck", 4, [(0, "in", -.35), (4, "in", 1.41)], [], [])]      # not a sound but one
# music_boss under the fight: from which second and how many beats. Both times it falls in with all it has.
DROP, SONG = 48.09, [(48.09, 32), (110.09, 24)]
END = 5.4            # seconds of the last picture

class Shot:
    """Where on the disk a moment of a shot is."""
    seen = {}
    def __init__(self, name):
        self.at = f"{FILM}/{TONGUE}_{name}" if os.path.isdir(f"{FILM}/{TONGUE}_{name}") else f"{FILM}/{name}"
        log = open(self.at+"/log.txt").read()
        self.rate = int(re.search(r"RATE (\d+)", log)[1]); self.marks = {}
        for n, what in re.findall(r"MARK (\d+) (\w+)", log): self.marks.setdefault(what, int(n)/self.rate)
        self.count = len([f for f in os.listdir(self.at) if f.endswith(".png")])
    def frame(self, sec): return Image.open(f"{self.at}/f{min(self.count-1, max(0, round(sec*self.rate))):08d}.png").convert("RGB")
def shot(name):
    if name not in Shot.seen: Shot.seen[name] = Shot(name)
    return Shot.seen[name]

def load_wav(path):
    with wave.open(path) as w:
        deep = w.getsampwidth() == 2
        a = np.frombuffer(w.readframes(w.getnframes()), "<i2" if deep else "<i4").reshape(-1, w.getnchannels())[:, :2]/(32768 if deep else 2**31)
        if w.getnchannels() == 1: a = np.repeat(a, 2, 1)
        rate = w.getframerate()
    if rate == SR: return a
    t = np.arange(int(len(a)*SR/rate))*rate/SR
    return np.stack([np.interp(t, np.arange(len(a)), a[:, i]) for i in (0, 1)], 1)

def blend(two, height, width):
    ramp = np.clip((np.linspace(0, 1, height)-.25)/.5, 0, 1)[:, None, None]
    return Image.fromarray(np.broadcast_to((np.array(two[0])*(1-ramp)+np.array(two[1])*ramp).astype(np.uint8), (height, width, 3)).copy())

def title(text, size, tones):
    """Without tones a plain caption, with them letters of the logo: leaning, with ink, depth and a neon edge."""
    text = text.upper()
    font = ImageFont.truetype(FONT, size)
    while tones and font.getlength(text) > W-260: size = int(size*.95); font = ImageFont.truetype(FONT, size)
    box = font.getbbox(text)
    pad = int(size*.35)+20
    area = (box[2]-box[0]+2*pad, box[3]-box[1]+2*pad)
    face = Image.new("L", area); ImageDraw.Draw(face).text((pad-box[0], pad-box[1]), text, font=font, fill=255)
    if not tones:
        im = Image.new("RGBA", area, INK+(0,)); dark = face.filter(ImageFilter.GaussianBlur(size*.10)).point(lambda v: min(255, int(v*2.2)))
        im.paste(INK, (0, 0), dark); im.paste((244, 242, 255), (0, 0), face)
        return im
    lean = .17
    face = face.transform(area, Image.AFFINE, (1, lean, -lean*area[1]/2, 0, 1, 0), Image.BICUBIC)
    def fat(mask, by): return mask.filter(ImageFilter.GaussianBlur(by*.55)).point(lambda v: max(0, min(255, (v-14)*9)))
    def moved(mask, x, y): return ImageChops.offset(mask, int(x), int(y))
    line, deep = max(3, size*.022), max(4, int(size*.055))
    rim = fat(face, line)
    body = rim
    for k in range(1, deep+1): body = ImageChops.lighter(body, moved(rim, k, k*.8))
    im = Image.new("RGBA", area, INK+(0,))
    im.paste(INK, (0, 0), fat(body, line*1.6).filter(ImageFilter.GaussianBlur(1)))
    im.paste(AQUA, (0, 0), moved(rim, -line*1.3, -line*1.1))
    im.paste(PLUM, (0, 0), body)
    for k in range(1, max(2, deep//3)): im.paste(NEON, (0, 0), moved(rim, k, k*.8))
    im.paste(INK, (0, 0), rim)
    im.paste(blend(tones, area[1]-2*pad, area[0]).resize((area[0], area[1])), (0, 0), face)
    return im

def stick(frame, im, middle, scale=1.0, alpha=1.0, angle=0.0):
    if alpha <= 0: return
    if angle: im = im.rotate(angle, Image.BICUBIC, True)
    if scale != 1.0: im = im.resize((max(1, int(im.width*scale)), max(1, int(im.height*scale))), Image.BICUBIC)
    if alpha < 1.0: im = im.copy(); im.putalpha(im.getchannel("A").point(lambda v: int(v*alpha)))
    frame.paste(im, (int(middle[0]-im.width/2), int(middle[1]-im.height/2)), im)

# --- the plan: every cut in seconds of the film ---
class Cut: pass
cuts, now = [], 0.0
letters = {}
for part in (OPEN, FIGHT, LAST):
    if part is FIGHT: drop = now
    if part is LAST: hush = now
    for name, beats, times, words, blows in part:
        c = Cut(); c.name, c.shot, c.part, c.a, c.b = name, shot(name), part, now, now+beats*BEAT
        c.x = [now+t*BEAT for t, _, _ in times]; c.y = [c.shot.marks[mark]+sec for _, mark, sec in times]
        if c.y[-1]*c.shot.rate > c.shot.count: sys.exit(f"{name} is short: {c.y[-1]:.2f} s of {c.shot.count/c.shot.rate:.2f}")
        c.words = [(now+f*BEAT, now+t*BEAT, which, size, x, y) for f, t, which, size, _, x, y in words]
        for _, _, which, size, tones, _, _ in words: letters.setdefault(which, title(WORDS[which], size, tones))
        c.blows = [(now+t*BEAT, hard) for t, hard in blows]
        cuts.append(c); now += beats*BEAT
finale = round(now*FPS)
total = finale+round(END*FPS)
if abs(sum(n for _, n in SONG)*BEAT-(hush-drop)) > .01: sys.exit("the music and the fight differ in length: %.2f beats" % ((hush-drop)/BEAT))
print("drop %.2f, silence %.2f, title %.2f, whole %.2f s" % (drop, hush, now, total/FPS))
logo = Image.open(LOGO).convert("RGBA"); logo = logo.resize((1060, round(1060*logo.height/logo.width)), Image.LANCZOS)
lines = [title(WORDS["motto"], 60, None), title(WORDS["where"], 92, CLAW)]
begin = shot("title").marks["in"]

def struck(frame, since, hard):
    """What a blow does to the picture: a jump closer, a shake, the colours apart, a flash."""
    if since > .5: return frame
    near = 1+.11*hard*math.exp(-since/.10)
    sway = 26*hard*math.exp(-since/.11)
    x, y = sway*math.sin(since*95+1), sway*.7*math.cos(since*78)
    w, h = W/near, H/near
    left, top = min(W-w, max(0, (W-w)/2+x*.5)), min(H-h, max(0, (H-h)/2+y*.5))
    frame = frame.resize((W, H), Image.BILINEAR, (left, top, left+w, top+h))
    apart = int(16*hard*math.exp(-since/.08))
    if apart:
        r, g, b = frame.split()
        frame = Image.merge("RGB", (ImageChops.offset(r, apart, 0), g, ImageChops.offset(b, -apart, 0)))
        frame = frame.crop((apart, 0, W-apart, H)).resize((W, H), Image.BILINEAR)
    if since < .05 and hard >= .9: frame = Image.blend(frame, Image.new("RGB", (W, H), "white"), .5-since*8)
    return frame

def smear(frame, much, way):
    """A whip of the camera from one floor to the next."""
    small = max(8, int(W/(1+much*40)))
    return ImageChops.offset(frame, int(way*much*500), 0).resize((small, H), Image.BOX).resize((W, H), Image.BICUBIC)

def bars(frame, tall):
    if tall > 0: frame.paste((0, 0, 0), (0, 0, W, int(tall))); frame.paste((0, 0, 0), (0, H-int(tall), W, H))

WHIP = {"reef", "vents", "garden", "wreck", "crew", "gear"}
def picture(n):
    t = n/FPS
    if n >= finale:
        s = (n-finale)/FPS
        frame = struck(shot("title").frame(begin+s), s, 1.3)
        x = min(1.0, (s+1/FPS)/.13)
        stick(frame, logo, (610+9*math.sin(s*90)*math.exp(-s/.12), 390), 1.0+1.1*(1-x)**2+.035*math.exp(-s/.3)*math.sin(s*24), min(1.0, x*2))
        for k, one in enumerate(lines):
            y = min(1.0, max(0.0, (s-.95-k*.44)/.16))
            stick(frame, one, (610-(1-y)**2*160, 745+k*105), 1.0, y)
        if s < .10: frame = Image.blend(Image.new("RGB", (W, H), "white"), frame, .15+s*8.5)
        if s > END-.6: frame = Image.blend(frame, Image.new("RGB", (W, H)), min(1.0, (s-END+.6)/.55))
        return frame
    k = max(i for i, c in enumerate(cuts) if round(c.a*FPS) <= n)
    c = cuts[k]
    frame = c.shot.frame(float(np.interp(t, c.x, c.y)))
    loud = c.part is FIGHT
    if loud:      # breathes with the kick
        near = 1+.014*math.exp(-((t-drop) % BEAT)/.09)
        frame = frame.resize((W, H), Image.BILINEAR, ((W-W/near)/2, (H-H/near)/2, (W+W/near)/2, (H+H/near)/2))
    if c.name in WHIP:
        if t-c.a < .05: frame = smear(frame, 1-(t-c.a)/.05, -1)
        elif c.b-t < .05: frame = smear(frame, 1-(c.b-t)/.05, 1)
    hits = [(t-at, hard) for at, hard in c.blows if t >= at-.5/FPS]
    if hits: frame = struck(frame, max(0, hits[-1][0]), hits[-1][1])
    # The film opens as a quiet one, with bars; the drop tears them away.
    if c.part is OPEN: bars(frame, 118)
    elif t-drop < .16: bars(frame, 118*(1-(t-drop)/.16)**2)
    for first, last, which, size, x, y in c.words:
        if not first-.5/FPS <= t < last: continue
        im, i = letters[which], max(0, t-first)
        if size <= 100: stick(frame, im, (x, y), 1.0, min(1, i/.25, (last-t)/.12))
        else:
            z = min(1.0, (i+1/FPS)/.10)
            over = .05*math.exp(-i/.12)*math.sin(i*32)
            shake = 14*math.exp(-i/.09)
            stick(frame, im, (x+shake*math.sin(i*110), y+shake*math.cos(i*93)), 1.0+.9*(1-z)**2+over+.03*i, min(1.0, z*2), 2.5)
    if n < 40: frame = Image.blend(Image.new("RGB", (W, H)), frame, n/40)
    return frame

def tune(name): return np.fromfile(f"{FILM}/{name}.raw", "<f4").reshape(-1, 2)      # from tunes.gd

def sound():
    mix = np.zeros((round(total/FPS*SR), 2))
    def lay(a, at, gain=1.0, into=.012, out=.04):
        a = a.copy()*gain; i = max(0, round(at*SR)); a = a[:len(mix)-i]
        for k, sec in ((0, into), (1, out)):
            m = min(len(a), int(sec*SR)); ramp = np.linspace(0, 1, m)[:, None]
            if k == 0: a[:m] *= ramp
            else: a[len(a)-m:] *= ramp[::-1]
        mix[i:i+len(a)] += a
    def part(a, start, sec): return a[round(start*SR):round((start+sec)*SR)]
    A = "game/assets/audio/"
    fx = {name: load_wav(A+name+".wav") for name in ("boom", "clang", "whoosh", "thud", "ult")}
    for c in cuts:      # slower film sounds lower, as it should
        a = load_wav(c.shot.at+"/f.wav")
        t = np.arange(round((c.b-c.a+.05)*SR))/SR+c.a
        at = np.interp(t, c.x, c.y)*SR
        lay(np.stack([np.interp(at, np.arange(len(a)), a[:, i]) for i in (0, 1)], 1), c.a, 1.5 if c.part is LAST else 1.0, .006, .05)
        for when, hard in c.blows:
            if hard >= .5 and c.part is FIGHT: lay(fx["thud"], when, .55*hard, .001)
            if hard >= 1: lay(fx["boom"], when, .28*hard, .001)
        if c.name in WHIP: lay(fx["whoosh"], c.a-.08, .35)
    lay(part(load_wav(A+"ambience.wav"), 2, drop+.3), 0, .55, 1.0, .3)
    lay(part(load_wav(A+"ambience.wav"), 9, now-hush+.1), hush, .4, .05, .1)
    # Blows push the music aside for a moment, as they do in the game.
    loud = np.sqrt(np.convolve((mix**2).mean(1), np.ones(882)/882, "same")); press = np.clip((loud-.10)/.35, 0, 1)
    held, fall = 0.0, math.exp(-441/SR/.16); aside = np.empty(len(press)//441+1)
    for k in range(len(aside)): held = max(press[min(len(press)-1, k*441)], held*fall); aside[k] = 1-.42*held
    aside = np.interp(np.arange(len(mix)), np.arange(len(aside))*441, aside)[:, None]
    struck_too, mix = mix, np.zeros_like(mix)
    song = tune("music_boss"); at = drop
    lay(part(song, DROP-2, 2.01), drop-2, .8, .5, .01)      # the breath before the first of them
    for first, beats in SONG:
        lay(part(song, first, beats*BEAT+.008), at, .8, .004, .008); at += beats*BEAT
    mix = mix*aside+struck_too
    lay(fx["ult"], drop-.05, .5)
    for name, gain in (("boom", .95), ("clang", .5), ("thud", .8)): lay(fx[name], now, gain, .001)
    lay(part(tune("music_menu"), 48.085, END), now, .72, .004, 1.2)
    lay(part(load_wav(shot("title").at+"/f.wav"), begin, END), now, .5, .3, 1.0)
    print("peak before the limiter %.2f" % np.abs(mix).max())
    mix = np.tanh(mix*1.25)*.93
    with wave.open(OUT+".wav", "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix*32767).astype("<i2").tobytes())

def sheet(picks, path, across):
    small = Image.new("RGB", (384*across, 216*-(-len(picks)//across)))
    for k, n in enumerate(picks): small.paste(picture(n).resize((384, 216)), (k % across*384, k//across*216))
    small.save(path, quality=88)
if os.environ.get("STILLS"):
    sheet([round((c.a+(c.b-c.a)*x)*FPS) for c in cuts for x in ((.25, .8) if c.b-c.a > 1 else (.5,))]+[finale+k for k in (2, 8, 40, 200)], os.environ["STILLS"], 5); sys.exit()
if os.environ.get("HITS"):
    sheet([round(at*FPS)+k for c in cuts for at, hard in c.blows if hard >= .6 for k in (-3, 0, 2, 5, 14)], os.environ["HITS"], 5); sys.exit()
sound()
if os.environ.get("SOUND"): sys.exit()
from multiprocessing import get_context
def raw(n):
    whole = picture(n)
    return whole.convert("RGBA").tobytes("raw", "BGRA"), whole.resize((1280, 720), Image.LANCZOS).convert("RGBA").tobytes("raw", "BGRA") if n % 2 == 0 else None
if __name__ == "__main__":
    pipe = subprocess.Popen([ENCODER, OUT, OUT+".wav", str(W), str(H), str(FPS)], stdin=subprocess.PIPE)
    # The same for the page of the game: smaller, every other frame.
    web = subprocess.Popen([ENCODER, OUT[:-4]+"-web.mp4", OUT+".wav", "1280", "720", str(FPS//2), "2300000"], stdin=subprocess.PIPE)
    with get_context("fork").Pool(8) as pool:
        for data, small in pool.imap(raw, range(total), 4):
            pipe.stdin.write(data)
            if small: web.stdin.write(small)
    pipe.stdin.close(); web.stdin.close()
    code = pipe.wait() or web.wait(); os.remove(OUT+".wav"); sys.exit(code)
