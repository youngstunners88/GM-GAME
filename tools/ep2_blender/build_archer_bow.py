"""Lil Blunt's bow, one solid piece of bowyery after his archery reference (design/ep2/lil_blunt/refs/founder_archery_full_draw.jpg):
a carved walnut riser with an arrow shelf, bound limb roots, laminated recurve limbs that flex (a `draw` shape key each), a straight
fletched arrow and the GM medallion on the face the archer sees.
Bow frame (game): origin = the throat of the grip, +y along the limbs, +z the way the arrow flies, +x the archer's left.
  blender -b --factory-startup -P tools/ep2_blender/build_archer_bow.py -- --out src/episode2/extras/bow/founder_bow.glb
"""
import argparse
import math
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector

ap = argparse.ArgumentParser()
ap.add_argument("--out", required=True)
ap.add_argument("--emblem-color", default="artifacts/episode2-gold-mine/references/founder_2026-10-10b/emblem/gm_emblem_color.jpg")
ap.add_argument("--emblem-emit", default="artifacts/episode2-gold-mine/references/founder_2026-10-10b/emblem/gm_emblem_emit.png")
a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:])

TIP_Y, TIP_Z = 0.74, -0.165
BEND, SHORTEN = 0.15, 0.03            # what the tip travels at full draw: back toward the archer, in toward the grip
ARROW_Y = 0.045                       # the shelf: the shaft lies on it, just over the fist
NOCK_REST, NOCK_FULL = -0.20, -0.52
ARROW_LEN = 0.746
EMBLEM_Y, EMBLEM_R = 0.150, 0.035
bpy.ops.wm.read_factory_settings(use_empty=True)
rng = np.random.default_rng(1886)


def B(g):
    return Vector((g[0], -g[2], g[1]))


def image(name, rgb):
    h, w = rgb.shape[:2]
    img = bpy.data.images.new(name, w, h, alpha=False)
    img.pixels.foreach_set(np.concatenate([np.clip(rgb, 0, 1), np.ones((h, w, 1))], -1).astype(np.float32).reshape(-1))
    img.pack()
    return img


def noise(h, w, sy, sx):
    """Smooth value noise that repeats in both directions; sy, sx = cells down and across."""
    g = rng.random((sy, sx))
    y, x = np.linspace(0, sy, h, endpoint=False), np.linspace(0, sx, w, endpoint=False)
    yi, xi = y.astype(int), x.astype(int)
    fy, fx = (y - yi)[:, None], (x - xi)[None, :]
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    p = lambda i, j: g[np.ix_((yi + i) % sy, (xi + j) % sx)]
    return (p(0, 0) * (1 - fx) + p(0, 1) * fx) * (1 - fy) + (p(1, 0) * (1 - fx) + p(1, 1) * fx) * fy


def walnut(h=1024, w=256):
    """Grain along v: broad figure, fine pores, a few dark streaks. Returns colour and height."""
    figure = noise(h, w, 5, 12) * 0.6 + noise(h, w, 11, 32) * 0.4
    pores = noise(h, w, 40, 128) * 0.6 + noise(h, w, 90, 128) * 0.4
    streak = np.clip(noise(h, w, 4, 24) - 0.66, 0, 1) * 2.4
    t = np.clip(figure * 0.75 + pores * 0.35 - streak, 0, 1)[..., None]
    dark, light = np.array([0.105, 0.058, 0.034]), np.array([0.40, 0.235, 0.130])
    return dark + (light - dark) * t, pores * 0.5 + figure * 0.3 - streak * 0.5


def normal_map(height, k):
    gx = (np.roll(height, -1, 1) - np.roll(height, 1, 1)) * k
    gy = (np.roll(height, -1, 0) - np.roll(height, 1, 0)) * k
    n = np.stack([-gx, -gy, np.ones_like(height)], -1)
    return n / np.linalg.norm(n, axis=-1, keepdims=True) * 0.5 + 0.5


def material(name, rough, metal=0.0, colour=None, tex=None, nrm=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if colour:
        b.inputs["Base Color"].default_value = (*colour, 1)
    if tex:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = tex
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    if nrm:
        t = nt.nodes.new("ShaderNodeTexImage")
        nrm.colorspace_settings.name = "Non-Color"
        t.image = nrm
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(t.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], b.inputs["Normal"])
    return m


