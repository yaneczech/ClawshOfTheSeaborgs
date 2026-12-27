"""The itch.io cover (630x500) and the YouTube thumbnail (1280x720) from the scenes of covers.gd.

  OUT=<dir> RATE=60 Godot --path . --resolution 1920x1080 -s res://game/source/covers.gd
  Godot --headless --path . -s res://game/source/teaser/logo.gd -- <logo.png>
  python game/source/covers.py <dir> <logo.png> <where to>
"""
import sys
import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

SRC, LOGO, OUT = sys.argv[1:4]
INK, HOT, GOLD, AQUA = (8, 8, 24), (255, 64, 168), (255, 176, 32), (64, 224, 240)
logo = Image.open(LOGO).convert("RGBA")
logo = logo.crop(logo.getbbox())


def grade(image, middle, reach, roof):
    """Bright around the fighters, deep violet water everywhere else and above them, so that the words stand out."""
    w, h = image.size
    y, x = np.mgrid[0:h, 0:w]
    far = np.hypot((x / w - middle[0]) / reach[0], (y / h - middle[1]) / reach[1])
    lit = np.clip(1.35 - far, 0.0, 1.0)
    lit = (lit * lit * (3 - 2 * lit))[..., None]
    pixels = np.asarray(ImageEnhance.Color(image).enhance(1.18), float)
    deep = pixels * np.array([0.34, 0.26, 0.62]) + np.array([10, 2, 26])
    pixels = deep + (pixels - deep) * lit
    top = np.clip(1.0 - (y / h) / roof, 0.0, 1.0)[..., None]
    return Image.fromarray(np.clip(pixels * (1.0 - 0.55 * top), 0, 255).astype("uint8"))


def put(image, sign, wide, at):
    sign = sign.resize((wide, wide * sign.height // sign.width), Image.LANCZOS)
    shade = Image.new("RGBA", image.size)
    shade.paste(INK + (255,), at, sign.split()[3])
    image.alpha_composite(shade.filter(ImageFilter.GaussianBlur(image.width / 70)))
    image.alpha_composite(sign, at)
    return sign.height


def words(line, size, ink):
    """Letters like those of the logo: leaning, with a thick dark edge and a pink side."""
    font = ImageFont.truetype("game/assets/fonts/SairaCondensed-Black.ttf", size)
    box = font.getbbox(line)
    edge, side = size // 11, size // 16
    room = (box[2] + edge * 6, box[3] + edge * 6)
    face = Image.new("L", room)
    ImageDraw.Draw(face).text((edge * 2, edge * 2), line, 255, font)
    fat = Image.new("L", room)
    ImageDraw.Draw(fat).text((edge * 2, edge * 2), line, 255, font, stroke_width=edge)
    out = Image.new("RGBA", room)
    for step in range(side + 1): out.paste(INK + (255,), (step, step), fat)
    out.paste(HOT + (255,), (side, side), face)
    out.paste(ink + (255,), (0, 0), face)
    lean = 0.16
    out = out.transform((room[0] + int(room[1] * lean), room[1]), Image.AFFINE, (1, lean, -room[1] * lean, 0, 1, 0), Image.BICUBIC)
    out = out.rotate(3, Image.BICUBIC, expand=True)
    return out.crop(out.getbbox())


cover = Image.open(SRC + "/cover.png").convert("RGB")
wide = round(1080 * 630 / 500)
left = 210
cover = grade(cover.crop((left, 0, left + wide, 1080)), (0.52, 0.76), (0.62, 0.50), 0.7).convert("RGBA")
put(cover, logo, round(wide * 0.86), (round(wide * 0.07), 32))
cover.convert("RGB").resize((630, 500), Image.LANCZOS).filter(ImageFilter.UnsharpMask(1, 60, 2)).save(OUT + "/itch-cover-630x500.png")
cover.convert("RGB").resize((1260, 1000), Image.LANCZOS).save(OUT + "/itch-cover-1260x1000.png")

thumb = grade(Image.open(SRC + "/thumb.png").convert("RGB"), (0.51, 0.74), (0.66, 0.50), 0.7).convert("RGBA")
for line, size, ink, at in [("RIP IT OFF.", 176, (255, 255, 255), (56, 30)), ("HIT THEM WITH IT.", 176, GOLD, (56, 204))]:
    sign = words(line, size, ink)
    thumb.alpha_composite(sign, at)
put(thumb, logo, 530, (1340, 44))
thumb.convert("RGB").resize((1280, 720), Image.LANCZOS).filter(ImageFilter.UnsharpMask(1, 60, 2)).save(OUT + "/youtube-en-1280x720.jpg", quality=93)
