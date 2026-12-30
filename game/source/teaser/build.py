"""Cuts the recorded shots into the teaser: picture, titles, sounds of the game and its music. See build.sh.
LANGUAGE=en python build.py <folder with shots> <logo.png> <encoder> <out.mp4>        (needs numpy and Pillow)
TALL=1 cuts the upright one for a phone from shots filmed upright.
SHORT=1 cuts a short one of what is new in this version, wide or TALL.
STILLS=<file.jpg> makes only a sheet of every cut, HITS=<file.jpg> only the frames around every blow."""
import math, os, re, subprocess, sys, wave
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

FILM, LOGO, ENCODER, OUT = sys.argv[1:5]
TALL = os.environ.get("TALL") == "1"
SHORT = os.environ.get("SHORT") == "1"
W, H, FPS, SR = (1080, 1920, 60, 44100) if TALL else (1920, 1080, 60, 44100)
BEAT = 60/120        # of every song
TONGUE = os.environ.get("LANGUAGE", "cs")
FONT = "game/assets/fonts/SairaCondensed-Black.ttf"
WORDS = {
    "cs": {"calm": "Na dně moře býval klid.", "motor": "Pak si humr koupil motorovku.", "tear": "Urvi", "snap": "Nacvakni", "fall": "Shoď", "reel": "Přicucni se", "toss": "Přehoď", "dart": "Udeř a uplav", "bass": "Přidej basy", "cafe": "Dej si kafe", "table": "Každý tah vidíš předem", "bang": "Třesk!",
        "came": "A pak přišel…", "boss": "Šéf", "floors": "5 mořských den", "mud": "Krabukičó", "crew": "9 korýšů", "gear": "16 modulů", "campaign": "Kampaň", "drill": "Cvičiště", "net": "Přes internet",
        "motto": "Urvi soupeři klepeto a pusť se s ním do něj.", "where": "Mac, Windows a Linux",
        "news": "Co je nového na dně?", "newfloor": "Nové dno", "hired": "Šéf v\u00a0posádce", "drills": "43 cvičení", "out": "Verze 0.7 je venku."},
    "en": {"calm": "The sea bed used to be quiet.", "motor": "Then the lobster bought a chainsaw.", "tear": "Rip", "snap": "Snap on", "fall": "Shove", "reel": "Latch on", "toss": "Toss", "dart": "Hit and run", "bass": "Turn it up", "cafe": "Grab a coffee", "table": "See every move before you make it", "bang": "Tantrum!",
        "came": "And then came…", "boss": "The boss", "floors": "5 sea beds", "mud": "Crabukicho", "crew": "9 crustaceans", "gear": "16 modules", "campaign": "Campaign", "drill": "Training", "net": "Play online",
        "motto": "Rip off your rival’s claw. Then hit them with it.", "where": "Mac, Windows and Linux",
        "news": "What’s new on the sea bed?", "newfloor": "New sea bed", "hired": "Recruit the boss", "drills": "43 drills", "out": "Version 0.7 is out."},
}[TONGUE]
# Ink, paper and neon of the logo; a loud title is coloured like its claw.
INK, PLUM, NEON, AQUA = (8, 7, 20), (160, 24, 122), (255, 46, 160), (34, 226, 255)
CLAW, ICE, HOT = ((255, 90, 31), (255, 178, 31)), ((255, 255, 255), (126, 232, 242)), ((255, 70, 150), (255, 150, 70))

