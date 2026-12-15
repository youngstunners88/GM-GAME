"""Rig the founder's three Tommy-gun gangsters (Hammer's men in disguise at the Auction grounds, 2026-12-16).

The founder's GLBs ("New Tommy Gun Gangsters/Tommy Gangster*.glb") are single static meshes, ~10k tris, with the golden
Thompson FUSED into the hands. A gun that is part of the body must never bend, so this rig is deliberately conservative:

  * Everything below the waist (legs, coat tails, boots) rides Hips: the legs stand still, nothing stretches.
  * The arms and the gun ride Spine2 rigidly: the hands never leave the gun and the barrel stays straight.
  * The torso blends Hips -> Spine -> Spine1 -> Spine2 by height (breathing, a guard's slight sway).
  * Only the head (above the collar, inside the neck/hat column) rides Neck/Head: he can turn to watch Lil Blunt.

Leg and arm bones exist (Mixamo-style names, so attach_prop / probes find a "RightHand"), but carry no weight.
Clips: Idle, Talk, Alert, Observe, Rest, Greet - all small, all looping-safe (start pose == end pose).
Textures are scaled to 1024 px and written as JPEG so the three fit the streamed extras pack.

  blender -b --factory-startup --python tools/ep2_blender/build_tommy_gangsters.py -- \
      --src "<dir with Tommy Gangster*.glb>" --out src/episode2/extras/people [--preview <dir>]

0 paid credits. Deterministic.
"""
import math
import os
import sys

import bpy
from mathutils import Vector

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []


def arg(name, default=None):
	return ARGS[ARGS.index(name) + 1] if name in ARGS else default


SRC = arg("--src", "")
OUT = arg("--out", "src/episode2/extras/people")
PREVIEW = arg("--preview", "")
TEX = int(arg("--tex", "1024"))
FRONT_RIGID = 0.17                           # m in front of the body centre: past the coat's front, where the hands and gun are
H = 1.82                                     # rig height; Ep2TownFolk rescales to the room's PERSON_HEIGHT anyway

# [source file, output name]. "gold" is the man in the golden hat and boots: the founder put him at the door.
MEN = [
	("Tommy Gangster.glb", "hammer_tommy_gold"),       # golden hat + boots (ref Man_holding_gold_Thompson_gun_e6c5206e)
	("Tommy Gangster 2.glb", "hammer_tommy_a"),        # bow tie (ref Cowboy_holding_gold_submachine_gun_28824a34)
	("Tommy Gangster 3.glb", "hammer_tommy_b"),        # bow tie again, watch chain: a second take of the same ref
]

# Bone heads/tails as fractions of H (z) and lateral offsets (x); y = 0 (depth). [name, parent, head, tail]
def skeleton(leg_x):
	sx = 0.10 * H
	return [
		("Hips", None, (0, 0, 0.53), (0, 0, 0.58)),
		("Spine", "Hips", (0, 0, 0.58), (0, 0, 0.64)),
		("Spine1", "Spine", (0, 0, 0.64), (0, 0, 0.70)),
		("Spine2", "Spine1", (0, 0, 0.70), (0, 0, 0.80)),
		("Neck", "Spine2", (0, 0, 0.80), (0, 0, 0.855)),
		("Head", "Neck", (0, 0, 0.855), (0, 0, 1.0)),
		("LeftShoulder", "Spine2", (0.02, 0, 0.79), (sx / H, 0, 0.79)),
		("LeftArm", "LeftShoulder", (sx / H, 0, 0.79), (sx / H + 0.02, 0, 0.64)),
		("LeftForeArm", "LeftArm", (sx / H + 0.02, 0, 0.64), (0.05, -0.08, 0.60)),
		("LeftHand", "LeftForeArm", (0.05, -0.08, 0.60), (0.03, -0.12, 0.60)),
		("RightShoulder", "Spine2", (-0.02, 0, 0.79), (-sx / H, 0, 0.79)),
		("RightArm", "RightShoulder", (-sx / H, 0, 0.79), (-sx / H - 0.02, 0, 0.64)),
		("RightForeArm", "RightArm", (-sx / H - 0.02, 0, 0.64), (-0.05, -0.08, 0.60)),
		("RightHand", "RightForeArm", (-0.05, -0.08, 0.60), (-0.03, -0.12, 0.60)),
		("LeftUpLeg", "Hips", (leg_x, 0, 0.50), (leg_x, 0, 0.28)),
		("LeftLeg", "LeftUpLeg", (leg_x, 0, 0.28), (leg_x, 0, 0.05)),
		("LeftFoot", "LeftLeg", (leg_x, 0, 0.05), (leg_x, -0.06, 0.01)),
		("RightUpLeg", "Hips", (-leg_x, 0, 0.50), (-leg_x, 0, 0.28)),
		("RightLeg", "RightUpLeg", (-leg_x, 0, 0.28), (-leg_x, 0, 0.05)),
		("RightFoot", "RightLeg", (-leg_x, 0, 0.05), (-leg_x, -0.06, 0.01)),
	]


