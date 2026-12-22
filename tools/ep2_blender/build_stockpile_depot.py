"""THE STOCKPILE DEPOT AND ITS WORKING GEAR: the gabled timber shed and every prop its crew handles, in one GLB.

    blender -b --factory-startup -P tools/ep2_blender/build_stockpile_depot.py     -> src/episode2/extras/stockpile/stockpile_depot.glb

Written in the game's frame (x right along the front, y up, +z out of the open front) and exported as glTF. Every top-level piece has its
own origin; stockpile_site.gd stands Depot, and stockpile_workers.gd places the rest. Boards are single boxes with their own grain
direction (UV u runs along the board, in metres) and their own tint (vertex colour), so the pack's timber textures read as real planks.
Materials are named SD_*; the textures are dressed on in the game, none are embedded.
"""
import math
import random

import bpy
from mathutils import Euler, Matrix, Vector, noise

OUT = "src/episode2/extras/stockpile/stockpile_depot.glb"
W, D, EAVE, RIDGE = 6.7, 7.4, 3.75, 6.35            # half width, depth, eave and ridge heights
random.seed(1222)
bpy.ops.wm.read_factory_settings(use_empty=True)
MATS = {}
for n, c in {"Plank": (.62, .47, .32), "Beam": (.42, .29, .18), "Roof": (.5, .47, .43), "Iron": (.13, .12, .115), "Gold": (.95, .66, .16),
             "Brass": (.72, .5, .2), "Canvas": (.68, .56, .38), "Rock": (.33, .29, .26), "Vein": (.95, .66, .16), "Paper": (.88, .82, .68),
             "Glass": (1, .8, .45), "Steel": (.42, .42, .43), "Pane": (.9, .84, .68)}.items():
    m = bpy.data.materials.new("SD_" + n)
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*c, 1)
    MATS[n] = m