wood_rgb, wood_h = walnut()
WOOD = material("BowWalnut", 0.52, tex=image("bow_walnut", wood_rgb), nrm=image("bow_walnut_n", normal_map(wood_h, 2.2)))
u = np.linspace(0, 1, 256)[None, :]
back = ((u > 0.06) & (u < 0.44)).astype(float)[..., None]          # the limb's back (toward the target): a pale maple lamination
glue = ((abs(u - 0.06) < 0.010) | (abs(u - 0.44) < 0.010)).astype(float)[..., None]
lam = (wood_rgb * 0.95 * (1 - back) + (wood_rgb * 0.55 + np.array([0.40, 0.28, 0.16])) * back) * (1 - 0.75 * glue)
LIMB = material("LimbWood", 0.42, tex=image("limb_laminate", lam))
HORN = material("LimbHorn", 0.28, colour=(0.035, 0.028, 0.022))
STEEL = material("BowSteel", 0.38, 0.85, colour=(0.33, 0.32, 0.31))
v = np.linspace(0, 1, 256)[:, None]
cord = 0.5 + 0.5 * np.cos(v * math.tau * 10)                       # ten turns of cord to a band
rope = (np.array([0.47, 0.36, 0.23]) * (0.42 + 0.58 * cord)[..., None]) * (0.8 + 0.4 * noise(256, 64, 40, 8))[..., None]
CORD = material("BowCord", 0.9, tex=image("bow_cord", rope), nrm=image("bow_cord_n", normal_map(np.repeat(cord, 64, 1), 3.0)))
LEATHER = material("BowLeather", 0.8, colour=(0.10, 0.060, 0.038))
barbs = noise(128, 64, 4, 16)
bars = (np.sin(np.linspace(0, 1, 128)[:, None] * math.tau * 5.0 + np.linspace(0, 1, 64)[None, :] * 2.2) > 0.25).astype(float)
vane = np.array([0.52, 0.43, 0.31]) * (0.75 + 0.35 * barbs)[..., None] * (1 - 0.62 * bars)[..., None]
VANE = material("ArrowVane", 0.9, tex=image("arrow_vane", vane))
SHAFT = material("ArrowShaft", 0.6, colour=(0.33, 0.21, 0.12))


def tube(bm, uvl, rings, mat, power=2.0, seg=20, v_scale=1.0, cap=True):
    """Skin a list of (centre, across, through, half_across, half_through, v) with a superellipse section (power 2 = round, 4 = flat faces)."""
    made = []
    for c, xa, na, w, d, vv in rings:
        ring = []
        for k in range(seg):
            t = math.tau * (k + 0.5) / seg
            cx, cy = math.cos(t), math.sin(t)
            ring.append(bm.verts.new(B(c + xa * math.copysign(abs(cx) ** (2 / power), cx) * w + na * math.copysign(abs(cy) ** (2 / power), cy) * d)))
        made.append((ring, vv))
    faces = []
    for (ra, va), (rb, vb) in zip(made, made[1:]):
        for k in range(seg):
            k2 = (k + 1) % seg
            f = bm.faces.new((ra[k], ra[k2], rb[k2], rb[k]))
            for l, (kk, vv) in zip(f.loops, ((k, va), (k + 1, va), (k + 1, vb), (k, vb))):
                l[uvl].uv = (kk / seg, vv * v_scale)
            faces.append(f)
    if cap:
        for ring in (made[0][0], made[-1][0]):
            f = bm.faces.new(ring)
            for l in f.loops:
                l[uvl].uv = (0.5, 0.5)
            faces.append(f)
    for f in faces:
        f.material_index = mat
        f.smooth = True
    return faces


X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))


def build(name, mats, fill):
    me = bpy.data.meshes.new(name + "_mesh")
    for m in mats:
        me.materials.append(m)
    bm = bmesh.new()
    fill(bm, bm.loops.layers.uv.new("UVMap"))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    bm.to_mesh(me)
    bm.free()
    me.set_sharp_from_angle(angle=math.radians(38))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.parent = ROOT
    return ob


ROOT = bpy.data.objects.new("FounderBow", None)
bpy.context.scene.collection.objects.link(ROOT)

# y, x centre, z centre, half width, half depth. The shelf (y 0.036) steps in to clear the shaft; the block over it carries the medallion.
RISER = [(-0.300, 0, -0.012, 0.027, 0.010), (-0.262, 0, -0.008, 0.029, 0.015), (-0.225, 0, -0.004, 0.032, 0.024), (-0.175, 0, 0.000, 0.034, 0.030),
         (-0.140, 0, 0.002, 0.031, 0.031), (-0.118, 0, 0.003, 0.024, 0.029), (-0.095, 0, 0.002, 0.019, 0.026), (-0.055, 0, 0.000, 0.018, 0.027),
         (-0.015, 0, -0.001, 0.019, 0.026), (0.012, 0, 0.000, 0.026, 0.028), (0.030, 0, 0.002, 0.031, 0.031), (0.038, -0.001, 0.002, 0.031, 0.031),
         (0.042, -0.020, 0.002, 0.0135, 0.029), (0.066, -0.021, 0.002, 0.0145, 0.030), (0.080, -0.018, 0.002, 0.022, 0.031), (0.094, -0.008, 0.002, 0.034, 0.032),
         (0.108, -0.002, 0.001, 0.041, 0.032), (0.150, 0, 0.000, 0.042, 0.031), (0.195, 0, -0.002, 0.039, 0.028), (0.225, 0, -0.004, 0.034, 0.022),
         (0.262, 0, -0.008, 0.029, 0.015), (0.300, 0, -0.012, 0.027, 0.010)]


