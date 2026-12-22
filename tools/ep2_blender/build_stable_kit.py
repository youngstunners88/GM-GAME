#!/usr/bin/env python3
"""Dude's yard kit: the saddle and bridle his horse wears, the brush, a strapped hay bale, loose hay, and the stables' own building and the
BuilDeFi shelter behind it.

    blender -b --factory-startup -P tools/ep2_blender/build_stable_kit.py -- src/episode2/assets/town/horse.glb src/episode2/extras/town/stable_kit.glb

Every mesh is a named root node. The saddle and bridle are built against the horse's own rest surface (rays onto HorseMesh), in the
horse GLB's space, so the game hangs them on its "spine" and "head" bones unchanged. Coordinates below are glTF (y up).
"""
import math
import random
import sys

import bpy
from mathutils import Matrix, Vector

SRC, OUT = sys.argv[sys.argv.index("--") + 1:][:2]
random.seed(1886)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
horse = bpy.data.objects["HorseMesh"]
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
arm.data.pose_position = "REST"
bpy.context.view_layer.update()
HE = horse.evaluated_get(bpy.context.evaluated_depsgraph_get())
HI = HE.matrix_world.inverted()


def B(p):
    return Vector((p[0], -p[2], p[1]))


def ray(p, d):
    ok, at, n, _ = HE.ray_cast(HI @ B(p), (HI.to_3x3() @ B(d)).normalized())
    if not ok:
        return None
    w, k = HE.matrix_world @ at, (HE.matrix_world.to_3x3() @ n).normalized()
    return Vector((w.x, w.z, -w.y)), Vector((k.x, k.z, -k.y))


MATS = {}
COL = {"Leather": (.17, .072, .028, .5), "LeatherDark": (.055, .025, .012, .55), "Blanket": (.30, .045, .03, .95), "BlanketStripe": (.62, .50, .30, .95),
       "Steel": (.42, .42, .42, .35), "Straw": (.62, .44, .15, .98), "StrawPale": (.80, .63, .29, .98), "Twine": (.17, .11, .05, .9), "Bristle": (.06, .045, .03, .95),
       "BrushWood": (.33, .17, .07, .6), "Planks": (.45, .33, .22, .9), "Trim": (.30, .20, .12, .9), "Roof": (.5, .47, .43, .6), "Logo": (1, 1, 1, .7),
       "Glow": (1, .62, .22, .6), "Rope": (.55, .42, .24, .95)}


def mat(name):
    if name not in MATS:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        b = m.node_tree.nodes["Principled BSDF"]
        r, g, bl, ro = COL[name]
        b.inputs["Base Color"].default_value = (r, g, bl, 1)
        b.inputs["Roughness"].default_value = ro
        b.inputs["Metallic"].default_value = .8 if name == "Steel" else 0
        MATS[name] = m
    return MATS[name]


class Kit:
    def __init__(self, name):
        self.name, self.v, self.f, self.m, self.uv, self.smooth = name, [], [], [], [], []
        self.slots = []

    def slot(self, m):
        if m not in self.slots:
            self.slots.append(m)
        return self.slots.index(m)

    def add(self, verts, faces, m, smooth=False, uvs=None):
        s = len(self.v)
        self.v += [Vector(p) for p in verts]
        for k, f in enumerate(faces):
            self.f.append([s + i for i in f])
            self.m.append(self.slot(m))
            self.smooth.append(smooth)
            self.uv.append(uvs[k] if uvs else [(0, 0)] * len(f))

    def box(self, c, size, m, rot=None, jitter=0.0):
        h = Vector(size) / 2
        pts = [Vector((x * h.x, y * h.y, z * h.z)) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]
        if jitter:
            pts = [p + Vector([random.uniform(-jitter, jitter) for _ in range(3)]) for p in pts]
        if rot is not None:
            pts = [rot @ p for p in pts]
        self.add([Vector(c) + p for p in pts], [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], m)

    def tube(self, pts, r, m, n=8, closed=False, caps=True, flat=1.0):
        """A round (or flattened) bar along points."""
        pts = [Vector(p) for p in pts]
        rs = r if isinstance(r, (list, tuple)) else [r] * len(pts)
        rings, last = [], None
        for i, p in enumerate(pts):
            a = pts[(i - 1) % len(pts)] if closed or i else p
            b = pts[(i + 1) % len(pts)] if closed or i < len(pts) - 1 else p
            t = (b - a).normalized()
            u = last - t * last.dot(t) if last is not None else t.cross(Vector((0, 1, 0)) if abs(t.y) < .9 else Vector((1, 0, 0)))
            u.normalize()
            last = u
            w = t.cross(u)
            rings.append([p + (u * math.cos(k / n * math.tau) + w * math.sin(k / n * math.tau) * flat) * rs[i] for k in range(n)])
        verts = [q for ring in rings for q in ring]
        faces = []
        L = len(rings)
        for i in range(L if closed else L - 1):
            j = (i + 1) % L
            faces += [(i * n + k, j * n + k, j * n + (k + 1) % n, i * n + (k + 1) % n) for k in range(n)]
        if caps and not closed:
            faces += [tuple(range(n - 1, -1, -1)), tuple((L - 1) * n + k for k in range(n))]
        self.add(verts, faces, m, True)

    def strip(self, a, b, m):
        """Quads between two rows of points."""
        n = len(a)
        self.add(list(a) + list(b), [(i, i + 1, n + i + 1, n + i) for i in range(n - 1)], m, True)

    def done(self):
        me = bpy.data.meshes.new(self.name)
        me.from_pydata([B(p) for p in self.v], [], self.f)
        for s in self.slots:
            me.materials.append(mat(s))
        uv = me.uv_layers.new(name="UVMap")
        for p, m, sm, u in zip(me.polygons, self.m, self.smooth, self.uv):
            p.material_index, p.use_smooth = m, sm
            for li, c in zip(p.loop_indices, u):
                uv.data[li].uv = c
        o = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(o)
        bpy.ops.object.select_all(action="DESELECT")
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.mesh.normals_make_consistent(inside=False)
        bpy.ops.object.mode_set(mode="OBJECT")
        return o


