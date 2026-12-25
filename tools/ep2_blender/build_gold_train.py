"""The GoldMine train: the founder's black-and-brass 4-4-0 with its tender, and three cars to match.

    blender -b --factory-startup -P tools/ep2_blender/build_gold_train.py -- src/episode2/extras/train/gold_train.glb
    ... -- src/episode2/extras/train/gold_engine_888.glb 1      # the engine alone, lengthened by that many driving axles
    ... -- src/episode2/extras/train/gold_engine_2888.glb 2

Game axes throughout (X along the track with the nose at -X, Y up from the rail head, Z across). Engine measurements are read off
artifacts/episode2-gold-mine/references/train_288/side.jpg at 185 px/m, car measurements off cars.jpg at 110 px/m and vault.jpg.
Materials are names only; src/episode2/chamber/ep2_gold_train.gd dresses them. Flat sides are mapped into sides.jpg
(tools/ep2_forge/gold_train_textures.py holds the same ATLAS). Moving parts are their own nodes with the pivot on the axle or pin.
"""
import json
import math
import random
import sys
from pathlib import Path

import bpy

ARGS = sys.argv[sys.argv.index("--") + 1:]
OUT = ARGS[0]
EXTRA_AXLES = int(ARGS[1]) if len(ARGS) > 1 else 0
ATLAS = json.loads((Path(__file__).resolve().parents[1] / "ep2_forge/gold_train_atlas.json").read_text())
TAU = math.tau
random.seed(288)
mats = {}


def mat(name):
    if name not in mats:
        mats[name] = bpy.data.materials.new(name)
    return mats[name]


class Part:
    """One node: faces collected per material, in game axes relative to `at`."""

    def __init__(self, name, parent=None, at=(0, 0, 0)):
        self.v, self.f, self.uv, self.m, self.names = [], [], [], [], []
        self.obj = bpy.data.objects.new(name, None)
        self.name, self.at, self.parent = name, at, parent

    def face(self, m, pts, uvs=None):
        if m not in self.names:
            self.names.append(m)
        i = len(self.v)
        self.v += pts
        self.f.append(tuple(range(i, i + len(pts))))
        self.m.append(self.names.index(m))
        if uvs is None:
            a, b, c = pts[0], pts[1], pts[2]
            n = [abs((b[(k + 1) % 3] - a[(k + 1) % 3]) * (c[(k + 2) % 3] - a[(k + 2) % 3])
                     - (b[(k + 2) % 3] - a[(k + 2) % 3]) * (c[(k + 1) % 3] - a[(k + 1) % 3])) for k in range(3)]
            k = n.index(max(n))
            p, q = {0: (2, 1), 1: (0, 2), 2: (0, 1)}[k]
            uvs = [(t[p] / 1.7, t[q] / 1.7) for t in pts]
        self.uv += uvs

    def box(self, m, lo, hi, skip=""):
        (x0, y0, z0), (x1, y1, z1) = lo, hi
        s = {"-x": [(x0, y0, z0), (x0, y0, z1), (x0, y1, z1), (x0, y1, z0)], "+x": [(x1, y0, z1), (x1, y0, z0), (x1, y1, z0), (x1, y1, z1)],
             "-y": [(x0, y0, z0), (x1, y0, z0), (x1, y0, z1), (x0, y0, z1)], "+y": [(x0, y1, z1), (x1, y1, z1), (x1, y1, z0), (x0, y1, z0)],
             "-z": [(x1, y0, z0), (x0, y0, z0), (x0, y1, z0), (x1, y1, z0)], "+z": [(x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)]}
        for k, p in s.items():
            if k not in skip.split():
                self.face(m, p)

    def panel(self, cell, x0, x1, y0, y1, z, side, mirror=False, m="Sides", sub=(0, 0, 1, 1)):
        """A flat side at z, mapped to an atlas cell. `sub` is the part of the cell used (left, top, right, bottom)."""
        u0, v0, u1, v1 = ATLAS[cell]
        su, sv, eu, ev = sub
        a, b = u0 + (u1 - u0) * su, u0 + (u1 - u0) * eu
        t, d = v0 + (v1 - v0) * sv, v0 + (v1 - v0) * ev
        l, r = (x0, x1) if side > 0 else (x1, x0)
        if mirror and side < 0:
            a, b = b, a
        self.face(m, [(l, y0, z), (r, y0, z), (r, y1, z), (l, y1, z)], [(a, 1 - d), (b, 1 - d), (b, 1 - t), (a, 1 - t)])

    def lathe(self, m, c, axis, prof, n=24, a0=0.0, a1=TAU):
        """`prof` = [(distance along axis, radius)], outward faces when it runs in the + direction. m may be a list per ring."""
        e = {"x": ((1, 0, 0), (0, 1, 0), (0, 0, 1)), "y": ((0, 1, 0), (0, 0, 1), (1, 0, 0)), "z": ((0, 0, 1), (1, 0, 0), (0, 1, 0))}[axis]

        def p(d, r, a):
            return tuple(c[k] + e[0][k] * d + (e[1][k] * math.cos(a) + e[2][k] * math.sin(a)) * r for k in range(3))
        for i in range(len(prof) - 1):
            (d0, r0), (d1, r1) = prof[i], prof[i + 1]
            name = m[i] if isinstance(m, list) else m
            run = math.hypot(d1 - d0, r1 - r0)
            for j in range(n):
                a, b = a0 + (a1 - a0) * j / n, a0 + (a1 - a0) * (j + 1) / n
                q = [p(d0, r0, a), p(d0, r0, b), p(d1, r1, b), p(d1, r1, a)]
                rr = max(r0, r1)
                uv = [(d0 / 1.7, a * rr / 1.7), (d0 / 1.7, b * rr / 1.7), ((d0 + run) / 1.7, b * rr / 1.7), ((d0 + run) / 1.7, a * rr / 1.7)]
                if r0 < 1e-5:
                    q, uv = [q[0], q[2], q[3]], [uv[0], uv[2], uv[3]]
                elif r1 < 1e-5:
                    q, uv = q[:3], uv[:3]
                self.face(name, q, uv)

    def cyl(self, m, c, axis, r, d0, d1, n=16):
        self.lathe(m, c, axis, [(d0, 0), (d0, r), (d1, r), (d1, 0)], n)

    def tube(self, m, pts, r, n=6):
        for a, b in zip(pts, pts[1:]):
            d = [b[k] - a[k] for k in range(3)]
            L = math.sqrt(sum(x * x for x in d)) or 1
            d = [x / L for x in d]
            h = (0, 1, 0) if abs(d[1]) < 0.9 else (1, 0, 0)
            s = [d[1] * h[2] - d[2] * h[1], d[2] * h[0] - d[0] * h[2], d[0] * h[1] - d[1] * h[0]]
            sl = math.sqrt(sum(x * x for x in s))
            s = [x / sl for x in s]
            t = [d[1] * s[2] - d[2] * s[1], d[2] * s[0] - d[0] * s[2], d[0] * s[1] - d[1] * s[0]]
            ring = lambda c: [tuple(c[k] + (s[k] * math.cos(TAU * i / n) + t[k] * math.sin(TAU * i / n)) * r for k in range(3)) for i in range(n)]
            ra, rb = ring(a), ring(b)
            for i in range(n):
                j = (i + 1) % n
                self.face(m, [ra[i], ra[j], rb[j], rb[i]])
            self.face(m, ra[::-1])
            self.face(m, rb)

    def disc(self, m, c, axis, sign, r, n=40):
        """A medallion face looking along sign*axis (x or z), upright and never mirrored."""
        pts, uv = [], []
        for i in range(n):
            a = TAU * i / n
            u, v = math.cos(a), math.sin(a)
            uv.append((0.5 + 0.496 * u, 0.5 + 0.496 * v))
            if axis == "z":
                pts.append((c[0] + u * r * sign, c[1] + v * r, c[2]))
            else:
                pts.append((c[0], c[1] + v * r, c[2] - u * r * sign))
        self.face(m, pts, uv)

    def medallion(self, m, c, axis, sign, r, depth=0.07):
        prof = [(0, r * 1.05), (depth, r * 1.05), (depth + 0.03, r * 1.0), (depth + 0.012, r * 0.985)]
        if sign < 0:
            prof = [(-d, q) for d, q in prof][::-1]
        self.lathe("Brass", c, axis, prof, 40)
        f = list(c)
        f[0 if axis == "x" else 2] += sign * (depth + 0.014)
        self.disc(m, f, axis, sign, r)

    def rivets(self, pts, axis, sign, r=0.022, m="Iron"):
        for c in pts:
            prof = [(0, r), (r * 0.7, r * 0.6), (r * 0.8, 0)]
            if sign < 0:
                prof = [(-d, q) for d, q in prof][::-1]
            self.lathe(m, c, axis, prof, 6)

    def done(self):
        me = bpy.data.meshes.new(self.name)
        me.from_pydata([(x, -z, y) for x, y, z in self.v], [], self.f)
        for n in self.names:
            me.materials.append(mat(n))
        me.polygons.foreach_set("material_index", self.m)
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", [x for t in self.uv for x in t])
        import bmesh
        bm = bmesh.new()
        bm.from_mesh(me)
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
        bm.to_mesh(me)
        bm.free()
        me.shade_smooth()
        me.set_sharp_from_angle(angle=math.radians(38))
        bpy.data.objects.remove(self.obj)
        self.obj = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(self.obj)
        x, y, z = self.at
        self.obj.location = (x, -z, y)
        if self.parent:
            self.obj.parent = self.parent
        print("PART", self.name, "tris", sum(len(f) - 2 for f in self.f), self.names)
        return self.obj