def at(y):
    for p, q in zip(RISER, RISER[1:]):
        if p[0] <= y <= q[0]:
            t = (y - p[0]) / (q[0] - p[0])
            return [p[i] + (q[i] - p[i]) * t for i in range(5)]
    return RISER[-1]


def riser(bm, uvl):
    ys = sorted({r[0] for r in RISER} | set(np.linspace(-0.3, 0.3, 61).round(4)))
    tube(bm, uvl, [(Vector((c[1], y, c[2])), X, Z, c[3], c[4], y) for y in ys for c in [at(y)]], 0, 3.4, 28, 1.6)

    def band(y0, y1, over, mat, power=3.0):
        r = [(y0, 0.0), (y0 + 0.0015, over), (y1 - 0.0015, over), (y1, 0.0)]
        tube(bm, uvl, [(Vector((c[1], y, c[2])), X, Z, c[3] + o, c[4] + o, (y - y0) / (y1 - y0)) for y, o in r for c in [at(y)]], mat, power, 28, cap=False)
    for s in (1, -1):                                              # each limb root is bound: cord, a steel ferrule, cord
        for lo, hi, over, mat in ((0.222, 0.243, 0.0035, 1), (0.245, 0.262, 0.0045, 2), (0.264, 0.285, 0.0045, 1)):
            band(*sorted((s * lo, s * hi)), over, mat)
    band(-0.112, 0.010, 0.0022, 3)                                 # the leather grip under his fist


build("BowArm", [WOOD, CORD, STEEL, LEATHER], riser)

for name, s in (("Limb_Up", 1.0), ("Limb_Low", -1.0)):
    P = [Vector((0, s * 0.235, -0.006)), Vector((0, s * 0.43, -0.022)), Vector((0, s * 0.665, -0.262)), Vector((0, s * (TIP_Y + 0.012), TIP_Z + 0.012))]

    def limb(bm, uvl, P=P):
        rings = []
        for i in range(49):
            t = i / 48
            c = (1 - t) ** 3 * P[0] + 3 * (1 - t) ** 2 * t * P[1] + 3 * (1 - t) * t * t * P[2] + t ** 3 * P[3]
            d = (3 * (1 - t) ** 2 * (P[1] - P[0]) + 6 * (1 - t) * t * (P[2] - P[1]) + 3 * t * t * (P[3] - P[2])).normalized()
            n = d.cross(X).normalized()
            n = n if n.z > 0 else -n
            w = 0.027 * (1 - t) + 0.0115 * t + (0.004 * (t - 0.93) / 0.07 if t > 0.93 else 0)
            rings.append((c, X, n, w, 0.0105 * (1 - t) + 0.0055 * t + (0.0015 if t > 0.93 else 0), t))
        tube(bm, uvl, rings[:46], 0, 4.0, 16)
        tube(bm, uvl, rings[45:], 1, 3.0, 16)
    ob = build(name, [LIMB, HORN], limb)
    ob.shape_key_add(name="Basis")
    key = ob.shape_key_add(name="draw")
    for i, vert in enumerate(ob.data.vertices):
        k = min(1.05, max(0.0, (abs(vert.co.z) - 0.27) / (TIP_Y - 0.27)))
        back, down = BEND * k ** 1.7, SHORTEN * k ** 2.0
        key.data[i].co = vert.co + Vector((0, back, -s * down))


