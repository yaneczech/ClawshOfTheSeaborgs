"""What the animals snap on: dark works, plates of acid lime (Module) that belong to neither faction,
and a magenta glow (Pulse) wherever the thing does its work. Each has to be told by its outline from above.
A claw module points along +X from its mount, a back module stands on it.
Nodes the game animates: Body > Chain (saw), Spear (harpoon), Blades (propeller, around Gadget.SHAFT),
Coil and Scoop (spring: the coil stretches along X from its pivot, the scoop rides on its end),
Cones (bass box, along Gadget.BEAT).
"""
import math
from mathutils import Vector, Matrix
from kit import *
from crew import core, joint

def collar(b, r=0.105):
    """The male half of the coupling on every right arm."""
    b.lathe([(-0.02, 0), (-0.02, r * 0.72), (0.05, r * 0.72), (0.05, r * 1.22), (0.11, r * 1.22), (0.11, 0)], "Alloy", None, 32, 0.008)
    for k in range(3): b.box((0.08, 0, r * 1.24), (0.075, r * 0.62, r * 0.20), "Bone", 0.007, turn("X", 60 + 120 * k))

def shroud(b, hull, plates, seed=1, loomed=10, lift=-0.022, r=0.010):
    core(b, hull, lift, "Guts", 22, 28); loom(b, hull, loomed, seed, (0.08, 0.92), (0, 360), r, sink=0.018, fine=(9, 8))      # deep enough to stay under the plates
    for outline, mat, more in plates:
        if more.pop("both", False): pair(b, hull, outline, mat, **more)
        else: panel(b, hull, outline, mat, **more)

def saw():
    b = Part("Body"); collar(b)
    motor = Hull([(0.08, 0, 0, 0.095, 0.095), (0.16, 0, 0.01, 0.140, 0.130), (0.32, 0, 0.01, 0.150, 0.135), (0.44, 0, 0, 0.115, 0.100), (0.52, 0, 0, 0.070, 0.055)], 3.2)
    shroud(b, motor, [
        ([(0.12, 48), (0.50, 44), (0.58, 90), (0.50, 136), (0.12, 132)], "Module", {"thick": 0.026, "lift": 0, "crown": 0.006}),
        ([(0.56, 46), (0.92, 54), (0.92, 126), (0.56, 134), (0.64, 90)], "Bone", {"thick": 0.022, "lift": 0}),
        ([(0.14, 38), (0.66, 36), (0.80, 8), (0.62, -30), (0.18, -30)], "Module", {"both": True, "thick": 0.024, "lift": 0}),
        ([(0.16, 222), (0.80, 222), (0.80, 318), (0.16, 318)], "Limb", {"thick": 0.018, "lift": 0})], 3)
    for s in (-1, 1):
        for k in range(4): b.box((0.20 + k * 0.040, s * 0.166, 0.02), (0.018, 0.020, 0.085), "Dark", 0.004)
        b.tube([(0.15, s * 0.10, 0.12), (0.10, s * 0.15, 0.20), (0.00, s * 0.17, 0.235)], [0.026, 0.030, 0.034], "Alloy", 14, 5); b.lathe([(0, 0), (0, 0.022), (0.010, 0.022), (0.010, 0)], "Pulse", aim((-0.010, s * 0.172, 0.236), (-1, s * 0.2, 0.3)), 14, 0.003)
    decal(b, motor, 0.33, 92, 0.12, 0.10, 3, 0.04, way=-Y)
    x0, x1, r = 0.42, 1.12, 0.092; tilt = turn("X", 24)
    # The bar lies on its side, so that it is broad when seen from above. It is a frame: light shines through.
    for s in (-1, 1): b.box(((x0 + x1) / 2, s * r * 0.70, 0), (x1 - x0, r * 0.52, 0.036), "Bone", 0.008, tilt)
    for k in range(5): b.box((x0 + 0.06 + k * 0.145, 0, 0), (0.030, r * 1.1, 0.030), "Bone", 0.006, tilt @ move(0, 0, 0))
    b.box(((x0 + x1) / 2, 0, 0), (x1 - x0 - 0.04, r * 0.34, 0.012), "Pulse", 0.003, tilt)
    b.lathe([(-0.022, 0), (-0.022, r * 0.86), (0.022, r * 0.86), (0.022, 0)], "Bone", tilt @ aim((x1, 0, 0), Z), 30, 0.006); b.lathe([(-0.030, 0), (-0.030, r * 0.40), (0.030, r * 0.40), (0.030, 0)], "Alloy", tilt @ aim((x1, 0, 0), Z), 20, 0.005)
    q = Part("Chain", (0, 0, 0), "Body"); long = 2 * (x1 - x0) + math.pi * r; count = 34
    def at(d):
        d %= long
        if d < x1 - x0: return Vector((x0 + d, -r, 0)), X
        d -= x1 - x0
        if d < math.pi * r: a = d / r; return Vector((x1 + math.sin(a) * r, -math.cos(a) * r, 0)), Vector((math.cos(a), math.sin(a), 0))
        d -= math.pi * r; return Vector((x1 - d, r, 0)), -X
    for i in range(count):
        c, t = at(i * long / count); out = Vector((t.y, -t.x, 0)); m = tilt @ Matrix((t, out, t.cross(out))).transposed().to_4x4(); m.translation = tilt @ c
        q.box((0, 0.012, 0), (long / count * 0.82, 0.030, 0.050), "Alloy", 0.005, m)
        if i % 2 == 0: q.plate([(-0.026, 0.02), (0.026, 0.02), (0.044, 0.086), (0.016, 0.066), (-0.020, 0.034)], 0.036, "Chrome", m, 0.005)
    return [b, q]

def harpoon():
    """Twin rails, coils between them and a barbed spear on a line."""
    b = Part("Body"); collar(b)
    breech = Hull([(0.08, 0, 0, 0.095, 0.095), (0.16, 0, 0, 0.135, 0.130), (0.38, 0, 0, 0.130, 0.125), (0.50, 0, 0, 0.085, 0.085)], 2.8)
    shroud(b, breech, [
        ([(0.12, 50), (0.36, 50), (0.36, 130), (0.12, 130)], "Bone", {"thick": 0.020, "lift": 0}),
        ([(0.14, 42), (0.70, 40), (0.88, 10), (0.70, -40), (0.16, -36)], "Module", {"both": True, "thick": 0.026, "lift": 0, "crown": 0.005}),
        ([(0.14, 224), (0.86, 226), (0.86, 314), (0.14, 316)], "Limb", {"thick": 0.018, "lift": 0})], 5)
    for s in (-1, 1):       # rails: tall blades left and right of the spear
        k = move(0.34, s * 0.088, 0) @ turn("X", 90)
        fin(b, [(0, 0.080, 0.022), (0.12, 0.105, 0.024), (0.42, 0.080, 0.020), (0.68, 0.055, 0.012), (0.72, 0.030, 0.006)], [(0, -0.080), (0.12, -0.090), (0.42, -0.060), (0.68, -0.030), (0.715, 0.0)], "Module", k, both=True, tip=(0.75, 1.2))
        for i in range(4): b.lathe([(-0.016, 0.028), (-0.016, 0.040), (0.016, 0.040), (0.016, 0.028)], "Alloy", aim((0.50 + i * 0.12, s * 0.066, 0.0), Y), 16, 0.004); b.box((0.50 + i * 0.12, s * (0.1125, 0.1115, 0.1095, 0.1060)[i], 0.0), (0.052, 0.010, 0.042 - i * 0.004), "Pulse", 0.003)
    for i in range(3): b.lathe([(-0.020, 0.046), (-0.020, 0.074), (0.020, 0.074), (0.020, 0.046)], "Alloy", move(0.54 + i * 0.15, 0, 0), 24, 0.006)
    d = aim((0.26, 0.0, 0.175), Y)       # the reel with the line
    b.lathe([(-0.105, 0), (-0.105, 0.115), (-0.080, 0.115), (-0.080, 0.060), (0.080, 0.060), (0.080, 0.115), (0.105, 0.115), (0.105, 0)], "Bone", d, 30, 0.007)
    for i in range(9): b.lathe([(-0.078 + i * 0.0172, 0.05), (-0.069 + i * 0.0172, 0.098 - 0.005 * (i % 2)), (-0.060 + i * 0.0172, 0.05)], "Wire", d, 24, 0.003)
    for s in (-1, 1): b.lathe([(0.104, 0.045), (0.116, 0.040), (0.116, 0.022), (0.108, 0.018), (0.108, 0)], "Alloy", d @ turn("Z", 0 if s > 0 else 180), 18, 0.004); b.box((0.26, s * 0.124, 0.125), (0.062, 0.016, 0.135), "Alloy", 0.006); b.bolt((0.26, s * 0.131, 0.172), (0, s, 0), 0.022, "Chrome", 0.3)
    q = Part("Spear", (0.92, 0, 0), "Body")
    q.lathe([(0.45, 0), (0.45, 0.026), (1.16, 0.026), (1.16, 0)], "Chrome", None, 14, 0.004); q.lathe([(1.04, 0), (1.04, 0.046), (1.13, 0.052), (1.16, 0.040), (1.16, 0)], "Alloy", None, 18, 0.006)
    for k, wide in ((18, 1.0), (108, 0.62)):
        for s in (-1, 1):
            fin(q, [(1.02, 0.180 * wide, 0.004), (1.14, 0.125 * wide, 0.018), (1.28, 0.070 * wide, 0.016), (1.46, 0.0, 0.002)], [(1.035, 0.165 * wide), (1.12, 0.02), (1.28, -0.004), (1.455, -0.002)], "Chrome", turn("X", k + (0 if s > 0 else 180)), sharp=0.7)
    return [b, q]