# Every cut: the shot, its beats, what happens when, words and blows.
#   times:  (beat, mark in the log, seconds after it); in between the film runs faster or slower to fit
#   words:  (first beat, last beat, which, size, colour, x, y)
#   blows:  (beat, how hard); the picture jumps, shakes and tears its colours apart
# In the tall picture every word stands in the middle and in one height, above what the phone writes over the film.
MID, LOW = W/2, 1290 if TALL else 905
OPEN = [
    ("calm", 6, [(0, "in", 0), (6, "in", 2.65)], [(.7, 5.8, "calm", 88, None, MID, 880)], []),
    ("motor", 6, [(0, "in", .3), (3, "in", 1.6), (6, "in", 2.9)], [(.4, 5.9, "motor", 88, None, MID, 880)], [(3, .5)]),
]
# The song goes in sentences of 32 beats and so does the fight: the picture turns a page where the music does.
FIGHT = [
    # 1: what one does here; the box comes with the second half
    ("tear", 4, [(0, "tear", -.72), (1.6, "tear", -.06), (2, "tear", 0), (2.7, "tear", .2), (4, "tear", 1.0)], [(2, 4, "tear", 330, CLAW, 560, LOW)], [(0, .5), (2, 1)]),
    ("snap", 1.5, [(0, "snap", -.12), (1, "snap", .38), (1.5, "snap", .5)], [(1, 1.5, "snap", 290, CLAW, MID, LOW)], [(1, .6)]),
    ("snap", 2.5, [(0, "hurt", -.27), (.5, "hurt", -.03), (1.2, "hurt", .12), (2.5, "hurt", .75)], [(0, 2.4, "snap", 290, CLAW, MID, LOW)], [(.5, 1)]),
    ("fall", 4, [(0, "slide", -.64), (1, "slide", -.16), (2, "slide", .12), (4, "slide", 1.25)], [(1, 3.8, "fall", 330, CLAW, 560, LOW)], [(1, 1)]),
    ("reel", 4, [(0, "attack", .02), (1, "walk", -.12), (2, "hurt", 0), (4, "hurt", 1.0)], [(.5, 3.8, "reel", 290, CLAW, MID, LOW)], [(2, 1)]),
    # Here the song has the word: no sounds of the game, and the box beats with it.
    ("bass", 8, [(0, "in", 0), (8, "in", 4.0)], [(0, 7.8, "bass", 290, HOT, MID, LOW)], [(0, .7), (4, .5)]),
    ("toss", 4, [(0, "hurt", -.35), (1, "slide", 0), (2.6, "slide", .75), (4, "slide", 1.5)], [(1, 3.8, "toss", 330, CLAW, 1200, LOW)], [(1, 1)]),
    ("dart", 4, [(0, "attack", .05), (1, "tear", -.03), (1.6, "tear", .12), (2, "away", 0), (4, "away", 1.1)], [(1, 3.8, "dart", 270, CLAW, MID, LOW)], [(1, 1)]),
    # 2: the song takes a breath, time for coffee, for a look at the game and around; its last bar rises to the giant
    ("cafe", 4, [(0, "walk", -.1), (1, "use", 0), (4, "use", 1.7)], [(1, 3.8, "cafe", 250, ICE, MID, LOW)], [(1, .4)]),
    ("table", 8, [(0, "in", .02), (5, "hurt", -.1), (6, "hurt", .25), (8, "hurt", 1.2)], [(.4, 7.7, "table", 118, ICE, MID, 890)], [(5, .6)]),
    # Four floors in a hurry, the new one takes its time.
    ("reef", 2, [(0, "in", .2), (2, "in", 1.4)], [(0, 2, "floors", 210, ICE, MID, LOW)], [(0, .5)]),
    ("vents", 2, [(0, "in", .2), (2, "in", 1.4)], [(-2, 2, "floors", 210, ICE, MID, LOW)], []),
    ("garden", 2, [(0, "in", .2), (2, "in", 1.4)], [(-4, 2, "floors", 210, ICE, MID, LOW)], []),
    ("wreck", 2, [(0, "in", .2), (2, "in", 1.4)], [(-6, 1.9, "floors", 210, ICE, MID, LOW)], []),
    ("mud", 4, [(0, "in", 0), (4, "in", 2.2)], [(0, 4, "mud", 290, HOT, MID, LOW)], [(0, .8)]),
    ("burrow", 4, [(0, "walk", .1), (1.3, "walk", .62), (2, "out", -.1), (3, "tear", -.03), (3.4, "tear", .1), (4, "tear", .45)], [(-4, 1.2, "mud", 290, HOT, MID, LOW)], [(3, .9)]),
    ("kanji", 4, [(0, "in", 0), (4, "in", 2.2)], [(.5, 3.8, "came", 100, None, MID, 930)], []),
    # 3: the climax, up to the last blow of the song, which is the logo
    ("boss", 4, [(0, "in", .12), (4, "in", 2.2)], [(0, 3.9, "boss", 370, HOT, MID, 880)], [(0, 1.3)]),
    ("plow", 4, [(0, "hurt", -.6), (1, "hurt", -.1), (1.7, "hurt", .08), (4, "hurt", 1.3)], [(1, 3.8, "bang", 330, HOT, MID, LOW)], [(1, 1.2)]),
    ("crew", 6, [(0, "in", .4), (6, "in", 4.6)], [(0, 5.9, "crew", 210, ICE, MID, LOW)], [(0, .5)]),
    ("gear", 4, [(0, "in", .4), (4, "in", 3.0)], [(0, 3.9, "gear", 210, ICE, MID, LOW)], [(0, .5)]),
    ("press", 4, [(0, "hurt", -.9), (1, "hurt", -.3), (2, "hurt", 0), (4, "hurt", .7)], [(0, 3.9, "campaign", 250, CLAW, MID, LOW)], [(2, .9)]),
    ("lunge", 4, [(0, "tear", -.55), (1, "tear", -.2), (2, "tear", 0), (4, "tear", .7)], [(0, 3.9, "drill", 250, CLAW, MID, LOW)], [(2, .9)]),
    ("code", 2, [(0, "in", .15), (2, "in", 1.25)], [(0, 2, "net", 185, CLAW, 1265, LOW+20)], [(0, .4)]),
    ("chat", 4, [(0, "in", .2), (1, "hurt", -.06), (2, "walk", .1), (4, "chain", .75)], [(-2, 3.9, "net", 185, CLAW, 1265, LOW+20)], [(1, .8)]),
]
# One song from beginning to end, "Under the fight" from the soundtrack: from which second and how many beats.
# Its sentences begin at 80.12, 96.12, 112.12 (the breath), 128.12 (the climax) and 144.12 (the climax said again), and at 160.12
# it ends by itself. What is left out is only what it says twice: a half of the first pair and one of the two climaxes.
LEAD, LOUD = 74.12, .72
SONG, LAST = [(80.12, 16), (104.12, 48), (144.12, 32)], 160.12
SILENT = {"bass"}    # the song plays alone
END = 5.4            # seconds of the last picture
if SHORT:            # what is new and nothing else, for those who know the game; rewrite it with every version
    OPEN = [("kanji", 4, [(0, "in", 0), (4, "in", 2.2)], [(0, 3.9, "news", 100, None, MID, 930)], [])]
    FIGHT = [
        ("code", 3, [(0, "in", .15), (3, "in", 1.6)], [(0, 3, "net", 185, CLAW, 1265, LOW+20)], [(0, 1)]),
        ("chat", 5, [(0, "in", .2), (1, "hurt", -.06), (2.5, "walk", .1), (5, "chain", .9)], [(-3, 4.9, "net", 185, CLAW, 1265, LOW+20)], [(1, .8)]),
        ("mud", 3, [(0, "in", 0), (3, "in", 1.8)], [(0, 3, "newfloor", 290, HOT, MID, LOW)], [(0, .8)]),
        ("burrow", 5, [(0, "walk", .1), (1.5, "walk", .62), (2.5, "out", -.1), (4, "tear", -.03), (4.4, "tear", .1), (5, "tear", .45)], [(0, 2, "mud", 290, HOT, MID, LOW)], [(4, .9)]),
        ("boss", 4, [(0, "in", .12), (4, "in", 2.2)], [(0, 3.9, "hired", 290, HOT, MID, LOW)], [(0, 1.3)]),
        ("lunge", 4, [(0, "tear", -.55), (1, "tear", -.2), (2, "tear", 0), (4, "tear", .7)], [(0, 3.9, "drills", 290, CLAW, MID, LOW)], [(2, .9)]),
    ]
    SONG, LEAD, END = [(144.12, 16), (156.12, 8)], 142.12, 4.4

