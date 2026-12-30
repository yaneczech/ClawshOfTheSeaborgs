"""Builds every crustacean, module and piece of the sea floor.
Blender --background --python game/source/build_models.py -- [name ...]

kit.py holds the tools, crew.py the animals, modules.py what they carry; the sea floor is here.
"""
import math, random, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent)); sys.dont_write_bytecode = True
import bpy
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree
from kit import *
from crew import CREW
from modules import MODULES, SUPPLIES
from toys import TOYS

OUT = Path(__file__).resolve().parent.parent / "assets" / "models"

# --- pieces of the board --------------------------------------------------------------

def charger():
    """A charging post made of what sank with the ship. Three lit cells are its three lives."""
    b = Part("Body")
    b.lathe([(0, 0), (0, 0.60), (0.10, 0.62), (0.17, 0.54), (0.17, 0)], "Concrete", aim((0, 0, -0.04), Z), 8, 0.03)
    b.lathe([(0, 0.44), (0.05, 0.44), (0.05, 0)], "Steel", aim((0, 0, 0.13), Z), 36, 0.010)
    for k in range(8): b.bolt((math.cos(k * math.tau / 8) * 0.385, math.sin(k * math.tau / 8) * 0.385, 0.178), Z, 0.032)
    b.lathe([(0, 0.32), (0.08, 0.34), (0.70, 0.34), (0.76, 0.30), (0.78, 0)], "Paint", aim((0, 0, 0.17), Z), 44, 0.014)
    for z in (0.27, 0.52, 0.80): b.lathe([(-0.024, 0.33), (-0.024, 0.366), (0.024, 0.366), (0.024, 0.33)], "Steel", aim((0, 0, z), Z), 44, 0.008)
    b.lathe([(0, 0.20), (0.05, 0.20), (0.05, 0.15), (0.10, 0.15)], "Steel", aim((0, 0, 0.93), Z), 32, 0.008)
    for k in range(4):
        a = math.radians(45 + 90 * k); c, s = math.cos(a), math.sin(a); b.tube([(c * 0.175, s * 0.175, 0.98), (c * 0.185, s * 0.185, 1.18), (c * 0.10, s * 0.10, 1.32), (0, 0, 1.345)], [0.013] * 4, "Steel", 8, 6)
    for k in range(3):       # cable coils and plugs hanging around
        a = math.radians(60 + 120 * k); d = Vector((math.cos(a), math.sin(a), 0)); side = Z.cross(d)
        b.box(d * 0.35 + Z * 0.64, (0.10, 0.14, 0.12), "Steel", 0.014, move(*(d * 0.35 + Z * 0.64)) @ turn("Z", math.degrees(a)) @ move(*(-(d * 0.35 + Z * 0.64))))
        b.tube([d * 0.42 + Z * 0.62, d * 0.60 + Z * 0.42, d * 0.56 + side * 0.16 + Z * 0.16, d * 0.44 + side * 0.34 + Z * 0.20], [0.030] * 4, "Rubber", 10, 8)
    b.barnacles(26, 3, 0.05, spots=[(0.45, 0.30), (-0.50, 0.12), (-0.2, -0.50), (0.38, -0.36)], size=(0.03, 0.065)); parts = [b]
    for i in range(3):
        q = Part(f"Cell{i}", (0, 0, 0), "Body")
        for k in range(3):
            a = 120 * k + 90; q.box((0.345, 0, 0.35 + i * 0.165), (0.03, 0.26, 0.095), "Lamp", 0.012, turn("Z", a))
        parts.append(q)
    g = Part("Beacon", (0, 0, 1.02), "Body"); g.ball((0, 0, 1.10), (0.135, 0.135, 0.165), "Lamp", 28, 16); parts.append(g)
    return parts

def crate():
    b = Part("Body"); rng = random.Random(4); s = 0.40
    b.box((0, 0, s), (s * 1.80, s * 1.80, s * 1.80), "Dark", 0.02)
    for axis in range(3):
        for sign in (-1, 1):
            m = move(0, 0, s) @ ([Matrix.Identity(4), turn("Z", 90), turn("Y", 90)][axis]) @ move(sign * s * 0.94, 0, 0)
            for i in range(4): b.box((0, (i - 1.5) * s * 0.475, 0), (0.035, s * 0.445, s * 1.72 + rng.uniform(-0.02, 0.01)), "Wood", 0.010, m @ turn("X", rng.uniform(-1.2, 1.2)))
            for z in (-1, 1): b.box((sign * 0.030, 0, z * s * 0.78), (0.035, s * 1.95, s * 0.26), "Wood", 0.010, m)
            for y in (-1, 1):
                for z in (-1, 1): b.bolt(m @ Vector((sign * 0.05, y * s * 0.80, z * s * 0.78)), m.to_3x3() @ X * sign, 0.022, "Steel", 0.3)
    return [b]

def rock(seed=0, squash=0.8, size=0.62, wide=0.86):
    b = Part("Body"); off = Vector((seed * 3.1, seed * 1.7, seed * 0.9))
    def shape(q):
        # Facets first, then weathering: broken stone, not dough.
        d = 1 + 0.42 * noise.noise(q * 0.9 + off)
        cell = noise.cell_vector(q * 1.3 + off); d += 0.10 * (abs(noise.noise(q * 2.2 + off)) - 0.25) * 2 - 0.10 * abs(noise.noise(q * 4.4 + off * 2)) + 0.03 * noise.noise(q * 11 + off)
        v = q * d
        for k in range(5):
            n = Vector((math.sin(seed * 5 + k * 2.4), math.cos(seed * 3 + k * 1.9), 0.35 + 0.5 * math.sin(k * 1.7 + seed))).normalized(); lim = 0.80 + 0.12 * math.sin(k * 3.3 + seed); over = v.dot(n) - lim
            if over > 0: v -= n * over * 0.86
        return v
    b.ball((0, 0, size * squash * 0.55), (size, size * wide, size * squash), "Stone", 72, 44, shape)
    return [b]

def reef():
    """Fills a whole cell and stops everything: a stack of stone with growth on it."""
    b = rock(2, 1.05, 0.80, 0.94)[0]
    for i, (x, y, z, r) in enumerate(((0.42, 0.30, 0.18, 0.40), (-0.44, 0.22, 0.12, 0.42), (0.05, -0.50, 0.12, 0.38))):
        q = rock(5 + i * 3, 0.9, r)[0]; b.add(q.v, q.f, "Stone", m=move(x, y, z - 0.1))
    b.barnacles(40, 9, 0.3, size=(0.03, 0.07)); return [b]

def coral_branch(seed=1, mat="Coral"):
    b = Part("Body"); rng = random.Random(seed)
    def grow(at, way, r, long, depth):
        end = at + way * long; mid = at.lerp(end, 0.5) + Vector((rng.gauss(0, 0.03), rng.gauss(0, 0.03), 0.02)); last = depth == 0
        b.sweep([(*at, r, r), (*mid, r * 0.88, r * 0.88), (*end, r * (0.80 if not last else 0.74), r * (0.80 if not last else 0.74))] + ([(*(end + way * r * 0.8), r * 0.30, r * 0.30)] if last else []), mat, 12, 4, rough=0.020, scale=18, tip=(0.2, 1.0) if last else None)
        if last: return
        for i in range(rng.choice((2, 2, 3))):
            d = (way + Vector((rng.gauss(0, 0.55), rng.gauss(0, 0.55), rng.uniform(0.05, 0.5)))).normalized(); grow(end - way * r * 0.3, d, r * 0.80, long * rng.uniform(0.72, 0.95), depth - 1)
    for i in range(4):
        a = i * math.tau / 4 + rng.random(); d = Vector((math.cos(a) * 0.6, math.sin(a) * 0.6, 1)).normalized(); grow(Vector((math.cos(a) * 0.05, math.sin(a) * 0.05, -0.05)), d, 0.075, 0.27, 3)
    return [b]

def coral_brain():
    b = Part("Body")
    def folds(q):
        w = q * 3.2 + Vector((noise.noise(q * 2.0), noise.noise(q * 2.0 + X * 5), noise.noise(q * 2.0 + Y * 9))) * 2.4; f = math.sin(w.x * 3.4 + math.sin(w.y * 2.6) * 1.6) * math.cos(w.z * 2.2 + w.y)
        return q * (1 + 0.06 * noise.noise(q * 1.6) + 0.035 * math.tanh(f * 2.5))
    b.ball((0, 0, 0.18), (0.48, 0.44, 0.38), "CoralB", 110, 64, folds); return [b]

def polyps(seed=4):
    """A hammer coral: a dome of soft stalks, each with a bright swollen end."""
    b = Part("Body"); rng = random.Random(seed); count = 95
    b.ball((0, 0, 0.08), (0.30, 0.28, 0.22), "Polyp", 20, 12)
    for i in range(count):
        up = 1 - 0.95 * (i + 0.5) / count; a = i * 2.39996 + rng.uniform(-0.15, 0.15); side = (1 - up * up) ** 0.5
        d = Vector((math.cos(a) * side, math.sin(a) * side, up * 0.9 + 0.08)).normalized(); long = rng.uniform(0.40, 0.50); root = d * 0.16 + Z * 0.05; end = root + d * long * 0.78 + Vector((rng.gauss(0, 0.02), rng.gauss(0, 0.02), 0)); r = rng.uniform(0.046, 0.062)
        b.tube([root, root.lerp(end, 0.55), end - d * r], [0.024, 0.020, 0.024], "Polyp", 6, 2)
        # The end is a bean lying across the stalk.
        across = d.cross(Vector((rng.gauss(0, 1), rng.gauss(0, 1), rng.gauss(0, 1)))).normalized() * r * rng.uniform(0.3, 1.1)
        b.tube([end - across * 1.5, end - across + d * r * 0.2, end + d * r * 0.35, end + across + d * r * 0.2, end + across * 1.5], [r * 0.45, r * 0.95, r, r * 0.95, r * 0.45], "Polyp", 8, 2, tip=(-1.0, 0.0))
    return [b]

