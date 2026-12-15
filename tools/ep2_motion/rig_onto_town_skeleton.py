"""Rig an unrigged Tripo T-pose character onto townswoman_lady's skeleton (the Tripo town bone names) and keep the hotel's 6 town clips.
Founder 2026-12-15: the Grand Hotel parlour girls (hotel_scarlett / hotel_daisy). Blender heat weighting fails on Tripo meshes (not
watertight, even through a voxel proxy), so weights are region-aware nearest-segment: arms by a band round the fitted arm line (ARM_R;
0.13 for a robe with sleeves), legs below the crotch by side, the skirt band shared with the upper legs, the head above the neck.
Then tools/ep2_forge/gltfpack_safe.sh out.glb game.glb 0.3.
  blender -b --factory-startup -P rig_onto_town_skeleton.py -- <townswoman_lady.glb> <mesh.glb> <height> <out.glb> <debug_dir> [ARM_R]"""
import bpy, sys, os, math
from mathutils import Vector
a = sys.argv[sys.argv.index('--')+1:]
LADY, SRC, H, OUT, DBG = a[0], a[1], float(a[2]), a[3], a[4]
ARM_R = float(a[5]) if len(a) > 5 else 0.09
os.makedirs(DBG, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=LADY)
arm = next(o for o in bpy.context.scene.objects if o.type == 'ARMATURE')
for o in [o for o in bpy.context.scene.objects if o.type == 'MESH']:
    bpy.data.objects.remove(o)
before = set(bpy.context.scene.objects)
bpy.ops.import_scene.gltf(filepath=SRC)
body = next(o for o in bpy.context.scene.objects if o not in before and o.type == 'MESH')
# bake world transform, scale to height, feet on 0, centred
bpy.ops.object.select_all(action='DESELECT'); body.select_set(True); bpy.context.view_layer.objects.active = body
body.parent = None
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
vs = [v.co for v in body.data.vertices]
zmin = min(v.z for v in vs); zmax = max(v.z for v in vs)
s = H / (zmax - zmin)
cx = (min(v.x for v in vs) + max(v.x for v in vs)) / 2
for v in body.data.vertices:
    v.co = Vector(((v.co.x - cx) * s, v.co.y * s, (v.co.z - zmin) * s))
vs = [v.co.copy() for v in body.data.vertices]
# facing: toes forward of the heels -> -Y like the lady
feet = [v for v in vs if v.z < 0.03 * H]
hips = [v for v in vs if 0.5 * H < v.z < 0.6 * H]
fy = sum(v.y for v in feet) / len(feet); hy = sum(v.y for v in hips) / len(hips)
flip = False   # Tripo exports face -Y like the lady; a long robe fools a feet-forward test
if flip:
    for v in body.data.vertices:
        v.co.x, v.co.y = -v.co.x, -v.co.y
    vs = [v.co.copy() for v in body.data.vertices]
cy = (min(v.y for v in vs) + max(v.y for v in vs)) / 2
for v in body.data.vertices:
    v.co.y -= cy
vs = [v.co.copy() for v in body.data.vertices]
half = max(abs(v.x) for v in vs)
# measure: arm centreline (z, y) at a given x, leg centre (x, y) at a given z
def arm_at(x, w=0.025):
    pts = [v for v in vs if abs(v.x - x) < w and v.z > 0.55 * H]
    if len(pts) < 5:
        return None
    zs = sorted(p.z for p in pts); n = len(zs)
    # the arm is the topmost thin band at this x (a robe can hang under it): take points within 0.09 of the top
    top = zs[-1]; band = [p for p in pts if p.z > top - 0.09]
    return Vector((x, sum(p.y for p in band) / len(band), sum(p.z for p in band) / len(band)))
def leg_at(z, side, w=0.02):
    pts = [v for v in vs if abs(v.z - z) < w and (v.x > 0.01 if side > 0 else v.x < -0.01)]
    if len(pts) < 5:
        return None
    return Vector((sum(p.x for p in pts) / len(pts), sum(p.y for p in pts) / len(pts), z))
# fit the armature
k = H / 1.72
bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True); bpy.context.view_layer.objects.active = arm
arm.location = (0, 0, 0)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.mode_set(mode='EDIT')
eb = arm.data.edit_bones
lady_half = 0.842
for b in eb:
    b.head = b.head * k; b.tail = b.tail * k
