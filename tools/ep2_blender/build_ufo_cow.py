"""Build the UFO-abduction gag's two props (founder 2026-12-11: "a cow that gets taken up by a UFO when Lil Blunt is on his way to Dude").

Headless, deterministic, no credits:

    blender -b --factory-startup -P tools/ep2_blender/build_ufo_cow.py              # the cow only
    blender -b --factory-startup -P tools/ep2_blender/build_ufo_cow.py -- --old-saucer   # also the retired procedural saucer

RETIRED 2026-12-18: the game's flying_saucer.glb is now the founder's Meshy-built "URANUS" saucer
(tools/ep2_blender/normalize_meshy_ufo.py). build_saucer() only runs with --old-saucer, so a cow rebuild can never clobber it.

Writes
  src/episode2/assets/ufo/ranch_cow.glb    an original low-poly black-and-white dairy cow (founder 2026-12-15: "it needs to be the black
                                           and white dairy cow"): a white hide with irregular black patches (a 512x256 texture painted
                                           here and packed in the GLB, projected round the barrel), black ears, pink muzzle and udder,
                                           white socks, ~2.2 m long. The game uses the same model for the friend who stays behind.
                                           Head along Blender +X (Godot +X). Separate nodes with their origins at the joint so the
                                           game can animate the struggle without a rig: Leg_FL/FR/BL/BR (hip), Head (neck), Tail (root).
  (--old-saucer only; now just the stand-in until ep2_extras.pck mounts) src/episode2/assets/ufo/flying_saucer.glb an original classic saucer, 9 m across: brushed hull disc, a tinted glass dome, a ring of
                                           12 emissive rim lights (node "RimLights") and an emissive underside emitter (node "Emitter").

The beam is NOT here: the game draws it (a translucent additive cone) so it can open, pulse and close.
"""
import math
import os
import sys

import bpy
import bmesh

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "src", "episode2", "assets", "ufo")


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgb, rough=0.8, metal=0.0, emit=None, emit_strength=0.0, alpha=1.0):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (rgb[0], rgb[1], rgb[2], 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit is not None:
        bsdf.inputs["Emission Color"].default_value = (emit[0], emit[1], emit[2], 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_strength
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            pass
    return m


def holstein_image(w=512, h=256, seed=7):
    """White hide with irregular black patches (dairy cow). u runs nose->tail along the barrel, v round it."""
    import random
    rnd = random.Random(seed)
    blobs = []
    for _ in range(11):
        blobs.append((rnd.uniform(0.05, 0.95), rnd.uniform(0.0, 1.0), rnd.uniform(0.07, 0.15), rnd.uniform(0.10, 0.22),
                      rnd.uniform(0, 6.283)))
    white = (0.90, 0.89, 0.86, 1.0)
    black = (0.035, 0.032, 0.03, 1.0)
    px = [0.0] * (w * h * 4)
    for j in range(h):
        v = j / h
        for i in range(w):
            u = i / w
            ink = False
            for (bu, bv, ru, rv, ph) in blobs:
                dv = min(abs(v - bv), 1.0 - abs(v - bv))           # wraps round the barrel
                du = u - bu
                ang = math.atan2(dv, du)
                wob = 1.0 + 0.22 * math.sin(ang * 3.0 + ph) + 0.12 * math.sin(ang * 7.0 + ph * 2.0)
                if (du / ru) ** 2 + (dv / rv) ** 2 < wob * wob:
                    ink = True
                    break
            c = black if ink else white
            k = (j * w + i) * 4
            px[k:k + 4] = c
    img = bpy.data.images.new("CowHolstein", w, h)
    img.pixels = px
    img.pack()
    return img


def hide_mat():
    m = bpy.data.materials.new("CowHide")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.image = holstein_image()
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    bsdf.inputs["Roughness"].default_value = 0.85
    return m


def barrel_uv(me, off=(0.0, 0.0, 0.0)):
    """Project u along the cow (x, nose +1.4 -> tail -1.4) and v round the barrel axis (y 0, z 1.05), in the cow's frame."""
    uv = me.uv_layers.new(name="UVMap")
    for loop in me.loops:
        co = me.vertices[loop.vertex_index].co
        x, y, z = co.x + off[0], co.y + off[1], co.z + off[2]
        u = min(max((1.4 - x) / 2.8, 0.0), 1.0)
        v = (math.atan2(z - 1.05, y) / (2.0 * math.pi)) % 1.0
        uv.data[loop.index].uv = (u, v)


def obj_from_bm(name, bm, material, parent=None, loc=(0, 0, 0), smooth=True, uv_off=None):
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    if uv_off is not None:
        barrel_uv(me, uv_off)
    bm.free()
    if smooth:
        for p in me.polygons:
            p.use_smooth = True
    me.materials.append(material)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = loc
    if parent is not None:
        ob.parent = parent
    return ob


def ellipsoid(rx, ry, rz, center=(0, 0, 0), seg=16, rings=10):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=1.0)
    for v in bm.verts:
        v.co.x = v.co.x * rx + center[0]
        v.co.y = v.co.y * ry + center[1]
        v.co.z = v.co.z * rz + center[2]
    return bm


def add_ellipsoid(bm, rx, ry, rz, center, seg=12, rings=8):
    tmp = ellipsoid(rx, ry, rz, center, seg, rings)
    me = bpy.data.meshes.new("_tmp")
    tmp.to_mesh(me)
    tmp.free()
    bm.from_mesh(me)
    bpy.data.meshes.remove(me)


def tapered(r_top, r_bot, length, seg=10):
    """A leg/horn/tail segment hanging DOWN from the origin (origin = the joint)."""
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r_bot, radius2=r_top, depth=length)
    for v in bm.verts:
        v.co.z -= length * 0.5
    return bm