def smooth(a, b, x):
	t = min(1.0, max(0.0, (x - a) / (b - a)))
	return t * t * (3.0 - 2.0 * t)


def weights(v, torso_half, body_y=0.0):
	"""Rule weights for one vertex (Blender coords, metres). Returns {bone: w}."""
	x, z = v.x, v.z / H
	ax = abs(x)
	# head column: above the collar and inside the neck/hat column (the gun barrel and shoulders never qualify)
	head_col = 1.0 - smooth(0.075 * H, 0.095 * H, ax) if z < 0.88 else 1.0
	h = smooth(0.81, 0.86, z) * head_col
	if h > 0.0:
		n = min(h, 1.0 - smooth(0.85, 0.88, z))      # the neck carries the band between collar and jaw
		return {"Spine2": 1.0 - h, "Neck": n, "Head": h - n}
	if z < 0.50:
		return {"Hips": 1.0}
	# arms and the gun: outside the torso, or in front of it (the receiver and drum sit before the belly at x = 0) -> rigid on the chest
	front = body_y - v.y                         # metres forward of the body's centre line (Blender -Y is his front)
	if ax > torso_half or z > 0.70 or front > FRONT_RIGID:
		return {"Spine2": 1.0}
	w = {}
	a = smooth(0.50, 0.58, z)
	b = smooth(0.58, 0.64, z)
	c = smooth(0.64, 0.70, z)
	w["Hips"] = 1.0 - a
	w["Spine"] = a - b
	w["Spine1"] = b - c
	w["Spine2"] = c
	# a hand or the gun low in front of the belly still rides the chest: blend toward Spine2 with distance from the body column
	front = max(smooth(0.85 * torso_half, torso_half, ax), smooth(FRONT_RIGID - 0.04, FRONT_RIGID, front))
	if front > 0.0:
		w = {k: val * (1.0 - front) for k, val in w.items()}
		w["Spine2"] = w.get("Spine2", 0.0) + front
	return w


# Clip keys: {bone: [(frame, (rx, ry, rz) degrees)]}; 24 fps, first == last so they loop.
def clips():
	def wave(n, amp, phase=0.0, frames=96, steps=8):
		return [(round(i * frames / steps), amp * math.sin(2 * math.pi * i / steps + phase)) for i in range(steps + 1)]
	idle = {
		"Spine1": [(f, (a, 0, 0)) for f, a in wave(0, 1.2)],
		"Spine2": [(f, (a, 0, 0)) for f, a in wave(0, 0.8, 0.4)],
		"Head": [(f, (0, a, 0)) for f, a in wave(0, 4.0, 1.0)],
		"Hips": [(f, (0, a, 0)) for f, a in wave(0, 0.6, 2.0)],
	}
	talk = {
		"Head": [(f, (a, 0, 0)) for f, a in wave(0, 5.0, 0.0, 48, 8)],
		"Spine2": [(f, (a, 0, 0)) for f, a in wave(0, 1.5, 0.6, 48, 4)],
	}
	alert = {
		"Spine1": [(0, (0, 0, 0)), (6, (-3, 0, 0)), (24, (-3, 0, 0)), (36, (0, 0, 0))],
		"Head": [(0, (0, 0, 0)), (5, (-4, 0, 0)), (24, (-4, 0, 0)), (36, (0, 0, 0))],
	}
	observe = {
		"Head": [(0, (0, 0, 0)), (30, (0, 14, 0)), (60, (0, 14, 0)), (90, (0, -14, 0)), (120, (0, -14, 0)), (144, (0, 0, 0))],
		"Spine1": [(f, (a, 0, 0)) for f, a in wave(0, 1.0, 0, 144, 8)],
	}
	greet = {
		"Head": [(0, (0, 0, 0)), (8, (9, 0, 0)), (16, (9, 0, 0)), (28, (0, 0, 0))],
		"Spine1": [(0, (0, 0, 0)), (8, (3, 0, 0)), (16, (3, 0, 0)), (28, (0, 0, 0))],
	}
	return {"Idle": idle, "Talk": talk, "Alert": alert, "Observe": observe, "Rest": idle, "Greet": greet}


def reset():
	bpy.ops.wm.read_factory_settings(use_empty=True)