wheel_meshes = {}


def wheelset(name, parent, at, r, gauge=0.78, solid=True, spokes=0, crank=0.0):
    """Two wheels and an axle, turning about Z. The right-hand crank leads the left by a quarter turn. Alike wheelsets share one mesh."""
    alike = (r, gauge, solid, spokes, crank)
    if alike in wheel_meshes:
        o = bpy.data.objects.new(name, wheel_meshes[alike])
        bpy.context.scene.collection.objects.link(o)
        o.location = (at[0], -at[2], at[1])
        o.parent = parent
        return o
    p = Part(name, parent, at)
    tread = "Steel" if spokes else "Iron"            # a car wheel is one surface: there are twenty-six of them
    p.cyl("Iron", (0, 0, 0), "z", 0.055, -gauge, gauge, 8)
    n = 32 if spokes else 18
    for s in (-1, 1):
        o = s * gauge
        ring = [(o - 0.07, r * 0.86), (o - 0.07, r), (o + 0.07, r), (o + 0.07, r * 0.86), (o - 0.07, r * 0.86)]
        p.lathe(["Iron", tread, "Iron", "Iron"], (0, 0, 0), "z", ring, n)
        flange = o - s * 0.075
        p.lathe(tread, (0, 0, 0), "z", [(flange - 0.015, r * 0.9), (flange - 0.012, r * 1.05), (flange + 0.012, r * 1.05), (flange + 0.015, r * 0.9)], n)
        if solid:
            dish = [(o - 0.03, r * 0.87), (o - 0.02, r * 0.3), (o - 0.08, r * 0.27), (o - 0.09, 0)][::-1] + [(o + 0.09, 0), (o + 0.08, r * 0.27), (o + 0.02, r * 0.3), (o + 0.03, r * 0.87)]
            p.lathe("Iron", (0, 0, 0), "z", dish[:4], n)
            p.lathe("Iron", (0, 0, 0), "z", dish[4:], n)
        else:
            p.cyl("Iron", (0, 0, 0), "z", 0.13, o - 0.1, o + 0.1, 16)
            for i in range(spokes):
                a = TAU * (i + 0.5) / spokes
                p.tube("Iron", [(math.cos(a) * 0.1, math.sin(a) * 0.1, o), (math.cos(a) * r * 0.88, math.sin(a) * r * 0.88, o)], 0.022, 5)
            c = 0.0 if s > 0 else math.pi / 2
            for k in range(5):                       # the counterweight, opposite the crank pin
                a0, a1 = c + math.pi - 0.55 + k * 0.22, c + math.pi - 0.55 + (k + 1) * 0.22
                q = lambda rr, a, z: (math.cos(a) * rr, math.sin(a) * rr, z)
                for z, order in ((o + 0.05, 1), (o - 0.05, -1)):
                    f = [q(r * 0.62, a0, z), q(r * 0.88, a0, z), q(r * 0.88, a1, z), q(r * 0.62, a1, z)]
                    p.face("Iron", f[::order])
                p.face("Iron", [q(r * 0.62, a0, o + 0.05), q(r * 0.62, a1, o + 0.05), q(r * 0.62, a1, o - 0.05), q(r * 0.62, a0, o - 0.05)])
            pin = (math.cos(c) * crank, math.sin(c) * crank, 0)
            p.cyl("Iron", pin, "z", 0.085, o - 0.05, o + 0.05, 12) if s < 0 else p.cyl("Iron", pin, "z", 0.085, o - 0.05, o + 0.1, 12)
            p.cyl("Steel", pin, "z", 0.045, min(o, s * 1.16), max(o, s * 1.16), 10)
    made = p.done()
    wheel_meshes[alike] = made.data
    return made


