"""Draws the icons of attacks, states and controls: heavy white shapes with cut corners on a grid of 96.
python3 game/source/build_icons.py        (from the root of the project)
The signs of the Abyss, the Jellies and the Kelps are older drawings and stay as they are."""
import math, pathlib, sys
if pathlib.Path("game/source/clawsh-ikony.glyphs").exists() and "--force" not in sys.argv: sys.exit("The icons are drawn in clawsh-ikony.glyphs now, see icon_font.py. This would write over them; --force does it anyway.")
OUT = pathlib.Path("game/assets/icons")

def poly(*points): return "M" + "L".join(f"{x:g} {y:g}" for x, y in points) + "Z"
def flip(points, axis=48): return [(x, 2 * axis - y) for x, y in points]
def mirror(points): return [(96 - x, y) for x, y in points]
def spin(points, a): c, s = math.cos(a), math.sin(a); return [(round(48 + (x - 48) * c - (y - 48) * s, 1), round(48 + (x - 48) * s + (y - 48) * c, 1)) for x, y in points]
def disc(x, y, r, n=8): return [(round(x + math.cos((k + 0.5) * math.tau / n) * r, 1), round(y + math.sin((k + 0.5) * math.tau / n) * r, 1)) for k in range(n)]
def box(x0, y0, x1, y1): return [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]

# Every icon is a list of solid shapes; a shape is an outline and the holes in it.
def wreckers():
    grin = [(22, 44), (27, 34), (33.5, 45), (40.5, 34), (48, 45), (55.5, 34), (62.5, 45), (69, 34), (74, 44)]
    return [[disc(48, 48, 32, 16), grin + flip(grin)[::-1]]] + [[spin([(39.5, 19), (41, 8), (55, 8), (56.5, 19)], k * math.tau / 8)] for k in range(8)]
def shove(): return [[box(8, 24, 15, 72)], [box(21, 24, 28, 72)], [[(34, 24), (46, 24), (56, 34), (56, 42), (68, 42), (68, 29), (88, 48), (68, 67), (68, 54), (56, 54), (56, 62), (46, 72), (34, 72)], disc(45, 48, 5.5)]]
def blast():
    jaw = [(20, 36), (33, 20), (50, 20), (61, 31), (61, 37), (55, 34), (51, 42), (45, 37), (41, 45), (35, 53), (29, 64), (20, 64)]
    ray = [(66, 44), (88, 24), (88, 38)]
    return [[box(8, 34, 15, 66)], [jaw], [[(32, 67), (37, 58), (43, 52), (46, 59), (52, 54), (56, 61), (62, 59), (62, 65), (51, 76), (37, 76)]], [ray], [flip(ray)]]
def snip(): return [[[(8, 33), (20, 33), (25, 24), (40, 8), (73, 8), (88, 22), (88, 29), (56, 29), (42, 43), (42, 54), (33, 62), (8, 62)], disc(25, 48, 7)], [[(24, 68), (35, 68), (47, 57), (57, 67), (88, 67), (88, 74), (73, 88), (40, 88)]]]
def roll():
    rib = lambda x: [(x + 8, 22), (x + 20, 22), (x + 14, 34), (x + 12, 48), (x + 14, 62), (x + 20, 74), (x + 8, 74), (x + 2, 62), (x, 48), (x + 2, 34)]
    return [[box(8, 34, 21, 42)], [box(12, 54, 23, 62)], [rib(28)], [rib(46)], [[(72, 22), (81, 22), (88, 34), (88, 62), (81, 74), (72, 74), (66, 62), (64, 48), (66, 34)], [(75, 32), (79, 32), (81, 38), (81, 58), (79, 64), (75, 64), (73, 57), (72, 48), (73, 39)]]]