def magnet():
    """A horseshoe with wound arms; the field glows between the poles."""
    b = Part("Body"); collar(b); b.lathe([(0.10, 0), (0.10, 0.085), (0.34, 0.095), (0.34, 0)], "Guts", None, 26, 0.01)
    for i in range(5): b.lathe([(0.125 + i * 0.036, 0.080), (0.125 + i * 0.036, 0.116), (0.146 + i * 0.036, 0.116), (0.146 + i * 0.036, 0.080)], "Alloy", None, 28, 0.004)
    bow = [(0.86, -0.25), (0.62, -0.25)] + [(0.58 - math.cos(a) * 0.25, -math.sin(a) * 0.25) for a in [math.pi / 2 - math.pi * k / 8 for k in range(9)]] + [(0.62, 0.25), (0.86, 0.25)]
    yoke = Hull([(x, y, 0, 0.082, 0.082) for x, y in bow], 3.4); core(b, yoke, -0.012, "Guts", 60, 24)
    n = 7                   # segments of armour around the bow, coils on the arms
    for i in range(n):
        u0, u1 = 0.20 + i * 0.60 / n, 0.20 + (i + 1) * 0.60 / n - 0.012
        panel(b, yoke, [(u0, 40), (u1, 40), (u1, 140), (u0, 140)], "Module" if i != 3 else "Bone", 0, 0.024, soft=0.02)
        for s in (0, 180): panel(b, yoke, [(u0, s - 34), (u1, s - 34), (u1, s + 34), (u0, s + 34)], "Module", 0, 0.020, soft=0.02)
    for s in (-1, 1):
        for i in range(5): b.box((0.640 + i * 0.046, s * 0.25, 0), (0.026, 0.196, 0.196), "Alloy" if i % 2 else "Wire", 0.010)
        b.box((0.965, s * 0.25, 0), (0.17, 0.200, 0.200), "Bone", 0.022); b.box((1.052, s * 0.25, 0), (0.012, 0.150, 0.150), "Pulse", 0.003); b.box((0.965, s * 0.25, 0.101), (0.10, 0.045, 0.012), "Pulse", 0.003)
        b.box((1.03, s * 0.14, 0), (0.05, 0.05, 0.09), "Chrome", 0.010)
        cable(b, [(0.18, s * 0.09, 0.07), (0.34, s * 0.25, 0.15), (0.50, s * 0.31, 0.12), (0.63, s * 0.27, 0.10)], 0.016, "Rubber", 12, 9)
    decal(b, yoke, 0.50, 90, 0.13, 0.13, 8, 0.03, way=-Y)
    return [b]

def bubble():
    """A pressure tank, a pump and an iris that blows the bubble."""
    b = Part("Body"); collar(b)
    tank = Hull([(0.09, 0, 0, 0.090, 0.090), (0.15, 0, 0, 0.140, 0.140), (0.38, 0, 0, 0.140, 0.140), (0.46, 0, 0, 0.080, 0.080)], 2.0)
    b.lathe([(0.13, 0), (0.13, 0.110), (0.18, 0.130), (0.36, 0.130), (0.41, 0.110), (0.41, 0)], "Soap", None, 32, 0.010)
    for x in (0.13, 0.27, 0.41): b.lathe([(x - 0.016, 0.10), (x - 0.016, 0.150), (x + 0.016, 0.150), (x + 0.016, 0.10)], "Alloy", None, 34, 0.005)
    for v in (0, 90, 180, 270): panel(b, tank, [(0.18, v - 17), (0.84, v - 17), (0.84, v + 17), (0.18, v + 17)], "Module", 0.004, 0.024, soft=0.02)
    for i in range(4): b.lathe([(0.44 + i * 0.045, 0.06), (0.4625 + i * 0.045, 0.098 - i * 0.006), (0.485 + i * 0.045, 0.06)], "Rubber", None, 28, 0.004)
    b.lathe([(0.60, 0.04), (0.60, 0.078), (0.70, 0.066), (0.72, 0.045)], "Bone", None, 26, 0.006)
    # The ring lies almost flat, so that it can be told from above.
    k = move(0.72, 0, 0) @ turn("Y", -26) @ move(-0.72, 0, 0); c = Vector((0.98, 0, 0)); R = 0.245
    ring = Hull([(c.x + math.cos(a) * R, math.sin(a) * R, 0, 0.030, 0.034) for a in [math.tau * j / 40 for j in range(41)]], 2.6, m=k); core(b, ring, 0, "Alloy", 80, 14)
    for i in range(8):
        u0, u1 = (i + 0.10) / 8, (i + 0.90) / 8; panel(b, ring, [(u0, -80), (u1, -80), (u1, 200), (u0, 200)], "Module" if i % 2 == 0 else "Bone", 0, 0.018, soft=0.012, step=0.03)
        a = math.tau * i / 8; b.lathe([(-0.012, 0), (-0.012, 0.020), (0.030, 0.014), (0.030, 0)], "Pulse", k @ aim(c + Vector((math.cos(a), math.sin(a), 0)) * (R - 0.034), (-math.cos(a), -math.sin(a), 0)), 12, 0.003)
    b.lathe([(-0.003, 0), (-0.003, R - 0.030), (0.003, R - 0.030), (0.003, 0)], "Film", k @ aim(c, Z), 40, 0.001)
    for s in (-1, 1): cable(b, [(0.40, s * 0.09, 0.08), (0.56, s * 0.20, 0.10), (0.74, s * 0.225, 0.110), (0.80, s * 0.205, 0.085), (0.831, s * 0.203, 0.054)], 0.015, "Wire" if s > 0 else "Rubber", 12, 9)
    return [b]