def truck(p, xs, y, r, z=0.98):
    """An arch-bar side frame over a pair of wheels."""
    a, b = xs
    mid = (a + b) / 2
    for s in (-1, 1):
        for x in xs:
            p.box("Under", (x - 0.1, y - 0.11, s * z - 0.09), (x + 0.1, y + 0.13, s * z + 0.09))
            p.cyl("Steel", (x, y, s * (z + 0.1)), "z", 0.05, -0.02, 0.02, 8)
        for pts in ([(a, y + 0.13), (mid - 0.2, y + 0.24), (mid + 0.2, y + 0.24), (b, y + 0.13)], [(a, y - 0.05), (mid - 0.2, y - 0.17), (mid + 0.2, y - 0.17), (b, y - 0.05)]):
            for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
                p.tube("Under", [(x0, y0, s * z), (x1, y1, s * z)], 0.032, 4)
        for dx in (-0.07, 0.07):
            p.lathe("Steel", (mid + dx, y - 0.15, s * z), "y", [(0.0, 0.05), (0.06, 0.07), (0.12, 0.05), (0.18, 0.07), (0.24, 0.05), (0.32, 0.07)], 8)
    p.box("Under", (mid - 0.14, y - 0.02, -z), (mid + 0.14, y + 0.12, z))


def arc_roof(p, m, x0, x1, half, y, rise, thick=0.06, n=10):
    q = lambda i: (half * (2 * i / n - 1), y + rise * (1 - (2 * i / n - 1) ** 2))
    for i in range(n):
        (za, ya), (zb, yb) = q(i), q(i + 1)
        p.face(m, [(x0, ya + thick, za), (x0, yb + thick, zb), (x1, yb + thick, zb), (x1, ya + thick, za)])
        p.face("Under", [(x0, ya, za), (x1, ya, za), (x1, yb, zb), (x0, yb, zb)])
        for x, o in ((x0, 1), (x1, -1)):
            p.face(m, [(x, ya, za), (x, yb, zb), (x, yb + thick, zb), (x, ya + thick, za)][::o])
    for s in (-1, 1):
        p.box("Brass", (x0, y - 0.01, s * half - 0.03), (x1, y + thick + 0.01, s * half + 0.03))


AXLE_GAP = (1478 - 1120) / 185.0          # between driving axles; a longer engine is stretched by this just behind px 1215
X = lambda px: (px - 1360) / 185.0 + (EXTRA_AXLES * AXLE_GAP if px > 1215 else 0.0)
DRIVERS = [X(1120) + AXLE_GAP * k for k in range(EXTRA_AXLES + 2)]
Y = lambda py: (1083 - py) / 185.0