class Piece:
    """One exported object: faces gathered from boxes, cylinders and rocks."""

    def __init__(self, name):
        self.name, self.v, self.f, self.uv, self.col, self.mi, self.mats = name, [], [], [], [], [], []

    def _mat(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def add(self, verts, faces, mat, uvs=None, tint=1.0):
        o = len(self.v)
        self.v += [tuple(v) for v in verts]
        k = self._mat(mat)
        for i, f in enumerate(faces):
            self.f.append([o + a for a in f])
            uv = uvs[i] if uvs else [(verts[a][0], verts[a][1]) for a in f]
            self.uv.append([(b, a) for a, b in uv] if mat in ("Plank", "Roof") else uv)     # those two textures' grain runs up the image
            self.col.append(tint)
            self.mi.append(k)

    def box(self, mat, size, at, rot=(0, 0, 0), chamfer=0.012, jitter=0.10):
        """A chamfered board: `rot` in radians (x, y, z). The grain runs along its longest side."""
        sx, sy, sz = (s * .5 for s in size)
        c = min(chamfer, sx * .4, sy * .4, sz * .4)
        m = Euler(rot, "ZXY").to_matrix()
        h = (sx, sy, sz)
        verts, idx = [], {}
        for ax in range(3):
            for s0 in (-1, 1):
                for s1 in (-1, 1):
                    for s2 in (-1, 1):
                        s = (s0, s1, s2)
                        p = [s[i] * (h[i] - (0 if i == ax else c)) for i in range(3)]
                        idx[(ax, s)] = len(verts)
                        verts.append(Vector(p))
        faces = []
        for ax in range(3):
            a, b = (ax + 1) % 3, (ax + 2) % 3
            for sg in (-1, 1):
                q = []
                for u, w in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    s = [0, 0, 0]
                    s[ax], s[a], s[b] = sg, u, w
                    q.append(idx[(ax, tuple(s))])
                faces.append(q if sg > 0 else q[::-1])
        for ax in range(3):                                         # the twelve chamfers
            a, b = (ax + 1) % 3, (ax + 2) % 3
            for u in (-1, 1):
                for w in (-1, 1):
                    s0, s1 = [0] * 3, [0] * 3
                    s0[ax], s1[ax] = -1, 1
                    s0[a] = s1[a] = u
                    s0[b] = s1[b] = w
                    q = [idx[(a, tuple(s0))], idx[(a, tuple(s1))], idx[(b, tuple(s1))], idx[(b, tuple(s0))]]
                    n = (verts[q[1]] - verts[q[0]]).cross(verts[q[2]] - verts[q[0]])
                    out = Vector([0, 0, 0])
                    out[a], out[b] = u, w
                    faces.append(q if n.dot(out) > 0 else q[::-1])
        for s0 in (-1, 1):                                          # the eight corners
            for s1 in (-1, 1):
                for s2 in (-1, 1):
                    q = [idx[(k, (s0, s1, s2))] for k in range(3)]
                    n = (verts[q[1]] - verts[q[0]]).cross(verts[q[2]] - verts[q[0]])
                    faces.append(q if n.dot(Vector((s0, s1, s2))) > 0 else q[::-1])
        long = max(range(3), key=lambda i: size[i])
        off = (random.uniform(0, 7), random.uniform(0, 7))
        uvs = []
        for f in faces:
            n = (verts[f[1]] - verts[f[0]]).cross(verts[f[2]] - verts[f[0]])
            drop = max(range(3), key=lambda i: abs(n[i]))
            if drop == long:
                ua, va = [i for i in range(3) if i != long]
            else:
                ua, va = long, 3 - long - drop
            uvs.append([(verts[k][ua] + off[0], verts[k][va] + off[1]) for k in f])
        at = Vector(at)
        self.add([m @ v + at for v in verts], faces, mat, uvs, 1.0 + random.uniform(-jitter, jitter))

    def beam(self, mat, a, b, w, t, **k):
        """A timber from a to b, w wide and t thick."""
        a, b = Vector(a), Vector(b)
        d = b - a
        yaw = math.atan2(d.x, d.z)
        pitch = -math.asin(d.normalized().y)
        self.box(mat, (w, t, d.length), (a + b) * .5, (pitch, yaw, 0), **k)

    def tube(self, mat, a, b, r0, r1=None, n=10, cap=True):
        a, b = Vector(a), Vector(b)
        r1 = r0 if r1 is None else r1
        z = (b - a).normalized()
        x = z.orthogonal().normalized()
        y = z.cross(x)
        vs = [p + (x * math.cos(t) + y * math.sin(t)) * r for p, r in ((a, r0), (b, r1)) for t in [2 * math.pi * i / n for i in range(n)]]
        fs = [[i, (i + 1) % n, n + (i + 1) % n, n + i] for i in range(n)]
        L = (b - a).length
        uv = [[(0, i / n), (0, (i + 1) / n), (L, (i + 1) / n), (L, i / n)] for i in range(n)]
        if cap:
            fs += [list(range(n))[::-1], list(range(n, 2 * n))]
            uv += [[(math.cos(2 * math.pi * i / n) * r0, math.sin(2 * math.pi * i / n) * r0) for i in f] for f in fs[-2:]]
        self.add(vs, fs, mat, uv)

    def rock(self, r, at, seed, squash=(1, .8, .9), veins=.0, mat="Rock", subdiv=2, rough=.42):
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=1)
        ob = bpy.context.object
        sd = Vector((seed * 3.7, seed * 1.3, seed * 7.1))
        vs = []
        for v in ob.data.vertices:
            p = v.co.copy()
            k = 1 + rough * noise.noise(p * 1.4 + sd) + rough * .5 * noise.noise(p * 3.1 + sd)
            vs.append(Vector((p.x * squash[0], p.y * squash[1], p.z * squash[2])) * (r * k) + Vector(at))
        rockf, goldf = [], []
        for p in ob.data.polygons:
            c = p.center.normalized()
            band = abs(noise.noise(c * 1.7 + sd * 1.9))
            (goldf if band < veins else rockf).append(list(p.vertices))
        for fs, m in ((rockf, mat), (goldf, "Vein")):
            for f in fs:
                self.add([vs[i] for i in f], [[0, 1, 2]], m, None, 1 + random.uniform(-.16, .16))
        bpy.data.objects.remove(ob, do_unlink=True)

    def ingot(self, at, yaw=0.0, s=1.0):
        L, w, h = .25 * s, .10 * s, .065 * s
        m = Matrix.Rotation(yaw, 3, "Y")
        vs = [m @ Vector((x * L * k, y, z * w * k)) + Vector(at) for y, k in ((0, .5), (h, .4)) for x, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
        self.add(vs, [[0, 1, 2, 3], [7, 6, 5, 4], [0, 4, 5, 1], [1, 5, 6, 2], [2, 6, 7, 3], [3, 7, 4, 0]], "Gold", None, 1 + random.uniform(-.1, .1))

    def done(self):
        me = bpy.data.meshes.new(self.name)
        conv = [(x, -z, y) for x, y, z in self.v]                   # game frame -> Blender; the exporter turns it back
        me.from_pydata(conv, [], self.f)
        for m in self.mats:
            me.materials.append(MATS[m])
        uv = me.uv_layers.new(name="UVMap")
        col = me.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
        for i, p in enumerate(me.polygons):
            p.material_index = self.mi[i]
            t = min(1.0, .86 * self.col[i])
            for k, li in enumerate(p.loop_indices):
                uv.data[li].uv = self.uv[i][k]
                col.data[li].color = (t, t, t, 1)
        me.color_attributes.active_color = col
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


# ------------------------------------------------------------------------------------------------ the shed
d = Piece("Depot")
for i in range(31):                                                # the deck: boards along the front, their ends uneven
    z = .28 - i * .25
    j = random.uniform(-.04, .04)
    d.box("Plank", (2 * W + .1 + j, .05, .238), (j, .025, z))
ZS = (0.0, -D * .5, -D)
for z in ZS:
    for x in ((-W, -2.45, 2.45, W) if z != ZS[1] else (-W, W)):
        top = EAVE if abs(x) == W else EAVE + .1
        d.box("Beam", (.26, top, .26), (x, top * .5, z), chamfer=.025)
        d.box("Rock", (.44, .22, .44), (x, .11, z), chamfer=.05)
        d.box("Iron", (.285, .07, .285), (x, .62, z))
        d.box("Iron", (.285, .07, .285), (x, top - .5, z))
    d.box("Beam", (2 * W + .5, .28, .24), (0, EAVE + .06, z), chamfer=.025)         # tie beam
    for s in (-1, 1):
        d.beam("Beam", (s * (W + .35), EAVE - .02, z), (0, RIDGE, z), .22, .2, chamfer=.02)     # rafter
        d.beam("Beam", (s * 2.45, EAVE + .1, z), (s * 3.3, EAVE + 1.18, z), .16, .16)
        d.beam("Beam", (s * W, EAVE - .95, z + .0), (s * (W - .95), EAVE, z), .15, .15)      # knee brace
        d.beam("Beam", (s * 2.45, EAVE - .85, z), (s * (2.45 - .85), EAVE, z), .15, .15) if z != ZS[1] else None
    d.box("Beam", (.2, RIDGE - EAVE - .1, .2), (0, (RIDGE + EAVE) * .5, z)) if z != 0 else None
for s in (-1, 1):                                                  # purlins and plates
    d.box("Beam", (.22, .22, D + 1.0), (s * W, EAVE + .16, -D * .5 + .1), chamfer=.02)
    for t in (.34, .67):
        d.box("Beam", (.12, .14, D + 1.0), (s * W * (1 - t), EAVE + (RIDGE - EAVE) * t + .1, -D * .5 + .1))
d.box("Beam", (.2, .2, D + 1.0), (0, RIDGE + .06, -D * .5 + .1))
slope = math.atan2(RIDGE - EAVE, W + .35)
RL = math.hypot(RIDGE - EAVE, W + .35) + .35
for s in (-1, 1):                                                  # roof boards run ridge to eave; two oiled-canvas lights a side
    n = 26
    for i in range(n):
        z = .62 - i * (D + .9) / (n - 1)
        parts = ((0, .30, "Roof"), (.30, .72, "Pane"), (.72, 1, "Roof")) if i in (6, 7, 8, 15, 16, 17) else ((0, 1, "Roof"),)
        for a, b, mat in parts:                                    # t 0 = the eave, 1 = the ridge
            mid = (a + b) * .5
            d.box(mat, ((b - a) * RL, .035, .335), (s * (W + .5) * (1 - mid), EAVE + .02 + (RIDGE + .2 - EAVE - .02) * mid + (random.uniform(-.008, .008) if mat == "Roof" else -.01), z),
                  (0, 0, -s * slope), chamfer=.004)
d.box("Roof", (.36, .05, D + 1.15), (.13, RIDGE + .2, -D * .5 + .18), (0, 0, -.32))
d.box("Roof", (.36, .05, D + 1.15), (-.13, RIDGE + .2, -D * .5 + .18), (0, 0, .32))


def wall(p0, p1, y0, y1, holes=()):
    """Upright boards from p0 to p1 (x, z); holes = [(t0, t1, ylo, yhi)] windows along it."""
    a, b = Vector((p0[0], 0, p0[1])), Vector((p1[0], 0, p1[1]))
    L = (b - a).length
    n = round(L / .27)
    yaw = math.atan2(-(b - a).z, (b - a).x)
    for i in range(n):
        t = (i + .5) / n
        c = a.lerp(b, t)
        top = y1(t) if callable(y1) else y1
        spans = [(y0, top)]
        for h0, h1, lo, hi in holes:
            if h0 <= t <= h1:
                spans = [(y0, lo), (hi, top)]
        for lo, hi in spans:
            hi += random.uniform(-.03, .0)
            d.box("Plank", (L / n - .012, hi - lo, .04), (c.x, (lo + hi) * .5, c.z + random.uniform(-.006, .006)), (0, yaw, random.uniform(-.006, .006)))


wins = ((.12, .27, 1.75, 2.95), (.425, .575, 1.75, 2.95), (.73, .88, 1.75, 2.95))
wall((-W, -D - .1), (W, -D - .1), .05, lambda t: EAVE + (RIDGE - EAVE) * (1 - abs(t - .5) * 2) * .96, wins)
for h0, h1, lo, hi in wins:                                        # window frames and bars
    x0, x1 = -W + 2 * W * h0, -W + 2 * W * h1
    for y in (lo, hi):
        d.box("Beam", (x1 - x0 + .24, .12, .14), ((x0 + x1) * .5, y, -D - .06))
    for x in (x0, x1):
        d.box("Beam", (.12, hi - lo, .14), (x, (lo + hi) * .5, -D - .06))
    for k in range(1, 6):
        d.tube("Iron", (x0 + (x1 - x0) * k / 6, lo, -D - .06), (x0 + (x1 - x0) * k / 6, hi, -D - .06), .016, n=6)
for s in (-1, 1):                                                  # half walls: the light and the yard come in over them
    wall((s * (W + .02), -.2), (s * (W + .02), -D), .05, 1.35)
    d.box("Beam", (.2, .09, D - .1), (s * (W + .02), 1.39, -D * .5))
    for z in (-1.9, -5.5):
        d.box("Beam", (.16, EAVE - 1.4, .16), (s * W, 1.4 + (EAVE - 1.4) * .5, z))

# racks of finished gold along the back wall
for rx in (-4.35, -.35):
    for x in (-1.75, 0, 1.75):
        for z in (-6.98, -6.3):
            d.box("Beam", (.1, 1.95, .1), (rx + x, 1.02, z))
    for y in (.38, .98, 1.58):
        for k in range(3):
            d.box("Plank", (3.7, .045, .24), (rx, y, -6.89 + k * .25))
        d.box("Iron", (3.72, .07, .02), (rx, y - .01, -6.26))
    for sh, y in enumerate((.405, 1.005, 1.605)):
        x = rx - 1.62
        while x < rx + 1.5:
            pick = random.random()
            if pick < .68:                                         # a stack of bars, bonded crosswise
                hgt = random.choice((2, 3, 4)) if sh < 2 else random.choice((1, 2, 3))
                for lay in range(hgt):
                    for k in range(3 - (lay == hgt - 1 and random.random() < .5)):
                        if lay % 2 == 0:
                            d.ingot((x + .13, y + lay * .067, -6.78 + k * .125))
                        else:
                            d.ingot((x + .03 + k * .1, y + lay * .067, -6.65), math.pi / 2)
                x += .36
            else:                                                  # an iron-bound strongbox
                d.box("Plank", (.44, .27, .36), (x + .22, y + .135, -6.63), jitter=.2)
                for e in (.07, .37):
                    d.box("Iron", (.045, .285, .375), (x + e, y + .137, -6.63))
                d.box("Brass", (.06, .08, .02), (x + .22, y + .17, -6.44))
                x += .55


def sack(p, at, yaw=0, lie=False, s=1.0, mat="Canvas"):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=1)
    ob = bpy.context.object
    m = Matrix.Rotation(yaw, 3, "Y") @ (Matrix.Rotation(math.pi / 2, 3, "X") if lie else Matrix.Identity(3))
    vs = []
    for v in ob.data.vertices:
        x, z, y = v.co
        neck = max(0, y - .62) * 1.5
        q = Vector((x * .23 * (1 - neck), y * .33 + (.08 if y > .85 else 0), z * .18 * (1 - neck)))
        q *= 1 + .1 * noise.noise(Vector((x, y, z)) * 2 + Vector(at) * 3)
        if not lie:
            q.y = max(q.y, -.27)
        vs.append(m @ (q * s) + Vector(at))
    p.add(vs, [list(f.vertices)[::-1] for f in ob.data.polygons], mat, None, 1 + random.uniform(-.14, .1))
    bpy.data.objects.remove(ob, do_unlink=True)