def hammer():
    """A demolition hammer: a piston for a handle and a block of a head lying across it."""
    b = Part("Body"); collar(b)
    grip = Hull([(0.08, 0, 0, 0.095, 0.095), (0.16, 0, 0, 0.130, 0.125), (0.36, 0, 0, 0.120, 0.115), (0.44, 0, 0, 0.075, 0.075)], 2.8)
    shroud(b, grip, [([(0.14, 40), (0.86, 40), (0.86, 140), (0.14, 140)], "Module", {"thick": 0.024, "lift": 0}), ([(0.16, 220), (0.84, 220), (0.84, 320), (0.16, 320)], "Limb", {"thick": 0.018, "lift": 0})], 7)
    b.lathe([(0.40, 0), (0.40, 0.050), (0.78, 0.050), (0.78, 0)], "Chrome", None, 24, 0.005)
    for s in (-1, 1):
        b.lathe([(0.36, 0), (0.36, 0.028), (0.76, 0.028), (0.76, 0)], "Alloy", move(0, s * 0.092, 0), 14, 0.004)
        cable(b, [(0.30, s * 0.11, 0.08), (0.48, s * 0.17, 0.12), (0.64, s * 0.17, 0.11), (0.78, s * 0.13, 0.08)], 0.016, "Wire" if s > 0 else "Rubber", 12, 9)
    b.box((0.90, 0, 0), (0.27, 0.40, 0.27), "Module", 0.035); b.box((0.90, 0, 0.138), (0.13, 0.26, 0.020), "Bone", 0.006); b.box((0.90, 0, 0.150), (0.045, 0.20, 0.014), "Pulse", 0.003)
    for s in (-1, 1):       # faces of the head, one with a waffle of teeth
        b.box((0.90, s * 0.225, 0), (0.23, 0.060, 0.23), "Dark", 0.012); b.box((0.90, s * 0.300, 0), (0.33, 0.110, 0.33), "Alloy", 0.026)
        b.box((0.90, s * 0.245, 0), (0.25, 0.014, 0.25), "Pulse", 0.003)
    b.box((1.055, 0, 0), (0.050, 0.24, 0.20), "Chrome", 0.012)
    return [b]

def torch():
    """A cutting torch: a bottle on each side, a long neck and a nozzle that is never quite out."""
    b = Part("Body"); collar(b)
    body = Hull([(0.08, 0, 0, 0.095, 0.095), (0.16, 0, 0, 0.115, 0.115), (0.46, 0, 0, 0.095, 0.095), (0.54, 0, 0, 0.060, 0.060)], 2.6)
    shroud(b, body, [([(0.12, 50), (0.88, 50), (0.88, 130), (0.12, 130)], "Bone", {"thick": 0.020, "lift": 0})], 4)
    for s in (-1, 1):
        k = move(0.32, s * 0.185, 0.01)
        b.lathe([(-0.20, 0), (-0.20, 0.060), (-0.15, 0.094), (0.13, 0.094), (0.19, 0.050), (0.23, 0.034), (0.23, 0)], "Module", k, 28, 0.010)
        for x in (-0.09, 0.07): b.lathe([(x - 0.014, 0.090), (x - 0.014, 0.104), (x + 0.014, 0.104), (x + 0.014, 0.090)], "Dark", k, 28, 0.004)
        b.box((0.31, s * 0.185, 0.106), (0.075, 0.050, 0.012), "Pulse", 0.003)
        cable(b, [(0.55, s * 0.185, 0.01), (0.64, s * 0.16, 0.06), (0.70, s * 0.08, 0.06), (0.74, s * 0.03, 0.02)], 0.017, "Wire" if s > 0 else "Rubber", 12, 9)
    b.lathe([(0.50, 0), (0.50, 0.046), (0.86, 0.040), (0.86, 0)], "Alloy", None, 24, 0.005)
    for i in range(4): b.lathe([(0.60 + i * 0.062, 0.03), (0.60 + i * 0.062, 0.074), (0.622 + i * 0.062, 0.074), (0.622 + i * 0.062, 0.03)], "Chrome", None, 24, 0.004)
    b.lathe([(0.84, 0.050), (0.84, 0.066), (1.02, 0.128), (1.07, 0.128), (1.07, 0.104), (0.94, 0.050)], "Module", None, 30, 0.006)
    b.lathe([(0.92, 0), (0.92, 0.055), (1.00, 0.064), (1.16, 0.028), (1.26, 0.002)], "Pulse", None, 18, 0.003)
    return [b]

def eel():
    """An electric eel (Electrophorus) out of a workshop: a smooth winding body with a pale belly, a broad flat head with a heavy lower lip, tiny eyes,
    rows of pits, a little fin behind each cheek and none on the back. It bites on two electrodes with an arc between them."""
    b = Part("Body"); collar(b)
    b.lathe([(0.10, 0), (0.10, 0.105), (0.14, 0.128), (0.21, 0.128), (0.24, 0.105), (0.24, 0)], "Dark", None, 30, 0.010)
    b.lathe([(0.155, 0.124), (0.155, 0.139), (0.185, 0.139), (0.185, 0.124)], "Pulse", None, 30, 0.003)
    way = lambda t: Vector((0.20 + 0.58 * t, 0.105 * math.sin(t * math.tau) * (1 - 0.45 * t), 0.0))
    thick = lambda t: 0.094 + 0.016 * math.sin(t * math.pi)
    def spot(t, a, lift=0.0):
        c = way(t); d = (way(min(t + 0.01, 1)) - way(max(t - 0.01, 0))).normalized(); side = Z.cross(d).normalized(); out = side * math.cos(math.radians(a)) + d.cross(side) * math.sin(math.radians(a))
        return c + out * (thick(t) + lift), out
    b.tube([tuple(way(i / 10)) for i in range(11)], [thick(i / 10) - 0.018 for i in range(11)], "Guts", 20, 3)
    for t0, t1 in ((0.04, 0.33), (0.36, 0.65), (0.68, 1.0)):      # three long sleeves, so that the body stays smooth
        steps = [(t0, -0.022), (t0 + 0.008, 0.0)] + [(t0 + (t1 - t0) * i / 8, 0.004) for i in range(1, 8)] + [(t1 - 0.008, 0.0), (t1, -0.022)]
        b.rings([[spot(t, a * 360 / 28, lift)[0] for a in range(28)] for t, lift in steps], "Module")
        b.rings([[spot(t, a, lift + 0.007)[0] for a in range(212, 329, 9)] + [spot(t, a, lift - 0.012)[0] for a in range(328, 211, -9)] for t, lift in steps[1:-1]], "Bone")
    for s in (-1, 1):       # a line of organs along each side: that is where the current comes from; evenly spaced, also inside a bend
        last = None
        for i in range(80):
            t = 0.08 + i * 0.0088; p, out = spot(t, 90 - s * 62, 0.004)
            if (last and (p - last).length < 0.062) or min(abs(t - 0.345), abs(t - 0.665)) < 0.035: continue
            last = p; b.lathe([(-0.01, 0), (-0.01, 0.013), (0.009, 0.010), (0.009, 0)], "Pulse", aim(p, out), 12, 0.002)
    neck = lambda x: way((x - 0.20) / 0.58).y       # the head begins inside the last sleeve and follows its bend
    skull = Hull([(0.62, neck(0.62), 0, 0.050, 0.050), (0.68, neck(0.68), 0.002, 0.088, 0.086), (0.76, neck(0.76), 0.010, 0.124, 0.098), (0.86, 0, 0.014, 0.152, 0.094), (0.95, 0, 0.012, 0.146, 0.076), (1.03, 0, 0.008, 0.116, 0.052), (1.085, 0, 0.004, 0.062, 0.024)], 2.2)
    chin = Hull([(0.64, neck(0.64), -0.010, 0.050, 0.050), (0.70, neck(0.70), -0.022, 0.084, 0.070), (0.78, 0, -0.034, 0.130, 0.072), (0.88, 0, -0.036, 0.170, 0.062), (0.97, 0, -0.030, 0.170, 0.052), (1.07, 0, -0.022, 0.140, 0.042), (1.135, 0, -0.018, 0.078, 0.026)], 2.2)
    core(b, skull, 0.0, "Module", 28, 36); core(b, chin, 0.0, "Bone", 28, 36)
    mouth = [(0.90, 0.161), (0.97, 0.156), (1.04, 0.131), (1.090, 0.078), (1.108, 0.0)]
    b.tube([(x, y, 0.004) for x, y in mouth] + [(x, -y, 0.004) for x, y in mouth[-2::-1]], [0.010] * 9, "Dark", 10, 6)
    for s in (-1, 1):
        at = lambda u, v, lift=0.0: skull.at(u, 90 - s * v, lift)
        p = at(0.70, 44, 0.004); m = aim(p, skull.n); b.lathe([(-0.02, 0), (-0.02, 0.026), (0.006, 0.024), (0.006, 0)], "Dark", m, 20, 0.003); b.ball(p + skull.n * 0.008, (0.017, 0.017, 0.017), "Pulse", 16, 10)
        p = at(0.86, 48, -0.004); b.lathe([(-0.01, 0.004), (-0.01, 0.015), (0.024, 0.012), (0.024, 0.005)], "Bone", aim(p, skull.n), 14, 0.002)
        for u, v in ((0.20, 54), (0.31, 60), (0.42, 64), (0.53, 66), (0.36, 26), (0.52, 24)):      # pits that feel the current of others
            p = at(u, v, 0.0); b.lathe([(-0.01, 0), (-0.01, 0.0085), (0.002, 0.0075), (0.002, 0)], "Dark", aim(p, skull.n), 12, 0.002)
        m = move(0.80, s * 0.122, 0.004) @ turn("Z", s * 4) @ turn("X", s * 10)       # the little fin
        fin(b, [(0.0, s * 0.030, 0.013), (-0.030, s * 0.115, 0.011), (-0.100, s * 0.150, 0.009), (-0.165, s * 0.090, 0.006)], [(0.010, s * -0.020), (-0.030, s * -0.022), (-0.080, s * -0.010), (-0.150, s * 0.040)], "Bone", m, sharp=0.5)
        b.tube([(0.98, s * 0.050, 0.004), (1.10, s * 0.062, 0.006), (1.19, s * 0.108, 0.008), (1.255, s * 0.106, 0.008), (1.285, s * 0.082, 0.008)], [0.021, 0.021, 0.019, 0.017, 0.012], "Chrome", 14, 6)
        for x, y in ((1.125, 0.069), (1.160, 0.090)): b.lathe([(-0.010, 0.012), (-0.010, 0.032), (0.010, 0.032), (0.010, 0.012)], "Dark", aim((x, s * y, 0.007), (1, s * 0.5, 0)), 18, 0.003)
        b.ball((1.275, s * 0.088, 0.008), (0.024, 0.024, 0.024), "Alloy", 14, 10)
    arc = [(1.275, 0.080), (1.312, 0.046), (1.255, 0.026), (1.305, -0.010), (1.248, -0.034), (1.275, -0.080)]
    for (x0, y0), (x1, y1) in zip(arc, arc[1:]): b.tube([(x0, y0, 0.008), ((x0 + x1) / 2, (y0 + y1) / 2, 0.008), (x1, y1, 0.008)], [0.0135] * 3, "Pulse", 8, 2)
    return [b]