def build_engine():
    p = Part("Loco")
    ax, r = Y(705), 0.72
    p.lathe("Iron", (0, ax, 0), "x", [(X(385), r), (X(1060), r), (X(1210), 0.79), (X(1432), 0.79)], 40)
    # the smokebox front, its door, and the DAY 288 plate on the door
    p.lathe("Iron", (0, ax, 0), "x", [(X(352), 0), (X(352), 0.3), (X(362), 0.48), (X(374), 0.55), (X(376), 0.6), (X(385), 0.6), (X(385), r + 0.02), (X(410), r + 0.02), (X(410), r)], 40)
    p.medallion("Day288", (X(352), ax, 0), "x", -1, 0.40, 0.06)
    p.rivets([(X(385), ax + math.cos(TAU * i / 28) * 0.665, math.sin(TAU * i / 28) * 0.665) for i in range(28)], "x", -1)
    for px in (400, 556):
        for i in range(30):
            a = TAU * i / 30
            c = (X(px), ax + math.cos(a) * (r + 0.02), math.sin(a) * (r + 0.02))
            p.lathe("Iron", c, "x", [(-0.02, 0), (0, 0.02), (0.02, 0)], 5)
    for px in (578, 820, 1022, 1197):
        rr = r + (0.07 if px > 1060 else 0) + 0.014
        p.lathe("Brass", (X(px), ax, 0), "x", [(-0.06, rr - 0.02), (-0.06, rr), (0.06, rr), (0.06, rr - 0.02)], 40)
    for k in range(EXTRA_AXLES * 2):         # bands round the added length of boiler
        p.lathe("Brass", (X(1215) + AXLE_GAP * (k + 1) / 2, ax, 0), "x", [(-0.06, 0.784), (-0.06, 0.804), (0.06, 0.804), (0.06, 0.784)], 40)
    # the diamond stack
    sx = X(495)
    p.lathe("Iron", (sx, 0, 0), "y", [(Y(590), 0.34), (Y(565), 0.25), (Y(548), 0.25), (Y(546), 0.29), (Y(535), 0.29), (Y(533), 0.245), (Y(468), 0.24), (Y(460), 0.262), (Y(352), 0.575),
                                      (Y(350), 0.592), (Y(322), 0.592), (Y(318), 0.6), (Y(274), 0.395), (Y(272), 0.41), (Y(264), 0.41), (Y(264), 0.35), (Y(330), 0.3), (Y(330), 0)], 32)
    for y, rr in ((Y(345), 0.592), (Y(328), 0.592), (Y(540), 0.29)):
        for i in range(24):
            a = TAU * i / 24
            p.lathe("Iron", (sx + math.cos(a) * rr, y, math.sin(a) * rr), "y", [(-0.016, 0), (0, 0.018), (0.016, 0)], 5)
    # the headlight on its bracket
    p.box("Iron", (X(293), Y(556), -0.3), (X(392), Y(432), 0.3), "-z +z")
    for s in (-1, 1):
        p.panel("lamp", X(293), X(392), Y(556), Y(432), s * 0.3, s, True)
    p.lathe("Brass", (X(293), Y(498), 0), "x", [(-0.1, 0.235), (-0.11, 0.29), (-0.05, 0.3), (0, 0.27)], 28)
    p.disc("Lamp", (X(293) - 0.085, Y(498), 0), "x", -1, 0.25, 24)
    p.lathe("Iron", (X(343), 0, 0), "y", [(Y(432), 0.27), (Y(418), 0.2), (Y(400), 0.1), (Y(388), 0.1), (Y(386), 0.13), (Y(374), 0.11), (Y(372), 0)], 12)
    p.box("Brass", (X(268), Y(570), -0.42), (X(398), Y(560), 0.42))
    for s in (-1, 1):
        p.tube("Iron", [(X(280), Y(572), s * 0.34), (X(345), Y(590), s * 0.36), (X(405), Y(612), s * 0.42)], 0.035, 5)
        p.box("Iron", (X(330), Y(600), s * 0.36 - 0.02), (X(400), Y(570), s * 0.36 + 0.02))
    # bell, sand dome, steam dome, whistle
    bx = X(706)
    p.lathe("Brass", (bx, 0, 0), "y", [(Y(535), 0.19), (Y(538), 0.215), (Y(528), 0.2), (Y(505), 0.13), (Y(482), 0.11), (Y(472), 0.07), (Y(468), 0)], 20)
    p.cyl("Under", (bx, 0, 0), "y", 0.035, Y(548), Y(530), 8)
    for s in (-1, 1):
        p.tube("Iron", [(bx, Y(572), 0), (bx, Y(545), s * 0.24), (bx, Y(490), s * 0.25), (bx, Y(462), s * 0.08), (bx, Y(455), 0)], 0.028, 6)
    p.cyl("Brass", (bx, 0, 0), "y", 0.03, Y(458), Y(436), 8)
    for dome in [X(938)] + ([X(1215) + AXLE_GAP * 0.75] if EXTRA_AXLES > 1 else []):
        p.lathe(["Iron"] * 9 + ["Brass"] * 3, (dome, 0, 0), "y", [(Y(612), 0.44), (Y(575), 0.375), (Y(562), 0.39), (Y(546), 0.385), (Y(540), 0.33), (Y(492), 0.325), (Y(486), 0.375), (Y(472), 0.375), (Y(455), 0.29), (Y(434), 0.09),
                                                               (Y(428), 0.05), (Y(420), 0.055), (Y(414), 0)], 28)
    p.lathe(["Iron"] * 3 + ["Brass"] * 7 + ["Iron"] * 5, (X(1305), 0, 0), "y", [(Y(600), 0.56), (Y(560), 0.46), (Y(542), 0.45), (Y(540), 0.45), (Y(535), 0.455), (Y(522), 0.45), (Y(518), 0.395), (Y(458), 0.395), (Y(452), 0.44), (Y(440), 0.445), (Y(436), 0.44),
                                                                                (Y(415), 0.36), (Y(400), 0.2), (Y(392), 0.24), (Y(386), 0.2), (Y(385), 0)], 30)
    p.lathe("Brass", (X(1330), 0, 0), "y", [(Y(392), 0.025), (Y(350), 0.025), (Y(348), 0.06), (Y(308), 0.06), (Y(304), 0.02), (Y(294), 0.02), (Y(293), 0)], 10)
    p.cyl("Brass", (X(1292), 0, 0), "y", 0.03, Y(390), Y(360), 8)
    p.tube("Brass", [(X(1330), Y(370), 0), (X(1438), Y(375), 0), (X(1438), Y(425), 0)], 0.018)
    p.tube("Under", [(X(715), Y(440), 0), (X(860), Y(486), 0.12), (X(1040), Y(508), 0.2), (X(1230), Y(505), 0.2), (X(1430), Y(480), 0.3)], 0.009, 4)
    for s in (-1, 1):
        # handrail, running board, feed pipe, air pump
        hz, hy = s * 0.62, Y(588)
        p.tube("Brass", [(X(418), hy, hz), (X(1428), hy, hz)], 0.024, 8)
        for x in [X(px) for px in (450, 780, 1100, 1400)] + [X(1100) + AXLE_GAP * (k + 1) for k in range(EXTRA_AXLES)]:
            p.tube("Brass", [(x, hy, hz), (x, hy - 0.18, s * 0.52)], 0.02, 6)
        p.box("Iron", (X(583), Y(782), min(s * 0.6, s * 1.16)), (X(1432), Y(772), max(s * 0.6, s * 1.16)))
        p.box("Brass", (X(583), Y(784), s * 1.165 - 0.015), (X(1720), Y(768), s * 1.165 + 0.015))
        z = s * 0.84
        p.tube("Steel", [(X(738), Y(735), z), (X(1085), Y(735), z), (X(1150), Y(712), z), (X(1200), Y(668), z), (X(1275), Y(662), s * 0.92)], 0.026, 8)
        p.tube("Brass", [(X(686), Y(690), s * 0.74), (X(686), Y(735), z), (X(742), Y(735), z)], 0.05, 8)
        p.cyl("Brass", (X(686), 0, s * 0.76), "y", 0.065, Y(705), Y(684), 10)
        p.tube("Iron", [(X(932), Y(600), s * 0.35), (X(932), Y(640), s * 0.68), (X(932), Y(705), s * 0.75), (X(932), Y(772), s * 0.68)], 0.028, 6)
        px, pz = X(1304), s * 0.98
        p.lathe(["Brass"] * 5 + ["Iron"] * 13, (px, 0, pz), "y", [(Y(612), 0), (Y(612), 0.02), (Y(630), 0.03), (Y(632), 0.13), (Y(688), 0.13), (Y(690), 0.06), (Y(705), 0.06), (Y(706), 0.14)]
                + [(Y(712 + 7 * k), 0.14 if k % 2 else 0.115) for k in range(9)] + [(Y(772), 0.12), (Y(772), 0)], 14)
        # cylinder, valve chest, crosshead guides
        cy, cz = 0.72, s * 0.98
        p.lathe(["Brass", "Brass", "Brass", "Iron", "Brass", "Brass", "Brass"], (0, cy, cz), "x", [(X(356), 0), (X(356), 0.2), (X(364), 0.285), (X(392), 0.285), (X(560), 0.27), (X(562), 0.285), (X(588), 0.285), (X(592), 0)], 26)
        p.box("Under", (X(398), Y(915), cz - 0.24), (X(560), Y(880), cz + 0.24))
        p.box("Brass", (X(400), Y(880), cz - 0.22), (X(560), Y(838), cz + 0.22))
        p.box("Brass", (X(394), Y(838), cz - 0.26), (X(566), Y(830), cz + 0.26))
        for py in (1, -1):
            p.box("Steel", (X(590), cy + py * 0.13 - 0.02, cz - 0.05), (X(930), cy + py * 0.13 + 0.02, cz + 0.05))
        p.box("Iron", (X(918), cy - 0.24, cz - 0.09), (X(938), Y(782), cz + 0.09))
        p.tube("Steel", [(X(590), Y(862), cz - s * 0.05), (X(915), Y(862), cz - s * 0.05)], 0.02, 6)
        p.tube("Iron", [(X(430), Y(705), s * 0.68), (X(268), Y(895), s * 0.62)], 0.032, 8)
        # wheel splashers
        for dx in DRIVERS:
            for k in range(12):
                a0, a1 = math.radians(18 + 12 * k), math.radians(30 + 12 * k)
                q = lambda a, z, rr=0.82: (dx + math.cos(a) * rr, 0.72 + math.sin(a) * rr, z)
                f = [q(a0, s * 0.6), q(a0, s * 0.95), q(a1, s * 0.95), q(a1, s * 0.6)]
                p.face("Iron", f[::s])
                p.face("Under", [(x, y - 0.012, z) for x, y, z in f[::-s]])
        p.box("Iron", (X(1240), Y(880), s * 0.78 - 0.06), (X(1360), Y(800), s * 0.78 + 0.06))
        # cab side: sheet with an open window, and the founder's GM medallion
        side = lambda a, b, c, d: p.panel("cab", X(a), X(b), Y(d), Y(c), s * 1.2, s, True,
                                          sub=((a - 1430) / 292, (c - 470) / 330, (b - 1430) / 292, (d - 470) / 330))
        side(1430, 1582, 470, 800)
        side(1688, 1722, 470, 800)
        side(1582, 1688, 470, 503)
        side(1582, 1688, 637, 800)
        for a, b, c, d in ((1430, 1582, 470, 800), (1688, 1722, 470, 800), (1582, 1688, 470, 503), (1582, 1688, 637, 800)):
            p.box("Under", (X(a), Y(d), s * 1.17 - 0.02), (X(b), Y(c), s * 1.17 + 0.02))
        p.box("Wood", (X(1576), Y(645), s * 1.2 - 0.06), (X(1694), Y(637), s * 1.2 + 0.05))
        p.medallion("GmDisc", (X(1574), Y(712), s * 1.2), "z", s, 0.41, 0.05)
        p.box("Iron", (X(1636), Y(885), s * 1.08 - 0.05), (X(1722), Y(800), s * 1.08 + 0.05))
        p.tube("Brass", [(X(1712), Y(650), s * 1.24), (X(1722), Y(665), s * 1.27), (X(1722), Y(850), s * 1.27), (X(1712), Y(862), s * 1.24)], 0.02, 6)
        p.cyl("Brass", (X(200), 0, s * 1.0), "y", 0.04, Y(900), Y(866), 8)
    p.box("Iron", (X(1430), Y(800), -1.18), (X(1440), Y(470), 1.18))
    for s in (-1, 1):
        p.box("Wood", (X(1428) - 0.02, Y(640), s * 0.98 - 0.16), (X(1430), Y(500), s * 0.98 + 0.16))
        p.box("Pane", (X(1428) - 0.03, Y(632), s * 0.98 - 0.11), (X(1430), Y(508), s * 0.98 + 0.11))
    arc_roof(p, "Iron", X(1405), X(1852), 1.42, Y(476), 0.24)
    for s in (-1, 1):
        p.box("Iron", (X(1700), Y(800), s * 1.17 - 0.04), (X(1722), Y(462), s * 1.17 + 0.04))
    p.box("Under", (X(1430), Y(808), -1.18), (X(1745), Y(796), 1.18))
    p.lathe("Under", (0, ax, 0), "x", [(X(1440), 0.76), (X(1490), 0.74), (X(1492), 0)], 24)
    p.box("Glow", (X(1490), Y(760), -0.2), (X(1495), Y(715), 0.2))
    for y, z in ((Y(610), 0.3), (Y(600), -0.25), (Y(650), 0)):
        p.cyl("Brass", (X(1492), y, z), "x", 0.09, 0, 0.05, 12)
    # frame, firebox, saddle, pilot
    p.box("Under", (X(230), Y(935), -0.5), (X(1740), Y(885), 0.5))
    p.box("Under", (X(1190), Y(930), -0.52), (X(1432), Y(760), 0.52))
    p.box("Iron", (X(420), Y(900), -0.95), (X(545), Y(800), 0.95))
    p.box("Iron", (X(163), Y(955), -1.22), (X(235), Y(900), 1.22))
    p.box("Iron", (X(235), Y(905), -1.0), (X(400), Y(895), 1.0))
    p.rivets([(X(163), Y(927) + dy, z / 10 * 1.12) for z in range(-10, 11, 2) for dy in (-0.1, 0.1)], "x", -1)
    p.tube("Under", [(X(1645), Y(905), 0.7), (X(1690), Y(1000), 0.72), (X(1740), Y(1015), 0.7), (X(1790), Y(960), 0.6)], 0.045, 8)
    p.box("Under", (X(1735), Y(940), -0.12), (X(1790), Y(915), 0.12))
    nose = lambda z: X(38) + abs(z) / 1.18 * (X(178) - X(38))
    for i in range(19):
        z = -1.12 + 2.24 * i / 18
        a, b = (X(165), Y(925), z * 0.94), (nose(z) + 0.03, Y(1062), z)
        w = 0.026
        for dz0, dz1 in ((-w, w),):
            t = [(a[0] - 0.05, a[1], a[2] + dz0), (a[0] - 0.05, a[1], a[2] + dz1), (b[0] - 0.03, b[1], b[2] + dz1), (b[0] - 0.03, b[1], b[2] + dz0)]
            k = [(x + 0.07, y - 0.02, zz) for x, y, zz in t]
            p.face("Iron", t[::-1])
            p.face("Iron", k)
            for e in range(4):
                g = (e + 1) % 4
                p.face("Iron", [t[e], t[g], k[g], k[e]])
    for s in (-1, 1):
        p.tube("Iron", [(nose(0), Y(1064), 0), (nose(1.18), Y(1064), s * 1.18)], 0.045, 6)
        p.tube("Iron", [(nose(1.18), Y(1064), s * 1.18), (X(178), Y(950), s * 1.12)], 0.035, 6)
    # leading truck
    p.box("Under", (X(300), Y(1010), -0.6), (X(640), Y(985), -0.5))
    p.box("Under", (X(300), Y(1010), 0.5), (X(640), Y(985), 0.6))
    p.box("Under", (X(440), Y(1005), -0.6), (X(500), Y(930), 0.6))
    # tender
    tx0, tx1 = X(1783), X(2420)
    p.box("Iron", (tx0, Y(885), -1.15), (tx1, Y(682), 1.15), "-z +z +y")
    for s in (-1, 1):
        p.panel("tender", tx0, tx1, Y(885), Y(682), s * 1.15, s)
        q = [(tx0 + 0.15, Y(682), s * 1.15), (tx1, Y(682), s * 1.15), (tx1 + 0.05, Y(634), s * 1.32), (tx0 + 0.32, Y(634), s * 1.32)]
        p.face("Iron", q[::s])
        p.face("Under", [(x, y + 0.005, z - s * 0.02) for x, y, z in q[::-s]])
        p.tube("Brass", [q[3], q[2]], 0.022, 6)
        for px in (1832, 2405):
            p.tube("Steel", [(X(px), Y(705), s * 1.16), (X(px), Y(712), s * 1.22), (X(px), Y(860), s * 1.22), (X(px), Y(867), s * 1.16)], 0.018, 6)
    p.face("Iron", [(tx1, Y(682), 1.15), (tx1, Y(682), -1.15), (tx1 + 0.05, Y(634), -1.32), (tx1 + 0.05, Y(634), 1.32)])
    p.box("Under", (tx0, Y(690), -1.14), (tx1, Y(680), 1.14))
    heap(p, "Coal", tx0 + 0.1, tx1 - 0.35, 1.02, Y(682), 0.55, 210, 0.13)
    p.box("Iron", (X(1722), Y(938), -1.2), (X(2450), Y(885), 1.2))
    p.cyl("Under", (0, Y(920), 0), "x", 0.1, X(2450), X(2492), 10)
    p.medallion("Day288", (tx1, Y(785), 0), "x", 1, 0.45, 0.04)
    tw = (1843, 2025, 2200, 2360)
    truck(p, (X(tw[0]), X(tw[1])), 0.37, 0.37)
    truck(p, (X(tw[2]), X(tw[3])), 0.37, 0.37)
    loco = p.done()
    for i, px in enumerate((288, 652)):
        wheelset("Wheel_P%d" % i, loco, (X(px), 0.36, 0), 0.36)
    for i, px in enumerate(tw):
        wheelset("Wheel_T%d" % i, loco, (X(px), 0.37, 0), 0.37)
    crank = 0.24
    for i, x in enumerate(DRIVERS):
        wheelset("Driver_%d" % i, loco, (x, 0.72, 0), 0.72, 0.74, False, 16, crank)
    span, reach = X(1478) - X(1120), X(1120) - X(800)
    for s, tag in ((1, "L"), (-1, "R")):
        z = s * 1.0
        k = Part("SideRod_" + tag, loco, (X(1120), 0.72, 0))
        k.box("Steel", (0, -0.055, z - 0.03), (span, 0.055, z + 0.03))
        for x in [d - DRIVERS[0] for d in DRIVERS]:
            k.cyl("Steel", (x, 0, z), "z", 0.115, -0.045, 0.045, 14)
            k.cyl("Brass", (x, 0, z), "z", 0.05, -0.055, 0.055, 10)
        k.done()
        z = s * 1.1
        k = Part("MainRod_" + tag, loco, (X(800), 0.72, 0))
        k.box("Steel", (0, -0.05, z - 0.028), (reach, 0.05, z + 0.028))
        k.cyl("Steel", (reach, 0, z), "z", 0.12, -0.05, 0.05, 14)
        k.cyl("Brass", (reach, 0, z), "z", 0.055, -0.06, 0.06, 10)
        k.cyl("Steel", (0, 0, z), "z", 0.08, -0.05, 0.05, 12)
        k.done()
        k = Part("Cross_" + tag, loco, (X(800), 0.72, 0))
        k.box("Steel", (-0.17, -0.11, s * 0.98 - 0.08), (0.13, 0.11, s * 0.98 + 0.08))
        k.tube("Steel", [(-1.15, 0, s * 0.98), (-0.1, 0, s * 0.98)], 0.035, 8)
        k.done()