for i, (x, z, y, lie) in enumerate([(-5.9, -2.6, .32, 0), (-5.95, -3.15, .32, 0), (-5.4, -2.9, .32, 0), (-5.9, -3.75, .24, 1), (-5.35, -3.7, .24, 1),
                                    (-5.65, -3.72, .56, 1), (-5.9, -4.6, .32, 0), (2.0, -6.5, .32, 0), (2.4, -6.75, .32, 0)]):
    sack(d, (x, y, z), random.uniform(-.6, .6), bool(lie))


def barrel(x, z, r=.31, h=.86):
    for k in range(4):
        rr = [r * .86, r, r, r * .86][k:k + 2]
        if k < 3:
            d.tube("Plank", (x, .05 + h * k / 3, z), (x, .05 + h * (k + 1) / 3, z), rr[0], rr[1], n=14, cap=k == 2)
    for y in (.13, .33, .57, .77):
        d.tube("Iron", (x, .05 + h * y - .02, z), (x, .05 + h * y + .02, z), r * (1.02 if .3 < y < .6 else .95), n=14, cap=False)


barrel(-6.1, -1.0)
barrel(-5.5, -.75, .29, .8)
barrel(6.1, -1.1)
for x, z, s, yaw in ((-3.6, -5.4, .62, .1), (-2.9, -5.5, .55, -.15), (-3.3, -5.45, .5, .3)):      # crates of supplies
    y = .05 + (s * .5 if s != .5 else .62 + .25)
    m = Matrix.Rotation(yaw, 3, "Y")
    for k in range(4):
        for f in (-1, 1):
            d.box("Plank", (s, s / 4 - .008, .025), Vector((x, y - s * .5 + s * (k + .5) / 4, z)) + m @ Vector((0, 0, f * s * .5)), (0, yaw, 0))
            d.box("Plank", (.025, s / 4 - .008, s), Vector((x, y - s * .5 + s * (k + .5) / 4, z)) + m @ Vector((f * s * .5, 0, 0)), (0, yaw, 0))
        d.box("Plank", (s, .025, s / 4 - .008), Vector((x, y + s * .5, z)) + m @ Vector((0, 0, -s * .5 + s * (k + .5) / 4)), (0, yaw, 0))
    for a in (-1, 1):
        for b in (-1, 1):
            d.box("Beam", (.06, s + .02, .06), Vector((x, y, z)) + m @ Vector((a * s * .5, 0, b * s * .5)), (0, yaw, 0))