CZ = .05                                   # the horse's middle line at the saddle
AXIS_Y = 1.18                              # rays come in at this height's axis


def coat(x, a):
    """A point on the horse's barrel at length x, `a` radians round from the top (+ is his right side), and its outward direction."""
    d = Vector((0, math.cos(a), math.sin(a)))
    hit = ray(Vector((x, AXIS_Y, CZ)) + d * 1.2, -d)
    p = hit[0] if hit else Vector((x, AXIS_Y, CZ)) + d * .3
    return p, d


def drape(kit, x0, x1, a1, lift, m, nx=10, na=22, edge=None, thick=.012, stripe=None):
    """A sheet lying on the horse from flank to flank."""
    grid = []
    for i in range(nx + 1):
        x = x0 + (x1 - x0) * i / nx
        row = []
        for j in range(na + 1):
            k = 2 * j / na - 1
            a = a1 * k * (edge(i / nx) if edge else 1)
            p, d = coat(x, a)
            row.append(p + d * lift)
        grid.append(row)
    for i in range(1, nx):                                          # even out muscle bumps so cloth lies smooth
        for j in range(1, na):
            grid[i][j] = grid[i][j] * .5 + (grid[i - 1][j] + grid[i + 1][j] + grid[i][j - 1] + grid[i][j + 1]) * .125
    n = na + 1
    for i in range(nx):
        mm = stripe if stripe and i in (1, nx - 2) else m
        kit.add(grid[i] + grid[i + 1], [(j, j + 1, n + j + 1, n + j) for j in range(na)], mm, True)
    c = Vector((0, AXIS_Y, CZ))
    inn = lambda p: p - (Vector((0, p.y, p.z)) - c).normalized() * thick
    rim = grid[0] + [r[-1] for r in grid[1:]] + grid[-1][::-1][1:] + [r[0] for r in grid[::-1][1:]]
    kit.strip(rim, [inn(p) for p in rim], m)
    return grid


