"""Rig an unrigged Tripo T-pose character onto townswoman_lady's skeleton (the Tripo town bone names) and keep the 3 town clips the parlour uses.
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
# Optional [KEEP_CSV] arg (default unchanged): the hall's rich crowd keeps the full hall clip set.
KEEP = {x.strip() for x in (a[6] if len(a) > 6 else 'Idle,Talk,Greet').split(',') if x.strip()}
DEBUG = os.environ.get('RIG_DEBUG', '1') != '0'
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
# TURN=<degrees> (optional): a single-image Tripo mesh faces +X; -90 turns it to the donor's -Y.
if os.environ.get('TURN'):
    body.rotation_mode = 'XYZ'
    body.rotation_euler = (0, 0, math.radians(float(os.environ['TURN'])))
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
# WELD=1 (optional): Tripo meshes arrive with a vertex split at almost every face; welding first lets gltfpack's -sv cut the
# exported vertex count (and so the GLB bytes) in half without touching the 1K base colour.
if os.environ.get('WELD', '0') == '1':
    bpy.ops.object.mode_set(mode='EDIT')
    bpy.ops.mesh.select_all(action='SELECT')
    bpy.ops.mesh.remove_doubles(threshold=float(os.environ.get('WELD_EPS', '0.0004')))
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode='OBJECT')
    bpy.ops.object.shade_smooth()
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
# Depth is centred on the chest, not on the bounding box: a gown's train reaches far back, and centring on it left the whole skeleton
# up to 27 cm behind the body (auction_heiress, 2026-12-29: face stretched and bodice tore as the bones turned about a point behind her).
chest = [v.y for v in vs if 0.68 * H < v.z < 0.78 * H and abs(v.x) < 0.09 * H]
cy = (min(chest) + max(chest)) / 2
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
k = H / float(os.environ.get('DONOR_H', '1.72'))        # DONOR_H / DONOR_HALF: another donor's height and half span (townsman_rancher 1.84)
bpy.ops.object.select_all(action='DESELECT'); arm.select_set(True); bpy.context.view_layer.objects.active = arm
arm.location = (0, 0, 0)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
bpy.ops.object.mode_set(mode='EDIT')
eb = arm.data.edit_bones
lady_half = float(os.environ.get('DONOR_HALF', '0.842'))
for b in eb:
    b.head = b.head * k; b.tail = b.tail * k
xs = half / (lady_half * k) * 0.985
report = {}
for side, pre in ((1, 'Left'), (-1, 'Right')):
    chain = [pre + 'Arm', pre + 'ForeArm', pre + 'Hand']
    for nm in chain:
        b = eb[nm]
        for end in ('head', 'tail'):
            if nm == pre + 'Arm' and end == 'head':
                # keep the donor-scaled shoulder joint: sampling the mesh at the collar/hair height picked a high
                # shoulder on two Tripo women and tilted the whole arm rest down ~35 deg, which made Idle throw the arms out
                b.head.x *= xs
                continue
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
# FIT_DEPTH=1 (optional): put hips, knees, ankles, toes, spine and shoulders in the middle of the body front to back. The donor wears a
# long gown and her knees rest well forward of the legs of anyone in stockings. The donor's own clips do not fit the new rest: every clip
# then comes from retarget_bvh.py.
if os.environ.get('FIT_DEPTH', '0') == '1':
    def mid_y(z, side=0, x=None, w=0.02):
        ys = [v.y for v in vs if abs(v.z - z) < w and abs(v.x) < 0.22 and (side == 0 or 0.01 < v.x * side) and (x is None or abs(v.x - x) < 0.05)]
        return (min(ys) + max(ys)) / 2
    hip_y = (mid_y(eb['LeftUpLeg'].head.z, 1) + mid_y(eb['RightUpLeg'].head.z, -1)) / 2
    shoulder_y = []
    for side, pre in ((1, 'Left'), (-1, 'Right')):
        up, low, foot, toe = (eb[pre + n] for n in ('UpLeg', 'Leg', 'Foot', 'ToeBase'))
        for b in (up, low, foot, toe):
            b.use_connect = False
        up.head.y = hip_y
        low.head = Vector((low.head.x, mid_y(low.head.z, side) - 0.012, low.head.z))
        foot.head = Vector((foot.head.x, mid_y(foot.head.z, side), foot.head.z))
        sole = [v for v in vs if v.z < 0.05 * H and v.x * side > 0.01]
        tip, heel = min(v.y for v in sole), max(v.y for v in sole)
        ball = [v.x for v in sole if abs(v.y - (heel + 0.68 * (tip - heel))) < 0.03]
        toe.head = Vector(((min(ball) + max(ball)) / 2, heel + 0.68 * (tip - heel), 0.03))
        toe.tail = Vector((toe.head.x, tip, 0.02))
        up.tail, low.tail, foot.tail = low.head, foot.head, toe.head
        def arm_mid(x):
            for w in (0.02, 0.035, 0.05):
                band = [v for v in vs if abs(v.x - x) < w and v.z > 0.62 * H]
                if len(band) >= 24:
                    break
            return Vector((x, (min(v.y for v in band) + max(v.y for v in band)) / 2, (min(v.z for v in band) + max(v.z for v in band)) / 2))
        for nm in ('Arm', 'ForeArm', 'Hand'):
            eb[pre + nm].use_connect = False
        elbow, wrist = arm_mid(eb[pre + 'ForeArm'].head.x), arm_mid(eb[pre + 'Hand'].head.x)
        eb[pre + 'Arm'].head.y = arm_mid(eb[pre + 'Arm'].head.x + side * 0.05).y
        eb[pre + 'Arm'].tail = eb[pre + 'ForeArm'].head = elbow
        eb[pre + 'ForeArm'].tail = eb[pre + 'Hand'].head = wrist
        eb[pre + 'Hand'].tail = arm_mid(wrist.x + side * 0.09)
        eb[pre + 'Shoulder'].tail = eb[pre + 'Arm'].head
        shoulder_y.append(eb[pre + 'Arm'].head.y)
    neck_y = sum(shoulder_y) / 2 - 0.02
    lo, hi = eb['Hips'].head.z, eb['neck'].head.z
    column = {n: (eb[n].head.copy(), eb[n].tail.copy()) for n in ('Hips', 'Spine02', 'Spine01', 'Spine', 'neck', 'Head')}
    def on_column(v):
        t = min(1.0, max(0.0, (v.z - lo) / (hi - lo)))
        return Vector((v.x, hip_y + (neck_y - hip_y) * t - max(0.0, v.z - hi) * 0.25, v.z))
    for n, (hd, tl_) in column.items():
        eb[n].use_connect = False
        eb[n].head, eb[n].tail = on_column(hd), on_column(tl_)
    for pre in ('Left', 'Right'):
        eb[pre + 'Shoulder'].use_connect = False
        eb[pre + 'Shoulder'].head.y = neck_y
    report['fit_depth'] = {'hips': round(hip_y, 3), 'neck': round(neck_y, 3), 'knees': [round(eb[p + 'Leg'].head.y, 3) for p in ('Left', 'Right')]}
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
    # ARM_TAIL=1 (optional): everything out past the hand joint is arm too. A sleeve/hand reaching beyond the skeleton's hand
    # (auction_magnate, 2026-12-17) otherwise fell outside ARM_R, rode the torso and stretched into a long slab in every clip.
    if os.environ.get('ARM_TAIL', '0') == '1':
        in_arm |= (P[:, 0] * sg > abs(segs[pre + 'Hand'][0][0]) - 0.02) & (P[:, 2] > neck_z - 0.35)
    # ARM_DROP=<m> (optional, FIX THE SHIT 6 L1 2026-12-17): a coat panel or open robe hanging straight down under the T-pose arm sits
    # inside ARM_R of it, so it rode the arm and flew out as spikes whenever Idle lowered the arms (hotel_daisy). With ARM_DROP only
    # what lies within ARM_DROP below the arm's own centreline is arm; anything hanging further down stays on the torso.
    ARM_DROP = float(os.environ.get('ARM_DROP', '0'))
    if ARM_DROP > 0:
        best = np.full(len(P), np.inf); cz = np.zeros(len(P))
        for n in armc(pre):
            a0, a1 = segs[n]; d = a1 - a0; t = np.clip(((P - a0) @ d) / max(1e-9, d @ d), 0, 1)
            cp = a0 + t[:, None] * d; dist = np.linalg.norm(P - cp, axis=1)
            closer = dist < best; best[closer] = dist[closer]; cz[closer] = cp[closer, 2]
        in_arm &= P[:, 2] > cz - ARM_DROP
        report[pre + '_arm_drop_kept'] = int(in_arm.sum())
    # ARM_X=<m> (optional): a body whose trunk is no wider than this. Past it everything up here is arm (thick sleeves to their underside);
    # inside it only what hugs the arm's own line is.
    ARM_X = float(os.environ.get('ARM_X', '0'))
    if ARM_X > 0:
        out_there = (P[:, 0] * sg > ARM_X) & (P[:, 2] > neck_z - 0.60)
        in_arm = out_there | (in_arm & (ad < 0.11))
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
# GOWN=1 (optional, floor-length gowns): below the crotch everything rides the hips with a small same-side thigh share
# (0.35 at the crotch fading to 0.15 at the hem), so the skirt sways with a stride instead of splitting/skewing with each leg.
if os.environ.get('GOWN', '0') == '1':
    low = P[:, 2] < crotch
    t = np.clip((crotch - P[:, 2]) / max(crotch, 1e-6), 0.0, 1.0)
    up = 0.35 - 0.20 * t
    W[low] = 0.0
    W[low, idx['Hips']] = 1.0 - up[low]
    W[low & (P[:, 0] >= 0), idx['LeftUpLeg']] = up[low & (P[:, 0] >= 0)]
    W[low & (P[:, 0] < 0), idx['RightUpLeg']] = up[low & (P[:, 0] < 0)]
    report['gown'] = int(low.sum())
# WSMOOTH=<passes> (optional): average the weights over connected vertices (coincident ones as one point) so a full sleeve or an
# armpit bends as a curve; a hard arm/torso border tears into spikes when the arms come down.
WSMOOTH = int(os.environ.get('WSMOOTH', '0'))
if WSMOOTH > 0:
    _, point = np.unique(np.round(P, 4), axis=0, return_inverse=True)
    point = point.reshape(-1)
    count = np.bincount(point).astype(float)
    E = np.array([e.vertices[:] for e in body.data.edges])
    E = point[E]; E = np.unique(np.sort(E[E[:, 0] != E[:, 1]], axis=1), axis=0)
    deg = np.bincount(E.ravel(), minlength=len(count)).astype(float)
    w = np.stack([np.bincount(point, W[:, j]) for j in range(W.shape[1])], axis=1) / count[:, None]
    for _pass in range(WSMOOTH):
        near = np.stack([np.bincount(E[:, 0], w[E[:, 1], j], len(count)) + np.bincount(E[:, 1], w[E[:, 0], j], len(count))
                         for j in range(w.shape[1])], axis=1) / np.maximum(deg, 1.0)[:, None]
        w = np.where(deg[:, None] > 0, 0.5 * w + 0.5 * near, w)
    W = w[point]; W /= W.sum(axis=1, keepdims=True)
    report['smoothed'] = WSMOOTH
# SMOOTH=<passes> (optional): diffuse the weights over the welded surface, so shoulders, elbows and hips bend instead of creasing at a
# region's edge. Loose trim (straps, ruffles, laces) then takes the weights of the body right under it and never slides off it.
SMOOTH = int(os.environ.get('SMOOTH', '0'))
if SMOOTH > 0:
    from mathutils.kdtree import KDTree
    _, point = np.unique(np.round(P / 0.0004).astype(np.int64), axis=0, return_inverse=True)
    point = point.ravel(); count = point.max() + 1
    edges = np.array([e.vertices[:] for e in body.data.edges]); ea, eb2 = point[edges[:, 0]], point[edges[:, 1]]
    live = ea != eb2; ea, eb2 = ea[live], eb2[live]
    held = np.bincount(point, minlength=count).astype(float)
    PW = np.stack([np.bincount(point, W[:, j], count) for j in range(W.shape[1])], axis=1) / held[:, None]
    degree = np.maximum(np.bincount(ea, minlength=count) + np.bincount(eb2, minlength=count), 1)
    for _pass in range(SMOOTH):
        near_sum = np.stack([np.bincount(ea, PW[eb2, j], count) + np.bincount(eb2, PW[ea, j], count) for j in range(PW.shape[1])], axis=1)
        PW = 0.5 * PW + 0.5 * near_sum / degree[:, None]
    PW /= np.maximum(PW.sum(axis=1, keepdims=True), 1e-9)
    shell = np.arange(count)
    while True:
        low2 = np.minimum(shell[ea], shell[eb2]); was = shell.copy()
        np.minimum.at(shell, ea, low2); np.minimum.at(shell, eb2, low2)
        if (was == shell).all():
            break
    size = np.bincount(shell, minlength=count)[shell]
    where = np.zeros((count, 3)); where[point] = P
    main = np.nonzero(size > 600)[0]
    tree = KDTree(len(main))
    for i in main:
        tree.insert(where[i], int(i))
    tree.balance()
    trim = 0
    for i in np.nonzero(size <= 600)[0]:
        hits = tree.find_n(where[i], 4)
        if hits[0][2] < 0.03:
            share = np.array([1.0 / (x[2] + 0.002) for x in hits])
            PW[i] = (share[:, None] * PW[[x[1] for x in hits]]).sum(0) / share.sum(); trim += 1
    W = PW[point]
    report['smooth'] = '%d passes, %d trim points on the body under them' % (SMOOTH, trim)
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
# textures to 1K (or TEX_MAX: the rich-crowd GLBs need 512 px to stay under the 1.0 MB cap with 9 clips)
TEX_MAX = int(os.environ.get('TEX_MAX', '1024'))
for img in bpy.data.images:
    try:
        _ = img.pixels[0]
    except Exception:
        pass
    if img.size[0] > TEX_MAX:
        img.scale(TEX_MAX, TEX_MAX)
    img.file_format = 'JPEG'
report.update({'flip': flip, 'half_span': round(half, 3), 'tris': len(body.data.polygons), 'actions': [x.name for x in bpy.data.actions]})
print('@@', report)
# debug: render rest + every kept clip (front) for the deform sheet
import bpy as B
if DEBUG:
    sc = B.context.scene
    cam = B.data.objects.new('cam', B.data.cameras.new('cam')); sc.collection.objects.link(cam)
    cam.location = (0, -4.2, H * 0.55); cam.rotation_euler = (math.radians(90), 0, 0); cam.data.lens = 55
    sc.camera = cam
    sun = B.data.objects.new('sun', B.data.lights.new('sun', 'SUN')); sun.rotation_euler = (0.6, 0.2, 0.3); sc.collection.objects.link(sun); sun.data.energy = 3
    w = B.data.worlds.new('w'); w.use_nodes = True
    next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND').inputs[0].default_value = (0.42, 0.42, 0.46, 1.0)
    sc.world = w
    sc.render.engine = 'BLENDER_EEVEE_NEXT' if 'BLENDER_EEVEE_NEXT' in [i.identifier for i in B.types.RenderSettings.bl_rna.properties['engine'].enum_items] else 'BLENDER_EEVEE'
    sc.render.resolution_x, sc.render.resolution_y = 480, 640
    ad = arm.animation_data or arm.animation_data_create()
    by_low = {x.name.lower(): x for x in B.data.actions}
    FRAMES = {'Idle': 20, 'Walk': 10, 'Talk': 30, 'Greet': 30, 'Observe': 20, 'Rest': 20, 'Alert': 20, 'Cheer': 25, 'Clap': 25}
    for nm in ['REST'] + sorted(KEEP):
        fr = None if nm == 'REST' else FRAMES.get(nm, 15)
        if fr is None:
            ad.action = None
            for pb in arm.pose.bones:
                pb.matrix_basis.identity()
            sc.frame_set(1)
        else:
            act = B.data.actions.get(nm) or by_low.get(nm.lower())
            if act is None:
                print('@@ missing clip', nm)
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
# Optional CLIP_TRIM (seconds): cap every kept clip's length so the 9-clip rich-crowd GLBs fit the 1.0 MB cap.
CLIP_TRIM = float(os.environ.get('CLIP_TRIM', '0'))
if CLIP_TRIM > 0:
    fps = bpy.context.scene.render.fps / max(1, bpy.context.scene.render.fps_base)
    for act in bpy.data.actions:
        if act.name not in KEEP:
            continue
        lim = act.frame_range[0] + CLIP_TRIM * fps
        curves = []
        if hasattr(act, 'fcurves') and len(act.fcurves):
            curves = list(act.fcurves)
        else:
            for layer in getattr(act, 'layers', []):
                for strip in getattr(layer, 'strips', []):
                    for bag in getattr(strip, 'channelbags', []):
                        curves.extend(bag.fcurves)
        for fc in curves:
            for kp in reversed([k for k in fc.keyframe_points if k.co.x > lim + 0.001]):
                fc.keyframe_points.remove(kp)
            fc.update()
for act in [x for x in list(bpy.data.actions) if x.name not in KEEP]:
    bpy.data.actions.remove(act)
# no normal map / metallic-roughness: unseen at hall distance and ~50-500 KB a model in the streamed pack.
# Keep only the base-colour image on each Principled BSDF; drop the rest of the texture nodes and their links.
for mat in bpy.data.materials:
    if not mat.use_nodes:
        continue
    nt = mat.node_tree
    bsdf = next((n for n in nt.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    base_img = None
    if bsdf is not None:
        for l in list(bsdf.inputs['Base Color'].links):
            if l.from_node.type == 'TEX_IMAGE':
                base_img = l.from_node.image
        for inp in ('Metallic', 'Roughness', 'Normal', 'Emission Color', 'Emission Strength', 'Specular IOR Level'):
            if inp in bsdf.inputs:
                for l in list(bsdf.inputs[inp].links):
                    nt.links.remove(l)
        if 'Metallic' in bsdf.inputs:
            bsdf.inputs['Metallic'].default_value = 0.0
        # textured cloth/skin goes matte; untextured custom materials (gold, silk) keep their authored roughness
        if 'Roughness' in bsdf.inputs and base_img is not None:
            bsdf.inputs['Roughness'].default_value = 0.78
    if base_img is None:
        for n in list(nt.nodes):
            if n.type == 'TEX_IMAGE':
                nt.nodes.remove(n)
    else:
        for n in list(nt.nodes):
            if n.type == 'NORMAL_MAP' or (n.type == 'TEX_IMAGE' and n.image != base_img):
                nt.nodes.remove(n)
# CLAP_AS=<clip> (optional): replace the exported Clap with a copy of another clip. The gowned auction women's retargeted
# Clap splays both arms sideways (their rest arms differ from the donor's), so their applause reuses their own Cheer.
_clap_as = os.environ.get('CLAP_AS', '')
if _clap_as and bpy.data.actions.get(_clap_as) and bpy.data.actions.get('Clap'):
    _old = bpy.data.actions['Clap']; _old.name = 'Clap_retired'; _old.use_fake_user = False
    _new = bpy.data.actions[_clap_as].copy(); _new.name = 'Clap'; _new.use_fake_user = True
    bpy.data.actions.remove(_old)
    print('@@ clap_as', _clap_as)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_animations=True, export_animation_mode='ACTIONS', export_image_format='JPEG', export_jpeg_quality=int(os.environ.get('JPEG_Q', '82')), export_apply=False, export_yup=True, export_normals=os.environ.get('NO_NORMALS', '0') != '1')
print('@@ exported', OUT, os.path.getsize(OUT))