# What is small in a shot is looked at from nearer: this part of it fills the picture.
NEAR = {"chat": (0, 270, 1440, 1080)}

class Shot:
    """Where on the disk a moment of a shot is."""
    seen = {}
    def __init__(self, name):
        self.near = NEAR.get(name); self.at = f"{FILM}/{TONGUE}_{name}" if os.path.isdir(f"{FILM}/{TONGUE}_{name}") else f"{FILM}/{name}"
        log = open(self.at+"/log.txt").read()
        self.rate = int(re.search(r"RATE (\d+)", log)[1]); self.marks = {}
        for n, what in re.findall(r"MARK (\d+) (\w+)", log): self.marks.setdefault(what, int(n)/self.rate)
        self.count = len([f for f in os.listdir(self.at) if f.endswith(".png")])
    def frame(self, sec):
        im = Image.open(f"{self.at}/f{min(self.count-1, max(0, round(sec*self.rate))):08d}.png").convert("RGB")
        if self.near and not TALL: im = im.crop(self.near).resize((W, H), Image.BICUBIC)
        if TALL and self.at.endswith("code"): return pile(im)
        return stand(im, (345, 200, 1225, 1080) if self.at.endswith("chat") else (440, 0, 1480, 1080)) if TALL and im.width > im.height else im
