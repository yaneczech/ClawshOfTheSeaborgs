"""The small things in the reef. Whoever lives here long enough gets a few parts replaced.

toy.gd puts the pieces together and moves them, so every piece is a model of its own, built around the point it turns about.
Axes as everywhere here: X ahead, Z up; in the game Z becomes Y and Y becomes -Z.
"""
import math
from mathutils import Vector, noise
from kit import *
from crew import core, joint

def hoop(b, profile, *more):
    """A lathe whose hollow profiles are closed, otherwise their ends would be filled with a disc."""
    if not (profile[0][1] > 0 and profile[-1][1] > 0): return b.lathe(profile, *more)
    b.lathe(profile + [profile[0]], *more); del b.f[-2:], b.m[-2:]; return b

def ring(b, r, w, z, mat, m=None, seg=40):
    """A flat band around an axis: light strips and collars."""
    return hoop(b, [(z - w, r * 0.94), (z - w, r), (z + w, r), (z + w, r * 0.94)], mat, m or aim((0, 0, 0), Z), seg, w * 0.3)

def lens():
    """The eye everybody here has bought: looks along +X, one unit across, with a lid that has seen things."""
    b = Part("Body"); m = aim((0, 0, 0), X)
    b.ball((-0.06, 0, 0), (0.44, 0.47, 0.47), "Dark", 28, 18)
    hoop(b, [(0.02, 0.36), (0.02, 0.50), (0.22, 0.50), (0.27, 0.45), (0.27, 0.36)], "Alloy", m, 36, 0.02)
    hoop(b, [(0.20, 0.24), (0.26, 0.27), (0.26, 0.36), (0.20, 0.38)], "Iris", m, 36, 0.01)
    b.ball((0.10, 0, 0), (0.24, 0.27, 0.27), "Lens", 24, 14)
    lid = Hull([(-0.10, 0, 0.0, 0.50, 0.50), (0.12, 0, 0.0, 0.545, 0.545), (0.36, 0, 0.0, 0.53, 0.53)], 2.0)
    panel(b, lid, [(0.0, 20), (1.0, 34), (1.0, 146), (0.0, 160)], "Bone", 0.0, 0.05, soft=0.08, step=0.06)
    for s in (-1, 1): b.bolt((0.10, s * 0.49, 0.10), (0, s, 0.2), 0.05, "Chrome")
    return [b]

# --- the shell with the pearl ---------------------------------------------------------------

def shell_skin(side=1):
    def height(x, y):
        x += 0.2; a = min(max(math.atan2(y, x), -1.16), 1.16); t = min(math.hypot(x, y) / (0.5 * (1 - 0.10 * abs(a / 1.17) ** 3)), 1.0)
        return 0.04 + side * 0.135 * math.sin(min(t * 1.05, 1) * math.pi) ** 0.7 * (1 - abs(a / 1.3) ** 4)
    return Plan(height)

def shell():
    """A scallop in armour: every rib is a plate, and light runs in the grooves between them."""
    b = Part("Body"); rows, n = 16, 80
    for side, mat in ((1, "Dark"), (-1, "Alloy")):
        rings = []
        for i in range(rows + 1):
            t = i / rows; one = []
            for k in range(n + 1):
                a = (k / n - 0.5) * 2.35; r = t * 0.5 * (1 - 0.10 * abs(a / 1.17) ** 3)
                one.append(Vector((r * math.cos(a) - 0.2, r * math.sin(a), 0.04 + side * 0.135 * math.sin(min(t * 1.05, 1) * math.pi) ** 0.7 * (1 - abs(a / 1.3) ** 4))))
            rings.append(one)
        b.rings(rings, mat, closed=False, cap=False)
    skin = shell_skin(); at = lambda r, a: (r * math.cos(a) - 0.2, r * math.sin(a)); many = 7; wide = 2.24 / many
    for i in range(many):
        a = (i - (many - 1) / 2) * wide; far = 1 - 0.10 * abs(a / 1.17) ** 3; w = wide * 0.40
        panel(b, skin, [at(0.13, a - w), at(0.30 * far, a - w), at(0.31 * far, a), at(0.30 * far, a + w), at(0.13, a + w)], "Bone" if i % 2 else "Rosy", 0.006, 0.026, crown=0.008, soft=0.02)
        panel(b, skin, [at(0.335 * far, a - w), at(0.49 * far, a - w * 1.02), at(0.525 * far, a), at(0.49 * far, a + w * 1.02), at(0.335 * far, a + w), at(0.345 * far, a)], "Rosy", 0.006, 0.030, crown=0.010, soft=0.02)
        if i < many - 1:
            g = a + wide / 2; b.tube([skin.at(*at(r, g), 0.012) for r in (0.15, 0.24, 0.33, 0.42, 0.48)], [0.0085] * 5, "Pulse", 7, 4)
    joint(b, (-0.20, 0, 0.05), Y, 0.055, 0.17, True)
    for s in (-1, 1): cable(b, [(-0.20, s * 0.15, 0.06), (-0.27, s * 0.13, 0.12), (-0.16, s * 0.09, 0.15), (-0.06, s * 0.08, 0.17)], 0.013)
    p = skin.at(-0.06, 0.0, 0.03); hoop(b, [(0, 0.045), (0.02, 0.045), (0.03, 0.03), (0.03, 0)], "Alloy", aim(p, skin.n), 20, 0.004)
    b.tube([p, p + Vector((-0.05, 0.02, 0.13)), p + Vector((-0.12, 0.03, 0.27))], [0.008, 0.006, 0.004], "Chrome", 7, 4); b.ball(p + Vector((-0.12, 0.03, 0.275)), (0.016,) * 3, "Pulse", 12, 8)
    return [b]