def saddle():
    k = Kit("Saddle")
    drape(k, -.56, .20, 1.45, .016, "Blanket", 12, 24, stripe="BlanketStripe")
    drape(k, -.47, .12, 1.02, .034, "Leather", 10, 20, edge=lambda t: .86 + .14 * math.sin(math.pi * t), thick=.018)
    top = lambda x: ray((x, 3, CZ), (0, -1, 0))[0].y
    # the seat: a dished saddle between the fork and the cantle, rounded over at its sides
    rows = []
    for i in range(13):
        t = i / 12
        x = -.40 + .46 * t
        dip = top(-.17) + .055 + .125 * (1 - min(1, t / .30)) ** 2 + .085 * max(0, (t - .62) / .38) ** 2
        w = .165 - .055 * t + .03 * math.sin(math.pi * t)
        row = []
        for j in range(13):
            s = 2 * j / 12 - 1
            row.append(Vector((x - .02 * (1 - t) * (1 - s * s), dip - .125 * abs(s) ** 2.6 + .012 * s * s, CZ + w * s * (1 + .12 * abs(s)))))
        rows.append(row)
    for a, b in zip(rows, rows[1:]):
        k.strip(a, b, "Leather")
    # cantle: the rolled back of the seat
    roll = [p + Vector((-.006, .006, 0)) for p in rows[0]]
    k.tube(roll, .016, "LeatherDark", 8)
    back = [Vector((-.445, coat(-.445, (2 * j / 12 - 1) * .62)[0].y + .03, CZ + .19 * (2 * j / 12 - 1))) for j in range(13)]
    k.strip(rows[0], back, "Leather")
    # fork (swell) and horn
    base = top(.09)
    fork = [Vector((.075 + .02 * math.cos(s * 1.2), base - .055 + .115 * math.cos(s) ** .7, CZ + .155 * math.sin(s))) for s in [i / 8 * 1.45 for i in range(-8, 9)]]
    k.tube(fork, [.036 + .016 * math.cos(i / 8 * 1.45) for i in range(-8, 9)], "Leather", 10)
    k.tube([(.085, base + .06, CZ), (.10, base + .13, CZ), (.112, base + .165, CZ)], [.026, .019, .021], "LeatherDark", 10)
    k.tube([(.112, base + .162, CZ), (.118, base + .178, CZ), (.122, base + .186, CZ)], [.036, .042, .030], "LeatherDark", 12)
    # fenders and stirrups
    for s in (-1, 1):
        rowa, rowb = [], []
        z = CZ + s * .355
        for i in range(11):
            t = i / 10
            w = .060 + .045 * math.sin(math.pi * min(1, t * 1.1)) if t < .9 else .034
            for row, side in ((rowa, -1), (rowb, 1)):
                x = -.09 + .07 * t + side * w
                p, d = coat(x, s * (.80 + .62 * t))
                q = p + d * .05
                row.append(Vector((x, q.y * (1 - t ** 2) + .98 * t ** 2, q.z * (1 - t ** 3) + (z - s * .004) * t ** 3)))
        k.strip(rowa, rowb, "Leather")
        k.strip([p - Vector((0, 0, s * .007)) for p in rowa], [p - Vector((0, 0, s * .007)) for p in rowb], "LeatherDark")
        # the stirrup: a bent wooden bow with a flat tread the boot goes through (along x)
        ring = []
        for i in range(15):
            a = math.pi * i / 14
            ring.append(Vector((-.02, .80 + .165 * math.sin(a) ** .8, z + .068 * math.cos(a))))
        k.tube(ring, .0095, "BrushWood", 6, flat=2.6)
        k.box((-.02, .795, z), (.075, .016, .145), "BrushWood")
        k.box((-.02, .978, z), (.05, .03, .02), "Steel")
        # cinch strap and ring
        hoop = [coat(-.02, s * a)[0] + coat(-.02, s * a)[1] * .012 for a in [1.0 + (math.pi - 1.0) * i / 12 for i in range(13)]]
        k.strip([p + Vector((-.035, 0, 0)) for p in hoop], [p + Vector((.035, 0, 0)) for p in hoop], "Rope")
        rp, rd = coat(-.02, s * 1.03)
        k.tube([rp + rd * .035 + Vector((.032 * math.cos(a), .032 * math.sin(a), 0)) for a in [i / 10 * math.tau for i in range(10)]], .005, "Steel", 6, closed=True)
    # saddle roll behind the cantle
    y = top(-.52) + .075
    k.tube([(-.525, y - .05 - .10 * (abs(s) ** 2), CZ + .30 * s) for s in [i / 6 - 1 for i in range(13)]], .062, "Straw" if False else "BlanketStripe", 10)
    for s in (-.16, .16):
        k.tube([Vector((-.525 + .066 * math.cos(a), y - .05 - .03 + .066 * math.sin(a), CZ + s)) for a in [i / 10 * math.tau for i in range(10)]], .006, "LeatherDark", 5, closed=True)
    return k.done()


def head_ring(x, tilt, lift, n=18, cy=None):
    """A strap's points round the horse's head/muzzle in the plane through (x, ., 0) leaning by `tilt`."""
    pts = []
    t = Vector((math.sin(tilt), math.cos(tilt), 0))
    c = Vector((x, cy, 0))
    for i in range(n):
        a = i / n * math.tau
        d = t * math.cos(a) + Vector((0, 0, 1)) * math.sin(a)
        h = ray(c + d * .6, -d)
        pts.append(h[0] + d * lift if h and (h[0] - c).length < .32 else c + d * .1)
    return pts