# tools hung on the south half wall
for i, z in enumerate((-1.75, -2.25, -5.0, -5.5)):
    x = -W + .1
    d.tube("Beam", (x, .55, z), (x + .02, 1.62, z + .04), .02, n=7)
    if i % 2:
        d.beam("Steel", (x + .02, 1.58, z - .28), (x + .02, 1.66, z + .06), .035, .04)
        d.beam("Steel", (x + .02, 1.66, z + .02), (x + .02, 1.56, z + .36), .035, .04)
    else:
        d.box("Steel", (.03, .3, .23), (x, .42, z))
d.done()

# ------------------------------------------------------------------------------------------------ the gear
b = Piece("OreBin")                                                # the strong bin inside: rim 0.98 m, heaped with weighed ore
for s in (-1, 1):
    for k in range(5):
        b.box("Plank", (2.0, .18, .05), (0, .1 + k * .19, s * .6))
        b.box("Plank", (.05, .18, 1.2), (s * 1.0, .1 + k * .19, 0))
    for x in (-.96, 0, .96):
        b.box("Beam", (.11, 1.0, .1), (x, .5, s * .66))
    b.box("Iron", (2.12, .06, .09), (0, .97, s * .61))
    b.box("Iron", (.09, .06, 1.3), (s * 1.02, .97, 0))
