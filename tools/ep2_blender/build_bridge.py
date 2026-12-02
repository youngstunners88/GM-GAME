"""Assemble Inferno's bridge kit (New Fixes C5) from the FreeCAD tessellation into one streamed GLB.

    BRIDGE_CAD_OUT=<dir> freecadcmd tools/ep2_cad/bridge_cad.py                      # 1. the solids -> <dir>/<piece>__<Material>.obj
    blender -b --factory-startup -P tools/ep2_blender/build_bridge.py -- <dir>         # 2. -> src/episode2/extras/town/bridge_kit.glb

Pieces (the game frame, see bridge_cad.py): Bridge_Deck (a 4 m bay), Bridge_Bent_2 / _4 / _7 (trestle bents), Bridge_Girder (the 8 m bay
over the rails), Bridge_Abut (the stone abutment). Ep2TownBridge instances them along the crossing. Materials keep the town kit's names
(Trim, Planks, Iron, Sandstone) so Ep2GoldTown._apply_mats dresses them with the town's textures.
"""
import glob
import os
import sys

import bpy

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
SRC = argv[0] if argv else "bridge_cad_out"
OUT = argv[argv.index("--out") + 1] if "--out" in argv else "src/episode2/extras/town/bridge_kit.glb"
NAMES = {"deck": "Bridge_Deck", "bent_2": "Bridge_Bent_2", "bent_4": "Bridge_Bent_4", "bent_7": "Bridge_Bent_7", "girder": "Bridge_Girder",
         "abut": "Bridge_Abut"}
COLOURS = {"Trim": (0.30, 0.21, 0.14), "Planks": (0.36, 0.28, 0.20), "Iron": (0.16, 0.15, 0.14), "Sandstone": (0.70, 0.58, 0.42)}

bpy.ops.wm.read_factory_settings(use_empty=True)
mats = {}
for n, c in COLOURS.items():
    m = bpy.data.materials.new(n)
    m.use_nodes = True
    bsdf = next(nd for nd in m.node_tree.nodes if nd.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*c, 1.0)
    bsdf.inputs["Roughness"].default_value = 0.9 if n != "Iron" else 0.5
    bsdf.inputs["Metallic"].default_value = 0.7 if n == "Iron" else 0.0
    mats[n] = m

roots = {}
for path in sorted(glob.glob(os.path.join(SRC, "*__*.obj"))):
    piece, mat = os.path.basename(path)[:-4].split("__")
    if piece not in NAMES:
        continue
    if piece not in roots:
        r = bpy.data.objects.new(NAMES[piece], None)
        bpy.context.scene.collection.objects.link(r)
        roots[piece] = r
    before = set(bpy.context.scene.objects)
    bpy.ops.wm.obj_import(filepath=path, forward_axis="NEGATIVE_Z", up_axis="Y")      # FreeCAD wrote the game frame (y up)
    for ob in set(bpy.context.scene.objects) - before:
        ob.name = "%s_%s" % (NAMES[piece], mat)
        ob.data.materials.clear()
        ob.data.materials.append(mats[mat])
        ob.parent = roots[piece]
        for poly in ob.data.polygons:
            poly.use_smooth = False

os.makedirs(os.path.dirname(OUT), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True, export_yup=True)
print("BRIDGE_KIT", OUT, sorted(NAMES[p] for p in roots))