def heap(p, m, x0, x1, half, y, rise, count, size):
    """A mound with loose lumps on it."""
    nx, nz = 14, 8
    h = lambda i, j: rise * (math.sin(math.pi * i / nx) ** 0.6) * (math.sin(math.pi * (j + 0.35) / (nz + 0.7)) ** 0.7)
    g = lambda i, j: (x0 + (x1 - x0) * i / nx, y + h(i, j), half * (2 * j / nz - 1))
    for i in range(nx):
        for j in range(nz):
            p.face(m, [g(i, j), g(i, j + 1), g(i + 1, j + 1), g(i + 1, j)])
    for _ in range(count):
        u, v = random.uniform(0.04, 0.96), random.uniform(0.06, 0.94)
        c = (x0 + (x1 - x0) * u, y + h(u * nx, v * nz) + size * 0.15, half * (2 * v - 1))
        s = size * random.uniform(0.6, 1.25)
        dirs = []
        yaw, tip = random.uniform(0, TAU), random.uniform(-0.6, 0.6)
        for dx, dy, dz in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, -1, 0), (0, 0, 1), (0, 0, -1)):
            dx, dy = dx * math.cos(tip) - dy * math.sin(tip), dx * math.sin(tip) + dy * math.cos(tip)
            dx, dz = dx * math.cos(yaw) - dz * math.sin(yaw), dx * math.sin(yaw) + dz * math.cos(yaw)
            q = s * random.uniform(0.65, 1.1)
            dirs.append((c[0] + dx * q, c[1] + dy * q * 0.8, c[2] + dz * q))
        for a in (0, 1):
            for b in (2, 3):
                for d in (4, 5):
                    t = [dirs[a], dirs[b], dirs[d]]
                    p.face(m, t if (a + b + d) % 2 == 0 else t[::-1])