def bridle():
    k = Kit("Bridle")
    nose = head_ring(1.055, .62, .006, cy=1.445)
    k.tube(nose, .008, "LeatherDark", 5, closed=True, flat=2.0)
    crown = head_ring(.845, -.45, .006, cy=1.63)
    k.tube(crown, .008, "LeatherDark", 5, closed=True, flat=2.0)
    for s in (-1, 1):
        side = lambda pts: max((p for p in pts), key=lambda p: p.z * s)
        a, b = side(crown), side(nose)
        line = []
        for i in range(7):
            q = a.lerp(b, i / 6)
            h = ray((q.x, q.y, s * .8), (0, 0, -s))
            line.append(Vector((q.x, q.y, (h[0].z if h else q.z) + s * .007)))
        k.tube(line, .007, "LeatherDark", 5, flat=2.0)
        c = line[-1] + Vector((.02, -.035, s * .008))
        k.tube([c + Vector((.026 * math.cos(t), .026 * math.sin(t), 0)) for t in [i / 10 * math.tau for i in range(10)]], .0045, "Steel", 5, closed=True)
        print("BIT", "right" if s > 0 else "left", [round(v, 3) for v in c])
    return k.done()


def bale(name="HayBale", L=.80, H=.36, D=.42):
    """A strapped bale: straw layers across its length, ragged ends, two twines biting in."""
    k = Kit(name)
    nx, ring = 17, 20
    rows = []
    for i in range(nx):
        x = -L / 2 + L * i / (nx - 1)
        bite = .02 * sum(math.exp(-((abs(x) - .2) / .035) ** 2) for _ in (0,))
        row = []
        for j in range(ring):
            a = j / ring * math.tau
            c, s = math.cos(a), math.sin(a)
            r = (abs(c) ** 7 + abs(s) ** 7) ** (-1 / 7)
            row.append(Vector((x + random.uniform(-.008, .008), H / 2 + s * r * (H / 2 - bite + random.uniform(-.008, .006)), c * r * (D / 2 - bite + random.uniform(-.008, .006)))))
        rows.append(row)
    # one closed skin (sides and both ends share their vertices), so every face points out
    verts, faces, uvs = [p for row in rows for p in row], [], []
    for i in range(nx - 1):
        for j in range(ring):
            q = (j + 1) % ring
            u, v = i / (nx - 1) * 1.6, j / ring * 3.2
            faces.append((i * ring + j, i * ring + q, (i + 1) * ring + q, (i + 1) * ring + j))
            uvs.append([(v, u), (v + 3.2 / ring, u), (v + 3.2 / ring, u + .1), (v, u + .1)])
    for i, sx in ((0, -1), (nx - 1, 1)):
        c = Vector((sx * (L / 2 + .012), H / 2, 0))
        flat = lambda p: (p.z * 2.4, p.y * 2.4)
        verts.append(c)
        for j in range(ring):
            q = (j + 1) % ring
            faces.append((len(verts) - 1, i * ring + j, i * ring + q))
            uvs.append([flat(c), flat(rows[i][j]), flat(rows[i][q])])
    k.add(verts, faces, "Straw", uvs=uvs)
    for sx in (-.2, .2):
        k.tube([Vector((sx, H / 2 + math.sin(a) * (abs(math.cos(a)) ** 7 + abs(math.sin(a)) ** 7) ** (-1 / 7) * (H / 2 - .010),
                        math.cos(a) * (abs(math.cos(a)) ** 7 + abs(math.sin(a)) ** 7) ** (-1 / 7) * (D / 2 - .010))) for a in [i / 16 * math.tau for i in range(16)]], .006, "Twine", 4, closed=True)
    for _ in range(46):                                              # stray straws
        a = random.uniform(0, math.tau)
        c, s = math.cos(a), math.sin(a)
        r = (abs(c) ** 7 + abs(s) ** 7) ** (-1 / 7)
        p = Vector((random.uniform(-L / 2, L / 2), H / 2 + s * r * H / 2 * .97, c * r * D / 2 * .97))
        if p.y < .02:
            continue
        d = Vector((random.uniform(-1, 1), s * .5 + random.uniform(-.2, .3), c * .5)).normalized() * random.uniform(.04, .09)
        w = Vector((0, .004, .004))
        k.add([p - w, p + w, p + d], [(0, 1, 2), (2, 1, 0)], "StrawPale")
    return k.done()


