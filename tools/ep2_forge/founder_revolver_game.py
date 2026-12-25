"""The founder's hand-and-revolver, from his full-resolution source to the game (skills golden-revolver-hand, ep2-seam-weld-sweep).

  blender -b --factory-startup -P tools/ep2_forge/founder_revolver_game.py -- <golden+revolver+3d.glb> <out.glb> [--tris 24000] [--tex 2048]

The seams are welded before the decimate so no crack opens along them, the material is double-sided, and the frame is the source's own.
--tris 0 keeps every triangle: that file is the input founder_gun_hand.py cuts the glove from. Colour and normal ship as `rev_albedo` and
`rev_normal`; gold is drawn without a metal map (metallic 0, roughness 0.42), because the renderer has no reflections to light a metal with.
"""
import os
import sys

import bpy

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "ep2_blender"))
import seam_weld

a = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = a[0], a[1]
opt = lambda k, d: type(d)(a[a.index(k) + 1]) if k in a else d
TRIS, TEX = opt("--tris", 24000), opt("--tex", 2048)

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
obj = next(o for o in bpy.context.scene.objects if o.type == 'MESH' and o.data.materials and o.name.startswith("tripo_node"))
bpy.context.view_layer.objects.active = obj
obj.select_set(True)
obj.modifiers.clear()
bpy.ops.object.parent_clear(type='CLEAR_KEEP_TRANSFORM')
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
obj.vertex_groups.clear()
for o in list(bpy.data.objects):
    if o != obj:
        bpy.data.objects.remove(o, do_unlink=True)

seam_weld.weld(obj, 0.003)
seam_weld.double_sided(obj)
n = sum(len(p.vertices) - 2 for p in obj.data.polygons)
if TRIS and n > TRIS:
    m = obj.modifiers.new("dec", 'DECIMATE')
    m.ratio = TRIS / n
    m.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=m.name)
seam_weld.reshade(obj)

mat = obj.data.materials[0]
nt = mat.node_tree
bsdf = next(x for x in nt.nodes if x.type == 'BSDF_PRINCIPLED')
for sock, value in (("Metallic", 0.0), ("Roughness", 0.42)):
    for l in list(bsdf.inputs[sock].links):
        nt.links.remove(l)
    bsdf.inputs[sock].default_value = value
for img in list(bpy.data.images):
    if "rgb" in img.name:
        img.name, size = "rev_albedo", TEX
    elif "normal" in img.name:
        img.name, size = "rev_normal", TEX // 2
    else:
        continue
    if img.size[0] > size:
        img.scale(size, size)
print("REVOLVER tris %d -> %d, open edges %d" % (n, sum(len(p.vertices) - 2 for p in obj.data.polygons), seam_weld.open_edges(obj)))
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', use_selection=False, export_image_format='JPEG', export_jpeg_quality=88,
                          export_apply=True, export_animations=False, export_skins=False)