def arrow(bm, uvl):
    def lathe(profile, mat, seg=12):
        tube(bm, uvl, [(Vector((0, 0, z)), X, Y, max(r, 1e-4), max(r, 1e-4), z) for z, r in profile], mat, 2.0, seg)
    lathe([(-0.004, 0.0040), (0.0, 0.0054), (0.016, 0.0054), (0.019, 0.0046)], 2)                        # horn nock
    lathe([(0.015, 0.0045), (ARROW_LEN - 0.050, 0.0045)], 0)
    for z0, z1 in ((0.026, 0.036), (0.176, 0.188), (ARROW_LEN - 0.078, ARROW_LEN - 0.050)):
        lathe([(z0, 0.0045), (z0 + 0.001, 0.0056), (z1 - 0.001, 0.0056), (z1, 0.0045)], 3)
    lathe([(ARROW_LEN - 0.056, 0.0060), (ARROW_LEN - 0.040, 0.0052), (ARROW_LEN - 0.012, 0.0024)], 4)     # socket
    blade = [(0.0, 0.0), (-0.014, 0.0062), (-0.040, 0.0165), (-0.050, 0.0185), (-0.043, 0.0050)]          # two-edged broadhead
    for s in (1, -1):
        edge = [Vector((s * x, 0, ARROW_LEN + z)) for z, x in blade]
        for t in (1, -1):
            spine = [Vector((0, t * 0.0028, ARROW_LEN + z)) for z, _ in blade]
            for i in range(len(blade) - 1):
                q = [spine[i], edge[i], edge[i + 1], spine[i + 1]]
                q = q[1:] if i == 0 else q
                f = bm.faces.new([bm.verts.new(B(p)) for p in q])
                f.material_index = 4
    shape = [(0.036, 0.010), (0.046, 0.026), (0.070, 0.029), (0.110, 0.023), (0.150, 0.013), (0.176, 0.002)]
    for k in range(3):                                                                                    # cock feather out to the left, two hens
        t = math.radians(0 + 120 * k)
        d = Vector((math.cos(t), math.sin(t), 0))
        n = Vector((-math.sin(t), math.cos(t), 0)) * 0.0007
        for side in (1, -1):
            for (z0, h0), (z1, h1) in zip(shape, shape[1:]):
                q = [d * 0.004 + Z * (z0 + 0.012), d * (0.004 + h0) + Z * z0, d * (0.004 + h1) + Z * z1, d * 0.004 + Z * (z1 + 0.012 * (1 - (z1 > 0.17)))]
                f = bm.faces.new([bm.verts.new(B(p + n * side)) for p in (q if side > 0 else q[::-1])])
                f.material_index = 1
                uv = [(0, z0), (h0 / 0.03, z0), (h1 / 0.03, z1), (0, z1)]
                for l, c in zip(f.loops, uv if side > 0 else uv[::-1]):
                    l[uvl].uv = (c[0], (c[1] - 0.036) / 0.14)


arrow_ob = build("Arrow", [SHAFT, VANE, HORN, CORD, STEEL], arrow)
arrow_ob.location = B((0, ARROW_Y, NOCK_REST))

EM = material("GM_Emblem", 0.42, 0.35, tex=bpy.data.images.load(os.path.abspath(a.emblem_color)))
nt = EM.node_tree
glow = nt.nodes.new("ShaderNodeTexImage")
glow.image = bpy.data.images.load(os.path.abspath(a.emblem_emit))
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
nt.links.new(glow.outputs["Color"], bsdf.inputs["Emission Color"])
bsdf.inputs["Emission Strength"].default_value = 1.6


def emblem(bm, uvl):
    c = at(EMBLEM_Y)
    for s in (-1, 1):                                              # the face he sees (-z) and the face the target sees
        base = Vector((c[1], EMBLEM_Y, c[2] + s * (c[4] + 0.0022)))
        right = X * s                                                # reads left to right for whoever faces it
        rim = [base + (right * math.cos(math.tau * i / 48) + Y * math.sin(math.tau * i / 48)) * EMBLEM_R for i in range(48)]
        top = [bm.verts.new(B(p)) for p in rim]
        low = [bm.verts.new(B(p - Z * s * 0.006)) for p in rim]
        mid = bm.verts.new(B(base + Z * s * 0.0004))
        for i in range(48):
            j = (i + 1) % 48
            f = bm.faces.new((mid, top[i], top[j]))
            for l, p in zip(f.loops, (base, rim[i], rim[j])):
                l[uvl].uv = (0.5 + (p - base).dot(right) / (2 * EMBLEM_R), 0.5 + (p - base).dot(Y) / (2 * EMBLEM_R))
            g = bm.faces.new((top[i], low[i], low[j], top[j]))
            for l in g.loops:
                l[uvl].uv = (0.03, 0.03)


build("Emblem", [EM], emblem)
hand = build("RightHand", [LEATHER], lambda bm, uvl: bm.faces.new([bm.verts.new(p) for p in ((0, 0, 0), (0.001, 0, 0), (0, 0.001, 0))]))
hand.location = arrow_ob.location
for name, g in (("Grip", (0, 0, 0)), ("ArrowRest", (0, ARROW_Y, 0)), ("Nock_Rest", (0, ARROW_Y, NOCK_REST)), ("Nock_Full", (0, ARROW_Y, NOCK_FULL)),
                ("Tip_Up", (0, TIP_Y, TIP_Z)), ("Tip_Low", (0, -TIP_Y, TIP_Z))):
    e = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(e)
    e.parent = ROOT
    e.location = B(g)

for o in bpy.context.scene.objects:
    o.select_set(True)
bpy.ops.export_scene.gltf(filepath=a.out, export_format="GLB", export_apply=False, export_yup=True, export_morph=True, export_skins=False,
                          export_animations=False, export_image_format="JPEG", export_jpeg_quality=88)
print("BOW", os.path.getsize(a.out), "bytes", {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in bpy.data.objects if o.type == "MESH"})