def punch():
    # A cuff, the back of a hand and three knuckles; the second one comes from below.
    def fist(x, y):
        hand = [(x + 11, y + 5), (x + 17, y), (x + 38, y), (x + 43, y + 4), (x + 43, y + 9), (x + 31, y + 9), (x + 31, y + 14), (x + 45, y + 14), (x + 45, y + 23), (x + 31, y + 23), (x + 31, y + 28), (x + 43, y + 28), (x + 43, y + 33), (x + 38, y + 37), (x + 17, y + 37), (x + 11, y + 32)]
        return [[box(x, y + 6, x + 7, y + 31)], [hand]]
    return fist(4, 8) + fist(46, 51)
def saw():
    top = [(39, 41)]
    for k in range(4): top += [(44 + k * 10, 31), (49 + k * 10, 41)]
    return [[[(6, 44), (10, 39), (14, 39), (18, 22), (36, 22), (34, 31), (26, 31), (24, 39), (34, 39), (34, 76), (11, 76), (6, 71)], box(14, 50, 25, 63)],
        [top + [(90, 50), (90, 65)] + flip(top, 57.5)[::-1], [(46, 53), (76, 53), (80, 56), (80, 59), (76, 62), (46, 62)]]]
def harpoon():
    barb = lambda x: [(x - 23, 15), (x, 35), (x - 23, 55), (x - 16, 35)]
    rope = [(24, 30), (14, 30), (8, 36), (8, 74), (14, 80), (56, 80), (56, 70), (18, 70), (18, 40), (24, 40)]
    return [[rope], [box(22, 25, 33, 45)], [box(30, 30, 72, 40)], [barb(62)], [barb(75)], [barb(88)]]
def hammer():
    return [[[(30, 8), (72, 8), (80, 16), (80, 38), (72, 46), (30, 46), (22, 38), (22, 16)], box(33, 19, 69, 27)], [box(44, 52, 58, 88)], [[(8, 14), (15, 14), (15, 40), (8, 40)]], [[(87, 14), (94, 14), (94, 40), (87, 40)]]]
def torch():
    # A flame with a smaller one inside, over the nozzle it comes from.
    return [[[(48, 4), (58, 20), (66, 14), (76, 34), (76, 48), (64, 64), (32, 64), (20, 48), (20, 36), (30, 22), (36, 30)], [(49, 30), (60, 44), (56, 55), (40, 55), (36, 45)]], [[(30, 70), (66, 70), (60, 80), (36, 80)]], [box(41, 85, 55, 94)]]
def eel():
    # One struck, two more beside it.
    zag = [(30, 41), (43, 20), (48, 28), (62, 14), (68, 21), (47, 42), (42, 35), (37, 45)]
    return [[disc(18, 48, 13)], [zag], [flip(zag)], [disc(80, 15, 11)], [disc(80, 81, 11)]]
def mortar():
    return [[[(14, 62), (34, 42), (56, 64), (36, 84), (22, 84), (14, 76)]], [[(39, 37), (46, 30), (68, 52), (61, 59)]], [[(60, 12), (72, 8), (84, 14), (88, 26), (82, 38), (70, 40), (58, 34), (54, 22)], box(66, 18, 76, 28)], [box(8, 88, 60, 94)]]
def magnet():
    arm = [(45, 20), (56, 20), (56, 36), (45, 36)]
    tug = [(60, 38), (69, 43), (67, 47), (59, 45)]
    return [[[(24, 20), (40, 20), (40, 36), (28, 36), (23, 42), (23, 54), (28, 60), (40, 60), (40, 76), (24, 76), (8, 60), (8, 36)]], [arm], [flip(arm)], [tug], [flip(tug)], [[(78, 32), (87, 39), (89, 49), (80, 64), (72, 53), (72, 40)]]]
def bubble():
    arm = [(33, 49), (26, 55), (16, 43), (17, 30), (26, 21), (26, 32), (31, 34), (36, 26), (38, 36), (31, 43)]
    leg, foot = [(26, 60), (30, 67), (20, 76), (15, 72)], [(33, 71), (41, 72), (34, 82), (28, 79)]
    shell = [(35, 49), (61, 49), (69, 58), (60, 69), (36, 69), (27, 58)]
    return [[[(30, 8), (66, 8), (88, 30), (88, 66), (66, 88), (30, 88), (8, 66), (8, 30)], shell, arm, mirror(arm), leg, mirror(leg), foot, mirror(foot)], [box(40, 53, 45, 59)], [box(51, 53, 56, 59)]]
