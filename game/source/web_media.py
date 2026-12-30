"""Puts the pictures and loops of the web page, the readme and the store together from the shots of the teaser.

  FILM=<film> ONLY=film game/source/teaser/build.sh table en_table saw fall boom kanji boss giant crab shrimp tear reef vents garden wreck mud title
  OUT=<art> Godot --path . -s res://game/source/web_art.gd            the workshop, 60 pictures
  OUT=<store> Godot --path . -s res://game/source/store_art.gd        posters; store_drill.gd makes drill_cs.png and drill_en.png
  python game/source/web_media.py <film> <art> <store> [art hero steps stills readme store posters]

Needs Pillow and <film>/encode and <film>/logo.png as build.sh makes them.
"""
import glob, os, re, subprocess, sys, wave
from PIL import Image

FILM, ART, STORE = sys.argv[1:4]
WHAT = sys.argv[4:] or ["art", "hero", "steps", "stills", "readme", "store"]      # posters only when asked: a weld may blind the picture
BIOMES = ("reef", "vents", "garden", "wreck", "mud")
WEB, DOCS, SHOP = "docs/web/", "docs/", "dist/store-podklady/"


def marks(shot):
    log = open(f"{FILM}/{shot}/log.txt").read()
    found = {}
    for n, what in re.findall(r"MARK (\d+) (\w+)", log): found.setdefault(what, int(n))
    return found, int(re.search(r"RATE (\d+)", log)[1])


def still(shot, mark, sec):
    """The picture so many seconds after a mark, so that a new film may be a little longer."""
    found, rate = marks(shot)
    return Image.open(f"{FILM}/{shot}/f{found[mark] + round(sec * rate):08d}.png").convert("RGB")


def save(image, path, width, quality=84):
    image.resize((width, width * image.height // image.width), Image.LANCZOS).save(path, quality=quality)


def floors(pictures):
    """Two sea beds above, three below."""
    sheet = Image.new("RGB", (1280, 600))
    for i, one in enumerate(pictures):
        w, h, x, y = (640, 360, i * 640, 0) if i < 2 else (427, 240, (i - 2) * 427, 360)
        sheet.paste(one.resize((w, h), Image.LANCZOS), (x, y))
    sheet.save(DOCS + "dna.jpg", quality=86)


def loop(shot, mark, a, b, fade=12):
    frames = [still(shot, mark, a + i / 30) for i in range(round((b - a) * 30) + fade)]
    n = len(frames) - fade
    return [Image.blend(frames[n + i], frames[i], i / fade) if i < fade else frames[i] for i in range(n)]      # its end melts into its beginning


def clip(path, frames, w, h, rate):
    silent = f"{FILM}/silent-{os.path.basename(path)}.wav"
    with wave.open(silent, "wb") as sound:
        sound.setnchannels(2); sound.setsampwidth(2); sound.setframerate(44100)
        sound.writeframes(b"\0\0\0\0" * int(44100 * len(frames) / 30))
    pipe = subprocess.Popen([f"{FILM}/encode", path, silent, str(w), str(h), "30", str(rate)], stdin=subprocess.PIPE)
    for one in frames: pipe.stdin.write(one.resize((w, h), Image.LANCZOS).convert("RGBA").tobytes("raw", "BGRA"))
    pipe.stdin.close()
    assert pipe.wait() == 0
    os.remove(silent)
    for left in glob.glob(path + ".sb-*"): os.remove(left)      # the encoder leaves its draft behind


if "art" in WHAT:
    for path in glob.glob(ART + "/*.png"):
        one = Image.open(path).crop((205, 264, 1225, 884)).resize((816, 496), Image.LANCZOS)
        one.save(f"{WEB}dilna/{os.path.basename(path)[:-4]}.webp", quality=80, method=6)
if "hero" in WHAT:
    frames = loop("title", "in", 0, 6, 20)
    clip(WEB + "dilna.mp4", frames, 1600, 900, 1900000)
    save(frames[0], WEB + "dilna.jpg", 1600, 82)
if "steps" in WHAT:
    for name, shot, mark, a, b, cover in [("urvi", "crab", "tear", -.7, 2.0, 1.1), ("nacvakni", "shrimp", "walk", -.1, 3.2, 2.6), ("shod", "fall", "slide", -.7, 1.5, 1.0)]:
        frames = loop(shot, mark, a, b)
        clip(f"{WEB}{name}.mp4", frames, 800, 450, 1300000)
        save(frames[int(cover * 30)], f"{WEB}{name}.jpg", 800, 80)
if "stills" in WHAT:
    for biome in BIOMES: save(still(biome, "in", 1.0), f"{WEB}{biome}.jpg", 800, 80)
    save(still("table", "in", 1.25), WEB + "tah.jpg", 1600)
    save(still("en_table", "in", 1.25), WEB + "tah-en.jpg", 1600)
    save(still("kanji", "in", 1.5), WEB + "sef.jpg", 1920, 82)
if "readme" in WHAT:
    save(still("table", "in", 1.25), DOCS + "ovladani.jpg", 1280, 86)
    save(still("boom", "slide", 0.03), DOCS + "tresk.jpg", 1280, 86)
    save(still("fall", "fall", 0.2), DOCS + "propast.jpg", 1280, 86)
    save(still("giant", "in", 0.0), DOCS + "sef.jpg", 1280, 90)
    floors([still(biome, "in", 1.0) for biome in BIOMES])
    title = still("title", "in", 2.0).convert("RGBA")
    logo = Image.open(FILM + "/logo.png").convert("RGBA")
    title.alpha_composite(logo.resize((998, 998 * logo.height // logo.width), Image.LANCZOS), (82, 142))
    save(title.convert("RGB"), DOCS + "titul.jpg", 1280, 90)
    frames = [still("tear", "act", -0.25 + i * 0.025).resize((800, 450), Image.LANCZOS) for i in range(59)]
    frames[0].save(DOCS + "urvi.webp", save_all=True, append_images=frames[1:], duration=50, loop=0, quality=62, method=6)
if "store" in WHAT:
    for name, shot, mark, sec in [("1-tah-cs", "table", "in", 1.25), ("1-tah-en", "en_table", "in", 1.25), ("2-pila", "saw", "burst", 0.22), ("3-propast", "fall", "fall", 0.27), ("4-sef", "boss", "in", 1.1), ("5-znak", "kanji", "in", 1.5), ("6-tresk", "boom", "slide", 0.03), ("7-dno", "garden", "in", 0.5)]:
        still(shot, mark, sec).save(f"{SHOP}snimek-{name}.png", optimize=True)
    for tongue in ("cs", "en"): Image.open(f"{STORE}/drill_{tongue}.png").convert("RGB").save(f"{SHOP}snimek-8-cviciste-{tongue}.png", optimize=True)
if "posters" in WHAT:
    for key, name in (("box", "ctverec-2160x2160"), ("poster", "plakat-1440x2160"), ("hero", "pozadi-3840x2160")): Image.open(f"{STORE}/{key}.png").save(f"{SHOP}{name}.png", optimize=True)