xs = half / (lady_half * k) * 0.985
report = {}
for side, pre in ((1, 'Left'), (-1, 'Right')):
    chain = [pre + 'Arm', pre + 'ForeArm', pre + 'Hand']
    for nm in chain:
        b = eb[nm]
        for end in ('head', 'tail'):
            p = getattr(b, end).copy()
            p.x *= xs
            m = arm_at(p.x)
            if m is not None:
                p.y, p.z = m.y, m.z
            setattr(b, end, p)
    eb[pre + 'Shoulder'].tail = eb[pre + 'Arm'].head
    sh = eb[pre + 'Shoulder']; sh.head.z = sh.tail.z
    report[pre + 'Hand'] = tuple(round(c, 3) for c in eb[pre + 'Hand'].tail)
    for nm in (pre + 'Leg', pre + 'Foot'):
        b = eb[nm]
        m = leg_at(b.head.z, side)
        if m is not None:
            d = Vector((m.x - b.head.x, 0, 0))
            b.head = b.head + d
    eb[pre + 'UpLeg'].tail = eb[pre + 'Leg'].head
    eb[pre + 'Leg'].tail = eb[pre + 'Foot'].head
    report[pre + 'Knee'] = tuple(round(c, 3) for c in eb[pre + 'Leg'].head)
bpy.ops.object.mode_set(mode='OBJECT')
# weights: region-aware nearest-segment weighting (Blender heat fails on these Tripo meshes, even on a voxel proxy)
import numpy as np
deform = [bn for bn in arm.data.bones if bn.use_deform and bn.name not in ('head_end', 'headfront')]
segs = {bn.name: (np.array(bn.head_local), np.array(bn.tail_local)) for bn in deform}
P = np.array([v.co[:] for v in body.data.vertices])
def segdist(name):
    a0, a1 = segs[name]; d = a1 - a0; t = np.clip(((P - a0) @ d) / max(1e-9, d @ d), 0, 1)
    return np.linalg.norm(P - (a0 + t[:, None] * d), axis=1)
D = {n: segdist(n) for n in segs}
names = list(segs)
side = {n: (1 if n.startswith('Left') else -1 if n.startswith('Right') else 0) for n in names}
armc = lambda pre: [pre + 'Arm', pre + 'ForeArm', pre + 'Hand']
legc = lambda pre: [pre + 'UpLeg', pre + 'Leg', pre + 'Foot', pre + 'ToeBase']
crotch = min(segs['LeftUpLeg'][0][2], segs['RightUpLeg'][0][2]) - 0.06
neck_z = segs['neck'][0][2]
allowed = np.zeros((len(P), len(names)), bool)
idx = {n: i for i, n in enumerate(names)}
torso = [n for n in ('Hips', 'Spine02', 'Spine01', 'Spine', 'neck', 'Head', 'LeftShoulder', 'RightShoulder') if n in idx]
for pre, sg in (('Left', 1), ('Right', -1)):
    ad = np.min([D[n] for n in armc(pre)], axis=0)
    sx = abs(segs[pre + 'Arm'][0][0])
    in_arm = (ad < ARM_R) & (P[:, 0] * sg > sx - 0.01) & (P[:, 2] > neck_z - 0.35)
    for n in armc(pre) + [pre + 'Shoulder']:
        allowed[in_arm, idx[n]] = True
    in_leg = (P[:, 2] < crotch) & (P[:, 0] * sg > -0.005)
    for n in legc(pre) + ['Hips']:
        if n in idx:
            allowed[in_leg, idx[n]] = True
    globals()['ARM_' + pre] = in_arm
rest = ~(allowed.any(axis=1))
for n in torso:
    allowed[rest, idx[n]] = True
# skirt / hip band: the upper legs share the hips' load so the skirt follows a stride
band = rest & (P[:, 2] < crotch + 0.18)
for pre, sg in (('Left', 1), ('Right', -1)):
    allowed[band & (P[:, 0] * sg > 0), idx[pre + 'UpLeg']] = True