def brace(): return [[[(20, 8), (76, 8), (88, 20), (88, 56), (48, 88), (8, 56), (8, 20)], [(24, 18), (72, 18), (78, 24), (78, 31), (18, 31), (18, 24)], box(18, 40, 78, 50), [(23, 59), (73, 59), (48, 78)]]]
def stuck():
    left = [(8, 48), (29, 60), (23, 64), (42, 73), (42, 45), (24, 45), (24, 35), (42, 35), (42, 31), (36, 25), (36, 14), (42, 8)]
    right = mirror(left)[::-1]
    return [[left + right + [(88, 70), (80, 72), (48, 89), (16, 72), (8, 70)], disc(48, 19.5, 5.5)]]
def charger(): return [[[(36, 8), (76, 8), (55, 37), (80, 37), (28, 88), (39, 54), (17, 54)]]]
def out(): return [[[(20, 10), (30, 10), (48, 29), (66, 10), (76, 10), (86, 20), (86, 30), (67, 48), (86, 66), (86, 76), (76, 86), (66, 86), (48, 67), (30, 86), (20, 86), (10, 76), (10, 66), (29, 48), (10, 30), (10, 20)]]]
def fall():
    side = [(8, 62), (28, 62), (43, 77), (43, 88), (8, 88)]
    return [[[(39, 8), (57, 8), (57, 36), (71, 36), (48, 64), (25, 36), (39, 36)]], [side], [mirror(side)]]
def swap(): return [[[(10, 20), (60, 20), (60, 8), (88, 29), (60, 50), (60, 38), (10, 38)]], [[(86, 76), (36, 76), (36, 88), (8, 67), (36, 46), (36, 58), (86, 58)]]]
def undo(): return [[[(8, 36), (36, 9), (36, 26), (74, 26), (88, 40), (88, 73), (75, 86), (40, 86), (40, 69), (66, 69), (70, 65), (70, 49), (65, 44), (36, 44), (36, 63)]]]
# The bangs. Each one is its everyday attack grown out of proportion.
def star(x, y, far, near, n): return [(round(x + math.sin(k * math.pi / n) * (near if k % 2 else far), 1), round(y - math.cos(k * math.pi / n) * (near if k % 2 else far), 1)) for k in range(2 * n)]
def bang(): return [[star(48, 48, 44, 27, 9), [(42, 26), (54, 26), (51, 53), (45, 53)], box(43, 58, 53, 68)]]
def plow():
    chevron = lambda x: [(x, 22), (x + 12, 22), (x + 26, 48), (x + 12, 74), (x, 74), (x + 14, 48)]
    return [[[(8, 12), (22, 12), (30, 26), (32, 48), (30, 70), (22, 84), (8, 84), (18, 70), (20, 48), (18, 26)]], [chevron(36)], [chevron(62)]]
def boom():
    ray = [(43, 24), (39, 6), (57, 6), (53, 24)]
    return [[disc(48, 48, 15)]] + [[spin(ray, k * math.tau / 8)] for k in range(8)]
def whirl():
    blade = [(44, 34), (46, 18), (58, 7), (76, 9), (88, 22), (74, 20), (64, 25), (58, 36)]
    return [[disc(48, 48, 10)]] + [[spin(blade, k * math.tau / 3)] for k in range(3)]
def trade():
    # Two shells and the ways between them.
    hook = [(44, 14), (68, 14), (78, 24), (78, 38), (88, 38), (72, 56), (56, 38), (66, 38), (66, 28), (62, 26), (44, 26)]
    return [[disc(24, 24, 17), disc(24, 24, 6)], [disc(72, 74, 17), disc(72, 74, 6)], [hook], [[(96 - x, 98 - y) for x, y in hook]]]