def fan(seed=3):
    """A sea fan: one flat lace of branches standing across the current."""
    b = Part("Body"); rng = random.Random(seed)
    def grow(at, angle, r, long, depth):
        end = at + Vector((math.sin(angle) * long, rng.gauss(0, 0.02), math.cos(angle) * long)); mid = at.lerp(end, 0.5) + Vector((rng.gauss(0, 0.012), rng.gauss(0, 0.012), 0))
        b.sweep([(*at, r, r), (*mid, r * 0.9, r * 0.9), (*end, r * 0.8, r * 0.8)] + ([(*(end + (end - at) * 0.12), r * 0.4, r * 0.4)] if depth == 0 else []), "Fan", 7, 3, tip=(0.0, 1.0) if depth <= 1 else None)
        if depth == 0: return
        for turn in ((-0.42, 0.40) if depth != 3 else (-0.55, 0.0, 0.55)): grow(end, angle * 0.94 + turn * rng.uniform(0.7, 1.2), r * 0.78, long * rng.uniform(0.74, 0.92), depth - 1)
    grow(Vector((0, 0, -0.06)), 0.0, 0.050, 0.26, 5); return [b]

def ruffle(seed=5):
    """Leather coral: cups with a frilled rim, one above another."""
    b = Part("Body"); rng = random.Random(seed)
    for x, y, z, size, lean in ((0.0, 0.0, 0.30, 0.52, 0.0), (0.34, -0.20, 0.14, 0.38, 0.5), (-0.36, -0.12, 0.18, 0.36, -0.5), (0.02, 0.34, 0.20, 0.36, 0.1)):
        rings, n, rows, start, turn = [], 96, 12, len(b.v), rng.random() * 6
        verts, faces, tips = [], [], []
        for i in range(rows + 1):
            t = i / rows
            for k in range(n):
                a = k * math.tau / n; frill = (math.sin(a * 9 + turn) + 0.5 * math.sin(a * 15 + turn * 2)) * t ** 3
                r = size * (0.10 + 0.90 * t ** 0.8) * (1 + 0.05 * math.sin(a * 3 + turn))
                verts.append(Vector((x + math.cos(a) * r + lean * 0.10 * t, y + math.sin(a) * r, z - (1 - t) ** 1.6 * z * 1.3 + 0.10 * t * t + frill * size * 0.13))); tips.append((max(0.0, (t - 0.55) / 0.45) ** 1.5, 0))
        for i in range(rows):
            for k in range(n): faces.append((i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k))
        low = len(verts)
        verts += [v - Z * 0.022 for v in verts]; tips += tips
        faces += [tuple(low + q for q in reversed(f)) for f in faces]
        for k in range(n): q = rows * n; faces.append((q + (k + 1) % n, q + k, low + q + k, low + q + (k + 1) % n)[::-1])
        b.add(verts, faces, "Ruffle", tips)
    return [b]

def sponge(seed=2):
    b = Part("Body"); rng = random.Random(seed)
    for i in range(6):
        a = i * 1.1 + rng.random(); r = 0.05 + 0.17 * (i > 0); h = rng.uniform(0.35, 0.95); w = rng.uniform(0.08, 0.125); lean = Vector((math.cos(a), math.sin(a), 0)) * 0.22 * (i > 0)
        base = Vector((math.cos(a) * r, math.sin(a) * r, -0.05)); m = aim(base, (lean + Z).normalized())
        b.lathe([(0, w * 0.7), (h * 0.3, w * 0.9), (h * 0.6, w * 0.95), (h, w * 1.15), (h * 1.02, w * 0.95), (h * 0.95, w * 0.72), (h * 0.4, w * 0.6), (h * 0.4, 0)], "Sponge", m, 28, 0.03, lambda k, seg, s=i: 1 + 0.07 * math.sin(k * math.tau * 5 / seg + s) + 0.04 * math.sin(k * math.tau * 11 / seg))
    return [b]

def blade(part, at, height, lean, width, mat, yaw, bend=1.0, wave=0.0, n=9):
    d = Vector((math.cos(yaw), math.sin(yaw), 0)); s = Vector((-d.y, d.x, 0)); verts, faces, tips = [], [], []
    for i in range(n + 1):
        t = i / n; c = Vector(at) + d * lean * t ** (1 + bend) + Z * height * (t - 0.18 * bend * t ** 3); w = width * (1 - t ** 3) * (0.5 + 0.5 * min(1, t * 5))
        for u in (-1, 0, 1): verts.append(c + s * w * u + d * (wave * w * math.sin(t * 24 + u * 1.7) * abs(u) - (0.25 * w if u == 0 else 0))); tips.append((u * 0.5 + 0.5, t))
    for i in range(n):
        for j in range(2): faces.append((i * 3 + j, i * 3 + j + 1, i * 3 + j + 4, i * 3 + j + 3))
    part.add(verts, faces, mat, tips)

def seagrass(seed=1, count=22, height=0.9):
    b = Part("Body"); rng = random.Random(seed)
    for _ in range(count):
        a = rng.random() * math.tau; r = rng.random() ** 0.5 * 0.26; h = height * rng.uniform(0.4, 1.1)
        blade(b, (math.cos(a) * r, math.sin(a) * r, -0.05), h, rng.uniform(0.1, 0.5) * h, 0.022 + 0.012 * rng.random(), "Leaf", a + rng.uniform(-0.9, 0.9), rng.uniform(0.4, 1.4))
    return [b]

def kelp(seed=3):
    b = Part("Body"); rng = random.Random(seed)
    for _ in range(5):
        a = rng.random() * math.tau; r = 0.16 * rng.random(); h = rng.uniform(2.0, 3.6); at = Vector((math.cos(a) * r, math.sin(a) * r, -0.05)); lean = rng.uniform(0.2, 0.8)
        d = Vector((math.cos(a), math.sin(a), 0)); track = [at + d * lean * t ** 1.6 + Z * h * t for t in [i / 10 for i in range(11)]]; b.tube(track, [0.026 - 0.012 * i / 10 for i in range(11)], "Kelp", 7, 2)
        for i in range(1, 11):
            for s in (-1, 1): blade(b, track[i], rng.uniform(0.10, 0.35), rng.uniform(0.45, 0.75), rng.uniform(0.06, 0.09), "Kelp", a + s * 1.4 + rng.uniform(-0.5, 0.5), 0.2, 0.5, 10); b.ball(track[i], (0.036, 0.036, 0.055), "Kelp", 8, 6)
    return [b]

def scallop():
    b = Part("Body"); rows, n = 16, 80; rings = []
    for side, z in ((1, 0.12), (-1, 0.0)):
        rings = []
        for i in range(rows + 1):
            t = i / rows; ring = []
            for k in range(n + 1):
                a = (k / n - 0.5) * 2.35; rib = math.cos(a * 17); r = t * (0.5 + 0.018 * rib * t) * (1 - 0.10 * abs(a / 1.17) ** 3); ring.append(Vector((r * math.cos(a) - 0.2, r * math.sin(a), 0.04 + side * 0.135 * math.sin(min(t * 1.05, 1) * math.pi) ** 0.7 * (1 - abs(a / 1.3) ** 4) + 0.013 * rib * t)))
            rings.append(ring)
        b.rings(rings, "Pearl", closed=False, cap=False)
    for s in (-1, 1): b.plate([(-0.22, 0), (-0.21, s * 0.15), (-0.10, s * 0.13)], 0.03, "Pearl", move(0, 0, 0.05), 0.006)
    return [b]

def starfish():
    b = Part("Body"); n, rows = 100, 10; top = []
    for i in range(rows + 1):
        f = i / rows; ring = []
        for k in range(n):
            a = k * math.tau / n; arm_ = (0.5 + 0.5 * math.cos(a * 5)) ** 1.5; r = (0.13 + 0.33 * arm_) * f; wig = 0.12 * math.sin(a * 2 + 1) * f * arm_
            ring.append(Vector((r * math.cos(a + wig), r * math.sin(a + wig), 0.01 + 0.10 * (1 - f ** 2) ** 0.7 * (0.55 + 0.45 * (1 - f)) + 0.012 * max(0, noise.noise(Vector((r * math.cos(a), r * math.sin(a), 0)) * 22)))))
        top.append(ring)
    b.rings(top, "Star"); return [b]

def can():
    b = Part("Body"); m = move(0, 0, 0.13) @ turn("Z", 20) @ turn("X", 14)
    b.lathe([(-0.24, 0.0), (-0.235, 0.12), (-0.24, 0.145), (-0.225, 0.150)] + [(-0.20 + i * 0.05, 0.142 if i % 2 else 0.150) for i in range(9)] + [(0.225, 0.150), (0.24, 0.145), (0.235, 0.135), (0.0, 0.132), (0.0, 0)], "Rust", m, 32, 0.006)
    b.lathe([(0, 0), (0, 0.142), (0.008, 0.142), (0.008, 0)], "Rust", m @ move(0.26, 0, 0.12) @ turn("Y", -52), 32, 0.003); return [b]

def tire():
    b = Part("Body"); m = aim((0, 0, 0.17), (0.12, 0.05, 1))
    tread = lambda k, seg: 1 + 0.018 * (1 if k % 3 == 0 else 0)
    b.lathe([(-0.12, 0.30), (-0.16, 0.36), (-0.15, 0.50), (-0.11, 0.56), (0.11, 0.56), (0.15, 0.50), (0.16, 0.36), (0.12, 0.30), (0.08, 0.33), (0.07, 0.46), (-0.07, 0.46), (-0.08, 0.33), (-0.12, 0.30)], "Rubber", m, 72, 0.02, tread)
    b.barnacles(26, 6, 0.1, spots=[(0.42, 0.1), (-0.3, 0.3), (0.05, -0.45)]); return [b]