def mortar():
    """A short fat barrel that looks up, on a cradle, with two more shells at hand."""
    b = Part("Body"); collar(b)
    b.box((0.30, 0, -0.03), (0.42, 0.25, 0.13), "Dark", 0.022); b.box((0.30, 0, 0.045), (0.34, 0.17, 0.04), "Bone", 0.010)
    k = move(0.40, 0, 0.08) @ turn("Y", -32)
    b.lathe([(-0.14, 0), (-0.14, 0.100), (-0.09, 0.165), (0.10, 0.165), (0.14, 0.140), (0.46, 0.140), (0.48, 0.180), (0.58, 0.180), (0.58, 0.126), (0.30, 0.120), (0.30, 0)], "Module", k, 36, 0.010)
    for x in (0.00, 0.26): b.lathe([(x - 0.022, 0.13), (x - 0.022, 0.182), (x + 0.022, 0.182), (x + 0.022, 0.13)], "Alloy", k, 36, 0.006)
    b.lathe([(0.400, 0.138), (0.400, 0.150), (0.430, 0.150), (0.430, 0.138)], "Pulse", k, 36, 0.003)
    b.lathe([(0.31, 0), (0.31, 0.112), (0.40, 0.085), (0.45, 0.030), (0.46, 0)], "Pulse", k, 26, 0.004)
    for s in (-1, 1):
        fin(b, [(0.14, 0.02, 0.020), (0.28, 0.17, 0.022), (0.46, 0.20, 0.022), (0.58, 0.06, 0.016)], [(0.14, -0.06), (0.28, -0.08), (0.46, -0.08), (0.58, -0.05)], "Module", move(0, s * 0.185, 0) @ turn("X", 90), sharp=0.0)
        b.lathe([(-0.03, 0), (-0.03, 0.050), (0.03, 0.050), (0.03, 0)], "Chrome", aim((0.42, s * 0.205, 0.09), Y), 18, 0.006)
        b.lathe([(-0.10, 0), (-0.10, 0.045), (0.04, 0.050), (0.12, 0.022), (0.14, 0)], "Alloy", move(0.24, s * 0.245, -0.01), 18, 0.004); b.lathe([(-0.055, 0.046), (-0.055, 0.053), (-0.025, 0.053), (-0.025, 0.046)], "Pulse", move(0.24, s * 0.245, -0.01), 18, 0.002)
    return [b]