def stand(im, part):
    """The game as it is played is wide: the middle of the table, and the same out of focus around it."""
    around = im.crop((656, 0, 1264, 1080)).resize((W//8, H//8), Image.BOX).filter(ImageFilter.GaussianBlur(5)).point(lambda v: int(v*.42)).resize((W, H), Image.BICUBIC)
    table = im.crop(part).resize((W, round((part[3]-part[1])*W/(part[2]-part[0]))), Image.BICUBIC)
    top = 170
    around.paste(NEON, (0, top-5, W, top+table.height+5)); around.paste(table, (0, top))
    return around
def pile(im):
    """The page with the code has two columns: one over the other."""
    whole = im.crop((1812, 0, 1920, 1080)).resize((W, H), Image.BICUBIC)
    for box, top in (((110, 40, 960, 520), 150), ((960, 170, 1810, 650), 780)):
        whole.paste(im.crop(box).resize((W, round((box[3]-box[1])*W/(box[2]-box[0]))), Image.BICUBIC), (0, top))
    return whole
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
    def wide(one): return max(font.getlength(line) for line in one.split("\n"))
    room = W-(190 if TALL else 260)
    if TALL and wide(text) > room*(1.75 if tones else 1):      # in two lines where one would be small
        words = text.split(" ")
        halves = ["\n".join((" ".join(words[:k]), " ".join(words[k:]))) for k in range(1, len(words))]
        if halves: text = min(halves, key=wide)
    while (tones or TALL) and wide(text) > room: size = int(size*.95); font = ImageFont.truetype(FONT, size)
    text = text.replace("\u00a0", " ")      # it only kept a small word from the end of a line
    how = {"font": font, "align": "center", "spacing": int(size*(-.12 if tones else .05))}
    box = [int(v) for v in ImageDraw.Draw(Image.new("L", (1, 1))).multiline_textbbox((0, 0), text, **how)]
    pad = int(size*.35)+20
    area = (box[2]-box[0]+2*pad, box[3]-box[1]+2*pad)
    face = Image.new("L", area); ImageDraw.Draw(face).multiline_text((pad-box[0], pad-box[1]), text, fill=255, **how)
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
for part in (OPEN, FIGHT):
    if part is FIGHT: drop = now
    for name, beats, times, words, blows in part:
        c = Cut(); c.name, c.shot, c.part, c.a, c.b = name, shot(name), part, now, now+beats*BEAT
        c.x = [now+t*BEAT for t, _, _ in times]; c.y = [c.shot.marks[mark]+sec for _, mark, sec in times]
        if c.y[-1]*c.shot.rate > c.shot.count: sys.exit(f"{name} is short: {c.y[-1]:.2f} s of {c.shot.count/c.shot.rate:.2f}")
        c.words = [(now+f*BEAT, now+t*BEAT, which, size) + ((MID, LOW+190 if name in ("table", "code", "chat") else LOW) if TALL else (x, y)) for f, t, which, size, _, x, y in words]
        for _, _, which, size, tones, _, _ in words: letters.setdefault(which, title(WORDS[which], size, tones))
        c.blows = [(now+t*BEAT, hard) for t, hard in blows]
        cuts.append(c); now += beats*BEAT
hush = now
finale = round(now*FPS)
total = finale+round(END*FPS)
if abs(sum(n for _, n in SONG)*BEAT-(hush-drop)) > .01: sys.exit("the music and the fight differ in length: %.2f beats" % ((hush-drop)/BEAT))
print("drop %.2f, title %.2f, whole %.2f s" % (drop, now, total/FPS))
logo = Image.open(LOGO).convert("RGBA"); broad = 960 if TALL else 1060
logo = logo.resize((broad, round(broad*logo.height/logo.width)), Image.LANCZOS)
lines = [title(WORDS["out" if SHORT else "motto"], 60, None), title(WORDS["where"], 92, CLAW)]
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

WHIP = {"reef", "vents", "garden", "wreck", "mud", "crew", "gear"}
# Where the last picture has its logo and its lines, and how far apart these are.
SIGN, LINES, APART = ((MID, 430), (MID, 1430), 135) if TALL else ((610, 390), (610, 745), 105)
def picture(n):
    t = n/FPS
    if n >= finale:
        s = (n-finale)/FPS
        frame = struck(shot("title").frame(begin+s), s, 1.3)
        x = min(1.0, (s+1/FPS)/.13)
        stick(frame, logo, (SIGN[0]+9*math.sin(s*90)*math.exp(-s/.12), SIGN[1]), 1.0+1.1*(1-x)**2+.035*math.exp(-s/.3)*math.sin(s*24), min(1.0, x*2))
        for k, one in enumerate(lines):
            y = min(1.0, max(0.0, (s-.95-k*.44)/.16))
            stick(frame, one, (LINES[0]-(1-y)**2*160, LINES[1]+k*APART), 1.0, y)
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
    if n < 40 and not SHORT: frame = Image.blend(Image.new("RGB", (W, H)), frame, n/40)
    return frame

def surface(a):
    """The song as heard from the bottom: muffled and quiet, clearer and clearer until it falls in."""
    n = len(a); f = np.fft.rfftfreq(n, 1/SR); s = np.fft.rfft(a, axis=0); x = np.arange(n)/n
    layers = [np.fft.irfft(s/np.sqrt(1+(f/cut)**6)[:, None], n, axis=0) for cut in (160, 420, 1100, 3200)]+[a]
    place = np.interp(x, [0, .5, .8, 1], [0, 1.2, 2.6, 4]); out = np.zeros_like(a)
    for k, layer in enumerate(layers): out += layer*np.clip(1-np.abs(place-k), 0, 1)[:, None]
    return out*np.interp(x, [0, .6, 1], [.50, .60, .60])[:, None]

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
        if c.name in SILENT: continue
        lay(np.stack([np.interp(at, np.arange(len(a)), a[:, i]) for i in (0, 1)], 1), c.a, 1.0, .006, .05)
        for when, hard in c.blows:
            if hard >= .5 and c.part is FIGHT: lay(fx["thud"], when, .55*hard, .001)
            if hard >= 1: lay(fx["boom"], when, .28*hard, .001)
        if c.name in WHIP: lay(fx["whoosh"], c.a-.08, .35)
    lay(part(load_wav(A+"ambience.wav"), 2, drop+.3), 0, .55, 1.0, .3)
    # Blows push the music aside for a moment, as they do in the game.
    loud = np.sqrt(np.convolve((mix**2).mean(1), np.ones(882)/882, "same")); press = np.clip((loud-.10)/.35, 0, 1)
    held, fall = 0.0, math.exp(-441/SR/.16); aside = np.empty(len(press)//441+1)
    for k in range(len(aside)): held = max(press[min(len(press)-1, k*441)], held*fall); aside[k] = 1-.42*held
    aside = np.interp(np.arange(len(mix)), np.arange(len(aside))*441, aside)[:, None]
    struck_too, mix = mix, np.zeros_like(mix)
    song = load_wav(f"{FILM}/song.wav"); at = drop
    lay(surface(part(song, LEAD, drop+.01)), 0, LOUD, .5, .01)
    for first, beats in SONG:
        lay(part(song, first, beats*BEAT+.008), at, LOUD, .004, .008); at += beats*BEAT
    for c in cuts:
        if c.name in SILENT:      # it steps forward
            n = np.arange(len(mix))/SR; mix *= 1+.42*np.clip(np.minimum(n-c.a, c.b-n)/.06+1, 0, 1)[:, None]
    mix = mix*aside+struck_too
    lay(fx["ult"], drop-.05, .5)
    for name, gain in (("boom", .95), ("clang", .5), ("thud", .8)): lay(fx[name], now, gain, .001)
    lay(part(song, LAST, END), now, LOUD*1.35, .004, 1.2)      # it is fading there already
    lay(part(load_wav(shot("title").at+"/f.wav"), begin, END), now, .5, .3, 1.0)
    print("peak before the limiter %.2f" % np.abs(mix).max())
    mix = np.tanh(mix*1.25)*.93
    with wave.open(OUT+".wav", "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix*32767).astype("<i2").tobytes())

def sheet(picks, path, across):
    w, h = (216, 384) if TALL else (384, 216)
    if TALL: across *= 2
    small = Image.new("RGB", (w*across, h*-(-len(picks)//across)))
    for k, n in enumerate(picks): small.paste(picture(n).resize((w, h)), (k % across*w, k//across*h))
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
    return whole.convert("RGBA").tobytes("raw", "BGRA"), whole.resize((1280, 720), Image.LANCZOS).convert("RGBA").tobytes("raw", "BGRA") if n % 2 == 0 and not (TALL or SHORT) else None
if __name__ == "__main__":
    pipe = subprocess.Popen([ENCODER, OUT, OUT+".wav", str(W), str(H), str(FPS)], stdin=subprocess.PIPE)
    # The same for the page of the game: smaller, every other frame.
    web = None if TALL or SHORT else subprocess.Popen([ENCODER, OUT[:-4]+"-web.mp4", OUT+".wav", "1280", "720", str(FPS//2), "2300000"], stdin=subprocess.PIPE)
    with get_context("fork").Pool(8) as pool:
        for data, small in pool.imap(raw, range(total), 4):
            pipe.stdin.write(data)
            if small: web.stdin.write(small)
    pipe.stdin.close()
    if web: web.stdin.close()
    code = pipe.wait() or (web.wait() if web else 0); os.remove(OUT+".wav"); sys.exit(code)
