"""The kit everything is built from: sweeps, lathes, blades, and armour plates laid over a body.

X = forward, Y = side (+ is left), Z = up. Every vertex carries what the shader needs to look used:
UV  = (how convex the surface is, how much light reaches it)   edges lose paint, corners collect dirt
UV2 = (how far towards the coloured tip, position along the part)
"""
import math, random
import bpy, bmesh
from mathutils import Vector, Matrix, noise
from mathutils.bvhtree import BVHTree

X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
LIMBS = ("Femur", "Tibia", "Tarsus", "Nipper")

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

    def hinge(self, at, way, r, wide, brass=True, drum="Iron"):
        """A machined joint: dark drum, brass band and caps with a bolt."""
        m = aim(at, way, X if abs(Vector(way).normalized().x) < 0.8 else Z); w = wide
        self.lathe([(-w, 0), (-w, r * 0.66), (-w * 0.80, r * 0.70), (-w * 0.80, r), (w * 0.80, r), (w * 0.80, r * 0.70), (w, r * 0.66), (w, 0)], drum, m, 18, r * 0.10)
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
        self.sheet = {}
        for verts, faces, uv, _ in getattr(self, "stickers", []):
            for i, one in enumerate(uv): self.sheet[len(self.v) + i] = one
            self.add(verts, faces, "Decal")
        self.stickers = []
        mesh = bpy.data.meshes.new(self.name); mesh.from_pydata([p - self.pivot for p in self.v], [], self.f)
        mesh.update()
        bm = bmesh.new(); bm.from_mesh(mesh); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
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
                first.data[loop].uv = self.sheet.get(v) or (self.bend[v], light[v]); second.data[loop].uv = self.tip[v]
        mesh.set_sharp_from_angle(angle=math.radians(44))
        obj = bpy.data.objects.new(self.name, mesh); bpy.context.collection.objects.link(obj)
        parent = nodes.get(self.parent)
        obj.location = self.pivot - (parent["pivot"] if parent else Vector())
        if parent: obj.parent = parent["obj"]
        nodes[self.name] = {"obj": obj, "pivot": self.pivot}

def marker(name, at):
    obj = bpy.data.objects.new(name, None); obj.location = at
    bpy.context.collection.objects.link(obj)


# --- armour: plates laid over a body, with gaps between them ----------------------------

def track(points, u):
    """Smooth value along control points, u from 0 to 1."""
    n = len(points) - 1; k = min(max(u, 0.0), 1.0) * n; i = min(int(k), n - 1); t = k - i
    a, b, c, d = points[max(0, i - 1)], points[i], points[i + 1], points[min(n, i + 2)]
    return tuple(0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - w) * t * t + (-p + 3 * q - 3 * r + w) * t ** 3) for p, q, r, w in zip(a, b, c, d))

class Hull:
    """A body one can lay plates on. u runs along it 0..1, v around it in degrees: 0 left, 90 top, 180 right."""
    def __init__(self, sections, power=2.0, up=Z, m=None, bend=None):
        self.s, self.power, self.up, self.m, self.bend = sections, power, up, m, bend
        self.flip = lambda v: 180 - v
    def frame(self, u):
        c = Vector(track(self.s, u)[:3]); a, b = Vector(track(self.s, max(0, u - 0.01))[:3]), Vector(track(self.s, min(1, u + 0.01))[:3])
        t = (b - a).normalized(); up = Vector(self.up(u) if callable(self.up) else self.up); n = up - t * up.dot(t)
        if n.length < 1e-3: n = X - t * t.x
        n.normalize(); return c, t, n, n.cross(t)
    def raw(self, u, v):
        c, t, n, side = self.frame(u); q = track(self.s, u); a = math.radians(v); ca, sa = math.cos(a), math.sin(a); e = 2.0 / self.power
        p = c + side * math.copysign(abs(ca) ** e, ca) * max(q[3], 0.001) + n * math.copysign(abs(sa) ** e, sa) * max(q[4], 0.001)
        if self.bend: p = self.bend(p, a, u, c)
        return p, c
    def at(self, u, v, lift=0.0):
        p, c = self.raw(u, v); e = 0.008
        du = self.raw(min(1, u + e), v)[0] - self.raw(max(0, u - e), v)[0]; dv = self.raw(u, v + 2)[0] - self.raw(u, v - 2)[0]; n = du.cross(dv)
        n = n.normalized() if n.length > 1e-9 else (p - c).normalized()
        if n.dot(p - c) < 0: n = -n
        p = p + n * lift; self.n = (self.m.to_3x3() @ n).normalized() if self.m else n
        return self.m @ p if self.m else p
    def shrunk(self, k): return Hull([(*q[:3], q[3] * k, q[4] * k) for q in self.s], self.power, self.up, self.m, self.bend)