def catapult():
    """A mousetrap for lobsters: an arm with a shovel turns on a shaft at the wrist, two wound springs throw it up and back over the head."""
    b = Part("Body"); collar(b); y = Vector((0, 1, 0)); hinge = Vector((0.40, 0, 0.075))
    house = Hull([(0.08, 0, 0, 0.095, 0.095), (0.14, 0, 0, 0.150, 0.135), (0.24, 0, -0.01, 0.170, 0.125), (0.29, 0, -0.02, 0.150, 0.095)], 3.2)
    shroud(b, house, [
        ([(0.10, 40), (0.92, 40), (0.92, 140), (0.10, 140)], "Module", {"thick": 0.024, "lift": 0, "crown": 0.006}),
        ([(0.12, 220), (0.90, 220), (0.90, 320), (0.12, 320)], "Limb", {"thick": 0.018, "lift": 0})], 9)
    for s in (-1, 1):
        # Two cheeks carry the shaft and go on as the rails of the bed.
        b.plate([(0.16, -0.10), (0.16, 0.05), (0.32, 0.185), (0.47, 0.185), (0.53, 0.06), (0.60, -0.095), (0.86, -0.115), (0.86, -0.165), (0.30, -0.165)], 0.036, "Module", move(0, s * 0.262, 0) @ turn("X", 90))
        b.lathe([(0, 0), (0, 0.070), (0.030, 0.062), (0.030, 0)], "Chrome", aim(hinge + y * s * 0.278, y * s), 28, 0.006); b.lathe([(0.026, 0), (0.026, 0.028), (0.040, 0.022), (0.040, 0)], "Pulse", aim(hinge + y * s * 0.278, y * s), 20, 0.004)
        b.tube([hinge + Vector((-0.02, s * 0.215, -0.115)), hinge + Vector((0.12, s * 0.215, -0.170)), (0.70, s * 0.215, -0.135)], [0.022] * 3, "Chrome", 10, 5)      # the leg of the spring that stays
    b.box((0.84, 0, -0.150), (0.055, 0.52, 0.036), "Dark", 0.008); b.box((0.30, 0, -0.10), (0.10, 0.50, 0.09), "Dark", 0.012)
    c = Part("Coil", tuple(hinge), "Body")
    for s in (-1, 1):
        n, laps = 60, 4.0
        c.tube([hinge + Vector((math.cos(k / n * laps * math.tau) * 0.112, s * (0.082 + 0.140 * k / n), math.sin(k / n * laps * math.tau) * 0.112)) for k in range(n + 1)], [0.0205] * (n + 1), "Chrome", 10, 2)
    q = Part("Scoop", tuple(hinge), "Body")
    q.lathe([(-0.255, 0), (-0.255, 0.046), (0.255, 0.046), (0.255, 0)], "Alloy", aim(hinge, y), 26, 0.004)
    q.lathe([(-0.058, 0), (-0.058, 0.135), (0.058, 0.135), (0.058, 0)], "Dark", aim(hinge, y), 32, 0.010); q.lathe([(-0.020, 0.136), (-0.020, 0.143), (0.020, 0.143), (0.020, 0.136)], "Pulse", aim(hinge, y), 32, 0.002)
    slope = move(*hinge) @ turn("Y", 11)      # the arm goes down to the ground
    q.box((0.29, 0, 0), (0.46, 0.096, 0.075), "Module", 0.016, slope); q.box((0.30, 0, 0.041), (0.30, 0.030, 0.010), "Pulse", 0.003, slope)
    for s in (-1, 1): q.tube([hinge + Vector((0.05, s * 0.085, 0.112)), hinge + Vector((0.22, s * 0.080, 0.045)), hinge + Vector((0.42, s * 0.062, -0.035))], [0.021] * 3, "Chrome", 10, 5)      # the leg that pushes
    q.box((0.86, 0, -0.035), (0.075, 0.44, 0.13), "Dark", 0.018)
    q.plate([(0.84, -0.23), (1.10, -0.31), (1.27, -0.27), (1.27, 0.27), (1.10, 0.31), (0.84, 0.23)], 0.040, "Module", move(0, 0, -0.105))
    q.box((1.272, 0, -0.085), (0.050, 0.56, 0.030), "Chrome", 0.008)
    for s in (-1, 1): fin(q, [(0.84, 0.070, 0.018), (1.00, 0.045, 0.018), (1.17, -0.03, 0.014)], [(0.84, -0.09), (1.00, -0.09), (1.17, -0.09)], "Module", move(0, s * 0.262, 0) @ turn("X", 90), sharp=0.0)
    for v in (-0.13, 0.0, 0.13): q.box((1.06, v, -0.078), (0.24, 0.034, 0.018), "Bone", 0.005)
    return [b, c, q]

def plunger():
    """A plumber's plunger with a compressor behind it: a big red rubber bell on a rod that comes out of its own sleeves."""
    b = Part("Body"); collar(b)
    house = Hull([(0.08, 0, 0, 0.095, 0.095), (0.15, 0, 0, 0.140, 0.135), (0.40, 0, 0, 0.140, 0.135), (0.50, 0, 0, 0.100, 0.100)], 3.0)
    shroud(b, house, [
        ([(0.10, 42), (0.62, 42), (0.90, 90), (0.62, 138), (0.10, 138)], "Module", {"thick": 0.026, "lift": 0, "crown": 0.006}),
        ([(0.10, -36), (0.86, -30), (0.86, 30), (0.10, 36)], "Module", {"both": True, "thick": 0.022, "lift": 0}),
        ([(0.12, 222), (0.88, 222), (0.88, 318), (0.12, 318)], "Limb", {"thick": 0.018, "lift": 0})], 12)
    # The sleeves of the rod, each a bit thinner, each with a ring at its end.
    for x0, x1, r in ((0.44, 0.60, 0.088), (0.58, 0.71, 0.068)):
        b.lathe([(x0, 0), (x0, r), (x1, r), (x1, 0)], "Alloy", None, 28, 0.004)
        b.lathe([(x1 - 0.030, r - 0.01), (x1 - 0.030, r + 0.016), (x1, r + 0.016), (x1, r - 0.01)], "Chrome", None, 28, 0.005)
    b.lathe([(0.500, 0.085), (0.500, 0.093), (0.524, 0.093), (0.524, 0.085)], "Pulse", None, 28, 0.002)
    for s in (-1, 1):       # a bottle of air on each side
        k = move(0, s * 0.178, 0.085)
        b.lathe([(0.12, 0), (0.12, 0.040), (0.15, 0.062), (0.38, 0.062), (0.42, 0.034), (0.45, 0.026), (0.45, 0)], "Bone", k, 24, 0.006)
        for x in (0.19, 0.34): b.lathe([(x - 0.011, 0.055), (x - 0.011, 0.070), (x + 0.011, 0.070), (x + 0.011, 0.055)], "Alloy", k, 24, 0.003)
        cable(b, [(0.44, s * 0.178, 0.085), (0.51, s * 0.175, 0.095), (0.56, s * 0.135, 0.075), (0.565, s * 0.080, 0.040)], 0.016, "Rubber", 12, 9)
    g = aim((0.29, 0, 0.158), Z)       # how much there is left in them
    b.lathe([(0, 0), (0, 0.058), (0.030, 0.058), (0.030, 0.046), (0.022, 0.044), (0.022, 0)], "Chrome", g, 26, 0.004); b.lathe([(0.018, 0), (0.018, 0.042), (0.024, 0.042), (0.024, 0)], "Pulse", g, 24, 0.001)
    q = Part("Cup", (0.70, 0, 0), "Body")
    q.lathe([(0.56, 0), (0.56, 0.050), (0.88, 0.050), (0.88, 0)], "Chrome", None, 22, 0.004)
    q.lathe([(0.800, 0.04), (0.800, 0.084), (0.835, 0.092), (0.870, 0.084), (0.870, 0.04)], "Dark", None, 28, 0.006)
    # Thick rubber: a neck, a step, the bell and a lip that bends out.
    q.lathe([(0.850, 0), (0.850, 0.074), (0.890, 0.086), (0.915, 0.150), (0.955, 0.210), (1.020, 0.262), (1.100, 0.288), (1.165, 0.292), (1.190, 0.318), (1.222, 0.326), (1.236, 0.312),
        (1.232, 0.276), (1.170, 0.258), (1.090, 0.248), (1.020, 0.220), (0.965, 0.165), (0.940, 0.080), (0.935, 0)], "Bell", None, 44, 0.008)
    return [b, q]

def battery():
    """Three glowing cells in a cage."""
    b = Part("Body"); b.box((0, 0, 0.045), (0.52, 0.40, 0.09), "Dark", 0.020)
    for y in (-0.125, 0.0, 0.125):
        z = 0.20 + (0.045 if y == 0 else 0)
        b.lathe([(-0.19, 0), (-0.19, 0.062), (0.19, 0.062), (0.19, 0)], "Glow", move(0, y, z), 26, 0.006)
        for x in (-0.215, 0.215): b.lathe([(-0.035, 0), (-0.035, 0.066), (-0.025, 0.078), (0.025, 0.078), (0.035, 0.066), (0.035, 0)], "Alloy", move(x, y, z), 26, 0.006)
        for x in (-0.095, 0.0, 0.095): b.lathe([(-0.007, 0.060), (-0.007, 0.070), (0.007, 0.070), (0.007, 0.060)], "Alloy", move(x, y, z), 26, 0.002)
    for s in (-1, 1):       # end caps and the frame
        fin(b, [(-0.205, 0.035, 0.028), (-0.17, 0.235, 0.028), (0.0, 0.275, 0.028), (0.17, 0.235, 0.028), (0.205, 0.035, 0.028)], [(-0.20, 0.02), (-0.15, 0.02), (0.0, 0.02), (0.15, 0.02), (0.20, 0.02)], "Module", move(s * 0.262, 0, 0.03) @ turn("Z", 90) @ turn("X", 90), sharp=0.0, sides=18, steps=5)
        b.box((0, s * 0.215, 0.135), (0.50, 0.030, 0.055), "Module", 0.010); b.box((0, s * 0.105, 0.322), (0.50, 0.032, 0.026), "Bone", 0.007)
        b.box((0, s * 0.236, 0.135), (0.16, 0.010, 0.020), "Pulse", 0.003)
        for t in (-1, 1): b.bolt((t * 0.292, s * 0.13, 0.10), (t, 0, 0), 0.016, "Chrome", 0.3)
    for s, mat in ((-1, "Wire"), (1, "Rubber")): cable(b, [(s * 0.205, s * 0.125, 0.262), (s * 0.255, s * 0.125, 0.335), (s * 0.318, s * 0.115, 0.300), (s * 0.330, s * 0.090, 0.170), (s * 0.270, s * 0.060, 0.065)], 0.020, mat, 12, 8)
    b.box((0, 0, 0.330), (0.25, 0.19, 0.024), "Dark", 0.008)      # the sign has something to stand on
    b.plate([(-0.02, 0.10), (-0.09, -0.015), (-0.025, -0.015), (-0.045, -0.11), (0.06, 0.025), (-0.008, 0.025), (0.03, 0.10)], 0.024, "Bone", move(0, 0, 0.350) @ turn("Z", -90), 0.004)
    return [b]

