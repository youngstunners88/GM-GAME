"""Lil Blunt's canon gun hand on its own (founder 2026-11-05): the founder's hand-and-revolver with the revolver taken away, so every new pistol or rifle is held by the
SAME glove, bracer and vine arm as the Golden Remington (skill golden-revolver-hand, canon lock). Headless only:
  blender -b --factory-startup -P tools/ep2_forge/founder_gun_hand.py -- <full.glb> <golden_revolver_gun.glb> <out.glb> [--tris 18000]

<full.glb> is founder_revolver_game.py's output with --tris 0. The cut is made at full resolution and only then decimated, so the glove stays closed.

The two models share a frame. A face goes when it lies on the gun-only model AND its texture is not glove (green / olive / brown leather read as channel ratios: the
glove touches the gun, so distance alone would eat the fingers). Crumbs left behind are dropped. The frame is unchanged: Ep2RemingtonView's FOUNDER_TURN and FOUNDER_OFFSET still place it.
"""
import os
import sys

import bmesh
import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ep2_blender"))
import seam_weld

NEAR_GUN = 0.016         # metres from the gun-only surface, in the model's own (1.4x life) size
CRUMB_FACES = 60         # an island smaller than this is a leftover of the gun

a = sys.argv[sys.argv.index("--") + 1:]
SRC, GUN, OUT = a[0], a[1], a[2]
TRIS = int(a[a.index("--tris") + 1]) if "--tris" in a else 18000

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=GUN)
gun_bm = bmesh.new()
for o in [o for o in bpy.context.scene.objects if o.type == 'MESH']:
    me = o.data.copy()
    me.transform(o.matrix_world)
    gun_bm.from_mesh(me)
tree = BVHTree.FromBMesh(gun_bm)
palm_src = next(o for o in bpy.context.scene.objects if o.type == 'MESH' and o.name.startswith("WalnutGrip"))
palm = palm_src.data.copy()          # the space the grip filled: closed again with glove, so no light passes between the fingers
palm.transform(palm_src.matrix_world)
palm_v = [v.co.copy() for v in palm.vertices]
palm_f = [tuple(q.vertices) for q in palm.polygons]
grip_tree = BVHTree.FromPolygons(palm_v, palm_f)
PALM_LOW = 0.158         # the plug ends inside the little finger, not below the fist
z0, z1 = min(v.z for v in palm_v), max(v.z for v in palm_v)
mid = sum(palm_v, Vector((0, 0, 0))) / len(palm_v)
for v in palm_v:
    v.z = PALM_LOW + (v.z - z0) / (z1 - z0) * (z1 + 0.02 - PALM_LOW)
    v.x = mid.x + (v.x - mid.x) * 1.06
    v.y = mid.y + (v.y - mid.y) * 1.12
for o in list(bpy.context.scene.objects):
    bpy.data.objects.remove(o, do_unlink=True)

bpy.ops.import_scene.gltf(filepath=SRC)
obj = next(o for o in bpy.context.scene.objects if o.type == 'MESH')
keep_names = {obj.name}
for o in list(bpy.context.scene.objects):
    if o.name not in keep_names:
        bpy.data.objects.remove(o, do_unlink=True)
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)

