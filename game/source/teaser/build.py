"""Cuts the recorded shots into the teaser: picture, titles, sounds of the game and its music. See build.sh.
python build.py <folder with shots> <logo.png> <encoder> <out.mp4>        (needs numpy and Pillow)
STILLS=<file.jpg> makes only a sheet with the middle of every cut."""
import os, re, subprocess, sys, wave
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

FILM, LOGO, ENCODER, OUT = sys.argv[1:5]
W, H, FPS, SR = 1920, 1080, 60, 44100
BEAT = 60/136        # of music_boss
FONT = "game/assets/fonts/SairaCondensed-Black.ttf"
PAPER, INK, HOT, AQUA, GOLD = "#f4f2ff", "#0b0a1a", "#ff2e88", "#2ff3e0", "#ffb01f"

# shot, mark in its log, frames after the mark, beats, title, size, colour
OPEN = [("calm", "in", 0, 7, "Na dně moře býval klid.", 92, PAPER), ("motor", "in", 0, 8, "Pak si humr koupil motorovku.", 92, PAPER)]
MAIN = [
    ("tear", "attack", 4, 8, "Urvi", 250, GOLD),
    ("snap", "act", 0, 7, "Nacvakni", 250, GOLD),
    ("fall", "act", 12, 5, "Shoď", 250, GOLD),
    ("table", "in", 0, 7, "Každý tah vidíš předem", 120, PAPER),
    ("plow", "bang", 0, 8, "Třesk!", 270, HOT),
    ("boom", "attack", -4, 5, "", 0, PAPER),
    ("upper", "attack", 0, 4, "", 0, PAPER),
    ("vents", "in", 0, 3, "4 mořská dna", 170, PAPER),
    ("garden", "in", 0, 3, "5 korýšů", 170, PAPER),
    ("wreck", "in", 0, 3, "12 modulů", 170, PAPER),
    ("reef", "in", 0, 3, "Kampaň i hra po síti", 170, PAPER),
    ("boss", "in", 20, 8, "A šéf", 210, HOT),
]
END = 5.6            # seconds of the last picture

def marks(shot):
    found = {}
    for n, what in re.findall(r"MARK (\d+) (\w+)", open(f"{FILM}/{shot}/log.txt").read()): found.setdefault(what, int(n))
    return found

def load_wav(path):
    with wave.open(path) as w:
        a = np.frombuffer(w.readframes(w.getnframes()), "<i2" if w.getsampwidth() == 2 else "<i4").reshape(-1, w.getnchannels())[:, :2] / (32768 if w.getsampwidth() == 2 else 2**31)
        if w.getnchannels() == 1: a = np.repeat(a, 2, 1)
        rate = w.getframerate()
    if rate == SR: return a
    t = np.arange(int(len(a)*SR/rate))*rate/SR
    return np.stack([np.interp(t, np.arange(len(a)), a[:, i]) for i in (0, 1)], 1)