def weight():
    """A block of something very dense, with a lifting eye and clamps that will not let go."""
    b = Part("Body"); body = Hull([(0, 0, 0.0, 0.235, 0.195), (0, 0, 0.05, 0.240, 0.200), (0, 0, 0.22, 0.200, 0.160), (0, 0, 0.28, 0.165, 0.130)], 5.0, up=X); core(b, body, 0.0, "Alloy", 14, 60)
    for v in (45, 135, 225, 315): panel(b, body, [(0.05, v - 16), (0.96, v - 16), (0.96, v + 16), (0.05, v + 16)], "Module", 0, 0.030, soft=0.03)
    b.box((0, 0, 0.292), (0.20, 0.26, 0.030), "Module", 0.010); b.lathe([(0, 0.11), (0, 0.085), (0.06, 0.065), (0.06, 0)], "Alloy", aim((0, 0, 0.30), Z), 24, 0.008)
    ring = [Vector((0, math.sin(i * math.tau / 40) * 0.115, 0.455 + math.cos(i * math.tau / 40) * 0.100)) for i in range(41)]
    b.sweep([(*q, 0.036, 0.036) for q in ring], "Chrome", 14, 1, up=X); 
    for s in (-1, 1):
        b.lathe([(-0.045, 0.034), (-0.045, 0.050), (0.045, 0.050), (0.045, 0.034)], "Module", aim((0, s * 0.115, 0.455), Z), 18, 0.005)
        b.text("50 KG", 0.092, 0.008, "Bone", Matrix.Translation((s * 0.2215, 0, 0.140)) @ turn("Z", 90 * s) @ turn("X", 76.8))
        b.box((0, s * 0.215, 0.16), (0.10, 0.050, 0.22), "Dark", 0.012, move(0, s * 0.215, 0.16) @ turn("X", s * 12) @ move(0, -s * 0.215, -0.16)); b.box((0, s * 0.236, 0.20), (0.050, 0.030, 0.05), "Pulse", 0.004)
        for t in (-1, 1): fin(b, [(0, 0.045, 0.028), (0.11, 0.040, 0.024), (0.17, 0.010, 0.008)], [(0, -0.045), (0.10, -0.045), (0.168, -0.030)], "Chrome", aim((t * 0.21, s * 0.15, 0.03), (t * 0.75, s * 0.65, -0.12)))
    return [b]

def rocket():
    """Two thrusters with swivelling nozzles and swept fins."""
    b = Part("Body"); b.box((0, 0, 0.05), (0.36, 0.34, 0.09), "Dark", 0.016); b.box((0.02, 0, 0.12), (0.30, 0.12, 0.09), "Bone", 0.016); b.box((0.02, 0, 0.170), (0.18, 0.05, 0.014), "Pulse", 0.004)
    for s in (-1, 1):
        m = aim((0.34, s * 0.165, 0.24), (-1, 0, -0.10)); pod = Hull([(-0.10, 0, 0, 0.030, 0.030), (0.0, 0, 0, 0.105, 0.105), (0.16, 0, 0, 0.130, 0.130), (0.40, 0, 0, 0.122, 0.122), (0.54, 0, 0, 0.085, 0.085)], 2.0, m=m)
        shroud(b, pod, [([(0.06, v - 40), (0.42, v - 40), (0.46, v), (0.42, v + 40), (0.06, v + 40)], "Module", {"thick": 0.022, "lift": 0}) for v in (0, 90, 180, 270)] + [([(0.50, v - 24), (0.86, v - 24), (0.86, v + 24), (0.50, v + 24), (0.54, v)], "Bone", {"thick": 0.020, "lift": 0}) for v in (30, 90, 150, 210, 270, 330)], 4 + s, 5, -0.016)
        b.lathe([(-0.13, 0), (-0.11, 0.030), (-0.05, 0.075), (-0.03, 0.070), (-0.03, 0)], "Alloy", m, 24, 0.005)
        for k in range(9): b.box((0.655, 0, 0.118), (0.17, 0.062, 0.018), "Alloy", 0.006, m @ turn("X", 40 * k) @ move(0.655, 0, 0.118) @ turn("Y", -13) @ move(-0.655, 0, -0.118))
        b.lathe([(0.53, 0.05), (0.53, 0.094), (0.60, 0.100), (0.60, 0.07), (0.57, 0)], "Dark", m, 28, 0.006); b.lathe([(0.585, 0), (0.585, 0.070), (0.64, 0.050), (0.70, 0.0)], "Pulse", m, 24, 0.008)
        fin(b, [(0, 0.0, 0.016), (0.16, 0.10, 0.014), (0.38, 0.26, 0.004)], [(0.02, -0.06), (0.26, -0.03), (0.44, 0.25)], "Module", move(0.08, s * 0.29, 0.24) @ (turn("X", 28) if s > 0 else turn("X", 152)) @ turn("Z", 180) @ Matrix.Diagonal((1, -1 , 1, 1)), tip=(0.6, 1.1))
        cable(b, [(0.12, s * 0.05, 0.13), (0.24, s * 0.05, 0.24), (0.20, s * 0.12, 0.34)], 0.016, "Wire")
    return [b]

def armor():
    """Charges under tiles, each with a spike: they go off when somebody runs into them."""
    b = Part("Body"); b.box((0, 0, 0.045), (0.54, 0.62, 0.07), "Dark", 0.018)
    for ix in range(3):
        for iy in range(3):
            x, y = (ix - 1) * 0.185, (iy - 1) * 0.205; k = move(x, y, 0.145 - 0.040 * (abs(ix - 1) + abs(iy - 1))) @ turn("Y", (ix - 1) * 24) @ turn("X", -(iy - 1) * 24)
            b.box((0, 0, -0.03), (0.150, 0.168, 0.09), "Guts", 0.012, k); b.box((0, 0, 0.040), (0.172, 0.192, 0.050), "Module" if (ix + iy) % 2 == 0 else "Bone", 0.018, k, 0.90)
            b.lathe([(0, 0.052), (0.018, 0.050), (0.028, 0.034), (0.028, 0.030)], "Alloy", k @ aim((0, 0, 0.060), Z), 16, 0.005); b.lathe([(0.010, 0.030), (0.050, 0.030), (0.17, 0.002)], "Chrome", k @ aim((0, 0, 0.060), Z), 6, 0.004)
    for s in (-1, 1):
        b.box((0, s * 0.318, 0.085), (0.42, 0.016, 0.030), "Pulse", 0.004)
        for t in (-1, 1): b.box((t * 0.26, s * 0.29, 0.06), (0.09, 0.09, 0.075), "Alloy", 0.014); b.bolt((t * 0.26, s * 0.29, 0.098), Z, 0.022, "Chrome", 0.3)
    return [b]