def anchor():
    b = Part("Body"); m = turn("Z", 0)
    b.box((0, 0, 1.0), (0.16, 0.13, 1.9), "Rust", 0.03); b.box((0, 0, 1.72), (0.11, 1.15, 0.13), "Rust", 0.03)
    for s in (-1, 1):
        b.ball((0, s * 0.60, 1.72), (0.095,) * 3, "Rust", 16, 10)
        b.sweep([(0, 0, 0.12, 0.10, 0.10), (0, s * 0.35, 0.16, 0.10, 0.095), (0, s * 0.62, 0.42, 0.085, 0.08), (0, s * 0.74, 0.74, 0.05, 0.05)], "Rust", 14, 7, up=X)
        b.plate([(-0.02, -0.17), (0.22, -0.10), (0.38, 0.0), (0.22, 0.10), (-0.02, 0.17)], 0.05, "Rust", move(0, s * 0.66, 0.50) @ turn("X", -s * 20) @ turn("Y", -90) @ turn("X", 90 + s * 0), 0.012)
    b.sweep([(0, math.sin(i * math.tau / 24) * 0.17, 2.06 + math.cos(i * math.tau / 24) * 0.17, 0.035, 0.035) for i in range(25)], "Rust", 12, 1, up=X)
    b.barnacles(40, 2, 0.1, size=(0.03, 0.06)); return [b]

# --- landmarks of the other floors -------------------------------------------------------

def basalt(seed=3, tall=0.72):
    b = Part("Body"); rng = random.Random(seed)
    for q in range(-3, 4):
        for r in range(-3, 4):
            x, y = (q + r * 0.5) * 0.30, r * 0.26; d = math.hypot(x, y)
            if d > 0.74: continue
            h = max(0.12, tall * (1.05 - d * 0.95) + rng.uniform(-0.16, 0.16))
            b.lathe([(-0.2, 0.166), (h - 0.02, 0.160), (h, 0.140), (h - 0.012, 0)], "Basalt", aim((x, y, 0), (rng.gauss(0, 0.03), rng.gauss(0, 0.03), 1)), 6, 0.012)
    return [b]

def vent():
    """A black smoker: chimneys of what the hot water left behind, red-hot inside."""
    b = Part("Body"); rng = random.Random(5)
    b.ball((0, 0, -0.05), (0.80, 0.78, 0.30), "Basalt", 40, 18, lambda p: p * (1 + lumps(p, 3.0, 0.22, 4)))
    for x, y, h, r in ((0.0, 0.0, 1.0, 0.27), (0.36, 0.18, 0.58, 0.17), (-0.30, 0.30, 0.66, 0.18), (-0.18, -0.38, 0.46, 0.16), (0.30, -0.32, 0.36, 0.14)):
        s = rng.random() * 9; path = []
        for i in range(7):
            t = i / 6; path.append((x + 0.05 * math.sin(t * 5 + s), y + 0.05 * math.cos(t * 4 + s), h * t, r * (1.15 - 0.45 * t) + 0.03 * math.sin(t * 17 + s), r * (1.15 - 0.45 * t) + 0.03 * math.sin(t * 17 + s)))
        b.sweep(path, "Basalt", 28, 5, up=X, rough=0.05, scale=7)
        c = Vector(path[-1][:3]); k = r * 0.70
        b.lathe([(-0.05, k * 0.9), (0.02, k * 1.16), (0.06, k * 0.95), (0.03, k * 0.66), (-0.08, k * 0.58)], "Rust", aim(c, Z), 26, 0.01, lambda j, seg, s=s: 1 + 0.10 * math.sin(j * 0.9 + s))
        b.lathe([(0.0, 0), (0.012, k * 0.45), (0.0, k * 0.70)], "Ember", aim(c, Z), 20, 0.004)
    for i in range(9):
        a = i * 0.7 + 0.2; b.tube([(math.cos(a) * 0.30, math.sin(a) * 0.30, 0.34), (math.cos(a + 0.1) * 0.52, math.sin(a + 0.1) * 0.52, 0.26), (math.cos(a) * 0.72, math.sin(a) * 0.74, 0.06)], [0.040, 0.050, 0.020], "Ember", 6, 4)
    return [b]

def den(seed=6):
    """A way through the mud: a low mound around a hatch with a ring of light, dark inside. Flat enough for somebody to stand over it,
    and narrower than its field with a deep foot, because there may be an abyss next to it."""
    b = Part("Body"); rng = random.Random(seed); wave = lambda k, seg: 1 + 0.05 * math.sin(k * math.tau * 5 / seg) + 0.03 * math.sin(k * math.tau * 11 / seg + 1); flat = aim((0, 0, 0), Z)
    b.lathe([(0.03, 0), (0.03, 0.40), (0.15, 0.52), (0.17, 0.60), (0.13, 0.65), (0.05, 0.70), (-0.06, 0.73), (-0.60, 0.70)][::-1], "Rust", flat, 72, 0.02, wave)
    b.lathe([(0.02, 0.60), (0.18, 0.60), (0.215, 0.57), (0.215, 0.50), (0.17, 0.465), (0.055, 0.36), (0.040, 0)], "Iron", flat, 48, 0.012)
    b.lathe([(0.050, 0.350), (0.062, 0.335), (0.048, 0)], "Eye", flat, 40, 0.004)
    round_ = lambda r, z, w, mat: b.tube([(r * math.cos(math.tau * i / 48), r * math.sin(math.tau * i / 48), z) for i in range(49)], [w] * 49, mat, 8, 1)
    round_(0.455, 0.172, 0.022, "Strip"); round_(0.345, 0.066, 0.009, "Strip"); round_(0.585, 0.205, 0.010, "Brass")
    for i in range(6):
        a = math.tau * (i + 0.5) / 6; d = Vector((math.cos(a), math.sin(a), 0)); b.bolt(d * 0.535 + Z * 0.215, Z, 0.030)
    for i in range(16):
        a = rng.random() * math.tau; r = rng.uniform(0.64, 0.72); s = rng.uniform(0.03, 0.055); b.ball((r * math.cos(a), r * math.sin(a), 0.12 - (r - 0.64) * 1.4), (s, s * 0.9, s * 0.6), "Stone", 12, 8, lambda p: p * (1 + lumps(p, 5.0, 0.25, 3)))
    return [b]

def ore(seed=3):
    """Iron that grew in the mud for a million years, and what somebody already knocked off it."""
    b = Part("Body"); rng = random.Random(seed)
    for x, y, z, s, mat in ((0.0, 0.02, 0.24, 0.52, "Rust"), (0.38, 0.22, 0.14, 0.32, "Iron"), (-0.40, 0.18, 0.16, 0.34, "Rust"), (0.10, -0.42, 0.12, 0.31, "Iron"), (-0.30, -0.32, 0.10, 0.26, "Rust"), (0.46, -0.20, 0.08, 0.22, "Rust"), (0.10, 0.10, 0.66, 0.30, "Iron")):
        k = rng.random() * 9; b.ball((x, y, z), (s, s * 0.95, s * 0.86), mat, 40, 26, lambda p, k=k: p * (1 + lumps(p * 0.62 + Vector((k, 0, 0)), 2.6, 0.24, 4)))
    for i in range(7):
        a = i * 0.9 + 0.3; b.tube([(math.cos(a) * 0.20, math.sin(a) * 0.20, 0.86 - i * 0.04), (math.cos(a + 0.2) * 0.50, math.sin(a + 0.2) * 0.50, 0.52), (math.cos(a + 0.1) * 0.70, math.sin(a + 0.1) * 0.68, 0.10)], [0.020, 0.030, 0.012], "Brass", 6, 5)
    return [b]

# --- the city in the mud ----------------------------------------------------------------
# Sign, Pane: tubes and large panes in the colour of the quarter, which the game gives them (BoardTerrain.QUARTERS). Door, Window: warm, the same everywhere.
# Light is dear here: most of a building is dark, one or two things on it shine.

def ringed(cx, cy, r, turns=1.0, start=0.0, end=None, many=14): return [(cx + (r + ((end if end is not None else r) - r) * i / many) * math.cos(start + math.tau * turns * i / many), cy + (r + ((end if end is not None else r) - r) * i / many) * math.sin(start + math.tau * turns * i / many)) for i in range(many + 1)]

