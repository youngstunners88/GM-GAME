"""THE SEVEN CREATED AUCTION RICH (founder prompt 2026-12-16, workstream B - worktree build, 0 Tripo credits).

    blender -b --factory-startup -P tools/ep2_blender/build_auction_rich.py -- <out_dir> [id ...] [--render <dir>]

MPFB2 (MakeHuman for Blender, CC0 assets) supplies the bodies, faces, skin/hair/eye textures and the men's dark formal suit;
the 1880s waistcoats, cravats, top hats, bustle gowns, hats, hair buns, beards and all gold jewellery are built here in Blender
as real geometry on the same body coordinates so tools/ep2_motion/rig_onto_town_skeleton.py can weight the whole thing as one mesh.
Each figure exports as ONE joined mesh (multi-material) + textures (skin <=1K, cloth <=512, hair <=512) to <out_dir>/<id>_src.glb.

Specs:
  auction_baron       tall lean silver-bearded rail baron, black frock coat & top hat, charcoal/gold waistcoat, gold watch chain,
                      spectacles, cravat pin, signet ring
  auction_banker      stout red-faced banker, dark navy suit & top hat, double Albert chain, gold buttons, fat moustache, signet ring
  auction_magnate     sharp dark-haired international magnate, gold brocade waistcoat, cravat pin, two rings, gold spectacles
  auction_dowager     older black-and-gold silk bustle gown, gold necklace, brooch, earrings, bracelets, black bonnet
  auction_heiress     young cream/ivory gown with gold sash & trim, gold necklace, tiara pins, earrings, bracelet
  auction_bankerwife  middle-aged emerald gown with gold trim, gold necklace, brooch, earrings, auburn updo
  auction_widow       burgundy gown with black trim, gold locket, cameo brooch, earrings, dark hat
"""
import importlib
import math
import os
import sys

import bpy
import bmesh
import numpy as np
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
RENDER = ""
if "--render" in argv:
    i = argv.index("--render")
    RENDER = argv[i + 1]
    argv = argv[:i] + argv[i + 2:]
OUT = argv[0]
ONLY = argv[1:]

PROXY = ""
FLOOR = 0.0

# ---------------------------------------------------------------------------------------------------------------------------
# materials
# ---------------------------------------------------------------------------------------------------------------------------
MATS = {}


def mk_mat(name, color, rough=0.85):
    if name in MATS:
        return MATS[name]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = (color[0], color[1], color[2], 1.0)
    b.inputs['Roughness'].default_value = rough
    b.inputs['Metallic'].default_value = 0.0
    MATS[name] = m
    return m


GOLD = (0.88, 0.55, 0.075)          # linear: reads as bright yellow gold under warm lamplight without metallic reflections
GOLD_DARK = (0.62, 0.37, 0.045)
EMERALD = (0.018, 0.20, 0.065)
RUBY = (0.34, 0.015, 0.03)
IVORY = (0.78, 0.70, 0.55)
BLACK = (0.012, 0.011, 0.014)
CHARCOAL = (0.035, 0.035, 0.042)
NAVY = (0.022, 0.035, 0.085)
GOLDCLOTH = (0.58, 0.38, 0.055)
BURGUNDY = (0.25, 0.022, 0.05)
CREAM = (0.82, 0.75, 0.60)


# ---------------------------------------------------------------------------------------------------------------------------
# geometry helpers (all in native MPFB metres; the rigger scales the joined mesh to the target height)
# ---------------------------------------------------------------------------------------------------------------------------
def mesh_obj(name, verts, faces, mat, smooth=True):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in verts], [], [tuple(f) for f in faces])
    me.update()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    if smooth:
        for p in ob.data.polygons:
            p.use_smooth = True
    bm = bmesh.new()
    bm.from_mesh(me)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    return ob


def lathe(name, rings, mat, seg=18, cap_bottom=True, cap_top=True, smooth=True):
    """rings: [(z, rx, ry, y_center)] bottom -> top."""
    verts = []
    for (z, rx, ry, cy) in rings:
        for i in range(seg):
            a = 2.0 * math.pi * i / seg
            verts.append((math.cos(a) * rx, cy + math.sin(a) * ry, z))
    faces = []
    nr = len(rings)
    for r in range(nr - 1):
        for i in range(seg):
            a = r * seg + i
            b = r * seg + (i + 1) % seg
            c = (r + 1) * seg + (i + 1) % seg
            d = (r + 1) * seg + i
            faces.append((a, b, c, d))
    if cap_bottom:
        faces.append(tuple(range(seg - 1, -1, -1)))
    if cap_top:
        faces.append(tuple((nr - 1) * seg + i for i in range(seg)))
    return mesh_obj(name, verts, faces, mat, smooth)


def tube(name, p0, p1, prof, mat, seg=10, cap=True):
    """p0->p1 with prof [(t, radius)] along the axis."""
    p0 = Vector(p0)
    p1 = Vector(p1)
    d = p1 - p0
    L = d.length
    if L < 1e-6:
        return None
    dz = d / L
    up = Vector((0, 0, 1)) if abs(dz.z) < 0.9 else Vector((1, 0, 0))
    u = dz.cross(up).normalized()
    v = dz.cross(u).normalized()
    verts = []
    for (t, r) in prof:
        c = p0 + d * t
        for i in range(seg):
            a = 2.0 * math.pi * i / seg
            verts.append(c + u * (math.cos(a) * r) + v * (math.sin(a) * r))
    faces = []
    nr = len(prof)
    for k in range(nr - 1):
        for i in range(seg):
            a = k * seg + i
            b = k * seg + (i + 1) % seg
            c = (k + 1) * seg + (i + 1) % seg
            e = (k + 1) * seg + i
            faces.append((a, b, c, e))
    if cap:
        faces.append(tuple(range(seg - 1, -1, -1)))
        faces.append(tuple((nr - 1) * seg + i for i in range(seg)))
    return mesh_obj(name, verts, faces, mat, True)


def blob(name, center, radii, mat, useg=8, vseg=6):
    bm = bmesh.new()
    bmesh.ops.create_uvsphere(bm, u_segments=useg, v_segments=vseg, radius=1.0)
    for v in bm.verts:
        v.co.x = v.co.x * radii[0] + center[0]
        v.co.y = v.co.y * radii[1] + center[1]
        v.co.z = v.co.z * radii[2] + center[2]
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def bead(name, center, r, mat, subdiv=1):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=r)
    for v in bm.verts:
        v.co.x += center[0]
        v.co.y += center[1]
        v.co.z += center[2]
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.data.materials.append(mat)
    for p in ob.data.polygons:
        p.use_smooth = True
    return ob


def torus(name, center, axis, R, r, mat, major=10, minor=5):
    axis = Vector(axis).normalized()
    up = Vector((0, 0, 1)) if abs(axis.z) < 0.9 else Vector((1, 0, 0))
    u = axis.cross(up).normalized()
    v = axis.cross(u).normalized()
    verts = []
    for i in range(major):
        a = 2.0 * math.pi * i / major
        for j in range(minor):
            b = 2.0 * math.pi * j / minor
            rad = R + r * math.cos(b)
            off = (u * math.cos(a) + v * math.sin(a)) * rad + axis * (r * math.sin(b))
            verts.append(Vector(center) + off)
    faces = []
    for i in range(major):
        for j in range(minor):
            a = i * minor + j
            b = ((i + 1) % major) * minor + j
            c = ((i + 1) % major) * minor + (j + 1) % minor
            d = i * minor + (j + 1) % minor
            faces.append((a, b, c, d))
    return mesh_obj(name, verts, faces, mat, True)