def shell_seat():
    """What is inside: a velvet tongue in a tray of electronics."""
    b = Part("Body"); b.ball((0, 0, 0), (0.17, 0.27, 0.05), "Fleshy", 30, 14)
    for k in range(18):
        a = (k / 17 - 0.5) * 2.0; b.box((0.35 * math.cos(a) - 0.12, 0.33 * math.sin(a), 0.012), (0.028, 0.028, 0.022), "Iris" if k % 3 == 0 else "Alloy", 0.004)
    for s in (-1, 1): cable(b, [(-0.12, s * 0.20, 0.0), (-0.02, s * 0.26, 0.05), (0.10, s * 0.24, 0.0)], 0.014, "Wire")
    return [b]

def stalk():
    """A neck for a lens: rings and a cable, from the origin up to z = 1."""
    b = Part("Body"); m = aim((0, 0, 0), Z)
    b.tube([(0, 0, 0), (0, 0, 0.5), (0, 0, 1)], [0.16] * 3, "Rubber", 12, 3)
    for i in range(5): hoop(b, [(-0.05, 0.15), (-0.05, 0.24), (0.05, 0.24), (0.05, 0.15)], "Alloy", move(0, 0, 0.1 + i * 0.2) @ m, 18, 0.015)
    return [b]

# --- the can and its tenant -----------------------------------------------------------------

def can():
    """Still rusty, but now with a connection."""
    b = Part("Body"); m = move(0, 0, 0.13) @ turn("Z", 20) @ turn("X", 14)
    hoop(b, [(-0.24, 0.0), (-0.235, 0.12), (-0.24, 0.145), (-0.225, 0.150)] + [(-0.20 + i * 0.05, 0.142 if i % 2 else 0.150) for i in range(9)] + [(0.225, 0.150), (0.24, 0.145), (0.235, 0.135), (0.0, 0.132), (0.0, 0)], "Rust", m, 32, 0.006)
    hoop(b, [(0, 0), (0, 0.142), (0.008, 0.142), (0.008, 0)], "Rust", m @ move(0.26, 0, 0.12) @ turn("Y", -52), 32, 0.003)
    for x, mat in ((-0.17, "Alloy"), (0.19, "Alloy"), (0.215, "Iris")): hoop(b, [(x - 0.012, 0.146), (x - 0.012, 0.160), (x + 0.012, 0.160), (x + 0.012, 0.146)], mat, m, 36, 0.003)
    skin = Hull([(-0.22, 0, 0, 0.150, 0.150), (0.0, 0, 0, 0.150, 0.150), (0.22, 0, 0, 0.150, 0.150)], 2.0, m=m)
    panel(b, skin, [(0.20, 52), (0.72, 52), (0.72, 128), (0.20, 128)], "Bone", 0.002, 0.016, soft=0.02)
    panel(b, skin, [(0.28, -20), (0.66, -20), (0.66, 34), (0.28, 34)], "Teal", 0.002, 0.014, soft=0.02)
    decal(b, skin, 0.46, 90, 0.17, 0.12, 5, 0.022, way=X)
    for k in range(3): b.box((0, 0, 0), (0.016, 0.09, 0.012), "Dark", 0.003, aim(skin.at(0.34 + k * 0.10, 8, 0.016), skin.n) @ turn("Y", 90))
    p = skin.at(0.10, 100, 0.0); q = p + Vector((-0.03, 0.02, 0.13))          # the dish
    b.tube([p, q], [0.012, 0.010], "Alloy", 9, 2); d = aim(q, (0.5, -0.2, 0.8))
    hoop(b, [(0.0, 0), (0.01, 0.04), (0.045, 0.085), (0.052, 0.083), (0.020, 0.036), (0.012, 0)], "Bone", d, 26, 0.003); b.tube([d @ Vector((0.01, 0, 0)), d @ Vector((0.075, 0, 0))], [0.005, 0.004], "Chrome", 6, 2); b.ball(d @ Vector((0.08, 0, 0)), (0.012,) * 3, "Pulse", 10, 7)
    cable(b, [p, skin.at(0.02, 60, 0.02), skin.at(0.06, 10, 0.02), skin.at(0.20, -40, 0.01)], 0.010, "Wire")
    return [b]