## What the crustaceans sell to each other: strokes in a square from -1 to 1.
PICTURES = {
    "claw": [[(-0.1, -0.95), (-0.35, -0.3), (-0.6, 0.2), (-0.45, 0.75), (-0.05, 0.95)], [(-0.1, -0.95), (0.35, -0.35), (0.62, 0.2), (0.5, 0.7)], [(-0.05, 0.95), (-0.15, 0.45), (0.0, 0.12), (0.22, 0.35), (0.5, 0.7)]],
    "shell": [ringed(0.05, 0.0, 0.12, 2.1, 0.0, 0.85, 34), [(0.05, -0.85), (-0.75, -0.85)]],
    "battery": [[(-0.5, -0.9), (0.5, -0.9)], [(0.5, -0.9), (0.5, 0.62)], [(0.5, 0.62), (-0.5, 0.62)], [(-0.5, 0.62), (-0.5, -0.9)], [(-0.2, 0.86), (0.2, 0.86)], [(0.14, 0.4), (-0.2, -0.16)], [(-0.2, -0.16), (0.2, -0.16)], [(0.2, -0.16), (-0.14, -0.7)]],
    "limb": [[(-0.85, 0.35), (-0.3, 0.85)], [(-0.3, 0.85), (0.3, 0.3)], [(0.3, 0.3), (0.6, -0.9)], ringed(-0.3, 0.85, 0.12, 1.0, 0.0, None, 8), ringed(0.3, 0.3, 0.12, 1.0, 0.0, None, 8)],
    "nut": [[(0.86 * math.cos(math.tau * k / 6), 0.86 * math.sin(math.tau * k / 6)), (0.86 * math.cos(math.tau * (k + 1) / 6), 0.86 * math.sin(math.tau * (k + 1) / 6))] for k in range(6)] + [ringed(0, 0, 0.40)],
    "fish": [[(-0.9, 0.4), (-0.45, 0.0), (0.25, -0.45), (0.9, 0.0), (0.25, 0.45), (-0.45, 0.0), (-0.9, -0.4)], [(-0.9, 0.4), (-0.9, -0.4)], ringed(0.45, 0.08, 0.07, 1.0, 0.0, None, 6)],
}
def stroke(b, points, mat, r=0.016): return b.tube(points, [r] * len(points), mat, 6, 1 if len(points) > 8 or len(points) == 2 else 3)
def picture(b, what, at, size, mat, r=0.013, both=0.036, m=None):
    """Drawn on the front of something flat, and on its back when `both` says how thick it is."""
    m = m or Matrix.Identity(4)
    for face in ((-1, 1) if both else (0,)):
        for line in PICTURES[what]: stroke(b, [m @ Vector((at[0] + x * size, at[1] + face * both, at[2] + y * size)) for x, y in line], mat, r)

def board(b, at, whats, wide=0.30):
    """A sign that hangs off a wall: pictures one above another, a tube down one edge."""
    x, y, z = at; tall = wide * len(whats) * 1.02; b.box(at, (wide, 0.06, tall), "Dark", 0.014); b.box((x - wide * 0.52, y, z), (0.014, 0.066, tall * 0.98), "Sign", 0.003)
    for k, what in enumerate(whats): picture(b, what, (x, y, z + tall / 2 - (k + 0.5) * tall / len(whats)), wide * 0.33, "Sign", 0.012)

def lightbox(b, at, wide, tall, whats, m=None):
    """A large pane with light behind it and dark pictures on it: soft, not sharp."""
    x, y, z = at; m = m or Matrix.Identity(4); b.box(at, (wide + 0.07, 0.09, tall + 0.07), "Frame", 0.016, m)
    for face in (-1, 1): b.box((x, y + face * 0.040, z), (wide, 0.018, tall), "Pane", 0.004, m)
    across = wide >= tall; many = len(whats); step = (wide if across else tall) / many
    for k, what in enumerate(whats):
        o = ((k + 0.5) - many / 2) * step; picture(b, what, (x + (o if across else 0), y, z - (0 if across else o)), min(wide, tall, step) * 0.34, "Dark", 0.016, 0.052, m)

def script(b, at, size, rng, mat, both=0.036):
    """One letter of a language nobody reads: a few straight strokes on a grid."""
    grid = [(-1, 1), (0, 1), (1, 1), (-1, 0), (0, 0), (1, 0), (-1, -1), (0, -1), (1, -1)]
    lines = rng.sample([(0, 2), (3, 5), (6, 8), (0, 6), (1, 7), (2, 8), (4, 8), (4, 6), (1, 3)], 4)
    for face in (-1, 1):
        for i, j in lines: stroke(b, [(at[0] + grid[k][0] * size, at[1] + face * both, at[2] + grid[k][1] * size) for k in (i, j)], mat, size * 0.15)

def banner(b, at, what, letters, rng, wide=0.30):
    """A tall sign: a picture of what they sell and the rest of it in letters."""
    x, y, z = at; tall = wide * (1.05 + letters * 0.72); b.box(at, (wide, 0.06, tall), "Dark", 0.010)
    for s in (-1, 1): b.box((x + s * wide * 0.52, y, z), (0.014, 0.066, tall), "Sign", 0.003)
    picture(b, what, (x, y, z + tall / 2 - wide * 0.52), wide * 0.32, "Sign", 0.012)
    for k in range(letters): script(b, (x, y, z + tall / 2 - wide * (1.40 + k * 0.72)), wide * 0.23, rng, "Sign")

def lit(b, rng, m, wide, deep, low, high, share=0.35, step=(0.075, 0.095)):
    """Rows of small windows on four walls. Whole floors are dark and others are not."""
    rows = int((high - low) / step[1])
    for side in range(4):
        w, d = (wide, deep) if side % 2 == 0 else (deep, wide); q = m @ turn("Z", 90 * side); many = int((w - 0.06) / step[0])
        for r in range(rows):
            busy = rng.random()
            for c in range(many):
                if rng.random() > share * (2.0 if busy > 0.55 else 0.35): continue
                x = (c - (many - 1) / 2) * step[0]; h = low + (r + 0.5) * step[1]; k = 0.024
                b.add([q @ Vector(v) for v in ((x - k, -d / 2 - 0.006, h - 0.018), (x + k, -d / 2 - 0.006, h - 0.018), (x + k, -d / 2 - 0.006, h + 0.018), (x - k, -d / 2 - 0.006, h + 0.018))], [(0, 1, 2, 3)], "Window")

def house(b, rng, x, y, wide, deep, low, high, mat="Dark", share=0.35, angle=0.0):
    """One body of a tower: a sharp block with ribs up its corners, floors and windows."""
    m = move(x, y, 0) @ turn("Z", angle); b.box((0, 0, (low + high) / 2), (wide, deep, high - low), mat, 0.012, m)
    for sx in (-1, 1):
        for sy in (-1, 1): b.box((sx * wide / 2, sy * deep / 2, (low + high) / 2 + 0.02), (0.045, 0.045, high - low + 0.04), "Wall", 0.006, m)
    b.box((0, 0, high), (wide + 0.07, deep + 0.07, 0.05), "Tin", 0.008, m)
    if high - low > 0.9: b.box((0, 0, low + (high - low) * 0.6), (wide + 0.05, deep + 0.05, 0.04), "Wall", 0.006, m)
    lit(b, rng, m, wide, deep, max(low, 0.06) + 0.04, high - 0.05, share)
    if high - max(low, 0) > 0.7:
        for k in range(rng.randint(2, 4)):      # coolers hung on the walls, and pipes that run past them
            q = m @ turn("Z", 90 * rng.choice((0, 0, 1, 3))); z = rng.uniform(max(low, 0) + 0.25, high - 0.2); x = rng.uniform(-0.25, 0.25) * wide
            side = q.to_3x3() @ Vector((0, -1, 0)); far = (deep if abs((m.to_3x3().inverted() @ side).y) > 0.5 else wide) / 2
            b.box((x, -far - 0.05, z), (0.16, 0.10, 0.13), "Tin", 0.008, q); b.lathe([(0, 0.05), (0.012, 0.05), (0.012, 0.036), (0.004, 0)], "Dark", aim(q @ Vector((x, -far - 0.10, z)), side), 10, 0.002)
        for k in range(2): x = (0.30 + k * 0.09) * wide; b.tube([m @ Vector((x, -deep / 2 - 0.03, max(low, 0))), m @ Vector((x, -deep / 2 - 0.03, high - 0.15 - k * 0.12)), m @ Vector((x, -deep / 2 + 0.02, high - 0.10 - k * 0.12))], [0.018] * 3, "Rust" if k else "Tin", 6, 1)
    return m

def roof(b, rng, x, y, z, wide, deep):
    """Coolers, tanks and pipes, as on every roof."""
    for k in range(3):
        px, py = x + rng.uniform(-0.3, 0.3) * wide, y + rng.uniform(-0.3, 0.3) * deep; t = rng.uniform(0.06, 0.14)
        if k: b.box((px, py, z + t / 2), (wide * rng.uniform(0.2, 0.34), deep * rng.uniform(0.2, 0.34), t), rng.choice(("Tin", "Tin")), 0.008)
        else: b.lathe([(0, 0), (0, wide * 0.15), (t, wide * 0.15), (t + 0.01, wide * 0.11), (t - 0.02, 0)], "Tin", aim((px, py, z), Z), 18, 0.004)

def duct(b, points, r=0.032, mat="Tin"): b.tube(points, [r] * len(points), mat, 7, 1)
def mast(b, x, y, z, tall):
    b.tube([(x, y, z), (x, y, z + tall)], [0.018, 0.007], "Wall", 6, 1); b.ball((x, y, z + tall), (0.026, 0.026, 0.026), "Sign", 8, 6)

def spire(seed=4):
    """The highest one: a needle in four steps with one line of light down its front."""
    b = Part("Body"); rng = random.Random(seed); z = -0.4
    for k, (w, top) in enumerate(((0.62, 1.15), (0.50, 2.05), (0.36, 2.75), (0.22, 3.15))): house(b, rng, 0, 0, w, w * 0.86, z, top, "Dark" if k % 2 else "Wall", 0.30); z = top - 0.02
    for w, low, top in ((0.62, 0.35, 1.10), (0.50, 1.20, 2.00), (0.36, 2.10, 2.70)): b.box((0.0, -w * 0.43 - 0.012, (low + top) / 2), (0.030, 0.026, top - low), "Sign", 0.004)
    for s in (-1, 1): b.box((s * 0.36, 0.05, 0.55), (0.14, 0.34, 1.7), "Tin", 0.012); duct(b, [(s * 0.36, 0.05, 1.38), (s * 0.36, 0.05, 1.56), (s * 0.24, 0.05, 1.56)])
    mast(b, 0, 0, 3.15, 0.45); mast(b, 0.07, 0.05, 3.15, 0.25); banner(b, (-0.50, -0.20, 1.75), "claw", 3, rng, 0.26); return [b]