# ----------------------------------------------------------------------------------------------------------- the cow
def build_cow():
    reset()
    hide = hide_mat()                                       # black-and-white dairy hide (textured)
    white = mat("CowWhite", (0.90, 0.89, 0.86), rough=0.85)
    black = mat("CowBlack", (0.035, 0.032, 0.03), rough=0.8)
    nose = mat("CowNose", (0.80, 0.52, 0.50), rough=0.6)
    hoof = mat("CowHoof", (0.05, 0.04, 0.035), rough=0.5)
    horn = mat("CowHorn", (0.78, 0.72, 0.58), rough=0.45)
    dark = mat("CowEye", (0.02, 0.02, 0.02), rough=0.2)

    root = bpy.data.objects.new("RanchCow", None)
    bpy.context.scene.collection.objects.link(root)

    # barrel body (patched) + a white belly under it
    body = ellipsoid(1.05, 0.42, 0.40, center=(0.0, 0.0, 1.05), seg=20, rings=12)
    add_ellipsoid(body, 0.30, 0.38, 0.36, (0.80, 0.0, 1.12))   # shoulders / withers
    add_ellipsoid(body, 0.34, 0.40, 0.36, (-0.78, 0.0, 1.10))  # hips
    obj_from_bm("Body", body, hide, root, uv_off=(0.0, 0.0, 0.0))
    belly = ellipsoid(0.80, 0.33, 0.20, center=(0.05, 0.0, 0.80), seg=16, rings=8)
    obj_from_bm("Belly", belly, white, root)
    udder = ellipsoid(0.16, 0.14, 0.10, center=(-0.55, 0.0, 0.67), seg=10, rings=6)
    obj_from_bm("Udder", udder, nose, root)

    # head on a neck pivot (origin at the neck joint so the head can toss)
    head = bpy.data.objects.new("Head", None)
    bpy.context.scene.collection.objects.link(head)
    head.parent = root
    head.location = (1.05, 0.0, 1.20)
    neck = ellipsoid(0.30, 0.24, 0.26, center=(0.12, 0.0, 0.0), seg=12, rings=8)
    obj_from_bm("Neck", neck, black, head)
    skull = ellipsoid(0.26, 0.19, 0.22, center=(0.42, 0.0, -0.02), seg=14, rings=10)
    add_ellipsoid(skull, 0.17, 0.15, 0.15, (0.62, 0.0, -0.12))   # muzzle
    obj_from_bm("Face", skull, white, head)
    obj_from_bm("Nose", ellipsoid(0.09, 0.12, 0.08, center=(0.76, 0.0, -0.16), seg=10, rings=6), nose, head)
    for side in (-1, 1):
        obj_from_bm("Eye", ellipsoid(0.035, 0.03, 0.035, center=(0.52, side * 0.17, 0.05), seg=8, rings=6), dark, head)
        ear = ellipsoid(0.07, 0.15, 0.04, center=(0.34, side * 0.28, 0.08), seg=8, rings=6)
        obj_from_bm("Ear", ear, black, head)
        # dairy cows are polled (no horns): only two short stubs, so the head reads as a milk cow, not a steer
        h = tapered(0.02, 0.04, 0.06, seg=8)
        ho = obj_from_bm("Horn", h, horn, head, loc=(0.36, side * 0.13, 0.19))
        ho.rotation_euler = (side * -1.9, 0.0, 0.0)

    # four legs, origin at the hip so the game can kick them
    for name, x, y in (("Leg_FL", 0.72, 0.22), ("Leg_FR", 0.72, -0.22), ("Leg_BL", -0.72, 0.22), ("Leg_BR", -0.72, -0.22)):
        leg = obj_from_bm(name, tapered(0.11, 0.07, 0.78, seg=10), black if name.endswith("L") and x < 0 else white, root, loc=(x, y, 0.90))
        obj_from_bm(name + "_Sock", tapered(0.072, 0.075, 0.16, seg=10), white, leg, loc=(0.0, 0.0, -0.66))
        obj_from_bm(name + "_Hoof", tapered(0.078, 0.085, 0.07, seg=10), hoof, leg, loc=(0.0, 0.0, -0.83))
    # tail, origin at the root
    tail = obj_from_bm("Tail", tapered(0.035, 0.02, 0.62, seg=8), black, root, loc=(-1.05, 0.0, 1.30))
    tail.rotation_euler = (0.0, -0.25, 0.0)
    obj_from_bm("TailTuft", ellipsoid(0.06, 0.06, 0.12, center=(0, 0, 0), seg=8, rings=6), white, tail, loc=(0.0, 0.0, -0.66))
    export("ranch_cow.glb")


