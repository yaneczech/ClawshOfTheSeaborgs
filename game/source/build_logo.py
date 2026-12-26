"""Builds the logo of the game from the drawing in source/logo/ (predloha.svg, radek.svg): the letters stay as they were drawn,
and the W is a claw that opens downwards: two fingers with teeth.
python3 game/source/build_logo.py            (writes assets/logo.svg, or TO=<file>, and source/logo/ikona.svg)"""
import math, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.environ.get("TO", os.path.join(HERE, "../assets/logo.svg"))
INK, PAPER, AQUA, HOT, DEEP, GOLD, EMBER, NEON = "#080714", "#ffffff", "#7fe9f2", "#ff3fb0", "#a3167c", "#ffb01f", "#ff5a1f", "#19e6ff"
BOX = (1400, 680)
SCALE = 24.6
DEPTH = (15, 17)                     # how far the letters stand out

art = open(os.path.join(HERE, "logo/predloha.svg")).read()
groups = re.findall(r"<g>(.*?)</g>", art, re.S)
word = re.findall(r' d="([^"]+)"', groups[0])            # C L A S H
jaws = ["M" + "L".join(re.findall(r"\S+ \S+", p)) + "Z" for p in re.findall(r'points="([^"]+)"', groups[2])]

# Teeth on the inner side of both fingers.
def teeth(a, b, many, long):
    (ax, ay), (bx, by) = a, b
    size = math.hypot(bx - ax, by - ay)
    out = (-(by - ay) / size * long, (bx - ax) / size * long)
    at = lambda t: (ax + (bx - ax) * t, ay + (by - ay) * t)
    points = [(ax - out[0] * 0.4, ay - out[1] * 0.4), a]          # the root reaches into the finger
    for i in range(many):
        x, y = at((i + 0.45) / many)
        points += [(x + out[0], y + out[1]), at((i + 1) / many)]
    points.append((bx - out[0] * 0.4, by - out[1] * 0.4))
    return "M" + "L".join("%.3f %.3f" % p for p in points) + "Z"
jaws += [teeth((28.33, 9.92), (26.53, 14.03), 3, -0.70), teeth((29.685, 9.92), (29.74, 14.03), 3, 0.70)]
# The second line has a drawing of its own; only its O is uneven there, so both come from the first drawing.
under = [(d, "") for d in re.findall(r' d="([^"]+)"', open(os.path.join(HERE, "logo/radek.svg")).read())]
for index, aside in [(0, 0.0), (9, 5.65)]:
    under[index] = (re.findall(r' d="([^"]+)"', groups[1])[0 if index == 0 else 8], "translate(%s 0) scale(.898) translate(0 -17.43)" % aside)
UNDER = "translate(.75 18.62) scale(1.025 1.04)"

def path(d, move="", **look):
    return '<path d="%s"%s%s/>' % (d, ' transform="%s"' % move if move else "", "".join(' %s="%s"' % (k.replace("_", "-"), v) for k, v in look.items()))

def both(fill_word, fill_jaws, fill_under, edge, thick, aside=(0, 0)):
    """The whole logo once, moved aside by this many pixels."""
    look = {"stroke": edge, "stroke_width": "%.3f" % (thick / SCALE), "stroke_linejoin": "round"} if thick else {}
    out = ['<g transform="translate(%.3f %.3f)">' % (aside[0] / SCALE, aside[1] / SCALE)]
    if fill_under: out += ['<g transform="%s">' % UNDER] + [path(d, m, fill=fill_under, **look) for d, m in under] + ["</g>"]
    if fill_word: out += [path(d, fill=fill_word, **look) for d in word]
    if fill_jaws: out += [path(d, fill=fill_jaws, **look) for d in jaws]
    return out + ["</g>"]

def dots(clip, color, top, bottom, step=0.50, most=0.27):
    """Printed dots growing from top to bottom; the other way round when top is the lower one."""
    out = ['<g clip-path="url(#%s)" fill="%s">' % (clip, color)]
    for row in range(200):
        y = row * step * 0.5
        far = (y - top) / (bottom - top)
        if y > 17 or far < 0: continue
        r = min(1.0, far) * most + 0.03
        d = ""
        for column in range(int(54 / step)):
            x = column * step + (step * 0.5 if row % 2 else 0)
            if clip == "jaws" and not 23.5 < x < 37: continue
            d += "M%.2f %.2fa%.3f %.3f 0 1 0 %.3f 0a%.3f %.3f 0 1 0 -%.3f 0Z" % (x - r, y, r, r, 2 * r, r, r, 2 * r)
        out.append('<path d="%s"/>' % d)
    return out + ["</g>"]