def tower(seed=2):
    """A bundle of towers that lean on each other, with bridges between them and one enormous pane."""
    b = Part("Body"); rng = random.Random(seed)
    for x, y, w, d, top, mat in ((0.04, 0.20, 0.62, 0.50, 2.55, "Dark"), (-0.46, 0.02, 0.42, 0.46, 1.75, "Wall"), (0.52, 0.04, 0.38, 0.48, 2.05, "Wall"), (0.12, -0.34, 0.46, 0.34, 0.95, "Dark")): house(b, rng, x, y, w, d, -0.4, top, mat); roof(b, rng, x, y, top + 0.02, w, d)
    for z in (1.15, 1.62): b.box((0.36, -0.10, z), (0.30, 0.10, 0.09), "Tin", 0.008); b.box((0.36, -0.156, z), (0.26, 0.008, 0.02), "Window", 0.002)
    duct(b, [(-0.24, -0.14, 0.0), (-0.24, -0.14, 1.42), (-0.16, -0.08, 1.50)]); duct(b, [(0.72, -0.12, 0.0), (0.72, -0.12, 1.70), (0.62, -0.12, 1.80)], 0.026)
    lightbox(b, (0.03, -0.10, 1.90), 0.44, 0.80, ("claw", "battery")); banner(b, (-0.60, -0.30, 1.05), "nut", 3, rng); mast(b, 0.14, 0.26, 2.55, 0.35); return [b]

def block(seed=9):
    """Boxes to live in, piled up crookedly, with wires, roofs of tin and laundry of cables."""
    b = Part("Body"); rng = random.Random(seed); z = -0.4
    for k in range(6):
        top = max(z, 0) + 0.34; w, d = rng.uniform(0.82, 1.12) - k * 0.05, rng.uniform(0.62, 0.80) - k * 0.03; x, y = rng.uniform(-0.11, 0.11), rng.uniform(-0.06, 0.08)
        house(b, rng, x, y, w, d, z, top - 0.03, ("Dark", "Tin", "Wall")[k % 3], 0.5)
        if k in (1, 3): b.box((x + rng.uniform(-0.2, 0.2), y - d / 2 - 0.09, top - 0.10), (0.40, 0.20, 0.018), "Rust", 0.004); b.box((x, y - d / 2 - 0.02, top - 0.06), (w * 0.9, 0.014, 0.016), "Sign", 0.003)
        if k % 2: b.box((x + w / 2 + 0.05, y - 0.08, top - 0.16), (0.12, 0.16, 0.14), "Tin", 0.010)
        z = top
    roof(b, rng, 0, 0, z, 0.8, 0.6); duct(b, [(0.50, -0.36, 0.0), (0.50, -0.36, 1.25), (0.40, -0.26, 1.38)]); duct(b, [(-0.54, -0.34, 0.2), (-0.54, -0.34, 1.7), (-0.40, -0.20, 1.8)], 0.024)
    banner(b, (0.62, -0.42, 1.20), "limb", 2, rng); mast(b, -0.2, 0.1, z, 0.4); return [b]

def reactor(seed=3):
    """The power station: a light core between coils, cables as thick as a leg."""
    b = Part("Body"); rng = random.Random(seed); m = aim((0, 0, 0), Z); b.lathe([(-0.4, 0), (-0.4, 0.96), (0.22, 0.90), (0.28, 0.80), (0.28, 0)], "Dark", m, 8, 0.014)
    b.lathe([(0.16, 0), (0.16, 0.66), (0.34, 0.70), (0.42, 0.60), (0.42, 0)], "Wall", m, 8, 0.02); b.lathe([(0.40, 0.33), (1.52, 0.33), (1.52, 0)], "Pane", m, 24, 0.006)
    for z in (0.62, 0.94, 1.26):
        b.lathe([(z - 0.08, 0.36), (z - 0.08, 0.54), (z + 0.08, 0.54), (z + 0.08, 0.36)], "Tin", m, 24, 0.012)
        for i in range(12): a = math.tau * i / 12; b.box((0.55, 0, 0), (0.05, 0.08, 0.20), "Tin", 0.008, move(0, 0, z) @ Matrix.Rotation(a, 4, "Z"))
    b.lathe([(1.44, 0), (1.44, 0.54), (1.62, 0.54), (1.74, 0.34), (1.74, 0)], "Wall", m, 8, 0.016); mast(b, 0.1, 0.1, 1.7, 0.5)
    for k in range(4):
        a = math.radians(45 + 90 * k); d = Vector((math.cos(a), math.sin(a), 0)); b.tube([d * 0.66 + Z * 0.20, d * 0.66 + Z * 1.60], [0.050] * 2, "Wall", 6, 1)
        e = d.cross(Z) * rng.uniform(-0.2, 0.2); b.tube([d * 0.70 + Z * 0.36, d * 0.92 + Z * 0.42, d * 1.14 + e + Z * 0.16, d * 1.30 + e * 1.6 - Z * 0.12], [0.075] * 4, "Rubber", 9, 5)
    lightbox(b, (0, -0.90, 0.52), 0.56, 0.36, ("battery", "nut")); return [b]

def shutter(b, x, y, z, wide, tall, open_=0.55):
    """A workshop gate, not quite closed: light comes from under it."""
    b.box((x, y, z), (wide + 0.12, 0.10, tall + 0.10), "Wall", 0.012); f = y - 0.054; q = tall * open_
    b.add([(x - wide / 2, f, z - tall / 2), (x + wide / 2, f, z - tall / 2), (x + wide / 2, f, z + tall / 2), (x - wide / 2, f, z + tall / 2)], [(0, 1, 2, 3)], "Door")
    n = max(3, int((tall - q) / 0.06))
    for k in range(n): b.box((x, f - 0.012, z + tall / 2 - (k + 0.5) * (tall - q) / n), (wide, 0.03, (tall - q) / n * 0.88), "Tin", 0.006)

def lair(seed=7):
    """Open all night: a low bunker with its gate half down."""
    b = Part("Body"); rng = random.Random(seed); house(b, rng, 0, 0.10, 1.10, 0.76, -0.4, 0.62, "Dark", 0.0); house(b, rng, -0.24, 0.18, 0.50, 0.46, 0.60, 1.00, "Wall", 0.5)
    shutter(b, 0.10, -0.29, 0.27, 0.66, 0.44, 0.5); b.box((0.10, -0.42, 0.56), (0.84, 0.24, 0.02), "Rust", 0.004); banner(b, (0.40, -0.12, 0.88), "limb", 1, rng, 0.26); roof(b, rng, -0.24, 0.18, 1.02, 0.5, 0.4); return [b]

