extends Node
## FIX THE SHIT 3 H9 (founder: "He shoulders are problematic"): MEASURE Inferno's shoulders before changing anything.
## For the bind pose, the in-game rest-arm pose (Ep2BullRestArm: every arm bone at its rest rotation) and sampled frames of each clip:
##   - the clavicle (Shoulder) and upper-arm (Arm) heads relative to the neck base and Spine (does a pose shrug or detach them?)
##   - the deltoid vertices (Shoulder/Arm weight > 0.3), skinned on the CPU: their top height above the neck base, their spread out
##     past the chest, and how far they stray from where the torso carries them (the lump / the detached arm).
##   godot --headless --path . res://tools/ep2_shots/bull_shoulder_probe.tscn
const GLB := "res://src/episode2/assets/inferno_bull_rigged.glb"


func _ready() -> void:
	var root: Node3D = (load(GLB) as PackedScene).instantiate()
	add_child(root)
	var sk: Skeleton3D = root.find_child("*", true, false) as Skeleton3D
	for n in root.find_children("*", "Skeleton3D", true, false):
		sk = n
	var meshes: Array = root.find_children("*", "MeshInstance3D", true, false)
	var ap: AnimationPlayer = root.find_child("*", true, false) as AnimationPlayer
	for n in root.find_children("*", "AnimationPlayer", true, false):
		ap = n
	print("skeleton ", sk.get_path(), " bones ", sk.get_bone_count(), " meshes ", meshes.size())
	print("clips ", ap.get_animation_list() if ap != null else [])
	var names := []
	for i in sk.get_bone_count():
		names.append("%s<%s" % [sk.get_bone_name(i), sk.get_bone_name(sk.get_bone_parent(i)) if sk.get_bone_parent(i) >= 0 else "-"])
	print("bones ", names)
	var bones := ["Spine", "neck", "LeftShoulder", "LeftArm", "LeftForeArm", "RightShoulder", "RightArm", "RightForeArm"]
	for b in bones:
		var i: int = sk.find_bone(b)
		if i < 0:
			print("NO BONE ", b)
	# as the game plays them: Ep2Actor.setup drops every bone translation but the Hips' from the Bull's own clips
	if ap != null and "raw" not in OS.get_cmdline_user_args():
		for an in ap.get_animation_list():
			Ep2Actor._drop_bone_translations(ap.get_animation(an))
	# --- bind
	sk.reset_bone_poses()
	_report("bind", sk, meshes)
	# --- in-game rest arm (rest rotations on the arm bones) on top of each clip's frames
	if ap != null:
		for clip in ap.get_animation_list():
			var anim: Animation = ap.get_animation(clip)
			for k in 3:
				var t: float = anim.length * float(k) / 2.0
				ap.play(clip)
				ap.seek(t, true)
				ap.advance(0.0)
				_report("%s@%.2f" % [clip, t], sk, meshes)
				for bn in ["RightShoulder", "RightArm", "RightForeArm", "RightHand", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand"]:
					var bi: int = sk.find_bone(bn)
					if bi >= 0:
						sk.set_bone_pose_rotation(bi, sk.get_bone_rest(bi).basis.get_rotation_quaternion())
				_report("%s@%.2f+restarm" % [clip, t], sk, meshes)
	get_tree().quit()


func _g(sk: Skeleton3D, name: String) -> Vector3:
	var i: int = sk.find_bone(name)
	return sk.global_transform * sk.get_bone_global_pose(i).origin if i >= 0 else Vector3.ZERO


func _report(label: String, sk: Skeleton3D, meshes: Array) -> void:
	var neck: Vector3 = _g(sk, "neck")
	var sp: Vector3 = _g(sk, "Spine")
	var up: float = neck.y - sp.y
	var line := "%-34s" % label
	for side in ["Left", "Right"]:
		var sh: Vector3 = _g(sk, side + "Shoulder")
		var arm: Vector3 = _g(sk, side + "Arm")
		var fa: Vector3 = _g(sk, side + "ForeArm")
		line += " | %s sh.y-neck %+.3f arm.y-neck %+.3f arm-sp %.3f upperarm-dir %s" % [side[0], sh.y - neck.y, arm.y - neck.y, arm.distance_to(sp), str((fa - arm).normalized().snapped(Vector3.ONE * 0.01))]
	# deltoid vertices skinned on the CPU
	var top := -INF
	var stray := 0.0
	var n := 0
	for mi in meshes:
		var m := mi as MeshInstance3D
		if m.skin == null or m.mesh == null:
			continue
		var skin: Skin = m.skin
		var bind_bone := PackedInt32Array()
		for b in skin.get_bind_count():
			var nm: String = skin.get_bind_name(b)
			bind_bone.append(sk.find_bone(nm) if nm != "" else skin.get_bind_bone(b))
		for s in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bs = arr[Mesh.ARRAY_BONES]
			var ws = arr[Mesh.ARRAY_WEIGHTS]
			if bs == null or ws == null:
				continue
			var per: int = bs.size() / vs.size()
			for vi in range(0, vs.size(), 3):
				var wsh := 0.0
				for j in per:
					var bi: int = bind_bone[bs[vi * per + j]]
					var bn: String = sk.get_bone_name(bi) if bi >= 0 else ""
					if bn.ends_with("Shoulder") or bn.ends_with("Arm"):
						wsh += ws[vi * per + j]
				if wsh < 0.3:
					continue
				var p := Vector3.ZERO
				for j in per:
					var w: float = ws[vi * per + j]
					if w <= 0.0:
						continue
					var b: int = bs[vi * per + j]
					var bi2: int = bind_bone[b]
					p += w * (sk.get_bone_global_pose(bi2) * skin.get_bind_pose(b) * vs[vi])
				p = sk.global_transform * p
				top = maxf(top, p.y - neck.y)
				n += 1
	line += " | deltoid verts %d top-above-neck %+.3f (torso Spine->Neck %.3f)" % [n, top, up]
	print(line)