def build(src, name):
	reset()
	bpy.ops.import_scene.gltf(filepath=src)
	meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
	for o in bpy.context.scene.objects:
		o.select_set(o in meshes)
	bpy.context.view_layer.objects.active = meshes[0]
	if len(meshes) > 1:
		bpy.ops.object.join()
	body = bpy.context.view_layer.objects.active
	bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
	bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
	for o in list(bpy.context.scene.objects):
		if o != body:
			bpy.data.objects.remove(o)
	# stand him on z=0, centred, H tall
	zs = [v.co.z for v in body.data.vertices]
	s = H / (max(zs) - min(zs))
	for v in body.data.vertices:
		v.co.z -= min(zs)
		v.co *= s
	xs = [v.co.x for v in body.data.vertices]
	ys = [v.co.y for v in body.data.vertices]
	cx, cy = (max(xs) + min(xs)) * 0.5, (max(ys) + min(ys)) * 0.5
	for v in body.data.vertices:
		v.co.x -= cx
		v.co.y -= cy
	body.data.update()
	# measure the legs (mean |x| of the shins) and the waist (90th percentile |x| at belly height)
	shin = [abs(v.co.x) for v in body.data.vertices if 0.12 * H < v.co.z < 0.25 * H]
	leg_x = (sum(shin) / max(1, len(shin))) / H
	torso_half = 0.075 * H        # a suited man's half-waist; measuring it is fooled by the gun and hands held at belly height
	thigh = [v.co.y for v in body.data.vertices if 0.30 * H < v.co.z < 0.45 * H]
	body_y = sum(thigh) / max(1, len(thigh))      # the body's centre line in depth, from the thighs (the gun never reaches them)
	# armature
	arm_data = bpy.data.armatures.new(name + "_rig")
	rig = bpy.data.objects.new("Armature", arm_data)
	bpy.context.scene.collection.objects.link(rig)
	bpy.context.view_layer.objects.active = rig
	bpy.ops.object.mode_set(mode="EDIT")
	eb = {}
	for bn, parent, head, tail in skeleton(leg_x):
		b = arm_data.edit_bones.new(bn)
		b.head = Vector(head) * H
		b.tail = Vector(tail) * H
		if parent:
			b.parent = eb[parent]
		eb[bn] = b
	bpy.ops.object.mode_set(mode="OBJECT")
	# weights
	for bn, *_ in skeleton(leg_x):
		body.vertex_groups.new(name=bn)
	vg = {g.name: g for g in body.vertex_groups}
	for v in body.data.vertices:
		for bn, w in weights(v.co, torso_half, body_y).items():
			if w > 1e-4:
				vg[bn].add([v.index], w, "REPLACE")
	body.parent = rig
	mod = body.modifiers.new("Armature", "ARMATURE")
	mod.object = rig
	body.name = name
	# textures: 1024 px, JPEG on export
	for img in bpy.data.images:
		if img.size[0] > TEX:
			img.scale(TEX, TEX)
	# clips as NLA strips (one action each), so the glTF exporter writes them all by name
	rig.animation_data_create()
	for clip, tracks in clips().items():
		act = bpy.data.actions.new(clip)
		act.use_fake_user = True
		rig.animation_data.action = act
		for bn, keys in tracks.items():
			pb = rig.pose.bones[bn]
			pb.rotation_mode = "XYZ"
			for f, (rx, ry, rz) in keys:
				pb.rotation_euler = (math.radians(rx), math.radians(ry), math.radians(rz))
				pb.keyframe_insert("rotation_euler", frame=f + 1)
			pb.rotation_euler = (0, 0, 0)
		trk = rig.animation_data.nla_tracks.new()
		trk.name = clip
		trk.strips.new(clip, 1, act)
		rig.animation_data.action = None
	out = os.path.join(OUT, name + ".glb")
	bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=86,
		export_animations=True, export_animation_mode="NLA_TRACKS", export_skins=True, export_yup=True,
		export_apply=False, export_tangents=False)
	print("[gangster] %s  tris=%d  leg_x=%.3f  torso_half=%.3f  -> %s %d B" % (name, sum(len(p.vertices) - 2 for p in body.data.polygons),
		leg_x * H, torso_half, out, os.path.getsize(out)))
	if PREVIEW:
		preview(rig, body, name)


def preview(rig, body, name):
	os.makedirs(PREVIEW, exist_ok=True)
	sc = bpy.context.scene
	sc.render.engine = "BLENDER_EEVEE_NEXT" if "BLENDER_EEVEE_NEXT" in [e.identifier for e in bpy.types.RenderSettings.bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE"
	sc.render.resolution_x, sc.render.resolution_y = 360, 640
	w = bpy.data.worlds.new("w")
	w.use_nodes = True
	next(n for n in w.node_tree.nodes if n.type == "BACKGROUND").inputs[1].default_value = 1.2
	sc.world = w
	cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
	sc.collection.objects.link(cam)
	sc.camera = cam
	cam.location = (0, -5.2, 1.0)
	cam.rotation_euler = (math.radians(88), 0, 0)
	cam.data.lens = 50
	sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
	sun.data.energy = 3.0
	sun.rotation_euler = (math.radians(50), 0, math.radians(20))
	sc.collection.objects.link(sun)
	for clip, frame in (("Idle", 1), ("Observe", 31), ("Alert", 12)):
		rig.animation_data.action = bpy.data.actions[clip]
		sc.frame_set(frame)
		sc.render.filepath = os.path.join(PREVIEW, "%s_%s.png" % (name, clip))
		bpy.ops.render.render(write_still=True)
	rig.animation_data.action = None


for src_name, out_name in MEN:
	build(os.path.join(SRC, src_name), out_name)