SHELL = [(0.0, -0.33), (0.16, -0.37), (0.34, -0.31), (0.48, -0.20), (0.66, -0.10), (0.54, 0.02), (0.60, 0.14), (0.42, 0.24), (0.24, 0.35), (0.0, 0.37)]
PALM = [(-0.07, 0.0), (0.09, 0.0), (0.18, 0.12), (0.20, 0.30), (0.26, 0.46), (0.22, 0.64), (0.10, 0.80), (0.12, 0.62), (0.06, 0.58), (0.10, 0.49), (0.04, 0.45), (0.06, 0.36), (-0.03, 0.31), (-0.15, 0.29), (-0.17, 0.13)]
JAW = [(-0.03, 0.31), (-0.15, 0.27), (-0.25, 0.42), (-0.24, 0.60), (-0.07, 0.80), (-0.10, 0.62), (-0.04, 0.57), (-0.10, 0.50), (-0.04, 0.45), (-0.09, 0.38)]
def diner(seed=11):
    """Everybody knows this one: a repair shop under a war machine in the shape of a crab, which cuts the air with its big claw (Claw)."""
    b = Part("Body"); rng = random.Random(seed)
    house(b, rng, 0, 0.25, 2.70, 1.10, -0.4, 0.66, "Dark", 0.0); shutter(b, 0, -0.33, 0.28, 1.90, 0.46, 0.55)
    for x, w, top in ((-1.28, 0.44, 1.42), (1.30, 0.40, 1.12)): house(b, rng, x, 0.40, w, 0.56, -0.4, top, "Wall", 0.45); roof(b, rng, x, 0.40, top + 0.02, w, 0.5)
    for s in (-1, 1): duct(b, [(s * 1.10, -0.34, 0.0), (s * 1.10, -0.34, 0.62), (s * 1.02, -0.20, 0.80)], 0.045)
    m = move(0, -0.10, 0.98) @ turn("X", 34) @ Matrix.Scale(1.46, 4)
    whole = SHELL + [(-x, y) for x, y in SHELL[-2:0:-1]]
    b.rings([[m @ Vector((x * k, y * k, z)) for x, y in whole] for k, z in ((0.70, -0.16), (0.96, -0.05), (1.0, 0.0), (0.93, 0.05), (0.72, 0.12))], "Dark")
    b.tube([m @ Vector((x * 1.015, y * 1.015, 0.012)) for x, y in whole + whole[:1]], [0.017] * (len(whole) + 1), "Sign", 6, 1)
    lift = lambda z: m @ move(0, 0, z)
    for s in (-1, 1):
        side = lambda points: [(s * x, y) for x, y in points][::s]
        b.plate(side([(0.12, -0.25), (0.30, -0.22), (0.42, -0.10), (0.38, 0.10), (0.24, 0.22), (0.12, 0.24)]), 0.05, "Wine", lift(0.13)); b.plate(side([(0.17, -0.06), (0.30, -0.08), (0.30, 0.06), (0.20, 0.14), (0.17, 0.12)]), 0.04, "Iron", lift(0.165))
        for k in range(3): b.box((s * 0.235, -0.02 + k * 0.045, 0.195), (0.09, 0.014, 0.012), "Dark", 0.003, m)
        b.plate(side([(0.05, -0.33), (0.36, -0.25), (0.33, -0.17), (0.10, -0.21)]), 0.05, "Dark", lift(0.175)); b.tube([m @ Vector((s * 0.09, -0.325, 0.150)), m @ Vector((s * 0.31, -0.265, 0.165))], [0.030, 0.022], "Door", 6, 1)      # sensors under a brow, not eyes
        for k in (0, 1): b.tube([m @ Vector((s * (0.40 + k * 0.07), 0.16, 0.10)), m @ Vector((s * (0.60 + k * 0.05), 0.27, 0.20))], [0.030, 0.018], "Steel", 7, 1)
        for k in range(4):
            y = 0.02 - k * 0.09; out = 0.88 - 0.05 * k; leg = [m @ Vector(q) for q in ((s * 0.44, y, -0.03), (s * (out - 0.18), y + 0.05 - 0.05 * k, 0.17), (s * out, y - 0.04 - 0.09 * k, 0.02), (s * (out + 0.03), y - 0.14 - 0.12 * k, -0.24))]
            for i, r in enumerate((0.075, 0.062, 0.050)): b.tube(leg[i:i + 2], [r, r * (0.80 if i < 2 else 0.12)], ("Frame", "Dark", "Iron")[i], 4 if i else 6, 1)
            for q in leg[1:3]: b.ball(q, (0.062, 0.062, 0.062), "Alloy", 8, 6)
            b.tube([leg[0] + Vector((0, 0, 0.09)), leg[1] + Vector((0, 0, 0.05))], [0.016] * 2, "Steel", 6, 1)
        big = 1.22 if s < 0 else 0.92; joint = Vector((s * 0.68, 0.24, 0.14)); arm = [m @ Vector((s * 0.42, 0.12, 0.0)), m @ Vector((s * 0.64, 0.10, 0.12)), m @ joint]
        b.tube(arm[:2], [0.11, 0.095], "Frame", 6, 1); b.tube(arm[1:], [0.10, 0.10], "Iron", 6, 1); b.ball(arm[1], (0.13, 0.13, 0.13), "Alloy", 12, 8)
        c = m @ Matrix.Translation(joint) @ turn("Z", s * -38) @ Matrix.Scale(big, 4); shape = lambda points: [(s * x, y) for x, y in points][::s]
        pivot = c @ Vector((s * -0.09, 0.31, 0.0)); jaw = Part("Claw", pivot, "Body") if s < 0 else b
        for part, outline, inner in ((b, PALM, [(-0.10, 0.06), (0.07, 0.05), (0.13, 0.14), (0.14, 0.28), (-0.10, 0.25)]), (jaw, JAW, [(-0.14, 0.33), (-0.21, 0.43), (-0.20, 0.56), (-0.13, 0.52), (-0.11, 0.38)])):
            part.plate(shape(outline), 0.15, "Dark", c, 0.016); part.plate(shape(inner), 0.05, "Wine", c @ move(0, 0, 0.085)); line = shape(outline) + shape(outline)[:1]
            part.tube([c @ Vector((x, y, 0.076)) for x, y in line], [0.013] * len(line), "Sign", 5, 1)
        b.lathe([(-0.10, 0), (-0.10, 0.065), (0.11, 0.065), (0.12, 0.04), (0.12, 0)], "Steel", aim(pivot, c.to_3x3() @ Z), 14, 0.006)
        if s < 0: claw = jaw
    b.plate([(-0.07, -0.24), (0.07, -0.24), (0.09, 0.10), (0.0, 0.30), (-0.09, 0.10)], 0.06, "Alloy", lift(0.15)); b.lathe([(0.0, 0.0), (0.0, 0.055), (0.03, 0.055), (0.03, 0)], "Sign", aim(m @ Vector((0, 0.02, 0.18)), m.to_3x3() @ Z), 6, 0.003)
    return [b, claw]

def post(b, tall):
    b.box((0, 0.02, -0.1), (0.36, 0.32, 0.5), "Wall", 0.02)
    for s in (-1, 1): b.box((s * 0.09, 0.02, tall / 2), (0.04, 0.05, tall), "Tin", 0.006)

def sign(seed=5):
    """Wide: a claw and what it means, in letters."""
    b = Part("Body"); rng = random.Random(seed); post(b, 0.95); b.box((0, 0.02, 1.16), (1.20, 0.06, 0.52), "Dark", 0.012); picture(b, "claw", (-0.38, 0.02, 1.16), 0.19, "Sign", 0.015)
    for k in range(3): script(b, (0.0 + k * 0.23, 0.02, 1.18), 0.085, rng, "Sign")
    for z in (0.93, 1.39): b.box((0, 0.02, z), (1.16, 0.068, 0.014), "Sign", 0.003)
    return [b]

def sign_b():
    """A tall pane with light in it."""
    b = Part("Body"); post(b, 0.6); b.box((0, 0.02, 1.14), (0.54, 0.08, 1.18), "Dark", 0.012)
    for sx in (-1, 1): b.box((sx * 0.245, 0.02, 1.14), (0.018, 0.10, 1.10), "Sign", 0.004)
    for k, what in enumerate(("battery", "limb")): picture(b, what, (0, 0.02, 1.40 - k * 0.50), 0.18, "Sign", 0.017, 0.046)
    b.box((0, 0.02, 0.66), (0.40, 0.10, 0.08), "Pane", 0.006); return [b]

def sign_c(seed=8):
    """Two tall ones on one post, back to back."""
    b = Part("Body"); rng = random.Random(seed); post(b, 1.5); banner(b, (-0.24, 0.0, 1.12), "nut", 3, rng, 0.28); banner(b, (0.24, 0.04, 0.98), "claw", 2, rng, 0.28); return [b]

def anemone(seed=2):
    """A wreath of arms around an open middle, so that whoever is caught in it can be seen."""
    b = Part("Body"); rng = random.Random(seed)
    b.lathe([(0, 0), (0, 0.66), (0.05, 0.70), (0.09, 0.62), (0.05, 0.42), (0.035, 0)], "Fleshy", aim((0, 0, -0.03), Z), 48, 0.02, lambda k, seg: 1 + 0.03 * math.sin(k * math.tau * 9 / seg))
    for ring, count, long in ((0.64, 30, 0.42), (0.52, 24, 0.34), (0.40, 16, 0.20)):
        for i in range(count):
            a = math.tau * (i + rng.random() * 0.5) / count; d = Vector((math.cos(a), math.sin(a), 0)); side = Z.cross(d) * rng.uniform(-0.12, 0.12); h = long * rng.uniform(0.8, 1.15); base = d * ring
            b.tube([base, base + d * 0.06 + Z * h * 0.45, base + d * 0.15 + side + Z * h * 0.85, base + d * (0.20 - 0.10 * rng.random()) + side * 1.8 + Z * h, base + d * (0.20 - 0.10 * rng.random()) + side * 1.8 + Z * (h + 0.03)], [0.036, 0.032, 0.026, 0.032, 0.012], "Tentacle", 8, 4, tip=(0.0, 1.0))
    return [b]

def drum(b, m, mat, seed):
    rng = random.Random(seed); dent = lambda k, seg: 1 - 0.05 * math.exp(-((k - seg * 0.3) / 3.0) ** 2)
    b.lathe([(0, 0), (0, 0.24), (-0.015, 0.25), (-0.015, 0.265), (0.02, 0.265), (0.03, 0.25), (0.22, 0.25), (0.24, 0.265), (0.26, 0.25), (0.44, 0.25), (0.46, 0.265), (0.48, 0.25), (0.68, 0.25), (0.69, 0.265), (0.72, 0.265), (0.72, 0.25), (0.70, 0.24), (0.70, 0)], mat, m, 36, 0.006, dent)
    b.bolt(m @ Vector((0.70, 0.13, 0.05)), m.to_3x3() @ X, 0.035)

def drums():
    b = Part("Body")
    drum(b, aim((0.22, 0.26, -0.03), (0.03, 0.02, 1)), "Plastic", 1); drum(b, aim((-0.34, 0.16, -0.03), (-0.05, 0.04, 1)), "Rust", 2); drum(b, aim((0.04, -0.34, -0.03), (0.10, -0.06, 1)), "Rust", 3)
    drum(b, aim((-0.42, -0.12, 0.92), (1, 0.16, 0.05)), "Iron", 4); b.barnacles(26, 4, 0.1, spots=[(0.2, 0.3), (-0.3, 0.2), (0.0, -0.1)], size=(0.03, 0.06)); return [b]

def engine():
    """What is left of the engine room."""
    b = Part("Body"); b.box((0, 0, 0.26), (1.12, 0.62, 0.60), "Rust", 0.04); b.box((0, 0, 0.60), (0.96, 0.44, 0.16), "Iron", 0.03)
    for i in range(4):
        x = -0.36 + i * 0.24; b.lathe([(0, 0.10), (0.05, 0.10), (0.05, 0.075), (0.20, 0.070), (0.22, 0.05), (0.22, 0)], "Iron" if i % 2 else "Brass", aim((x, 0, 0.66), Z), 22, 0.008)
        for s in (-1, 1): b.tube([(x, s * 0.20, 0.62), (x, s * 0.42, 0.58), (x + 0.03, s * 0.48, 0.34)], [0.05, 0.055, 0.05], "Rust", 12, 5)
    b.tube([(-0.52, 0.48, 0.30), (0.54, 0.48, 0.30)], [0.075] * 2, "Iron", 14, 2); b.tube([(-0.52, -0.48, 0.30), (0.54, -0.48, 0.30)], [0.075] * 2, "Iron", 14, 2)
    b.lathe([(0, 0), (0, 0.32), (0.08, 0.34), (0.08, 0.25), (0.04, 0.24), (0.04, 0.08), (0.12, 0.08), (0.12, 0)], "Iron", aim((0.56, 0, 0.34), X), 40, 0.01)
    b.barnacles(30, 9, 0.1, size=(0.03, 0.06)); return [b]

