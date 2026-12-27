"""Blender half of inferno_paint.py: which triangles can be seen at all, and a flat map of those.

  blender -b --factory-startup -P inferno_paint_unwrap.py -- in.npz out.npz
in: p, t (the triangles to unwrap), all_p (every triangle's corners, what can stand in the way). out: open (bool per triangle), uv.
"""
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

RAYS = 40
src, out = sys.argv[sys.argv.index("--") + 1:][:2]
data = np.load(src)
p, t, every = data["p"], data["t"], data["all_p"]
tree = BVHTree.FromPolygons(every.reshape(-1, 3).tolist(), np.arange(len(every) * 3).reshape(-1, 3).tolist())
k = np.arange(RAYS) + 0.5
phi, z = np.pi * (1 + 5 ** 0.5) * k, 1 - 2 * k / RAYS
dirs = np.stack([np.cos(phi) * np.sqrt(1 - z * z), np.sin(phi) * np.sqrt(1 - z * z), z], 1)
c = p[t]
n = np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0])
n /= np.maximum(np.linalg.norm(n, axis=1), 1e-12)[:, None]
mid = c.mean(1)
seen = np.zeros(len(t), bool)
for i in range(len(t)):
    at = Vector(mid[i] + n[i] * 0.0015)
    for d in dirs[dirs @ n[i] > 0.05]:
        if tree.ray_cast(at, Vector(d))[0] is None:
            seen[i] = True
            break
bpy.ops.wm.read_factory_settings(use_empty=True)
me = bpy.data.meshes.new("m")
used, tt = np.unique(t[seen], return_inverse=True)
me.from_pydata(p[used].tolist(), [], tt.reshape(-1, 3).tolist())
o = bpy.data.objects.new("m", me)
bpy.context.scene.collection.objects.link(o)
bpy.context.view_layer.objects.active = o
o.select_set(True)
me.uv_layers.new(name="UVMap")
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=np.radians(85), island_margin=0.0, area_weight=0.8, correct_aspect=False, scale_to_bounds=False)
bpy.ops.uv.select_all(action="SELECT")
bpy.ops.uv.average_islands_scale()
bpy.ops.uv.pack_islands(rotate=True, scale=True, margin_method="FRACTION", margin=0.0008, shape_method="CONCAVE")
bpy.ops.object.mode_set(mode="OBJECT")
uv = np.zeros(len(me.loops) * 2)
me.uv_layers[0].data.foreach_get("uv", uv)
start = np.array([f.loop_start for f in me.polygons])
assert len(start) == seen.sum()
full = np.zeros((len(t), 3, 2))
full[seen] = uv.reshape(-1, 2)[start[:, None] + np.arange(3)]
np.savez(out, open=seen, uv=full)
