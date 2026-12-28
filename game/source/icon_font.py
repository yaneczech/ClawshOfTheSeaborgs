"""The icons as a font to draw in, and back to the SVG the game reads.
python3 game/source/icon_font.py export     clawsh-ikony.glyphs -> assets/icons/*.svg, only those that changed
python3 game/source/icon_font.py make       the other way round; never over an existing font, delete it first
One unit of an icon is ten units of the font, so a tenth of a point survives. The square of 96 is the em."""
import math, plistlib, re, subprocess, sys
from datetime import datetime, timezone
from pathlib import Path

HERE = Path(__file__).resolve().parent
FONT = HERE / "clawsh-ikony.glyphs"
ICONS = HERE.parent / "assets/icons"
UNIT, EM = 10, 960
ORDER = ["shove", "blast", "snip", "roll", "punch", "bang", "plow", "boom", "whirl", "trade", "uppercut", "saw", "harpoon", "hammer", "torch", "eel", "mortar", "magnet", "bubble",
    "slap", "clap", "kick", "tow", "press", "hug", "lunge", "skewer", "brace", "stuck", "charger", "out", "fall", "swap", "undo", "wreckers", "abyss", "jelly", "kelp", "catapult", "coffee", "plunger"]

# A contour is a ring of (x, y, on) in the units of the font; two points that are not on it make a curve.

def read_svg(path):
    """Contours of every shape; a shape is filled by even and odd."""
    shapes = []
    for d in re.findall(r'<path[^>]*\bd="([^"]*)"', path.read_text()):
        shape, ring, at = [], [], (0.0, 0.0)
        for op, rest in re.findall(r"([A-Za-z])([^A-Za-z]*)", d):
            assert op in "MLHVCZz", f"{path.name}: unknown command {op}"
            n = [float(v) for v in re.findall(r"-?\d*\.?\d+", rest)]
            if op in "Zz": shape.append(ring); ring = []; continue
            if op in "HV": spots = [((v, at[1]) if op == "H" else (at[0], v), True) for v in n]
            else: spots = [((n[i], n[i + 1]), op != "C" or i % 6 == 4) for i in range(0, len(n), 2)]
            for spot, on in spots:
                ring.append((round(spot[0] * UNIT), round(EM - spot[1] * UNIT), on))
                if on: at = spot
        for ring in shape:
            if len(ring) > 1 and ring[0] == ring[-1]: ring.pop()
        shapes.append(shape)
    return shapes

def area(ring): return sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(ring, ring[1:] + ring[:1])) / 2

def inside(spot, ring):
    odd = False
    for a, b in zip(ring, ring[1:] + ring[:1]):
        if (a[1] > spot[1]) != (b[1] > spot[1]) and spot[0] < (b[0] - a[0]) * (spot[1] - a[1]) / (b[1] - a[1]) + a[0]: odd = not odd
    return odd

def wound(shape):
    """A font fills by direction: outlines run against the clock, holes with it."""
    result = []
    for ring in shape:
        depth = sum(inside(ring[0], other) for other in shape if other is not ring)
        result.append(ring if (area(ring) > 0) == (depth % 2 == 0) else ring[::-1])
    return result