def tenant():
    """A crab the size of a mug, with the pride of a big one."""
    b = Part("Body"); hull = Hull([(-0.17, 0, -0.01, 0.05, 0.04), (-0.10, 0, 0.0, 0.125, 0.095), (0.02, 0, 0.0, 0.150, 0.125), (0.12, 0, -0.01, 0.120, 0.095), (0.175, 0, -0.02, 0.05, 0.04)], 2.3)
    core(b, hull, -0.012, "Guts", 20, 28); loom(b, hull, 7, 4, (0.1, 0.9), (0, 360), 0.008)
    pair(b, hull, [(0.10, 84), (0.52, 84), (0.55, 34), (0.40, 6), (0.14, 14)], "Crabby", lift=0.0, thick=0.020, soft=0.025, crown=0.004)
    pair(b, hull, [(0.57, 84), (0.88, 78), (0.90, 40), (0.60, 32)], "Bone", lift=0.0, thick=0.018, soft=0.02)
    pair(b, hull, [(0.20, -8), (0.78, -8), (0.70, -52), (0.28, -52)], "Limb", lift=0.0, thick=0.014, soft=0.02)
    b.tube([hull.at(u, 90, 0.010) for u in (0.12, 0.3, 0.5, 0.7, 0.86)], [0.008] * 5, "Iris", 8, 4)
    port(b, hull, 0.32, 48, 0.026, "Alloy", "Pulse", 0.022); decal(b, hull, 0.32, 128, 0.075, 0.06, 2, 0.022)
    for k in (-1, 0, 1): b.box((0.170, k * 0.032, -0.055), (0.03, 0.014, 0.035), "Chrome", 0.004)
    return [b]

def pincer():
    """Around the shoulder; both sides use the same one."""
    b = Part("Body"); joint(b, (0, 0, 0), Z, 0.034, 0.040)
    hull = Hull([(0.0, 0, 0, 0.030, 0.030), (0.05, 0, 0, 0.066, 0.056), (0.11, 0, 0, 0.066, 0.056), (0.15, 0, 0, 0.040, 0.036)], 2.4); core(b, hull, -0.006, "Guts", 10, 16)
    panel(b, hull, [(0.12, 20), (0.90, 26), (0.90, 154), (0.12, 160)], "Crabby", 0.0, 0.014, soft=0.02); panel(b, hull, [(0.12, 206), (0.90, 206), (0.90, 334), (0.12, 334)], "Limb", 0.0, 0.010, soft=0.02)
    flat = turn("X", 90)
    fin(b, [(0.11, 0.050, 0.024), (0.19, 0.074, 0.022), (0.26, 0.022, 0.003)], [(0.11, 0.006), (0.19, 0.022), (0.255, 0.012)], "Crabby", flat, (4, 0.010, 0.2, 0.9, "saw"), tip=(0.5, 1.0))
    fin(b, [(0.11, -0.050, 0.020), (0.18, -0.062, 0.018), (0.235, -0.018, 0.003)], [(0.11, -0.012), (0.18, -0.024), (0.23, -0.010)], "Bone", flat, tip=(0.5, 1.0))
    return [b]

def peg():
    """A leg that hangs from its hip."""
    b = Part("Body"); joint(b, (0, 0, 0), X, 0.022, 0.022)
    b.tube([(0, 0, 0), (0, 0.045, -0.05), (0, 0.055, -0.10)], [0.018, 0.022, 0.016], "Bone", 9, 4); b.tube([(0, 0.055, -0.10), (0, 0.055, -0.15), (0, 0.035, -0.215)], [0.015, 0.012, 0.002], "Limb", 8, 4)
    return [b]

# --- the star -------------------------------------------------------------------------------

def star():
    """Five arms, each with its own plate and strip of light; the belly is a soft grey with suckers of steel."""
    b = Part("Body"); n, rows = 100, 10; top = []
    def radius(a): return 0.13 + 0.33 * (0.5 + 0.5 * math.cos(a * 5)) ** 1.5
    def height(x, y):
        f = min(math.hypot(x, y) / radius(math.atan2(y, x)), 1.0) if x or y else 0.0; return 0.01 + 0.10 * (1 - f ** 2) ** 0.7 * (0.55 + 0.45 * (1 - f))
    for i in range(rows + 1):
        f = i / rows; top.append([Vector((radius(k * math.tau / n) * f * math.cos(k * math.tau / n), radius(k * math.tau / n) * f * math.sin(k * math.tau / n), height(radius(k * math.tau / n) * f * math.cos(k * math.tau / n), radius(k * math.tau / n) * f * math.sin(k * math.tau / n)))) for k in range(n)])
    b.rings(top, "Dark"); skin = Plan(height)
    for k in range(5):
        a = k * math.tau / 5; at = lambda r, s: (r * math.cos(a) - s * math.sin(a), r * math.sin(a) + s * math.cos(a))
        for s in (-1, 1):
            panel(b, skin, [at(0.115, s * 0.016), at(0.115, s * 0.070), at(0.20, s * 0.070), at(0.255, s * 0.046), at(0.255, s * 0.013)], "Starry", 0.004, 0.022, soft=0.015)
            panel(b, skin, [at(0.275, s * 0.012), at(0.275, s * 0.042), at(0.36, s * 0.030), at(0.40, s * 0.008)], "Bone" if k % 2 else "Starry", 0.004, 0.018, soft=0.012)
        b.tube([skin.at(*at(r, 0), 0.012) for r in (0.10, 0.2, 0.3, 0.39)], [0.0085] * 4, "Iris", 7, 4)
        b.tube([Vector((*at(0.40, 0), 0.03)), Vector((*at(0.46, 0), 0.022)), Vector((*at(0.50, 0), 0.03))], [0.022, 0.014, 0.002], "Chrome", 9, 4)
        for r in (0.19, 0.26, 0.33): hoop(b, [(0, 0.024 - r * 0.02), (0.010, 0.024 - r * 0.02), (0.010, 0.010), (0.004, 0)], "Alloy", aim((*at(r, 0), 0.012), -Z), 14, 0.002)
    m = aim((0, 0, height(0, 0)), Z); hoop(b, [(-0.01, 0.082), (0.020, 0.082), (0.030, 0.066), (0.030, 0.050), (0.022, 0.046), (0.022, 0)], "Alloy", m, 30, 0.004); hoop(b, [(0.020, 0.0), (0.020, 0.034), (0.034, 0.030), (0.034, 0)], "Pulse", m, 22, 0.004)
    return [b]