def loose():
    k = Kit("LooseHay")
    n = 14
    ring = [Vector(((.36 + random.uniform(-.05, .05)) * math.cos(i / n * math.tau), 0, (.24 + random.uniform(-.04, .04)) * math.sin(i / n * math.tau))) for i in range(n)]
    mid = [p * .55 + Vector((random.uniform(-.02, .02), .10 + random.uniform(-.02, .02), 0)) for p in ring]
    k.add(ring + mid + [Vector((0, .135, 0))], HF := [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)] + [(n + i, n + (i + 1) % n, 2 * n) for i in range(n)], "Straw", True,
          uvs=[[((ring + mid + [Vector((0, .135, 0))])[q].x * 2.2, (ring + mid + [Vector((0, .135, 0))])[q].z * 2.2) for q in f] for f in HF])
    for _ in range(80):
        a, q = random.uniform(0, math.tau), random.uniform(.1, 1.15)
        p = Vector((.36 * q * math.cos(a), max(0.004, .13 * (1 - q * q)), .24 * q * math.sin(a)))
        d = Vector((random.uniform(-1, 1), random.uniform(0, .55), random.uniform(-1, 1))).normalized() * random.uniform(.06, .14)
        w = d.cross(Vector((0, 1, 0))).normalized() * .0045
        k.add([p - w, p + w, p + d], [(0, 1, 2), (2, 1, 0)], "StrawPale")
    return k.done()


def brush():
    """A dandy brush; bristles face -y, long axis x, the hand strap over its back."""
    k = Kit("Brush")
    n = 16
    oval = lambda y, s: [Vector((.088 * s * math.copysign(abs(math.cos(a)) ** .7, math.cos(a)), y, .034 * s * math.copysign(abs(math.sin(a)) ** .8, math.sin(a)))) for a in [i / n * math.tau for i in range(n)]]
    lv = [oval(-.004, 1), oval(.014, 1.02), oval(.023, .86)]
    for a, b in zip(lv, lv[1:]):
        k.add(a + b, [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], "BrushWood", True)
    k.add(lv[2], [tuple(range(n))], "BrushWood")
    a, b = oval(-.004, .93), oval(-.032, .99)
    k.add(a + b, [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)] + [tuple(n + i for i in range(n))], "Bristle", True)
    arch = [Vector((-.055 + .11 * i / 8, .018 + .034 * math.sin(math.pi * i / 8), 0)) for i in range(9)]
    k.strip([p + Vector((0, 0, -.016)) for p in arch], [p + Vector((0, 0, .016)) for p in arch], "Leather")
    return k.done()


