"""The crew and the boss: real anatomy, rebuilt as machines.

Dark works inside (Guts), hard plates of composite outside, and gaps in between. Paint and Guard carry
the colour of the faction, Bone is the pale composite everybody shares, Limb the dark metal of the skeleton.
Nodes the game animates: Body > Shell, EyeL/R, AntennaL/R, MouthL/R, ArmL > ClawL > ThumbL, ArmR, Tail0 > Tail1 ... > Fan,
one Femur/Tibia/Tarsus set (pointing along +X from the joint) and markers: Hip_n / Foot_n for the legs,
MountClaw and MountBack for modules, Lengths for the leg bones.
"""
import math, random
from mathutils import Vector, Matrix
from kit import *

def core(part, hull, lift=-0.03, mat="Guts", nu=30, nv=30, span=(0.0, 1.0)):
    """The dark inside, a little smaller than the plates around it."""
    rows = [[hull.at(span[0] + (span[1] - span[0]) * i / nu, k * 360 / nv, lift) for k in range(nv)] for i in range(nu + 1)]
    part.rings(rows, mat, tips=[(0.0, i / nu) for i in range(nu + 1)])

def feet(rows):
    """rows: (hip x, hip y, hip z, foot x, foot y)."""
    index = 0
    for hx, hy, hz, fx, fy in rows:
        for s in (-1, 1):
            marker(f"Hip_{index}", (hx, s * hy, hz)); marker(f"Foot_{index}", (fx, s * fy, 0)); index += 1

def joint(part, at, way, r, wide, lamp=False):
    """A machined bearing with a pale cap, or a glowing one."""
    m = aim(at, way, X if abs(Vector(way).normalized().x) < 0.8 else Z); w = wide
    part.lathe([(-w, 0), (-w, r * 0.72), (-w * 0.84, r * 0.78), (-w * 0.84, r), (w * 0.84, r), (w * 0.84, r * 0.78), (w, r * 0.72), (w, 0)], "Alloy", m, 22, r * 0.08)
    for s in (-1, 1):
        k = m @ turn("Z", 0 if s > 0 else 180)
        part.lathe([(w * 0.96, r * 0.62), (w * 1.10, r * 0.56), (w * 1.10, r * 0.34), (w * 1.02, r * 0.30), (w * 1.02, 0)], "Bone", k, 20, r * 0.05)
        if lamp: part.lathe([(w * 1.00, r * 0.28), (w * 1.06, r * 0.24), (w * 1.06, 0)], "Lamp", k, 14, r * 0.03)

def leg(parts, femur, tibia, tarsus, h, flat=0.62, foot="blade", spines=0, shin="Bone", collar="Bone"):
    """Thigh with a painted guard, shin with a pale one, and a foot made for its owner's kind of ground."""
    f, t, r = Part("Femur"), Part("Tibia"), Part("Tarsus")
    f.sweep([(0, 0, 0, h * 0.42 * flat, h * 0.46), (femur * 0.2, 0, 0, h * 0.62 * flat, h * 0.72), (femur * 0.6, 0, 0, h * 0.58 * flat, h * 0.70), (femur, 0, 0, h * 0.40 * flat, h * 0.44)], "Guts", 14, 5)
    top = Hull([(femur * 0.02, 0, 0, h * 0.66 * flat, h * 0.72), (femur * 0.25, 0, h * 0.10, h * 0.98 * flat, h * 1.06), (femur * 0.65, 0, h * 0.12, h * 1.02 * flat, h * 1.10), (femur * 0.95, 0, h * 0.02, h * 0.72 * flat, h * 0.78)], 2.4)
    panel(f, top, [(0.10, 12), (0.58, 4), (0.62, 90), (0.58, 176), (0.10, 168), (0.03, 90)], "Guard", 0, h * 0.16, soft=h * 0.25, step=0.05)
    panel(f, top, [(0.64, 10), (0.96, 22), (0.98, 90), (0.96, 158), (0.64, 170), (0.68, 90)], "Limb", 0, h * 0.16, soft=h * 0.2, step=0.05)
    for s in (-1, 1): f.tube([(femur * 0.12, s * h * 0.34 * flat, -h * 0.62), (femur * 0.62, s * h * 0.30 * flat, -h * 0.66)], [h * 0.12] * 2, "Alloy", 8, 2); f.tube([(femur * 0.55, s * h * 0.30 * flat, -h * 0.65), (femur * 0.96, s * h * 0.26 * flat, -h * 0.30)], [h * 0.07] * 2, "Chrome", 7, 2)
    joint(f, (femur, 0, 0), Y, h * 0.52, h * 0.58)
    t.sweep([(0, 0, 0, h * 0.36, h * 0.38), (tibia * 0.15, 0, 0, h * 0.46, h * 0.50), (tibia * 0.8, 0, 0, h * 0.36, h * 0.40), (tibia, 0, 0, h * 0.28, h * 0.30)], "Limb", 14, 5)
    low = Hull([(tibia * 0.08, 0, h * 0.04, h * 0.60, h * 0.66), (tibia * 0.35, 0, h * 0.06, h * 0.64, h * 0.74), (tibia * 0.92, 0, 0, h * 0.44, h * 0.50)], 2.6)
    panel(t, low, [(0.06, 30), (0.94, 24), (0.98, 90), (0.94, 156), (0.06, 150), (0.0, 90)], shin, 0, h * 0.13, soft=h * 0.2, step=0.06)
    for s in (0, 180): panel(t, low, [(0.20, s - 26), (0.74, s - 20), (0.70, s + 16), (0.24, s + 20)], "Guard", 0, h * 0.11, soft=h * 0.1, step=0.06)
    joint(t, (tibia, 0, 0), Y, h * 0.36, h * 0.42)
    for i in range(spines):
        x = tibia * (0.2 + 0.6 * i / max(1, spines - 1)); t.spike((x, 0, h * 0.72), (x + h * 0.25, 0, h * 1.35), h * 0.13, "Chrome", 7)
    L = tarsus; flip = turn("X", 90)
    if foot == "blade":        # a curved dagger with a worn edge
        fin(r, [(0, h * 0.42, h * 0.32), (L * 0.35, h * 0.62, h * 0.30), (L * 0.75, h * 0.38, h * 0.18), (L, 0.0, 0.002)], [(0, -h * 0.40), (L * 0.35, -h * 0.22), (L * 0.75, -h * 0.14), (L, -0.004)], "Limb", flip, tip=(0.42, 0.85))
    elif foot == "hook":       # heavy, with a serrated sole
        fin(r, [(0, h * 0.52, h * 0.44), (L * 0.35, h * 0.74, h * 0.40), (L * 0.75, h * 0.46, h * 0.24), (L, 0.0, 0.002)], [(0, -h * 0.52), (L * 0.35, -h * 0.34), (L * 0.75, -h * 0.20), (L, -0.004)], "Limb", flip, teeth=(7, h * 0.16, 0.22, 0.9, "saw"), tip=(0.45, 0.9))
    else:                      # a needle
        r.tube([(0, 0, 0), (L * 0.3, 0, h * 0.10), (L, 0, 0)], [h * 0.34, h * 0.30, 0.003], "Limb", 9, 6, tip=(0.45, 0.85))
    r.lathe([(L * 0.06, h * 0.40), (L * 0.06, h * 0.50), (L * 0.14, h * 0.50), (L * 0.14, h * 0.40)], collar, None, 14, h * 0.03)
    parts += [f, t, r]; marker("Lengths", (femur, tibia, tarsus))

def hose(part, points, r, mat="Rubber", collars=2):
    """A hose that lies over the plates: titanium sleeves at both ends and a few clamps between them."""
    line = catmull([tuple(q) for q in points], 6); line = [Vector(q[:3]) for q in line]; cable(part, points, r, mat, 10, 6)
    for k in range(collars + 2):
        i = min(max(round((len(line) - 1) * k / (collars + 1)), 1), len(line) - 2); w = 1.7 if k in (0, collars + 1) else 1.35; long = r * (2.0 if w > 1.5 else 0.9)
        part.lathe([(-long, r * 0.9), (-long, r * w), (long, r * w), (long, r * 0.9)], "Titan", aim(line[i], line[i + 1] - line[i - 1]), 14, r * 0.2)