def visor():
    """Worn on the belly, where the face is; looks down."""
    b = Part("Body"); b.sweep([(-0.165, 0.015, 0.03, 0.018, 0.035), (-0.13, 0, 0.006, 0.020, 0.050), (0, 0, -0.006, 0.020, 0.052), (0.13, 0, 0.006, 0.020, 0.050), (0.165, 0.015, 0.03, 0.018, 0.035)], "Lens", 16, 6, up=Y, power=3.0)
    b.sweep([(-0.135, 0, -0.012, 0.007, 0.008), (0, 0, -0.026, 0.007, 0.008), (0.135, 0, -0.012, 0.007, 0.008)], "Pulse", 8, 6, up=Y); return [b]

# --- the anchor and what hangs under it -------------------------------------------------------

def anchor():
    """The old iron, held together by newer work."""
    b = Part("Body")
    b.box((0, 0, 1.0), (0.16, 0.13, 1.9), "Rust", 0.03); b.box((0, 0, 1.72), (0.11, 1.15, 0.13), "Rust", 0.03)
    for s in (-1, 1):
        hoop(b, [(-0.03, 0), (-0.03, 0.10), (0.07, 0.10), (0.07, 0.075), (0.05, 0.07), (0.05, 0)], "Alloy", aim((0, s * 0.57, 1.72), (0, s, 0)), 26, 0.010); hoop(b, [(0.045, 0), (0.045, 0.055), (0.075, 0.050), (0.075, 0)], "Pulse", aim((0, s * 0.57, 1.72), (0, s, 0)), 20, 0.008)
        b.sweep([(0, 0, 0.12, 0.10, 0.10), (0, s * 0.35, 0.16, 0.10, 0.095), (0, s * 0.62, 0.42, 0.085, 0.08), (0, s * 0.74, 0.74, 0.05, 0.05)], "Rust", 14, 7, up=X)
        b.plate([(-0.02, -0.17), (0.22, -0.10), (0.38, 0.0), (0.22, 0.10), (-0.02, 0.17)], 0.05, "Bone", move(0, s * 0.66, 0.50) @ turn("X", -s * 20) @ turn("Y", -90) @ turn("X", 90), 0.012)
        hoop(b, [(-0.05, 0.105), (-0.05, 0.128), (0.05, 0.128), (0.05, 0.105)], "Teal", aim((0, s * 0.34, 0.158), (0, s, 0.25)), 26, 0.008)
    b.sweep([(0, math.sin(i * math.tau / 24) * 0.17, 2.06 + math.cos(i * math.tau / 24) * 0.17, 0.035, 0.035) for i in range(25)], "Steel", 12, 1, up=X)
    for z in (0.62, 1.42): b.box((0, 0, z), (0.21, 0.18, 0.09), "Alloy", 0.014)          # clamps
    b.box((0.085, 0, 1.02), (0.05, 0.12, 0.52), "Teal", 0.014); b.box((-0.085, 0, 1.02), (0.05, 0.12, 0.52), "Teal", 0.014)
    for s in (-1, 1): b.box((s * 0.114, 0, 1.02), (0.012, 0.030, 0.42), "Iris", 0.004)
    b.box((0, 0, 0.13), (0.27, 0.27, 0.24), "Alloy", 0.03); b.text("13T", 0.10, 0.006, "Lamp", move(0.138, 0, 0.15) @ turn("Z", 90) @ turn("X", 90))
    cable(b, [(0.07, 0.10, 0.60), (0.14, 0.20, 0.90), (0.10, 0.16, 1.30), (0.05, 0.40, 1.60), (0.05, 0.52, 1.68)], 0.018); cable(b, [(-0.07, -0.10, 1.42), (-0.14, -0.24, 1.10), (-0.10, -0.22, 0.70), (-0.05, -0.34, 0.28)], 0.018, "Wire")
    b.barnacles(26, 2, 0.1, size=(0.03, 0.055)); return [b]