def shelter():
    """The BuilDeFi shelter: a run-in shed 10 m long, open to +x, roof falling to the back, his logo board over the front."""
    k = Kit("Shelter")
    W, D = 10.0, 5.0
    F, R = D / 2, -D / 2
    front, back = 3.7, 2.9
    zs = [-W / 2, -W / 6, W / 6, W / 2]
    for z in zs:
        k.box((F, front / 2, z), (.22, front, .22), "Trim", jitter=.006)
        k.box((F, .10, z), (.34, .20, .34), "Trim", jitter=.01)
        k.box((R, back / 2, z), (.20, back, .20), "Trim", jitter=.006)
        k.box((0, (front + back) / 2 - .02, z), (math.hypot(D + .5, front - back), .18, .12), "Trim", Matrix.Rotation(math.atan2(front - back, D), 3, "Z"))
    k.box((F, front - .06, 0), (.18, .26, W + .5), "Trim")
    k.box((R, back - .05, 0), (.16, .20, W + .3), "Trim")
    for z in zs:                                                      # knee braces
        for s in (-1, 1):
            if abs(z + s * .45) < W / 2:
                k.box((F, front - .47, z + s * .33), (.10, .92, .10), "Trim", Matrix.Rotation(s * math.radians(45), 3, "X"))
    # plank walls: boards of their own width, height and lean
    def boards(a, b, h0, h1):
        a, b = Vector(a), Vector(b)
        n = round((b - a).length / .215)
        yaw = math.atan2(-(b - a).z, (b - a).x)
        for i in range(n):
            t = (i + .5) / n
            h = h0 + (h1 - h0) * t + random.uniform(-.03, .015)
            lo = random.uniform(.02, .06)
            c = a.lerp(b, t) + Vector((0, (h + lo) / 2, 0))
            k.box(c, (.205 + random.uniform(-.012, .002), h - lo, .028 + random.uniform(0, .012)), "Planks",
                  Matrix.Rotation(yaw, 3, "Y") @ Matrix.Rotation(random.uniform(-.006, .006), 3, "Z"))
    boards((R + .1, 0, -W / 2 + .1), (R + .1, 0, W / 2 - .1), back - .08, back - .08)
    for z in (-W / 2, W / 2):
        boards((R + .1, 0, z), (F - .1, 0, z), back - .08, front - .22)
        for y in (.75, 1.7, 2.5):
            k.box((0, y, z - math.copysign(.05, z)), (D - .1, .12, .06), "Trim")
    for y in (.75, 1.7, 2.5):
        k.box((R + .15, y, 0), (.06, .12, W - .2), "Trim")
    # a rail divider between the bays
    for y in (.55, 1.0, 1.4):
        k.box((-.55, y, -W / 6), (D - 1.3, .11, .07), "Trim", jitter=.006)
    k.box((1.05, .75, -W / 6), (.16, 1.5, .16), "Trim")
    # roof: battened boards under corrugated sheets
    ang = math.atan2(front - back, D)
    up = lambda x: back + .08 + (x - R) * math.tan(ang) + .10
    n = 72
    x0, x1 = R - .45, F + .55
    wave = lambda i: .022 * math.cos(i * math.pi / 1.5)
    za = [-W / 2 - .35 + (W + .7) * i / n for i in range(n + 1)]
    A = [Vector((x0, up(x0) + wave(i), z)) for i, z in enumerate(za)]
    C = [Vector((x1, up(x1) + wave(i), z)) for i, z in enumerate(za)]
    k.strip(A, C, "Roof")
    k.strip([p - Vector((0, .02, 0)) for p in C], [p - Vector((0, .02, 0)) for p in A], "Roof")
    k.strip(C, [p - Vector((0, .02, 0)) for p in C], "Roof")
    for x in (-1.9, -.7, .5, 1.7, 2.7):
        k.box((x, up(x) - .065, 0), (.09, .07, W + .5), "Trim")
    # the logo board on two standards over the eave
    bx, by, bw, bh = x1 - .10, 6.35, 7.0, 1.128      # high enough to read over the barn's roof from the road
    k.box((bx, by, 0), (.07, bh + .12, bw + .16), "Trim")
    for y in (by - bh / 2 - .05, by + bh / 2 + .05):
        k.box((bx + .03, y, 0), (.10, .11, bw + .30), "Trim")
    for z in (-bw / 2 - .08, bw / 2 + .08):
        k.box((bx + .033, by, z), (.112, bh + .23, .12), "Trim")
    k.add([(bx + .042, by - bh / 2, bw / 2), (bx + .042, by - bh / 2, -bw / 2), (bx + .042, by + bh / 2, -bw / 2), (bx + .042, by + bh / 2, bw / 2)],
          [(0, 1, 2, 3)], "Logo", uvs=[[(0, 0), (1, 0), (1, 1), (0, 1)]])
    for z in (-2.9, 0, 2.9):
        k.box((bx - .10, (3.65 + by + .45) / 2, z), (.15, by + .45 - 3.65, .15), "Trim")
        k.tube([(bx - .12, by + .25, z), (bx - 2.1, up(bx - 2.1) + .02, z)], .04, "Trim", 6)
    for a, b in ((-2.9, 0), (2.9, 0)):
        k.tube([(bx - .10, 3.85, a), (bx - .10, by - bh / 2 - .1, b)], .035, "Trim", 6)
        # a gooseneck lamp over the board
        k.tube([(bx + .02, by + .62, z), (bx + .10, by + .88, z), (bx + .32, by + .92, z), (bx + .44, by + .82, z)], .012, "Steel", 6)
        k.tube([(bx + .43, by + .84, z), (bx + .45, by + .78, z), (bx + .47, by + .70, z)], [.02, .05, .11], "Steel", 10, caps=False)
        k.tube([(bx + .455, by + .77, z), (bx + .46, by + .73, z)], [.02, .032], "Glow", 8)
    # working things: a saddle rail, pegs with a halter and ropes, a bucket, a barrel, a lantern
    k.tube([(R + .75, 1.02, -4.1), (R + .75, 1.02, -2.6)], .06, "Trim", 8)
    for z in (-3.95, -2.75):
        for s in (-1, 1):
            k.tube([(R + .75, 1.02, z), (R + .75 + s * .28, 0, z)], .035, "Trim", 6)
    for i, z in enumerate((-1.0, -.55, -.1, .35)):
        k.tube([(R + .17, 1.78, z), (R + .30, 1.82, z)], .014, "Trim", 6)
        rr = .13 + .02 * (i % 2)
        for t in range(3):
            k.tube([Vector((R + .235 + .012 * t, 1.80 - rr * 1.35 + rr * 1.35 * math.cos(a), z + rr * math.sin(a))) for a in [j / 16 * math.tau for j in range(16)]], .009, "Rope" if i != 2 else "LeatherDark", 5, closed=True)
    def barrel(x, z, r, h, m):
        lv = [(0, .86), (.12, .94), (.5, 1.0), (.88, .94), (1, .86)]
        k.tube([(x, h * a, z) for a, _ in lv], [r * b for _, b in lv], m, 16)
        for a, b in ((.1, .945), (.32, 1.0), (.68, 1.0), (.9, .945)):
            k.tube([Vector((x + (r * b + .004) * math.cos(t), h * a, z + (r * b + .004) * math.sin(t))) for t in [j / 16 * math.tau for j in range(16)]], .010, "Steel", 4, closed=True)
    barrel(R + .62, 1.05, .30, .84, "Planks")
    k.tube([(1.25, .0, -1.95), (1.25, .30, -1.95)], [.125, .165], "Steel", 14)
    k.tube([(F - .02, 2.55, -W / 6 + .22), (F - .02, 2.36, -W / 6 + .22)], .006, "Steel", 5)
    k.tube([(F - .02, 2.36, -W / 6 + .22), (F - .02, 2.33, -W / 6 + .22), (F - .02, 2.31, -W / 6 + .22)], [.03, .075, .08], "Steel", 10)
    k.tube([(F - .02, 2.31, -W / 6 + .22), (F - .02, 2.14, -W / 6 + .22)], .058, "Glow", 10)
    k.tube([(F - .02, 2.14, -W / 6 + .22), (F - .02, 2.09, -W / 6 + .22)], [.075, .07], "Steel", 10)
    return k.done()