for i in range(64):
    x, z = random.uniform(-.86, .86), random.uniform(-.46, .46)
    b.rock(random.uniform(.09, .15), (x, .68 + .16 * (1 - (x / .95) ** 2) * (1 - (z / .55) ** 2) + random.uniform(-.03, .03), z), i + 100, veins=.2, subdiv=1)
b.done()

s = Piece("Scale")                                                 # a platform scale: plate, iron frame, pillar behind, beam bearings
s.box("Iron", (1.06, .07, .98), (0, .035, 0), chamfer=.02)
for k in range(5):
    s.box("Plank", (1.0, .05, .18), (0, .105, -.38 + k * .19))
s.box("Iron", (1.04, .035, .03), (0, .118, .485))
s.box("Iron", (1.04, .035, .03), (0, .118, -.485))
s.box("Iron", (.22, .10, .22), (0, .05, -.66), chamfer=.02)
s.tube("Iron", (0, .1, -.66), (0, 1.17, -.66), .055, .04, n=12)
s.tube("Brass", (0, .95, -.66), (0, 1.0, -.66), .062, n=12)
s.box("Iron", (.9, .06, .05), (.05, 1.02, -.66))
s.box("Iron", (.04, .34, .05), (.5, 1.18, -.66))                   # the gate the beam's tip floats in
s.box("Iron", (.12, .03, .05), (.47, 1.34, -.66))
s.box("Iron", (.12, .03, .05), (.47, 1.08, -.66))
s.box("Iron", (.05, .16, .07), (-.26, 1.11, -.66))
s.done()
q = Piece("ScaleBeam")                                             # pivots at its own origin, at the bearing; the tip is at +x
q.box("Brass", (1.0, .045, .022), (.24, 0, 0), chamfer=.004)
for k in range(15):
    q.box("Iron", (.006, .018 if k % 5 else .034, .024), (-.1 + k * .052, .012, 0))