def propeller():
    """An outboard motor without the boat: a ducted screw that leans back, so that its ring and blades are seen from above."""
    b = Part("Body"); b.box((0.02, 0, 0.045), (0.46, 0.38, 0.09), "Dark", 0.018); b.box((0.10, 0, 0.115), (0.26, 0.24, 0.075), "Bone", 0.018)
    for s in (-1, 1):
        b.box((0.02, s * 0.192, 0.06), (0.24, 0.014, 0.026), "Pulse", 0.004)
        for t in (-1, 1): b.bolt((0.02 + t * 0.19, s * 0.150, 0.088), Z, 0.022, "Chrome", 0.3)
    k = aim((-0.05, 0, 0.36), (-math.sin(math.radians(38)), 0, math.cos(math.radians(38))))      # out along the shaft
    R = 0.290; along = k.to_3x3() @ X
    def hoop(x, r, wide, deep, mat, sides=18, power=3.2): b.sweep([(*(k @ Vector((x, math.cos(a) * r, math.sin(a) * r))), wide, deep) for a in [math.tau * j / 48 for j in range(49)]], mat, sides, 1, up=along, power=power)
    hoop(0, R, 0.026, 0.078, "Module"); hoop(-0.070, R, 0.030, 0.014, "Alloy", 12); hoop(0.004, R + 0.026, 0.013, 0.017, "Dark", 12); hoop(0.076, R, 0.012, 0.010, "Pulse", 10)
    b.lathe([(-0.20, 0), (-0.20, 0.060), (-0.16, 0.088), (-0.06, 0.088), (-0.030, 0.070), (-0.030, 0)], "Alloy", k, 30, 0.010)      # the motor, held by three stays
    for i in range(3): b.lathe([(-0.150 + i * 0.034, 0.080), (-0.150 + i * 0.034, 0.100), (-0.134 + i * 0.034, 0.100), (-0.134 + i * 0.034, 0.080)], "Chrome", k, 30, 0.003)
    for a in (90, 210, 330): b.box((-0.058, 0, 0.170), (0.030, 0.034, 0.23), "Bone", 0.008, k @ turn("X", a))
    for s in (-1, 1):
        b.tube([(0.16, s * 0.13, 0.08), (0.19, s * 0.20, 0.16), (0.13, s * 0.28, 0.28), (-0.03, s * 0.305, 0.345)], [0.030, 0.027, 0.025, 0.022], "Alloy", 12, 6)
        cable(b, [(0.16, s * 0.07, 0.13), (0.17, s * 0.06, 0.22), (0.10, s * 0.05, 0.27), (0.04, s * 0.03, 0.28)], 0.016, "Wire" if s > 0 else "Rubber", 12, 8)
    q = Part("Blades", (-0.05, 0, 0.36), "Body")
    q.lathe([(-0.034, 0), (-0.034, 0.066), (0.020, 0.066), (0.075, 0.034), (0.095, 0.0)], "Module", k, 26, 0.008)
    for i in range(3):       # broad and twisted, dark at the tip
        w = k @ turn("X", 120 * i) @ turn("Y", 90) @ turn("X", -24)
        fin(q, [(-0.050, 0.030, 0.012), (-0.110, 0.088, 0.013), (-0.190, 0.115, 0.011), (-0.250, 0.068, 0.006)], [(-0.050, -0.030), (-0.110, -0.072), (-0.195, -0.080), (-0.250, 0.010)], "Bone", w, sharp=0.5, tip=(0.80, 1.05))
    return [b, q]

def speaker():
    """A proper boombox lying on its back: woofers on the sides, a cassette deck between them, the tuner above, a handle and an aerial."""
    b = Part("Body"); b.box((0, 0, 0.035), (0.38, 0.50, 0.07), "Dark", 0.016)
    k = move(0, 0, 0.19) @ turn("Y", -14)       # leans back a little, so that its face catches the camera; X is its top
    b.box((0, 0, -0.030), (0.44, 0.84, 0.16), "Dark", 0.024, k); b.box((0, 0, 0.052), (0.415, 0.80, 0.020), "Bone", 0.008, k)
    for s in (-1, 1):
        b.box((0, s * 0.425, -0.020), (0.47, 0.050, 0.20), "Module", 0.022, k); b.box((s * 0.224, 0, -0.030), (0.032, 0.80, 0.15), "Module", 0.012, k)
        for t in (-1, 1): b.bolt(k @ Vector((t * 0.180, s * 0.425, 0.080)), k.to_3x3() @ Z, 0.018, "Chrome", 0.3)
        w = k @ aim((-0.045, s * 0.265, 0.060), Z)      # the basket of a woofer
        b.lathe([(-0.040, 0.130), (-0.040, 0.156), (0.036, 0.156), (0.046, 0.146), (0.042, 0.130), (-0.040, 0.130)], "Chrome", w, 40, 0.005)
        for a in (45, 135, 225, 315): b.bolt(w @ Vector((0.045, math.cos(math.radians(a)) * 0.142, math.sin(math.radians(a)) * 0.142)), k.to_3x3() @ Z, 0.009, "Dark", 0.4)
        w = k @ aim((0.158, s * 0.345, 0.060), Z)       # a tweeter in the corner and a knob beside it
        b.lathe([(0, 0), (0, 0.044), (0.016, 0.044), (0.016, 0.034), (0.006, 0.026), (0.006, 0)], "Dark", w, 24, 0.003); b.lathe([(0.004, 0), (0.004, 0.020), (0.018, 0.012), (0.021, 0)], "Alloy", w, 18, 0.003)
        w = k @ aim((0.158, s * 0.240, 0.060), Z); b.lathe([(0, 0), (0, 0.032), (0.036, 0.028), (0.036, 0)], "Chrome", w, 20, 0.005); b.box((0.040, 0.014, 0), (0.008, 0.024, 0.008), "Pulse", 0.002, w)
        b.tube([k @ Vector(q) for q in [(0.215, s * 0.395, 0.00), (0.262, s * 0.385, 0.045), (0.285, s * 0.330, 0.080), (0.285, 0, 0.085)]], [0.017, 0.017, 0.019, 0.019], "Chrome", 14, 6)
    b.box((0.158, 0, 0.064), (0.062, 0.360, 0.012), "Dark", 0.004, k); b.box((0.166, 0, 0.071), (0.020, 0.330, 0.008), "Pulse", 0.002, k)      # the scale and what it is tuned to
    for n in range(9): b.box((0.143, -0.150 + n * 0.0375, 0.071), (0.014 if n % 2 else 0.022, 0.006, 0.006), "Bone", 0.001, k)
    b.box((0.158, 0.060, 0.077), (0.056, 0.008, 0.008), "Wire", 0.002, k)
    b.box((-0.012, 0, 0.066), (0.180, 0.206, 0.020), "Module", 0.010, k); b.box((-0.012, 0, 0.075), (0.140, 0.170, 0.012), "Dark", 0.005, k)      # the door and the cassette behind it
    b.box((-0.006, 0, 0.082), (0.098, 0.146, 0.010), "Bone", 0.004, k); b.box((0.024, 0, 0.088), (0.022, 0.120, 0.004), "Pulse", 0.001, k)
    for s in (-1, 1): b.lathe([(0, 0), (0, 0.021), (0.007, 0.021), (0.007, 0.010), (0.003, 0.009), (0.003, 0)], "Dark", k @ aim((-0.018, s * 0.038, 0.085), Z), 16, 0.002)
    for n in range(5): b.box((-0.150, (n - 2) * 0.042, 0.072), (0.052, 0.034, 0.026), "Chrome" if n != 1 else "Wire", 0.005, k)      # play, stop and so on; one of them records
    b.tube([k @ Vector(q) for q in [(0.215, -0.375, -0.045), (0.255, -0.400, 0.120), (0.290, -0.425, 0.285)]], [0.012, 0.009, 0.007], "Chrome", 10, 4); b.ball(k @ Vector((0.292, -0.427, 0.295)), (0.016, 0.016, 0.016), "Alloy", 12, 8)
    cable(b, [(-0.17, 0.20, 0.10), (-0.26, 0.14, 0.09), (-0.27, -0.05, 0.08), (-0.17, -0.16, 0.07)], 0.015, "Wire", 12, 8)
    q = Part("Cones", (0, 0, 0), "Body")
    for s in (-1, 1):
        w = k @ aim((-0.045, s * 0.265, 0.060), Z)
        # A paper cone with pressed rings, hung on a roll of rubber; a small flat cap over the coil, a third of its width.
        ridges = [(0.007 + 0.031 * n / 12 + (0.0022 if n % 2 else 0), 0.040 + 0.066 * n / 12) for n in range(13)]
        q.lathe([(0.000, 0), (0.000, 0.106)] + ridges[::-1] + [(0.007, 0)], "Membrane", w, 48, 0.001)
        q.lathe([(0.010, 0.104), (0.036, 0.104), (0.046, 0.110), (0.049, 0.117), (0.046, 0.124), (0.036, 0.130), (0.010, 0.130)], "Rubber", w, 48, 0.002)
        q.lathe([(0.004, 0), (0.004, 0.037), (0.012, 0.036), (0.017, 0.026), (0.020, 0.012), (0.0205, 0)], "Membrane", w, 30, 0.003)
        q.lathe([(0.004, 0.037), (0.0115, 0.037), (0.0115, 0.041), (0.004, 0.041)], "Pulse", w, 36, 0.001)
    return [b, q]