def bead_chain(name, pts, r, mat):
    obs = []
    for i, p in enumerate(pts):
        obs.append(bead('%s_%02d' % (name, i), p, r, mat, 1))
    return obs


def catenary(p0, p1, sag, n):
    p0 = Vector(p0)
    p1 = Vector(p1)
    out = []
    for i in range(n):
        t = i / max(1, n - 1)
        p = p0.lerp(p1, t)
        p.z -= sag * math.sin(math.pi * t)
        out.append(p)
    return out


# ---------------------------------------------------------------------------------------------------------------------------
# MPFB
# ---------------------------------------------------------------------------------------------------------------------------
def asset(name, sub):
    AS = importlib.import_module("bl_ext.user_default.mpfb.services.assetservice").AssetService
    ext = {"skins": ".mhmat", "proxymeshes": ".proxy"}.get(sub, ".mhclo")
    p = AS.find_asset_absolute_path(name + "/" + name + ext, asset_subdir=sub)
    if p is None:
        p = AS.find_asset_absolute_path(name + ext, asset_subdir=sub)
    if p is None:
        raise RuntimeError("MPFB asset not found: %s/%s" % (sub, name))
    return p


def image_node(mat):
    if mat is None or not mat.use_nodes:
        return None
    bsdf = next((n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    if bsdf is None:
        return None
    for l in bsdf.inputs['Base Color'].links:
        if l.from_node.type == 'TEX_IMAGE' and l.from_node.image is not None:
            return l.from_node
    for n in mat.node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image is not None:
            return n
    return None


def img_array(img):
    try:
        _ = img.pixels[0]
    except Exception:
        pass
    w, h = img.size
    if w == 0 or h == 0:
        return None, 0, 0
    a = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(a)
    return a.reshape(-1, 4), w, h


def set_img(img, arr, w, h):
    img.pixels.foreach_set(arr.reshape(-1).astype(np.float32))
    img.pack()


def scale_hair(arr, mode):
    rgb = arr[:, :3]
    luma = rgb @ np.array([0.30, 0.59, 0.11], dtype=np.float32)
    if mode == 'silver':
        out = np.clip(luma[:, None] * 0.85 + 0.20, 0, 1)
        out = np.repeat(out, 3, axis=1) * np.array([1.0, 0.99, 0.97], dtype=np.float32)
    elif mode == 'grey':
        out = np.clip(luma[:, None] * 0.62 + 0.09, 0, 1)
        out = np.repeat(out, 3, axis=1) * np.array([0.92, 0.91, 0.90], dtype=np.float32)
    elif mode == 'black':
        out = np.clip(rgb * 0.22, 0, 1)
    elif mode == 'auburn':
        out = np.clip(rgb * np.array([1.30, 0.62, 0.36], dtype=np.float32), 0, 1)
    elif mode == 'golden':
        out = np.clip(rgb * np.array([1.35, 1.00, 0.52], dtype=np.float32), 0, 1)
    elif mode == 'darkbrown':
        out = np.clip(rgb * np.array([0.68, 0.52, 0.38], dtype=np.float32), 0, 1)
    else:
        out = rgb
    arr[:, :3] = out
    return arr


def find_base_image(role, spec):
    imgs = [im for im in bpy.data.images if im.size[0] > 0]
    def score(im):
        n = im.name.lower()
        if role in ('body', 'skin'):
            if 'diffuse' not in n: return -1
            if any(x in n for x in ('suit', 'shoes', spec['hair'].lower())): return -1
            return 10
        if role == 'suit':
            return 10 if 'diffuse' in n and ('elegantsuit' in n or spec.get('suit', '').lower() in n) else -1
        if role == 'shoes':
            return 10 if 'diffuse' in n and spec.get('shoes', '').lower() in n else -1
        if role == 'hair':
            return 10 if 'diffuse' in n and spec['hair'].lower() in n else -1
        if role == 'brows':
            return 10 if 'eyebrow' in n else -1
        if role == 'eyes':
            return 10 if ('eye' in n and 'brow' not in n and 'lash' not in n and 'diffuse' in n) or n.startswith('brown_eye') else -1
        return -1
    best = sorted(imgs, key=score, reverse=True)
    if best and score(best[0]) > 0:
        return best[0]
    return None


def fresh_mpfb_material(role, o, spec, fid, log):
    img = find_base_image(role, spec)
    if img is None:
        return
    arr, w, h = img_array(img)
    if arr is not None:
        if role == 'skin':
            rr, gg, bb = spec.get('skin_tint', (1.0, 1.0, 1.0))
            arr[:, 0] = np.clip(arr[:, 0] * rr, 0, 1)
            arr[:, 1] = np.clip(arr[:, 1] * gg, 0, 1)
            arr[:, 2] = np.clip(arr[:, 2] * bb, 0, 1)
        elif role == 'suit':
            luma = arr[:, :3] @ np.array([0.30, 0.59, 0.11], dtype=np.float32)
            tr, tg, tb = spec.get('suit_tint', (1.0, 1.0, 1.0))
            tint = np.where(luma[:, None] > 0.58, 0.97, 1.0) * np.array([tr, tg, tb], dtype=np.float32)
            arr[:, :3] = np.clip(arr[:, :3] * tint, 0, 1)
        elif role in ('hair', 'brows'):
            arr = scale_hair(arr, spec.get('hair_tint', 'keep'))
        set_img(img, arr, w, h)
    side = {'skin': 1024, 'suit': 512, 'hair': 512, 'brows': 128, 'eyes': 128, 'shoes': 128}.get(role, 256)
    if img.size[0] > side:
        img.scale(side, side)
        img.pack()
    # fresh, clean material: base-colour image only (hair keeps its alpha), so the glTF has no normal/rough maps
    m = bpy.data.materials.new('m_' + role + '_' + fid)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED')
    tex = nt.nodes.new('ShaderNodeTexImage')
    tex.image = img
    nt.links.new(tex.outputs['Color'], bsdf.inputs['Base Color'])
    bsdf.inputs['Roughness'].default_value = 0.78
    bsdf.inputs['Metallic'].default_value = 0.0
    if role == 'hair':
        nt.links.new(tex.outputs['Alpha'], bsdf.inputs['Alpha'])
        if hasattr(m, 'blend_method'):
            m.blend_method = 'CLIP'
        if hasattr(m, 'shadow_method'):
            m.shadow_method = 'CLIP'
        m.use_backface_culling = False
    else:
        bsdf.inputs['Alpha'].default_value = 1.0
    o.data.materials.clear()
    o.data.materials.append(m)
    log.append('%s %s %dx%d' % (role, img.name, img.size[0], img.size[1]))


def strip_and_apply(ob):
    if ob.data.shape_keys:
        ob.shape_key_clear()
    mw = ob.matrix_world.copy()
    ob.parent = None
    ob.matrix_world = mw
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    # apply EVERY modifier including the ARMATURE: MPFB meshes are bound in the MakeHuman pose and the mixamo rig
    # moves body + clothes + hair into the asset rest pose we build on; removing the armature modifier instead
    # leaves the body hands ~20 cm off the suit sleeves (measured 2026-12-17).
    for m in list(ob.modifiers):
        try:
            bpy.ops.object.modifier_apply(modifier=m.name)
        except Exception as e:
            print('WARN modifier', ob.name, m.name, e)
            ob.modifiers.remove(m)
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def decimate(ob, ratio):
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    d = ob.modifiers.new('dec', 'DECIMATE')
    d.ratio = ratio
    bpy.ops.object.modifier_apply(modifier='dec')


def find_bone(arm, suffix):
    for b in arm.data.bones:
        if b.name.lower().endswith(suffix.lower()):
            return arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local
    raise RuntimeError('bone %s not found in %s' % (suffix, [b.name for b in arm.data.bones]))


def body_xform(ob):
    bpy.ops.object.select_all(action='DESELECT')
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


# ---------------------------------------------------------------------------------------------------------------------------
# specs
# ---------------------------------------------------------------------------------------------------------------------------
SPECS = {
    'auction_baron': dict(gender=1.0, age=0.88, muscle=0.42, weight=0.42, height=0.64, race=(0.0, 1.0, 0.0),
                          skin='old_caucasian_male', skin_tint=(1.0, 0.97, 0.94), hair='short04', hair_tint='silver',
                          suit='male_elegantsuit01', suit_tint=(0.75, 0.75, 0.80), shoes='shoes01',
                          hat='tophat', tophat=True, vest=CHARCOAL, beard='silver', glasses=True,
                          chain='single', cravat=IVORY, signet=True, buttons=True, hand_tone=(0.58, 0.39, 0.30)),
    'auction_banker': dict(gender=1.0, age=0.68, muscle=0.45, weight=0.88, height=0.48, race=(0.0, 1.0, 0.0),
                           skin='middleage_caucasian_male', skin_tint=(1.14, 0.86, 0.80), hair='short02', hair_tint='darkbrown',
                           suit='male_elegantsuit01', suit_tint=(0.72, 0.78, 1.02), shoes='shoes02',
                           tophat=True, vest=NAVY, beard='dark', glasses=False,
                           chain='double', cravat=GOLDCLOTH, signet=True, buttons=True, hand_tone=(0.66, 0.36, 0.27)),
    'auction_magnate': dict(gender=1.0, age=0.42, muscle=0.55, weight=0.42, height=0.62, race=(0.0, 0.35, 0.65),
                            skin='middleage_asian_male', skin_tint=(0.98, 0.93, 0.87), hair='short03', hair_tint='black',
                            suit='male_elegantsuit01', suit_tint=(1.10, 0.78, 0.80), shoes='shoes01',
                            tophat=False, vest=GOLDCLOTH, beard=None, glasses=True,
                            chain='single', cravat=RUBY, signet=True, buttons=True, hand_tone=(0.56, 0.37, 0.25)),
    'auction_dowager': dict(gender=0.0, age=0.88, muscle=0.32, weight=0.55, height=0.42, race=(0.0, 1.0, 0.0),
                            skin='old_caucasian_female', skin_tint=(1.0, 0.96, 0.92), hair='short04', hair_tint='silver',
                            gown=BLACK, trim=GOLDCLOTH, accent=BLACK, hat=True, bun=True, body_dec=0.76,
                            jewellery='dowager'),
    'auction_heiress': dict(gender=0.0, age=0.28, muscle=0.36, weight=0.42, height=0.55, race=(0.0, 1.0, 0.0),
                            skin='young_caucasian_female', skin_tint=(1.02, 0.96, 0.90), hair='short02', hair_tint='golden',
                            gown=CREAM, trim=GOLDCLOTH, accent=IVORY, hat=True, bun=True, body_dec=0.80, hair_dec=0.50,
                            jewellery='heiress'),
    'auction_bankerwife': dict(gender=0.0, age=0.60, muscle=0.36, weight=0.52, height=0.50, race=(0.0, 0.85, 0.15),
                               skin='middleage_caucasian_female', skin_tint=(1.06, 0.94, 0.88), hair='short03', hair_tint='auburn',
                               gown=EMERALD, trim=GOLDCLOTH, accent=GOLDCLOTH, hat=True, bun=True, body_dec=0.80,
                               jewellery='bankerwife'),
    'auction_widow': dict(gender=0.0, age=0.55, muscle=0.34, weight=0.46, height=0.45, race=(0.0, 0.30, 0.70),
                          skin='middleage_asian_female', skin_tint=(1.0, 0.94, 0.86), hair='short04', hair_tint='black',
                          gown=BURGUNDY, trim=BLACK, accent=BLACK, hat=True, bun=True, body_dec=0.82,
                          jewellery='widow'),
}



def _arm_lift_plan(arm_paths, Hn):
    out = {}
    for sg in (1, -1):
        pts = [Vector(p) for p in (arm_paths or {}).get(sg, [])]
        pivot = Vector((sg * 0.115 * Hn, 0.0, 0.80 * Hn))
        theta = 0.0
        if len(pts) >= 2:
            tail = pts[-2:] if len(pts) >= 2 else pts
            tip = sum(tail, Vector((0, 0, 0))) / float(len(tail))
            ang = math.atan2(pivot.z - tip.z, abs(tip.x - pivot.x))
            theta = max(0.0, ang - math.radians(16.0))
            theta = min(theta, 1.05)
        out[sg] = (pivot, theta)
    return out


def _rot_xz(v, pivot, sg, theta, f=1.0):
    a = theta * f * sg
    if abs(a) < 1e-5:
        return v
    c, sn = math.cos(a), math.sin(a)
    dx, dz = v.x - pivot.x, v.z - pivot.z
    v.x = pivot.x + dx * c - dz * sn
    v.z = pivot.z + dx * sn + dz * c
    return v


def lift_mpfb_arms(ob, arm_paths, Hn, fid, role):
    """MapHuman's raw body/suit rest pose has the arms in an A-pose; the shared town clips expect a T-pose-like rest (~16 deg below
    horizontal). Rotate ONLY the vertices weighted to the arm chain (MPFB mixamorig Left/Right Arm/ForeArm/Hand groups), around the
    shoulder pivot, so sleeves/hands come up and nothing on the torso/skirt moves."""
    plan = _arm_lift_plan(arm_paths, Hn)
    moved = 0
    for sg, pre in ((1, 'Left'), (-1, 'Right')):
        pivot, theta = plan[sg]
        if theta < 0.02:
            continue
        pl = pre.lower()
        gids = set()
        bone_ids = set()
        for vg in ob.vertex_groups:
            full = vg.name.lower()
            if not full.startswith('mixamorig:') and not full.startswith('mixamo'):
                continue
            bone_ids.add(vg.index)
            base = full.split(':')[-1]
            if base.startswith(pl + 'arm') or base.startswith(pl + 'forearm') or base.startswith(pl + 'hand'):
                gids.add(vg.index)
        if not gids:
            continue
        for v in ob.data.vertices:
            if v.co.x * sg <= 0.0:
                continue
            aw = 0.0
            tw = 0.0
            for g in v.groups:
                if g.group not in bone_ids:
                    continue          # skip MakeHuman helper groups (Left/body/joint-* weight 1.0)
                tw += g.weight
                if g.group in gids:
                    aw += g.weight
            if aw <= 0.01:
                continue
            f = min(1.0, aw / max(tw, 1e-6))
            # full lift along the arm (A-pose->T-pose); near the shoulder the weights blend into the torso
            _rot_xz(v.co, pivot, sg, theta, f)
            moved += 1
    print('@@ ARM_REST', fid, role, 'moved', moved, 'plan', {k: round(v[1], 2) for k, v in plan.items()})
    return plan


def lift_arm_paths(arm_paths, plan):
    out = {}
    for sg in (1, -1):
        pivot, theta = plan[sg]
        pts = []
        for p in (arm_paths or {}).get(sg, []):
            v = Vector(p)
            _rot_xz(v, pivot, sg, theta, 1.0)
            pts.append((v.x, v.y, v.z))
        out[sg] = pts
    return out


# ---------------------------------------------------------------------------------------------------------------------------
# body / MPFB setup
# ---------------------------------------------------------------------------------------------------------------------------
def make_body(fid, spec, log):
    HS = importlib.import_module("bl_ext.user_default.mpfb.services.humanservice").HumanService
    info = HS._create_default_human_info_dict()
    ph = info["phenotype"]
    for k in ("gender", "age", "muscle", "weight", "height"):
        ph[k] = spec[k]
    ph["race"] = {"african": spec["race"][0], "caucasian": spec["race"][1], "asian": spec["race"][2]}
    ph["proportions"] = 0.65
    info["name"] = fid
    info["skin_mhmat"] = asset(spec["skin"], "skins")
    info["skin_material_type"] = "MAKESKIN"
    info["proxy"] = ""
    info["eyes"] = "low-poly/low-poly.mhclo"
    info["eyes_material_type"] = "GAMEENGINE"
    info["eyebrows"] = asset("eyebrow001", "eyebrows")
    info["eyelashes"] = ""
    info["hair"] = asset(spec["hair"], "hair")
    clothes = []
    if spec["gender"] > 0.5:
        clothes += [asset(spec["suit"], "clothes"), asset(spec["shoes"], "clothes")]
    info["clothes"] = clothes
    info["clothes_material_type"] = "MAKESKIN"
    settings = HS.get_default_deserialization_settings()
    settings["subdiv_levels"] = 0
    settings["override_rig"] = "mixamo"
    settings["override_skin_model"] = "MAKESKIN"
    basemesh = HS.deserialize_from_dict(info, settings)
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    bpy.context.view_layer.update()
    return basemesh, arm


def build(fid, spec):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")
    MATS.clear()
    log = []
    basemesh, arm = make_body(fid, spec, log)
    # bone anchors (native coordinates)
    B = {}
    for nm in ('Hips', 'Spine', 'Spine2', 'Neck', 'Head', 'LeftArm', 'LeftForeArm', 'LeftHand',
               'RightArm', 'RightForeArm', 'RightHand', 'LeftUpLeg', 'RightUpLeg'):
        B[nm] = find_bone(arm, nm)
    meshes = [o for o in bpy.data.objects if o.type == 'MESH']
    roles = {}
    for o in meshes:
        ln = o.name.lower()
        if 'body' in ln:
            roles[o] = 'body'
        elif 'eyebrow' in ln:
            roles[o] = 'brows'
        elif 'low-poly' in ln or 'eye' in ln:
            roles[o] = 'eyes'
        elif any(h in ln for h in ('short0', 'bob0', 'long0', 'braid', 'ponytail', 'afro', 'hair')):
            roles[o] = 'hair'
        elif any(s in ln for s in ('shoes',)):
            roles[o] = 'shoes'
        else:
            roles[o] = 'suit'
    # MPFB's separate eye/eyebrow meshes sit centimetres off the raw body head; drop them and build clean eyes + brows on the
    # measured face landmarks instead (2026-12-17: they rendered on the collar/hat for old/young phenotypes)
    for o in list(meshes):
        if roles[o] in ('eyes', 'brows'):
            meshes.remove(o)
            bpy.data.objects.remove(o, do_unlink=True)
    # keep the armature alive while we read anchors; strip meshes off it now
    for o in meshes:
        strip_and_apply(o)
    bpy.data.objects.remove(arm, do_unlink=True)
    # roles by object name again (names unchanged)
    body = None
    for o in meshes:
        if roles[o] == 'body':
            body = o
            break
    assert body is not None
    # raw body landmarks (the MPFB bind pose: arms in an A-pose; hands near the hips)
    all_bvs = [body.matrix_world @ v.co for v in body.data.vertices]
    ztop0 = max(v.z for v in all_bvs)
    head_pts0 = [v for v in all_bvs if v.z > 0.80 * ztop0 and abs(v.x) < 0.13]
    zn0 = min(v.z for v in head_pts0) if head_pts0 else 0.85 * ztop0
    hface0 = [v for v in all_bvs if v.z > ztop0 - 0.21 and v.z < ztop0 - 0.04 and abs(v.x) < 0.10]
    hface_y0 = min(v.y for v in hface0) if hface0 else -0.09
    hhead = [v for v in all_bvs if v.z > zn0 - 0.01 and abs(v.x) < 0.13]
    hcx = 0.5 * (min(v.x for v in hhead) + max(v.x for v in hhead))
    hcy = 0.5 * (min(v.y for v in hhead) + max(v.y for v in hhead))
    htop = max(v.z for v in hhead)
    # measured arm centreline per side: x bins along the A-pose arm (z > 0.45H, outside the torso)
    arm_paths = {}
    for sg in (-1, 1):
        path = []
        for xb in (0.20, 0.24, 0.28, 0.32, 0.36, 0.40, 0.44, 0.47):
            pts = [v for v in all_bvs if v.x * sg > 0.15 and abs(v.x - sg * xb) < 0.022 and v.z > 0.45 * ztop0]
            if len(pts) >= 4:
                path.append((sum(v.x for v in pts) / len(pts), sum(v.y for v in pts) / len(pts), sum(v.z for v in pts) / len(pts)))
        arm_paths[sg] = path
    if spec['gender'] > 0.5:
        # the men get tailored hands built at the suit cuffs: MPFB's body bind pose and the suit asset's sleeves are ~20 cm
        # apart at the wrist (measured 2026-12-17), so the bare hands would float beside the cuffs
        bm = bmesh.new()
        bm.from_mesh(body.data)
        killed = [f for f in bm.faces if abs(f.calc_center_median().x) > 0.28]
        bmesh.ops.delete(bm, geom=killed, context='FACES')
        bm.to_mesh(body.data)
        bm.free()
    # women: keep only the head/neck and hands from the bare body (the gown covers the rest)
    if spec['gender'] < 0.5:
        bm = bmesh.new()
        bm.from_mesh(body.data)
        killed = []
        for f in bm.faces:
            c = f.calc_center_median()
            keep = (c.z > zn0 - 0.02 and abs(c.x) < 0.16) or (abs(c.x) > 0.265 and c.z > 0.47 * ztop0)
            if not keep:
                killed.append(f)
        bmesh.ops.delete(bm, geom=killed, context='FACES')
        bm.to_mesh(body.data)
        bm.free()
    decimate(body, spec.get('body_dec', 0.48 if spec['gender'] > 0.5 else 0.72))
    for o in meshes:
        if o is body:
            continue
        r = roles[o]
        if r == 'suit':
            decimate(o, spec.get('suit_dec', 0.42))
        elif r == 'shoes':
            decimate(o, 0.40)
        elif r == 'hair':
            decimate(o, spec.get('hair_dec', 0.50))
    # put each MPFB hair shell on the measured head top/centre (their raw meshes sit low on these phenotypes)
    for o in meshes:
        if roles[o] != 'hair':
            continue
        hvs = [o.matrix_world @ v.co for v in o.data.vertices]
        hzmax = max(v.z for v in hvs)
        hx = 0.5 * (min(v.x for v in hvs) + max(v.x for v in hvs))
        hy = 0.5 * (min(v.y for v in hvs) + max(v.y for v in hvs))
        dx, dy, dz = hcx - hx, (hcy + 0.012) - hy, (htop + 0.012) - hzmax
        for v in o.data.vertices:
            v.co.x += dx
            v.co.y += dy
            v.co.z += dz
    # fresh materials: base-colour image only (hair alpha kept)
    for o in meshes:
        role = roles[o]
        fresh_mpfb_material('skin' if role == 'body' else role, o, spec, fid, log)
    # put the raw MPFB A-pose arms into the T-pose-like rest the town clips expect (arm-weighted vertices only; torso/skirt untouched)
    lift_objs = [body] + [o for o in meshes if roles[o] == 'suit']
    plan = _arm_lift_plan(arm_paths, max((body.matrix_world @ v.co).z for v in body.data.vertices))
    for lo in lift_objs:
        lift_mpfb_arms(lo, arm_paths, max((body.matrix_world @ v.co).z for v in body.data.vertices), fid, roles[lo])
    arm_paths = lift_arm_paths(arm_paths, plan)
    # anchors from the actual (possibly masked) geometry: MPFB's rig defaults do not follow every phenotype exactly
    bvs = [body.matrix_world @ v.co for v in body.data.vertices]
    z_top = max(v.z for v in bvs)
    z_bot = 0.0
    Hn = z_top - z_bot
    head_pts = [v for v in bvs if abs(v.x) < 0.12 and v.z > 0.55 * Hn]
    neck_geom = min(v.z for v in head_pts) if head_pts else 0.86 * Hn
    face_pts = [v for v in bvs if abs(v.x) < 0.11 and v.z > z_top - 0.21 and v.z < z_top - 0.03]
    face_front = min(v.y for v in face_pts) if face_pts else -0.09
    suit_obs = [o for o in meshes if roles[o] == 'suit']
    if suit_obs:
        svs = [o.matrix_world @ v.co for o in suit_obs for v in o.data.vertices]
        sh_pts = [v for v in svs if 0.13 < abs(v.x) < 0.34 and v.z > 0.55 * Hn]
        shoulder_z = (max(v.z for v in sh_pts) - 0.03) if sh_pts else 0.85 * Hn
        torso_pts = [v for v in svs if abs(v.x) < 0.16 and v.z > 0.5 * Hn]
        front = min(v.y for v in torso_pts) if torso_pts else -0.15
        suit_front = front
    else:
        shoulder_z = 0.855 * Hn
        suit_front = -0.14
    waist_z = 0.612 * Hn
    chest_z = 0.742 * Hn
    head_z = z_top - 0.105
    hips_z = 0.56 * Hn
    spine2_z = chest_z
    neck_z = neck_geom
    print('@@', fid, 'Hn', round(Hn, 3), 'top', round(z_top, 3), 'neck_geom', round(neck_geom, 3), 'face_front', round(face_front, 3),
          'shoulder', round(shoulder_z, 3), 'waist', round(waist_z, 3), 'chest', round(chest_z, 3),
          'meshes', [(o.name, len(o.data.polygons)) for o in meshes])

    def front_y(z, xwin=0.09):
        pts = [v for v in bvs if abs(v.z - z) < 0.045 and abs(v.x) < xwin]
        if pts:
            return min(v.y for v in pts)
        pts = [v for v in bvs if abs(v.z - z) < 0.12 and abs(v.x) < xwin]
        if pts:
            return min(v.y for v in pts)
        return suit_front

    suit_cuffs = []
    if suit_obs:
        svs2 = [o.matrix_world @ v.co for o in suit_obs for v in o.data.vertices]
        for sg in (-1, 1):
            side_vs = [v for v in svs2 if v.x * sg > 0.15]
            mx = max(v.x * sg for v in side_vs)
            tip = [v for v in side_vs if v.x * sg > mx - 0.045]
            c = Vector((sum(v.x for v in tip) / len(tip), sum(v.y for v in tip) / len(tip), sum(v.z for v in tip) / len(tip)))
            # direction along the last 16 cm of sleeve
            mid = [v for v in side_vs if mx - 0.18 < v.x * sg < mx - 0.09]
            if mid:
                m = Vector((sum(v.x for v in mid) / len(mid), sum(v.y for v in mid) / len(mid), sum(v.z for v in mid) / len(mid)))
                d = (c - m)
            else:
                d = Vector((sg, 0, -0.4))
            suit_cuffs.append((sg, c, d.normalized() if d.length > 1e-5 else Vector((sg, 0, 0))))
    obs = []
    if spec['gender'] > 0.5:
        obs += build_man(fid, spec, meshes, body, B, Hn, z_top, z_bot, shoulder_z, neck_z, head_z, hips_z, spine2_z, front_y, face_front, suit_cuffs)
    else:
        obs += build_woman(fid, spec, meshes, body, B, Hn, z_top, z_bot, shoulder_z, neck_z, head_z, hips_z, spine2_z, front_y, face_front, arm_paths)

    print('@@ PARTS', fid, [(o.name, sum(len(p.vertices) - 2 for p in o.data.polygons)) for o in bpy.data.objects if o.type == 'MESH'])
    # join everything into one mesh named after the character
    allobs = [o for o in bpy.data.objects if o.type == 'MESH']
    bpy.ops.object.select_all(action='DESELECT')
    for o in allobs:
        o.select_set(True)
    body.select_set(True)
    bpy.context.view_layer.objects.active = body
    bpy.ops.object.join()
    body.name = fid
    body.data.name = fid
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
    # export source GLB (unrigged) - the town rigger fits the 24-bone skeleton and the 9 clips
    os.makedirs(OUT, exist_ok=True)
    path = os.path.join(OUT, fid + '_src.glb')
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=82,
                              export_apply=False, export_animations=False, export_yup=True, use_selection=True)
    print('@@ SRC', fid, os.path.getsize(path), 'tris', tris, 'mats', [m.name for m in body.data.materials if m],
          'images', [(im.name, tuple(im.size)) for im in bpy.data.images if im.size[0] > 0], 'log', log)
    if RENDER:
        render_src(fid, path)
    return path



def add_face_features(made, fid, spec, z_top, face_front, Hn):
    """Clean eyes and brows on the measured face (MPFB's own eye/brow proxies were misregistered on these phenotypes)."""
    k = Hn / 1.7
    white = mk_mat('eye_white_' + fid, (0.62, 0.58, 0.52), 0.32)
    iris_c = spec.get('eye_color', (0.035, 0.020, 0.012))
    iris = mk_mat('eye_iris_' + fid, iris_c, 0.25)
    brow_c = {'silver': (0.62, 0.62, 0.64), 'grey': (0.45, 0.45, 0.46), 'black': (0.03, 0.025, 0.025),
              'auburn': (0.20, 0.08, 0.04), 'golden': (0.34, 0.24, 0.11), 'darkbrown': (0.09, 0.06, 0.04)}.get(spec.get('hair_tint', 'darkbrown'), (0.09, 0.06, 0.04))
    brow = mk_mat('brow_' + fid, brow_c, 0.85)
    ez = z_top - 0.114 * k
    for sg in (-1, 1):
        ex = sg * 0.032 * k
        ey = face_front + 0.026 * k
        made.append(blob('eyeball_%d' % sg, (ex, ey, ez), (0.0108 * k, 0.0068 * k, 0.0062 * k), white, 8, 5))
        made.append(blob('iris_%d' % sg, (ex, ey - 0.0056 * k, ez - 0.0005 * k), (0.0058 * k, 0.0042 * k, 0.0058 * k), iris, 8, 5))
        made.append(blob('brow_%d' % sg, (sg * 0.034 * k, face_front + 0.017 * k, ez + 0.023 * k), (0.020 * k, 0.0065 * k, 0.0036 * k), brow, 8, 4))


# ---------------------------------------------------------------------------------------------------------------------------
# male additions
# ---------------------------------------------------------------------------------------------------------------------------
def build_man(fid, spec, meshes, body, B, Hn, z_top, z_bot, shoulder_z, neck_z, head_z, hips_z, spine2_z, front_y, face_front, suit_cuffs=None):
    made = []
    k = Hn / 1.7
    waist_z = 0.612 * Hn
    chest_z = 0.742 * Hn
    gold = mk_mat('gold_' + fid, GOLD, 0.32)
    gold_d = mk_mat('goldd_' + fid, GOLD_DARK, 0.40)
    vest_m = mk_mat('vest_' + fid, spec['vest'], 0.72)
    if spec['vest'] == GOLDCLOTH:
        vest_m = mk_mat('vest_' + fid, GOLDCLOTH, 0.55)
    cravat_m = mk_mat('cravat_' + fid, spec['cravat'], 0.65)
    add_face_features(made, fid, spec, z_top, face_front, Hn)
    # waistcoat front panel follows the torso front (curved grid, V neckline)
    zs = [waist_z - 0.012 * k, waist_z + 0.055 * k, waist_z + 0.12 * k, chest_z - 0.015 * k, chest_z + 0.055 * k, chest_z + 0.12 * k]
    xs = [-0.145, -0.10, -0.05, 0.0, 0.05, 0.10, 0.145]
    top_xs = [-0.145, -0.10, -0.05, 0.0, 0.05, 0.10, 0.145]
    verts = []
    for r, z in enumerate(zs):
        fy = front_y(z, 0.1)
        for i, x in enumerate(xs):
            xx = x * k
            bow = 0.058 * k * (abs(x) / 0.145) ** 1.8
            zz = z
            if r >= 4:
                vdrop = 0.085 * k * max(0.0, 1.0 - abs(x) / 0.085)
                zz = z - (0.0 if r == 5 else vdrop * 0.6) - vdrop
                if abs(x) > 0.10:
                    zz = z + 0.02 * k
            verts.append((xx, fy - 0.012 + bow, zz))
    faces = []
    nx = len(xs)
    for r in range(len(zs) - 1):
        for i in range(nx - 1):
            a = r * nx + i
            faces.append((a, a + 1, a + 1 + nx, a + nx))
    made.append(mesh_obj('vest', verts, faces, vest_m, True))
    # cravat / ascot at the neck front
    cy = front_y(chest_z + 0.06, 0.08)
    made.append(blob('cravat', (0.0, cy - 0.020, chest_z + 0.06), (0.042, 0.030, 0.05), cravat_m, 10, 6))
    made.append(blob('cravat_knot', (0.0, cy - 0.026, chest_z + 0.115), (0.026, 0.022, 0.022), cravat_m, 8, 5))
    made.append(bead('cravat_pin', (0.0, cy - 0.054, chest_z + 0.065), 0.014, gold, 1))

    # waistcoat buttons
    if spec.get('buttons', True):
        for kb in range(6):
            z = waist_z + 0.018 + kb * (chest_z - 0.01 - waist_z) / 5.0
            made.append(bead('btn_%d' % kb, (0.0, front_y(z, 0.05) - 0.032, z), 0.0105, gold, 1))
    # watch chain across the waistcoat
    p0 = Vector((-0.085 * Hn / 1.7, front_y(waist_z + 0.055, 0.1) - 0.028, waist_z + 0.06))
    p1 = Vector((0.082 * Hn / 1.7, front_y(waist_z + 0.055, 0.1) - 0.028, waist_z + 0.07))
    made += bead_chain('chain', catenary(p0, p1, 0.055, 17), 0.0115, gold)
    # chain drop to the fob pocket
    p2 = Vector((0.074 * Hn / 1.7, front_y(waist_z + 0.02, 0.1) - 0.028, waist_z + 0.01))
    made.append(bead('fob', p2, 0.017, gold, 1))
    if spec.get('chain') == 'double':
        p1b = Vector((-0.07 * Hn / 1.7, front_y(waist_z + 0.03, 0.1) - 0.03, waist_z + 0.035))
        made += bead_chain('chain2', catenary(p1, p1b, 0.045, 12), 0.0105, gold)
        made.append(bead('fob2', p1b, 0.015, gold, 1))
    # tailored hands at the actual suit cuffs, gold cufflinks and signet ring
    skin_m = mk_mat('hand_' + fid, spec.get('hand_tone', (0.60, 0.42, 0.33)), 0.72)
    signet_done = False
    for (sg, c, d) in (suit_cuffs or []):
        # mitten palm + thumb along the sleeve direction
        made.append(tube('hand_%d' % sg, c - d * 0.01, c + d * 0.095, [(0.0, 0.030), (0.40, 0.040), (0.78, 0.036), (1.0, 0.018)], skin_m, 8))
        up = Vector((0, 0, 1))
        u = d.cross(up)
        if u.length < 1e-4:
            u = Vector((1, 0, 0))
        u.normalize()
        made.append(blob('thumb_%d' % sg, c + d * 0.045 + u * 0.036 * sg + Vector((0, -0.006, 0)), (0.022, 0.026, 0.016), skin_m, 6, 4))
        made.append(torus('cufflink_%d' % sg, c - d * 0.012, d, 0.034, 0.007, gold, 8, 4))
        if spec.get('signet', True) and not signet_done and sg < 0:
            fp = c + d * 0.072
            made.append(torus('signet', fp + Vector((0, -0.006, 0.018)), (0, 1, 0), 0.015, 0.006, gold, 8, 4))
            made.append(bead('signet_top', fp + Vector((0, -0.012, 0.036)), 0.012, gold, 1))
            signet_done = True
    # gold-rimmed spectacles
    k = Hn / 1.7
    if spec.get('glasses'):
        eye_z = z_top - 0.105 * k
        fy = face_front + 0.012 * k
        for x in (-0.034 * k, 0.034 * k):
            made.append(torus('lens_%d' % int(x * 1000), (x, fy, eye_z), (0, -1, 0), 0.023 * k, 0.0048 * k, gold, 10, 4))
        made.append(blob('bridge', (0.0, fy, eye_z + 0.006), (0.014 * k, 0.004, 0.004), gold, 6, 4))
        for sg in (-1, 1):
            made.append(blob('temple_%d' % sg, (sg * 0.067 * k, fy + 0.055 * k, eye_z + 0.004), (0.004, 0.06 * k, 0.004), gold, 6, 4))
    # beard / moustache
    if spec.get('beard'):
        bcol = (0.82, 0.82, 0.84) if spec['beard'] == 'silver' else (0.07, 0.055, 0.045)
        bm_mat = mk_mat('beard_' + fid, bcol, 0.9)
        fy = face_front + 0.004
        chin_z = z_top - 0.195 * k
        # jaw beard: overlapping blobs round the chin and jawline
        made.append(blob('beard_chin', (0.0, fy + 0.026 * k, chin_z + 0.004 * k), (0.050 * k, 0.042 * k, 0.048 * k), bm_mat, 10, 7))
        for sg in (-1, 1):
            made.append(blob('beard_side_%d' % sg, (sg * 0.052 * k, fy + 0.042 * k, chin_z + 0.034 * k), (0.022 * k, 0.032 * k, 0.042 * k), bm_mat, 8, 6))
        # moustache
        for sg in (-1, 1):
            made.append(blob('moust_%d' % sg, (sg * 0.025 * k, face_front - 0.004 * k, z_top - 0.148 * k), (0.032 * k, 0.015 * k, 0.013 * k), bm_mat, 8, 5))
    # top hat
    if spec.get('tophat'):
        hat_m = mk_mat('hat_' + fid, BLACK, 0.55)
        band_m = mk_mat('band_' + fid, GOLDCLOTH, 0.45)
        hat_z = z_top - 0.025 * k
        crown_h = 0.20 * k
        brim_r = 0.185 * k
        crown_r = 0.100 * k
        cy = face_front + 0.105 * k
        rings_b = [(hat_z, brim_r * 1.04, brim_r * 1.04, cy), (hat_z + 0.012 * k, brim_r, brim_r, cy),
                   (hat_z + 0.022 * k, crown_r * 0.98, crown_r * 0.98, cy)]
        made.append(lathe('hat_brim', rings_b, hat_m, 22, True, True))
        rings_c = [(hat_z + 0.018 * k, crown_r, crown_r * 0.94, cy), (hat_z + crown_h * 0.55, crown_r * 0.99, crown_r * 0.93, cy),
                   (hat_z + crown_h, crown_r * 1.02, crown_r * 0.97, cy)]
        made.append(lathe('hat_crown', rings_c, hat_m, 22, False, True))
        rings_g = [(hat_z + 0.03 * k, crown_r * 1.012, crown_r * 0.952, cy), (hat_z + 0.062 * k, crown_r * 1.012, crown_r * 0.952, cy)]
        made.append(lathe('hat_band', rings_g, band_m, 22, False, False))
    return made


# ---------------------------------------------------------------------------------------------------------------------------
# female additions
# ---------------------------------------------------------------------------------------------------------------------------
def build_woman(fid, spec, meshes, body, B, Hn, z_top, z_bot, shoulder_z, neck_z, head_z, hips_z, spine2_z, front_y, face_front, arm_paths=None):
    made = []
    k = Hn / 1.7
    waist_z = 0.612 * Hn
    bust_z = 0.742 * Hn
    gown_m = mk_mat('gown_' + fid, spec['gown'], 0.62)
    trim_m = mk_mat('trim_' + fid, spec['trim'], 0.5)
    accent_m = mk_mat('accent_' + fid, spec['accent'], 0.72)
    gold = mk_mat('gold_' + fid, GOLD, 0.3)
    gold_d = mk_mat('goldd_' + fid, GOLD_DARK, 0.38)
    add_face_features(made, fid, spec, z_top, face_front, Hn)
    # floor-length bustle skirt (front hem slightly off the floor, fuller at the back)
    hem = z_bot + 0.018
    prof = [
        (hem, 0.33 * k, 0.40 * k, 0.085 * k),
        (hem + 0.06 * k, 0.325 * k, 0.40 * k, 0.10 * k),
        (hem + 0.26 * k, 0.29 * k, 0.36 * k, 0.11 * k),
        (hem + 0.50 * k, 0.25 * k, 0.31 * k, 0.09 * k),
        (hem + 0.78 * k, 0.21 * k, 0.26 * k, 0.075 * k),
        (waist_z - 0.05 * k, 0.175 * k, 0.215 * k, 0.05 * k),
        (waist_z, 0.145 * k, 0.165 * k, 0.015 * k),
    ]
    made.append(lathe('skirt', prof, gown_m, 26, True, False))
    # overskirt / apron drape with the bustle bunch at the back
    # 2026-12-17: +0.03 m clear of the skirt (8 mm was too thin: the skirt poked through the overskirt in patches once skinned)
    prof2 = [
        (hem + 0.24 * k, 0.335 * k, 0.405 * k, 0.13 * k),
        (hem + 0.46 * k, 0.305 * k, 0.375 * k, 0.14 * k),
        (hem + 0.68 * k, 0.275 * k, 0.34 * k, 0.145 * k),
        (waist_z - 0.03 * k, 0.19 * k, 0.24 * k, 0.07 * k),
    ]
    made.append(lathe('overskirt', prof2, accent_m, 26, False, False))
    # gold / trim hem band
    band = [(hem + 0.015 * k, 0.336 * k, 0.406 * k, 0.085 * k), (hem + 0.065 * k, 0.331 * k, 0.405 * k, 0.10 * k)]
    made.append(lathe('hem_trim', band, trim_m, 26, False, False))
    # fitted bodice from waist to shoulder/neck
    bprof = [
        (waist_z - 0.01, 0.147 * k, 0.168 * k, 0.012 * k),
        (waist_z + 0.09 * k, 0.165 * k, 0.18 * k, 0.008 * k),
        (bust_z, 0.20 * k, 0.165 * k, 0.0),
        (0.5 * (bust_z + shoulder_z), 0.205 * k, 0.145 * k, 0.0),
        (shoulder_z - 0.015 * k, 0.19 * k, 0.12 * k, 0.0),
        (neck_z - 0.035 * k, 0.085 * k, 0.08 * k, 0.005 * k),
        (neck_z + 0.012 * k, 0.062 * k, 0.062 * k, 0.005 * k),
    ]
    made.append(lathe('bodice', bprof, gown_m, 24, False, False))
    # collar / shoulder bertha ruffle
    made.append(lathe('collar', [(neck_z - 0.02 * k, 0.072 * k, 0.072 * k, 0.005 * k),
                                 (neck_z + 0.035 * k, 0.064 * k, 0.064 * k, 0.005 * k)], trim_m, 16, False, False))
    # puffed sleeves along the measured arm centreline (MPFB raw A-pose: hands by the hips)
    for pre, sg in (('Left', 1), ('Right', -1)):
        ap = (arm_paths or {}).get(sg, [])
        if len(ap) >= 5:
            pts = [Vector(p) for p in ap]
            sh = pts[0] + Vector((sg * 0.025 * k, 0, 0.035 * k))
            el = pts[len(pts) // 2]
            wr = pts[min(len(pts) - 2, 5)] + (pts[min(len(pts) - 2, 5)] - pts[min(len(pts) - 3, 4)]).normalized() * 0.02
        else:
            sh = Vector((sg * 0.19 * k, -0.02, shoulder_z - 0.03))
            el = Vector((sg * 0.32 * k, -0.04, 0.5 * (shoulder_z + waist_z)))
            wr = Vector((sg * 0.42 * k, -0.05, waist_z + 0.02))
        made.append(tube('puff_' + pre, sh, el, [(0.0, 0.062 * k), (0.25, 0.090 * k), (0.62, 0.098 * k), (0.95, 0.068 * k), (1.0, 0.056 * k)], gown_m, 10))
        made.append(tube('sleeve_' + pre, el, wr, [(0.0, 0.058 * k), (0.35, 0.060 * k), (0.85, 0.044 * k), (1.0, 0.039 * k)], gown_m, 10))
        made.append(tube('cuff_' + pre, el.lerp(wr, 0.84), wr + (wr - el).normalized() * 0.02, [(0.0, 0.047 * k), (1.0, 0.042 * k)], trim_m, 10))
        # shoulder seam puff knot
        made.append(blob('shoulder_%s' % pre, sh + Vector((sg * 0.015 * k, 0, 0.012 * k)), (0.078 * k, 0.082 * k, 0.072 * k), gown_m, 8, 6))
        # bracelet at the wrist (gold)
        axis = wr - el
        made.append(torus('bracelet_%s' % pre, wr - axis.normalized() * 0.04, axis, 0.050 * k, 0.009 * k, gold, 10, 4))
    # hair bun at the back of the head
    if spec.get('bun'):
        btint = {'silver': (0.72, 0.72, 0.74), 'black': (0.035, 0.03, 0.03), 'auburn': (0.26, 0.10, 0.05), 'golden': (0.46, 0.32, 0.15), 'darkbrown': (0.12, 0.08, 0.05)}.get(spec.get('hair_tint', 'darkbrown'), (0.12, 0.08, 0.05))
        bun_m = mk_mat('bun_' + fid, btint, 0.85)
        made.append(blob('bun', (0.0, face_front + 0.185 * k, z_top - 0.075 * k), (0.072 * k, 0.064 * k, 0.066 * k), bun_m, 10, 7))
    # hat (wide-brim tilt with crown + gold pin)
    if spec.get('hat'):
        hat_m = accent_m if spec['accent'] != BLACK else mk_mat('hat_' + fid, BLACK, 0.6)
        if spec['gown'] == BLACK:
            hat_m = mk_mat('hat_' + fid, (0.02, 0.018, 0.024), 0.55)
        htop = z_top
        cz = htop - 0.008 * k
        cy = face_front + 0.10 * k
        w = 0.20 * k
        rings_b = [(cz, w, w * 0.86, cy), (cz + 0.012 * k, w * 0.86, w * 0.76, cy), (cz + 0.022 * k, 0.085 * k, 0.08 * k, cy)]
        made.append(lathe('hat_brim', rings_b, hat_m, 18, True, True))
        rings_c = [(cz + 0.018 * k, 0.086 * k, 0.081 * k, cy), (cz + 0.07 * k, 0.078 * k, 0.073 * k, cy),
                   (cz + 0.105 * k, 0.06 * k, 0.056 * k, cy)]
        made.append(lathe('hat_crown', rings_c, hat_m, 18, False, True))
        made.append(lathe('hat_band', [(cz + 0.025 * k, 0.088 * k, 0.083 * k, cy), (cz + 0.045 * k, 0.086 * k, 0.081 * k, cy)], trim_m, 18, False, False))
        made.append(bead('hat_pin', (0.065 * k, cy - 0.08 * k, cz + 0.055 * k), 0.014 * k, gold, 1))
    # jewellery
    jw = spec['jewellery']
    fy_bust = front_y(bust_z, 0.12) - 0.022
    # necklace always: beads draped on the chest
    n = 15
    npts = []
    for i in range(n):
        t = i / (n - 1)
        x = (-0.085 + 0.17 * t) * k
        z = (neck_z - 0.045 - 0.075 * math.sin(math.pi * t)) * 1.0 + (1 - k) * 0.0
        # z scale around neck: keep relative to neck
        z = neck_z - 0.04 * k - 0.07 * k * math.sin(math.pi * t)
        y = fy_bust * 0.35 + (front_y(z, 0.11) - 0.018) * 0.65 - 0.006
        npts.append((x, y, z))
    made += bead_chain('necklace', npts, 0.0085 * k, gold)
    # pendant / locket
    if jw in ('dowager', 'heiress', 'bankerwife', 'widow'):
        pz = neck_z - 0.115 * k
        py = front_y(pz, 0.1) - 0.028
        made.append(blob('pendant', (0.0, py, pz), (0.022 * k, 0.012 * k, 0.03 * k), gold, 10, 6))
        if jw == 'bankerwife':
            made.append(blob('pendant_gem', (0.0, py - 0.009 * k, pz - 0.004 * k), (0.011 * k, 0.008 * k, 0.014 * k), mk_mat('gem_em', EMERALD, 0.25), 8, 5))
        elif jw == 'heiress':
            made.append(blob('pendant_gem', (0.0, py - 0.009 * k, pz - 0.004 * k), (0.011 * k, 0.008 * k, 0.014 * k), mk_mat('gem_dia', (0.9, 0.9, 0.85), 0.2), 8, 5))
        elif jw == 'widow':
            made.append(blob('pendant_gem', (0.0, py - 0.009 * k, pz - 0.004 * k), (0.012 * k, 0.008 * k, 0.016 * k), mk_mat('gem_dark', (0.05, 0.03, 0.03), 0.3), 8, 5))
    # brooch at the bodice centre
    bz = bust_z + 0.005
    by = front_y(bz, 0.1) - 0.03
    made.append(blob('brooch', (0.0, by, bz), (0.026 * k, 0.012 * k, 0.032 * k), gold, 10, 6))
    gemcol = {'dowager': (0.04, 0.04, 0.05), 'heiress': (0.85, 0.82, 0.7), 'bankerwife': EMERALD, 'widow': RUBY}[jw]
    made.append(blob('brooch_gem', (0.0, by - 0.010 * k, bz), (0.014 * k, 0.008 * k, 0.019 * k), mk_mat('gem_' + jw, gemcol, 0.28), 8, 5))
    # earrings
    ear_z = head_z + 0.075
    for sg in (-1, 1):
        ex = sg * 0.078 * k
        ey = face_front + 0.085 * k
        made.append(bead('earring_%d' % sg, (ex, ey, z_top - 0.105 * k), 0.010 * k, gold, 1))
    # bodice gold buttons
    for i in range(5):
        z = waist_z + 0.02 + i * (bust_z - waist_z - 0.015) / 4.0
        made.append(bead('fb_%d' % i, (0.0, front_y(z, 0.06) - 0.028, z), 0.010 * k, gold, 1))
    # tiara pins for the heiress
    if jw == 'heiress':
        for i, x in enumerate((-0.055, -0.028, 0.0, 0.028, 0.055)):
            hh = 0.035 * k if i == 2 else (0.026 * k if abs(x) < 0.04 else 0.018 * k)
            made.append(bead('tiara_%d' % i, (x * k, face_front + 0.02 * k, z_top - 0.06 * k + hh), 0.012 * k, gold, 1))
    # widow: black lace veil band over the hat and a cameo choker
    if jw == 'widow':
        made.append(lathe('choker', [(neck_z - 0.01 * k, 0.066 * k, 0.066 * k, 0.005 * k), (neck_z + 0.012 * k, 0.063 * k, 0.063 * k, 0.005 * k)],
                          mk_mat('velvet_' + fid, BLACK, 0.7), 16, False, False))
    return made


# ---------------------------------------------------------------------------------------------------------------------------
# source render (for iteration)
# ---------------------------------------------------------------------------------------------------------------------------
def render_src(fid, path):
    sc = bpy.context.scene
    engines = [i.identifier for i in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items]
    sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in engines else "BLENDER_EEVEE"
    w = bpy.data.worlds.new("w")
    w.use_nodes = True
    next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs[0].default_value = (0.42, 0.38, 0.33, 1.0)
    sc.world = w
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.rotation_euler = (0.55, 0.2, 0.35)
    sun.data.energy = 3.6
    sc.collection.objects.link(sun)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    sc.render.resolution_x, sc.render.resolution_y = 520, 760
    cam.location = (0, -4.3, 1.0)
    cam.rotation_euler = (math.radians(88), 0, 0)
    cam.data.lens = 55
    os.makedirs(RENDER, exist_ok=True)
    sc.render.filepath = os.path.join(RENDER, fid + "_full.png")
    bpy.ops.render.render(write_still=True)
    cam.location = (0, -1.35, 1.56)
    cam.rotation_euler = (math.radians(86), 0, 0)
    cam.data.lens = 85
    sc.render.filepath = os.path.join(RENDER, fid + "_head.png")
    bpy.ops.render.render(write_still=True)


for fid, spec in SPECS.items():
    if ONLY and fid not in ONLY:
        continue
    build(fid, spec)