def title(text, size, color):
    """Letters with an ink edge and two neon shadows, cropped to what is drawn."""
    font = ImageFont.truetype(FONT, size)
    text = text.upper()
    box = font.getbbox(text)
    pad = int(size*.35)+20
    area = (box[2]-box[0]+2*pad, box[3]-box[1]+2*pad)
    at = (pad-box[0], pad-box[1])
    glow = Image.new("RGBA", area); ImageDraw.Draw(glow).text(at, text, font=font, fill=INK, stroke_width=size//10, stroke_fill=INK)
    glow = glow.filter(ImageFilter.GaussianBlur(size*.09+4))
    im = Image.alpha_composite(glow, glow)
    off = max(3, size//32)
    for shift, tone in ((-off, AQUA), (off, HOT if color != HOT else GOLD)):
        one = Image.new("RGBA", area); ImageDraw.Draw(one).text((at[0]+shift, at[1]+off//2), text, font=font, fill=tone); im = Image.alpha_composite(im, one)
    one = Image.new("RGBA", area); ImageDraw.Draw(one).text(at, text, font=font, fill=color, stroke_width=max(2, size//60), stroke_fill=INK)
    return Image.alpha_composite(im, one)

def stick(frame, im, middle, scale=1.0, alpha=1.0):
    if alpha <= 0: return
    if scale != 1.0: im = im.resize((max(1, int(im.width*scale)), max(1, int(im.height*scale))), Image.LANCZOS)
    if alpha < 1.0:
        im = im.copy(); im.putalpha(im.getchannel("A").point(lambda v: int(v*alpha)))
    frame.paste(im, (int(middle[0]-im.width/2), int(middle[1]-im.height/2)), im)

# --- the plan: every cut in frames of the film ---
cuts, now = [], 0.0
for part in (OPEN, MAIN):
    if part is MAIN: drop = now
    for shot, mark, after, beats, text, size, color in part:
        a, b = round(now*FPS), round((now+beats*BEAT)*FPS)
        first = marks(shot)[mark]+after
        have = len([f for f in os.listdir(f"{FILM}/{shot}") if f.endswith(".png")])
        if first+b-a > have: sys.exit(f"{shot} is short: {first}+{b-a} of {have}")
        cuts.append((shot, first, a, b, title(text, size, color) if text else None, size)); now += beats*BEAT
finale = round(now*FPS)
total = finale+round(END*FPS)
print("drop %.2f, end of the fight %.2f, whole %.2f s" % (drop, now, total/FPS))
logo = Image.open(LOGO).convert("RGBA"); logo = logo.resize((1060, round(1060*logo.height/logo.width)), Image.LANCZOS)
lines = [title("Urvi soupeři klepeto a pusť se s ním do něj.", 64, PAPER), title("Mac a Windows", 46, GOLD)]
begin = marks("title")["in"]

def picture(n):
    if n >= finale:
        i = n-finale
        frame = Image.open(f"{FILM}/title/f{begin+i:08d}.png").convert("RGB")
        t = i/FPS
        x = min(1.0, t/.22)
        stick(frame, logo, (610, 400), 1.0+.35*(1-x)**2, x)
        for k, one in enumerate(lines): stick(frame, one, (610, 735+k*86), 1.0, min(1.0, max(0.0, (t-.9-k*.5)/.25)))
        if t < .12: frame = Image.blend(Image.new("RGB", (W, H), "white"), frame, t/.12)
        if t > END-.6: frame = Image.blend(frame, Image.new("RGB", (W, H)), min(1.0, (t-END+.6)/.55))
        return frame
    for shot, first, a, b, words, size in cuts:
        if a <= n < b: break
    i, left = n-a, b-n
    frame = Image.open(f"{FILM}/{shot}/f{first+i:08d}.png").convert("RGB")
    quiet = b <= round(drop*FPS)
    if words is not None:
        if quiet: stick(frame, words, (W/2, 930), 1.0, min(1, (i-14)/16, left/10))
        else:
            x = min(1.0, (i+1)/7)
            stick(frame, words, (W/2, 910 if size > 200 else 940), 1.0+.45*(1-x)**2, min(x, left/5))
    if quiet and n < 40: frame = Image.blend(Image.new("RGB", (W, H)), frame, n/40)
    # A flash on the drop and on every title that hits.
    if a == round(drop*FPS) and i < 5: frame = Image.blend(Image.new("RGB", (W, H), "white"), frame, .25+i*.15)
    return frame

def sound():
    mix = np.zeros((round(total/FPS*SR), 2))
    def lay(a, at, gain=1.0, into=.012, out=.04):
        a = a.copy()*gain; i = round(at*SR); a = a[:len(mix)-i]
        for k, sec in ((0, into), (1, out)):
            m = min(len(a), int(sec*SR)); ramp = np.linspace(0, 1, m)[:, None]
            if k == 0: a[:m] *= ramp
            else: a[len(a)-m:] *= ramp[::-1]
        mix[i:i+len(a)] += a
    def part(a, start, sec): return a[round(start*SR):round((start+sec)*SR)]
    for shot, first, a, b, _, _ in cuts:
        lay(part(load_wav(f"{FILM}/{shot}/f.wav"), first/FPS, (b-a)/FPS+.05), a/FPS, 1.0, .012, .05)
    A = "game/assets/audio/"
    lay(part(load_wav(A+"ambience.wav"), 2, drop+.3), 0, .55, 1.0, .3)
    lay(part(load_wav(A+"music_boss.wav"), 0, now-drop+.02), drop, .62, .002, .02)
    lay(load_wav(A+"ult.wav"), drop-.05, .6)
    for name, gain in (("boom", .9), ("clang", .5)): lay(load_wav(A+name+".wav"), now, gain, .001)
    lay(part(load_wav(A+"music_menu.wav"), 0, END-.3), now+.3, .6, .4, 1.2)
    lay(part(load_wav(f"{FILM}/title/f.wav"), begin/FPS, END), now, .5, .3, 1.0)
    loud = np.abs(mix).max()
    mix = np.tanh(mix*1.05)*.93
    print("peak before the limiter %.2f" % loud)
    with wave.open(OUT+".wav", "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix*32767).astype("<i2").tobytes())

if os.environ.get("STILLS"):
    picks = [k for _, _, a, b, _, _ in cuts for k in (a+(b-a)//3, b-(b-a)//5)]+[finale+20, finale+150]
    sheet = Image.new("RGB", (480*4, 270*-(-len(picks)//4)))
    for k, n in enumerate(picks): sheet.paste(picture(n).resize((480, 270)), (k % 4*480, k//4*270))
    sheet.save(os.environ["STILLS"], quality=88); sys.exit()
sound()
from multiprocessing import get_context
def raw(n): return picture(n).convert("RGBA").tobytes("raw", "BGRA")
if __name__ == "__main__":
    pipe = subprocess.Popen([ENCODER, OUT, OUT+".wav", str(W), str(H), str(FPS)], stdin=subprocess.PIPE)
    with get_context("fork").Pool(6) as pool:
        for data in pool.imap(raw, range(total), 4): pipe.stdin.write(data)
    pipe.stdin.close()
    code = pipe.wait(); os.remove(OUT+".wav"); sys.exit(code)