def kit():
    """A tin for the worst day: rounded, with a glowing cross on its lid and a strap around it."""
    b = Part("Body"); b.box((0, 0, 0.15), (0.70, 0.52, 0.24), "Supply", 0.075); b.box((0, 0, 0.285), (0.74, 0.56, 0.075), "Supply", 0.034)
    b.box((0, 0, 0.245), (0.725, 0.545, 0.018), "Dark", 0.006)
    b.box((0, 0, 0.326), (0.36, 0.125, 0.030), "Pulse", 0.012); b.box((0, 0, 0.327), (0.125, 0.36, 0.030), "Pulse", 0.012)
    for s in (-1, 1):
        b.box((s * 0.27, 0, 0.17), (0.07, 0.575, 0.33), "Rubber", 0.014); b.box((s * 0.27, -0.285, 0.23), (0.10, 0.030, 0.11), "Chrome", 0.010)
        b.tube([(s * 0.36, -0.12, 0.20), (s * 0.43, -0.09, 0.22), (s * 0.43, 0.09, 0.22), (s * 0.36, 0.12, 0.20)], [0.020] * 4, "Alloy", 10, 4)
    return [b]

def brew():
    """A fat can of something strong: ribs, a pull ring and a glowing bolt on its side."""
    b = Part("Body"); m = aim((0, 0, 0.0), Z)
    b.lathe([(0.0, 0), (0.0, 0.20), (0.035, 0.245), (0.56, 0.245), (0.62, 0.205), (0.64, 0.205), (0.64, 0.185), (0.615, 0.18), (0.61, 0)], "Supply", m, 40, 0.008)
    for z in (0.09, 0.51): b.lathe([(z - 0.022, 0.24), (z - 0.022, 0.262), (z + 0.022, 0.262), (z + 0.022, 0.24)], "Chrome", m, 40, 0.006)
    bolt = [(0.03, 0.17), (-0.10, -0.02), (-0.015, -0.02), (-0.03, -0.17), (0.10, 0.03), (0.015, 0.03)]
    for a in (-90, 30, 150):
        d = Vector((math.cos(math.radians(a)), math.sin(math.radians(a)), 0)); b.plate(bolt, 0.030, "Pulse", aim(d * 0.244 + Z * 0.30, d, Z) @ Matrix(((0, 0, 1, 0), (1, 0, 0, 0), (0, 1, 0, 0), (0, 0, 0, 1))), 0.005)
    b.box((0.02, 0, 0.628), (0.20, 0.085, 0.020), "Chrome", 0.008); b.box((-0.06, 0, 0.626), (0.07, 0.11, 0.014), "Dark", 0.004)
    b.box((0, 0, 0.622), (0.26, 0.13, 0.012), "Pulse", 0.004)
    return [b]

def glue():
    """A squeezed tube with a long nozzle and a drop that got out."""
    b = Part("Body")
    b.sweep([(-0.44, 0, 0.11, 0.24, 0.020), (-0.36, 0, 0.12, 0.235, 0.045), (-0.10, 0, 0.15, 0.20, 0.125), (0.12, 0, 0.16, 0.165, 0.150), (0.17, 0, 0.16, 0.10, 0.10)], "Supply", 28, 6, power=2.4)
    for k in range(3): b.box((-0.46 + k * 0.035, 0, 0.11 + k * 0.004), (0.022, 0.50, 0.055 + k * 0.006), "Chrome", 0.008)
    b.lathe([(0.15, 0), (0.15, 0.105), (0.24, 0.105), (0.26, 0.070), (0.42, 0.036), (0.42, 0)], "Dark", move(0, 0, 0.16) @ aim((0, 0, 0), X), 24, 0.006)
    b.box((-0.10, 0, 0.272), (0.26, 0.11, 0.030), "Pulse", 0.010, turn("Y", 0)); b.box((0.02, 0, 0.292), (0.07, 0.26, 0.030), "Pulse", 0.010)
    b.ball((0.47, 0, 0.13), (0.060, 0.055, 0.060), "Pulse", 16, 10)
    return [b]

def espresso():
    """The cup of every Italian bar: thick white china, narrow at the foot, a small ear and hazelnut crema."""
    b = Part("Body"); m = aim((0, 0, 0), Z)
    b.lathe([(0.0, 0), (0.0, 0.195), (0.022, 0.215), (0.045, 0.310), (0.078, 0.395), (0.098, 0.410), (0.108, 0.400), (0.102, 0.375), (0.070, 0.285), (0.052, 0.205), (0.050, 0)], "China", m, 64, 0.008)
    b.lathe([(0.046, 0), (0.046, 0.125), (0.085, 0.137), (0.110, 0.150), (0.170, 0.205), (0.260, 0.240), (0.400, 0.262), (0.540, 0.275), (0.610, 0.281), (0.630, 0.268), (0.630, 0.248), (0.610, 0.232), (0.540, 0.226), (0.500, 0.222), (0.500, 0)], "China", m, 64, 0.010)
    b.lathe([(0.490, 0.266), (0.490, 0.2745), (0.512, 0.2765), (0.512, 0.266)], "Pulse", m, 64, 0.002)      # one line, as every supply has; its lids stay under the coffee
    b.lathe([(0.540, 0), (0.542, 0.10), (0.546, 0.200), (0.553, 0.222), (0.553, 0.235), (0.520, 0.235)], "Crema", m, 56, 0.003)
    b.tube([(0.250, 0, 0.500), (0.335, 0, 0.525), (0.398, 0, 0.475), (0.390, 0, 0.375), (0.320, 0, 0.285), (0.225, 0, 0.250)], [0.034, 0.032, 0.032, 0.031, 0.030, 0.032], "China", 18, 8)
    return [b]

SUPPLIES = {"kit": kit, "brew": brew, "glue": glue, "espresso": espresso}
MODULES = {"saw": saw, "harpoon": harpoon, "magnet": magnet, "bubble": bubble, "hammer": hammer, "torch": torch, "eel": eel, "mortar": mortar, "catapult": catapult, "plunger": plunger, "battery": battery, "weight": weight, "rocket": rocket, "armor": armor, "propeller": propeller, "speaker": speaker}