def car_base(p, half, y0, y1, wheels, yw, r):
    p.box("Iron", (-half, y0, -1.18), (half, y1, 1.18))
    p.box("Under", (-half + 0.5, y0 - 0.22, -0.25), (half - 0.5, y0, 0.25))
    for s in (-1, 1):
        p.tube("Under", [(-half + 1.2, y0, s * 0.8), (-0.9, y0 - 0.3, s * 0.8), (0.9, y0 - 0.3, s * 0.8), (half - 1.2, y0, s * 0.8)], 0.02, 5)
        p.cyl("Under", (0, y0 - 0.02, 0), "x", 0.09, min(s * half, s * (half + 0.3)), max(s * half, s * (half + 0.3)), 8)
        p.box("Under", (s * (half + 0.27) - 0.09, y0 - 0.14, -0.12), (s * (half + 0.27) + 0.09, y0 + 0.1, 0.12))
    truck(p, wheels[:2], yw, r)
    truck(p, wheels[2:], yw, r)


def railing(p, x, y0, y1, half=1.05):
    p.tube("Brass", [(x, y1, -half), (x, y1, half)], 0.025, 6)
    p.tube("Brass", [(x, y0 + 0.1, -half), (x, y0 + 0.1, half)], 0.018, 5)
    for i in range(9):
        z = -half + 2 * half * i / 8
        p.tube("Brass", [(x, y0, z), (x, y1, z)], 0.016 if i % 8 else 0.028, 5)


