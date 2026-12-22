"""Builds every crustacean, module and piece of the sea floor.
Blender --background --python game/source/build_models.py -- [name ...]

X = forward, Y = side (+ is left), Z = up. Animals are split into nodes the game animates:
Body > Shell, EyeL/R, AntennaL/R, Mouth, ArmL > ClawL > ThumbL, ArmR, Tail0 > Tail1 ... > Fan,
plus one Femur/Tibia/Tarsus set (pointing along +X from the joint) and markers:
Hip_n / Foot_n for the legs, MountClaw and MountBack for modules, Lengths for the leg bones.

Every vertex carries what the shader needs to look worn and wet:
UV  = (how convex the surface is, how much light reaches it)   edges lose paint, corners collect dirt
UV2 = (dark tip of a claw, position along the part)
"""
import math, random, sys
from pathlib import Path
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree

OUT = Path(__file__).resolve().parent.parent / "assets" / "models"
X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
LIMBS = ("Femur", "Tibia", "Tarsus")

def move(x=0, y=0, z=0): return Matrix.Translation((x, y, z))
def turn(axis, degrees): return Matrix.Rotation(math.radians(degrees), 4, axis)
def aim(at, way, up=Z):
    """Frame at a point whose X looks along `way`."""
    x = Vector(way).normalized(); y = Vector(up).cross(x)
    if y.length < 1e-4: y = Y.copy()
    y.normalize(); z = x.cross(y)
    m = Matrix((x, y, z)).transposed().to_4x4(); m.translation = Vector(at)
    return m

def catmull(points, steps):
    result = []
    for i in range(len(points) - 1):
        a, b = points[max(0, i - 1)], points[i]
        c, d = points[i + 1], points[min(len(points) - 1, i + 2)]
        for s in range(steps):
            t = s / steps
            result.append(tuple(0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - u) * t * t
                          + (-p + 3 * q - 3 * r + u) * t ** 3) for p, q, r, u in zip(a, b, c, d)))
    result.append(tuple(points[-1]))
    return result

def lumps(p, scale, amount, seed=0.0):
    return amount * (noise.noise(p * scale + Vector((seed, seed * 1.7, 3.1))) + 0.5 * noise.noise(p * scale * 2.3 + Vector((seed, 1.0, 7.7))))