def make():
    assert not FONT.exists(), f"{FONT.name} is there already and may hold your drawings"
    files = {p.stem: p for p in ICONS.glob("*.svg")}
    names = [n for n in ORDER if n in files] + sorted(set(files) - set(ORDER))
    glyphs = []
    for index, name in enumerate(names):
        rings = [ring for shape in read_svg(files[name]) for ring in wound(shape)]
        shapes = []
        for ring in rings:
            ring = ring[1:] + ring[:1]       # the first point stands last
            nodes = ",\n".join(f"({x},{y},{('c' if not ring[i - 1][2] else 'l') if on else 'o'})" for i, (x, y, on) in enumerate(ring))
            shapes.append(f"{{\nclosed = 1;\nnodes = (\n{nodes}\n);\n}}")
        glyphs.append(f"{{\nglyphname = {name};\nlayers = (\n{{\nlayerId = m01;\nshapes = (\n" + ",\n".join(shapes) + f"\n);\nwidth = {EM};\n}}\n);\nunicode = {0xE000 + index};\n}}")
    kinds = ["ascender", '"cap height"', '"x-height"', "baseline", "descender", '"italic angle"']
    metrics = ",\n".join("{\ntype = %s;\n}" % k for k in kinds)
    values = ",\n".join("{\npos = %d;\n}" % v if v else "{\n}" for v in [EM, EM, EM // 2, 0, 0, 0])
    FONT.write_text(f'''{{
.appVersion = "3512";
.formatVersion = 3;
customParameters = (
{{
name = isFixedPitch;
value = 1;
}}
);
date = "{datetime.now(timezone.utc):%Y-%m-%d %H:%M:%S} +0000";
familyName = "Clawsh Ikony";
fontMaster = (
{{
id = m01;
metricValues = (
{values}
);
name = Regular;
}}
);
glyphs = (
''' + ",\n".join(glyphs) + f'''
);
instances = (
{{
name = Regular;
}}
);
metrics = (
{metrics}
);
unitsPerEm = {EM};
versionMajor = 1;
versionMinor = 0;
}}
''')
    print(FONT, len(names), "ikon")

def read_font():
    font = plistlib.loads(subprocess.run(["plutil", "-convert", "xml1", "-o", "-", str(FONT)], check=True, capture_output=True).stdout)
    master = font["fontMaster"][0]["id"]
    layers = {g["glyphname"]: next(l for l in g["layers"] if l["layerId"] == master) for g in font["glyphs"]}
    scale = EM / float(font["unitsPerEm"])
    def rings(name, seen=()):
        assert name not in seen, f"{name} contains itself"
        result = []
        for shape in layers[name].get("shapes", []):
            if "ref" in shape:
                # A part shared by more icons: slanted, scaled, turned and moved, in this order.
                pair = lambda key, usual: [float(v) for v in shape.get(key, usual)]
                (px, py), (sx, sy), (kx, ky) = pair("pos", (0, 0)), pair("scale", (1, 1)), pair("slant", (0, 0))
                turn, kx, ky = math.radians(float(shape.get("angle", 0))), math.tan(math.radians(kx)), math.tan(math.radians(ky))
                for ring in rings(shape["ref"], seen + (name,)):
                    moved = []
                    for x, y, on in ring:
                        x, y = (x + y * kx) * sx, (y + x * ky) * sy
                        moved.append((x * math.cos(turn) - y * math.sin(turn) + px, x * math.sin(turn) + y * math.cos(turn) + py, on))
                    result.append(moved if sx * sy > 0 else moved[::-1])
                continue
            if not int(shape.get("closed", 0)):
                print(f"  {name}: an open line is left out, expand it first")
                continue
            assert all(str(n[2])[0] in "lco" for n in shape["nodes"]), f"{name}: only straight lines and cubic curves"
            ring = [(float(n[0]), float(n[1]), str(n[2])[0] != "o") for n in shape["nodes"]]
            result.append(ring[-1:] + ring[:-1])
        return result
    export = [g["glyphname"] for g in font["glyphs"] if int(g.get("export", 1)) and not g["glyphname"].startswith(("_", "."))]
    return {name: [[(x * scale, y * scale, on) for x, y, on in ring] for ring in rings(name)] for name in export}

def same(one, two):
    """Is it the same drawing, whatever comes first?"""
    def key(ring):
        ring = [(round(x), round(y), on) for x, y, on in ring]
        ring = ring if area(ring) > 0 else ring[::-1]
        first = min(range(len(ring)), key=lambda i: ring[i])
        return tuple(ring[first:] + ring[:first])
    return sorted(map(key, one)) == sorted(map(key, two))

def write(ring):
    first = next(i for i, p in enumerate(ring) if p[2])
    ring = ring[first:] + ring[:first + 1]
    spot = lambda p: f"{round(p[0] / UNIT, 1):g} {round((EM - p[1]) / UNIT, 1):g}"
    d, bent = "M" + spot(ring[0]), []
    for point in ring[1:]:
        if not point[2]: bent.append(spot(point)); continue
        if bent: d += "C" + " ".join(bent + [spot(point)])
        elif point is not ring[-1]: d += "L" + spot(point)
        bent = []
    return d + "Z"

def export():
    changed = []
    for name, rings in read_font().items():
        if not rings: continue
        path = ICONS / f"{name}.svg"
        old = [ring for shape in read_svg(path) for ring in shape] if path.exists() else []
        if same(rings, old): continue
        spots = [p for ring in rings for p in ring if p[2]]
        if min(min(p[:2]) for p in spots) < 0 or max(max(p[:2]) for p in spots) > EM: print(f"  {name}: reaches out of the square, it will be cut off")
        path.write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">\n  <path fill="#ffffff" d="{"".join(map(write, rings))}"/>\n</svg>\n')
        changed.append(name)
    print("changed:", ", ".join(changed) if changed else "nothing")

if __name__ == "__main__": {"make": make, "export": export}[sys.argv[1] if len(sys.argv) > 1 else "export"]()
