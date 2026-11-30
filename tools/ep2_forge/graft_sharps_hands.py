"""B9 (founder 2026-11-29, image15 "The hands are aweful!!!"): Lil Blunt's own gloved hands on the scoped Sharps, first person.

Headless only:
  git show 56afe663:src/episode2/extras/armory/meshy/sharps_buffalo.glb > /tmp/meshy_sharps.glb
  blender -b --factory-startup -P tools/ep2_forge/graft_sharps_hands.py -- /tmp/meshy_sharps.glb src/episode2/extras/armory/sharps_scoped.glb \
      src/episode2/extras/armory/sharps_hands.glb [--dy -0.106] [--clear 0.006] [--island 12] [--tris 11000] [--render <png prefix>]

The founder's Meshy Sharps (gun + his gloves, leaf sleeve and studded cuff in ONE model, like the MP18 / Thompson) was retired for the scoped
"Sharps Improved", and the scoped rifle got the Remington's pistol glove at 0.6 instead. Both GLBs are in the game frame (muzzle +Z, bore on
y = 0), and the two Sharps coincide once the meshy one slides `--dy` along the barrel (muzzles together). So the gloves are cut out of the
meshy model geometrically: every meshy face on or inside the scoped rifle's surface (`--clear`) is the meshy gun and goes, then islands under
`--island` faces (shards of the meshy stock that stood proud of the scoped one) go, and so does all
meshy barrel ahead of the support glove (`--front`, game z). What is left is only the gloves, cuff and sleeve, already in
the scoped rifle's frame: Ep2ArmoryGunView puts it at the origin beside the gun.
"""
import math
import sys

import bmesh
import bpy
from mathutils import Vector
from mathutils.bvhtree import BVHTree

a = sys.argv[sys.argv.index("--") + 1:]
MESHY, SCOPED, OUT = a[0], a[1], a[2]
opt = lambda k, d: type(d)(a[a.index(k) + 1]) if k in a else d
DY, CLEAR, ISLAND, TRIS, RENDER = opt("--dy", -0.106), opt("--clear", 0.006), opt("--island", 12), opt("--tris", 11000), opt("--render", "")
FRONT = opt("--front", 0.45)   # game z: the support glove ends before this; anything ahead of it is meshy barrel shell

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SCOPED)
rifle = [o for o in bpy.data.objects if o.type == 'MESH']
surf = bmesh.new()
for o in rifle:
    t = bmesh.new(); t.from_mesh(o.data); t.transform(o.matrix_world)
    tm = bpy.data.meshes.new("t"); t.to_mesh(tm); surf.from_mesh(tm)
bvh = BVHTree.FromBMesh(surf)

bpy.ops.import_scene.gltf(filepath=MESHY)
m = [o for o in bpy.data.objects if o.type == 'MESH' and o not in rifle][0]
m.name = "SharpsHands"; m.data.name = "SharpsHands"
for o in bpy.data.objects:
    o.select_set(o == m)
bpy.context.view_layer.objects.active = m
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
me = m.data
for v in me.vertices:
    v.co.y += DY   # Blender -Y = game +Z (muzzle)

bm = bmesh.new(); bm.from_mesh(me)
def on_rifle(p):
    hit, n, _i, d = bvh.find_nearest(p)
    return hit is not None and (d < CLEAR or ((p - hit).dot(n) < 0 and d < 0.04))
gun = [f for f in bm.faces if on_rifle(f.calc_center_median()) or -f.calc_center_median().y > FRONT]
bmesh.ops.delete(bm, geom=gun, context='FACES')
bm.faces.ensure_lookup_table()
seen, shards = set(), []
for f in bm.faces:
    if f.index in seen:
        continue
    st, isl = [f], []
    while st:
        x = st.pop()
        if x.index in seen:
            continue
        seen.add(x.index); isl.append(x)
        st.extend(g for e in x.edges for g in e.link_faces if g.index not in seen)
    if len(isl) < ISLAND:
        shards.extend(isl)
bmesh.ops.delete(bm, geom=shards, context='FACES')
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context='VERTS')
bm.to_mesh(me); me.update()
tris = sum(len(p.vertices) - 2 for p in me.polygons)
if tris > TRIS:
    dec = m.modifiers.new("dec", 'DECIMATE'); dec.ratio = TRIS / tris
    bpy.ops.object.modifier_apply(modifier="dec")
for mat in me.materials:
    for n in mat.node_tree.nodes:
        if n.type == 'TEX_IMAGE' and n.image is not None and n.image.size[0] > 1024:
            n.image.scale(1024, 1024)
pts = [v.co for v in me.vertices]
lo = [min(p[k] for p in pts) for k in range(3)]; hi = [max(p[k] for p in pts) for k in range(3)]
print("HANDS cut %d gun faces, %d shards; %d tris; bb %s %s" % (len(gun), len(shards), sum(len(p.vertices) - 2 for p in me.polygons),
      [round(c, 3) for c in lo], [round(c, 3) for c in hi]))
for o in bpy.data.objects:
    o.select_set(o == m)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=True, export_image_format='JPEG', export_jpeg_quality=85)

if RENDER:
    sc = bpy.context.scene
    sc.render.engine = 'BLENDER_WORKBENCH'; sc.display.shading.color_type = 'TEXTURE'; sc.display.shading.light = 'STUDIO'
    sc.render.resolution_x, sc.render.resolution_y = 1200, 700
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam
    cam.data.type = 'ORTHO'; cam.data.ortho_scale = 1.35
    cen = Vector((0, -0.1, -0.12))
    for i, (az, el) in enumerate([(0, 0), (180, 0), (70, 20), (110, 20), (90, 12), (35, 25)]):
        r, e = math.radians(az), math.radians(el)
        cam.location = cen + Vector((math.cos(e) * math.cos(r), math.cos(e) * math.sin(r), math.sin(e))) * 3
        cam.rotation_euler = (cen - cam.location).to_track_quat('-Z', 'Y').to_euler()
        sc.render.filepath = "%s_%d.png" % (RENDER, i)
        bpy.ops.render.render(write_still=True)
