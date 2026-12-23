"""Turns the drawings of the ComicBubbles pack into shapes for the game: our colours, no English words.
python3 game/source/build_comics.py        (from the root of the project)"""
import math, re, pathlib
SOURCE = pathlib.Path("ComicBubbles/File/SVG")
TARGET = pathlib.Path("game/assets/comics")
WIDE = 640          # points; they are drawn at about half of that
INK, GOLD, DOTS, RED, PAPER, SHADE = "#0a1215", "#f2a316", "#ffc861", "#e8391b", "#f1f4ec", "#b5c4c2"
USUAL = {"#510b0b": INK, "#f4e25d": GOLD, "#f9a653": DOTS, "#d64441": RED, "#fff8f0": PAPER, "#eacaca": SHADE}
# name: (number in the pack, colours that differ)
SHAPES = {
    "tear": (21, {}),
    "crash": (28, {}),
    "stars": (3, {}),
    "bolts": (14, {}),
    "blow": (23, {}),
    "splash": (24, {}),
    "puff": (1, {}),
    "flash": (9, {}),
    "swear": (26, {"#f4e25d": PAPER, "#f9a653": SHADE}),
    "what": (7, {}),
    "alarm": (19, {}),
}

# The balloon is ours: in the pack its fill lies beside its outline. An even oval, the tail at 56 % of the width.
BOX, MIDDLE, HALF, TAIL = (534, 342), (267, 140), (261, 134), ((238, 299, 284), 336)

def balloon(letters=()):
    (cx, cy), (rx, ry), ((left, tip, right), low) = MIDDLE, HALF, TAIL
    edge = lambda x: cy + ry * math.sqrt(1 - ((x - cx) / rx) ** 2)
    line = f"M{right},{edge(right):.1f}A{rx},{ry} 0 1 0 {left},{edge(left):.1f}L{tip},{low}Z"
    dots = []
    for row in range(40):
        for column in range(70):
            x, y = 8.6 * column + 4.3 * (row % 2), 8.6 * row
            if math.hypot((x - cx) / (rx - 12), (y - cy) / (ry - 12)) > 1: continue
            deep = math.hypot((x - cx + 62) / rx, (y - cy + 26) / ry) - 1      # a crescent low on the right
            if deep > 0.03: dots.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{min(2.7, 1.0 + deep * 11):.1f}" fill="{SHADE}"/>')
    return [f'<path d="{line}" fill="{PAPER}"/>', *dots, *letters, f'<path d="{line}" fill="none" stroke="{INK}" stroke-width="7" stroke-linejoin="round"/>']

def letters(paths):
    """What is written in the balloon of the pack, without the balloon."""
    outline = max((p for p in paths[1:] if "#510b0b" in p), key=reach)
    return [p for p in paths[1:] if "#f9a653" not in p and p != outline]

def reach(path):
    """How far to the left an outline starts: the balloon is wider than any letter on it."""
    return len(path) if starts(path) < 60 or starts(path) > 470 else 0

def starts(path): return float(re.search(r'(?:d="M|points=")\s*(-?[\d.]+)', path)[1])

TARGET.mkdir(exist_ok=True)
for name, (number, other) in SHAPES.items():
    text = (SOURCE / f"Asset {number}.svg").read_text()
    paths = re.findall(r"<(?:path|polygon|circle|ellipse|rect)[^>]*/>", text)
    if name == "swear": paths = balloon(['<g transform="translate(267 140) scale(0.86) translate(-267 -140)">', *letters(paths), "</g>"])
    x, y, w, h = map(float, re.search(r'viewBox="([^"]*)"', text)[1].split())
    body = "\n".join(paths)
    for old, new in {**USUAL, **other}.items(): body = body.replace(old, new)
    (TARGET / f"{name}.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{WIDE}" height="{WIDE * h / w:.0f}" viewBox="{x} {y} {w} {h}">\n{body}\n</svg>\n')
(TARGET / "say.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="{WIDE}" height="{WIDE * BOX[1] / BOX[0]:.0f}" viewBox="0 0 {BOX[0]} {BOX[1]}">\n' + "\n".join(balloon()) + "\n</svg>\n")
print(len(SHAPES) + 1, "shapes")