class Part:
    def __init__(self, name, pivot=(0, 0, 0), parent=None):
        self.name, self.pivot, self.parent = name, Vector(pivot), parent
        self.v, self.f, self.m, self.tip = [], [], [], []

    def add(self, verts, faces, mat, tips=None, m=None):
        base = len(self.v)
        self.v += [m @ Vector(p) if m else Vector(p) for p in verts]
        self.tip += tips or [(0.0, 0.0)] * len(verts)
        for face in faces:
            self.f.append([base + k for k in face]); self.m.append(mat)
        return self

    def rings(self, rings, mat, closed=True, cap=True, tips=None, m=None):
        n = len(rings[0]); verts = [p for r in rings for p in r]; faces = []
        for i in range(len(rings) - 1):
            for k in range(n if closed else n - 1):
                o = (k + 1) % n
                faces.append((i * n + k, i * n + o, (i + 1) * n + o, (i + 1) * n + k))
        if cap: faces += [tuple(reversed(range(n))), tuple(range(len(verts) - n, len(verts)))]
        flat = [t for t in tips for _ in range(n)] if tips else None
        return self.add(verts, faces, mat, flat, m)

    def sweep(self, path, mat, sides=20, steps=6, up=Z, power=2.0, rough=0.0, scale=9.0, tip=None, shape=None, m=None):
        """path: (x, y, z, half width, half height). `tip`: where the dark end starts and is complete, 0..1."""
        data = catmull(path, steps); centers = [Vector(d[:3]) for d in data]; up = Vector(up); rings, tips = [], []
        for i, c in enumerate(centers):
            t = (centers[min(i + 1, len(centers) - 1)] - centers[max(0, i - 1)]).normalized()
            n = up - t * up.dot(t)
            if n.length < 1e-3: n = X - t * t.x
            n.normalize(); up = n; side = n.cross(t); w, h = max(data[i][3], 0.001), max(data[i][4], 0.001); ring = []
            for k in range(sides):
                a = k * math.tau / sides; ca, sa = math.cos(a), math.sin(a); e = 2.0 / power
                p = c + side * math.copysign(abs(ca) ** e, ca) * w + n * math.copysign(abs(sa) ** e, sa) * h
                if rough: p += (p - c).normalized() * lumps(p, scale, rough * min(1, w * 12))
                if shape: p = shape(p, a, i / (len(centers) - 1), c)
                ring.append(p)
            rings.append(ring); q = i / (len(centers) - 1)
            tips.append((min(max((q - tip[0]) / (tip[1] - tip[0]), 0), 1) if tip else 0.0, q))
        return self.rings(rings, mat, tips=tips, m=m)

    def tube(self, points, radii, mat, sides=12, steps=5, m=None, tip=None, rough=0.0):
        return self.sweep([(*p, r, r) for p, r in zip(points, radii)], mat, sides, steps, m=m, tip=tip, rough=rough)

    def ball(self, at, scale, mat, seg=20, rows=12, shape=None, m=None):
        rings = []
        for i in range(rows + 1):
            t = min(max(math.pi * i / rows, 0.03), math.pi - 0.03); ring = []
            for k in range(seg):
                p = Vector((math.sin(t) * math.cos(k * math.tau / seg), math.sin(t) * math.sin(k * math.tau / seg), -math.cos(t)))
                if shape: p = shape(p)
                ring.append(Vector(at) + Vector((p.x * scale[0], p.y * scale[1], p.z * scale[2])))
            rings.append(ring)
        return self.rings(rings, mat, m=m)

    def spike(self, at, tip, r, mat, sides=8, dark=False):
        a, b = Vector(at), Vector(tip)
        return self.tube([a, a.lerp(b, 0.5), b], [r, r * 0.6, 0.0015], mat, sides, 3, tip=(0.45, 0.9) if dark else None)

    # --- machine parts: every edge is bevelled, so that it catches light and loses paint ---
    def lathe(self, profile, mat, m=None, seg=32, bevel=0.012, wobble=None):
        """profile: (x along the axis, radius)."""
        pts = [Vector(p) for p in profile]; soft = [pts[0]]
        for a, b, c in zip(pts, pts[1:], pts[2:]):
            for other in (a, c):
                d = other - b; soft.append(b + d * min(bevel / max(d.length, 1e-6), 0.45))
        soft.append(pts[-1])
        rings = [[Vector((p.x, math.cos(k * math.tau / seg) * max(p.y, 0.0008) * (wobble(k, seg) if wobble else 1),
                          math.sin(k * math.tau / seg) * max(p.y, 0.0008) * (wobble(k, seg) if wobble else 1))) for k in range(seg)] for p in soft]
        return self.rings(rings, mat, m=m)

    def box(self, at, size, mat, bevel=0.015, m=None, taper=None):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1.0)
        for v in bm.verts:
            k = 1.0 if not taper or v.co.z < 0 else taper
            v.co = Vector((v.co.x * size[0] * k, v.co.y * size[1] * k, v.co.z * size[2]))
        bmesh.ops.bevel(bm, geom=bm.edges[:], offset=bevel, segments=2, profile=0.6, affect='EDGES')
        big = [f for f in bm.faces if min(e.calc_length() for e in f.edges) > bevel * 1.6]
        if big: bmesh.ops.inset_individual(bm, faces=big, thickness=min(bevel * 0.9, min(size) * 0.12))
        bm.verts.index_update()
        self.add([v.co + Vector(at) for v in bm.verts], [[v.index for v in f.verts] for f in bm.faces], mat, m=m); bm.free()
        return self

    def plate(self, outline, thick, mat, m=None, bevel=0.012):
        """Flat plate cut out along an outline in XY."""
        pts = [Vector((*p, 0)) for p in outline]; mid = sum(pts, Vector()) / len(pts); rings = []
        for z, k in ((-thick / 2, 1), (-thick / 2 + bevel, 0), (thick / 2 - bevel, 0), (thick / 2, 1)):
            rings.append([p + (mid - p).normalized() * bevel * k + Z * z for p in pts])
        return self.rings(rings, mat, m=m)

    def bolt(self, at, way, r=0.03, mat="Steel", tall=0.6):
        m = aim(at, way)
        self.lathe([(-0.004, r * 1.35), (r * 0.25, r * 1.35), (r * 0.25, 0.0)], mat, m, 16, r * 0.12)
        return self.lathe([(0, r), (r * (0.25 + tall), r), (r * (0.25 + tall), 0.0)], mat, m, 6, r * 0.14)

    def hinge(self, at, way, r, wide, brass=True):
        """A machined joint: dark drum, brass band and caps with a bolt."""
        m = aim(at, way, X if abs(Vector(way).normalized().x) < 0.8 else Z); w = wide
        self.lathe([(-w, 0), (-w, r * 0.66), (-w * 0.80, r * 0.70), (-w * 0.80, r), (w * 0.80, r), (w * 0.80, r * 0.70), (w, r * 0.66), (w, 0)], "Iron", m, 18, r * 0.10)
        if brass:
            self.lathe([(-w * 0.20, r * 0.98), (-w * 0.20, r * 1.10), (w * 0.20, r * 1.10), (w * 0.20, r * 0.98)], "Brass", m, 18, r * 0.05)
            for s in (-1, 1): self.lathe([(w * 0.97, r * 0.46), (w * 1.10, r * 0.42), (w * 1.10, r * 0.20), (w * 1.02, r * 0.18), (w * 1.02, 0)], "Brass", m @ turn("Z", 0 if s > 0 else 180), 14, r * 0.05)
        return self

    def rivets(self, spots, r=0.013, mat="Steel"):
        """Set into whatever surface lies under (x, y), mirrored to both sides."""
        tree = self.tree()
        for x, y in spots:
            for s in ((1, -1) if y else (1,)):
                hit, n, _, _ = tree.ray_cast(Vector((x, s * y, 5)), -Z)
                if hit is None: continue
                if n.z < 0: n = -n
                self.lathe([(-0.004, r * 1.5), (r * 0.25, r * 1.5), (r * 0.30, r), (r * 0.75, r * 0.72), (r * 0.8, 0)], mat, aim(hit, n), 12, r * 0.12)

    def core(self, at, r):
        """The light that keeps the animal going."""
        m = aim(at, (1, 0, -0.06))
        self.lathe([(-r * 0.9, 0), (-r * 0.9, r * 1.1), (0, r * 1.45), (r * 0.18, r * 1.45), (r * 0.18, r * 1.22), (r * 0.34, r * 1.18), (r * 0.34, r * 0.96), (r * 0.10, r * 0.88), (r * 0.10, 0)], "Brass", m, 32, r * 0.05)
        self.lathe([(r * 0.12, 0.0), (r * 0.12, r * 0.86), (r * 0.18, r * 0.84), (r * 0.24, r * 0.5), (r * 0.26, 0)], "Lamp", m, 28, r * 0.04)
        self.lathe([(r * 0.24, r * 0.40), (r * 0.36, r * 0.38), (r * 0.36, r * 0.27), (r * 0.24, r * 0.25)], "Iron", m, 20, r * 0.03)
        for k in range(8): self.bolt(m @ Vector((r * 0.18, math.cos(k * math.tau / 8 + 0.2) * r * 1.33, math.sin(k * math.tau / 8 + 0.2) * r * 1.33)), m.to_3x3() @ X, r * 0.07)
        for s in (-1, 1):
            self.tube([m @ Vector((-r * 0.3, s * r * 1.2, -r * 0.3)), m @ Vector((-r * 0.5, s * r * 2.2, -r * 0.7)), m @ Vector((-r * 1.8, s * r * 3.0, -r * 0.2))], [r * 0.20] * 3, "Rubber", 8, 6)
            self.tube([m @ Vector((-r * 0.3, s * r * 1.2, r * 0.25)), m @ Vector((-r * 0.6, s * r * 2.0, r * 0.2)), m @ Vector((-r * 1.8, s * r * 2.7, r * 0.5))], [r * 0.12] * 3, "Brass", 8, 6)

    def text(self, value, size, thick, mat, m):
        curve = bpy.data.curves.new("t", "FONT"); curve.body = value; curve.size = size; curve.extrude = thick
        curve.align_x = "CENTER"; curve.align_y = "CENTER"; curve.offset = size * 0.022; curve.bevel_depth = thick * 0.3; curve.resolution_u = 4
        obj = bpy.data.objects.new("t", curve); bpy.context.collection.objects.link(obj)
        mesh = bpy.data.meshes.new_from_object(obj.evaluated_get(bpy.context.evaluated_depsgraph_get()))
        self.add([v.co for v in mesh.vertices], [list(p.vertices) for p in mesh.polygons], mat, m=m)
        bpy.data.objects.remove(obj); return self

    def tree(self): return BVHTree.FromPolygons(self.v, self.f)

    def barnacles(self, count, seed, low=0.0, reach=(1, 1), size=(0.028, 0.06), spots=None):
        """Grown onto whatever the part already is, in clusters as in nature."""
        tree, rng = self.tree(), random.Random(seed); box = [min(p.x for p in self.v), max(p.x for p in self.v), min(p.y for p in self.v), max(p.y for p in self.v)]
        homes = spots or [(rng.uniform(box[0], box[1]) * reach[0], rng.uniform(box[2], box[3]) * reach[1]) for _ in range(max(1, count // 6))]
        for i in range(count):
            hx, hy = homes[i % len(homes)]
            hit, n, _, _ = tree.ray_cast(Vector((hx + rng.gauss(0, 0.07), hy + rng.gauss(0, 0.07), 5)), -Z)
            if hit is None: continue
            if n.z < 0: n = -n
            if n.z < 0.12 or hit.z < low: continue
            r = rng.uniform(*size); h = r * rng.uniform(0.8, 1.3); s = rng.random() * 9
            m = aim(hit - n * r * 0.15, (n + Vector((rng.gauss(0, 0.2), rng.gauss(0, 0.2), 0))).normalized())
            wob = lambda k, seg: 1 + 0.10 * math.cos(k * math.tau * 6 / seg) + 0.05 * math.sin(k * 1.7 + s)
            self.lathe([(0, r), (h * 0.55, r * 0.78), (h, r * 0.45), (h * 0.96, r * 0.36), (h * 0.45, r * 0.22), (h * 0.45, 0)], "Barnacle", m, 18, r * 0.06, wob)

    def finish(self):
        """Mesh, convexity of every vertex; the light comes later, when all parts are known."""
        mesh = bpy.data.meshes.new(self.name); mesh.from_pydata([p - self.pivot for p in self.v], [], self.f)
        mesh.update()
        bm = bmesh.new(); bm.from_mesh(mesh); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.faces.ensure_lookup_table(); lids = [bm.faces[i] for i, mat in enumerate(self.m) if mat == "Guard"]
        # The flat underside of a guard confuses the line above; its highest face must look up.
        if lids and max(lids, key=lambda f: f.calc_center_median().z).normal.z < 0: bmesh.ops.reverse_faces(bm, faces=lids)
        bm.to_mesh(mesh)
        bm.verts.ensure_lookup_table(); bm.normal_update(); self.bend = []; self.n = []
        for v in bm.verts:
            total = 0.0
            for e in v.link_edges:
                d = e.other_vert(v).co - v.co; l = max(d.length, 0.004); total += d.dot(v.normal) / (l * l)
            k = total / max(1, len(v.link_edges)); self.bend.append(min(max(0.5 - k * 0.028, 0), 1)); self.n.append(v.normal.copy())
        bm.free(); self.mesh = mesh

    def build(self, mats, nodes, world):
        mesh = self.mesh; used = list(dict.fromkeys(self.m))
        for name in used: mesh.materials.append(mats(name))
        light = [1.0] * len(self.v)
        if self.name not in LIMBS and world is not None:
            for i, (p, n) in enumerate(zip(self.v, self.n)):
                t = n.cross(X if abs(n.x) < 0.8 else Y).normalized(); b = n.cross(t); open_ = 0.0; full = 0.0
                for k in range(14):
                    u = (k + 0.5) / 14; a = k * 2.399963; r = math.sqrt(u); d = t * math.cos(a) * r + b * math.sin(a) * r + n * math.sqrt(1 - u)
                    hit = world.ray_cast(p + n * 0.012, d, 0.6)
                    open_ += 1 if hit[0] is None else min(1, hit[3] / 0.6) ** 0.8; full += 1
                light[i] = open_ / full
        first, second = mesh.uv_layers.new(name="UVMap"), mesh.uv_layers.new(name="Extra")
        for poly, mat in zip(mesh.polygons, self.m):
            poly.material_index = used.index(mat); poly.use_smooth = True
            for loop in poly.loop_indices:
                v = mesh.loops[loop].vertex_index
                first.data[loop].uv = (self.bend[v], light[v]); second.data[loop].uv = self.tip[v]
        mesh.set_sharp_from_angle(angle=math.radians(44))
        obj = bpy.data.objects.new(self.name, mesh); bpy.context.collection.objects.link(obj)
        parent = nodes.get(self.parent)
        obj.location = self.pivot - (parent["pivot"] if parent else Vector())
        if parent: obj.parent = parent["obj"]
        nodes[self.name] = {"obj": obj, "pivot": self.pivot}

def marker(name, at):
    obj = bpy.data.objects.new(name, None); obj.location = at
    bpy.context.collection.objects.link(obj)

# --- anatomy shared by the three animals ----------------------------------------

def feet(rows):
    """rows: (hip x, hip y, hip z, foot x, foot y)."""
    index = 0
    for hx, hy, hz, fx, fy in rows:
        for s in (-1, 1):
            marker(f"Hip_{index}", (hx, s * hy, hz)); marker(f"Foot_{index}", (fx, s * fy, 0)); index += 1

def leg(parts, femur, tibia, tarsus, thick, flat=0.62):
    """Walking leg: a flat meropod, a ridged propodus and a horny dagger for a foot."""
    f = Part("Femur"); t = Part("Tibia"); r = Part("Tarsus"); h = thick
    f.sweep([(-0.03, 0, 0, h * 0.5 * flat, h * 0.6), (femur * 0.12, 0, 0, h * 0.8 * flat, h * 0.95), (femur * 0.5, 0, h * 0.10, h * 1.0 * flat, h * 1.25), (femur * 0.88, 0, 0, h * 0.85 * flat, h * 1.0), (femur, 0, 0, h * 0.62 * flat, h * 0.7)],
            "Limb", 16, 6, rough=0.010, scale=16)
    # A painted guard sits on the thigh like a car's fender.
    def lid(p, ang, t, c):
        low = c.z + h * (0.05 + 0.20 * (2 * t - 1) ** 2)
        return Vector((p.x, p.y, p.z if p.z > low else low + (p.z - low) * 0.06))
    f.sweep([(femur * 0.16, 0, h * 0.06, h * 0.80 * flat, h * 1.0), (femur * 0.18, 0, h * 0.10, h * 1.08 * flat, h * 1.22), (femur * 0.5, 0, h * 0.16, h * 1.20 * flat, h * 1.42), (femur * 0.80, 0, h * 0.08, h * 1.08 * flat, h * 1.22), (femur * 0.82, 0, h * 0.04, h * 0.85 * flat, h * 1.0)], "Guard", 20, 4, power=2.5, shape=lid)
    f.hinge((femur, 0, 0), Y, h * 0.56, h * 0.62)
    t.sweep([(0, 0, 0, h * 0.5, h * 0.52), (tibia * 0.12, 0, 0, h * 0.62, h * 0.74), (tibia * 0.32, 0, 0, h * 0.60, h * 0.72), (tibia * 0.36, 0, 0, h * 0.50, h * 0.58), (tibia * 0.42, 0, 0, h * 0.62, h * 0.76), (tibia * 0.85, 0, 0, h * 0.52, h * 0.62), (tibia, 0, 0, h * 0.40, h * 0.42)],
            "Limb", 14, 5, rough=0.008, scale=18)
    t.hinge((tibia, 0, 0), Y, h * 0.38, h * 0.44, False)
    t.lathe([(-h * 0.10, h * 0.55), (-h * 0.10, h * 0.76), (h * 0.10, h * 0.76), (h * 0.10, h * 0.55)], "Brass", move(tibia * 0.36, 0, 0), 16, h * 0.03)
    r.sweep([(0, 0, 0, h * 0.36, h * 0.40), (tarsus * 0.25, 0, 0, h * 0.42, h * 0.46), (tarsus * 0.7, 0, h * 0.10, h * 0.24, h * 0.27), (tarsus, 0, 0, 0.003, 0.003)], "Limb", 12, 6, tip=(0.45, 0.8))
    for s in (-1, 1):
        for i in range(6): r.tube([(tarsus * (0.12 + i * 0.1), s * h * 0.3, h * 0.2), (tarsus * (0.2 + i * 0.1), s * h * 0.75, h * 0.35)], [0.006, 0.001], "Hair", 5, 1)
    parts += [f, t, r]; marker("Lengths", (femur, tibia, tarsus))

def eyes(parts, at, tall, r, lean=0.25):
    """Armoured sights on short stalks: a slit of light under a heavy brow, each of another make."""
    for s, tag in ((-1, "R"), (1, "L")):
        k = r * (1.0 if s < 0 else 0.82); base = Vector((at[0], s * at[1], at[2])); top = base + Vector((0.05, s * lean * tall, tall * 0.62)); e = Part("Eye" + tag, base, "Body")
        e.hinge(base, Y, r * 0.62, r * 0.80)
        e.tube([base, base.lerp(top, 0.5), top], [r * 0.46, r * 0.40, r * 0.52], "Iron", 14, 4)
        e.lathe([(-0.012, r * 0.44), (-0.012, r * 0.58), (0.012, r * 0.58), (0.012, r * 0.44)], "Brass", aim(base.lerp(top, 0.55), top - base), 18, 0.003)
        m = aim(top + Z * k * 0.30, (1, s * 0.14, -0.12)) @ turn("X", s * 16)       # both sights frown
        e.lathe([(-k * 1.35, 0), (-k * 1.35, k * 0.62), (-k * 0.8, k * 0.98), (k * 0.55, k * 1.02), (k * 0.55, k * 1.16), (k * 0.92, k * 1.16), (k * 0.92, k * 0.92), (k * 0.66, k * 0.86), (k * 0.66, 0)], "Steel", m, 28, k * 0.08)
        e.ball((k * 0.52, 0, 0), (k * 0.36, k * 0.82, k * 0.82), "Lens", 22, 12, m=m)
        e.box((k * 0.74, 0, k * 0.66), (k * 0.34, k * 1.66, k * 0.78), "Iron", k * 0.06, m)
        e.box((k * 0.74, 0, -k * 0.68), (k * 0.34, k * 1.66, k * 0.72), "Iron", k * 0.06, m)
        hood = [(-k * 1.5, -k * 0.7), (-k * 0.9, -k * 1.25), (k * 0.9, -k * 1.25), (k * 2.0, -k * 0.35), (k * 2.0, k * 0.35), (k * 0.9, k * 1.25), (-k * 0.9, k * 1.25), (-k * 1.5, k * 0.7)]
        e.plate(hood, k * 0.22, "Guard", m @ move(0, 0, k * 1.10) @ turn("Y", 9), k * 0.06)
        for t in (-1, 1): e.bolt(m @ Vector((k * 0.2, t * k * 0.8, k * 1.20)), m.to_3x3() @ Z, k * 0.12)
        e.tube([m @ Vector((-k * 1.3, 0, 0)), base.lerp(top, 0.6) + Vector((-r * 1.5, 0, 0)), base + Vector((-r * 1.3, 0, -r * 0.4))], [r * 0.18] * 3, "Rubber", 8, 6)
        parts.append(e)

def antennae(parts, base, points, r, rings=26, mat="Limb"):
    """Long whips made of tiny rings, on three stout joints."""
    for s, tag in ((-1, "R"), (1, "L")):
        k = lambda p: Vector((p[0], p[1] * s, p[2])); a = Part("Antenna" + tag, k(base), "Body")
        a.ball(k(base), (r * 2.6,) * 3, mat, 12, 8)
        track = catmull([tuple(k(p)) for p in [base] + points], rings // len(points) + 1); n = len(track) - 1
        a.sweep([(*p, r * (1.9 if i < n * 0.14 else 1.0) * (1 - 0.82 * i / n) * (1.12 if i % 2 else 0.90),) * 1 + (r * (1.9 if i < n * 0.14 else 1.0) * (1 - 0.82 * i / n) * (1.12 if i % 2 else 0.90),) for i, p in enumerate(track)], mat, 8, 2)
        parts.append(a)

def mouth(parts, at, wide, tall):
    """The busy little legs around the mouth never rest."""
    for s, tag in ((-1, "R"), (1, "L")):
        b = Vector((at[0], s * wide * 0.55, at[2])); q = Part("Mouth" + tag, b, "Body")
        q.sweep([(*b, wide * 0.30, wide * 0.16), (b.x + 0.05, b.y, b.z - tall * 0.35, wide * 0.42, wide * 0.18), (b.x + 0.04, b.y - s * wide * 0.1, b.z - tall * 0.75, wide * 0.32, wide * 0.15), (b.x + 0.07, b.y - s * wide * 0.25, b.z - tall, wide * 0.10, wide * 0.08)], "Limb", 14, 5, up=X, rough=0.005, scale=16)
        q.tube([(b.x + 0.04, b.y + s * wide * 0.35, b.z), (b.x + 0.12, b.y + s * wide * 0.5, b.z - tall * 0.3), (b.x + 0.16, b.y + s * wide * 0.2, b.z - tall * 0.7)], [wide * 0.09, wide * 0.07, 0.002], "Limb", 8, 5)
        parts.append(q)

def arm(part, points, radii, spines=True):
    """Upper joints of the arm that carries a claw or a socket."""
    for i in range(len(points) - 1):
        a, b = Vector(points[i]), Vector(points[i + 1]); r0, r1 = radii[i], radii[i + 1]; d = (b - a).normalized()
        part.hinge(a, (0, 0.1, 1), r0 * 0.72, r0 * 0.80)
        # A hydraulic ram along every bone.
        out = Z.cross(d).normalized() * (1 if a.y > 0 else -1) * r0 * 0.98; ra, rb = a.lerp(b, 0.12) + out + Z * r0 * 0.3, a.lerp(b, 0.92) + out * (r1 / r0) + Z * r1 * 0.3
        part.tube([ra, ra.lerp(rb, 0.55)], [r0 * 0.16] * 2, "Iron", 12, 2); part.tube([ra.lerp(rb, 0.5), rb], [r0 * 0.09] * 2, "Edge", 10, 2)
        for e in (ra, rb): part.ball(e, (r0 * 0.17,) * 3, "Brass", 10, 6)
        part.sweep([(*a.lerp(b, 0.04), r0 * 0.62, r0 * 0.66), (*a.lerp(b, 0.25), r0 * 0.95, r0 * 1.0), (*a.lerp(b, 0.65), r1 * 1.12, r1 * 1.15), (*a.lerp(b, 0.95), r1 * 1.0, r1 * 1.0), (*a.lerp(b, 1.05), r1 * 0.78, r1 * 0.78)], "Limb", 20, 5, rough=0.016, scale=11)
        if spines:
            side = Z.cross(d).normalized() * (1 if a.y > 0 else -1)
            for t, z in ((0.45, 0.7), (0.72, 0.5), (0.88, 0.8)):
                p = a.lerp(b, t) - side * r1 * 0.6 + Z * r1 * z; part.spike(p, p + (d * 0.5 - side * 0.4 + Z * 0.8) * r1 * 0.55, r1 * 0.24, "Limb", 8, True)
    part.hinge(points[-1], (0, 0.1, 1), radii[-1] * 0.72, radii[-1] * 0.80)

def claw(parts, wrist, yaw, roll, long, wide, thick, fingers=0.48, teeth="round", paint="Limb", hook=1.0, s=1):
    """Palm with the fixed finger, and the movable one on a hinge. Built flat along X, then turned into place."""
    m = aim(wrist, X) @ turn("Z", yaw) @ turn("X", roll); q = Part("ClawL", wrist, "ArmL"); L, W, T = long, wide, thick; g = 1 - fingers
    dark = (1 - fingers * 0.62, 1 - fingers * 0.30)
    q.sweep([(0.0, 0, 0, W * 0.22, T * 0.40), (L * 0.07, 0, 0, W * 0.48, T * 0.72), (L * g * 0.45, 0.0, 0, W * 0.95, T * 1.0), (L * g * 0.85, W * 0.10, 0, W * 0.92, T * 0.98), (L * (g + 0.08), W * 0.42, 0, W * 0.56, T * 0.80),
             (L * (g + fingers * 0.45), W * 0.62, 0, W * 0.32, T * 0.55), (L * (g + fingers * 0.8), W * 0.50, 0, W * 0.20, T * 0.36), (L * 0.985, W * (0.50 - 0.32 * hook), 0, W * 0.05, T * 0.10)],
            paint, 36, 9, power=2.3, rough=0.020, scale=8, tip=dark, m=m)
    # Armour over the palm and a row of blades along its outer edge.
    def lid(p, ang, t, c):
        low = T * 0.18
        return Vector((p.x, p.y, p.z if p.z > low else low + (p.z - low) * 0.05))
    q.sweep([(L * 0.10, 0, 0, W * 0.46, T * 0.80), (L * 0.13, 0, 0, W * 0.66, T * 0.98), (L * g * 0.5, 0.0, 0, W * 0.92, T * 1.16), (L * g * 0.88, W * 0.08, 0, W * 0.88, T * 1.12), (L * g * 1.02, W * 0.14, 0, W * 0.70, T * 1.02), (L * g * 1.05, W * 0.16, 0, W * 0.56, T * 0.80)], "Guard", 32, 5, power=2.6, shape=lid, m=m)
    tree = q.tree(); up = (m.to_3x3() @ Z).normalized()
    for x, y in ((0.36, 0.40), (0.36, -0.40), (0.84, 0.45), (0.84, -0.25)):
        hit, n, _, _ = tree.ray_cast(m @ Vector((L * g * x, W * y, T * 4)), -up)
        if hit is None: continue
        if n.dot(up) < 0: n = -n
        q.lathe([(-0.01, W * 0.10), (W * 0.02, W * 0.10), (W * 0.03, W * 0.07), (W * 0.07, W * 0.045), (W * 0.07, 0)], "Steel", aim(hit, n), 14, W * 0.01)
    for i in range(4):
        x = L * (g * (0.42 + i * 0.22)); y = W * (0.86 + 0.10 * min(i, 2)); q.sweep([(x - W * 0.16, y, 0, 0.004, T * 0.16), (x, y, 0, W * 0.10, T * 0.14), (x + W * 0.16, y + W * 0.20, 0, W * 0.06, T * 0.09), (x + W * 0.34, y + W * 0.40, 0, 0.002, 0.002)], "Edge", 10, 4, m=m)
    hinge = Vector((L * (g - 0.02), -W * 0.50, 0)); h = Part("ThumbL", m @ hinge, "ClawL")
    h.hinge(m @ hinge, m.to_3x3() @ Z, W * 0.27, T * 0.66)
    h.sweep([(hinge.x - W * 0.05, hinge.y, 0, W * 0.24, T * 0.55), (L * (g + fingers * 0.18), -W * 0.72, 0, W * 0.30, T * 0.62), (L * (g + fingers * 0.5), -W * 0.72, 0, W * 0.25, T * 0.48), (L * (g + fingers * 0.8), -W * 0.44, 0, W * 0.17, T * 0.32), (L * 0.97, -W * (0.30 - 0.18 * hook), 0, W * 0.04, T * 0.08)],
            paint, 28, 8, power=2.2, rough=0.014, scale=9, tip=(0.42, 0.74), m=m)
    n = 6 if teeth == "round" else 11
    for i in range(n):
        t = 0.12 + 0.72 * i / (n - 1); x = L * (g + fingers * t); r = W * (0.105 if teeth == "round" else 0.055) * (1.15 - 0.6 * t)
        inner = W * (0.42 + 0.72 * math.sin(math.pi * min(t * 1.1, 1)) * 0.28) - W * (0.42 - 0.15 * t) * 0.92
        lower = -W * (0.46 + 0.03 * math.sin(math.pi * t)) if t < 0.55 else -W * (0.46 - (t - 0.55) * 0.55)
        if teeth == "round":
            q.ball((x, inner, 0), (r * 1.2, r * 1.1, T * 0.30), "Horn", 12, 8, m=m); h.ball((x + r * 0.9, lower, 0), (r * 1.2, r * 1.1, T * 0.28), "Horn", 12, 8, m=m)
        else:
            q.sweep([(x, inner + r, 0, r * 0.9, T * 0.18), (x + r * 0.3, inner - r * 0.6, 0, r * 0.45, T * 0.09), (x + r * 0.6, inner - r * 1.8, 0, 0.002, 0.002)], "Horn", 8, 3, m=m)
            h.sweep([(x, lower - r, 0, r * 0.9, T * 0.18), (x + r * 0.3, lower + r * 0.6, 0, r * 0.45, T * 0.09), (x + r * 0.6, lower + r * 1.6, 0, 0.002, 0.002)], "Horn", 8, 3, m=m)
    parts += [q, h]
    return q, h, m

def socket(parts, points, radii, way=(1, 0, 0)):
    """The right claw is long gone; what is left is a bayonet for tools."""
    a = Part("ArmR", points[0], "Body"); arm(a, points, radii); r = radii[-1]; m = aim(points[-1], way)
    a.lathe([(-r * 0.5, 0), (-r * 0.5, r * 1.05), (r * 0.25, r * 1.12), (r * 0.25, r * 1.42), (r * 0.62, r * 1.42), (r * 0.62, r * 1.12), (r * 1.25, r * 1.12), (r * 1.25, r * 0.80), (r * 0.70, r * 0.74), (r * 0.70, 0)], "Steel", m, 36, 0.010)
    a.lathe([(r * 0.76, r * 1.10), (r * 0.76, r * 1.17), (r * 0.96, r * 1.17), (r * 0.96, r * 1.10)], "Lamp", m, 36, 0.004)
    for k in range(6):
        c = math.tau * k / 6; a.bolt(m @ Vector((r * 0.62, math.cos(c) * r * 1.28, math.sin(c) * r * 1.28)), m.to_3x3() @ X, r * 0.10)
    a.tube([m @ Vector((-r * 0.2, 0, r * 1.05)), Vector(points[-1]) + Vector((-r * 1.6, 0, r * 1.9)), Vector(points[-2]) + Vector((0, 0, r * 1.5)), Vector(points[-2]).lerp(Vector(points[0]), 0.6) + Vector((0, 0, r * 0.9))], [r * 0.17] * 4, "Rubber", 8, 7)
    parts.append(a); marker("MountClaw", m @ Vector((r * 0.72, 0, 0)))

def saddle(shell, x, size=0.17):
    """Steel plate bolted to the shell; tools for the back snap onto it."""
    tree = shell.tree(); top = max(tree.ray_cast(Vector((x + dx, dy, 5)), -Z)[0].z for dx in (-size, 0, size) for dy in (-size, 0, size) if tree.ray_cast(Vector((x + dx, dy, 5)), -Z)[0])
    z = top + 0.012; shell.box((x, 0, z), (size * 2.1, size * 2.0, 0.035), "Steel", 0.010)
    for s in (-1, 1):
        shell.box((x, s * size * 0.82, z + 0.035), (size * 1.7, size * 0.20, 0.05), "Steel", 0.010)
        shell.box((x, s * size * 0.55, z + 0.022), (size * 1.2, size * 0.10, 0.012), "Lamp", 0.003)
        for t in (-1, 1):
            p = Vector((x + t * size * 0.86, s * size * 1.0, z)); shell.bolt(p + Z * 0.016, Z, 0.022)
            hit = tree.ray_cast(Vector((x + t * size * 1.25, s * size * 1.35, 5)), -Z)[0]
            if hit: shell.tube([p, p.lerp(hit, 0.6) + Z * 0.02, hit - Z * 0.02], [0.022, 0.022, 0.026], "Steel", 8, 4)
    marker("MountBack", (x, 0, z + 0.03))

def tail(parts, joints, widths, heights, mat="Paint", pleura=0.5, fan=0.34, fan_wide=1.0):
    """Overlapping plates, each on its own hinge, and the fan at the end."""
    parent = "Body"
    for i in range(len(joints) - 1):
        a, b = Vector(joints[i]), Vector(joints[i + 1]); long = (a - b).length; m = aim(a, b - a); q = Part(f"Tail{i}", a, parent); parent = q.name; w, h = widths[i], heights[i]
        # In this frame X runs backwards and Z stays up, so it is mirrored in Y only.
        def plate(p, ang, t, c, w=w, h=h, long=long):
            low = max(0, -math.sin(ang) + 0.05); out = abs(math.cos(ang)); flap = math.exp(-((math.sin(ang) + 0.34) / 0.24) ** 2) * pleura * h
            return p - Z * flap * 1.0 - X * flap * -0.35 * t + Vector((0, math.copysign(flap * 0.10, p.y), 0))
        q.sweep([(-long * 0.10, 0, 0, w * 0.86, h * 0.86), (long * 0.10, 0, 0, w * 0.95, h * 0.95), (long * 0.20, 0, 0, w * 0.93, h * 0.93), (long * 0.30, 0, 0, w * 1.0, h * 1.0), (long * 0.92, 0, 0, w * 1.02, h * 1.02), (long * 1.12, 0, 0, w * 1.0, h * 1.0), (long * 1.14, 0, 0, w * 0.90, h * 0.90)],
                mat, 48, 5, power=2.15, rough=0.008, scale=9, shape=plate, m=m)
        q.sweep([(-long * 0.06, 0, -h * 0.12, w * 0.8, h * 0.72), (long * 1.02, 0, -h * 0.12, w * 0.78, h * 0.70)], "Belly", 24, 4, m=m)
        for s in (-1, 1):       # swimmerets
            q.sweep([(long * 0.5, s * w * 0.45, -h * 0.75, 0.035, 0.012), (long * 0.6, s * w * 0.55, -h * 1.15, 0.045, 0.012), (long * 0.75, s * w * 0.55, -h * 1.45, 0.012, 0.005)], "Limb", 10, 4, m=m)
        # A raked blade on every ridge, rivets along the front edge.
        q.sweep([(long * 0.30, 0, h * 0.92, 0.018, h * 0.10), (long * 0.70, 0, h * 1.02, 0.022, h * 0.14), (long * 1.05, 0, h * 1.22, 0.012, h * 0.08), (long * 1.32, 0, h * 1.38, 0.002, 0.002)], "Iron", 10, 5, m=m)
        for s in (-1, 1):
            for ang in (28, 62):
                c = math.radians(90 - s * ang); at = Vector((long * 0.42, math.cos(c) * w * 1.01, math.sin(c) * h * 1.01)); q.lathe([(-0.006, 0.019), (0.003, 0.019), (0.004, 0.013), (0.010, 0.009), (0.011, 0)], "Steel", m @ aim(at, (0, math.cos(c), math.sin(c))), 12, 0.002)
        parts.append(q)
    a, b = Vector(joints[-1]), Vector(joints[-1]) + (Vector(joints[-1]) - Vector(joints[-2])).normalized() * fan
    q = Part("Fan", a, parent); m = aim(a, b - a); w = widths[-1]
    def blade(angle, long, wide, z, mat):
        k = m @ move(0, 0, z) @ turn("Z", angle)
        ribs = lambda p, ang, t, c: p + Z * (0.012 * math.cos((p.y - c.y) / max(wide, 0.01) * 9) * math.sin(math.pi * t))
        q.sweep([(-0.02, 0, 0, wide * 0.35, 0.030), (long * 0.25, 0, 0.012, wide * 0.72, 0.030), (long * 0.62, 0, 0.010, wide * 1.0, 0.022), (long * 0.9, 0, -0.012, wide * 0.86, 0.012), (long, 0, -0.024, wide * 0.42, 0.005)], mat, 32, 7, power=2.4, shape=ribs, m=k)
        for i in range(13):
            t = (i / 12 - 0.5) * 2; edge = math.sqrt(max(0, 1 - (t * 0.86) ** 2)); q.tube([k @ Vector((long * (0.80 + 0.17 * edge), t * wide * 0.80, -0.015)), k @ Vector((long * (0.88 + 0.24 * edge), t * wide * 0.92, -0.035))], [0.006, 0.001], "Hair", 5, 1)
    blade(0, fan * 1.0, w * 0.42 * fan_wide, 0.02, mat)
    for s in (-1, 1): blade(s * 30, fan * 1.05, w * 0.46 * fan_wide, 0.0, "Limb"); blade(s * 58, fan * 1.0, w * 0.44 * fan_wide, -0.025, "Limb")
    parts.append(q)

def shorts(parts, sections, m=None):
    """What a knocked-out crustacean would rather nobody saw."""
    b = Part("Shorts", (0, 0, 0), "Body"); b.sweep(sections, "Cloth", 40, 6, power=2.2, rough=0.012, scale=7, m=m); parts.append(b)

# --- the crew ----------------------------------------------------------------------

def crab():
    p = []; mid = Vector((-0.02, 0, 0.50))
    body = Part("Body")
    body.ball(mid + Vector((0, 0, -0.02)), (0.46, 0.70, 0.20), "Flesh", 40, 20)
    for i in range(4):
        for s in (-1, 1): body.ball((0.30 - i * 0.22, s * (0.56 + (0.06 if i in (1, 2) else 0)), 0.42), (0.13, 0.15, 0.11), "Belly", 16, 10)
    p.append(body)
    def edge(a):
        """Outline of a brown crab: a broad oval with a pie-crust rim and teeth between the eyes."""
        c, s = math.cos(a), math.sin(a); r = 1 / math.sqrt((c / (0.56 if c > 0 else 0.50)) ** 2 + (s / 0.88) ** 2)
        front = max(0, c); side = abs(s)
        crust = 0.022 * abs(math.sin(a * 17)) ** 0.6 * min(1, front * 3.2) * min(1, side * 2.6)
        brow = 0.045 * math.exp(-(s / 0.30) ** 4) * (1 if c > 0 else 0) + (0.030 * abs(math.cos(a * 11)) if c > 0 and side < 0.30 else 0)
        notch = -0.050 * math.exp(-((side - 0.40) / 0.055) ** 2) * (1 if c > 0 else 0)
        return r + crust + brow + notch
    def relief(x, y, r):
        """The regions every crab shell is divided into, with grooves between them."""
        b = lambda cx, cy, wx, wy, h: h * math.exp(-((x - cx) / wx) ** 2 - ((abs(y) - cy) / wy) ** 2)
        z = b(0.18, 0.15, 0.20, 0.15, 0.040) + b(0.05, 0.48, 0.24, 0.17, 0.052) + b(-0.20, 0.0, 0.13, 0.15, 0.040) + b(-0.24, 0.40, 0.16, 0.16, 0.030) + b(0.30, 0.44, 0.10, 0.14, 0.026)
        return z * 0.8 + lumps(Vector((x, y, 0)), 5.0, 0.006)
    sh = Part("Shell", (-0.30, 0, 0.60), "Body"); n, rows = 192, 30; top, low = [], []
    for i in range(rows + 1):
        f = math.sin(i / rows * math.pi / 2); t, u = [], []
        for k in range(n):
            a = k * math.tau / n; e = edge(a) * max(f, 0.004); x, y = math.cos(a) * e, math.sin(a) * e
            t.append(mid + Vector((x, y, 0.255 * (1 - f ** 2.6) ** 0.62 + (relief(x, y, f) if f < 0.995 else 0))))
            u.append(mid + Vector((x * 0.97, y * 0.97, -0.13 * (1 - f ** 3) ** 0.6 - 0.010)))
        top.append(t); low.append(u)
    sh.rings(top, "Paint", cap=False); sh.rings([top[-1], [q.lerp(r, 0.5) + (q - mid).normalized() * 0.012 for q, r in zip(top[-1], low[-1])], low[-1]], "Paint", cap=False)
    sh.rings(list(reversed(low[14:])), "Belly", cap=False)
    for s in (-1, 1):
        for i in range(9):
            a = s * (0.62 + i * 0.125); e = edge(a); d = Vector((math.cos(a), math.sin(a), 0)); at = mid + d * (e - 0.02); sh.spike(at, at + d * (0.12 if i % 2 else 0.17) + Vector((0.07, 0, 0.03)), 0.036, "Iron", 8)
    sh.rivets([(0.30, 0.0), (0.33, 0.20), (0.16, 0.22), (-0.10, 0.22), (-0.36, 0.17), (0.25, 0.32), (0.20, 0.50), (0.10, 0.68), (-0.32, 0.36), (-0.24, 0.62), (-0.41, 0.0)], 0.015)
    sh.core((0.53, 0, 0.44), 0.085)
    sh.barnacles(9, 5, 0.55, spots=[(-0.20, 0.74), (-0.38, -0.24)])
    for s in (-1, 1): sh.tube([(0.40, s * 0.36, 0.56), (0.56, s * 0.40, 0.60), (0.76, s * 0.34, 0.70)], [0.055, 0.040, 0.002], "Iron", 10, 5); sh.lathe([(-0.02, 0.05), (-0.02, 0.066), (0.02, 0.062), (0.02, 0.045)], "Brass", aim((0.50, s * 0.385, 0.585), (0.16, s * 0.03, 0.04)), 18, 0.004)
    saddle(sh, -0.04); p.append(sh)
    eyes(p, (0.50, 0.16, 0.57), 0.20, 0.082, 0.2)
    antennae(p, (0.55, 0.09, 0.50), [(0.68, 0.13, 0.55), (0.80, 0.20, 0.62)], 0.011, 16)
    mouth(p, (0.50, 0, 0.36), 0.13, 0.14)
    a = Part("ArmL", (0.36, 0.52, 0.44), "Body"); arm(a, [(0.36, 0.52, 0.44), (0.52, 0.86, 0.50), (0.70, 0.78, 0.50)], [0.13, 0.15, 0.14]); p.append(a)
    claw(p, (0.72, 0.77, 0.50), -17, 24, 0.86, 0.30, 0.20, 0.46, "round")
    socket(p, [(0.36, -0.52, 0.44), (0.46, -0.82, 0.48), (0.62, -0.78, 0.50)], [0.12, 0.13, 0.115])
    leg(p, 0.46, 0.42, 0.30, 0.088)
    feet([(0.22, 0.60, 0.42, 0.42, 1.24), (0.02, 0.66, 0.42, 0.10, 1.34), (-0.18, 0.62, 0.42, -0.28, 1.28), (-0.34, 0.50, 0.42, -0.66, 1.04)])
    shorts(p, [(-0.42, 0, 0.48, 0.30, 0.10), (-0.36, 0, 0.48, 0.50, 0.19), (-0.10, 0, 0.48, 0.74, 0.225), (0.08, 0, 0.48, 0.73, 0.22), (0.10, 0, 0.48, 0.70, 0.20)])
    return p

def carapace(sh, sections, rostrum, teeth, groove, side_groove=0.4):
    """Head and chest under one shell, with the groove behind the head and the horn between the eyes."""
    def shape(p, a, t, c):
        cut = 0.030 * math.exp(-((p.x - groove - 0.20 * abs(math.cos(a)) ** 2) / 0.022) ** 2) * (1 if math.sin(a) > -0.3 else 0)
        crest = 0.014 * math.exp(-(p.y / 0.018) ** 2) * (1 if math.sin(a) > 0 else 0)
        grain = lumps(p, 5, 0.005)
        d = (p - c); d = d.normalized() if d.length > 1e-5 else Z
        return p + d * (grain - cut) + Z * crest
    sh.sweep(sections, "Paint", 72, 9, power=2.15, shape=shape)
    a, b = Vector(rostrum[0]), Vector(rostrum[1])
    sh.sweep([(*a, 0.09, 0.045), (*a.lerp(b, 0.4), 0.055, 0.036), (*a.lerp(b, 0.8), 0.026, 0.022), (*b, 0.002, 0.002)], "Paint", 16, 6, tip=(0.6, 0.95))
    for i in range(teeth):
        q = a.lerp(b, 0.12 + 0.70 * i / max(1, teeth - 1))
        for s in (-1, 1): sh.spike(q + Vector((0, s * 0.03, 0.01)), q + Vector((0.055, s * 0.06, 0.035)), 0.016, "Paint", 6, True)

def lobster():
    p = []; body = Part("Body")
    body.sweep([(-0.42, 0, 0.42, 0.20, 0.15), (-0.2, 0, 0.42, 0.27, 0.21), (0.15, 0, 0.43, 0.28, 0.21), (0.45, 0, 0.45, 0.17, 0.13), (0.55, 0, 0.45, 0.08, 0.07)], "Flesh", 32, 6)
    for i in range(4):
        for s in (-1, 1): body.ball((0.22 - i * 0.17, s * 0.20, 0.32), (0.09, 0.10, 0.09), "Belly", 14, 8)
    p.append(body)
    sh = Part("Shell", (-0.40, 0, 0.55), "Body")
    carapace(sh, [(-0.50, 0, 0.44, 0.24, 0.19), (-0.47, 0, 0.44, 0.31, 0.255), (-0.40, 0, 0.44, 0.335, 0.28), (-0.10, 0, 0.45, 0.36, 0.30), (0.18, 0, 0.45, 0.335, 0.28), (0.40, 0, 0.455, 0.25, 0.22), (0.54, 0, 0.47, 0.15, 0.14), (0.60, 0, 0.48, 0.05, 0.05)],
             [(0.46, 0, 0.60), (0.86, 0, 0.68)], 4, 0.02)
    for s in (-1, 1):
        for x, y, z in ((0.44, 0.17, 0.58), (0.30, 0.25, 0.60), (0.34, 0.31, 0.47)): sh.spike((x, s * y, z), (x + 0.09, s * (y + 0.035), z + 0.045), 0.026, "Paint", 8, True)
    sh.rivets([(0.17, 0.10), (0.17, 0.22), (-0.03, 0.24), (-0.42, 0.10), (-0.42, 0.22), (0.30, 0.0), (0.36, 0.13)], 0.013)
    sh.core((0.58, 0, 0.44), 0.052)
    sh.barnacles(6, 8, 0.55, spots=[(-0.34, -0.23)])
    saddle(sh, -0.20, 0.155); p.append(sh)
    eyes(p, (0.50, 0.13, 0.55), 0.13, 0.060, 0.7)
    antennae(p, (0.60, 0.13, 0.46), [(0.80, 0.24, 0.62), (0.95, 0.60, 0.95), (0.62, 1.02, 1.12), (0.05, 1.22, 0.98)], 0.021, 60)
    mouth(p, (0.52, 0, 0.42), 0.10, 0.20)
    a = Part("ArmL", (0.36, 0.24, 0.38), "Body"); arm(a, [(0.36, 0.24, 0.38), (0.56, 0.56, 0.43), (0.80, 0.52, 0.45)], [0.095, 0.115, 0.12]); p.append(a)
    q, h, m = claw(p, (0.83, 0.51, 0.45), -10, 18, 0.92, 0.215, 0.13, 0.54, "sharp", hook=0.8)
    for i in range(5): q.spike(m @ Vector((0.12 + i * 0.075, -0.17 - 0.02 * math.sin(i), 0.02)), m @ Vector((0.17 + i * 0.075, -0.265, 0.05)), 0.026, "Limb", 8, True)
    socket(p, [(0.36, -0.24, 0.38), (0.50, -0.54, 0.43), (0.70, -0.50, 0.46)], [0.095, 0.11, 0.105])
    leg(p, 0.40, 0.42, 0.26, 0.058)
    feet([(0.20, 0.24, 0.34, 0.46, 0.96), (0.03, 0.26, 0.34, 0.10, 1.08), (-0.14, 0.26, 0.34, -0.28, 1.04), (-0.31, 0.24, 0.34, -0.66, 0.90)])
    tail(p, [(-0.44, 0, 0.46), (-0.60, 0, 0.475), (-0.76, 0, 0.465), (-0.91, 0, 0.425), (-1.05, 0, 0.36), (-1.16, 0, 0.28)], [0.315, 0.31, 0.295, 0.27, 0.24, 0.215], [0.24, 0.235, 0.22, 0.195, 0.165, 0.14], fan=0.36, fan_wide=1.12)
    shorts(p, [(-0.46, 0, 0.42, 0.21, 0.16), (-0.40, 0, 0.42, 0.262, 0.20), (-0.15, 0, 0.42, 0.30, 0.235), (0.02, 0, 0.42, 0.305, 0.235), (0.04, 0, 0.42, 0.28, 0.21)])
    return p

def shrimp():
    p = []; body = Part("Body")
    body.sweep([(-0.36, 0, 0.55, 0.17, 0.17), (-0.12, 0, 0.54, 0.23, 0.21), (0.18, 0, 0.52, 0.23, 0.20), (0.42, 0, 0.52, 0.14, 0.12), (0.52, 0, 0.52, 0.06, 0.06)], "Flesh", 32, 6)
    for i in range(4):
        for s in (-1, 1): body.ball((0.24 - i * 0.15, s * 0.15, 0.40), (0.075, 0.085, 0.08), "Belly", 14, 8)
    p.append(body)
    sh = Part("Shell", (-0.36, 0, 0.66), "Body")
    carapace(sh, [(-0.44, 0, 0.57, 0.20, 0.20), (-0.41, 0, 0.57, 0.26, 0.26), (-0.33, 0, 0.565, 0.285, 0.29), (-0.08, 0, 0.55, 0.30, 0.295), (0.20, 0, 0.535, 0.27, 0.26), (0.40, 0, 0.535, 0.19, 0.18), (0.52, 0, 0.54, 0.10, 0.10), (0.57, 0, 0.545, 0.03, 0.03)],
             [(0.44, 0, 0.66), (0.72, 0, 0.72)], 3, 0.04)
    sh.rivets([(0.17, 0.08), (0.17, 0.18), (-0.01, 0.20), (-0.36, 0.08), (-0.36, 0.19), (0.28, 0.0), (0.33, 0.10)], 0.012)
    sh.core((0.555, 0, 0.52), 0.048)
    sh.barnacles(5, 13, 0.66, spots=[(-0.28, 0.17)])
    saddle(sh, -0.14, 0.15); p.append(sh)
    eyes(p, (0.47, 0.12, 0.62), 0.17, 0.076, 0.45)
    antennae(p, (0.54, 0.09, 0.52), [(0.76, 0.20, 0.72), (0.90, 0.52, 1.12), (0.52, 0.90, 1.34), (-0.12, 1.12, 1.20), (-0.60, 1.18, 0.86)], 0.017, 70)
    mouth(p, (0.48, 0, 0.48), 0.085, 0.20)
    a = Part("ArmL", (0.32, 0.20, 0.46), "Body"); arm(a, [(0.32, 0.20, 0.46), (0.44, 0.52, 0.48), (0.62, 0.54, 0.50)], [0.085, 0.11, 0.13], False); p.append(a)
    # The pistol: a swollen barrel of a claw, whose thumb slams shut like a hammer.
    q, h, m = claw(p, (0.64, 0.54, 0.50), -14, 34, 1.02, 0.27, 0.245, 0.36, "round", hook=0.7)
    q.lathe([(-0.05, 0.27), (-0.05, 0.305), (0.05, 0.305), (0.05, 0.27)], "Steel", m @ move(0.34, 0.01, 0) @ Matrix.Diagonal((1, 1.0, 0.86, 1)), 40, 0.010)
    q.bolt(m @ Vector((0.34, 0.0, 0.258)), m.to_3x3() @ Z, 0.034)
    h.lathe([(-0.10, 0.0), (-0.10, 0.052), (0.10, 0.052), (0.10, 0.0)], "Steel", m @ move(0.66, -0.15, 0) @ turn("Y", 90) @ Matrix.Diagonal((2.0, 1, 1, 1)), 20, 0.008)
    socket(p, [(0.32, -0.20, 0.46), (0.42, -0.46, 0.48), (0.60, -0.46, 0.51)], [0.075, 0.09, 0.095])
    leg(p, 0.40, 0.46, 0.24, 0.044)
    feet([(0.18, 0.17, 0.44, 0.40, 0.86), (0.02, 0.18, 0.44, 0.06, 0.98), (-0.14, 0.18, 0.44, -0.28, 0.92)])
    tail(p, [(-0.38, 0, 0.60), (-0.55, 0, 0.67), (-0.74, 0, 0.68), (-0.90, 0, 0.60), (-1.00, 0, 0.47), (-1.05, 0, 0.32)], [0.265, 0.27, 0.255, 0.225, 0.19, 0.155], [0.245, 0.25, 0.235, 0.20, 0.165, 0.13], pleura=0.62, fan=0.36, fan_wide=1.45)
    shorts(p, [(-0.40, 0, 0.55, 0.18, 0.17), (-0.34, 0, 0.55, 0.215, 0.20), (-0.12, 0, 0.54, 0.25, 0.23), (0.04, 0, 0.53, 0.255, 0.23), (0.06, 0, 0.53, 0.23, 0.21)])
    return p

# --- modules: from a garage sale, bigger than the animals would like --------------------
# A claw module points along +X from its mount, a back module stands on it.

def collar(b, r=0.105):
    b.lathe([(-0.02, 0), (-0.02, r * 0.72), (0.06, r * 0.72), (0.06, r * 1.25), (0.12, r * 1.25), (0.12, 0)], "Steel", None, 32, 0.008)

def saw():
    b = Part("Body"); collar(b)
    b.box((0.24, 0, 0.02), (0.30, 0.25, 0.27), "Plastic", 0.045)
    b.box((0.15, 0, 0.17), (0.16, 0.18, 0.10), "Dark", 0.03)
    for i in range(5): b.box((0.19 + i * 0.032, 0.128, 0.02), (0.014, 0.02, 0.15), "Dark", 0.004)
    b.lathe([(0, 0), (0, 0.085), (0.035, 0.085), (0.035, 0.05), (0.05, 0.05), (0.05, 0)], "Dark", aim((0.24, -0.12, 0.03), (0, -1, 0)), 24, 0.008)
    b.tube([(0.12, 0.02, 0.10), (0.16, 0.02, 0.32), (0.32, 0.02, 0.34), (0.38, 0.02, 0.12)], [0.028] * 4, "Dark", 12, 7)
    b.lathe([(0, 0.035), (0.07, 0.035), (0.07, 0.022), (0.02, 0.022)], "Steel", aim((0.12, 0.13, 0.08), (-0.5, 1, 0.4)), 16, 0.005)
    x0, x1, r = 0.36, 1.10, 0.088
    outline = [(x0, -r * 0.8)] + [(x0 + (x1 - x0) * i / 8, -r * (0.8 + 0.2 * i / 8)) for i in range(1, 9)] + [(x1 + math.sin(a) * r * 1.05, -math.cos(a) * r) for a in [math.pi * k / 14 for k in range(1, 14)]] + [(x1 - (x1 - x0) * i / 8, r * (1.0 - 0.2 * i / 8)) for i in range(0, 9)]
    # The bar lies on its side, so that it is broad when seen from above.
    b.plate(outline, 0.034, "Steel", move(0, 0, 0.0) @ turn("X", 24))
    for x in (0.55, 0.75, 0.95): b.lathe([(-0.02, 0), (-0.02, 0.026), (0.02, 0.026), (0.02, 0)], "Dark", turn("X", 24) @ aim((x, 0, 0), Z), 14, 0.004)
    q = Part("Chain", (0, 0, 0), "Body"); track = []
    long = 2 * (x1 - x0) + math.pi * r; count = 34
    def at(d):
        d %= long
        if d < x1 - x0: return Vector((x0 + d, -r, 0)), X
        d -= x1 - x0
        if d < math.pi * r: a = d / r; return Vector((x1 + math.sin(a) * r, -math.cos(a) * r, 0)), Vector((math.cos(a), math.sin(a), 0))
        d -= math.pi * r; return Vector((x1 - d, r, 0)), -X
    for i in range(count):
        c, t = at(i * long / count); out = Vector((t.y, -t.x, 0)); m = turn("X", 24) @ Matrix((t, out, t.cross(out))).transposed().to_4x4(); m.translation = turn("X", 24) @ c
        q.box((0, 0.012, 0), (long / count * 0.82, 0.030, 0.050), "Iron", 0.005, m)
        if i % 2 == 0: q.plate([(-0.022, 0.02), (0.026, 0.02), (0.030, 0.075), (0.012, 0.062), (-0.018, 0.034)], 0.040, "Edge", m, 0.004)
    return [b, q]

def harpoon():
    b = Part("Body"); collar(b)
    b.lathe([(0.08, 0), (0.08, 0.10), (0.20, 0.125), (0.42, 0.125), (0.44, 0.10), (0.92, 0.088), (0.92, 0.112), (0.99, 0.112), (0.99, 0.062), (0.80, 0.058), (0.80, 0)], "Brass", None, 32, 0.010)
    for x in (0.52, 0.66, 0.80): b.lathe([(x - 0.018, 0.09), (x - 0.018, 0.112), (x + 0.018, 0.112), (x + 0.018, 0.09)], "Steel", None, 28, 0.005)
    d = aim((0.30, 0.0, 0.17), Y); b.lathe([(-0.13, 0), (-0.13, 0.125), (-0.10, 0.125), (-0.10, 0.06), (0.10, 0.06), (0.10, 0.125), (0.13, 0.125), (0.13, 0)], "Steel", d, 28, 0.007)
    for i in range(9): b.lathe([(-0.094 + i * 0.0205, 0.05), (-0.084 + i * 0.0205, 0.102 - 0.006 * (i % 2)), (-0.074 + i * 0.0205, 0.05)], "Rope", d, 24, 0.004)
    b.box((0.26, 0, -0.15), (0.07, 0.05, 0.16), "Dark", 0.015, turn("Y", 12))
    b.lathe([(0, 0.05), (0, 0.062), (0.10, 0.062), (0.10, 0.05)], "Lamp", move(0.22, 0, 0) @ Matrix.Diagonal((1, 2.05, 2.05, 1)), 28, 0.004)
    q = Part("Spear", (0.92, 0, 0), "Body")
    q.lathe([(0.55, 0), (0.55, 0.030), (1.16, 0.030), (1.16, 0)], "Steel", None, 14, 0.004)
    head = [(1.12, -0.030), (1.02, -0.165), (1.16, -0.115), (1.42, 0.0), (1.16, 0.115), (1.02, 0.165), (1.12, 0.030)]
    q.plate(head, 0.045, "Edge", turn("X", 20), 0.008); q.plate([(x, y * 0.62) for x, y in head], 0.040, "Edge", turn("X", 110), 0.008)
    q.lathe([(1.10, 0), (1.10, 0.05), (1.18, 0.05), (1.18, 0)], "Brass", None, 18, 0.006)
    return [b, q]

def battery():
    b = Part("Body"); b.box((0, 0, 0.155), (0.52, 0.36, 0.27), "Dark", 0.022); b.box((0, 0, 0.315), (0.54, 0.38, 0.06), "Plastic", 0.016)
    for i in range(7): b.box((-0.215 + i * 0.0717, 0, 0.14), (0.020, 0.378, 0.21), "Dark", 0.006)
    for i in range(3): b.lathe([(0, 0), (0, 0.032), (0.022, 0.032), (0.022, 0)], "Dark", aim((-0.13 + i * 0.13, 0, 0.345), Z), 18, 0.006)
    for s, mat in ((-1, "Red"), (1, "Dark")):
        b.lathe([(0, 0), (0, 0.045), (0.085, 0.036), (0.085, 0)], "Edge", aim((0.17, s * 0.115, 0.34), Z), 20, 0.006)
        b.box((0.17, s * 0.115, 0.405), (0.15, 0.10, 0.065), mat, 0.018, None); b.box((0.12, s * 0.135, 0.45), (0.20, 0.045, 0.035), mat, 0.012, move(0, 0, 0) @ turn("Y", -4))
        b.tube([(0.10, s * 0.115, 0.42), (-0.10, s * 0.20, 0.50), (-0.30, s * 0.23, 0.30), (-0.30, s * 0.20, 0.02)], [0.028] * 4, mat, 10, 8)
    # Charge windows on both long sides and a bolt on the lid: this is where the light comes from.
    for s in (-1, 1): b.box((0, s * 0.188, 0.17), (0.34, 0.012, 0.10), "Glow", 0.005)
    b.plate([(-0.02, 0.13), (-0.12, -0.02), (-0.03, -0.02), (-0.06, -0.14), (0.08, 0.03), (-0.01, 0.03), (0.04, 0.13)], 0.022, "Glow", move(-0.03, 0, 0.352) @ turn("Z", -90), 0.004)
    return [b]

def weight():
    b = Part("Body"); rows = [(0.0, 0.250, 0.205), (0.03, 0.262, 0.215), (0.24, 0.215, 0.172), (0.275, 0.190, 0.150), (0.285, 0.12, 0.10)]
    b.sweep([(0, 0, z, w, h) for z, w, h in rows], "Iron", 40, 5, up=X, power=5.0, rough=0.006, scale=10)
    b.lathe([(0, 0.13), (0, 0.10), (0.05, 0.075), (0.09, 0.07), (0.09, 0)], "Iron", aim((0, 0, 0.27), Z), 24, 0.01)
    ring = []
    for i in range(41):
        a = i * math.tau / 40; ring.append(Vector((0, math.sin(a) * 0.125, 0.455 + math.cos(a) * 0.105)))
    b.sweep([(*q, 0.040, 0.040) for q in ring], "Iron", 14, 1, up=X, rough=0.005, scale=14)
    for s in (-1, 1): b.text("50 KG", 0.135, 0.010, "Edge", move(0, 0, 0) @ Matrix.Translation((s * 0.232, 0, 0.135)) @ turn("Z", 90 * s) @ turn("X", 80.5))
    return [b]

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

def hermit():
    """Lives in a drum of sprats. The drum is the shell: it pops off like one."""
    p = []; body = Part("Body")
    body.sweep([(-0.50, 0, 0.52, 0.10, 0.10), (-0.30, 0, 0.46, 0.20, 0.18), (0.0, 0, 0.42, 0.26, 0.20), (0.26, 0, 0.42, 0.24, 0.18), (0.44, 0, 0.44, 0.13, 0.12)], "Flesh", 32, 6)
    # Head and shoulders stay outside, under a small riveted bonnet.
    def lid(q, ang, t, c): return q if q.z > c.z - 0.02 else Vector((q.x, q.y, c.z - 0.02 + (q.z - c.z) * 0.1))
    body.sweep([(0.02, 0, 0.47, 0.24, 0.16), (0.08, 0, 0.47, 0.31, 0.22), (0.26, 0, 0.47, 0.30, 0.21), (0.42, 0, 0.47, 0.21, 0.16), (0.50, 0, 0.47, 0.10, 0.08)], "Guard", 40, 6, power=2.5, shape=lid)
    body.rivets([(0.12, 0.0), (0.12, 0.16), (0.32, 0.17), (0.40, 0.0)], 0.014)
    for i in range(3):
        for s in (-1, 1): body.ball((0.26 - i * 0.18, s * 0.22, 0.34), (0.09, 0.10, 0.09), "Belly", 14, 8)
    body.core((0.50, 0, 0.42), 0.058); p.append(body)
    sh = Part("Shell", (-0.60, 0, 0.50), "Body"); r = 0.40; m = aim((0.10, 0, 0.60), (-1, 0, 0.16)); long = 0.92
    dent = lambda k, seg: 1 - 0.035 * math.exp(-((k - seg * 0.13) / (seg * 0.035)) ** 2) - 0.05 * math.exp(-((k - seg * 0.62) / (seg * 0.05)) ** 2)
    ribs = []
    for i in range(23): ribs.append((0.03 + i * (long - 0.06) / 22, r + (0.014 if i % 2 and 4 < i < 18 else 0.0)))
    sh.lathe([(0.10, r * 0.70), (0.0, r * 0.78), (0.0, r)] + ribs + [(long, r), (long, r * 0.90), (long - 0.03, r * 0.88), (long - 0.03, 0)], "Paint", m, 72, 0.006, dent)
    for x in (0.0, long * 0.36, long * 0.68, long): sh.lathe([(x - 0.022, r * 0.98), (x - 0.022, r * 1.055), (x + 0.022, r * 1.055), (x + 0.022, r * 0.98)], "Steel", m, 72, 0.006)
    # Its lid, bent open, with a saw-toothed edge.
    teeth = lambda k, seg: 1 + 0.03 * (1 if k % 4 < 2 else 0)
    sh.lathe([(-0.008, 0), (-0.008, r * 0.92), (0.008, r * 0.92), (0.008, 0)], "Edge", aim(m @ Vector((-0.10, 0, r * 1.42)), (-0.72, 0.10, 0.60)), 64, 0.003, teeth)
    sh.tube([m @ Vector((0.0, 0, r * 0.98)), m @ Vector((-0.03, 0, r * 1.10)), m @ Vector((-0.06, 0, r * 1.2))], [0.05, 0.05, 0.05], "Edge", 8, 3)
    for s in (-1, 1):
        sh.text("ŠPROTY", 0.17, 0.006, "Edge", m @ Matrix.Translation((long * 0.52, -s * r * 1.055, 0.0)) @ turn("Z", 180 if s < 0 else 0) @ turn("X", 90))
        sh.tube([m @ Vector((long * 0.9, s * r * 0.7, r * 0.75)), m @ Vector((long + 0.10, s * r * 0.72, r * 0.95)), m @ Vector((long + 0.24, s * r * 0.70, r * 1.35))], [0.045] * 3, "Rust", 12, 5)
        sh.lathe([(0, 0.05), (0, 0.062), (0.05, 0.062), (0.05, 0.036), (0.0, 0.034)], "Steel", aim(m @ Vector((long + 0.23, s * r * 0.70, r * 1.32)), (-0.2, 0, 1)), 16, 0.004)
    sh.bolt(m @ Vector((long - 0.02, 0, r * 0.45)), m.to_3x3() @ X, 0.05); sh.barnacles(12, 5, 0.62, spots=[(-0.62, 0.26), (-0.40, -0.30)])
    saddle(sh, -0.32, 0.15); p.append(sh)
    eyes(p, (0.38, 0.13, 0.64), 0.26, 0.074, 0.3)
    antennae(p, (0.48, 0.10, 0.48), [(0.70, 0.26, 0.60), (0.86, 0.52, 0.80), (0.92, 0.80, 0.86)], 0.014, 36)
    mouth(p, (0.46, 0, 0.36), 0.11, 0.17)
    a = Part("ArmL", (0.30, 0.28, 0.42), "Body"); arm(a, [(0.30, 0.28, 0.42), (0.44, 0.62, 0.46), (0.64, 0.58, 0.46)], [0.11, 0.135, 0.13]); p.append(a)
    q, h, k = claw(p, (0.66, 0.57, 0.46), -14, 26, 0.74, 0.29, 0.19, 0.44, "round")
    socket(p, [(0.30, -0.28, 0.42), (0.40, -0.58, 0.45), (0.58, -0.56, 0.47)], [0.10, 0.115, 0.105])
    leg(p, 0.42, 0.42, 0.28, 0.074)
    feet([(0.20, 0.27, 0.38, 0.40, 1.02), (0.02, 0.28, 0.38, 0.02, 1.14), (-0.14, 0.26, 0.38, -0.42, 1.06)])
    # Without the drum there is only a soft curled tail left.
    b = Part("Shorts", (0, 0, 0), "Body")
    b.sweep([(-0.02, 0, 0.44, 0.24, 0.20), (-0.18, 0, 0.47, 0.265, 0.24), (-0.38, 0, 0.52, 0.24, 0.23), (-0.44, 0, 0.54, 0.20, 0.19)], "Cloth", 36, 6, power=2.2, rough=0.012, scale=7)
    b.sweep([(-0.42, 0, 0.53, 0.20, 0.19), (-0.60, 0.06, 0.60, 0.16, 0.15), (-0.70, 0.18, 0.70, 0.11, 0.10), (-0.64, 0.30, 0.78, 0.07, 0.06), (-0.54, 0.32, 0.78, 0.03, 0.03)], "Flesh", 24, 6, rough=0.01); p.append(b)
    return p

def boxer():
    """A mantis shrimp that stands up straight. The left arm is a piston with a hammer."""
    p = []; body = Part("Body")
    body.sweep([(-0.40, 0, 0.44, 0.17, 0.13), (-0.12, 0, 0.47, 0.20, 0.16), (0.12, 0, 0.60, 0.19, 0.16), (0.26, 0, 0.80, 0.15, 0.14), (0.34, 0, 0.94, 0.09, 0.09)], "Flesh", 32, 6)
    for i in range(3):
        for s in (-1, 1): body.ball((-0.02 - i * 0.16, s * 0.14, 0.38), (0.08, 0.09, 0.08), "Belly", 14, 8)
    p.append(body)
    sh = Part("Shell", (-0.36, 0, 0.52), "Body")
    def ridge(q, a, t, c):
        k = 0.016 * math.exp(-((math.cos(a) - 0.35) / 0.10) ** 2) + 0.016 * math.exp(-((math.cos(a) + 0.35) / 0.10) ** 2)
        return q + (q - c).normalized() * ((k if math.sin(a) > 0 else 0) + lumps(q, 5, 0.004)) if (q - c).length > 1e-5 else q
    sh.sweep([(-0.44, 0, 0.45, 0.19, 0.15), (-0.41, 0, 0.455, 0.25, 0.20), (-0.30, 0, 0.47, 0.27, 0.22), (-0.08, 0, 0.52, 0.275, 0.225), (0.10, 0, 0.64, 0.26, 0.215), (0.22, 0, 0.80, 0.23, 0.19), (0.32, 0, 0.95, 0.18, 0.15), (0.38, 0, 1.03, 0.08, 0.07)], "Paint", 64, 8, power=2.3, shape=ridge)
    # Collar plates open like the hood of a cobra.
    for s in (-1, 1):
        q = [(-0.02, 0), (0.12, 0.05), (0.20, 0.22), (0.10, 0.36), (-0.06, 0.40), (-0.12, 0.22)]
        sh.plate([(x, y * s) for x, y in q], 0.035, "Guard", move(0.12, s * 0.16, 0.76) @ turn("Y", -52) @ turn("X", s * 18), 0.012)
        sh.spike((0.08, s * 0.36, 0.90), (0.00, s * 0.60, 1.04), 0.030, "Iron", 8); sh.spike((-0.02, s * 0.33, 0.78), (-0.12, s * 0.52, 0.86), 0.026, "Iron", 8)
        sh.bolt((0.13, s * 0.24, 0.87), (-0.6, 0, 0.8), 0.022)
    sh.spike((0.34, 0, 1.04), (0.52, 0, 1.13), 0.045, "Iron", 8)
    sh.rivets([(-0.38, 0.0), (-0.38, 0.14), (-0.14, 0.12), (-0.02, 0.0)], 0.013); sh.core((0.36, 0, 0.72), 0.060)
    sh.barnacles(4, 21, 0.55, spots=[(-0.32, -0.16)]); saddle(sh, -0.22, 0.145); p.append(sh)
    eyes(p, (0.34, 0.12, 1.00), 0.17, 0.084, 0.55)
    antennae(p, (0.42, 0.07, 0.94), [(0.60, 0.18, 1.12), (0.66, 0.44, 1.36), (0.40, 0.66, 1.44)], 0.015, 44)
    mouth(p, (0.36, 0, 0.88), 0.085, 0.18)
    a = Part("ArmL", (0.24, 0.20, 0.66), "Body"); arm(a, [(0.24, 0.20, 0.66), (0.20, 0.52, 0.56), (0.44, 0.56, 0.74)], [0.095, 0.12, 0.125], False); p.append(a)
    # Forearm: a gun barrel of a piston. The hammer is its own part and slams.
    w = Vector((0.45, 0.56, 0.75)); m = aim(w, (1, -0.10, 0.02)); q = Part("ClawL", w, "ArmL")
    q.sweep([(-0.04, 0, 0, 0.09, 0.09), (0.05, 0, 0, 0.145, 0.15), (0.26, 0, 0, 0.165, 0.17), (0.44, 0, 0, 0.130, 0.135), (0.48, 0, 0, 0.10, 0.10)], "Limb", 32, 7, rough=0.014, m=m)
    q.lathe([(0.10, 0.165), (0.10, 0.195), (0.17, 0.195), (0.17, 0.165)], "Steel", m, 36, 0.008); q.lathe([(0.32, 0.150), (0.32, 0.185), (0.40, 0.185), (0.40, 0.140)], "Brass", m, 36, 0.008)
    for i in range(5): q.spike(m @ Vector((0.06 + i * 0.08, -0.12, 0.10)), m @ Vector((0.10 + i * 0.08, -0.20, 0.19)), 0.022, "Edge", 8)
    for k in range(3):
        c = math.radians(60 + 120 * k); q.tube([m @ Vector((0.12, math.cos(c) * 0.18, math.sin(c) * 0.18)), m @ Vector((0.46, math.cos(c) * 0.15, math.sin(c) * 0.15))], [0.022] * 2, "Edge", 10, 2)
    h = Part("ThumbL", m @ Vector((0.42, 0, 0)), "ClawL")
    h.lathe([(0.08, 0), (0.08, 0.055), (0.62, 0.055), (0.62, 0)], "Edge", m, 24, 0.004)
    h.lathe([(0.56, 0), (0.56, 0.12), (0.60, 0.20), (0.66, 0.225), (0.80, 0.225), (0.87, 0.19), (0.90, 0.10), (0.90, 0)], "Plastic", m, 36, 0.016)
    h.lathe([(0.63, 0.215), (0.63, 0.24), (0.68, 0.24), (0.68, 0.215)], "Steel", m, 36, 0.006)
    for k in range(5):
        c = math.tau * k / 5; h.lathe([(0, 0.045), (0.03, 0.04), (0.06, 0.018), (0.065, 0)], "Edge", m @ move(0.88, math.cos(c) * 0.115, math.sin(c) * 0.115), 16, 0.006)
    p += [q, h]
    socket(p, [(0.24, -0.20, 0.66), (0.22, -0.48, 0.54), (0.44, -0.50, 0.58)], [0.085, 0.105, 0.105])
    leg(p, 0.38, 0.42, 0.24, 0.046)
    feet([(0.04, 0.16, 0.42, 0.34, 0.82), (-0.10, 0.18, 0.40, 0.0, 0.96), (-0.26, 0.18, 0.38, -0.36, 0.90)])
    tail(p, [(-0.40, 0, 0.45), (-0.57, 0, 0.44), (-0.74, 0, 0.42), (-0.91, 0, 0.39), (-1.07, 0, 0.35), (-1.20, 0, 0.30)], [0.265, 0.285, 0.30, 0.30, 0.285, 0.26], [0.185, 0.175, 0.165, 0.155, 0.14, 0.125], pleura=0.42, fan=0.40, fan_wide=1.30)
    shorts(p, [(-0.44, 0, 0.44, 0.18, 0.14), (-0.38, 0, 0.45, 0.215, 0.175), (-0.14, 0, 0.48, 0.24, 0.20), (0.0, 0, 0.54, 0.235, 0.195), (0.03, 0, 0.56, 0.21, 0.17)])
    return p

def magnet():
    b = Part("Body"); collar(b); b.lathe([(0.10, 0), (0.10, 0.10), (0.30, 0.10), (0.30, 0)], "Dark", None, 24, 0.01)
    for i in range(7): b.lathe([(0.115 + i * 0.026, 0.09), (0.127 + i * 0.026, 0.128), (0.139 + i * 0.026, 0.09)], "Brass", None, 28, 0.003)
    path = [(0.92, -0.255), (0.62, -0.255)] + [(0.60 - math.cos(a) * 0.255, -math.sin(a) * 0.255) for a in [math.pi / 2 - math.pi * k / 10 for k in range(11)]] + [(0.62, 0.255), (0.92, 0.255)]
    b.sweep([(x, y, 0, 0.085, 0.085) for x, y in path], "Red", 20, 3, power=5.0)
    for s in (-1, 1):
        b.box((1.00, s * 0.255, 0), (0.20, 0.180, 0.180), "Edge", 0.016); b.box((0.895, s * 0.255, 0), (0.03, 0.19, 0.19), "Dark", 0.008)
        b.text("+" if s > 0 else "−", 0.17, 0.006, "Edge", move(0.70, s * 0.255, 0.088) @ turn("Z", -90))
        b.tube([(0.20, s * 0.10, 0.06), (0.34, s * 0.24, 0.14), (0.52, s * 0.30, 0.09)], [0.020] * 3, "Rubber", 8, 6)
    return [b]

def bubble():
    """A soap tank, a bellows and the ring everybody knows."""
    b = Part("Body"); collar(b)
    b.lathe([(0.10, 0), (0.10, 0.10), (0.14, 0.155), (0.36, 0.155), (0.40, 0.10), (0.40, 0)], "Plastic", None, 32, 0.012)
    b.lathe([(0.18, 0.150), (0.18, 0.162), (0.32, 0.162), (0.32, 0.150)], "Soap", None, 32, 0.003)
    for i in range(5): b.lathe([(0.40 + i * 0.045, 0.07), (0.4225 + i * 0.045, 0.115), (0.445 + i * 0.045, 0.07)], "Rubber", None, 28, 0.004)
    b.lathe([(0.62, 0.05), (0.62, 0.075), (0.74, 0.060), (0.74, 0.04)], "Brass", None, 24, 0.006)
    # The ring lies almost flat, so that it can be told from above.
    ring = [Vector((0.98 + math.cos(a) * 0.25, math.sin(a) * 0.25, 0)) for a in [math.tau * k / 40 for k in range(41)]]; k = turn("Y", -26)
    lift = lambda q: Vector((0.74, 0, 0)) + (k.to_3x3() @ (q - Vector((0.74, 0, 0))))
    b.sweep([(*lift(q), 0.034, 0.034) for q in ring], "Brass", 14, 1)
    for i in range(20):
        a = math.tau * i / 20; q = Vector((0.98 + math.cos(a) * 0.285, math.sin(a) * 0.285, 0)); b.ball(lift(q), (0.018,) * 3, "Edge", 8, 6)
    b.lathe([(-0.003, 0), (-0.003, 0.225), (0.003, 0.225), (0.003, 0)], "Film", aim(lift(Vector((0.98, 0, 0))), k.to_3x3() @ Z), 40, 0.001)
    b.tube([(0.16, 0, 0.15), (0.20, 0, 0.30), (0.34, 0, 0.30), (0.40, 0, 0.12)], [0.025] * 4, "Steel", 10, 7)
    return [b]

def rocket():
    b = Part("Body"); b.box((0, 0, 0.05), (0.34, 0.40, 0.09), "Steel", 0.014)
    for s in (-1, 1):
        m = aim((0.30, s * 0.165, 0.24), (-1, 0, -0.10))
        b.lathe([(-0.14, 0), (-0.08, 0.06), (0.0, 0.118), (0.10, 0.135), (0.46, 0.135), (0.52, 0.10), (0.52, 0)], "Plastic", m, 32, 0.012)
        b.lathe([(0.16, 0.130), (0.16, 0.146), (0.21, 0.146), (0.21, 0.130)], "Steel", m, 32, 0.005); b.lathe([(0.36, 0.130), (0.36, 0.146), (0.41, 0.146), (0.41, 0.130)], "Steel", m, 32, 0.005)
        b.lathe([(0.50, 0.06), (0.52, 0.075), (0.68, 0.145), (0.70, 0.145), (0.66, 0.12), (0.56, 0.06), (0.56, 0)], "Iron", m, 32, 0.006)
        b.lathe([(0.565, 0), (0.565, 0.055), (0.63, 0.085), (0.635, 0)], "Ember", m, 24, 0.004)
        b.plate([(0, 0), (-0.26, 0), (-0.40, 0.20), (-0.26, 0.20)], 0.026, "Edge", move(-0.02, s * 0.28, 0.24) @ turn("X", 0 if s > 0 else 180) @ turn("X", 25), 0.006)
    b.plate([(0.02, 0), (-0.28, 0), (-0.42, 0.24), (-0.28, 0.24)], 0.028, "Edge", move(0.02, 0, 0.26) @ turn("X", 90), 0.006)
    b.tube([(0.20, 0.0, 0.10), (0.36, 0.0, 0.20), (0.26, 0.10, 0.34)], [0.022] * 3, "Rubber", 8, 6); return [b]

def armor():
    """Bricks that go off when somebody runs into them."""
    b = Part("Body"); b.box((0, 0, 0.05), (0.54, 0.62, 0.07), "Iron", 0.016)
    for ix in range(3):
        for iy in range(3):
            x, y = (ix - 1) * 0.185, (iy - 1) * 0.205; k = move(x, y, 0.155 - 0.045 * (abs(ix - 1) + abs(iy - 1))) @ turn("Y", (ix - 1) * 24) @ turn("X", -(iy - 1) * 24)
            b.box((0, 0, 0), (0.165, 0.185, 0.15), "Plastic" if (ix + iy) % 2 == 0 else "Dark", 0.018, k, 0.86)
            b.lathe([(0, 0.060), (0.03, 0.055), (0.05, 0.036), (0.17, 0.002)], "Edge", k @ aim((0, 0, 0.07), Z), 14, 0.006)
    for s in (-1, 1):
        b.box((0, s * 0.325, 0.10), (0.42, 0.018, 0.06), "Ember", 0.005)
        for t in (-1, 1): b.bolt((t * 0.23, s * 0.27, 0.085), Z, 0.026)
    return [b]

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

def garage():
    """A lift, a gantry with lamps and a rack for spare modules (the game hangs them on Peg_n)."""
    b = Part("Body")
    b.lathe([(0, 0), (0, 1.72), (0.12, 1.72), (0.16, 1.62), (0.16, 0)], "Concrete", aim((0, 0, -0.06), Z), 6, 0.03)
    b.lathe([(0, 1.44), (0.13, 1.44), (0.13, 1.30), (0.10, 1.28), (0.10, 0)], "Steel", aim((0, 0, 0.10), Z), 6, 0.014)
    for i in range(9):       # grating
        y = (i - 4) * 0.25; long = 2 * min(1.22, (1.27 - abs(y) * 0.5) if abs(y) < 1.1 else 0.6)
        b.box((0, y, 0.205), (long * 0.92, 0.10, 0.035), "Iron", 0.008)
    for k in range(6):
        a = k * math.tau / 6 + math.tau / 12; c, d = math.cos(a), math.sin(a)
        b.box((1.36, 0, 0.17), (0.10, 0.62, 0.05), "Lamp", 0.012, turn("Z", math.degrees(a)))
        for o in (-0.52, 0.52): b.bolt((c * 1.46 - d * o, d * 1.46 + c * o, 0.09), Z, 0.04)
    wall = 2.15
    for s in (-1, 1):        # posts from ship girders
        x = s * 2.75
        b.box((x, wall, 1.75), (0.09, 0.34, 3.6), "Rust", 0.015)
        for o in (-1, 1): b.box((x, wall + o * 0.17, 1.75), (0.32, 0.05, 3.6), "Rust", 0.012)
        b.box((x, wall, 0.06), (0.62, 0.62, 0.12), "Iron", 0.02)
        for i in range(7): b.bolt((x + 0.10 * (-1) ** i, wall - 0.195, 0.4 + i * 0.45), -Y, 0.03)
        b.tube([(x, wall - 0.05, 2.55), (x - s * 0.45, wall - 0.05, 3.05), (x - s * 0.8, wall - 0.05, 3.42)], [0.05] * 3, "Rust", 8, 3)
    b.box((0, wall, 3.45), (6.1, 0.09, 0.34), "Rust", 0.015)
    for o in (-1, 1): b.box((0, wall, 3.45 + o * 0.17), (6.1, 0.32, 0.05), "Rust", 0.012)
    for x in (-1.5, 0.0, 1.5):     # lamps under the beam
        b.tube([(x, wall - 0.05, 3.3), (x, wall - 0.35, 3.22), (x, wall - 0.5, 3.02)], [0.03] * 3, "Rubber", 8, 5)
        m = aim((x, wall - 0.5, 3.04), (0, -0.25, -1))
        b.lathe([(-0.02, 0.06), (0.06, 0.09), (0.22, 0.27), (0.24, 0.27), (0.20, 0.22), (0.10, 0.1), (0.10, 0)], "Steel", m, 28, 0.008)
        b.lathe([(0.11, 0.0), (0.11, 0.13), (0.19, 0.10), (0.22, 0)], "Lamp", m, 20, 0.01)
    for i in range(6):       # corrugated back wall, one sheet missing
        if i == 4: continue
        x = -2.15 + i * 0.86; b.box((x, wall + 0.12, 1.55), (0.83, 0.03, 2.7), "Iron", 0.006)
        for k in range(5): b.box((x - 0.32 + k * 0.16, wall + 0.09, 1.55), (0.06, 0.05, 2.66), "Iron", 0.014)
    b.box((0, wall - 0.03, 2.42), (4.9, 0.07, 0.10), "Steel", 0.012); b.box((0, wall - 0.03, 1.18), (4.9, 0.07, 0.10), "Steel", 0.012)
    pegs = [(-1.75, 1.95), (-0.55, 1.95), (0.65, 1.95), (1.85, 1.95)]
    for x, z in pegs:
        for o in (-0.22, 0.22): b.tube([(x + o, wall, z - 0.12), (x + o, wall - 0.30, z - 0.12), (x + o, wall - 0.36, z - 0.04)], [0.024] * 3, "Steel", 8, 3)
    for i in range(6):       # spanners, from big to small
        x, long = -2.1 + i * 0.24, 0.62 - i * 0.06; m = move(x, wall - 0.09, 1.12 - long * 0.5) @ turn("X", 90)
        b.box((0, 0, 0), (0.050, long * 0.72, 0.022), "Edge", 0.008, m)
        for e in (-1, 1):
            w = 0.075 - i * 0.004
            b.plate([(-w, -0.02), (-w * 1.05, w), (-w * 0.55, w * 1.7), (-w * 0.45, w * 0.55), (w * 0.45, w * 0.55), (w * 0.55, w * 1.7), (w * 1.05, w), (w, -0.02), (0, -w * 0.7)], 0.03, "Edge", m @ turn("Z", 0 if e > 0 else 180) @ move(0, long * 0.40, 0), 0.005)
    for x, r, teeth, mat in ((1.2, 0.30, 18, "Brass"), (1.72, 0.20, 12, "Steel")):     # spare gears
        cog = lambda k, seg, n=teeth: 1.0 if (k * n // seg * 2 + (1 if (k * n % seg) * 2 < seg else 0)) % 2 else 0.86
        b.lathe([(-0.035, r * 0.3), (-0.035, r), (0.035, r), (0.035, r * 0.3), (-0.035, r * 0.3)], mat, aim((x, wall - 0.10, 0.80), -Y), teeth * 6, 0.004, cog)
        b.lathe([(-0.055, r * 0.24), (-0.055, r * 0.42), (0.055, r * 0.42), (0.055, r * 0.24)], mat, aim((x, wall - 0.10, 0.80), -Y), 24, 0.006)
    for i in range(13):      # hanging chain with a hook
        c = Vector((2.25, wall - 0.55, 3.2 - i * 0.105)); way = X if i % 2 else Y
        b.sweep([(*(c + way * math.sin(k * math.tau / 12) * 0.035 + Z * math.cos(k * math.tau / 12) * 0.068), 0.014, 0.014) for k in range(13)], "Iron", 8, 1, up=Z.cross(way))
    b.tube([(2.25, wall - 0.55, 1.86), (2.25, wall - 0.55, 1.72), (2.35, wall - 0.55, 1.60), (2.27, wall - 0.55, 1.50), (2.16, wall - 0.55, 1.56)], [0.03, 0.04, 0.045, 0.035, 0.012], "Steel", 10, 5)
    for s in (-1, 1): b.tube([(s * 1.2, 0.9, 0.05), (s * 1.7, 1.3, 0.04), (s * 1.5, 1.8, 0.05), (s * 2.5, 2.0, 0.3)], [0.045] * 4, "Rubber", 10, 8)
    for i, (x, z) in enumerate(pegs): marker(f"Peg_{i}", (x, wall - 0.27, z))
    return [b]

def robot(torch):
    """Bones point along +X: Upper 1.30 long, Fore 1.15, Head 0.42 to its tip."""
    b = Part("Body"); b.lathe([(0, 0), (0, 0.36), (0.10, 0.36), (0.14, 0.28), (0.34, 0.24), (0.36, 0)], "Iron", aim((0, 0, -0.02), Z), 28, 0.014)
    for k in range(6): b.bolt((math.cos(k * math.tau / 6) * 0.31, math.sin(k * math.tau / 6) * 0.31, 0.08), Z, 0.026)
    t = Part("Turret", (0, 0, 0.34), "Body"); t.lathe([(0, 0), (0, 0.23), (0.14, 0.23), (0.16, 0)], "Plastic", aim((0, 0, 0.34), Z), 28, 0.014)
    for s in (-1, 1): t.box((0, s * 0.155, 0.62), (0.26, 0.06, 0.36), "Plastic", 0.02)
    t.hinge((0, 0, 0.68), Y, 0.13, 0.22)
    u = Part("Upper", (0, 0, 0.68), "Turret")
    u.box((0.65, 0, 0.68), (1.16, 0.17, 0.20), "Plastic", 0.03); u.box((0.65, 0, 0.68), (0.66, 0.185, 0.08), "Dark", 0.012)
    u.lathe([(0, 0), (0, 0.055), (0.62, 0.055), (0.62, 0.028), (1.0, 0.028), (1.0, 0)], "Steel", aim((0.12, 0, 0.83), (1, 0, -0.02)), 16, 0.006)
    u.hinge((1.30, 0, 0.68), Y, 0.115, 0.17)
    f = Part("Fore", (1.30, 0, 0.68), "Upper")
    f.lathe([(0.08, 0), (0.08, 0.10), (0.30, 0.105), (0.34, 0.075), (1.0, 0.055), (1.05, 0.075), (1.08, 0)], "Plastic", aim((1.30, 0, 0.68), X), 24, 0.012)
    f.tube([(1.40, 0.10, 0.76), (1.75, 0.13, 0.86), (2.15, 0.10, 0.80), (2.42, 0.05, 0.72)], [0.022] * 4, "Rubber", 8, 6); f.hinge((2.45, 0, 0.68), Y, 0.075, 0.10)
    h = Part("Head", (2.45, 0, 0.68), "Fore")
    if torch:
        m = aim((2.45, 0, 0.68), X); h.lathe([(0.05, 0), (0.05, 0.06), (0.20, 0.06), (0.22, 0.045), (0.34, 0.035), (0.42, 0.014), (0.42, 0)], "Brass", m, 18, 0.006)
        h.box((2.58, 0, 0.75), (0.16, 0.07, 0.07), "Dark", 0.012)
    else:
        h.lathe([(0.04, 0), (0.04, 0.09), (0.12, 0.10), (0.14, 0)], "Iron", aim((2.45, 0, 0.68), X), 18, 0.008)
        for s in (-1, 1): h.sweep([(2.56, s * 0.05, 0.68, 0.030, 0.045), (2.66, s * 0.15, 0.68, 0.030, 0.045), (2.80, s * 0.15, 0.68, 0.024, 0.040), (2.88, s * 0.07, 0.68, 0.014, 0.030)], "Steel", 10, 5, power=4.0)
    return [b, t, u, f, h]

MODELS = {
    "hermit": hermit, "boxer": boxer, "magnet": magnet, "bubble": bubble, "rocket": rocket, "armor": armor,
    "basalt": basalt, "basalt_b": lambda: basalt(8, 1.5), "vent": vent, "anemone": anemone, "drums": drums, "engine": engine, "ribs": ribs,
    "garage": garage, "robot_torch": lambda: robot(True), "robot_grip": lambda: robot(False),
    "crab": crab, "shrimp": shrimp, "lobster": lobster, "saw": saw, "harpoon": harpoon, "battery": battery, "weight": weight,
    "charger": charger, "crate": crate, "reef": reef, "stone_a": lambda: rock(1), "stone_b": lambda: rock(4, 0.62), "stone_c": lambda: rock(7, 1.3, 0.7), "pebble": lambda: rock(9, 0.6, 0.3),
    "coral_a": lambda: coral_branch(1), "coral_b": lambda: coral_branch(6, "CoralC"), "coral_brain": coral_brain, "sponge": sponge,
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