class Plan:
    """A shell seen from above: height over (x, y)."""
    def __init__(self, height): self.h = height; self.flip = lambda v: -v
    def at(self, x, y, lift=0.0):
        e = 0.004; n = Vector((self.h(x - e, y) - self.h(x + e, y), self.h(x, y - e) - self.h(x, y + e), 2 * e)).normalized(); self.n = n
        return Vector((x, y, self.h(x, y))) + n * lift

def panel(part, skin, outline, mat, lift=0.012, thick=0.022, crown=0.0, soft=0.03, step=0.045, middle=None, tips=None, bevel=None):
    """A thick plate with rounded corners, following the skin. outline: corners (u, v) seen from the middle."""
    P = [Vector(p) for p in outline]; n = len(P); pts = []; size = lambda a, b: (skin.at(*a) - skin.at(*b)).length
    for i in range(n):
        a, b, c = P[i - 1], P[i], P[(i + 1) % n]; ka, kc = min(soft / max(size(a, b), 1e-5), 0.42), min(soft / max(size(b, c), 1e-5), 0.42); p, q = b.lerp(a, ka), b.lerp(c, kc)
        pts += [p.lerp(b, t).lerp(b.lerp(q, t), t) for t in (0, 0.25, 0.5, 0.75, 1)]
    full = []
    for a, b in zip(pts, pts[1:] + pts[:1]):
        k = max(1, math.ceil(size(a, b) / step)); full += [a.lerp(b, i / k) for i in range(k)]
    mid = Vector(middle) if middle else sum(P, Vector((0, 0))) / n; far = [max(size(p, mid), 1e-4) for p in full]; b = bevel or min(thick * 0.42, 0.009)
    inner = lambda d: [p.lerp(mid, min(d / f, 0.8)) for p, f in zip(full, far)]; part_way = lambda t: [p.lerp(mid, t) for p in full]
    rows = [(part_way(0.985), 0.0), (part_way(0.6), 0.0), (inner(b), 0.0), (full, b), (full, thick - b), (inner(b * 0.4), thick - b * 0.35), (inner(b * 1.3), thick), (inner(b * 2.6), thick)]
    rows += [(part_way(t), thick + crown * (1 - (1 - t) ** 2)) for t in (0.3, 0.52, 0.74, 0.9, 0.985)]
    verts = [skin.at(p[0], p[1], lift + h) for row, h in rows for p in row]; k = len(full)
    flat = [tips(p[0], p[1]) for row, _ in rows for p in row] if tips else None
    faces = [(i * k + j, i * k + (j + 1) % k, (i + 1) * k + (j + 1) % k, (i + 1) * k + j) for i in range(len(rows) - 1) for j in range(k)]
    return part.add(verts, faces + [tuple(reversed(range(k))), tuple(range(len(verts) - k, len(verts)))], mat, [(t, 0.0) for t in flat] if flat else None)

def pair(part, skin, outline, mat, **more):
    """The same plate on both sides."""
    mid = more.pop("middle", None); tips = more.pop("tips", None)
    panel(part, skin, outline, mat, middle=mid, tips=tips, **more)
    panel(part, skin, [(u, skin.flip(v)) for u, v in outline], mat, middle=(mid[0], skin.flip(mid[1])) if mid else None, tips=(lambda u, v: tips(u, skin.flip(v))) if tips else None, **more)

def fin(part, outer, inner, mat, m=None, teeth=None, sharp=0.65, steps=6, sides=14, tip=None, both=False):
    """A blade between two edges. outer: (x, y, half thickness), inner: (x, y). teeth: (count, size, from, to, kind) on the inner edge."""
    a, b = catmull(outer, steps), catmull(inner, steps); n = len(a) - 1; rings, tips = [], []
    if teeth and n < teeth[0] * 8:
        k = math.ceil(teeth[0] * 8 / (len(outer) - 1)); a, b = catmull(outer, k), catmull(inner, k); n = len(a) - 1
    for i in range(n + 1):
        t = i / n; o, q = Vector((a[i][0], a[i][1], 0)), Vector((b[i][0], b[i][1], 0)); T = max(a[i][2], 0.0012); w = o - q; d = w.normalized() if w.length > 1e-6 else Y
        if teeth:
            count, size, t0, t1, kind = teeth; k = (t - t0) / (t1 - t0)
            if 0 < k < 1:
                f = k * count % 1.0; wave = math.sin(math.pi * f) ** 0.7 if kind == "round" else ((1 - f) ** 1.2 if f > 0.12 else f / 0.12 * 0.85)
                q = q - d * size * wave * (1.15 - 0.55 * k); w = o - q
        ring = []
        for j in range(sides):
            c = j * math.tau / sides; u = 0.5 + 0.5 * math.cos(c); keep = u if both is False else 1 - abs(2 * u - 1) * 0.6
            ring.append(q + w * u + Z * math.sin(c) * T * (1 - sharp + sharp * keep))
        rings.append(ring); tips.append((min(max((t - tip[0]) / (tip[1] - tip[0]), 0), 1) if tip else 0.0, t))
    return part.rings(rings, mat, tips=tips, m=m)