def barn():
    """The stables: 7 m deep, 6.4 m wide, front to +x with a double door and two half doors, a low roof falling to the back."""
    k = Kit("Barn")
    W, D = 6.4, 7.0
    F, R = D / 2, -D / 2
    front, back = 3.35, 2.65
    ang = math.atan2(front - back, D)
    up = lambda x: back + (x - R) * math.tan(ang)
    for x in (F, 0, R):
        for z in (-W / 2, W / 2):
            k.box((x, up(x) / 2, z), (.22, up(x), .22), "Trim", jitter=.005)
    def boards(a, b, h, lo=.02, m="Planks"):
        a, b = Vector(a), Vector(b)
        n = max(1, round((b - a).length / .225))
        yaw = math.atan2(-(b - a).z, (b - a).x)
        for i in range(n):
            c = a.lerp(b, (i + .5) / n)
            hh = (h(c.x) if callable(h) else h) - random.uniform(0, .02)
            k.box((c.x, (hh + lo) / 2, c.z), ((b - a).length / n - random.uniform(.004, .012), hh - lo, .030 + random.uniform(0, .010)), m, Matrix.Rotation(yaw, 3, "Y"))
    top = lambda x: up(x) - .10
    for z in (-W / 2, W / 2):
        boards((R, 0, z), (F, 0, z), top)
        for y in (.12, 1.25):
            k.box((0, y, z + math.copysign(.045, z)), (D, .14, .05), "Trim")
        k.box((0, (front + back) / 2 - .06, z), (math.hypot(D, front - back) + .1, .20, .16), "Trim", Matrix.Rotation(ang, 3, "Z"))
    boards((R, 0, -W / 2), (R, 0, W / 2), back - .10)
    for y in (.12, 1.25, back - .10):
        k.box((R - .045, y, 0), (.05, .14, W), "Trim")
    # the front: solid wall between a wide middle door and two stalls
    openings = [(-2.35, 1.05), (0, 2.0), (2.35, 1.05)]
    edges = [-W / 2]
    for c, w in openings:
        edges += [c - w / 2, c + w / 2]
    edges.append(W / 2)
    for a, b in zip(edges[::2], edges[1::2]):
        boards((F, 0, b), (F, 0, a), front - .12)
    k.box((F, front - .16, 0), (.18, .30, W + .30), "Trim")
    for c, w in openings:
        boards((F, 0, c + w / 2), (F, 0, c - w / 2), front - .12, 2.32)
        k.box((F + .03, 2.32, c), (.12, .14, w + .26), "Trim")
        for z in (c - w / 2 - .05, c + w / 2 + .05):
            k.box((F + .03, 1.16, z), (.12, 2.32, .13), "Trim")
    k.box((F - 1.4, 1.2, 0), (.05, 2.4, W - .3), "LeatherDark")                  # the dark inside
    for z in (-1.35, 1.35):
        k.box((F - .7, 1.2, z), (1.4, 2.4, .05), "Planks")
    k.box((F - .7, 2.38, 0), (1.45, .05, W - .3), "LeatherDark")
    def door(c, w, y0, y1, x, yaw=0.0, hinge=None):
        rot = Matrix.Rotation(yaw, 3, "Y")
        h = Vector((x, 0, hinge if hinge is not None else c))
        put = lambda p, size, m, extra=None: k.box(h + rot @ (Vector(p) - Vector((0, 0, h.z))), size, m, rot @ extra if extra else rot)
        n = max(2, round(w / .2))
        for i in range(n):
            put((0, (y0 + y1) / 2, c - w / 2 + (i + .5) * w / n), (.035, y1 - y0, w / n - .008), "Planks")
        for y in (y0 + .12, y1 - .12):
            put((.035, y, c), (.035, .13, w - .04), "Trim")
        run, rise = w - .10, y1 - y0 - .34
        put((.035, (y0 + y1) / 2, c), (.03, .12, math.hypot(run, rise)), "Trim", Matrix.Rotation(-math.atan2(rise, run), 3, "X"))
    for c in (-2.35, 2.35):
        door(c, 1.03, .04, 1.22, F + .02)
        s = math.copysign(1, c)
        door(c, 1.03, 1.26, 2.24, F + .06, yaw=s * math.radians(-158), hinge=c + s * .515)      # the top half swung back on the wall
    door(-.5, .98, .04, 2.24, F + .02)
    door(.5, .98, .04, 2.24, F + .02)
    k.box((F + .08, 1.15, 0), (.05, .09, .5), "Steel")
    # roof
    n = 48
    x0, x1 = R - .35, F + .75
    lift = lambda x: up(x) + .03
    wave = lambda i: .022 * math.cos(i * math.pi / 1.5)
    za = [-W / 2 - .35 + (W + .7) * i / n for i in range(n + 1)]
    A = [Vector((x0, lift(x0) + wave(i), z)) for i, z in enumerate(za)]
    C = [Vector((x1, lift(x1) + wave(i), z)) for i, z in enumerate(za)]
    k.strip(A, C, "Roof")
    k.strip([p - Vector((0, .02, 0)) for p in C], [p - Vector((0, .02, 0)) for p in A], "Roof")
    k.strip(C, [p - Vector((0, .02, 0)) for p in C], "Roof")
    for z in (-2.6, -1.3, 0, 1.3, 2.6):
        k.box((F + .35, lift(F + .35) - .09, z), (.85, .10, .08), "Trim", Matrix.Rotation(ang, 3, "Z"))
    # the name board stands on the eave; the game letters it
    for z in (-1.5, 1.5):
        k.box((F + .42, 3.72, z), (.09, .85, .09), "Trim")
    k.box((F + .48, 3.86, 0), (.05, .52, 3.5), "Planks")
    for y in (3.60, 4.12):
        k.box((F + .50, y, 0), (.08, .07, 3.6), "Trim")
    # a lantern by the door, a rope and a bucket
    k.tube([(F + .06, 2.05, -1.25), (F + .22, 2.10, -1.25), (F + .22, 2.02, -1.25)], .010, "Steel", 5)
    k.tube([(F + .22, 2.02, -1.25), (F + .22, 1.98, -1.25)], [.03, .07], "Steel", 10)
    k.tube([(F + .22, 1.98, -1.25), (F + .22, 1.83, -1.25)], .052, "Glow", 10)
    k.tube([(F + .22, 1.83, -1.25), (F + .22, 1.79, -1.25)], [.07, .065], "Steel", 10)
    for t in range(3):
        k.tube([Vector((F + .07 + .012 * t, 1.62 + .17 * math.cos(a), 1.27 + .12 * math.sin(a))) for a in [j / 16 * math.tau for j in range(16)]], .009, "Rope", 5, closed=True)
    k.tube([(F + .35, 0, 1.45), (F + .35, .30, 1.45)], [.125, .165], "Steel", 14)
    return k.done()


def feeder():
    """A long low manger on trestles; its boards are at .41 and its lip at .50."""
    k = Kit("Feeder")
    for z in (-.27, -.09, .09, .27):
        k.box((0, .38, z), (2.4, .05, .172), "Planks", jitter=.003)
    for z in (-.38, .38):
        k.box((0, .42, z), (2.44, .16, .05), "Trim", jitter=.003)
    for x in (-1.2, 1.2):
        k.box((x, .42, 0), (.05, .16, .76), "Trim")
    for x in (-.95, 0, .95):
        k.box((x, .32, 0), (.09, .08, .70), "Trim")
        for z in (-.27, .27):
            k.box((x, .16, z), (.09, .33, .09), "Trim")
    return k.done()


made = [saddle(), bridle(), bale(L=.72, H=.32, D=.38), loose(), brush(), feeder(), barn(), shelter()]
for o in list(bpy.data.objects):
    if o not in made:
        bpy.data.objects.remove(o)
for o in made:
    print("KIT", o.name, sum(len(p.vertices) - 2 for p in o.data.polygons), "tris")
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_animations=False)