def boot():
    """A diver's boot with a magnet for a sole. The toe points along +Y."""
    b = Part("Body"); shaft = Hull([(0, -0.02, 0.24, 0.215, 0.235), (0, 0, 0.50, 0.215, 0.215), (0, 0, 0.80, 0.240, 0.240), (0, 0, 1.04, 0.265, 0.265)], 2.1, X)
    b.sweep([(0, -0.02, 0.20, 0.205, 0.23), (0, 0, 0.50, 0.205, 0.205), (0, 0, 0.80, 0.230, 0.230), (0, 0, 1.04, 0.255, 0.255)], "Rubber", 30, 6, up=X)
    foot = Hull([(0, -0.24, 0.20, 0.17, 0.15), (0, -0.06, 0.24, 0.225, 0.20), (0, 0.24, 0.24, 0.235, 0.18), (0, 0.50, 0.20, 0.215, 0.145), (0, 0.64, 0.17, 0.12, 0.09)], 2.4); core(b, foot, -0.005, "Rubber", 22, 30)
    panel(b, foot, [(0.60, 12), (0.93, 20), (0.98, 90), (0.93, 160), (0.60, 168), (0.66, 90)], "Bone", 0.0, 0.030, soft=0.04); panel(b, foot, [(0.36, 40), (0.56, 34), (0.62, 90), (0.56, 146), (0.36, 140)], "Teal", 0.0, 0.026, soft=0.04)
    for u0, u1 in ((0.24, 0.50), (0.56, 0.86)): panel(b, shaft, [(u0, 20), (u1, 20), (u1, 160), (u0, 160)], "Teal", 0.0, 0.024, soft=0.04); panel(b, shaft, [(u0, 205), (u1, 205), (u1, 335), (u0, 335)], "Teal", 0.0, 0.024, soft=0.04)
    hoop(b, [(-0.03, 0.235), (-0.03, 0.285), (0.03, 0.285), (0.03, 0.225)], "Alloy", aim((0, 0, 1.03), Z), 34, 0.008); ring(b, 0.268, 0.012, 0.93, "Iris")
    b.sweep([(0, -0.28, 0.07, 0.19, 0.06), (0, 0.0, 0.07, 0.25, 0.07), (0, 0.35, 0.07, 0.26, 0.07), (0, 0.66, 0.07, 0.17, 0.06)], "Dark", 24, 6, power=4.0)
    for s in (-1, 1):
        b.box((s * 0.238, 0.20, 0.075), (0.03, 0.56, 0.026), "Pulse", 0.006)
        for z in (0.44, 0.72): b.box((s * 0.24, 0.03, z), (0.05, 0.09, 0.06), "Chrome", 0.010)
    return [b]

# --- the tyre and the fish in it --------------------------------------------------------------

def tire():
    """Somebody put lights under it."""
    b = Part("Body"); m = aim((0, 0, 0.17), (0.12, 0.05, 1)); tread = lambda k, seg: 1 + 0.018 * (1 if k % 3 == 0 else 0)
    hoop(b, [(-0.12, 0.30), (-0.16, 0.36), (-0.15, 0.50), (-0.11, 0.56), (0.11, 0.56), (0.15, 0.50), (0.16, 0.36), (0.12, 0.30), (0.08, 0.33), (0.07, 0.46), (-0.07, 0.46), (-0.08, 0.33), (-0.12, 0.30)], "Rubber", m, 72, 0.02, tread)
    hoop(b, [(0.10, 0.285), (0.10, 0.335), (0.165, 0.345), (0.165, 0.315), (0.14, 0.285)], "Alloy", m, 48, 0.006); hoop(b, [(0.158, 0.352), (0.158, 0.372), (0.172, 0.372), (0.172, 0.352)], "Pulse", m, 56, 0.003)
    for k in range(6):
        a = k * math.tau / 6 + 0.3; w = m @ turn("X", math.degrees(a)); b.box((0.155, 0, 0.445), (0.030, 0.15, 0.070), "Bone" if k % 2 else "Teal", 0.008, w); b.bolt(w @ Vector((0.168, 0, 0.445)), w.to_3x3() @ X, 0.016)
    cable(b, [m @ Vector((0.16, 0.30, 0.05)), m @ Vector((0.24, 0.42, 0.16)), m @ Vector((0.10, 0.60, 0.20)), m @ Vector((-0.12, 0.62, 0.10))], 0.020, "Wire")
    b.barnacles(16, 6, 0.1, spots=[(0.42, 0.1), (-0.3, 0.3)]); return [b]