# ----------------------------------------------------------------------------------------------------------- the saucer
def lathe(profile, seg=48):
    """Revolve [(r, z), ...] around Z into a closed shell."""
    bm = bmesh.new()
    rings = []
    for (r, z) in profile:
        ring = []
        for i in range(seg):
            a = 2.0 * math.pi * i / seg
            ring.append(bm.verts.new((r * math.cos(a), r * math.sin(a), z)))
        rings.append(ring)
    for k in range(len(rings) - 1):
        for i in range(seg):
            j = (i + 1) % seg
            a, b, c, d = rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]
            if a.co.xy.length < 1e-4 and b.co.xy.length < 1e-4:
                continue
            bm.faces.new((a, b, c, d))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return bm


def build_saucer():
    reset()
    hull = mat("SaucerHull", (0.62, 0.64, 0.68), rough=0.28, metal=0.9)
    trim = mat("SaucerTrim", (0.22, 0.23, 0.26), rough=0.4, metal=0.8)
    glass = mat("SaucerDome", (0.35, 0.85, 0.75), rough=0.05, emit=(0.25, 0.9, 0.7), emit_strength=0.6, alpha=0.55)
    lamp = mat("SaucerLamp", (1.0, 0.85, 0.35), rough=0.3, emit=(1.0, 0.78, 0.25), emit_strength=8.0)
    under = mat("SaucerEmitter", (0.6, 1.0, 0.85), rough=0.3, emit=(0.55, 1.0, 0.8), emit_strength=10.0)

    root = bpy.data.objects.new("FlyingSaucer", None)
    bpy.context.scene.collection.objects.link(root)
    # hull: a lens - thin rim, domed top deck, shallow belly
    obj_from_bm("Hull", lathe([(0.0, -0.55), (1.6, -0.55), (3.2, -0.38), (4.5, -0.05), (4.55, 0.05), (3.4, 0.42), (1.9, 0.62), (0.0, 0.66)]), hull, root)
    obj_from_bm("RimBand", lathe([(4.48, -0.08), (4.62, -0.06), (4.62, 0.08), (4.48, 0.10)], seg=48), trim, root, smooth=False)
    obj_from_bm("Dome", lathe([(1.85, 0.6), (1.75, 1.05), (1.4, 1.45), (0.8, 1.72), (0.0, 1.8)]), glass, root)
    obj_from_bm("Emitter", lathe([(0.0, -0.62), (1.1, -0.62), (1.25, -0.55)], seg=32), under, root)
    lights = bpy.data.objects.new("RimLights", None)
    bpy.context.scene.collection.objects.link(lights)
    lights.parent = root
    for i in range(12):
        a = 2.0 * math.pi * i / 12.0
        obj_from_bm("Lamp%02d" % i, ellipsoid(0.17, 0.17, 0.12, center=(3.9 * math.cos(a), 3.9 * math.sin(a), 0.2), seg=8, rings=6), lamp, lights)
    export("flying_saucer.glb")


def export(name):
    os.makedirs(OUT_DIR, exist_ok=True)
    path = os.path.join(OUT_DIR, name)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True)
    print("wrote", path, os.path.getsize(path), "bytes")


# L3 (2026-12-17 "the cow is trash"): ranch_cow.glb is now the rigged Meshy Holstein from rig_meshy_cow.py. Never rebuild the
# box cow over it; pass --old-cow only to look at the retired one.
if "--old-cow" in sys.argv:
    build_cow()
# The procedural saucer is retired (Meshy "URANUS" saucer since 2026-12-18); it would overwrite flying_saucer.glb.
if "--old-saucer" in sys.argv:
    build_saucer()
