"""Write each piece of an Armory rack-gun GLB as its own STL, for the FreeCAD watertight audit (tools/ep2_cad/gun_shell_audit.py).

  blender -b --factory-startup -P tools/ep2_blender/rack_guns_to_stl.py -- <rack_guns.glb> <out_dir>
"""
import os
import sys

import bpy

glb, out = sys.argv[sys.argv.index("--") + 1:][:2]
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
for ob in [o for o in bpy.data.objects if o.type == "MESH"]:
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.wm.stl_export(filepath=os.path.join(out, ob.name + ".stl"), export_selected_objects=True, apply_modifiers=True)
print("@@STL %d pieces -> %s" % (len([o for o in bpy.data.objects if o.type == "MESH"]), out))