def fish():
    """Half a goldfish, half a drone."""
    b = Part("Body"); hull = Hull([(-0.23, 0, 0, 0.025, 0.045), (-0.12, 0, 0, 0.065, 0.115), (0.03, 0, 0, 0.092, 0.150), (0.15, 0, -0.005, 0.078, 0.115), (0.225, 0, -0.012, 0.035, 0.045)], 2.2); core(b, hull, -0.010, "Guts", 24, 28)
    pair(b, hull, [(0.10, 86), (0.36, 86), (0.33, 0), (0.36, -80), (0.12, -78)], "Goldy", lift=0.0, thick=0.014, soft=0.02); pair(b, hull, [(0.41, 86), (0.66, 86), (0.60, 0), (0.66, -80), (0.41, -80), (0.38, 0)], "Goldy", lift=0.0, thick=0.016, soft=0.02)
    pair(b, hull, [(0.71, 84), (0.94, 78), (0.94, -20), (0.68, -10), (0.65, 30)], "Bone", lift=0.0, thick=0.014, soft=0.02); pair(b, hull, [(0.70, -20), (0.92, -30), (0.88, -78), (0.70, -80)], "Limb", lift=0.0, thick=0.012, soft=0.02)
    for u in (0.385, 0.68): b.tube([hull.at(u - (0.03 if abs(v) > 60 else 0), v, 0.004) for v in range(-84, 85, 24)], [0.006] * 8, "Iris", 7, 3); b.tube([hull.at(u - (0.03 if abs(v) > 60 else 0), 180 - v, 0.004) for v in range(-84, 85, 24)], [0.006] * 8, "Iris", 7, 3)
    up = turn("X", 90)
    fin(b, [(-0.13, 0.120, 0.007), (-0.09, 0.235, 0.006), (0.02, 0.215, 0.006), (0.09, 0.135, 0.004)], [(-0.12, 0.09), (-0.05, 0.12), (0.02, 0.13), (0.08, 0.12)], "Tint", up, both=True, tip=(-0.4, 1.4)); fin(b, [(-0.10, -0.100, 0.007), (-0.10, -0.190, 0.006), (0.0, -0.140, 0.004)], [(-0.09, -0.08), (-0.05, -0.12), (0.01, -0.13)], "Tint", up, both=True)
    for s in (-1, 1): hoop(b, [(-0.06, 0), (-0.06, 0.018), (0.03, 0.026), (0.03, 0.018), (0.01, 0.014), (0.01, 0)], "Alloy", aim((-0.04, s * 0.115, -0.04), -X), 16, 0.003); hoop(b, [(0.012, 0), (0.012, 0.014), (0.022, 0.012), (0.022, 0)], "Pulse", aim((-0.04, s * 0.115, -0.04), -X), 12, 0.002)
    return [b]

def fish_tail():
    b = Part("Body"); joint(b, (0, 0, 0), Z, 0.026, 0.030); up = turn("X", 90)
    for s in (-1, 1): fin(b, [(0.0, s * 0.012, 0.010), (-0.08, s * 0.100, 0.008), (-0.19, s * 0.150, 0.002)], [(-0.01, -s * 0.010), (-0.09, s * 0.020), (-0.155, s * 0.040)], "Tint", up, both=True, tip=(0.2, 1.0)); b.tube([(0, 0, 0), (-0.08, 0, s * 0.055), (-0.16, 0, s * 0.105)], [0.010, 0.008, 0.003], "Alloy", 7, 3)
    return [b]

# --- the urchin -----------------------------------------------------------------------------

def urchin():
    """A ball of plates with a dark seam of light around its waist; toy.gd sticks the quills in."""
    b = Part("Body"); hull = Hull([(0, 0, -0.235, 0.03, 0.03), (0, 0, -0.19, 0.16, 0.16), (0, 0, -0.10, 0.255, 0.255), (0, 0, 0.0, 0.280, 0.280), (0, 0, 0.10, 0.255, 0.255), (0, 0, 0.19, 0.16, 0.16), (0, 0, 0.235, 0.03, 0.03)], 2.0, X)
    b.ball((0, 0, 0), (0.268, 0.268, 0.225), "Dark", 36, 20)
    for i in range(8):
        a = i * 45
        for u0, u1, w0, w1, mat in ((0.20, 0.44, 15, 19, "Limb"), (0.55, 0.72, 19, 17, "Violet"), (0.745, 0.90, 16, 11, "Bone" if i % 2 else "Violet")): panel(b, hull, [(u0, a - w0), (u1, a - w1), (u1, a + w1), (u0, a + w0)], mat, -0.004, 0.018, soft=0.02)
    ring(b, 0.283, 0.012, -0.004, "Pulse", None, 56); hoop(b, [(-0.02, 0.055), (0.010, 0.055), (0.018, 0.040), (0.018, 0)], "Alloy", aim((0, 0, 0.225), Z), 20, 0.004)
    return [b]

# --- the duck ---------------------------------------------------------------------------------

