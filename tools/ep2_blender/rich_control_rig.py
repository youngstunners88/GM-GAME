"""Rich + the Sharps in Blender with a CONTROL RIG on his own skeleton (founder 2026-12-11: "use Rigify / Cascadeur / mocap so Rich
really works well"). No re-rig: the Mixamo Control Rig extension (bl_ext.blender_org.mixamo_rig, Rigify-style IK/FK arms, legs and
finger controls) is built over rich_armory2.glb's own mixamorig skeleton, every game clip comes in as an action, and the scoped Sharps
is loaded next to him, so a hand pass (fingers round the grip, the put-back) can be keyed on controls and baked back to his bones.

  blender -b --python tools/ep2_blender/rich_control_rig.py -- out=.farm/rich_control_rig.blend

Open the .blend in the Blender GUI to pose; bake with the add-on's "Apply Animation to Skeleton" (bpy.ops.mr.bake_anim) before export.
"""
import sys
import bpy

RICH = "src/episode2/extras/folk/rich_armory2.glb"
SHARPS = "src/episode2/extras/armory/sharps_1874.glb"
out = ".farm/rich_control_rig.blend"
for a in sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []:
    if a.startswith("out="):
        out = a[4:]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.preferences.addon_enable(module="bl_ext.blender_org.mixamo_rig")
bpy.ops.import_scene.gltf(filepath=RICH)
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
clips = sorted(a.name for a in bpy.data.actions)
bpy.ops.object.select_all(action="DESELECT")
bpy.context.view_layer.objects.active = arm
arm.select_set(True)
bpy.ops.object.mode_set(mode="OBJECT")
res = bpy.ops.mr.make_rig()
print("RICH_CONTROL_RIG make_rig:", res, "bones:", len(arm.data.bones))
before = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=SHARPS)
gun = [o for o in bpy.data.objects if o not in before]
for o in gun:
    o.name = "Sharps_" + o.name
print("RICH_CONTROL_RIG clips:", clips)
print("RICH_CONTROL_RIG sharps objects:", [o.name for o in gun])
ctrls = [b.name for b in arm.pose.bones if b.name.startswith(("c_", "Ctrl", "ctrl"))]
print("RICH_CONTROL_RIG controls:", len(ctrls), ctrls[:12])
bpy.ops.wm.save_as_mainfile(filepath=bpy.path.abspath("//") + out if out.startswith("//") else out)
print("RICH_CONTROL_RIG saved", out)