C = lambda px, c: (px - c) / 110.0
H = lambda py: (975 - py) / 110.0


def build_coach():
    c = 1342
    half, r, yw = C(1793, c) - 0.05, 0.43, 0.43
    w = [C(k, c) for k in (1022, 1168, 1520, 1666)]
    p = Part("Coach", None, (0, 0, 12))
    car_base(p, half, H(882), H(855), w, yw, r)
    x0, x1 = C(920, c), C(1765, c)
    y0, y1 = H(855), H(618)
    p.box("Wood", (x0, y0, -1.24), (x1, y1, 1.24), "-z +z")
    for s in (-1, 1):
        lo, hi = 632, 765
        full = lambda t, b, z, m: p.panel("coach", x0, x1, H(b), H(t), z, s, False, m, (0, (t - 618) / 237, 1, (b - 618) / 237))
        full(618, lo, s * 1.24, "Sides")
        full(hi, 855, s * 1.24, "Sides")
        full(lo, hi, s * 1.24, "SidesGlow")
        for k in range(8):
            x = C(1002 + 103.5 * k - 0.5, c)
            p.box("Wood", (x - 0.045, H(hi), s * 1.26 - 0.03), (x + 0.045, H(lo), s * 1.26 + 0.03))
        p.box("Brass", (x0, H(775), s * 1.255 - 0.02), (x1, H(770), s * 1.255 + 0.03))
        p.box("Brass", (x0, H(856), s * 1.255 - 0.02), (x1, H(850), s * 1.255 + 0.03))
        p.medallion("Day288", (0, H(812), s * 1.24), "z", s, 0.50, 0.05)
        p.panel("clere", C(1008, c), C(1685, c), H(582), H(532), s * 0.66, s, False, "SidesGlow")
    p.box("Iron", (C(1008, c), H(600), -0.65), (C(1685, c), H(532), 0.65), "-z +z")
    arc_roof(p, "Iron", C(890, c), C(1793, c), 1.42, H(618), 0.2, 0.07)
    arc_roof(p, "Iron", C(993, c), C(1700, c), 0.82, H(532), 0.1, 0.05)
    for s in (-1, 1):
        railing(p, s * (half - 0.05), H(855), H(742))
        for z in (-1.1, 1.1):
            p.box("Iron", (min(s * (half - 0.4), s * half), H(925), z - 0.12), (max(s * (half - 0.4), s * half), H(915), z + 0.12))
            p.box("Iron", (min(s * (half - 0.4), s * half), H(900), z - 0.12), (max(s * (half - 0.4), s * half), H(893), z + 0.12))
        p.box("Wood", (s * (x1 + 0.0) - 0.03, y0, -0.4), (s * (x1 + 0.0) + 0.03, H(660), 0.4))
        p.box("Glow", (s * x1 - 0.04, H(740), -0.22), (s * x1 + 0.04, H(680), 0.22))
    car = p.done()
    for i, x in enumerate(w):
        wheelset("Wheel_C%d" % i, car, (x, yw, 0), r)


def build_ore():
    c = 2187
    half, r, yw = C(2525, c), 0.43, 0.43
    w = [C(k, c) for k in (1930, 2064, 2312, 2446)]
    p = Part("OreCar", None, (0, 0, 24))
    car_base(p, half, H(878), H(855), w, yw, r)
    x0, x1, y0, y1 = C(1870, c), C(2505, c), H(855), H(700)
    p.box("Iron", (x0, y0, -1.24), (x1, y1, 1.24), "-z +z +y")
    for s in (-1, 1):
        p.panel("ore", x0, x1, y0, y1, s * 1.24, s)
        p.box("Iron", (x0 - 0.08, y1, s * 1.24 - 0.09), (x1 + 0.08, y1 + 0.09, s * 1.24 + 0.05))
        p.box("Iron", (s * x1 - 0.09, y1, -1.24), (s * x1 + 0.09, y1 + 0.09, 1.24))
        for px in (2030, 2120, 2250, 2345):
            x = C(px, c)
            p.box("Iron", (x - 0.06, y0, s * 1.27 - 0.03), (x + 0.06, y1, s * 1.27 + 0.03)) if px in (2030, 2345) else None
        railing(p, s * (half - 0.03), H(855), H(770), 0.9)
        p.medallion("Day288", (s * x1, H(770), 0), "x", s, 0.55, 0.05)
    heap(p, "Gold", x0 + 0.1, x1 - 2.1, 1.15, y1 - 0.05, 0.6, 130, 0.17)
    y = y1 - 0.02
    p.box("Under", (x1 - 2.2, y - 0.06, -1.2), (x1, y - 0.02, 1.2))
    for layer, cols in enumerate((5, 4, 3)):
        for i in range(cols):
            for j in range(4 - (layer > 1)):
                bx = x1 - 1.05 + (i - (cols - 1) / 2) * 0.38
                bz = (j - (3 - (layer > 1)) / 2) * 0.56
                a, b = 0.17, 0.25
                top, base = y + 0.15 * (layer + 1), y + 0.15 * layer
                lo = [(bx - a, base, bz - b), (bx + a, base, bz - b), (bx + a, base, bz + b), (bx - a, base, bz + b)]
                hi = [(bx - a * 0.72, top, bz - b * 0.85), (bx + a * 0.72, top, bz - b * 0.85), (bx + a * 0.72, top, bz + b * 0.85), (bx - a * 0.72, top, bz + b * 0.85)]
                p.face("Gold", hi[::-1])
                for e in range(4):
                    g = (e + 1) % 4
                    p.face("Gold", [lo[e], hi[e], hi[g], lo[g]])
    car = p.done()
    for i, x in enumerate(w):
        wheelset("Wheel_O%d" % i, car, (x, yw, 0), r)