def duck():
    """Blown into a mould like any other, until something bit it. The repair was not cheap."""
    b = Part("Body"); smooth = lambda a, c, x: (lambda t: t * t * (3 - 2 * t))(min(max((x - a) / (c - a), 0), 1))
    def form(d):
        back = smooth(0.30, 1.0, -d.x); p = Vector((d.x * 0.43, d.y * 0.29 * (1 - 0.62 * back), d.z * 0.24)); p.z = p.z + (p.z * 0.35 + 0.17 - p.z) * back; p.x -= 0.07 * back
        if d.z > 0: p.z += 0.13 * math.exp(-((d.x - 0.52) ** 2 + d.y ** 2) * 7)
        if p.z < -0.17: p.z = -0.17 + (p.z + 0.17) * 0.25
        return p
    b.ball((0, 0, 0.20), (1, 1, 1), "Duck", 48, 28, shape=form)
    b.sweep([(0.40 * math.cos(k * math.tau / 32) - 0.02, 0.265 * math.sin(k * math.tau / 32) * (1.0 if math.cos(k * math.tau / 32) > -0.3 else 0.86), 0.115, 0.012, 0.016) for k in range(33)], "Dark", 8, 1)
    # The near side is open: works, a heart of light and the edge of the torn rubber.
    c = Vector((0.13, -0.262, 0.20)); m = aim(c, (0.15, -1, 0.10), Z); jag = lambda k, seg: 1 + 0.10 * math.sin(k * 7 * math.tau / seg) + 0.06 * math.sin(k * 3 * math.tau / seg + 1)
    hoop(b, [(-0.05, 0), (-0.05, 0.095), (0.010, 0.115), (0.022, 0.108), (0.016, 0.088), (-0.012, 0.084), (-0.012, 0)], "Duck", m, 56, 0.004, jag); hoop(b, [(-0.02, 0), (-0.02, 0.086), (0.000, 0.082), (0.000, 0)], "Alloy", m, 30, 0.004)
    hoop(b, [(-0.005, 0.030), (-0.005, 0.044), (0.014, 0.044), (0.014, 0.030)], "Chrome", m, 24, 0.003); hoop(b, [(0.0, 0), (0.0, 0.026), (0.012, 0.022), (0.012, 0)], "Pulse", m, 18, 0.004)
    for k in range(5): a = k * 1.25; cable(b, [m @ Vector((0.0, math.cos(a) * 0.045, math.sin(a) * 0.045)), m @ Vector((0.022, math.cos(a + 0.3) * 0.062, math.sin(a + 0.3) * 0.062)), m @ Vector((-0.002, math.cos(a + 0.5) * 0.080, math.sin(a + 0.5) * 0.080))], 0.007, ("Wire", "Rubber")[k % 2])
    for s in (-1, 1):     # water jets instead of feet
        j = aim((-0.30, s * 0.12, 0.10), (-1, 0, -0.15)); hoop(b, [(-0.10, 0), (-0.10, 0.035), (0.05, 0.045), (0.09, 0.040), (0.09, 0.030), (0.05, 0.026), (0.05, 0)], "Alloy", j, 22, 0.004); hoop(b, [(0.052, 0), (0.052, 0.024), (0.066, 0.020), (0.066, 0)], "Iris", j, 16, 0.003)
    t = Vector((-0.33, 0.0, 0.39)); b.tube([t, t + Vector((-0.03, 0, 0.10)), t + Vector((-0.09, 0, 0.21))], [0.007, 0.006, 0.004], "Chrome", 7, 3); b.ball(t + Vector((-0.09, 0, 0.215)), (0.015,) * 3, "Pulse", 12, 8)
    return [b]

def duck_wing(plated):
    """One of rubber, one of plate. Built for the side of +Y."""
    b = Part("Body"); smooth = lambda x: (lambda t: t * t * (3 - 2 * t))(min(max(x, 0), 1))
    if not plated:
        def form(d):
            back = smooth(-d.x); notch = 1 - 0.16 * back * abs(math.sin(d.z * 4.2)); return Vector((d.x * 0.25 * notch, d.y * 0.055 + 0.035 * back - 0.02 * abs(d.z), d.z * 0.135 * (1 - 0.35 * back) + 0.11 * back))
        b.ball((0, 0, 0), (1, 1, 1), "Duck", 40, 22, shape=form); return [b]
    m = turn("X", 90)
    for k, (long, high, mat) in enumerate(((0.30, 0.085, "Bone"), (0.25, 0.015, "Duck"), (0.19, -0.050, "Bone"))):
        fin(b, [(0.17 - k * 0.02, high * 0.6 + 0.035, 0.012), (0.0, high + 0.045, 0.014), (-long, high + 0.120, 0.004)], [(0.17 - k * 0.02, high * 0.6 - 0.035), (0.0, high - 0.040), (-long, high + 0.090)], mat, move(0, 0.030 - k * 0.012, 0) @ m, both=True, tip=(0.7, 1.2))
    joint(b, (0.13, 0.020, 0.015), Y, 0.040, 0.030, True); return [b]

def duck_head():
    b = Part("Body"); b.ball((0, 0, 0), (1, 1, 1), "Duck", 44, 26, shape=lambda d: Vector((d.x * 0.205, d.y * (0.20 + 0.025 * math.exp(-(d.z + 0.35) ** 2 * 6)), d.z * 0.205)))
    def bill(d): a = max(0, d.x); return Vector((d.x * 0.125, d.y * (0.095 + 0.035 * a), d.z * 0.034 + 0.045 * a * a + 0.02 * d.y * d.y))
    b.ball((0.215, 0, -0.035), (1, 1, 1), "Bill", 34, 16, shape=bill); b.ball((0.195, 0, -0.075), (0.095, 0.085, 0.022), "Alloy", 26, 12)
    # The near half of its face is the real one.
    skull = Hull([(-0.10, 0, 0.0, 0.180, 0.180), (0.0, 0, 0.0, 0.212, 0.206), (0.10, 0, 0.0, 0.190, 0.180), (0.17, 0, 0.0, 0.120, 0.115)], 2.0); s = lambda v: 180 - v
    panel(b, skull, [(0.16, s(12)), (0.42, s(-26)), (0.86, s(-18)), (0.96, s(26)), (0.78, s(70)), (0.30, s(66))], "Chrome", 0.001, 0.014, soft=0.03); panel(b, skull, [(0.12, s(-24)), (0.40, s(-34)), (0.74, s(-30)), (0.60, s(-62)), (0.24, s(-56))], "Alloy", 0.0, 0.014, soft=0.03)
    b.tube([skull.at(u, s(v), 0.008) for u, v in ((0.10, 14), (0.26, 70), (0.55, 80), (0.80, 76), (0.97, 40))], [0.008] * 5, "Pulse", 7, 5)
    port(b, skull, 0.26, s(24), 0.030, "Alloy", "Iris", 0.014)
    return [b]

