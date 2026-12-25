"""Take the open robe off Daisy (Grand Hotel parlour) and leave the complete body the Tripo model has underneath it.
The robe is its own shell: it goes with its sleeve cuffs. The robe's contact shadow painted on the upper arms is replaced by the nearest
clean skin, matched in 3D so the fill has no UV seams. Writes a static (unrigged) GLB for tools/ep2_motion/rig_onto_town_skeleton.py.
  blender -b --factory-startup -P tools/ep2_forge/strip_daisy_robe.py -- <hotel_daisy.glb with the robe> <out_static.glb>"""
import sys
import bpy
import bmesh
import numpy as np
from mathutils.kdtree import KDTree

SRC, OUT = sys.argv[sys.argv.index('--') + 1:][:2]
WELD = 0.0004
ROBE_HALF_WIDTH = 0.40        # m: the robe is the only big shell this wide that stops short of the hands
CUFF_X = 0.20                 # m: a loose shell further out than this is a sleeve cuff
ARM_X = (0.165, 0.46)         # m: the stretch of arm the robe shaded
WAIST = (0.925, 0.965)        # m: the shorts' waistband is under the corset from here up
DARK = 0.80                   # of the skin's median luma

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
arm = next(o for o in bpy.data.objects if o.type == 'ARMATURE')
body = max((o for o in bpy.data.objects if o.type == 'MESH'), key=lambda o: len(o.data.vertices))
body.modifiers.clear()
body.parent = None
body.vertex_groups.clear()
for o in [o for o in bpy.data.objects if o is not body]:
    bpy.data.objects.remove(o)
for act in list(bpy.data.actions):
    bpy.data.actions.remove(act)

# shells are told apart on a welded copy; the model itself keeps its own vertices and normals
bm = bmesh.new()
bm.from_mesh(body.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=WELD)
seen, shells = set(), []
for v in bm.verts:
    if v in seen:
        continue
    seen.add(v)
    stack, shell = [v], []
    while stack:
        x = stack.pop()
        shell.append(x)
        for e in x.link_edges:
            y = e.other_vert(x)
            if y not in seen:
                seen.add(y)
                stack.append(y)
    shells.append(shell)
shells.sort(key=len, reverse=True)
kill, robes, cuffs = [], 0, 0
for i, shell in enumerate(shells):
    P = np.array([v.co[:] for v in shell])
    lo, hi, mid = P.min(0), P.max(0), P.mean(0)
    if len(shell) > 1000 and ROBE_HALF_WIDTH < hi[0] < 0.6 and lo[2] < 0.7:
        robes += 1
        kill += shell
    elif i > 3 and abs(mid[0]) > CUFF_X and mid[2] > 0.5:
        cuffs += 1
        kill += shell
assert robes == 1, 'expected exactly one robe shell, found %d' % robes
gone, skin_verts, shorts = set(kill), set(shells[0]), set(shells[3])
near = KDTree(len(bm.verts))
kind = []
for i, v in enumerate(bm.verts):
    near.insert(v.co, i)
    kind.append(2 if v in gone else 1 if v in skin_verts else 3 if v in shorts else 0)
near.balance()
n_shells = len(shells)
bm.free()
bm = bmesh.new()
bm.from_mesh(body.data)
of = {v: kind[near.find(v.co)[1]] for v in bm.verts}
bmesh.ops.delete(bm, geom=[v for v in bm.verts if of[v] == 2], context='VERTS')
# the shorts run up inside the corset: draw the hidden waistband in, or it pokes through when she bends
band = [v for v in bm.verts if of[v] == 3 and v.co.z > WAIST[0]]
mid = [(min(v.co[k] for v in band) + max(v.co[k] for v in band)) / 2 for k in (0, 1)]
for v in band:
    t = min(1.0, (v.co.z - WAIST[0]) / (WAIST[1] - WAIST[0]))
    for k in (0, 1):
        v.co[k] += (mid[k] - v.co[k]) * 0.16 * t
skin_faces = [f for f in bm.faces if of[f.verts[0]] == 1]