def ribs():
    """Frames of the hull with some planking left; only stands around the board."""
    b = Part("Body")
    for i in range(5):
        x = (i - 2) * 0.62; top = 1.9 - 0.25 * abs(i - 2) - 0.3 * (i % 2)
        b.sweep([(x, 0.0, -0.2, 0.07, 0.10), (x, 0.06, top * 0.35, 0.07, 0.10), (x + 0.02, -0.12, top * 0.75, 0.06, 0.09), (x + 0.04, -0.42, top, 0.05, 0.07)], "Rust", 8, 6, up=X, power=5.0)
    for k, (z, y, x0, x1) in enumerate(((0.25, -0.02, -1.4, 1.3), (0.62, 0.0, -1.35, 0.5), (0.98, -0.04, -0.7, 1.2))):
        b.box(((x0 + x1) / 2, y - 0.09, z), (x1 - x0, 0.035, 0.34), "Iron" if k == 1 else "Rust", 0.010, None)
        for i in range(int((x1 - x0) / 0.18)): b.bolt((x0 + 0.1 + i * 0.18, y - 0.11, z + 0.13), -Y, 0.018)
    b.barnacles(20, 3, 0.1); return [b]

# --- the workshop on the title screen ---------------------------------------------------

def ring(b, low, high, r0, r1, mat, m=None, seg=6, bevel=0.006):
    return b.lathe([(low, r0), (low, r1), (high, r1), (high, r0), (low, r0)], mat, m or aim((0, 0, 0), Z), seg, bevel)

def garage():
    """A tuning bay: lift with light in its joints, a wall of panels, four magnetic docks for modules (the game
    hangs them on Peg_n), a frame for the screen (Screen) and a rack of blinking boxes. No rust, somebody pays for this."""
    b = Part("Body"); wall = 2.15
    # The lift: dark hexagons in each other, light between them.
    b.lathe([(0, 0), (0, 1.74), (0.09, 1.74), (0.13, 1.66), (0.13, 0)], "Frame", aim((0, 0, -0.06), Z), 6, 0.02)
    b.lathe([(0, 1.50), (0.10, 1.50), (0.145, 1.42), (0.145, 0)], "Hull", aim((0, 0, 0.07), Z), 6, 0.012)
    ring(b, 0.19, 0.2225, 0.0, 0.60, "Deck"); ring(b, 0.19, 0.216, 0.60, 0.632, "Strip"); ring(b, 0.19, 0.2225, 0.632, 1.20, "Deck"); ring(b, 0.19, 0.216, 1.20, 1.235, "Strip"); ring(b, 0.17, 0.2225, 1.235, 1.34, "Frame")
    for k in range(6):
        a = k * math.tau / 6; m = turn("Z", math.degrees(a))
        b.box((0.916, 0, 0.2215), (0.50, 0.016, 0.006), "Frame", 0.002, m)                       # joints of the outer ring
        n = m @ turn("Z", 30)
        b.box((1.300, 0, 0.13), (0.03, 0.86, 0.045), "Strip", 0.008, n)
        for o in (-0.56, 0.56): b.box((1.35, o, 0.09), (0.15, 0.10, 0.08), "Alloy", 0.015, n)      # feet that hold it level
        b.box((1.47, 0, 0.065), (0.05, 0.34, 0.02), "Neon", 0.005, n)
    # Posts and the beam.
    for s in (-1, 1):
        x = s * 2.75
        b.box((x, wall, 1.75), (0.34, 0.36, 3.6), "Frame", 0.035); b.box((x, wall, 0.08), (0.62, 0.62, 0.16), "Hull", 0.03)
        for z, h in ((0.62, 0.72), (1.62, 1.04), (2.72, 0.92)): b.box((x, wall - 0.19, z), (0.25, 0.07, h), "Casing", 0.025)
        b.box((x - s * 0.18, wall - 0.12, 1.75), (0.025, 0.045, 3.0), "Neon", 0.008)
        for k in range(3): b.tube([(x + s * 0.20, wall - 0.1 + k * 0.08, 0.1), (x + s * (0.24 + 0.03 * k), wall - 0.1 + k * 0.08, 1.7), (x + s * 0.20, wall - 0.1 + k * 0.08, 3.4)], [0.028] * 3, "Rubber", 8, 5)
    b.box((0, wall, 3.45), (5.9, 0.36, 0.30), "Frame", 0.03); b.box((0, wall - 0.20, 3.47), (5.3, 0.06, 0.16), "Casing", 0.02)
    b.box((0, wall - 0.36, 3.28), (4.7, 0.20, 0.06), "Hull", 0.015); b.box((0, wall - 0.38, 3.245), (4.5, 0.075, 0.03), "Bar", 0.008)
    # Panels with light in some of the joints, one of them is a window.
    columns = [-2.12, -1.27, -0.42, 0.43, 1.28, 2.13]
    for i, x in enumerate(columns):
        cut = 1.24 + (0.10 if i % 2 else -0.10)
        b.box((x, wall + 0.12, 0.10 + cut / 2), (0.82, 0.07, cut), "Hull", 0.02)
        if i == 4:
            for z in (1.50, 3.08): b.box((x, wall + 0.10, z), (0.82, 0.10, 0.10), "Frame", 0.02)
            for o in (-0.39, 0.39): b.box((x + o, wall + 0.10, 2.3), (0.06, 0.10, 1.6), "Frame", 0.015)
        else:
            b.box((x, wall + 0.12, (cut + 3.38) / 2), (0.82, 0.07, 3.10 - cut), "Hull", 0.02)
        for k in range(4): b.box((x - 0.21 + k * 0.14, wall + 0.075, 0.36), (0.07, 0.02, 0.24), "Frame", 0.006)    # vents
        for o in (-0.34, 0.34): b.bolt((x + o, wall + 0.084, cut), -Y, 0.018, "Alloy")
    for x in (-1.695, 0.005): b.box((x, wall + 0.10, 1.72), (0.022, 0.03, 2.9), "Strip", 0.006)
    # A rail with docks: a plate, a coil that holds the module in the air, two fingers and a lamp below.
    b.box((0, wall - 0.02, 1.95), (4.9, 0.10, 0.12), "Frame", 0.02); b.box((0, wall - 0.075, 1.95), (4.9, 0.012, 0.022), "Strip", 0.004)
    pegs = [(-1.75, 1.95), (-0.55, 1.95), (0.65, 1.95), (1.85, 1.95)]
    for x, z in pegs:
        b.box((x, wall - 0.05, z), (0.74, 0.10, 0.52), "Hull", 0.03)
        for o in (-1, 1): b.box((x + o * 0.36, wall - 0.09, z), (0.07, 0.16, 0.44), "Casing", 0.02)
        ring(b, 0.0, 0.035, 0.13, 0.18, "Alloy", aim((x, wall - 0.09, z), -Y), 32); ring(b, 0.0, 0.028, 0.10, 0.128, "Strip", aim((x, wall - 0.09, z), -Y), 32, 0.004)
        b.box((x, wall - 0.12, z - 0.245), (0.50, 0.06, 0.03), "Bar", 0.008)
    # The frame of the screen above them.
    for s in (-1, 1):
        b.box((s * 0.98, wall - 0.06, 2.80), (0.06, 0.12, 0.66), "Casing", 0.02); b.box((s * 0.80, wall - 0.06, 3.12), (0.40, 0.10, 0.045), "Frame", 0.012); b.box((s * 0.80, wall - 0.06, 2.48), (0.40, 0.10, 0.045), "Frame", 0.012)
    b.box((0, wall + 0.05, 2.80), (1.92, 0.05, 0.62), "Lens", 0.012)
    # Computers on the left, cells with coolant on the right.
    b.box((-2.12, wall - 0.26, 0.62), (0.80, 0.46, 1.16), "Frame", 0.03); rng = random.Random(3)
    for k in range(5):
        z = 0.20 + k * 0.205; b.box((-2.12, wall - 0.495, z), (0.70, 0.03, 0.165), "Hull", 0.010)
        for j in range(7): b.box((-2.40 + j * 0.052, wall - 0.515, z + 0.03), (0.028, 0.012, 0.016), rng.choice(("Strip", "Strip", "Neon", "Alloy", "Glow")), 0.003)
        b.box((-1.90, wall - 0.515, z), (0.17, 0.012, 0.09), "Dark", 0.004); b.box((-2.25, wall - 0.515, z - 0.035), (0.33, 0.012, 0.010), "Frame", 0.003)
    for k in range(3):
        x = 1.98 + k * 0.27; m = aim((x, wall - 0.26, 0.08), Z)
        b.lathe([(0, 0), (0, 0.115), (0.13, 0.115), (0.16, 0.095), (0.16, 0)], "Casing", m, 24, 0.010); b.lathe([(0.15, 0), (0.15, 0.085), (0.80, 0.085), (0.80, 0)], "Coolant", m, 24, 0.008)
        b.lathe([(0.79, 0), (0.79, 0.095), (0.83, 0.115), (0.94, 0.115), (0.98, 0.06), (0.98, 0)], "Casing", m, 24, 0.010)
        for z in (0.34, 0.58): b.lathe([(z, 0.084), (z, 0.098), (z + 0.03, 0.098), (z + 0.03, 0.084)], "Alloy", m, 24, 0.004)
        b.tube([(x, wall - 0.26, 1.04), (x, wall - 0.20, 1.22), (x - 0.05, wall - 0.05, 1.34), (x - 0.10, wall + 0.05, 1.40)], [0.028] * 4, "Rubber", 8, 5)
    for i, (x, sag) in enumerate(((-1.55, 0.30), (-1.35, 0.22), (1.45, 0.26), (1.75, 0.34))):      # cables under the beam
        b.tube([(x, wall - 0.28, 3.30), (x + 0.16, wall - 0.34, 3.30 - sag), (x + 0.40, wall - 0.32, 3.30 - sag * 0.9), (x + 0.56, wall - 0.28, 3.30)], [0.020] * 4, "Rubber" if i % 2 else "Wire", 8, 6)
    for s in (-1, 1):
        for o in (0, 0.12): b.tube([(s * 1.2, 0.9 + o, 0.05), (s * (1.7 + o), 1.3, 0.04), (s * (1.5 + o), 1.8, 0.05), (s * 2.0, 2.0, 0.2)], [0.040] * 4, "Rubber", 10, 8)
    b.text("07", 0.34, 0.006, "Casing", move(0, -1.02, 0.222) @ turn("Z", 0))
    for i, (x, z) in enumerate(pegs): marker(f"Peg_{i}", (x, wall - 0.38, z))
    marker("Screen", (0, wall - 0.03, 2.80))
    return [b]