svg = ['<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" viewBox="0 0 %d %d">' % (BOX[0] * 1.5, BOX[1] * 1.5, *BOX), "<defs>"]
svg += ['<clipPath id="word">'] + [path(d) for d in word] + ["</clipPath>", '<clipPath id="jaws">'] + [path(d) for d in jaws] + ["</clipPath>", "</defs>"]
svg.append('<g transform="translate(700 326) rotate(-3) scale(%s) translate(-26.1 -10.9)">' % SCALE)
# One dark block under everything, a cold edge at the upper left, then the sides, then the faces.
svg += both(INK, INK, INK, INK, 40, (DEPTH[0] * 0.5, DEPTH[1] * 0.5))
svg += both(NEON, NEON, None, NEON, 13, (-7, -5))
svg += both(INK, INK, INK, INK, 13)
for i in range(10, 0, -1):
    tone = DEEP if i > 4 else HOT
    svg += both(tone, tone, None, tone, 3, (DEPTH[0] * i / 10, DEPTH[1] * i / 10))
for i in range(5, 0, -1): svg += both(None, None, HOT, HOT, 1, (7 * i / 5, 8 * i / 5))
svg += both(INK, INK, INK, INK, 11)
svg += both(PAPER, GOLD, PAPER, "", 0)
svg += dots("word", AQUA, 6.6, 12.0)
svg += dots("jaws", EMBER, 13.5, 0.0)          # the claw is dark above and light at its teeth
svg += ["</g>", "</svg>"]
open(OUT, "w").write("\n".join(svg) + "\n")
print("LOGO", os.path.getsize(OUT) // 1024, "kB")

# --- the icon: the claw alone; build_app_icon.gd makes the pictures of it ----------
size, turn = 37.5, -3
MIDDLE = 534                     # its weight lies to the left, so that it looks centred only here
plate = 'x="100" y="100" width="824" height="824" rx="186"'
def claw(fill, edge, thick, x=0.0, y=0.0):
    return ['<g transform="translate(%.3f %.3f)">' % (x / size, y / size)] + [path(d, fill=fill, stroke=edge, stroke_width="%.3f" % (thick / size), stroke_linejoin="round") for d in jaws] + ["</g>"]
top, low, print_, seen = "#0f6f8f", "#07142e", AQUA, .30
# The same printed dots as in the logo, growing towards the bottom.
grid = ""
for row in range(40):
    y = 90 + row * 22
    far = max(0.0, (y - 330) / 600)
    for column in range(20):
        x = 90 + column * 44 + (22 if row % 2 else 0)
        if far > 0: grid += "M%.1f %da%.1f %.1f 0 1 0 %.1f 0a%.1f %.1f 0 1 0 -%.1f 0Z" % (x - far * 15, y, far * 15, far * 15, far * 30, far * 15, far * 15, far * 30)
out = ['<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024"><defs>',
    '<linearGradient id="sea" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % (top, low),
    '<linearGradient id="hot" gradientUnits="userSpaceOnUse" x1="0" y1="3" x2="0" y2="15"><stop offset="0" stop-color="%s"/><stop offset="1" stop-color="%s"/></linearGradient>' % (EMBER, GOLD),
    '<clipPath id="in"><rect %s/></clipPath></defs><rect %s fill="url(#sea)"/>' % (plate, plate),
    '<g clip-path="url(#in)"><path d="%s" fill="%s" fill-opacity="%s"/></g>' % (grid, print_, seen),
    '<g transform="translate(%s 504) rotate(%s) scale(%s) translate(-30.3 -8.3)">' % (MIDDLE, turn, size)]
out += claw(INK, INK, 64, 12, 14) + claw(NEON, NEON, 30, -13, -9) + claw(INK, INK, 26)
for i in range(12, 0, -1): out += claw(DEEP if i > 5 else HOT, DEEP if i > 5 else HOT, 6, 30 * i / 12, 34 * i / 12)
out += claw(INK, INK, 24) + claw("url(#hot)", "none", 0)
out += ["</g>", '<rect x="107" y="107" width="810" height="810" rx="180" fill="none" stroke="#2ff2dc" stroke-width="14"/></svg>']
open(os.path.join(HERE, "logo/ikona.svg"), "w").write("\n".join(out) + "\n")