# --- the crowd: many at once, so each is made of little. Fan is painted in the colour of whom it cheers for. ---

def sticks(b, spots, long=0.34):
    for x, y, z, lean in spots: b.tube([(x, y, z), (x + 0.02, y + lean * long, z + long)], [0.020, 0.020], "FanLight", 7, 1)

def eyes(b, x, z, wide, r=0.055, drop=0.10):
    for s in (-1, 1):
        b.tube([(x - 0.02, s * wide * 0.8, z - drop), (x, s * wide, z)], [0.018, 0.022], "Dark", 6, 1); b.ball((x, s * wide, z), (r,) * 3, "Dark", 10, 7); b.ball((x + r * 0.62, s * wide, z + r * 0.30), (r * 0.74,) * 3, "FanLight", 9, 6)

def fan_crab():
    """Broad, both claws up, a glow stick in each."""
    b = Part("Body"); b.ball((0, 0, 0.20), (0.17, 0.24, 0.13), "Dark", 16, 9); b.ball((-0.01, 0, 0.245), (0.165, 0.235, 0.115), "Fan", 16, 9); eyes(b, 0.12, 0.42, 0.075)
    for s in (-1, 1):
        for k in (-0.06, 0.05): b.tube([(k, s * 0.18, 0.18), (k * 1.6, s * 0.30, 0.20), (k * 2, s * 0.34, 0.0)], [0.024, 0.020, 0.008], "Dark", 6, 2)
        b.tube([(0.08, s * 0.20, 0.24), (0.12, s * 0.33, 0.30), (0.10, s * 0.33, 0.45)], [0.030, 0.030, 0.026], "Dark", 7, 2); b.ball((0.10, s * 0.33, 0.50), (0.05, 0.075, 0.07), "Bone", 10, 7)
    sticks(b, [(0.10, -0.33, 0.52, -0.2), (0.10, 0.33, 0.52, 0.2)], 0.26); return [b]

def fan_eel():
    """A garden eel in a visor: it lives upright anyway."""
    b = Part("Body"); b.tube([(0, 0, -0.10), (0.02, 0, 0.25), (-0.02, 0, 0.50), (0.05, 0, 0.68), (0.16, 0, 0.70)], [0.070, 0.072, 0.075, 0.085, 0.050], "Fan", 12, 4)
    for z in (0.10, 0.24, 0.38): hoop(b, [(-0.018, 0.070), (-0.018, 0.090), (0.018, 0.090), (0.018, 0.070)], "Dark", aim((0.01, 0, z), Z), 14, 0.005)
    b.sweep([(0.03, -0.092, 0.71, 0.018, 0.034), (0.13, -0.055, 0.72, 0.018, 0.034), (0.155, 0, 0.72, 0.018, 0.034), (0.13, 0.055, 0.72, 0.018, 0.034), (0.03, 0.092, 0.71, 0.018, 0.034)], "FanLight", 8, 2); return [b]

def fan_snail():
    """Came with its own seat."""
    b = Part("Body"); b.sweep([(-0.26, 0, 0.03, 0.03, 0.02), (-0.08, 0, 0.06, 0.11, 0.06), (0.10, 0, 0.09, 0.11, 0.08), (0.20, 0, 0.20, 0.08, 0.08), (0.22, 0, 0.28, 0.05, 0.05)], "Dark", 12, 3)
    d = aim((-0.07, 0, 0.25), Y); b.lathe([(-0.13, 0), (-0.12, 0.07), (-0.08, 0.17), (0.0, 0.205), (0.08, 0.17), (0.12, 0.07), (0.13, 0)], "Fan", d, 20, 0.01)
    for s in (-1, 1): b.tube([(-0.07 + math.cos(k * 0.62) * (0.03 + k * 0.0095), s * (0.150 - k * 0.0045), 0.25 + math.sin(k * 0.62) * (0.03 + k * 0.0095)) for k in range(14)], [0.011] * 14, "FanLight", 5, 1)
    eyes(b, 0.24, 0.44, 0.06, 0.045, 0.16); return [b]

FANS = {"fan_crab": fan_crab, "fan_eel": fan_eel, "fan_snail": fan_snail}
TOYS = {**FANS, "toy_lens": lens, "toy_shell": shell, "toy_seat": shell_seat, "toy_stalk": stalk, "toy_can": can, "toy_tenant": tenant, "toy_pincer": pincer, "toy_peg": peg, "toy_star": star, "toy_visor": visor,
    "toy_anchor": anchor, "toy_boot": boot, "toy_tire": tire, "toy_fish": fish, "toy_fishtail": fish_tail, "toy_urchin": urchin, "toy_duck": duck, "toy_wing": lambda: duck_wing(False), "toy_blade": lambda: duck_wing(True), "toy_duckhead": duck_head}