def build_vault():
    v = ATLAS["_vault"]                     # measured on vault.jpg: metres for the body, the door's centre and radius
    half, r, yw = v["half"] + 0.3, 0.43, 0.43
    w = [-half + 0.75, -half + 2.1, half - 2.1, half - 0.75]
    p = Part("VaultCar", None, (0, 0, 36))
    y0, y1 = 1.12, 1.12 + v["height"]
    car_base(p, half, 0.86, y0, w, yw, r)
    h = v["half"]
    p.box("Iron", (-h, y0, -1.24), (h, y1, 1.24), "-z +z")
    for s in (-1, 1):
        p.panel("vault", -h, h, y0, y1, s * 1.24, s)
        dx, dy = v["door"][0] * s, y0 + v["door"][1]
        p.medallion("Day288", (dx, dy, s * 1.24), "z", s, v["door"][2], 0.13)
        p.rivets([(dx + math.cos(TAU * i / 20) * v["door"][2] * 1.11, dy + math.sin(TAU * i / 20) * v["door"][2] * 1.11, s * 1.25) for i in range(20)], "z", s, 0.035, "Brass")
        for k in (-1, 1):
            p.tube("Brass", [(k * (h - 0.16), y0 + 0.25, s * 1.25), (k * (h - 0.16), y0 + 0.3, s * 1.33), (k * (h - 0.16), y1 - 0.35, s * 1.33), (k * (h - 0.16), y1 - 0.3, s * 1.25)], 0.028, 8)
        railing(p, s * (half - 0.04), y0, y0 + 1.0)
        p.cyl("Brass", (s * h, (y0 + y1) / 2, 0), "x", 0.55, min(0, s * 0.08), max(0, s * 0.08), 28)
        p.medallion("GmDisc", (s * (h + 0.05), (y0 + y1) / 2, 0), "x", s, 0.42, 0.05)
    arc_roof(p, "Iron", -h - 0.1, h + 0.1, 1.36, y1, 0.26, 0.09)
    for k in range(9):
        x = -h + 2 * h * k / 8
        for i in range(10):
            z = -1.3 + 2.6 * i / 9
            p.lathe("Iron", (x, y1 + 0.08 + 0.26 * (1 - (z / 1.36) ** 2), z), "y", [(0, 0.03), (0.02, 0.02), (0.025, 0)], 5)
    p.lathe("Brass", (-h + 0.5, y1 + 0.2, 0), "y", [(0, 0.17), (0.32, 0.17), (0.33, 0.21), (0.4, 0.21), (0.4, 0)], 16)
    car = p.done()
    for i, x in enumerate(w):
        wheelset("Wheel_V%d" % i, car, (x, yw, 0), r)


def build_coin():
    """A flatcar carrying the DAY 288 coin upright, chained down between timber cradles."""
    half, r, yw, cy, R = 3.6, 0.43, 0.43, 2.62, 1.68
    w = [-2.9, -1.6, 1.6, 2.9]
    p = Part("CoinCar", None, (0, 0, 48))
    car_base(p, half, 0.86, 1.06, w, yw, r)
    p.box("Wood", (-half, 1.06, -1.22), (half, 1.13, 1.22))
    p.lathe("Brass", (0, cy, 0), "z", [(-0.22, R * 0.97), (-0.22, R * 1.05), (-0.16, R * 1.07), (0.16, R * 1.07), (0.22, R * 1.05), (0.22, R * 0.97)], 56)
    for s in (-1, 1):
        p.disc("Day288", (0, cy, s * 0.205), "z", s, R, 56)
        p.rivets([(math.cos(TAU * i / 32) * R * 1.01, cy + math.sin(TAU * i / 32) * R * 1.01, s * 0.22) for i in range(32)], "z", s, 0.03, "Brass")
        for k in (-1, 1):
            p.tube("Wood", [(k * 2.5, 1.12, s * 0.95), (k * 1.62, 3.05, s * 0.3)], 0.085, 4)
            p.tube("Wood", [(k * 1.55, 1.12, s * 0.75), (k * 1.36, 1.55, s * 0.3)], 0.11, 4)
            p.tube("Steel", [(k * 1.22, 3.95, s * 0.12), (k * 3.35, 1.15, s * 0.95)], 0.028, 5)
            p.box("Iron", (k * 3.35 - 0.09, 1.13, s * 0.95 - 0.09), (k * 3.35 + 0.09, 1.22, s * 0.95 + 0.09))
        p.box("Wood", (-1.5, 1.13, s * 0.42 - 0.14), (1.5, 1.32, s * 0.42 + 0.14))
        p.box("Brass", (-half, 1.03, s * 1.225 - 0.02), (half, 1.13, s * 1.225 + 0.02))
    car = p.done()
    for i, x in enumerate(w):
        wheelset("Wheel_K%d" % i, car, (x, yw, 0), r)


bpy.ops.wm.read_factory_settings(use_empty=True)
build_engine()
if not EXTRA_AXLES:
    build_coach()
    build_ore()
    build_vault()
    build_coin()
Path(OUT).parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_yup=True, export_animations=False, export_tangents=False)
print("WROTE", OUT, Path(OUT).stat().st_size, "tris", sum(len(f.vertices) - 2 for o in bpy.data.objects if o.type == "MESH" for f in o.data.polygons))