def antennae(parts, base, points, r, rings=26, mat="Wire"):
    """Long whips made of tiny rings, on a stout socket."""
    for s, tag in ((-1, "R"), (1, "L")):
        k = lambda p: Vector((p[0], p[1] * s, p[2])); a = Part("Antenna" + tag, k(base), "Body")
        way = k(points[0]) - k(base); m = aim(k(base), way)
        a.lathe([(-r * 2, 0), (-r * 2, r * 2.6), (r * 4, r * 2.4), (r * 4, r * 1.8), (r * 8, r * 1.6), (r * 8, 0)], "Dark", m, 14, r * 0.2)
        track_ = catmull([tuple(k(p)) for p in [base] + points], rings // len(points) + 1); n = len(track_) - 1; size = lambda i: r * (1 - 0.80 * i / n) * (1.10 if i % 2 else 0.90)
        a.sweep([(*p, size(i), size(i)) for i, p in enumerate(track_)], mat, 7, 2); parts.append(a)

def mouth(parts, at, wide, tall):
    """The third maxillipeds: two busy doors in front of the mouth."""
    for s, tag in ((-1, "R"), (1, "L")):
        b = Vector((at[0], s * wide * 0.55, at[2])); q = Part("Mouth" + tag, b, "Body")
        h = Hull([(*b, wide * 0.30, wide * 0.18), (b.x + 0.05, b.y, b.z - tall * 0.4, wide * 0.44, wide * 0.20), (b.x + 0.04, b.y - s * wide * 0.12, b.z - tall * 0.8, wide * 0.30, wide * 0.15), (b.x + 0.06, b.y - s * wide * 0.25, b.z - tall, wide * 0.12, wide * 0.08)], 2.2, X)
        core(q, h, 0, "Alloy", 12, 12); panel(q, h, [(0.08, 20), (0.52, 14), (0.52, 166), (0.08, 160)], "Bone", 0, 0.010, soft=0.01); panel(q, h, [(0.58, 18), (0.92, 40), (0.92, 140), (0.58, 162)], "Guard", 0, 0.010, soft=0.01)
        q.tube([(b.x + 0.04, b.y + s * wide * 0.35, b.z), (b.x + 0.12, b.y + s * wide * 0.55, b.z - tall * 0.3), (b.x + 0.17, b.y + s * wide * 0.2, b.z - tall * 0.75)], [wide * 0.09, wide * 0.07, 0.002], "Chrome", 7, 5); parts.append(q)

def arm(part, points, radii, mats=("Guard", "Bone")):
    """Upper joints of the arm that carries a claw or a socket: bone, ram, hoses and a plate over each."""
    for i in range(len(points) - 1):
        a, b = Vector(points[i]), Vector(points[i + 1]); r0, r1 = radii[i], radii[i + 1]; d = (b - a).normalized(); side = Z.cross(d).normalized() * (1 if a.y > 0 else -1)
        joint(part, a, (0, 0.1, 1), r0 * 0.70, r0 * 0.74)
        bone = Hull([(*a.lerp(b, 0.02), r0 * 0.50, r0 * 0.54), (*a.lerp(b, 0.30), r0 * 0.78, r0 * 0.82), (*a.lerp(b, 0.70), r1 * 0.86, r1 * 0.88), (*a.lerp(b, 1.0), r1 * 0.62, r1 * 0.64)], 2.3)
        core(part, bone, -0.004, "Guts", 14, 18)
        out = 0 if side.dot(Z.cross(d)) > 0 else 180; v = lambda k: k if out == 0 else 180 - k
        panel(part, bone, [(0.14, v(-22)), (0.86, v(-14)), (0.92, v(40)), (0.84, v(112)), (0.16, v(118)), (0.10, v(40))], mats[i % 2], 0.004, r0 * 0.16, soft=0.03)
        panel(part, bone, [(0.24, v(-104)), (0.78, v(-104)), (0.80, v(-34)), (0.20, v(-34))], "Limb", 0.002, r0 * 0.10, soft=0.02)
        ra, rb = bone.at(0.10, v(142), r0 * 0.20), bone.at(0.95, v(146), r1 * 0.12)
        part.tube([ra, ra.lerp(rb, 0.55)], [r0 * 0.15] * 2, "Alloy", 10, 2); part.tube([ra.lerp(rb, 0.5), rb], [r0 * 0.085] * 2, "Chrome", 8, 2)
        for e in (ra, rb): part.ball(e, (r0 * 0.16,) * 3, "Alloy", 10, 6)
        for k, mat in ((166, "Rubber"), (184, "Wire")): cable(part, [bone.at(0.02, v(k), 0.0), bone.at(0.3, v(k + 8), r0 * 0.24), bone.at(0.7, v(k + 4), r0 * 0.20), bone.at(1.0, v(k), 0.0)], r0 * 0.085, mat)
    joint(part, points[-1], (0, 0.1, 1), radii[-1] * 0.70, radii[-1] * 0.74, True)

def claw(parts, wrist, yaw, roll, L, W, T, g, teeth, hook=0.8, slim=1.0, gape=0.0, spines=0, bone_back=True, pale="Bone"):
    """Palm with the fixed finger, and the movable one on a hinge. Built flat along X, then turned into place.
    g: how much of the length is palm. The movable finger swings in the plane given in BorgActor.CLAW."""
    m = aim(wrist, X) @ turn("Z", yaw) @ turn("X", roll); q = Part("ClawL", wrist, "ArmL"); G = L * g; F = L - G
    palm = Hull([(0.0, 0, 0, W * 0.30, T * 0.42), (G * 0.22, 0, 0, W * 0.80, T * 0.84), (G * 0.60, 0, 0, W * 1.0, T * 1.0), (G * 0.95, W * 0.06, 0, W * 0.92, T * 0.88), (G * 1.10, W * 0.12, 0, W * 0.66, T * 0.58)], 2.4, m=m)
    core(q, palm, -0.022); loom(q, palm, 12, 3, (0.1, 0.95), (0, 360), 0.011)
    thick = T * 0.15; a, b = (pale, "Guard") if bone_back else ("Guard", pale)
    panel(q, palm, [(0.12, 40), (0.46, 30), (0.52, 90), (0.40, 146), (0.12, 138), (0.08, 90)], a, -0.004, thick, soft=0.05)
    panel(q, palm, [(0.51, 28), (0.94, 34), (0.98, 90), (0.90, 140), (0.45, 148), (0.57, 90)], "Guard", -0.004, thick * 1.25, crown=0.006, soft=0.05)
    panel(q, palm, [(0.14, -30), (0.88, -30), (0.94, 0), (0.88, 22), (0.42, 22), (0.14, 32)], b, -0.004, thick, soft=0.04)
    panel(q, palm, [(0.16, 152), (0.54, 156), (0.56, 180), (0.52, 212), (0.16, 212)], "Guard", -0.004, thick, soft=0.04)
    panel(q, palm, [(0.14, 220), (0.90, 218), (0.92, 322), (0.14, 322)], "Limb", -0.004, thick * 0.8, soft=0.04)
    k = slim
    fin(q, [(G * 0.80, W * 0.98, T * 0.62), (G + F * 0.16, W * 1.08, T * 0.62), (G + F * 0.48, W * 1.04, T * 0.46), (G + F * 0.80, W * (0.80 - 0.15 * hook), T * 0.28), (L * 1.0, W * (0.45 - 0.45 * hook), 0.003)],
        [(G * 0.80, W * 0.05), (G + F * 0.16, W * (0.98 - 0.76 * k)), (G + F * 0.48, W * (1.04 - 0.58 * k)), (G + F * 0.80, W * (0.72 - 0.15 * hook - 0.30 * k)), (L * 0.995, W * (0.43 - 0.45 * hook))],
        "Guard", m, teeth, 0.55, 9, 18, tip=(0.30, 0.95))
    hinge = Vector((G - L * 0.02, -W * 0.50, 0)); h = Part("ThumbL", m @ hinge, "ClawL"); way = m.to_3x3() @ Z; o = gape * W
    joint(h, m @ hinge, way, W * 0.25, T * 0.84, True)
    fin(h, [(G - L * 0.05, -W * 0.86, T * 0.50), (G + F * 0.18, -W * 1.02 - o * 0.3, T * 0.56), (G + F * 0.50, -W * 0.98 - o * 0.7, T * 0.42), (G + F * 0.80, -W * (0.74 - 0.10 * hook) - o, T * 0.25), (L * 0.97, -W * (0.40 - 0.30 * hook) - o, 0.003)],
        [(G - L * 0.05, -W * 0.22), (G + F * 0.18, -W * (1.02 - 0.72 * k) - o * 0.3), (G + F * 0.50, -W * (0.98 - 0.52 * k) - o * 0.7), (G + F * 0.80, -W * (0.70 - 0.10 * hook - 0.26 * k) - o), (L * 0.965, -W * (0.38 - 0.30 * hook) - o)],
        "Guard", m, teeth, 0.55, 9, 18, tip=(0.30, 0.95))
    # The ram that shuts the claw.
    for s in (-1, 1): q.tube([m @ Vector((G * 0.42, -W * 0.72, s * T * 0.50)), m @ Vector((G * 0.80, -W * 0.80, s * T * 0.46))], [T * 0.13] * 2, "Alloy", 9, 2)
    for i in range(spines):
        t = i / max(1, spines - 1); p = palm.at(0.16 + 0.72 * t, 4, T * 0.10); n = palm.n; f = aim(p, n); r = W * 0.085
        q.lathe([(-r, r * 1.2), (r * 0.5, r * 1.2), (r * 0.5, r * 0.8), (r * 0.9, r * 0.95), (r * 1.4, r * 0.95), (r * 1.4, r * 0.6), (r * 3.2, 0.002)], "Chrome", f, 12, r * 0.08)
    port(q, palm, 0.27, 122, W * 0.11, "Alloy", "Lamp", thick * 1.0)
    parts += [q, h]; return q, h, m, palm

def socket(parts, points, radii, way=(1, 0, 0)):
    """The right claw is long gone; what is left is a quick coupling for tools."""
    a = Part("ArmR", points[0], "Body"); arm(a, points, radii); r = radii[-1]; m = aim(points[-1], way)
    a.lathe([(-r * 0.5, 0), (-r * 0.5, r * 0.95), (r * 0.15, r * 1.04), (r * 0.15, r * 1.30), (r * 0.62, r * 1.30), (r * 0.62, r * 1.08), (r * 1.25, r * 1.08), (r * 1.25, r * 0.80), (r * 0.70, r * 0.74), (r * 0.70, 0)], "Alloy", m, 36, 0.010)
    a.lathe([(r * 0.76, r * 1.06), (r * 0.76, r * 1.14), (r * 0.96, r * 1.14), (r * 0.96, r * 1.06)], "Lamp", m, 36, 0.004)
    for k in range(3): a.box((r * 0.38, 0, r * 1.36), (r * 0.62, r * 0.52, r * 0.22), "Bone", 0.008, m @ turn("X", 120 * k))
    cable(a, [m @ Vector((-r * 0.2, 0, r * 0.95)), Vector(points[-1]) + Vector((-r * 1.6, 0, r * 1.8)), Vector(points[-2]) + Vector((0, 0, r * 1.4)), Vector(points[-2]).lerp(Vector(points[0]), 0.6) + Vector((0, 0, r * 0.9))], r * 0.15)
    parts.append(a); marker("MountClaw", m @ Vector((r * 0.72, 0, 0)))

def saddle(shell, x, size=0.17, y=None, mats=("Dark", "Alloy", "Bone"), trim=None):
    """A docking rail sunk into the shell; tools for the back snap onto it. trim: a thin line around it."""
    tree = shell.tree(); high = lambda dx, dy: tree.ray_cast(Vector((x + dx, dy, 5)), -Z)[0]
    if y is None: y = 0.0
    elif y == "top": y = max((k * 0.02 for k in range(-15, 16)), key=lambda k: high(0, k).z if high(0, k) else -9)
    heights = [high(dx, y + dy) for dx in (-size, 0, size) for dy in (-size * 0.7, 0, size * 0.7)]; low = min(h.z for h in heights if h)
    z = max(h.z for h in heights if h) + 0.006; tall = max(0.07, z - low + 0.03); shell.box((x, y, z + 0.015 - tall / 2), (size * 2.1, size * 1.7, tall), mats[0], 0.014)
    if trim: shell.box((x, y, z + 0.004), (size * 2.1 + 0.014, size * 1.7 + 0.014, 0.010), trim, 0.003)
    for s in (-1, 1):
        shell.box((x, y + s * size * 0.72, z + 0.026), (size * 1.8, size * 0.24, 0.05), mats[1], 0.010); shell.box((x, y + s * size * 0.44, z + 0.017), (size * 1.3, size * 0.09, 0.012), "Lamp", 0.003)
        for t in (-1, 1): shell.box((x + t * size * 0.80, y + s * size * 0.74, z + 0.050), (size * 0.30, size * 0.34, 0.030), mats[2], 0.008)
    marker("MountBack", (x, y, z + 0.03))

def tail(parts, joints, widths, heights, colors, pleura=(34, 0.9), fan=0.34, fan_wide=1.0, fan_tip=(0.45, 1.0), keel=0.0, swim=0.0, turrets=False, broad=2.1, tight=1.0, spine=False):
    """The abdomen: overlapping rings on hinges, side lappets, swimming legs below and the fan at the end."""
    parent = "Body"
    for i in range(len(joints) - 1):
        a, b = Vector(joints[i]), Vector(joints[i + 1]); d = b - a; q = Part(f"Tail{i}", a, parent); parent = q.name; w, h = widths[i], heights[i]; w1, h1 = widths[i + 1], heights[i + 1]
        wide = lambda u, w=w, w1=w1: w + (w1 - w) * u
        straight = lambda p, ang, u, c, wide=wide: Vector((p.x, math.copysign(max(abs(p.y), wide(u) * 0.97), p.y), p.z)) if -0.85 < math.sin(ang) < 0 else p
        ring = [(*(a - d * 0.14), w * 0.92, h * 0.92), (*(a + d * 0.22), w * 0.98, h * 0.98), (*(a + d * 0.70), (w + w1) / 2 * 1.02, (h + h1) / 2 * 1.03), (*(b + d * 0.16), w1 * 1.05, h1 * 1.07)]
        skin = Hull(ring, broad, bend=straight); core(q, Hull(ring, 2.0), -0.035, "Guts", 10, 24); loom(q, Hull(ring, 2.0).shrunk(tight) if tight < 1 else Hull(ring, 2.0), 5, i + 2, (0.1, 0.9), (-60, 240), 0.010)
        low, long = pleura; top, flank = colors[i % len(colors)]
        if spine:      # the back is open: a channel with a core of light, held by ribs
            pair(q, skin, [(0.03, 56), (0.95, 51), (0.99, 76), (0.05, 77)], top, lift=0.0, thick=0.024, soft=0.02)
            panel(q, skin, [(0.02, 79), (0.02, 101), (0.96, 102), (0.96, 78)], "Hull", -0.016, 0.010, soft=0.01)
            q.tube([tuple(skin.at(0.10 + 0.13 * k, 90, 0.004)) for k in range(7)], [0.011] + [0.017] * 5 + [0.011], "Ion", 10, 2)
            for u in (0.14, 0.38, 0.62, 0.86): q.tube([tuple(skin.at(u, v, 0.012 + 0.014 * math.sin(math.radians((v - 74) / 32 * 180)))) for v in range(74, 107, 4)], [0.0075] * 9, "Titan", 8, 2)
            for lift, u, width, mat in ((0.030, 0.90, 0.0065, "Titan"), (0.020, 0.985, 0.0060, "Ion")):
                for s in (0, 1): q.tube([tuple(skin.at(u, 180 - v if s else v, lift)) for v in range(4, 77, 8)], [width] * 10, mat, 8, 2)
            for s in (0, 1):      # hoses from ring to ring, with enough slack for the flap, and a stud on every lappet
                side = lambda v, s=s: 180 - v if s else v
                hose(q, [skin.at(0.02, side(43), 0.020), skin.at(0.28, side(41), 0.046), skin.at(0.62, side(40), 0.046), skin.at(0.96, side(43), 0.020)], 0.0135 - i * 0.0009, "Rubber", 1)
                hose(q, [skin.at(0.04, side(31), 0.018), skin.at(0.30, side(27), 0.040), skin.at(0.64, side(27), 0.040), skin.at(0.94, side(32), 0.018)], 0.0080 - i * 0.0005, "Wire", 0)
                c = skin.at(0.50, side(4), 0.024); n = Vector(skin.n); q.spike(tuple(c), tuple(c + n * 0.034 - d.normalized() * 0.026), 0.013, "Titan", 8)
        else: panel(q, skin, [(0.03, 55), (0.95, 50), (1.0, 90), (0.95, 130), (0.03, 125), (0.07, 90)], top, 0.0, 0.022, soft=0.03)
        pair(q, skin, [(0.04, 52), (0.93, 47), (0.97, 20), (long, 0), (0.62, -low), (0.34, -low * 0.8), (0.10, 0), (0.05, 24)], flank, lift=-0.002, thick=0.020, soft=0.03, middle=(0.48, 18))
        if turrets and i < len(joints) - 2:
            for s in (0, 180):
                p = skin.at(0.42, s + (8 if s == 0 else -8), 0.012); m = aim(p, skin.n); r = 0.40 * abs(d.length)
                q.lathe([(-r * 0.4, r * 1.0), (0, r * 1.0), (r * 0.16, r * 0.90), (r * 0.16, r * 0.70), (r * 0.08, r * 0.66), (r * 0.08, 0)], "Alloy", m, 26, r * 0.05); q.lathe([(r * 0.06, r * 0.56), (r * 0.26, r * 0.50), (r * 0.26, r * 0.20), (r * 0.20, r * 0.16), (r * 0.20, 0)], "Bone", m, 22, r * 0.05)
        if keel:
            back = aim(skin.at(0.35, 90, 0.0), d) @ turn("X", 90)
            size = keel * (1 - 0.13 * i); fin(q, [(0, 0.004, 0.014), (size * 0.45, size * 0.55, 0.014), (size * 1.25, size * 0.95, 0.002)], [(0, -0.03), (size * 0.50, -0.02), (size * 1.24, size * 0.93)], "Bone", back, tip=(0.4, 1.0))
        if swim:
            for s in (-1, 1):
                for k in (0.3, 0.75):
                    p = a + d * k + Vector((0, s * w * 0.42, -h * 0.72)); m = aim(p, (0.10 + d.normalized().x * 0.6, s * 0.25, -1), d)
                    fin(q, [(0, 0.016, 0.012), (swim * 0.45, 0.034, 0.012), (swim, 0.0, 0.001)], [(0, -0.016), (swim * 0.45, -0.030), (swim, -0.002)], "Tint", m, both=True, steps=5, sides=8, tip=(0.2, 0.9))
        parts.append(q)
    a = Vector(joints[-1]); d = (a - Vector(joints[-2])).normalized(); q = Part("Fan", a, parent); m = aim(a, d); w = widths[-1]
    joint(q, a, Y, heights[-1] * 0.45, w * 0.55)
    def blade(angle, long, wide, z, mat, off=0.0):
        k = m @ move(0, off, z) @ turn("Z", angle)
        fin(q, [(-0.02, wide * 0.30, 0.026), (long * 0.30, wide * 0.80, 0.026), (long * 0.72, wide * 1.0, 0.016), (long * 0.95, wide * 0.55, 0.008), (long, wide * 0.05, 0.002)], [(-0.02, -wide * 0.30), (long * 0.30, -wide * 0.80), (long * 0.72, -wide * 1.0), (long * 0.95, -wide * 0.55), (long, -wide * 0.05)], mat, k, both=True, steps=7, tip=fan_tip)
        q.tube([k @ Vector((0.0, 0, 0.022)), k @ Vector((long * 0.5, 0, 0.030)), k @ Vector((long * 0.88, 0, 0.012))], [0.012, 0.010, 0.004], "Alloy", 7, 4)
    blade(0, fan, w * 0.34 * fan_wide, 0.03, "Bone")
    for s in (-1, 1): blade(s * 26, fan * 1.08, w * 0.36 * fan_wide, 0.005, "Guard", s * w * 0.12); blade(s * 52, fan * 1.02, w * 0.34 * fan_wide, -0.025, "Guard", s * w * 0.18)
    parts.append(q)

def shorts(parts, sections):
    """What a knocked-out crustacean would rather nobody saw."""
    b = Part("Shorts", (0, 0, 0), "Body"); b.sweep(sections, "Cloth", 40, 6, power=2.2, rough=0.012, scale=7); parts.append(b)

# --- the crew ----------------------------------------------------------------------

def crab():
    """Cancer pagurus: broader than long, a pie-crust rim, the abdomen folded away, eyes in their sockets. One claw as big as the rest."""
    p = []; mid = Vector((-0.02, 0, 0.50))
    def edge(a):
        c, s = math.cos(a), math.sin(a); return 1 / math.sqrt((c / (0.52 if c > 0 else 0.46)) ** 2 + (s / 0.84) ** 2)
    def dome(x, y):
        x -= mid.x; f = min(math.hypot(x, y) / edge(math.atan2(y, x)), 1.0) if x or y else 0.0
        b = lambda cx, cy, wx, wy, h: h * math.exp(-((x - cx) / wx) ** 2 - ((abs(y) - cy) / wy) ** 2)
        return mid.z + 0.235 * (1 - f ** 2.7) ** 0.62 + b(0.02, 0.48, 0.24, 0.17, 0.045) + b(0.22, 0.12, 0.16, 0.12, 0.020)
    top = Plan(dome)
    body = Part("Body"); inside = Hull([(-0.44, 0, 0.47, 0.22, 0.07), (-0.34, 0, 0.47, 0.52, 0.15), (-0.05, 0, 0.48, 0.74, 0.185), (0.22, 0, 0.48, 0.66, 0.165), (0.42, 0, 0.47, 0.36, 0.11), (0.50, 0, 0.46, 0.14, 0.05)], 2.3)
    core(body, inside, 0, "Guts", 34, 48); loom(body, inside, 34, 7, (0.05, 0.95), (0, 360), 0.014)
    for i in range(4):
        for s in (-1, 1): body.ball((0.24 - i * 0.19, s * (0.56 + (0.06 if i in (1, 2) else 0)), 0.42), (0.095, 0.12, 0.09), "Alloy", 16, 10)
    # The folded abdomen shows from behind.
    under = Hull([(-0.42, 0, 0.50, 0.24, 0.10), (-0.50, 0, 0.42, 0.20, 0.09), (-0.44, 0, 0.32, 0.14, 0.06)], 2.2, X)
    for k in (0.05, 0.36, 0.67): panel(body, under, [(k, 250), (k + 0.26, 245), (k + 0.26, 295), (k, 290)], "Bone", 0, 0.018, soft=0.02)
    p.append(body)
    sh = Part("Shell", (-0.30, 0, 0.60), "Body")
    # Regions every crab shell is divided into: frontal, gastric, cardiac, and the gill chambers at the sides.
    panel(sh, top, [(0.45, 0.13), (0.45, -0.13), (0.38, -0.27), (0.20, -0.22), (0.20, 0.22), (0.38, 0.27)], "Bone", 0.012, 0.026, soft=0.04)
    panel(sh, top, [(0.18, 0.22), (0.18, -0.22), (-0.26, -0.20), (-0.26, 0.20)], "Paint", 0.006, 0.022, soft=0.04)
    panel(sh, top, [(-0.28, 0.17), (-0.28, -0.17), (-0.43, -0.22), (-0.47, 0.0), (-0.43, 0.22)], "Bone", 0.010, 0.024, soft=0.04)
    pair(sh, top, [(0.17, 0.25), (0.26, 0.32), (0.27, 0.50), (0.14, 0.68), (-0.06, 0.745), (-0.24, 0.62), (-0.33, 0.42), (-0.31, 0.22), (-0.18, 0.23)], "Paint", lift=0.016, thick=0.034, crown=0.012, soft=0.06, middle=(-0.02, 0.46))
    pair(sh, top, [(0.20, 0.26), (0.36, 0.30), (0.33, 0.44), (0.29, 0.48), (0.28, 0.31)], "Guard", lift=0.010, thick=0.022, soft=0.03, middle=(0.30, 0.36))
    pair(sh, top, [(-0.30, 0.25), (-0.42, 0.26), (-0.36, 0.48), (-0.33, 0.46)], "Guard", lift=0.006, thick=0.022, soft=0.03)
    # Pie crust: nine lobes along the front edge of each side.
    rim = Hull([(0, 0, 0, 1, 1)] * 2)
    for s in (-1, 1):
        for i in range(9):
            a = s * math.radians(30 + i * 11.5); e = edge(a); d = Vector((math.cos(a), math.sin(a), 0)); at = mid + d * (e - 0.045) + Vector((0, 0, 0.012)); m = aim(at, d); w = 0.056 + 0.010 * math.sin(i * 0.4 + 0.5); long = 0.105 + 0.016 * (i % 2)
            fin(sh, [(-0.05, w * 0.9, 0.040), (long * 0.45, w, 0.036), (long * 0.85, w * 0.62, 0.022), (long, 0.004, 0.006)], [(-0.05, -w * 0.9), (long * 0.45, -w), (long * 0.85, -w * 0.62), (long, -0.004)], "Guard", m, both=True, steps=5, sides=12, tip=(0.45, 1.1))
    # Vents over the gills.
    for s in (-1, 1):
        for k in range(4):
            y = s * (0.36 + k * 0.065); c = top.at(-0.17 + 0.012 * k, y, 0.056); sh.box((0, 0, 0), (0.15 - 0.014 * k, 0.026, 0.020), "Dark", 0.006, aim(c, X, top.n))
    port(sh, top, 0.30, 0.0, 0.045, "Dark", "Lamp", 0.040); pair_ports = [(0.02, 0.69, 0.030), (0.12, 0.58, 0.022), (-0.36, 0.10, 0.020)]
    for x, y, r in pair_ports:
        for s in (-1, 1): port(sh, top, x, s * y, r, "Alloy", None, 0.044)
    saddle(sh, -0.04); p.append(sh)
    decal(sh, top, 0.32, -0.135, 0.16, 0.10, 0, 0.05, way=Y); decal(sh, top, 0.19, 0.55, 0.12, 0.12, 3, 0.06, way=Y); decal(sh, top, -0.37, 0.0, 0.20, 0.09, 4, 0.04, way=Y)
    # A face: orbits, stalked eyes, a brow with teeth.
    for s, tag in ((-1, "R"), (1, "L")):
        base = Vector((0.45, s * 0.20, 0.545)); e = Part("Eye" + tag, base, "Body"); tip = base + Vector((0.09, s * 0.035, 0.085))
        e.tube([base, base.lerp(tip, 0.6), tip], [0.030, 0.026, 0.034], "Dark", 12, 4); optic(e, tip + Vector((0.0, 0, 0.012)), (1, s * 0.25, 0.12), 0.062); p.append(e)
    antennae(p, (0.50, 0.09, 0.50), [(0.62, 0.13, 0.55), (0.76, 0.22, 0.64)], 0.009, 16)
    mouth(p, (0.44, 0, 0.42), 0.15, 0.17)
    a = Part("ArmL", (0.34, 0.50, 0.46), "Body"); arm(a, [(0.34, 0.50, 0.46), (0.50, 0.84, 0.55), (0.68, 0.74, 0.60)], [0.125, 0.150, 0.145]); p.append(a)
    q, h, m, palm = claw(p, (0.70, 0.72, 0.60), -17, 24, 0.96, 0.285, 0.20, 0.52, (5, 0.034, 0.16, 0.86, "round"), hook=0.85, slim=0.92, gape=0.42, spines=6)
    decal(q, palm, 0.29, 74, 0.17, 0.10, 1, 0.05, way=m.to_3x3() @ X)
    socket(p, [(0.34, -0.50, 0.46), (0.46, -0.80, 0.50), (0.62, -0.76, 0.52)], [0.115, 0.125, 0.115])
    leg(p, 0.46, 0.42, 0.30, 0.092, 0.60, "blade", shin="Guard")
    feet([(0.22, 0.58, 0.42, 0.42, 1.22), (0.02, 0.64, 0.42, 0.10, 1.32), (-0.18, 0.60, 0.42, -0.28, 1.26), (-0.34, 0.48, 0.42, -0.66, 1.02)])
    shorts(p, [(-0.44, 0, 0.47, 0.30, 0.10), (-0.36, 0, 0.47, 0.56, 0.185), (-0.06, 0, 0.48, 0.77, 0.215), (0.08, 0, 0.48, 0.76, 0.21), (0.10, 0, 0.48, 0.72, 0.19)])
    return p

def neon(part, skin, strokes, at, size, right, up, r=0.020, lift=0.05):
    """Writing bent out of glowing tubes and laid on a shell. strokes: polylines in a unit square; right, up: how it lies in (x, y)."""
    for line in strokes:
        k = [(at[0] + ((u - 0.5) * right[0] + (v - 0.5) * up[0]) * size, at[1] + ((u - 0.5) * right[1] + (v - 0.5) * up[1]) * size) for u, v in line]
        full = [(a[0] + (b[0] - a[0]) * i / 5, a[1] + (b[1] - a[1]) * i / 5) for a, b in zip(k, k[1:]) for i in range(5)] + [k[-1]]
        part.tube([skin.at(x, y, lift) for x, y in full], [r] * len(full), "Neon", 8, 2)
        for x, y in (k[0], k[-1]): part.ball(skin.at(x, y, lift), (r * 1.25,) * 3, "Neon", 10, 6)
        for x, y in (k[0], k[-1]): part.lathe([(-0.02, r * 0.8), (lift, r * 0.8), (lift, 0)], "Chrome", aim(skin.at(x, y, 0), skin.n), 8, 0.003)

WATER = [[(0.11, 0.97), (0.26, 0.82)], [(0.06, 0.70), (0.22, 0.555)], [(0.08, 0.05), (0.16, 0.21), (0.22, 0.39)]]
DEEP = WATER + [[(0.35, 0.79), (0.35, 0.935), (0.895, 0.935), (0.895, 0.81)], [(0.53, 0.90), (0.50, 0.75), (0.43, 0.65), (0.32, 0.585)], [(0.69, 0.90), (0.69, 0.66), (0.73, 0.645), (0.88, 0.65), (0.92, 0.74)],
                [(0.30, 0.455), (0.95, 0.455)], [(0.60, 0.61), (0.60, 0.01)], [(0.58, 0.42), (0.46, 0.26), (0.28, 0.12)], [(0.62, 0.42), (0.76, 0.26), (0.96, 0.12)]]
ABYSS = WATER + [[(0.36, 0.97), (0.36, 0.50), (0.33, 0.25), (0.25, 0.03)], [(0.90, 0.97), (0.90, 0.02)], [(0.36, 0.545), (0.90, 0.545)], [(0.36, 0.715), (0.53, 0.715)], [(0.53, 0.97), (0.53, 0.69)],
                 [(0.69, 0.97), (0.69, 0.69)], [(0.69, 0.715), (0.90, 0.715)], [(0.35, 0.36), (0.515, 0.36), (0.515, 0.04)], [(0.90, 0.36), (0.68, 0.36), (0.68, 0.04)]]      # together: the abyss, the name of the company

def lantern(part, top, r):
    """A paper lantern on a cord: ribs, light inside, a tassel below."""
    c = Vector(top) - Z * r * 1.9; part.tube([top, c + Z * r * 1.1], [0.006] * 2, "Dark", 6, 1)
    part.ball(c, (r, r, r * 1.15), "Paper", 20, 12)
    for k in range(-3, 4): z = k * 0.27; w = math.sqrt(max(0.0, 1 - z * z)) * r * 1.02; part.lathe([(-0.004, w * 0.97), (-0.004, w + 0.005), (0.004, w + 0.005), (0.004, w * 0.97)], "Dark", aim(c + Z * z * r * 1.15, Z), 20, 0.001)
    for s in (-1, 1): part.lathe([(-r * 0.12, 0), (-r * 0.12, r * 0.52), (r * 0.12, r * 0.52), (r * 0.12, 0)], "Dark", aim(c + Z * s * r * 1.12, Z), 16, r * 0.04)
    part.tube([c - Z * r * 1.2, c - Z * r * 2.0], [0.012, 0.018], "Red", 7, 2)

def giant():
    """Macrocheira, the Japanese spider crab: a small thorny body carried high on legs that never end. Head of the department, and dressed for it:
    the gilded horns of a samurai's helmet, lanterns, and the name of the company in neon on his back."""
    p = []; mid = Vector((-0.02, 0, 1.12))
    def edge(a):
        c, s = math.cos(a), math.sin(a); return 1 / math.sqrt((c / (0.78 if c > 0 else 0.76)) ** 2 + (s / (0.66 - 0.10 * max(c, 0))) ** 2)
    def dome(x, y):
        x -= mid.x; f = min(math.hypot(x, y) / edge(math.atan2(y, x)), 1.0) if x or y else 0.0
        return mid.z + 0.31 * (1 - f ** 2.6) ** 0.60
    top = Plan(dome); body = Part("Body")
    inside = Hull([(-0.74, 0, 1.08, 0.16, 0.07), (-0.58, 0, 1.08, 0.42, 0.17), (-0.14, 0, 1.09, 0.58, 0.23), (0.26, 0, 1.09, 0.54, 0.21), (0.58, 0, 1.08, 0.34, 0.14), (0.75, 0, 1.08, 0.12, 0.06)], 2.2)
    core(body, inside, 0, "Guts", 30, 44); loom(body, inside, 34, 7, (0.05, 0.95), (0, 360), 0.013)
    for i in range(4):
        for s in (-1, 1): body.ball((0.32 - i * 0.25, s * (0.49 + (0.05 if i in (1, 2) else 0)), 1.02), (0.090, 0.10, 0.085), "Alloy", 16, 10)
    under = Hull([(-0.66, 0, 1.10, 0.24, 0.09), (-0.76, 0, 1.00, 0.20, 0.08), (-0.66, 0, 0.88, 0.14, 0.05)], 2.2, X)
    for k in (0.05, 0.36, 0.67): panel(body, under, [(k, 250), (k + 0.26, 245), (k + 0.26, 295), (k, 290)], "Bone", 0, 0.018, soft=0.02)
    p.append(body); sh = Part("Shell", (-0.30, 0, 1.18), "Body")
    # A black lacquered field for the sign, and plates laced around it like the skirt of a suit of armour.
    panel(sh, top, [(0.50, 0.27), (0.50, -0.27), (-0.52, -0.29), (-0.52, 0.29)], "Dark", 0.008, 0.024, soft=0.06)
    # Written down in a column from the tail to the head: whoever he looks at can read it.
    for word, x in ((DEEP, -0.165), (ABYSS, 0.245)): neon(sh, top, word, (x, 0.0), 0.38, (0, 1), (-1, 0), 0.0125, 0.052)
    panel(sh, top, [(0.535, 0.24), (0.535, -0.24), (0.71, -0.14), (0.71, 0.14)], "Paint", 0.012, 0.030, crown=0.01, soft=0.04)
    pair(sh, top, [(0.50, 0.305), (0.015, 0.325), (0.015, 0.585), (0.26, 0.55), (0.44, 0.44)], "Paint", lift=0.014, thick=0.030, soft=0.03)
    pair(sh, top, [(-0.015, 0.325), (-0.51, 0.325), (-0.46, 0.47), (-0.26, 0.56), (-0.015, 0.59)], "Guard", lift=0.014, thick=0.030, soft=0.03)
    panel(sh, top, [(-0.55, 0.27), (-0.55, -0.27), (-0.70, -0.16), (-0.70, 0.16)], "Paint", 0.012, 0.030, soft=0.04)
    for s in (-1, 1):
        for k in range(11): x = 0.44 - k * 0.088; sh.tube([top.at(x, s * 0.272, 0.036), top.at(x - 0.02, s * 0.300, 0.058), top.at(x, s * 0.345, 0.048)], [0.011] * 3, "Red", 6, 3)
    # Thorns, the older the longer.
    rng = random.Random(4)
    for s in (-1, 1):
        for i in range(11):
            a = s * math.radians(24 + i * 14); e = edge(a) * 0.93; d = Vector((math.cos(a), math.sin(a), 0)); q = mid + d * e + Z * 0.08; sh.spike(q, q + d * (0.15 + 0.05 * (i % 2)) + Z * 0.07, 0.030, "Horn", 9)
        for x, y in ((0.32, 0.43), (0.10, 0.50), (-0.12, 0.50), (-0.34, 0.44), (0.62, 0.17)): q = top.at(x, s * y, 0.03); sh.spike(q, q + top.n * rng.uniform(0.09, 0.14), 0.026, "Horn", 9)
    # The horns of the helmet: between them the crest.
    for s in (-1, 1): fin(sh, [(0, 0.055, 0.016), (0.20, 0.085, 0.016), (0.42, 0.060, 0.012), (0.66, 0.075, 0.003)], [(0, -0.055), (0.20, -0.030), (0.42, -0.050), (0.66, 0.070)], "Gold", aim((0.70, s * 0.09, 1.26), (0.30, s * 0.44, 0.95), X), both=True, steps=8)
    m = aim((0.74, 0, 1.27), (0.95, 0, 0.42)); sh.lathe([(-0.02, 0), (-0.02, 0.085), (0.02, 0.085), (0.02, 0.060), (0.012, 0.055), (0.012, 0)], "Gold", m, 28, 0.004); sh.lathe([(0.010, 0), (0.010, 0.050), (0.020, 0.044), (0.020, 0)], "Neon", m, 22, 0.003)
    saddle(sh, -0.66, 0.11)
    for s in (-1, 1): a = top.at(-0.44, s * 0.46, 0.02); b = Vector((-0.66, s * 0.78, 1.52)); sh.tube([a, a.lerp(b, 0.6) + Z * 0.10, b], [0.016, 0.013, 0.010], "Alloy", 8, 5); lantern(sh, b, 0.105)
    p.append(sh)
    for s, tag in ((-1, "R"), (1, "L")):
        base = Vector((0.70, s * 0.17, 1.13)); e = Part("Eye" + tag, base, "Body"); tip = base + Vector((0.11, s * 0.05, 0.05)); e.tube([base, base.lerp(tip, 0.6), tip], [0.030, 0.026, 0.034], "Dark", 12, 4); optic(e, tip + Vector((0.01, 0, 0.01)), (1, s * 0.3, -0.10), 0.062); p.append(e)
    antennae(p, (0.76, 0.07, 1.06), [(0.92, 0.12, 1.10), (1.12, 0.26, 1.24), (1.20, 0.46, 1.52)], 0.010, 30)
    mouth(p, (0.70, 0, 1.03), 0.14, 0.20)
    a = Part("ArmL", (0.46, 0.40, 1.02), "Body"); arm(a, [(0.46, 0.40, 1.02), (0.72, 0.90, 1.14), (1.06, 0.76, 0.84)], [0.092, 0.098, 0.094]); p.append(a)
    q, h, m, palm = claw(p, (1.08, 0.75, 0.83), -14, 20, 1.02, 0.165, 0.110, 0.50, (8, 0.022, 0.14, 0.88, "round"), hook=0.75, slim=0.86, gape=0.45, spines=6)
    socket(p, [(0.46, -0.40, 1.02), (0.68, -0.88, 1.12), (1.02, -0.76, 0.84)], [0.092, 0.100, 0.096])
    leg(p, 1.02, 1.00, 0.42, 0.072, 0.72, "needle", spines=5, shin="Guard")
    for q in p:
        if q.name in ("Femur", "Tibia"):       # a neon band under every joint
            long = 1.02 if q.name == "Femur" else 1.00
            for x in (0.80, 0.86): q.lathe([(long * x, 0.060), (long * x, 0.074), (long * x + 0.016, 0.074), (long * x + 0.016, 0.060)], "Neon" if x > 0.83 else "Bone", None, 18, 0.004)
    feet([(0.32, 0.50, 1.02, 0.86, 1.36), (0.07, 0.55, 1.02, 0.28, 1.66), (-0.18, 0.54, 1.02, -0.42, 1.64), (-0.42, 0.44, 1.02, -1.04, 1.28)])
    shorts(p, [(-0.73, 0, 1.08, 0.22, 0.10), (-0.58, 0, 1.08, 0.44, 0.19), (-0.14, 0, 1.09, 0.60, 0.25), (0.06, 0, 1.09, 0.59, 0.24), (0.08, 0, 1.09, 0.56, 0.22)])
    return p

def head(sh, body, hull, plan, seed, loomed=22, r=0.012):
    """Dark works of the head and chest, and the plates listed in plan: (outline, material[, options])."""
    core(body, hull, -0.034, "Guts", 36, 40); loom(body, hull.shrunk(0.92), loomed, seed, (0.05, 0.92), (0, 360), r)
    for outline, mat, more in plan:
        if more.pop("single", False): panel(sh, hull, outline, mat, **more)
        else: pair(sh, hull, outline, mat, **more)

def lobster():
    """Homarus: a long barrel, a groove behind the head, a horn between the eyes, six rings and a broad fan. The cutter claw is all blade."""
    p = []; body = Part("Body"); sh = Part("Shell", (-0.40, 0, 0.55), "Body")
    hull = Hull([(-0.50, 0, 0.42, 0.235, 0.20), (-0.36, 0, 0.43, 0.285, 0.245), (-0.08, 0, 0.44, 0.300, 0.262), (0.18, 0, 0.45, 0.280, 0.245), (0.40, 0, 0.46, 0.205, 0.180), (0.58, 0, 0.475, 0.090, 0.085)], 2.15)
    plan = [
        ([(0.05, 60), (0.44, 60), (0.44, 120), (0.05, 120)], "Bone", {"single": True, "thick": 0.022}),
        ([(0.03, 55), (0.50, 55), (0.56, 34), (0.50, 4), (0.42, -14), (0.10, -14), (0.02, 14)], "Paint", {"thick": 0.026, "crown": 0.008, "soft": 0.05}),
        ([(0.47, 60), (0.47, 120), (0.53, 124), (0.74, 112), (0.78, 90), (0.74, 68), (0.53, 56)], "Paint", {"single": True, "thick": 0.028}),
        ([(0.59, 50), (0.74, 60), (0.86, 40), (0.84, 6), (0.62, -6), (0.55, 10), (0.60, 30)], "Guard", {"thick": 0.024}),
        ([(0.14, -20), (0.40, -20), (0.36, -48), (0.18, -48)], "Bone", {"thick": 0.018}),
        ([(0.52, -14), (0.78, -8), (0.74, -40), (0.52, -44)], "Limb", {"thick": 0.018}),
    ]
    head(sh, body, hull, plan, 5)
    for i in range(4):
        for s in (-1, 1): body.ball((0.22 - i * 0.17, s * 0.19, 0.30), (0.075, 0.085, 0.075), "Alloy", 14, 8)
    p.append(body)
    # Rostrum: the shield runs out into a toothed blade; the only other spines stand behind the eyes.
    fin(sh, [(0.24, 0.120, 0.026), (0.40, 0.080, 0.032), (0.58, 0.050, 0.028), (0.78, 0.028, 0.018), (0.95, 0.002, 0.003)], [(0.24, -0.120), (0.40, -0.080), (0.58, -0.050), (0.78, -0.028), (0.95, -0.002)], "Paint", move(0, 0, 0.720) @ turn("Y", 6), both=True, tip=(0.70, 1.0))
    for i in range(3):
        for s in (-1, 1): x = 0.60 + i * 0.09; sh.spike((x, s * (0.050 - i * 0.010), 0.645 + 0.004 * i), (x + 0.075, s * (0.100 - i * 0.014), 0.665), 0.015, "Chrome", 6)
    for s in (-1, 1): sh.spike((0.30, s * 0.22, 0.60), (0.42, s * 0.27, 0.655), 0.024, "Chrome", 8)
    for u, v, r in ((0.12, 38, 0.026), (0.12, 8, 0.020), (0.66, 30, 0.026), (0.46, 24, 0.018)):
        for s in (v, 180 - v): port(sh, hull, u, s, r, "Alloy", None, 0.030)
    for k in range(5):
        for s in (1, -1): v = 14 + k * 7; c = hull.at(0.28, v if s > 0 else 180 - v, 0.040); sh.box((0, 0, 0), (0.12, 0.018, 0.014), "Dark", 0.004, aim(c, X, hull.n))
    saddle(sh, -0.22, 0.15); p.append(sh)
    decal(sh, hull, 0.62, 100, 0.12, 0.10, 6, 0.04, way=Y)
    for s, tag in ((-1, "R"), (1, "L")):
        base = Vector((0.47, s * 0.115, 0.575)); e = Part("Eye" + tag, base, "Body"); tip = base + Vector((0.045, s * 0.060, 0.030)); e.tube([base, tip], [0.028, 0.032], "Dark", 12, 3); optic(e, tip, (0.75, s * 0.8, 0.25), 0.048); p.append(e)
    antennae(p, (0.58, 0.10, 0.48), [(0.78, 0.22, 0.60), (0.92, 0.56, 0.90), (0.62, 0.98, 1.08), (0.02, 1.20, 0.98), (-0.45, 1.24, 0.80)], 0.016, 60)
    mouth(p, (0.50, 0, 0.42), 0.10, 0.19)
    a = Part("ArmL", (0.36, 0.22, 0.38), "Body"); arm(a, [(0.36, 0.22, 0.38), (0.52, 0.52, 0.45), (0.76, 0.50, 0.48)], [0.090, 0.105, 0.110], ("Bone", "Guard")); p.append(a)
    q, h, m, palm = claw(p, (0.78, 0.49, 0.48), -10, 18, 1.12, 0.195, 0.115, 0.40, (11, 0.026, 0.10, 0.92, "saw"), hook=0.72, slim=0.86, gape=0.55, bone_back=False)
    decal(q, palm, 0.29, 74, 0.12, 0.07, 0, 0.04, way=m.to_3x3() @ X)
    socket(p, [(0.36, -0.22, 0.38), (0.48, -0.50, 0.44), (0.68, -0.48, 0.47)], [0.090, 0.105, 0.105])
    leg(p, 0.40, 0.42, 0.26, 0.060, 0.80, "blade", shin="Limb")
    feet([(0.20, 0.22, 0.34, 0.46, 0.94), (0.03, 0.24, 0.34, 0.10, 1.06), (-0.14, 0.24, 0.34, -0.28, 1.02), (-0.31, 0.22, 0.34, -0.66, 0.88)])
    tail(p, [(-0.46, 0, 0.44), (-0.64, 0, 0.47), (-0.82, 0, 0.46), (-0.99, 0, 0.42), (-1.14, 0, 0.34), (-1.25, 0, 0.23)], [0.290, 0.285, 0.270, 0.250, 0.225, 0.195], [0.225, 0.222, 0.208, 0.185, 0.158, 0.130],
         [("Bone", "Paint"), ("Paint", "Paint")], pleura=(46, 0.92), fan=0.38, fan_wide=1.25, swim=0.11)
    shorts(p, [(-0.48, 0, 0.42, 0.21, 0.17), (-0.40, 0, 0.42, 0.265, 0.225), (-0.12, 0, 0.43, 0.295, 0.25), (0.02, 0, 0.44, 0.295, 0.25), (0.04, 0, 0.44, 0.27, 0.225)])
    return p

def shrimp():
    """Alpheus: narrow and tall, bent in the middle, with the second ring over its neighbours and one claw that is a gun."""
    p = []; body = Part("Body"); sh = Part("Shell", (-0.36, 0, 0.66), "Body")
    hull = Hull([(-0.42, 0, 0.60, 0.150, 0.215), (-0.28, 0, 0.59, 0.180, 0.250), (-0.04, 0, 0.57, 0.188, 0.245), (0.20, 0, 0.555, 0.165, 0.205), (0.42, 0, 0.56, 0.110, 0.140), (0.64, 0, 0.575, 0.035, 0.050)], 2.1)
    plan = [
        ([(0.04, 58), (0.50, 58), (0.50, 122), (0.04, 122)], "Bone", {"single": True, "thick": 0.020}),
        ([(0.03, 53), (0.48, 53), (0.62, 30), (0.56, -8), (0.40, -34), (0.14, -34), (0.02, -4)], "Paint", {"thick": 0.024, "crown": 0.006, "soft": 0.05}),
        ([(0.53, 60), (0.53, 120), (0.76, 118), (0.97, 90), (0.76, 62)], "Paint", {"single": True, "thick": 0.022, "middle": (0.68, 90)}),
        ([(0.64, 48), (0.78, 54), (0.93, 60), (0.90, 10), (0.70, -10), (0.62, 8)], "Guard", {"thick": 0.020}),
        ([(0.60, -16), (0.84, -14), (0.76, -52), (0.58, -52)], "Limb", {"thick": 0.016}),
    ]
    head(sh, body, hull, plan, 11, 20, 0.010)
    for i in range(4):
        for s in (-1, 1): body.ball((0.24 - i * 0.15, s * 0.115, 0.40), (0.06, 0.065, 0.065), "Alloy", 14, 8)
    p.append(body)
    # The beak of a snapping shrimp is only a short point between the hoods, and its back is smooth.
    fin(sh, [(0.36, 0.058, 0.020), (0.50, 0.040, 0.018), (0.64, 0.016, 0.010), (0.72, 0.001, 0.002)], [(0.36, -0.058), (0.50, -0.040), (0.64, -0.016), (0.72, -0.001)], "Paint", move(0, 0, 0.790) @ turn("Y", 11), both=True, tip=(0.75, 1.0))
    for u, v, r in ((0.16, 30, 0.022), (0.34, -14, 0.026), (0.74, 22, 0.018)):
        for s in (v, 180 - v): port(sh, hull, u, s, r, "Alloy", "Lamp" if r > 0.024 else None, 0.028)
    saddle(sh, -0.18, 0.125); p.append(sh)
    decal(sh, hull, 0.51, 6, 0.10, 0.07, 2, 0.04, way=-X); decal(sh, hull, 0.51, 174, 0.10, 0.07, 2, 0.04)
    # The eyes of a snapping shrimp hide under hoods; big round housings behind the beak.
    for s, tag in ((-1, "R"), (1, "L")):
        base = Vector((0.40, s * 0.098, 0.615)); e = Part("Eye" + tag, base, "Body"); m = aim(base, (0.30, s, 0.22))
        e.lathe([(-0.03, 0), (-0.03, 0.088), (0.03, 0.092), (0.045, 0.074), (0.03, 0.066), (0.03, 0)], "Bone", m, 28, 0.006); optic(e, m @ Vector((0.045, 0, 0)), m.to_3x3() @ X, 0.058); p.append(e)
    antennae(p, (0.56, 0.07, 0.54), [(0.80, 0.18, 0.70), (0.94, 0.48, 1.06), (0.58, 0.84, 1.26), (-0.05, 1.04, 1.14), (-0.58, 1.10, 0.80)], 0.012, 70)
    for s, tag in ((-1, "R"), (1, "L")):     # antennal scales, the paddles beside the beak
        b = Vector((0.52, s * 0.07, 0.50)); q = Part("Mouth" + tag, b, "Body"); m = aim(b, (1, s * 0.34, 0.10))
        fin(q, [(-0.02, 0.022, 0.012), (0.12, 0.052, 0.012), (0.27, 0.036, 0.006), (0.34, 0.002, 0.001)], [(-0.02, -0.022), (0.12, -0.052), (0.27, -0.036), (0.34, -0.002)], "Guard", m, both=True, tip=(0.4, 1.0))
        for k in range(3): q.tube([b + Vector((-0.02, 0, -0.03)), b + Vector((0.05 + k * 0.03, s * 0.03, -0.12 - k * 0.02)), b + Vector((0.02 + k * 0.05, s * 0.01, -0.23 + k * 0.02))], [0.012, 0.010, 0.002], "Tint", 6, 5)
        p.append(q)
    a = Part("ArmL", (0.30, 0.15, 0.46), "Body"); arm(a, [(0.30, 0.15, 0.46), (0.40, 0.45, 0.49), (0.58, 0.48, 0.52)], [0.075, 0.105, 0.125]); p.append(a)
    # The pistol: mostly barrel. A plunger on the thumb slams into a chamber and the water boils.
    q, h, m, palm = claw(p, (0.60, 0.48, 0.52), -14, 34, 1.06, 0.225, 0.205, 0.64, (3, 0.018, 0.30, 0.80, "round"), hook=0.75, slim=1.0, gape=0.55)
    for x in (0.20, 0.52): q.lathe([(-0.022, 0.215), (-0.022, 0.250), (0.022, 0.250), (0.022, 0.215)], "Alloy", m @ move(x, 0, 0) @ Matrix.Diagonal((1, 1.0, 0.90, 1)), 40, 0.008)
    q.lathe([(0, 0), (0, 0.082), (0.06, 0.090), (0.06, 0.066), (0.02, 0.060), (0.02, 0)], "Alloy", m @ move(0.70, -0.02, 0), 26, 0.006); q.lathe([(0.022, 0), (0.022, 0.056), (0.040, 0.050), (0.040, 0)], "Lamp", m @ move(0.70, -0.02, 0), 22, 0.004)
    h.lathe([(0, 0), (0, 0.044), (0.10, 0.040), (0.10, 0)], "Chrome", m @ move(0.80, -0.17, 0) @ turn("Z", 150), 18, 0.006)
    for k in range(4): q.box((0, 0, 0), (0.07, 0.016, 0.018), "Dark", 0.004, m @ move(0.40, -0.10 + k * 0.034, 0.222))
    decal(q, palm, 0.29, 74, 0.13, 0.08, 7, 0.05, way=m.to_3x3() @ X)
    socket(p, [(0.30, -0.15, 0.46), (0.38, -0.42, 0.48), (0.56, -0.42, 0.52)], [0.070, 0.090, 0.095])
    leg(p, 0.40, 0.46, 0.24, 0.042, 0.80, "needle", shin="Limb")
    feet([(0.18, 0.13, 0.44, 0.40, 0.82), (0.02, 0.14, 0.44, 0.06, 0.94), (-0.14, 0.14, 0.44, -0.28, 0.88)])
    tail(p, [(-0.36, 0, 0.62), (-0.50, 0, 0.80), (-0.71, 0, 0.89), (-0.92, 0, 0.79), (-1.02, 0, 0.58), (-0.97, 0, 0.36)], [0.170, 0.190, 0.178, 0.155, 0.128, 0.105], [0.225, 0.250, 0.235, 0.200, 0.160, 0.125],
         [("Paint", "Paint"), ("Bone", "Paint"), ("Paint", "Paint")], pleura=(52, 0.86), fan=0.38, fan_wide=2.0, fan_tip=(0.25, 0.95), swim=0.25, turrets=True)
    shorts(p, [(-0.40, 0, 0.60, 0.145, 0.20), (-0.30, 0, 0.59, 0.172, 0.235), (-0.06, 0, 0.57, 0.182, 0.235), (0.04, 0, 0.565, 0.178, 0.225), (0.06, 0, 0.565, 0.16, 0.20)])
    return p

def hermit():
    """Pagurus: a soft animal in somebody else's house. Two pairs of legs walk, two small ones hold the shell: a pressure hull wound like a whelk."""
    p = []; body = Part("Body")
    hull = Hull([(-0.30, 0, 0.44, 0.16, 0.13), (-0.10, 0, 0.42, 0.215, 0.165), (0.14, 0, 0.43, 0.225, 0.170), (0.34, 0, 0.45, 0.180, 0.140), (0.50, 0, 0.46, 0.090, 0.075)], 2.3)
    core(body, hull, -0.02, "Guts", 26, 32); loom(body, hull, 20, 4, (0.05, 0.95), (0, 360), 0.013)
    panel(body, hull, [(0.50, 56), (0.80, 58), (0.94, 74), (0.94, 106), (0.80, 122), (0.50, 124)], "Bone", 0, 0.024); pair(body, hull, [(0.48, 50), (0.78, 52), (0.92, 60), (0.90, 16), (0.70, -10), (0.46, -6)], "Guard", lift=0, thick=0.024)
    panel(body, hull, [(0.14, 60), (0.46, 58), (0.46, 122), (0.14, 120)], "Guard", 0, 0.020); pair(body, hull, [(0.14, 54), (0.43, 52), (0.42, 2), (0.16, 4)], "Bone", lift=0, thick=0.018)
    for i in range(2):
        for s in (-1, 1): body.ball((0.20 - i * 0.20, s * 0.20, 0.36), (0.095, 0.10, 0.09), "Alloy", 14, 8)
    for s in (-1, 1):       # the small rear legs that hold the house
        cable(body, [(-0.10, s * 0.18, 0.42), (-0.12, s * 0.36, 0.52), (-0.04, s * 0.44, 0.66)], 0.026, "Limb"); body.spike((-0.04, s * 0.44, 0.66), (-0.12, s * 0.40, 0.76), 0.026, "Chrome", 7)
    p.append(body)
    # The whorl: a tube along a tightening spiral, its point up and to the right behind.
    sh = Part("Shell", (-0.60, 0, 0.50), "Body"); axis = Vector((-0.50, -0.78, 0.38)).normalized(); e2 = (X - axis * X.dot(axis)).normalized(); e1 = e2.cross(axis); hub = Vector((-0.26, 0.12, 0.70)); turns = 2.9
    def spiral(u):
        a = u * turns * math.tau; k = math.exp(-0.185 * a * 0.62); R = 0.325 * k; return a, k, R
    def place(u):
        a, k, R = spiral(u); return hub + (e1 * math.cos(a) + e2 * -math.sin(a)) * R * 0.86 + axis * (0.62 * (1 - k) - 0.02)
    sections = [(*place(i / 60), 0.340 * spiral(i / 60)[1], 0.305 * spiral(i / 60)[1]) for i in range(61)]
    house = Hull(sections, 2.05, up=lambda u: Vector(track(sections, u)[:3]) - (hub + axis * (0.62 * (1 - spiral(u)[1]) - 0.02)))
    core(sh, house, -0.030, "Guts", 150, 34)
    # Plates of the hull: long ones outside, a ribbed band along the shoulder.
    step = 0.076; count = 11
    for i in range(count):
        u0, u1 = 0.012 + i * step, 0.012 + (i + 1) * step - 0.010 * (1 - i * 0.05); k = spiral(u0)[1]; t = 0.030 * (0.4 + 0.6 * k)
        paint = "Paint" if i in (0, 1, 3, 4, 7, 8) else "Bone"
        panel(sh, house, [(u0, 58), (u1, 58), (u1, 136), (u0, 136)], paint, 0, t, crown=0.006 * k, soft=0.05 * k, step=0.055 * max(k, 0.35))
        panel(sh, house, [(u0, -28), (u1, -28), (u1, 52), (u0, 52)], "Paint" if i % 3 != 0 else "Guard", 0, t * 0.9, soft=0.05 * k, step=0.055 * max(k, 0.35))
        if i < 7: panel(sh, house, [(u0, 142), (u1, 142), (u1, 206), (u0, 206)], "Paint", 0, t * 0.9, soft=0.05 * k, step=0.055 * max(k, 0.35))
        if i < 5: panel(sh, house, [(u0, 212), (u1, 212), (u1, 326), (u0, 326)], "Limb", 0, t * 0.7, soft=0.05 * k, step=0.07 * k)
        if i < 7:            # vents across the shoulder
            for j in range(4):
                u = u0 + (u1 - u0) * (0.24 + 0.17 * j); a, b = house.at(u, 74, t + 0.004), house.at(u, 118, t + 0.004); mid_ = house.at(u, 96, t + 0.004); n = Vector(house.n)
                if paint == "Paint" and i != 0: sh.box((0, 0, 0), ((a - b).length, 0.020 * k, 0.022 * k), "Dark", 0.005 * k, aim(mid_, b - a, n))
    # The lip around the opening, bolted on.
    lip = [house.at(0.0, v, 0.010) for v in range(0, 361, 10)]; sh.sweep([(*q, 0.032, 0.036) for q in lip], "Bone", 10, 1)
    for v in range(0, 360, 45): c = house.at(0.0, v, 0.046); sh.bolt(c, house.n, 0.020, "Chrome", 0.3)
    end = Vector(sections[-1][:3]); sh.spike(end - axis * 0.02, end + axis * 0.14, 0.060, "Chrome", 14)
    saddle(sh, -0.40, 0.135, "top"); p.append(sh)
    decal(sh, house, 0.05, 20, 0.16, 0.12, 12, 0.05); decal(sh, house, 0.125, 20, 0.16, 0.16, 6, 0.05)
    for s, tag in ((-1, "R"), (1, "L")):     # long stalks
        base = Vector((0.36, s * 0.085, 0.57)); e = Part("Eye" + tag, base, "Body"); tip = base + Vector((0.12, s * 0.060, 0.21))
        e.tube([base, base.lerp(tip, 0.5), tip], [0.030, 0.022, 0.030], "Limb", 12, 5); e.lathe([(-0.02, 0.026), (-0.02, 0.036), (0.02, 0.036), (0.02, 0.026)], "Bone", aim(base.lerp(tip, 0.5), tip - base), 14, 0.004); optic(e, tip, (1, s * 0.22, 0.05), 0.058); p.append(e)
    antennae(p, (0.48, 0.09, 0.48), [(0.70, 0.24, 0.62), (0.88, 0.50, 0.84), (0.94, 0.80, 0.90)], 0.012, 36)
    mouth(p, (0.46, 0, 0.40), 0.11, 0.18)
    a = Part("ArmL", (0.28, 0.24, 0.42), "Body"); arm(a, [(0.28, 0.24, 0.42), (0.42, 0.56, 0.48), (0.62, 0.54, 0.50)], [0.105, 0.130, 0.130]); p.append(a)
    q, h, m, palm = claw(p, (0.64, 0.53, 0.50), -14, 26, 0.80, 0.265, 0.185, 0.56, (4, 0.030, 0.18, 0.84, "round"), hook=0.9, slim=1.0, gape=0.40, spines=4)
    decal(q, palm, 0.29, 74, 0.13, 0.09, 13, 0.05, way=m.to_3x3() @ X)
    socket(p, [(0.28, -0.24, 0.42), (0.38, -0.54, 0.46), (0.56, -0.54, 0.49)], [0.095, 0.110, 0.105])
    leg(p, 0.46, 0.46, 0.34, 0.082, 0.80, "hook", spines=3, shin="Guard")
    feet([(0.20, 0.24, 0.38, 0.52, 1.04), (0.00, 0.25, 0.38, -0.16, 1.16)])
    # Without the house there is only a soft curled tail left.
    b = Part("Shorts", (0, 0, 0), "Body")
    b.sweep([(-0.02, 0, 0.44, 0.24, 0.20), (-0.18, 0, 0.47, 0.265, 0.24), (-0.38, 0, 0.52, 0.24, 0.23), (-0.44, 0, 0.54, 0.20, 0.19)], "Cloth", 36, 6, power=2.2, rough=0.012, scale=7)
    b.sweep([(-0.42, 0, 0.53, 0.20, 0.19), (-0.60, 0.06, 0.60, 0.16, 0.15), (-0.70, 0.18, 0.70, 0.11, 0.10), (-0.64, 0.30, 0.78, 0.07, 0.06), (-0.54, 0.32, 0.78, 0.03, 0.03)], "Flesh", 24, 6, rough=0.01); p.append(b)
    return p

def boxer():
    """Odontodactylus: a short shield, bare rings behind it, a flat tail that widens to the end, eyes on turrets. It holds its club up like a boxer."""
    p = []; body = Part("Body"); sh = Part("Shell", (-0.10, 0, 0.62), "Body")
    trunk = Hull([(-0.44, 0, 0.42, 0.200, 0.130), (-0.22, 0, 0.45, 0.195, 0.140), (0.00, 0, 0.53, 0.180, 0.145), (0.16, 0, 0.67, 0.165, 0.140), (0.28, 0, 0.83, 0.135, 0.120), (0.38, 0, 0.97, 0.070, 0.070)], 2.3)
    core(body, trunk, -0.022, "Guts", 40, 34); loom(body, trunk, 26, 9, (0.05, 0.92), (0, 360), 0.011)
    # Three free rings of the chest, never covered by the shield.
    for i, u in enumerate((0.02, 0.15, 0.28)):
        w = 0.115; panel(body, trunk, [(u, 62), (u + w, 60), (u + w + 0.015, 90), (u + w, 120), (u, 118), (u + 0.015, 90)], "Bone" if i == 1 else "Guard", 0.006, 0.020); pair(body, trunk, [(u, 56), (u + w, 54), (u + w, 4), (u + w * 0.5, -16), (u, 4)], "Guard" if i == 1 else "Bone", lift=0.004, thick=0.020)
    for i in range(3):
        for s in (-1, 1): body.ball((-0.02 - i * 0.16, s * 0.13, 0.37), (0.062, 0.07, 0.065), "Alloy", 14, 8)
    p.append(body)
    plan = [
        ([(0.43, 58), (0.72, 54), (0.72, 126), (0.43, 122)], "Paint", {"single": True, "thick": 0.028, "lift": 0.012}),
        ([(0.42, 52), (0.72, 48), (0.78, 20), (0.66, -14), (0.48, -30), (0.40, 6)], "Paint", {"thick": 0.028, "lift": 0.012, "crown": 0.008}),
        ([(0.75, 56), (0.92, 64), (0.96, 90), (0.92, 116), (0.75, 124)], "Bone", {"single": True, "thick": 0.022, "lift": 0.006}),
        ([(0.76, 48), (0.90, 54), (0.88, 8), (0.80, -4)], "Guard", {"thick": 0.020, "lift": 0.004}),
    ]
    for outline, mat, more in plan:
        if more.pop("single", False): panel(sh, trunk, outline, mat, **more)
        else: pair(sh, trunk, outline, mat, **more)
    for s in (-1, 1):       # wings of the shield
        fin(sh, [(0, 0.05, 0.016), (0.14, 0.12, 0.014), (0.30, 0.10, 0.008), (0.40, 0.02, 0.002)], [(0, -0.07), (0.14, -0.08), (0.30, -0.03), (0.395, 0.01)], "Guard", aim((0.06, s * 0.15, 0.72), (-0.55, s * 0.80, 0.34), (0.5, 0, 0.8)), tip=(0.35, 1.0))
        port(sh, trunk, 0.58, 28 if s > 0 else 152, 0.030, "Alloy", "Lamp", 0.046)
    saddle_at = -0.23; plate = Part("x"); sh.box((saddle_at, 0, 0.598), (0.30, 0.20, 0.03), "Limb", 0.01); saddle(sh, saddle_at, 0.135); p.append(sh)
    decal(sh, trunk, 0.52, 40, 0.10, 0.10, 15, 0.05)
    # The best eyes in the sea: two half-domes with a bright band between them, on turrets that turn on their own.
    for s, tag in ((-1, "R"), (1, "L")):
        base = Vector((0.34, s * 0.085, 0.96)); e = Part("Eye" + tag, base, "Body"); tip = base + Vector((0.075, s * 0.085, 0.10)); m = aim(tip, (1, s * 0.35, 0.10)) @ turn("X", s * 28)
        e.tube([base, tip], [0.034, 0.042], "Dark", 12, 3); e.lathe([(-0.01, 0.036), (-0.01, 0.050), (0.02, 0.050), (0.02, 0.036)], "Bone", aim(base.lerp(tip, 0.5), tip - base), 16, 0.004)
        for k in (-1, 1): e.ball((0.02, 0, k * 0.044), (0.088, 0.078, 0.058), "Lens", 24, 14, m=m)
        e.lathe([(-0.012, 0.070), (-0.012, 0.094), (0.012, 0.094), (0.012, 0.070)], "Lamp", m @ move(0.02, 0, 0) @ turn("Y", 90) @ Matrix.Diagonal((1, 0.90, 1, 1)), 32, 0.003)
        e.box((-0.062, 0, 0), (0.05, 0.12, 0.16), "Bone", 0.016, m); p.append(e)
    antennae(p, (0.42, 0.05, 0.92), [(0.62, 0.16, 1.08), (0.70, 0.42, 1.30), (0.46, 0.64, 1.38)], 0.011, 44)
    for s, tag in ((-1, "R"), (1, "L")):     # broad paddles beside the head, as bright as the tail
        b = Vector((0.36, s * 0.08, 0.86)); q = Part("Mouth" + tag, b, "Body"); m = aim(b, (0.62, s * 0.80, 0.12), (-0.3, 0, 1))
        fin(q, [(-0.02, 0.026, 0.014), (0.13, 0.076, 0.014), (0.28, 0.070, 0.008), (0.36, 0.006, 0.001)], [(-0.02, -0.026), (0.13, -0.066), (0.28, -0.060), (0.36, -0.006)], "Guard", m, both=True, tip=(0.30, 0.95)); p.append(q)
    # The striking arm: a merus with a spring in it, the forearm folded up, and a club at its end.
    a = Part("ArmL", (0.20, 0.17, 0.62), "Body"); arm(a, [(0.20, 0.17, 0.62), (0.18, 0.46, 0.50), (0.40, 0.50, 0.56)], [0.085, 0.105, 0.105]); p.append(a)
    w = Vector((0.42, 0.50, 0.56)); m = aim(w, (1, -0.06, 0.16)); q = Part("ClawL", w, "ArmL")
    merus = Hull([(-0.02, 0, 0, 0.060, 0.062), (0.08, 0, 0, 0.120, 0.128), (0.24, 0, 0, 0.130, 0.138), (0.40, 0, 0, 0.082, 0.090)], 2.3, m=m); core(q, merus, -0.012, "Guts", 16, 22)
    panel(q, merus, [(0.14, 40), (0.88, 40), (0.94, 90), (0.88, 140), (0.14, 140)], "Bone", 0, 0.022, soft=0.04); pair(q, merus, [(0.14, 34), (0.86, 34), (0.90, 0), (0.80, -40), (0.18, -40)], "Guard", lift=0, thick=0.022, soft=0.04)
    for i in range(4): q.lathe([(-0.010, 0.030), (0.0, 0.040), (0.010, 0.030)], "Chrome", aim(m @ Vector((0.10 + i * 0.06, 0, 0.158)), m.to_3x3() @ X), 16, 0.002)       # the saddle spring
    elbow = m @ Vector((0.42, 0, 0.01)); h = Part("ThumbL", elbow, "ClawL"); joint(h, elbow, Y, 0.078, 0.120, True)
    f = aim(elbow, (-0.16, 0.06, 1), (-1, 0, 0)); fore = Hull([(0.02, 0, 0, 0.050, 0.055), (0.12, 0, 0, 0.088, 0.086), (0.32, 0, 0, 0.080, 0.080), (0.42, 0, 0, 0.056, 0.060)], 2.3, m=f); core(h, fore, -0.010, "Guts", 14, 20)
    for v in (0, 90, 180, 270): panel(h, fore, [(0.12, v - 38), (0.88, v - 36), (0.88, v + 36), (0.12, v + 38)], "Bone" if v % 180 else "Guard", 0, 0.018, soft=0.03)
    club = f @ move(0.52, 0, 0); h.lathe([(-0.13, 0), (-0.13, 0.075), (-0.10, 0.130), (-0.03, 0.160), (0.06, 0.158), (0.13, 0.118), (0.17, 0.05), (0.17, 0)], "Paint", club, 36, 0.016)
    h.lathe([(-0.06, 0.150), (-0.06, 0.176), (-0.01, 0.180), (-0.01, 0.155)], "Alloy", club, 36, 0.005)
    # The face of the club: an anvil that glows from the last punch. It faces the enemy once the arm is out.
    anvil = club @ move(0.0, 0, 0) @ turn("Y", 0); h.lathe([(0.13, 0.0), (0.13, 0.085), (0.19, 0.075), (0.19, 0.045), (0.18, 0.040), (0.18, 0)], "Chrome", anvil, 28, 0.006); h.lathe([(0.176, 0), (0.176, 0.036), (0.188, 0.030), (0.188, 0)], "Lamp", anvil, 20, 0.003)
    for k in range(6): h.box((0.03, 0, 0.160), (0.12, 0.030, 0.022), "Dark", 0.006, club @ turn("X", 60 * k + 30))
    cable(h, [elbow + Vector((-0.02, 0.08, 0.02)), f @ Vector((0.18, 0.13, 0.02)), f @ Vector((0.38, 0.13, 0.0))], 0.012, "Wire"); p += [q, h]
    socket(p, [(0.20, -0.17, 0.62), (0.18, -0.44, 0.50), (0.40, -0.48, 0.54)], [0.080, 0.100, 0.105])
    leg(p, 0.38, 0.42, 0.24, 0.044, 0.80, "needle", shin="Limb")
    feet([(0.04, 0.15, 0.42, 0.34, 0.80), (-0.10, 0.17, 0.40, 0.0, 0.94), (-0.26, 0.17, 0.38, -0.36, 0.88)])
    tail(p, [(-0.42, 0, 0.42), (-0.60, 0, 0.42), (-0.78, 0, 0.41), (-0.96, 0, 0.385), (-1.13, 0, 0.35), (-1.28, 0, 0.30)], [0.225, 0.265, 0.300, 0.325, 0.330, 0.300], [0.130, 0.135, 0.135, 0.130, 0.120, 0.105],
         [("Paint", "Guard"), ("Bone", "Paint")], pleura=(30, 0.95), fan=0.42, fan_wide=1.15, fan_tip=(0.30, 0.95), swim=0.10, broad=2.6)
    for one in p:            # spines on the last ring, as on the real telson
        if one.name == "Tail4":
            for s in (-2, -1, 1, 2): one.spike((-1.22, s * 0.095, 0.40), (-1.38, s * 0.115, 0.41), 0.020, "Chrome", 7)
    shorts(p, [(-0.46, 0, 0.42, 0.19, 0.125), (-0.36, 0, 0.43, 0.205, 0.145), (-0.12, 0, 0.48, 0.195, 0.155), (0.0, 0, 0.53, 0.19, 0.155), (0.03, 0, 0.55, 0.17, 0.135)])
    return p

def speaker(part, m, r, deep=0.35):
    """A loudspeaker let into a plate: a pale rim with bolts, a dark cone and a glowing dome. m looks out along X."""
    part.lathe([(-r * 0.25, 0), (-r * 0.25, r * 1.16), (r * 0.10, r * 1.16), (r * 0.16, r * 1.06), (r * 0.10, r * 0.96), (r * 0.02, r * 0.94)], "Bone", m, 40, r * 0.03)
    part.lathe([(r * 0.02, r * 0.97), (r * 0.12, r * 0.90), (r * 0.12, r * 0.82), (r * 0.02, r * 0.76)], "Rubber", m, 40, r * 0.02)
    part.lathe([(r * 0.02, r * 0.78), (-r * deep * 0.5, r * 0.30), (-r * deep * 0.5, 0)], "Rubber", m, 40, r * 0.01)
    part.lathe([(-r * deep * 0.5, r * 0.32), (-r * deep * 0.1, r * 0.26), (r * 0.02, r * 0.14), (r * 0.04, 0)], "Lamp", m, 28, r * 0.01)
    for k in range(6):
        d = turn("X", 60 * k + 30); part.bolt(m @ d @ Vector((r * 0.13, 0, r * 1.06)), m.to_3x3() @ X, r * 0.075, "Chrome")

def fiddler():
    """Uca, the fiddler crab: a small square body, eyes on masts, and one claw bigger than all the rest of him. This one is a loudspeaker."""
    p = []; mid = Vector((0.0, 0, 0.52))
    # A square seen from above, broad at the front and narrow behind.
    def edge(a):
        c, s = math.cos(a), math.sin(a); wide = 0.50 + 0.10 * c; return 1 / ((abs(c) / 0.40) ** 4 + (abs(s) / wide) ** 4) ** 0.25
    def dome(x, y):
        x -= mid.x; f = min(math.hypot(x, y) / edge(math.atan2(y, x)), 1.0) if x or y else 0.0
        return mid.z + 0.23 * (1 - f ** 3.0) ** 0.60
    top = Plan(dome); body = Part("Body")
    inside = Hull([(-0.36, 0, 0.47, 0.24, 0.08), (-0.26, 0, 0.47, 0.38, 0.17), (0.0, 0, 0.48, 0.46, 0.20), (0.24, 0, 0.49, 0.50, 0.18), (0.36, 0, 0.49, 0.40, 0.12), (0.41, 0, 0.49, 0.22, 0.06)], 2.8)
    core(body, inside, 0, "Guts", 30, 44); loom(body, inside, 28, 11, (0.05, 0.95), (0, 360), 0.013)
    for i in range(4):
        for s in (-1, 1): body.ball((0.20 - i * 0.15, s * 0.39, 0.40), (0.075, 0.09, 0.075), "Alloy", 16, 10)
    under = Hull([(-0.33, 0, 0.50, 0.20, 0.09), (-0.41, 0, 0.42, 0.17, 0.08), (-0.35, 0, 0.32, 0.12, 0.05)], 2.2, X)
    for k in (0.05, 0.36, 0.67): panel(body, under, [(k, 250), (k + 0.26, 245), (k + 0.26, 295), (k, 290)], "Bone", 0, 0.016, soft=0.02)
    p.append(body); sh = Part("Shell", (-0.22, 0, 0.60), "Body")
    # The tails of an evening coat: dark down the middle, lacquer to the sides, a pale collar in front.
    panel(sh, top, [(0.36, 0.20), (0.36, -0.20), (0.22, -0.18), (0.22, 0.18)], "Bone", 0.014, 0.026, soft=0.03)
    pair(sh, top, [(0.36, 0.23), (0.35, 0.50), (0.24, 0.545), (0.21, 0.21)], "Guard", lift=0.014, thick=0.028, crown=0.006, soft=0.03, middle=(0.29, 0.36))
    pair(sh, top, [(0.18, 0.02), (0.18, 0.53), (-0.04, 0.50), (-0.20, 0.42), (-0.24, 0.02)], "Paint", lift=0.012, thick=0.032, crown=0.010, soft=0.05, middle=(0.0, 0.26))
    pair(sh, top, [(-0.265, 0.03), (-0.225, 0.42), (-0.34, 0.34), (-0.375, 0.05)], "Bone", lift=0.008, thick=0.024, soft=0.03)
    for s in (-1, 1):
        fin(sh, [(-0.04, 0.05, 0.030), (0.10, 0.045, 0.024), (0.19, 0.004, 0.004)], [(-0.04, -0.05), (0.10, -0.025), (0.19, -0.004)], "Guard", aim((0.31, s * 0.50, 0.57), (0.75, s * 0.65, 0.20)), both=True, steps=5, sides=12, tip=(0.45, 1.1))
        for k in range(3): c = top.at(0.10 - 0.085 * k, s * 0.46, 0.046); sh.box((0, 0, 0), (0.05, 0.075, 0.018), "Dark", 0.005, aim(c, X, top.n))
    # Studs like shirt buttons.
    for x in (0.325, 0.255): sh.lathe([(-0.01, 0.026), (0.02, 0.024), (0.026, 0)], "Lamp", aim(top.at(x, 0, 0.034), top.n), 18, 0.003)
    saddle(sh, -0.05, 0.135); p.append(sh); decal(sh, top, 0.30, 0.36, 0.12, 0.10, 15, 0.05, way=Y)
    # Eyes on masts, higher than anything else on him.
    for s, tag in ((-1, "R"), (1, "L")):
        base = Vector((0.36, s * 0.13, 0.60)); e = Part("Eye" + tag, base, "Body"); tip = base + Vector((0.06, s * 0.05, 0.40))
        e.tube([base - Z * 0.03, base.lerp(tip, 0.5), tip], [0.034, 0.026, 0.030], "Dark", 14, 6)
        for k in (0.22, 0.50, 0.78): e.lathe([(-0.018, 0.026), (-0.018, 0.044), (0.018, 0.044), (0.018, 0.026)], "Bone" if k != 0.5 else "Alloy", aim(base.lerp(tip, k), tip - base), 18, 0.004)
        optic(e, tip + Vector((0.0, 0, 0.03)), (1, s * 0.2, 0.0), 0.078); p.append(e)
    antennae(p, (0.40, 0.05, 0.52), [(0.50, 0.08, 0.56), (0.60, 0.14, 0.64)], 0.008, 14)
    mouth(p, (0.37, 0, 0.45), 0.15, 0.17)
    # The claw: a line of speakers along the palm, the biggest one first.
    a = Part("ArmL", (0.24, 0.40, 0.47), "Body"); arm(a, [(0.24, 0.40, 0.47), (0.26, 0.72, 0.60), (0.44, 0.76, 0.68)], [0.110, 0.140, 0.150]); p.append(a)
    q, h, m, palm = claw(p, (0.46, 0.76, 0.69), -24, 38, 1.42, 0.36, 0.20, 0.52, (6, 0.038, 0.16, 0.86, "round"), hook=0.80, slim=0.84, gape=0.55)
    for u, v, r in ((0.36, 90, 0.185), (0.72, 72, 0.105), (0.72, 112, 0.085)):
        at = palm.at(u, v, 0.045); speaker(q, aim(at, palm.n), r)
    socket(p, [(0.24, -0.40, 0.46), (0.32, -0.62, 0.48), (0.46, -0.60, 0.48)], [0.070, 0.080, 0.085])
    leg(p, 0.36, 0.36, 0.26, 0.066, 0.62, "blade", shin="Guard")
    feet([(0.18, 0.41, 0.41, 0.36, 0.98), (0.03, 0.43, 0.41, 0.08, 1.08), (-0.12, 0.41, 0.41, -0.24, 1.04), (-0.26, 0.36, 0.41, -0.56, 0.84)])
    shorts(p, [(-0.37, 0, 0.47, 0.26, 0.10), (-0.28, 0, 0.47, 0.41, 0.19), (0.0, 0, 0.48, 0.49, 0.225), (0.08, 0, 0.48, 0.50, 0.22), (0.10, 0, 0.48, 0.47, 0.20)])
    return p

def crayfish():
    """Astacus as a tow truck: short, broad, and behind it a tail as strong as a crane, held high, with the fan for a shovel. It works backwards.
    A freshwater animal, hence the diving gear."""
    p = []; body = Part("Body"); sh = Part("Shell", (-0.32, 0, 0.56), "Body")
    hull = Hull([(-0.42, 0, 0.45, 0.250, 0.205), (-0.30, 0, 0.46, 0.325, 0.255), (-0.04, 0, 0.46, 0.355, 0.265), (0.20, 0, 0.46, 0.315, 0.240), (0.38, 0, 0.465, 0.220, 0.180), (0.52, 0, 0.47, 0.100, 0.090)], 2.5)
    plan = [
        ([(0.05, 62), (0.46, 62), (0.46, 118), (0.05, 118)], "Bone", {"single": True, "thick": 0.024}),
        ([(0.03, 56), (0.48, 56), (0.53, 32), (0.48, 2), (0.40, -16), (0.10, -16), (0.02, 14)], "Paint", {"thick": 0.030, "crown": 0.010, "soft": 0.05}),
        ([(0.51, 58), (0.51, 122), (0.76, 114), (0.80, 90), (0.76, 66)], "Paint", {"single": True, "thick": 0.030}),
        ([(0.56, 48), (0.76, 56), (0.88, 38), (0.84, 4), (0.60, -8), (0.53, 12)], "Guard", {"thick": 0.026}),
        ([(0.14, -22), (0.42, -22), (0.38, -50), (0.18, -50)], "Limb", {"thick": 0.020}),
    ]
    head(sh, body, hull, plan, 13)
    for i in range(4):
        for s in (-1, 1): body.ball((0.18 - i * 0.16, s * 0.23, 0.31), (0.085, 0.095, 0.085), "Alloy", 14, 8)
    p.append(body)
    # The rostrum is no horn: the head shield itself runs out into it, low between the eyes.
    fin(sh, [(0.18, 0.165, 0.030), (0.32, 0.130, 0.032), (0.45, 0.068, 0.028), (0.60, 0.034, 0.020), (0.74, 0.002, 0.003)], [(0.18, -0.165), (0.32, -0.130), (0.45, -0.068), (0.60, -0.034), (0.74, -0.002)], "Paint", move(0, 0, 0.790) @ turn("Y", 14), both=True, tip=(0.70, 1.0))
    for u, v, r in ((0.12, 30, 0.028), (0.66, 26, 0.024)):
        for s in (v, 180 - v): port(sh, hull, u, s, r, "Alloy", None, 0.034)
    # The two rams that lift the tail.
    for s in (-1, 1):
        a, b = Vector((-0.10, s * 0.300, 0.600)), Vector((-0.44, s * 0.255, 0.655)); sh.tube([a, a.lerp(b, 0.6)], [0.042] * 2, "Alloy", 14, 2); sh.tube([a.lerp(b, 0.5), b], [0.024] * 2, "Chrome", 12, 2)
        for e in (a, b): sh.ball(e, (0.050,) * 3, "Alloy", 14, 8)
    # It belongs into fresh water, so it brings its own: a tank across the back, two hoses and a mask.
    m = move(-0.335, 0, 0.815) @ turn("Z", 90)
    sh.lathe([(-0.150, 0), (-0.150, 0.074), (0.150, 0.074), (0.150, 0)], "Lamp", m, 30, 0.008)
    for s in (-1, 1):
        sh.lathe([(s * 0.135, 0), (s * 0.135, 0.090), (s * 0.185, 0.086), (s * 0.225, 0.050), (s * 0.245, 0.028), (s * 0.245, 0)], "Chrome", m, 30, 0.010)
        sh.lathe([(s * 0.050, 0.070), (s * 0.050, 0.088), (s * 0.075, 0.088), (s * 0.075, 0.070)], "Dark", m, 30, 0.004)
        sh.box((-0.335, s * 0.10, 0.735), (0.09, 0.035, 0.07), "Alloy", 0.008)
        cable(sh, [(-0.335, s * 0.235, 0.815), (-0.24, s * 0.315, 0.790), (0.00, s * 0.335, 0.690), (0.24, s * 0.325, 0.540), (0.43, s * 0.220, 0.440), (0.545, s * 0.085, 0.420)], 0.022, "Rubber", 10, 8)
        sh.lathe([(-0.02, 0), (-0.02, 0.040), (0.035, 0.044), (0.045, 0.034), (0.045, 0)], "Alloy", aim((0.560, s * 0.085, 0.405), (0.8, s * 0.6, -0.15)), 20, 0.005)
    m = aim((0.500, 0, 0.425), (1, 0, -0.12))
    sh.lathe([(-0.03, 0), (-0.03, 0.118), (0.02, 0.122), (0.075, 0.092), (0.105, 0.050), (0.105, 0)], "Rubber", m, 30, 0.012); sh.lathe([(0.095, 0), (0.095, 0.040), (0.118, 0.036), (0.118, 0)], "Lamp", m, 22, 0.004)
    saddle(sh, -0.05, 0.145); p.append(sh); decal(sh, hull, 0.62, 100, 0.12, 0.10, 6, 0.04, way=Y)
    for s, tag in ((-1, "R"), (1, "L")):
        base = Vector((0.40, s * 0.135, 0.575)); e = Part("Eye" + tag, base, "Body"); tip = base + Vector((0.050, s * 0.060, 0.050)); e.tube([base, tip], [0.032, 0.036], "Dark", 12, 3); optic(e, tip, (0.80, s * 0.6, 0.20), 0.058); p.append(e)
    antennae(p, (0.50, 0.10, 0.48), [(0.66, 0.22, 0.62), (0.70, 0.50, 0.88), (0.42, 0.78, 1.02), (0.05, 0.92, 0.98)], 0.014, 44)
    mouth(p, (0.45, 0, 0.42), 0.12, 0.19)
    a = Part("ArmL", (0.30, 0.26, 0.40), "Body"); arm(a, [(0.30, 0.26, 0.40), (0.40, 0.56, 0.46), (0.58, 0.55, 0.48)], [0.095, 0.115, 0.115], ("Bone", "Guard")); p.append(a)
    q, h, m, palm = claw(p, (0.60, 0.54, 0.48), -12, 24, 0.80, 0.215, 0.150, 0.50, (6, 0.026, 0.14, 0.88, "round"), hook=0.85, slim=0.88, gape=0.45, spines=3)
    socket(p, [(0.30, -0.26, 0.40), (0.38, -0.54, 0.45), (0.54, -0.52, 0.47)], [0.090, 0.105, 0.105])
    leg(p, 0.40, 0.40, 0.26, 0.070, 0.72, "blade", shin="Guard")
    feet([(0.18, 0.27, 0.36, 0.42, 0.94), (0.02, 0.30, 0.36, 0.08, 1.04), (-0.14, 0.29, 0.36, -0.28, 1.00), (-0.30, 0.25, 0.36, -0.60, 0.84)])
    # The crane: up at once, so that the fan stands behind the back like a raised shovel.
    tail(p, [(-0.40, 0, 0.47), (-0.60, 0, 0.52), (-0.77, 0, 0.64), (-0.89, 0, 0.80), (-0.96, 0, 0.98), (-0.97, 0, 1.15)], [0.300, 0.310, 0.300, 0.280, 0.255, 0.225], [0.225, 0.225, 0.205, 0.180, 0.155, 0.130],
         [("Paint", "Guard"), ("Bone", "Paint")], pleura=(34, 0.92), fan=0.46, fan_wide=1.45, swim=0.0)
    for one in p:
        if one.name == "Tail4":            # warning stripes and the lamps of whoever is reversing
            for s in (-1, 1):
                m = aim((-1.085, s * 0.170, 1.08), (-1, s * 0.25, 0.05)); one.lathe([(-0.05, 0), (-0.05, 0.072), (0.03, 0.078), (0.045, 0.062), (0.03, 0.055)], "Alloy", m, 26, 0.005); one.lathe([(0.02, 0.055), (0.04, 0.045), (0.048, 0)], "Lamp", m, 22, 0.003)
            for k in range(5): one.box((0, 0, 0), (0.016, 0.034, 0.105), "Bone" if k % 2 else "Dark", 0.004, move(-1.095, (k - 2) * 0.040, 1.07) @ turn("X", 24))
    shorts(p, [(-0.41, 0, 0.45, 0.225, 0.18), (-0.32, 0, 0.46, 0.305, 0.235), (-0.06, 0, 0.46, 0.35, 0.25), (0.02, 0, 0.46, 0.35, 0.25), (0.04, 0, 0.46, 0.325, 0.225)])
    return p

def isopod():
    """Bathynomus, the giant isopod: a low oval dome of overlapping plates, big three-cornered eyes that sit right in the head, two short and two long feelers,
    and a tail shield with a row of thorns. Of its seven pairs of legs the first one became the arms. The left one is a vice."""
    p = []; body = Part("Body"); sh = Part("Shell", (-0.30, 0, 0.50), "Body")
    hull = Hull([(-0.52, 0, 0.375, 0.300, 0.150), (-0.34, 0, 0.385, 0.365, 0.195), (-0.06, 0, 0.395, 0.400, 0.220), (0.22, 0, 0.385, 0.365, 0.200), (0.40, 0, 0.370, 0.285, 0.155), (0.53, 0, 0.355, 0.150, 0.085)], 2.3)
    core(body, hull, -0.034, "Guts", 36, 40); loom(body, hull.shrunk(0.90), 18, 17, (0.05, 0.92), (180, 360), 0.012)
    for i in range(6):
        for s in (-1, 1): body.ball((0.22 - i * 0.125, s * 0.25, 0.27), (0.055, 0.075, 0.060), "Alloy", 12, 8)
    p.append(body)
    # Seven rings of the chest, each over the one behind it, with a side plate that hangs over the hips.
    first, step = 0.030, 0.110
    for i in range(7):
        u = first + i * step; high = 0.004 + 0.0022 * i; w = step + 0.018
        panel(sh, hull, [(u, 56), (u + w - 0.022, 56), (u + w - 0.004, 90), (u + w - 0.022, 124), (u, 124), (u - 0.006, 90)], "Bone" if i in (1, 5) else "Paint", high + 0.004, 0.026, soft=0.03)
        pair(sh, hull, [(u, 53), (u + w - 0.020, 53), (u + w - 0.022, 6), (u + w * 0.55, -13), (u - 0.022, -10), (u - 0.008, 10)], "Paint", lift=high, thick=0.026, crown=0.004, soft=0.035)
        pair(sh, hull, [(u + 0.012, -14), (u + w - 0.040, -12), (u + w * 0.45, -34), (u - 0.004, -32)], "Guard", lift=0.006, thick=0.020, soft=0.02)
    # The head: short, wide and sunk into the first ring.
    panel(sh, hull, [(0.815, 34), (0.930, 40), (0.965, 90), (0.930, 140), (0.815, 146), (0.830, 90)], "Guard", 0.004, 0.030, crown=0.006, soft=0.05)
    for k in (-1, 1): port(sh, hull, 0.30, 90 + k * 46, 0.026, "Alloy", None, 0.040)
    saddle(sh, -0.06, 0.145); p.append(sh); decal(sh, hull, 0.875, 90, 0.13, 0.08, 6, 0.045, way=Y)
    # Eyes without stalks: three corners each, and as shiny as a cat's.
    for s, tag in ((-1, "R"), (1, "L")):
        at = Vector((0.462, s * 0.232, 0.405)); e = Part("Eye" + tag, at, "Body"); m = aim(at, (0.80, s * 0.58, 0.22)) @ turn("X", 90 + s * 14) @ Matrix.Scale(1.18, 4)
        e.lathe([(-0.05, 0), (-0.05, 0.088), (0.022, 0.104), (0.034, 0.088), (0.018, 0.080), (0.018, 0)], "Dark", m, 3, 0.012)
        e.lathe([(0.018, 0.050), (0.040, 0.054), (0.040, 0.080), (0.018, 0.086)], "Lamp", m, 3, 0.004)
        e.lathe([(0.016, 0), (0.016, 0.052), (0.046, 0.036), (0.054, 0)], "Lens", m, 3, 0.008); p.append(e)
    antennae(p, (0.500, 0.075, 0.335), [(0.62, 0.20, 0.35), (0.66, 0.42, 0.44), (0.46, 0.66, 0.52), (0.10, 0.80, 0.50)], 0.015, 40)
    for s in (-1, 1): body.tube([(0.50, s * 0.045, 0.37), (0.60, s * 0.075, 0.40), (0.68, s * 0.135, 0.41)], [0.016, 0.012, 0.003], "Wire", 8, 6)
    mouth(p, (0.44, 0, 0.30), 0.11, 0.14)
    a = Part("ArmL", (0.30, 0.25, 0.30), "Body"); arm(a, [(0.30, 0.25, 0.30), (0.42, 0.55, 0.36), (0.58, 0.54, 0.38)], [0.085, 0.105, 0.105], ("Bone", "Guard")); p.append(a)
    # The vice: a frame with one fixed plate, and the other one on a hinge with a ram behind it.
    w = Vector((0.60, 0.53, 0.38)); m = aim(w, X) @ turn("Z", -10) @ turn("X", 18); q = Part("ClawL", w, "ArmL"); hinge = m @ Vector((0.17, -0.15, 0)); h = Part("ThumbL", hinge, "ClawL")
    q.box((0.13, 0, 0), (0.24, 0.36, 0.22), "Guard", 0.045, m); q.box((0.13, 0, 0), (0.12, 0.38, 0.235), "Bone", 0.030, m); q.box((0.40, 0.205, 0), (0.50, 0.085, 0.26), "Guard", 0.030, m); q.box((0.46, 0.135, 0), (0.36, 0.070, 0.31), "Alloy", 0.012, m)
    joint(h, hinge, m.to_3x3() @ Z, 0.075, 0.140, True)
    h.box((0.40, -0.205, 0), (0.46, 0.085, 0.26), "Guard", 0.030, m); h.box((0.46, -0.135, 0), (0.36, 0.070, 0.31), "Alloy", 0.012, m)
    for k in range(5): x = 0.33 + k * 0.065; q.box((x, 0.092, 0), (0.030, 0.024, 0.28), "Chrome", 0.007, m); h.box((x + 0.030, -0.092, 0), (0.030, 0.024, 0.28), "Chrome", 0.007, m)
    for k in range(4): h.box((0.27 + k * 0.095, -0.2495, 0), (0.045, 0.012, 0.20), "Bone" if k % 2 else "Dark", 0.004, m); q.box((0.27 + k * 0.095, 0.2495, 0), (0.045, 0.012, 0.20), "Bone" if k % 2 else "Dark", 0.004, m)
    for z in (-0.075, 0.075): q.tube([m @ Vector((0.02, -0.20, z)), m @ Vector((0.20, -0.275, z))], [0.036] * 2, "Alloy", 12, 2); h.tube([m @ Vector((0.18, -0.268, z)), m @ Vector((0.36, -0.245, z))], [0.020] * 2, "Chrome", 10, 2)
    p += [q, h]
    socket(p, [(0.30, -0.25, 0.30), (0.40, -0.53, 0.35), (0.54, -0.52, 0.37)], [0.085, 0.100, 0.105])
    leg(p, 0.27, 0.27, 0.20, 0.050, 0.76, "blade", shin="Guard")
    feet([(0.22 - i * 0.125, 0.27, 0.27, x, y) for i, (x, y) in enumerate(((0.40, 0.72), (0.20, 0.79), (0.02, 0.82), (-0.18, 0.82), (-0.38, 0.79), (-0.58, 0.72)))])
    # Five short rings, then the shield that ends in thorns, and a paddle on either side of it.
    q = Part("Tail0", (-0.48, 0, 0.38), "Body"); rump = Hull([(-0.48, 0, 0.375, 0.285, 0.145), (-0.62, 0, 0.365, 0.270, 0.130), (-0.76, 0, 0.350, 0.245, 0.110)], 2.3); core(q, rump, -0.025, "Guts", 12, 28)
    for i in range(5):
        u = 0.03 + i * 0.185; panel(q, rump, [(u, 6), (u + 0.155, 4), (u + 0.175, 90), (u + 0.155, 176), (u, 174), (u + 0.02, 90)], ("Guard", "Paint")[i % 2], 0.010 - 0.0015 * i, 0.020, soft=0.02)
        for s in (-1, 1): r = rump.at(u + 0.08, 4 if s > 0 else 176, 0.01); q.spike(r, r + Vector((-0.09, s * 0.045, -0.02)), 0.026, "Guard", 8)
    p.append(q)
    f = Part("Fan", (-0.76, 0, 0.35), "Tail0"); plate = Hull([(-0.74, 0, 0.350, 0.240, 0.105), (-0.88, 0, 0.330, 0.240, 0.085), (-1.02, 0, 0.300, 0.190, 0.050), (-1.08, 0, 0.285, 0.130, 0.025)], 2.4); core(f, plate, -0.018, "Guts", 14, 28)
    panel(f, plate, [(0.02, 8), (0.60, 6), (0.95, 30), (0.98, 90), (0.95, 150), (0.60, 174), (0.02, 172), (0.05, 90)], "Paint", 0.004, 0.026, crown=0.008, soft=0.04); panel(f, plate, [(0.16, 74), (0.86, 80), (0.86, 100), (0.16, 106)], "Bone", 0.032, 0.012, soft=0.02)
    for k in range(-4, 5): f.spike((-1.055 + abs(k) * 0.012, k * 0.040, 0.300), (-1.175 + abs(k) * 0.020, k * 0.052, 0.315), 0.019, "Chrome", 7)
    for s in (-1, 1):
        for long, wide, angle, z, mat in ((0.36, 0.085, 20, 0.285, "Guard"), (0.30, 0.055, 38, 0.265, "Bone")):
            fin(f, [(-0.02, wide * 0.35, 0.016), (long * 0.45, wide, 0.016), (long * 0.90, wide * 0.80, 0.008), (long, wide * 0.10, 0.002)], [(-0.02, -wide * 0.35), (long * 0.45, -wide * 0.8), (long * 0.90, -wide * 0.55), (long, -wide * 0.10)], mat, move(-0.80, s * 0.185, z) @ turn("Z", 180 - s * angle), both=True, tip=(0.55, 1.0))
    p.append(f)
    shorts(p, [(-0.50, 0, 0.375, 0.275, 0.125), (-0.34, 0, 0.385, 0.345, 0.175), (-0.08, 0, 0.395, 0.380, 0.200), (0.02, 0, 0.392, 0.375, 0.195), (0.04, 0, 0.392, 0.345, 0.170)])
    return p

LANCE = (1.0, 0.07, 0.10)       # which way the lance of the spiny lobster points and slides, see BorgActor.LANCE

def spiny():
    """Panulirus, the spiny lobster: no claws at all and no beak, two horns over the eyes, thorns everywhere, a tail as long as the rest of it
    and the second antennae thicker than its legs. The left one is a lance that slides out of itself like the antenna of a radio, the right one is still a whip.
    Of its five pairs of legs only the front right one had to make room for a tool."""
    p = []; body = Part("Body"); sh = Part("Shell", (-0.40, 0, 0.55), "Body")
    hull = Hull([(-0.50, 0, 0.43, 0.240, 0.215), (-0.36, 0, 0.44, 0.285, 0.255), (-0.08, 0, 0.45, 0.295, 0.268), (0.18, 0, 0.455, 0.265, 0.245), (0.38, 0, 0.460, 0.215, 0.200), (0.50, 0, 0.465, 0.150, 0.140)], 2.05)
    plan = [
        ([(0.05, 62), (0.45, 62), (0.45, 118), (0.05, 118)], "Bone", {"single": True, "thick": 0.022}),
        ([(0.03, 57), (0.49, 57), (0.54, 34), (0.49, 4), (0.42, -16), (0.10, -16), (0.02, 14)], "Paint", {"thick": 0.028, "crown": 0.010, "soft": 0.05}),
        ([(0.49, 60), (0.49, 120), (0.55, 124), (0.86, 116), (0.90, 90), (0.86, 64), (0.55, 56)], "Paint", {"single": True, "thick": 0.028}),
        ([(0.58, 50), (0.84, 56), (0.94, 40), (0.92, 4), (0.62, -10), (0.55, 10), (0.60, 30)], "Guard", {"thick": 0.024}),
        ([(0.14, -22), (0.42, -22), (0.38, -50), (0.18, -50)], "Limb", {"thick": 0.018}),
    ]
    head(sh, body, hull, plan, 23)
    for i in range(5):
        for s in (-1, 1): body.ball((0.32 - i * 0.155, s * 0.19, 0.30), (0.070, 0.085, 0.072), "Alloy", 14, 8)
    p.append(body)
    # The horns over the eyes: broad at the root, curved up and forward.
    for s in (-1, 1):
        a = [Vector((0.34, s * 0.105, 0.640)), Vector((0.46, s * 0.120, 0.730)), Vector((0.58, s * 0.128, 0.790)), Vector((0.70, s * 0.128, 0.805))]
        sh.tube([tuple(v) for v in a], [0.062, 0.046, 0.028, 0.003], "Guard", 14, 8, tip=(0.45, 0.95))
        sh.lathe([(-0.012, 0.060), (-0.012, 0.070), (0.014, 0.066), (0.014, 0.056)], "Alloy", aim(a[0].lerp(a[1], 0.30), a[1] - a[0]), 18, 0.004)
    # Thorns in rows, all of them leaning forward; two rows end behind the horns.
    for row, count, size in ((66, 5, 0.030), (42, 6, 0.028), (18, 5, 0.024)):
        for i in range(count):
            u = 0.14 + i * 0.70 / count
            for v in (row, 180 - row):
                if row == 66 and u < 0.46: continue        # that is where a tool sits
                c = hull.at(u, v, 0.026); n = Vector(hull.n); sh.spike(tuple(c), tuple(c + n * size * 2.0 + Vector((size * 1.8, 0, 0))), size, "Bone" if i % 2 else "Chrome", 8)
    for u, v, r in ((0.28, 30, 0.024), (0.40, 8, 0.018), (0.12, 30, 0.018), (0.70, 24, 0.020)):
        for s in (v, 180 - v): port(sh, hull, u, s, r, "Alloy", "Lamp" if r > 0.022 else None, 0.032)
    saddle(sh, -0.20, 0.145); p.append(sh)
    decal(sh, hull, 0.66, 90, 0.13, 0.09, 6, 0.042, way=Y)
    for s, tag in ((-1, "R"), (1, "L")):
        base = Vector((0.44, s * 0.120, 0.590)); e = Part("Eye" + tag, base, "Body"); tip = base + Vector((0.050, s * 0.062, 0.018)); e.tube([base, tip], [0.030, 0.034], "Dark", 12, 3); optic(e, tip, (0.72, s * 0.85, 0.15), 0.054); p.append(e)

    def thorny(part, points, radii, rings, spines, mat="Guard"):
        """A feeler made of rings with a collar on every one and thorns on some."""
        line = catmull([tuple(v) for v in points], 12); n = len(line) - 1
        r = lambda t: radii[0] + (radii[1] - radii[0]) * t ** 0.85
        part.sweep([(*q, r(i / n) * 0.90, r(i / n) * 0.90) for i, q in enumerate(line)], "Guts", 16, 3)
        for k in range(rings):
            t = (k + 0.5) / rings; i = min(n - 1, int(t * n)); at = Vector(line[i]).lerp(Vector(line[i + 1]), t * n - i); way = Vector(line[i + 1]) - Vector(line[i]); m = aim(at, way); w = 0.40 * sum((Vector(line[j + 1]) - Vector(line[j])).length for j in range(n)) / rings; q = r(t)
            part.lathe([(-w, q * 0.92), (-w, q * 1.02), (w * 0.4, q * 1.14), (w, q * 1.08), (w, q * 0.92)], mat if k % 3 else "Bone", m, 20, q * 0.05)
            if k < spines:
                for turn_ in (45, 135, 225, 315) if k % 2 else (0, 90, 180, 270):
                    d = (m @ turn("X", turn_)).to_3x3() @ Z; o = at + d * q * 1.02; part.spike(tuple(o), tuple(o + d * q * 0.75 + way.normalized() * q * 0.95), q * 0.26, "Chrome", 7)

    # The right whip: held up and back, as they do when they are not fencing.
    base = Vector((0.46, -0.145, 0.490)); q = Part("AntennaR", base, "Body")
    for a, b, r in ((base, Vector((0.60, -0.215, 0.555)), 0.088), (Vector((0.60, -0.215, 0.555)), Vector((0.71, -0.300, 0.660)), 0.078)):
        joint(q, a, Y, r * 0.82, r * 0.92); h = Hull([(*a, r * 0.72, r * 0.72), (*a.lerp(b, 0.35), r, r), (*b, r * 0.74, r * 0.74)], 2.2); core(q, h, -0.006, "Guts", 10, 18)
        for v in (90, 210, 330): panel(q, h, [(0.10, v - 48), (0.90, v - 44), (0.90, v + 44), (0.10, v + 48)], "Guard" if v == 90 else "Bone", 0, 0.014, soft=0.02)
        for k in (0.35, 0.75): c = h.at(k, 60, 0.012); q.spike(tuple(c), tuple(c + Vector(h.n) * 0.045 + (b - a).normalized() * 0.03), 0.020, "Chrome", 7)
    thorny(q, [(0.71, -0.300, 0.660), (0.78, -0.42, 0.86), (0.62, -0.66, 1.12), (0.18, -0.88, 1.24), (-0.36, -1.00, 1.18), (-0.82, -1.04, 0.98)], (0.054, 0.007), 34, 18); p.append(q)
    # Between them the two small ones that smell; each ends in a fork.
    q = Part("AntennaL", (0.50, 0, 0.540), "Body")
    for s in (-1, 1):
        q.tube([(0.50, s * 0.040, 0.540), (0.62, s * 0.055, 0.640), (0.70, s * 0.075, 0.780)], [0.020, 0.017, 0.013], "Dark", 10, 6)
        for k in (-1, 1): q.tube([(0.70, s * 0.075, 0.780), (0.76, s * 0.10 + k * 0.022, 0.900), (0.84 + k * 0.03, s * 0.15 + k * 0.05, 1.000)], [0.010, 0.007, 0.002], "Wire", 7, 6)
    p.append(q); mouth(p, (0.44, 0, 0.40), 0.11, 0.19)

    # The lance arm.
    a = Part("ArmL", (0.44, 0.150, 0.480), "Body"); arm(a, [(0.44, 0.150, 0.480), (0.62, 0.300, 0.500), (0.80, 0.335, 0.540)], [0.094, 0.108, 0.104], ("Guard", "Bone"))
    for at, way in (((0.55, 0.330, 0.590), (0.5, 0.7, 0.7)), ((0.70, 0.420, 0.590), (0.6, 0.8, 0.4)), ((0.72, 0.330, 0.640), (0.6, 0.1, 1))): a.spike(at, tuple(Vector(at) + Vector(way).normalized() * 0.085), 0.026, "Chrome", 8)
    p.append(a)
    w = Vector((0.82, 0.340, 0.545)); m = aim(w, LANCE); q = Part("ClawL", w, "ArmL"); L = 0.62
    q.lathe([(-0.02, 0), (-0.02, 0.100), (0.04, 0.122), (0.12, 0.118), (0.15, 0.092), (0.15, 0)], "Alloy", m, 30, 0.010)
    q.lathe([(0.050, 0.118), (0.050, 0.136), (0.105, 0.134), (0.105, 0.116)], "Paint", m, 30, 0.006)
    q.lathe([(0.13, 0), (0.13, 0.082), (L, 0.056), (L, 0)], "Guts", m, 24, 0.004)
    for k in range(8):
        x = 0.165 + k * 0.054; r = 0.092 - k * 0.0032
        q.lathe([(x, r * 0.86), (x, r * 0.98), (x + 0.028, r * 1.10), (x + 0.042, r * 1.06), (x + 0.042, r * 0.86)], "Bone" if k % 3 == 2 else "Guard", m, 26, 0.004)
        if k % 2 == 0:
            for j in range(5): d = (m @ turn("X", 72 * j + 20 * k)).to_3x3() @ Z; o = m @ Vector((x + 0.026, 0, 0)) + d * r; q.spike(tuple(o), tuple(o + d * 0.060 + m.to_3x3() @ X * 0.065), 0.019, "Chrome", 7)
    q.lathe([(L - 0.035, 0.050), (L - 0.035, 0.084), (L + 0.035, 0.080), (L + 0.045, 0.060), (L + 0.045, 0.046)], "Alloy", m, 30, 0.006); q.lathe([(L - 0.010, 0.080), (L - 0.010, 0.090), (L + 0.012, 0.089), (L + 0.012, 0.079)], "Lamp", m, 30, 0.003)
    # What slides out: a long rod, most of it hidden, and the point.
    o = m @ Vector((L, 0, 0)); h = Part("ThumbL", o, "ClawL"); n = aim(o, LANCE)
    h.lathe([(-0.58, 0), (-0.58, 0.044), (0.10, 0.044), (0.10, 0)], "Chrome", n, 22, 0.004)
    for k in range(6): x = -0.50 + k * 0.10; h.lathe([(x, 0.043), (x, 0.0475), (x + 0.012, 0.0475), (x + 0.012, 0.043)], "Dark", n, 22, 0.002)
    h.lathe([(0.075, 0), (0.075, 0.060), (0.115, 0.064), (0.135, 0.054), (0.135, 0)], "Bone", n, 24, 0.005)
    h.lathe([(0.13, 0), (0.13, 0.046), (0.30, 0.034), (0.30, 0)], "Limb", n, 20, 0.004)
    for k in range(4): x = 0.150 + k * 0.040; r = 0.050 - k * 0.0036; h.lathe([(x, r * 0.8), (x, r), (x + 0.022, r * 1.10), (x + 0.030, r * 1.04), (x + 0.030, r * 0.8)], "Guard", n, 22, 0.003)
    for j in range(3): fin(h, [(0.27, 0.050, 0.013), (0.33, 0.064, 0.016), (0.44, 0.034, 0.012), (0.58, 0.001, 0.002)], [(0.27, 0.004), (0.33, 0.004), (0.44, 0.003), (0.58, 0.0)], "Guard", n @ turn("X", 120 * j + 90), both=True, tip=(0.25, 0.90))
    p += [q, h]
    socket(p, [(0.34, -0.22, 0.38), (0.46, -0.50, 0.44), (0.66, -0.48, 0.47)], [0.085, 0.100, 0.105])
    leg(p, 0.42, 0.45, 0.26, 0.050, 0.80, "needle", shin="Guard")
    feet([(0.17, 0.22, 0.34, 0.42, 0.98), (0.02, 0.24, 0.34, 0.12, 1.08), (-0.14, 0.24, 0.34, -0.22, 1.06), (-0.30, 0.22, 0.34, -0.60, 0.92)])
    marker("Hip_8", (0.32, 0.20, 0.35)); marker("Foot_8", (0.78, 0.80, 0))
    # Long and strong: what is served for dinner. Every ring has a groove across and a hook on either side.
    tail(p, [(-0.46, 0, 0.45), (-0.66, 0, 0.49), (-0.86, 0, 0.48), (-1.05, 0, 0.43), (-1.21, 0, 0.35), (-1.33, 0, 0.23)], [0.285, 0.285, 0.272, 0.252, 0.228, 0.200], [0.235, 0.235, 0.220, 0.196, 0.168, 0.138],
         [("Paint", "Guard"), ("Bone", "Paint")], pleura=(50, 0.88), fan=0.46, fan_wide=1.40, swim=0.11)
    for one in p:
        if one.name.startswith("Tail"):
            i = int(one.name[4]); at = Vector([(-0.56, 0, 0.47), (-0.76, 0, 0.485), (-0.955, 0, 0.455), (-1.13, 0, 0.39), (-1.27, 0, 0.29)][i]); wide = (0.285, 0.278, 0.262, 0.240, 0.214)[i]
            for s in (-1, 1): one.spike((at.x, s * wide * 0.97, at.z - 0.09), (at.x - 0.10, s * wide * 1.24, at.z - 0.17), 0.030, "Chrome", 8)
    shorts(p, [(-0.48, 0, 0.43, 0.215, 0.185), (-0.40, 0, 0.44, 0.262, 0.235), (-0.12, 0, 0.45, 0.288, 0.255), (0.02, 0, 0.452, 0.280, 0.250), (0.04, 0, 0.452, 0.255, 0.225)])
    return p

def scampi():
    """Nephrops, the langoustine: the slim one from a burrow in the mud. Big black eyes shaped like kidneys, because it is dark down there, a long narrow
    chest and claws as long as the rest of it, thin and square like tweezers, with a row of knobs along every edge.
    It is the prize for everything else in the game: the newest machine down there. Lacquer over an open skeleton of titanium, and one cold light that runs
    through all of it, from the feelers over the gills and an open spine to the tips of the claw. No warm metal, it would drown in the orange lacquer."""
    p = []; body = Part("Body"); sh = Part("Shell", (-0.40, 0, 0.55), "Body")
    hull = Hull([(-0.50, 0, 0.43, 0.190, 0.175), (-0.36, 0, 0.44, 0.232, 0.215), (-0.08, 0, 0.45, 0.240, 0.228), (0.18, 0, 0.455, 0.222, 0.208), (0.40, 0, 0.465, 0.165, 0.152), (0.58, 0, 0.480, 0.075, 0.074)], 2.1)
    plan = [
        ([(0.05, 62), (0.44, 62), (0.44, 118), (0.05, 118)], "Hull", {"single": True, "thick": 0.022}),
        ([(0.03, 57), (0.48, 57), (0.54, 34), (0.48, 4), (0.42, -16), (0.10, -16), (0.02, 14)], "Paint", {"thick": 0.024, "crown": 0.008, "soft": 0.05}),
        ([(0.47, 60), (0.47, 120), (0.53, 124), (0.76, 112), (0.80, 90), (0.76, 68), (0.53, 56)], "Paint", {"single": True, "thick": 0.026}),
        ([(0.58, 50), (0.76, 58), (0.88, 40), (0.84, 4), (0.62, -8), (0.55, 10), (0.60, 30)], "Guard", {"thick": 0.022}),
        ([(0.14, -22), (0.42, -22), (0.38, -50), (0.18, -50)], "Hull", {"thick": 0.018}),
    ]
    head(sh, body, hull, plan, 31)
    for i in range(5):
        for s in (-1, 1): body.ball((0.30 - i * 0.150, s * 0.150, 0.31), (0.060, 0.075, 0.062), "Alloy", 14, 8)
    p.append(body)
    # The beak: starts between the eyes, dips and turns up at the end, with a keel on top and teeth on both edges.
    beak = [(0.30, 0, 0.655, 0.070, 0.024), (0.46, 0, 0.652, 0.050, 0.024), (0.64, 0, 0.660, 0.034, 0.020), (0.80, 0, 0.690, 0.021, 0.014), (0.95, 0, 0.745, 0.003, 0.003)]
    sh.sweep(beak, "Paint", 16, 6, tip=(0.70, 1.0))
    sh.tube([(x, 0, z + h * 0.9) for x, _y, z, _w, h in beak[:4]], [0.004, 0.008, 0.007, 0.004], "Titan", 8, 4)
    for x, y, z in ((0.50, 0.046, 0.653), (0.62, 0.036, 0.658), (0.73, 0.028, 0.675)):
        for s in (-1, 1): sh.spike((x, s * y, z), (x + 0.085, s * (y + 0.034), z + 0.040), 0.013, "Titan", 8)
    for x, z in ((0.42, 0.672), (0.53, 0.674)): sh.spike((x, 0, z), (x + 0.070, 0, z + 0.042), 0.013, "Titan", 8)
    # A flat scale on each side under the beak: it covers the root of the feeler.
    for s in (-1, 1):
        k = Matrix((X * 0.94 + Y * s * 0.34, (Y * 0.94 - X * s * 0.34) * s, Z)).transposed().to_4x4(); k.translation = (0.50, s * 0.095, 0.455)
        fin(sh, [(0, 0.040, 0.008), (0.12, 0.062, 0.009), (0.22, 0.050, 0.007), (0.31, 0.012, 0.002)], [(0, -0.030), (0.12, -0.034), (0.22, -0.026), (0.31, 0.006)], "Guard", k, both=True)
        sh.tube([k @ Vector(v) for v in ((0.01, 0.042, 0.004), (0.12, 0.064, 0.004), (0.22, 0.052, 0.003), (0.31, 0.012, 0.001))], [0.005, 0.0055, 0.005, 0.003], "Titan", 8, 4)
    # The gills: a dark window in the flank and slits of light in it, slanted as the real ones are.
    for s in (0, 180):
        side = lambda v, s=s: 180 - v if s else v
        panel(sh, hull, [(0.14, side(30)), (0.44, side(30)), (0.41, side(4)), (0.12, side(4))][::-1 if s else 1], "Hull", 0.022, 0.012, soft=0.02)
        for i in range(5):
            line = [tuple(hull.at(0.170 + i * 0.054 - k * 0.012, side(27 - k * 7), 0.038)) for k in range(4)]
            sh.tube(line, [0.0070, 0.0090, 0.0090, 0.0070], "Ion", 8, 3)
        # A gilded rail runs from the eye along the whole chest.
        sh.tube([tuple(hull.at(0.10 + i * 0.075, side(43), 0.030)) for i in range(9)], [0.0060] * 9, "Titan", 8, 3)
    saddle(sh, -0.20, 0.135, mats=("Hull", "Hull", "Guard"), trim="Titan"); p.append(sh)
    # Two rows of thorns along the back; the real one has them behind the groove.
    for v in (51, 129):
        for i in range(5): c = hull.at(0.08 + i * 0.078, v, 0.026); n = Vector(hull.n); sh.spike(tuple(c), tuple(c + n * 0.040 + Vector((0.040, 0, 0))), 0.014, "Titan", 8)
    # Hoses over the plates: from the dock past the groove into the head, and a thick pair from the groove down to the arms. Sockets where they end.
    for s in (0, 1):
        side = lambda v, s=s: 180 - v if s else v
        hose(sh, [hull.at(0.40, side(58), 0.020), hull.at(0.47, side(53), 0.062), hull.at(0.55, side(47), 0.066), hull.at(0.65, side(44), 0.052), hull.at(0.73, side(47), 0.020)], 0.0170, "Rubber", 1)
        hose(sh, [hull.at(0.42, side(49), 0.020), hull.at(0.49, side(43), 0.052), hull.at(0.56, side(36), 0.052), hull.at(0.63, side(32), 0.020)], 0.0100, "Wire", 0)
        hose(sh, [hull.at(0.46, side(22), 0.018), hull.at(0.50, side(10), 0.056), hull.at(0.56, side(-4), 0.060), hull.at(0.64, side(-14), 0.020)], 0.0190, "Rubber", 1)
        hose(sh, [hull.at(0.08, side(-8), 0.020), hull.at(0.18, side(-15), 0.050), hull.at(0.32, side(-15), 0.050), hull.at(0.44, side(-8), 0.020)], 0.0130, "Rubber", 2)
        for u, v, q in ((0.70, 20, 0.024), (0.10, 34, 0.017)): port(sh, hull, u, side(v), q, "Titan", "Ion", 0.028)
    # Behind the beak a sunken grille with three chevrons of light.
    panel(sh, hull, [(0.54, 74), (0.54, 106), (0.73, 104), (0.73, 76)], "Hull", 0.026, 0.010, soft=0.02)
    for i in range(3): sh.tube([tuple(hull.at(0.575 + i * 0.05 + abs(k) * -0.012, 90 + k * 5.5, 0.040)) for k in (-2, -1, 0, 1, 2)], [0.006, 0.008, 0.0085, 0.008, 0.006], "Ion", 8, 3)
    # The eyes: far too big, black and shaped like kidneys. The stalk comes into the notch from above, a thin line of light goes round the glass.
    for s, tag in ((-1, "R"), (1, "L")):
        base = Vector((0.40, s * 0.100, 0.600)); e = Part("Eye" + tag, base, "Body"); at = base + Vector((0.075, s * 0.085, 0.020)); m = aim(at, (0.50, s * 0.95, 0.10))
        bend = lambda a, o, x=0.0: Vector((x, math.sin(math.radians(a)) * (0.085 + o), 0.050 - math.cos(math.radians(a)) * (0.085 + o)))
        thick = lambda a: 0.064 * math.sqrt(max(0.0, 1 - (abs(a) / 78) ** 3.2))
        steps = [-78, -74, -66, -52, -34, -14, 14, 34, 52, 66, 74, 78]
        e.tube([base, at + Vector((0, 0, 0.035))], [0.036, 0.046], "Dark", 14, 3)
        e.sweep([(*bend(a, 0), max(0.002, thick(a)), max(0.002, thick(a))) for a in steps], "Lens", 24, 3, m=m)
        shell = [(*bend(a, 0, -0.026), max(0.003, thick(a) * 1.10), max(0.003, thick(a) * 1.10)) for a in steps]
        e.sweep(shell, "Hull", 24, 3, m=m)
        rim = lambda grow, x: [bend(a, thick(a) * grow, x) for a in steps] + [bend(a, -thick(a) * grow, x) for a in steps[-2:0:-1]]
        ring = rim(1.0, 0.012); ring += ring[:1]; e.tube([m @ v for v in ring], [0.0060] * len(ring), "Ion", 8, 2)
        ring = rim(1.10, -0.008); ring += ring[:1]; e.tube([m @ v for v in ring], [0.0055] * len(ring), "Titan", 8, 2)
        p.append(e)
    antennae(p, (0.56, 0.085, 0.485), [(0.76, 0.20, 0.62), (0.96, 0.60, 0.98), (0.66, 1.10, 1.26), (-0.02, 1.38, 1.18), (-0.70, 1.46, 0.92)], 0.0080, 72, "Ion")
    mouth(p, (0.48, 0, 0.42), 0.085, 0.18)
    a = Part("ArmL", (0.36, 0.17, 0.39), "Body"); arm(a, [(0.36, 0.17, 0.39), (0.54, 0.44, 0.46), (0.80, 0.46, 0.50)], [0.074, 0.084, 0.084], ("Guard", "Hull"))
    hose(a, [(0.34, 0.20, 0.47), (0.40, 0.30, 0.57), (0.50, 0.42, 0.59), (0.60, 0.46, 0.555)], 0.0190, "Rubber", 2); hose(a, [(0.36, 0.17, 0.46), (0.45, 0.27, 0.56), (0.55, 0.38, 0.57), (0.64, 0.42, 0.55)], 0.0100, "Wire", 0); p.append(a)
    q, h, m, palm = claw(p, (0.82, 0.455, 0.50), -7, 20, 1.22, 0.112, 0.092, 0.52, (15, 0.014, 0.06, 0.94, "saw"), hook=0.35, slim=0.72, gape=0.65, bone_back=False, pale="Hull")
    # Its claws are square, with a line of golden knobs on every edge, large at the wrist and small towards the fingers.
    for v in (45, 135, 225, 315):
        for i in range(12): c = palm.at(0.10 + i * 0.072, v, 0.008); w = 0.0125 - i * 0.0005; q.ball(tuple(c), (w, w, w), "Titan", 10, 6)
        for i in range(6): c = palm.at(0.14 + i * 0.144, v, 0.010); n = Vector(palm.n); q.spike(tuple(c), tuple(c + n * 0.032 + (m.to_3x3() @ X) * 0.028), 0.0135, "Titan", 8)
    # A hose along the palm to the hinge of the finger.
    hose(q, [palm.at(0.06, 200, 0.012), palm.at(0.26, 208, 0.040), palm.at(0.56, 206, 0.042), palm.at(0.84, 198, 0.012)], 0.0125, "Rubber", 2)
    # The palm is open on top: two rams that work the finger, a core of light between them, and the light goes on along both fingers.
    panel(q, palm, [(0.13, 74), (0.13, 106), (0.90, 104), (0.90, 76)], "Hull", 0.008, 0.010, soft=0.01)
    q.tube([tuple(palm.at(0.16 + i * 0.118, 90, 0.022)) for i in range(7)], [0.0095] * 7, "Ion", 8, 3)
    for v in (79, 101):
        q.tube([tuple(palm.at(0.15 + i * 0.10, v, 0.026)) for i in range(5)], [0.0150] * 5, "Titan", 12, 3); q.tube([tuple(palm.at(0.54 + i * 0.085, v, 0.026)) for i in range(5)], [0.0080] * 5, "Chrome", 10, 3)
        for u in (0.16, 0.54, 0.88): c = palm.at(u, v, 0.026); q.ball(tuple(c), (0.019, 0.019, 0.019), "Dark", 12, 8)
    G = 1.22 * 0.52; F = 1.22 - G
    q.tube([m @ Vector((G + F * t, 0.112 * y, 0.092 * z)) for t, y, z in ((0.02, 0.74, 0.76), (0.25, 0.70, 0.66), (0.50, 0.66, 0.54), (0.74, 0.58, 0.37), (0.88, 0.50, 0.24))], [0.0085, 0.0085, 0.0075, 0.006, 0.003], "Ion", 8, 4)
    o = 0.65 * 0.112
    h.tube([m @ Vector((G + F * t, -0.112 * y - o * g, 0.092 * z)) for t, y, z, g in ((0.10, 0.74, 0.60, 0.2), (0.28, 0.72, 0.60, 0.42), (0.50, 0.68, 0.50, 0.7), (0.72, 0.60, 0.36, 0.9), (0.86, 0.50, 0.24, 1.0))], [0.0085, 0.0085, 0.0075, 0.006, 0.003], "Ion", 8, 4)
    decal(q, palm, 0.30, 74, 0.10, 0.05, 0, 0.03, way=m.to_3x3() @ X)
    socket(p, [(0.36, -0.17, 0.39), (0.48, -0.44, 0.45), (0.68, -0.45, 0.48)], [0.074, 0.088, 0.098])
    leg(p, 0.42, 0.46, 0.27, 0.042, 0.80, "needle", shin="Hull", collar="Titan")
    # The first two pairs of legs end in little tweezers of their own.
    n = Part("Nipper"); L = 0.27
    n.sweep([(0, 0, 0, 0.013, 0.014), (L * 0.22, 0, 0.002, 0.018, 0.024), (L * 0.48, 0, 0.002, 0.017, 0.027), (L * 0.58, 0, 0, 0.013, 0.022)], "Hull", 14, 5)
    n.lathe([(L * 0.06, 0.0165), (L * 0.06, 0.021), (L * 0.14, 0.021), (L * 0.14, 0.0165)], "Titan", None, 14, 0.001)
    for s in (-1, 1): n.tube([(L * 0.50, 0, s * 0.013), (L * 0.70, 0, s * 0.030), (L * 0.88, 0, s * 0.022), (L, 0, s * 0.004)], [0.0125, 0.0110, 0.0075, 0.002], "Limb", 10, 5, tip=(0.40, 0.85))
    joint(n, (L * 0.52, 0, 0), Y, 0.011, 0.018); p.append(n)
    feet([(0.20, 0.17, 0.35, 0.46, 0.92), (0.04, 0.19, 0.35, 0.14, 1.04), (-0.12, 0.19, 0.35, -0.22, 1.02), (-0.28, 0.17, 0.35, -0.60, 0.88)])
    tail(p, [(-0.46, 0, 0.445), (-0.66, 0, 0.485), (-0.86, 0, 0.475), (-1.05, 0, 0.430), (-1.21, 0, 0.350), (-1.33, 0, 0.235)], [0.235, 0.232, 0.222, 0.206, 0.186, 0.162], [0.195, 0.195, 0.184, 0.164, 0.140, 0.115],
         [("Paint", "Guard")], pleura=(52, 0.88), fan=0.40, fan_wide=1.30, swim=0.12, tight=0.86, spine=True)
    shorts(p, [(-0.48, 0, 0.43, 0.172, 0.150), (-0.40, 0, 0.44, 0.214, 0.198), (-0.12, 0, 0.45, 0.235, 0.218), (0.02, 0, 0.452, 0.235, 0.215), (0.04, 0, 0.452, 0.212, 0.194)])
    return p

CREW = {"crab": crab, "shrimp": shrimp, "lobster": lobster, "hermit": hermit, "boxer": boxer, "fiddler": fiddler, "crayfish": crayfish, "isopod": isopod, "spiny": spiny, "scampi": scampi, "giant": giant}