def cable(part, points, r, mat="Rubber", sides=7, steps=6): return part.tube(points, [r] * len(points), mat, sides, steps)

def loom(part, hull, count, seed, spots=(0.05, 0.95), round_=(0, 360), r=0.012, mats=("Rubber", "Rubber", "Wire", "Alloy"), sink=0.0, fine=(6, 4)):
    """Cables and hoses crawling over a body; they show between the plates."""
    rng = random.Random(seed)
    for i in range(count):
        u, v = rng.uniform(*spots), rng.uniform(*round_); du, dv = rng.uniform(0.10, 0.30) * rng.choice((-1, 1)), rng.uniform(-50, 50); k = r * rng.uniform(0.6, 1.4)
        cable(part, [hull.at(min(max(u + du * t, 0.01), 0.99), v + dv * t + 14 * math.sin(t * 5 + i), k * (0.5 + 1.2 * math.sin(math.pi * t)) - k * 0.8 * (t in (0, 1)) - sink) for t in (0, 0.25, 0.5, 0.75, 1)], k, rng.choice(mats), *fine)

def port(part, skin, u, v, r, mat="Dark", lamp=None, lift=0.03):
    """A round socket sunk into a plate."""
    p = skin.at(u, v, lift); m = aim(p, skin.n); part.lathe([(-r * 0.5, 0), (-r * 0.5, r), (r * 0.16, r), (r * 0.16, r * 0.72), (-r * 0.1, r * 0.64), (-r * 0.1, 0)], mat, m, 18, r * 0.07)
    part.lathe([(-r * 0.12, 0), (-r * 0.12, r * 0.40), (r * 0.10, r * 0.34), (r * 0.10, 0)], lamp or "Chrome", m, 14, r * 0.05)

def optic(part, at, way, r, up=Z, lamp="Lamp"):
    """A camera: hood, glowing iris, black glass."""
    m = aim(at, way, up)
    part.lathe([(-r * 1.1, 0), (-r * 1.1, r * 0.72), (-r * 0.5, r * 1.04), (r * 0.30, r * 1.08), (r * 0.30, r * 0.90), (r * 0.12, r * 0.86), (r * 0.12, 0)], "Dark", m, 28, r * 0.06)
    part.lathe([(r * 0.13, r * 0.64), (r * 0.24, r * 0.70), (r * 0.24, r * 0.82), (r * 0.13, r * 0.87)], lamp, m, 28, r * 0.03)
    part.ball((r * 0.02, 0, 0), (r * 0.42, r * 0.66, r * 0.66), "Lens", 22, 14, m=m)

def decal(part, skin, u, v, w, h, cell, lift=0.026, angle=0.0, way=None):
    """A sticker. cell: number in the 4 x 4 sheet. way: which direction (as a vector) its text runs."""
    c = skin.at(u, v, lift); n = Vector(skin.n); t = Vector(way or X); t = (t - n * t.dot(n)).normalized(); b = n.cross(t)
    if angle: k = math.radians(angle); t, b = t * math.cos(k) + b * math.sin(k), b * math.cos(k) - t * math.sin(k)
    # Every corner is pulled down to the skin, otherwise it would hover over a bent plate.
    tree = part.tree(); verts, uv, N = [], [], 5
    for j in range(N + 1):
        for i in range(N + 1):
            p = c + t * (i / N - 0.5) * w + b * (j / N - 0.5) * h; hit = tree.ray_cast(p + n * 0.10, -n, 0.24)
            verts.append((hit[0] if hit[0] else p) + n * 0.0022); uv.append(((cell % 4 + 0.04 + 0.92 * i / N) / 4, 1 - (cell // 4 + 0.96 - 0.92 * j / N) / 4))
    faces = [(j * (N + 1) + i, j * (N + 1) + i + 1, (j + 1) * (N + 1) + i + 1, (j + 1) * (N + 1) + i) for j in range(N) for i in range(N)]
    part.stickers = getattr(part, "stickers", []) + [(verts, faces, uv, n)]