def uppercut():
    fist = [(28, 54), (34, 48), (62, 48), (68, 54), (68, 66), (52, 66), (52, 72), (68, 72), (68, 78), (62, 84), (34, 84), (28, 78)]
    return [[[(48, 6), (74, 32), (60, 32), (60, 42), (36, 42), (36, 32), (22, 32)]], [fist], [box(10, 88, 86, 94)]]

def slap():
    # Whoever slaps stays in the corner, whoever got it goes round.
    arc = lambda r, a, b, n: [(round(24 + math.cos(math.radians(a + (b - a) * k / n)) * r, 1), round(72 + math.sin(math.radians(a + (b - a) * k / n)) * r, 1)) for k in range(n + 1)]
    return [[disc(24, 72, 16), disc(24, 72, 6)], [arc(64, -90, -30, 4) + arc(48, -30, -90, 4)], [[(56, 46), (92, 40), (80, 76)]], [box(6, 8, 16, 24)]]
def clap():
    # Two hands and what one hears of them.
    hand = [(44, 34), (44, 90), (34, 90), (20, 78), (12, 58), (12, 44), (22, 44), (26, 54), (30, 54), (30, 34), (36, 28)]
    ray = [(20, 10), (29, 6), (34, 20), (28, 22)]
    return [[hand], [mirror(hand)], [box(43.5, 4, 52.5, 20)], [ray], [mirror(ray)]]
def kick():
    # The one who gets it on the right, and the arrow of the one who is already going the other way.
    star = [(74, 14), (79, 30), (92, 26), (84, 39), (94, 50), (80, 50), (78, 66), (68, 54), (56, 62), (60, 47), (48, 40), (62, 36), (60, 22), (71, 28)]
    return [[star], [[(30, 60), (30, 70), (58, 70), (58, 82), (30, 82), (30, 92), (6, 76)]]]
def tow():
    # Over the back and down behind it.
    arc = lambda r, a, b, n: [(round(52 + math.cos(math.radians(a + (b - a) * k / n)) * r, 1), round(56 + math.sin(math.radians(a + (b - a) * k / n)) * r, 1)) for k in range(n + 1)]
    return [[arc(42, 0, -180, 8)[:-1] + [(11, 44), (26, 48)] + arc(27, -165, 0, 7)], [[(2, 50), (36, 50), (19, 76)]], [disc(54, 74, 15), disc(54, 74, 6)], [box(72, 64, 94, 72)]]
def press():
    # Two plates, a wall behind one of them, and what is left between.
    plate = [(26, 14), (38, 14), (38, 82), (26, 82)]
    return [[plate], [mirror(plate)], [[(2, 40), (12, 40), (12, 30), (24, 48), (12, 66), (12, 56), (2, 56)]], [mirror([(2, 40), (12, 40), (12, 30), (24, 48), (12, 66), (12, 56), (2, 56)])], [[(48, 20), (53, 40), (51, 48), (53, 56), (48, 76), (43, 56), (45, 48), (43, 40)]]]
def hug():
    # A heart, and from every side somebody who did not ask for it.
    heart = [(48, 68), (30, 50), (27, 41), (31, 33), (39, 31), (48, 39), (57, 31), (65, 33), (69, 41), (66, 50)]
    dart = [(41, 4), (55, 4), (55, 10), (62, 10), (48, 24), (34, 10), (41, 10)]
    return [[heart]] + [[spin(dart, k * math.tau / 6 + math.tau / 12)] for k in range(6)]

ICONS = [press, hug, kick, tow, slap, clap, bang, plow, boom, whirl, trade, uppercut, wreckers, shove, blast, snip, roll, punch, saw, harpoon, hammer, torch, eel, mortar, magnet, bubble, brace, stuck, charger, out, fall, swap, undo]
for draw in ICONS:
    paths = "\n".join(f'  <path fill="#ffffff" fill-rule="evenodd" d="{"".join(poly(*outline) for outline in shape)}"/>' for shape in draw())
    (OUT / f"{draw.__name__}.svg").write_text(f'<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96" viewBox="0 0 96 96">\n{paths}\n</svg>\n')
print(len(ICONS), "icons")