# --- the arms' paint -------------------------------------------------------------------------------------------------------------
img = next(i for i in bpy.data.images if i.size[0] > 0 and i.name != 'Render Result')
w, h = img.size
px = np.empty(w * h * 4, np.float32)
img.pixels.foreach_get(px)
px = px.reshape(h, w, 4)
uvl = bm.loops.layers.uv.active
pos = np.full((h, w, 3), np.nan, np.float32)
for f in skin_faces:
    c = f.calc_center_median()
    if not (ARM_X[0] - 0.05 < abs(c.x) < ARM_X[1] + 0.12 and 1.15 < c.z < 1.42):
        continue
    uv = np.array([l[uvl].uv[:] for l in f.loops]) * (w, h) - 0.5
    P = np.array([l.vert.co[:] for l in f.loops])
    x0, y0 = np.maximum(np.floor(uv.min(0)).astype(int) - 2, 0)
    x1, y1 = np.minimum(np.ceil(uv.max(0)).astype(int) + 3, (w, h))
    X, Y = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
    a, b, c2 = uv
    d = (b[1] - c2[1]) * (a[0] - c2[0]) + (c2[0] - b[0]) * (a[1] - c2[1])
    if abs(d) < 1e-9 or not X.size:
        continue
    l0 = ((b[1] - c2[1]) * (X - c2[0]) + (c2[0] - b[0]) * (Y - c2[1])) / d
    l1 = ((c2[1] - a[1]) * (X - c2[0]) + (a[0] - c2[0]) * (Y - c2[1])) / d
    l2 = 1 - l0 - l1
    grow = 1.6 / max(1.0, np.sqrt(abs(d)))         # a texel and a half past the edge, for the filter's bleed
    inside = (l0 >= -grow) & (l1 >= -grow) & (l2 >= -grow)
    strict = (l0 >= 0) & (l1 >= 0) & (l2 >= 0)
    put = inside & (strict | np.isnan(pos[Y, X, 0]))
    pos[Y[put], X[put]] = l0[put][:, None] * P[0] + l1[put][:, None] * P[1] + l2[put][:, None] * P[2]
on = ~np.isnan(pos[..., 0])
rgb = px[..., :3]
luma = rgb @ np.array([0.3, 0.59, 0.11], np.float32)
warm = (rgb[..., 0] - rgb[..., 2]) / np.maximum(rgb[..., 0], 1e-3)
ax = np.abs(np.where(on, pos[..., 0], 0))
fore = on & (ax > ARM_X[1])
skin = float(np.median(luma[fore])); skin_warm = float(np.median(warm[fore]))
arm_px = on & (ax > ARM_X[0]) & (ax < ARM_X[1])
bad = arm_px & ((luma < DARK * skin) | (warm < 0.6 * skin_warm))
for _ in range(7):                                  # out past the shadow's soft edge
    g = bad.copy()
    g[1:] |= bad[:-1]; g[:-1] |= bad[1:]; g[:, 1:] |= bad[:, :-1]; g[:, :-1] |= bad[:, 1:]
    bad = g & arm_px
good = on & ~bad & (ax > ARM_X[0]) & (luma > DARK * skin)
rng = np.random.default_rng(7)
gi = np.argwhere(good)
gi = gi[rng.choice(len(gi), min(len(gi), 6000), replace=False)]
G, GC = pos[gi[:, 0], gi[:, 1]], rgb[gi[:, 0], gi[:, 1]]
bi = np.argwhere(bad)
for k in range(0, len(bi), 1500):
    q = bi[k:k + 1500]
    d2 = ((pos[q[:, 0], q[:, 1]][:, None] - G[None]) ** 2).sum(-1)
    wt = 1.0 / (d2 + 0.0004) ** 2
    fill = (wt @ GC) / wt.sum(1, keepdims=True)
    px[q[:, 0], q[:, 1], :3] = np.clip(fill * (1 + rng.normal(0, 0.012, (len(q), 1))), 0, 1)
img.pixels.foreach_set(px.ravel())
img.update()
img.pack()

bm.to_mesh(body.data)
bm.free()
print('@@ shells %d, robe %d, cuffs %d, vertices left %d, faces %d, arm texels repainted %d of %d' % (
    n_shells, robes, cuffs, len(body.data.vertices), len(body.data.polygons), int(bad.sum()), int(arm_px.sum())))
body.name = 'hotel_daisy'
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_image_format='JPEG', export_jpeg_quality=90, export_yup=True)