q.tube("Brass", (-.26, -.02, 0), (-.26, -.16, 0), .008, n=6)
q.tube("Iron", (-.26, -.16, 0), (-.26, -.25, 0), .06, n=12)
q.done()
q = Piece("ScalePoise")
q.box("Brass", (.075, .10, .06), (0, 0, 0), chamfer=.012)
q.tube("Brass", (0, .05, 0), (0, .085, 0), .018, n=8)
q.done()

q = Piece("GoldBox")                                               # the carried ore box: open, rope handles at its z ends
for sx in (-1, 1):
    q.box("Plank", (.03, .27, .72), (sx * .27, .15, 0))
    q.box("Iron", (.036, .28, .045), (sx * .272, .15, .25))
    q.box("Iron", (.036, .28, .045), (sx * .272, .15, -.25))
    q.box("Plank", (.54, .27, .03), (0, .15, sx * .345))
    q.box("Beam", (.26, .05, .045), (0, .19, sx * .383))
q.box("Plank", (.54, .03, .70), (0, .025, 0))
q.done()

q = Piece("Lectern")                                               # the weigh book's stand, its slope facing +z
for x in (-.24, .24):
    q.beam("Beam", (x, 0, -.14), (x * .9, .98, -.05), .055, .055)
    q.beam("Beam", (x, 0, .16), (x * .9, .92, .08), .055, .055)