# the head: above the neck joint only Head/neck (hair hanging below is torso)
above = rest & (P[:, 2] > neck_z + 0.03)
for n in torso:
    if n not in ('Head', 'neck'):
        allowed[above, idx[n]] = False
Dm = np.stack([D[n] for n in names], axis=1)
W = np.where(allowed, 1.0 / np.power(Dm + 0.01, 4), 0.0)
order = np.argsort(-W, axis=1)
keep = np.zeros_like(W, bool); np.put_along_axis(keep, order[:, :3], True, axis=1)
W = np.where(keep, W, 0.0); W /= W.sum(axis=1, keepdims=True)
for n in names:
    g = body.vertex_groups.new(name=n); col = W[:, idx[n]]
    for vi in np.nonzero(col > 0.01)[0]:
        g.add([int(vi)], float(col[vi]), 'REPLACE')
body.parent = arm
am = body.modifiers.new('Armature', 'ARMATURE'); am.object = arm
empty = sum(1 for v in body.data.vertices if len(v.groups) == 0)
report['weights'] = 'region nearest-segment, unweighted %d' % empty
# limit to 4 influences, normalize
bpy.ops.object.select_all(action='DESELECT'); body.select_set(True); bpy.context.view_layer.objects.active = body
bpy.ops.object.mode_set(mode='WEIGHT_PAINT')
bpy.ops.object.vertex_group_limit_total(group_select_mode='ALL', limit=4)
bpy.ops.object.vertex_group_normalize_all(group_select_mode='ALL', lock_active=False)
bpy.ops.object.mode_set(mode='OBJECT')
# textures to 1K
for img in bpy.data.images:
    if img.size[0] > 1024:
        img.scale(1024, 1024)
    img.file_format = 'JPEG'
report.update({'flip': flip, 'half_span': round(half, 3), 'tris': len(body.data.polygons), 'actions': [x.name for x in bpy.data.actions]})
print('@@', report)
# debug: render rest + Idle + Greet poses front
import bpy as B
sc = B.context.scene
cam = B.data.objects.new('cam', B.data.cameras.new('cam')); sc.collection.objects.link(cam)
cam.location = (0, -4.2, H * 0.55); cam.rotation_euler = (math.radians(90), 0, 0); cam.data.lens = 55
sc.camera = cam
sun = B.data.objects.new('sun', B.data.lights.new('sun', 'SUN')); sun.rotation_euler = (0.6, 0.2, 0.3); sc.collection.objects.link(sun); sun.data.energy = 3
sc.world = B.data.worlds.new('w'); sc.world.color = (0.5, 0.5, 0.55)
sc.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in [i.identifier for i in B.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE'
sc.render.resolution_x, sc.render.resolution_y = 900, 1200
ad = arm.animation_data or arm.animation_data_create()
for nm, fr in (('REST', None), ('Idle', 20), ('Greet', 30), ('Cheer', 25), ('Walk', 10)):
    if fr is None:
        ad.action = None
        for pb in arm.pose.bones:
            pb.matrix_basis.identity()
        sc.frame_set(1)
    else:
        act = B.data.actions.get(nm)
        if act is None:
            continue
        ad.action = act
        try:
            ad.action_slot = act.slots[0]
        except Exception:
            pass
        sc.frame_set(int(act.frame_range[0]) + fr)
    sc.render.filepath = os.path.join(DBG, '%s.png' % nm)
    B.ops.render.render(write_still=True)
ad.action = None
B.data.objects.remove(cam); B.data.objects.remove(sun)
KEEP = {'Idle', 'Talk', 'Greet', 'Cheer', 'Clap', 'DanceB'}   # the hotel uses these six (pack budget)
for act in [x for x in bpy.data.actions if x.name not in KEEP]:
    bpy.data.actions.remove(act)
# no normal map: unseen at window / room distance and ~0.5 MB a model in the streamed pack
for mat in bpy.data.materials:
    if mat.use_nodes:
        for nd in [n for n in mat.node_tree.nodes if n.type == 'NORMAL_MAP']:
            mat.node_tree.nodes.remove(nd)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_animations=True, export_animation_mode='ACTIONS', export_image_format='JPEG', export_jpeg_quality=82, export_apply=False, export_yup=True)
print('@@ exported', OUT, os.path.getsize(OUT))