mat = obj.data.materials[0]
bsdf = next(n for n in mat.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
img = next(n.image for n in mat.node_tree.nodes if n.type == 'TEX_IMAGE' and any(l.to_socket == bsdf.inputs['Base Color'] for l in n.outputs[0].links))
W, H = img.size
px = np.empty(W * H * 4, dtype=np.float32)
img.pixels.foreach_get(px)
px = px.reshape(H, W, 4)


WRIST_X = 0.1           # behind this the brown is the bracer; ahead of it the brown is the revolver's walnut grip


def glove_colour(rgb, x) -> bool:
    """Green sleeve, olive glove, brown bracer. The gun is saturated gold (r well over g, b near nothing) or grey steel (channels equal)."""
    r, g, b = float(rgb[0]), float(rgb[1]), float(rgb[2])
    if g >= r * 0.92 and g > b * 1.2:
        return True
    return x > WRIST_X and r > b * 1.25 and r < g * 1.75 and max(r, g, b) < 0.28


bm = bmesh.new()
bm.from_mesh(obj.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)      # Tripo is unwelded: without this every face is its own "island" and the crumb pass eats the hand
bm.faces.ensure_lookup_table()
uv = bm.loops.layers.uv.active
kill = []
centres = [f.calc_center_median() for f in bm.faces]
colours = []
for f in bm.faces:
    u = sum((l[uv].uv for l in f.loops), Vector((0, 0))) / len(f.loops)
    x = min(W - 1, max(0, int(u.x * W)))
    y = min(H - 1, max(0, int(u.y * H)))
    colours.append(Vector(px[y, x, :3]))
# one texel of dark leather and one of dark walnut read alike, so the grip is told from the glove by the mean of the faces around it
around = KDTree(len(centres))
for i, c in enumerate(centres):
    around.insert(c, i)
around.balance()
for f, c, rgb in zip(bm.faces, centres, colours):
    hit = tree.find_nearest(c)[3]
    if hit is None:
        continue
    fist = c.x < WRIST_X
    # gold is the gun wherever it is on the fist: the gun-only model has no surface inside it, so the grip's hidden scraps are too far from it to be caught by distance
    gold = fist and rgb[0] > 0.3 and rgb[0] > rgb[1] * 1.3 and rgb[1] > rgb[2] * 1.5
    walnut = False
    if fist and (grip_tree.find_nearest(c)[3] <= 0.014 or (hit <= NEAR_GUN * 1.6 and c.x > -0.10 and c.z < 0.33)):
        near = [colours[i] for _, i, _ in around.find_range(c, 0.009)]
        mean = sum(near, Vector((0, 0, 0))) / len(near)
        walnut = mean.y < mean.x * 0.985
    if gold or walnut or (hit <= NEAR_GUN and not glove_colour(rgb, c.x)):
        kill.append(f)
print("HAND faces %d, gun faces removed %d" % (len(bm.faces), len(kill)))
bmesh.ops.delete(bm, geom=kill, context='FACES')
bm.faces.index_update()

# crumbs
seen = set()
drop = []
for start in bm.faces:
    if start.index in seen:
        continue
    island = []
    stack = [start]
    seen.add(start.index)
    while stack:
        f = stack.pop()
        island.append(f)
        for e in f.edges:
            for n in e.link_faces:
                if n.index not in seen:
                    seen.add(n.index)
                    stack.append(n)
    # the mesh is a soup of chunks, so a small island alone proves nothing: it is a crumb of the gun only if it also sits on the gun
    if len(island) < CRUMB_FACES:
        d = tree.find_nearest(sum((f.calc_center_median() for f in island), Vector((0, 0, 0))) / len(island))[3]
        if d is not None and d < NEAR_GUN * 1.5:
            drop.extend(island)
print("HAND crumb faces dropped %d" % len(drop))
bmesh.ops.delete(bm, geom=drop, context='FACES')


def glove_patch(size):
    """Lower-left UV and side of a square of plain glove leather in the atlas."""
    s = max(1, W // 512)
    small = px[::s, ::s, :3]
    ok = (small[..., 1] >= small[..., 0] * 0.98) & (small[..., 1] > small[..., 2] * 1.25) & (small[..., 1] < 0.55) & (small[..., 1] > 0.12)
    ok &= small[..., 1] < small[..., 0] * 1.35                            # olive, not leaf green
    total = np.pad(ok.astype(np.int64).cumsum(0).cumsum(1), ((1, 0), (1, 0)))
    n = int(size * small.shape[0])
    score = total[n:, n:] - total[:-n, n:] - total[n:, :-n] + total[:-n, :-n]
    y, x = np.unravel_index(score.argmax(), score.shape)
    print("HAND palm patch uv %.3f %.3f leather %.2f" % (x / small.shape[1], y / small.shape[0], score.max() / n ** 2))
    return x / small.shape[1], y / small.shape[0], size


pu, pv, ps = glove_patch(0.05)
lo = Vector([min(v[i] for v in palm_v) for i in range(3)])
span = max(max(v[i] for v in palm_v) - lo[i] for i in range(3))
new = [bm.verts.new(v) for v in palm_v]
for tri in palm_f:
    f = bm.faces.new([new[i] for i in tri])
    f.smooth = True
    for l in f.loops:
        d = (l.vert.co - lo) / span
        l[uv].uv = (pu + ps * min(1.0, 0.7 * d.x + 0.7 * d.y), pv + ps * d.z)
bmesh.ops.recalc_face_normals(bm, faces=bm.faces[-len(palm_f):])
bm.to_mesh(obj.data)
bm.free()
obj.data.update()
obj.name = "GunHand"
obj.data.name = "GunHand"
n = sum(len(p.vertices) - 2 for p in obj.data.polygons)
if n > TRIS:
    m = obj.modifiers.new("dec", 'DECIMATE')
    m.ratio = TRIS / n
    m.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=m.name)
seam_weld.double_sided(obj)
seam_weld.reshade(obj)
print("HAND open edges %d" % seam_weld.open_edges(obj))
co = np.array([v.co[:] for v in obj.data.vertices])
g = np.c_[co[:, 0], co[:, 2], -co[:, 1]]
print("HAND tris", sum(len(p.vertices) - 2 for p in obj.data.polygons), "min", g.min(0).round(3).tolist(), "max", g.max(0).round(3).tolist())
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=False, export_image_format='JPEG', export_jpeg_quality=88,
                          export_apply=True, export_animations=False)