q.box("Plank", (.5, .03, .28), (0, .42, 0))
q.box("Plank", (.62, .035, .46), (0, 1.0, .02), (.3, 0, 0))
q.box("Paper", (.21, .03, .3), (-.11, 1.035, .02), (.3, 0, .06), jitter=.02)
q.box("Paper", (.21, .03, .3), (.11, 1.035, .02), (.3, 0, -.06), jitter=.02)
for k in range(7):
    for x in (-.11, .11):
        q.box("Iron", (.15, .002, .005), (x, 1.054 - (k - 3) * .0118 + .000, .02 + (k - 3) * .038), (.3, 0, 0), chamfer=.0004)
q.tube("Iron", (.27, 1.03, -.12), (.27, 1.09, -.12), .028, .02, n=8)
for i, r in enumerate((.055, .045, .036)):
    q.tube("Brass", (-.14 + i * .13, .435, 0), (-.14 + i * .13, .435 + r * 2, 0), r, r * .9, n=12)
q.done()

q = Piece("Sledge")                                                # butt at the origin, shaft up +y, head across x at 0.92 m
q.tube("Plank", (0, 0, 0), (0, .98, 0), .019, .016, n=8)
q.box("Steel", (.25, .10, .10), (0, .93, 0), chamfer=.022)
q.done()

q = Piece("Block")                                                 # the breaking block: a squat oak butt bound in iron with an iron plate on it
q.tube("Beam", (0, 0, 0), (0, .14, 0), .43, .41, n=14)
for y in (.045, .11):
    q.tube("Iron", (0, y - .018, 0), (0, y + .018, 0), .435, .425, n=14, cap=False)
q.tube("Iron", (0, .14, 0), (0, .165, 0), .38, n=14)
q.done()

for i in range(3):
    q = Piece("Chunk%d" % i)
    q.rock(.122, (0, 0, 0), 20 + i * 5, (1.05, .85, .95), veins=.17)
    q.done()
q = Piece("Boulder")
q.rock(.19, (0, 0, 0), 9, (1.05, .85, .95), veins=.14)
q.done()
q = Piece("OreHeap")                                               # the unbroken ore the breaker draws on
for i in range(46):
    a = random.uniform(0, 2 * math.pi)
    r = math.sqrt(random.random()) * 1.05
    h = max(0, 1 - r / 1.15) * .95
    q.rock(random.uniform(.19, .32), (math.cos(a) * r, h * random.uniform(.55, 1) + .1, math.sin(a) * r), i + 40, veins=.035, subdiv=2 if i % 3 else 1)
q.done()
q = Piece("Lantern")                                               # hangs from its ring at the origin
q.tube("Iron", (0, 0, 0), (0, -.18, 0), .008, n=5)
q.tube("Iron", (0, -.18, 0), (0, -.25, 0), .03, .1, n=10)
q.tube("Glass", (0, -.25, 0), (0, -.43, 0), .062, .072, n=10)
q.tube("Iron", (0, -.43, 0), (0, -.49, 0), .095, .1, n=10)
for k in range(4):
    a = k * math.pi / 2 + .4
    q.tube("Iron", (.088 * math.cos(a), -.25, .088 * math.sin(a)), (.09 * math.cos(a), -.43, .09 * math.sin(a)), .006, n=4)
q.done()

bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_animations=False)
print("DEPOT", sum(len(o.data.polygons) for o in bpy.data.objects), {o.name: len(o.data.polygons) for o in bpy.data.objects})