def case():
    """A transport case for expensive claws."""
    b = Part("Body"); b.box((0, 0, 0.30), (1.10, 0.70, 0.54), "Hull", 0.03); b.box((0, 0, 0.40), (1.12, 0.72, 0.024), "Strip", 0.006)
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (0.09, 0.53): b.box((x * 0.49, y * 0.29, z), (0.18, 0.18, 0.15), "Casing", 0.03)
        b.box((x * 0.24, -0.355, 0.40), (0.12, 0.05, 0.16), "Alloy", 0.015)
        b.tube([(x * 0.565, -0.12, 0.34), (x * 0.62, -0.10, 0.36), (x * 0.62, 0.10, 0.36), (x * 0.565, 0.12, 0.34)], [0.018] * 4, "Rubber", 8, 4)
    b.box((0, 0, 0.585), (0.66, 0.40, 0.03), "Frame", 0.010)
    b.text("07", 0.20, 0.006, "Casing", move(0, -0.352, 0.22) @ turn("X", 90))
    return [b]

def robot(torch):
    """Bones point along +X: Upper 1.30 long, Fore 1.15, Head 0.42 to its tip."""
    glow = "Strip" if torch else "Neon"
    b = Part("Body"); b.lathe([(0, 0), (0, 0.37), (0.09, 0.37), (0.13, 0.30), (0.30, 0.25), (0.36, 0.25), (0.36, 0)], "Frame", aim((0, 0, -0.02), Z), 32, 0.014)
    b.lathe([(0.285, 0.245), (0.285, 0.262), (0.315, 0.262), (0.315, 0.245)], glow, aim((0, 0, -0.02), Z), 32, 0.004)
    for k in range(6): b.bolt((math.cos(k * math.tau / 6) * 0.335, math.sin(k * math.tau / 6) * 0.335, 0.08), Z, 0.022, "Alloy")
    t = Part("Turret", (0, 0, 0.34), "Body"); t.lathe([(0, 0), (0, 0.23), (0.14, 0.23), (0.17, 0.19), (0.17, 0)], "Casing", aim((0, 0, 0.34), Z), 32, 0.014)
    for s in (-1, 1): t.box((0, s * 0.160, 0.63), (0.26, 0.055, 0.36), "Casing", 0.025)
    t.hinge((0, 0, 0.68), Y, 0.13, 0.22, False, "Frame")
    u = Part("Upper", (0, 0, 0.68), "Turret")
    u.box((0.65, 0, 0.68), (1.14, 0.12, 0.15), "Frame", 0.02)
    for s in (-1, 1):        # two shells with the light between them
        u.sweep([(0.16, s * 0.075, 0.68, 0.030, 0.100), (0.42, s * 0.085, 0.69, 0.036, 0.125), (0.85, s * 0.080, 0.685, 0.034, 0.105), (1.13, s * 0.070, 0.68, 0.028, 0.080)], "Casing", 14, 6, power=3.6)
        u.box((0.64, s * 0.118, 0.69), (0.52, 0.012, 0.022), glow, 0.004)
    u.lathe([(0, 0), (0, 0.045), (0.55, 0.045), (0.55, 0.022), (0.96, 0.022), (0.96, 0)], "Alloy", aim((0.14, 0, 0.845), (1, 0, -0.06)), 16, 0.006)
    u.hinge((1.30, 0, 0.68), Y, 0.115, 0.17, False, "Frame")
    for s in (-1, 1): u.lathe([(0, 0.060), (0, 0.082), (0.014, 0.082), (0.014, 0.060)], glow, aim((1.30, s * 0.166, 0.68), Y * s), 24, 0.003)
    f = Part("Fore", (1.30, 0, 0.68), "Upper")
    f.lathe([(0.08, 0), (0.08, 0.10), (0.30, 0.112), (0.40, 0.085), (0.98, 0.060), (1.02, 0.060), (1.02, 0)], "Casing", aim((1.30, 0, 0.68), X), 24, 0.012)
    f.lathe([(0.52, 0.074), (0.52, 0.086), (0.56, 0.085), (0.56, 0.072)], glow, aim((1.30, 0, 0.68), X), 24, 0.003)
    f.lathe([(0.98, 0.04), (0.98, 0.070), (1.08, 0.070), (1.08, 0)], "Frame", aim((1.30, 0, 0.68), X), 20, 0.008)
    f.tube([(1.40, 0.10, 0.76), (1.75, 0.13, 0.86), (2.15, 0.10, 0.80), (2.42, 0.05, 0.72)], [0.020] * 4, "Rubber", 8, 6); f.tube([(1.40, 0.06, 0.78), (1.75, 0.08, 0.83), (2.15, 0.07, 0.77), (2.42, 0.03, 0.73)], [0.014] * 4, "Wire", 8, 6); f.hinge((2.45, 0, 0.68), Y, 0.075, 0.10, False, "Frame")
    h = Part("Head", (2.45, 0, 0.68), "Fore"); m = aim((2.45, 0, 0.68), X)
    if torch:
        h.lathe([(0.05, 0), (0.05, 0.062), (0.20, 0.062), (0.23, 0.045), (0.35, 0.034), (0.42, 0.014), (0.42, 0)], "Alloy", m, 20, 0.006)
        for x in (0.10, 0.15): h.lathe([(x, 0.055), (x, 0.069), (x + 0.02, 0.069), (x + 0.02, 0.055)], glow, m, 20, 0.003)
        h.box((2.58, 0, 0.76), (0.16, 0.07, 0.07), "Casing", 0.015); h.lathe([(0, 0), (0, 0.024), (0.012, 0.020), (0.012, 0)], "Lens", aim((2.66, 0, 0.76), X), 16, 0.003)
    else:
        h.lathe([(0.04, 0), (0.04, 0.09), (0.12, 0.10), (0.14, 0)], "Casing", m, 20, 0.008); h.lathe([(0.066, 0.088), (0.066, 0.105), (0.090, 0.108), (0.090, 0.090)], glow, m, 20, 0.003)
        for s in (-1, 1): h.sweep([(2.56, s * 0.05, 0.68, 0.030, 0.045), (2.66, s * 0.15, 0.68, 0.030, 0.045), (2.80, s * 0.15, 0.68, 0.024, 0.040), (2.88, s * 0.07, 0.68, 0.014, 0.030)], "Alloy", 10, 5, power=4.0)
    return [b, t, u, f, h]

MODELS = {
    **CREW, **MODULES, **SUPPLIES, **TOYS,
    "basalt": basalt, "basalt_b": lambda: basalt(8, 1.5), "vent": vent, "anemone": anemone, "den": den, "ore": ore, "tower": tower, "block": block, "spire": spire, "lair": lair, "diner": diner, "sign": sign, "sign_b": sign_b, "sign_c": sign_c, "reactor": reactor, "drums": drums, "engine": engine, "ribs": ribs,
    "garage": garage, "case": case, "robot_torch": lambda: robot(True), "robot_grip": lambda: robot(False),
    "charger": charger, "crate": crate, "reef": reef, "stone_a": lambda: rock(1), "stone_b": lambda: rock(4, 0.62), "stone_c": lambda: rock(7, 1.3, 0.7), "pebble": lambda: rock(9, 0.6, 0.3),
    "coral_a": lambda: coral_branch(1), "coral_b": lambda: coral_branch(6, "CoralC"), "coral_brain": coral_brain, "sponge": sponge, "polyps": polyps, "fan": fan, "ruffle": ruffle,
    "seagrass": lambda: seagrass(1), "kelp": kelp, "scallop": scallop, "starfish": starfish, "can": can, "tire": tire, "anchor": anchor,
}

wanted = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
for name, make in MODELS.items():
    if wanted and name not in wanted: continue
    bpy.ops.wm.read_factory_settings(use_empty=True); cache = {}
    def mats(key):
        if key not in cache: cache[key] = bpy.data.materials.new(key)
        return cache[key]
    parts = make(); nodes = {}
    for part in parts: part.finish()
    solid = [q for q in parts if q.name not in LIMBS and q.name != "Shorts"]; verts, faces = [], []
    for q in solid:
        faces += [[k + len(verts) for k in f] for f in q.f]; verts += q.v
    world = BVHTree.FromPolygons(verts, faces)
    for part in parts: part.build(mats, nodes, world)
    OUT.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(OUT / f"{name}.glb"), export_format="GLB", export_yup=True, export_attributes=False)
    print("BUILT", name, sum(len(q.f) for q in parts), "faces", sorted({m for q in parts for m in q.m}))
