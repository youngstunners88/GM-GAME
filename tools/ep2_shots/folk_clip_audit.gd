extends SceneTree
## F11 clip audit (headless): every hall model x every clip, 12 poses each. For each pose, each hand: is it within 25 cm of its shoulder's
## height and out from the body axis by more than OUT shoulder half-widths (an arm held straight out: a T-pose, an invisible cane, a
## flat wave)? Prints per clip the share of poses with an arm out and the worst score. Godot 4.3:
##   godot --headless --path . -s res://tools/ep2_shots/folk_clip_audit.gd
const OUT := 2.2
const DIRS := ["res://src/episode2/extras/people/", "res://src/episode2/extras/folk/"]


func _bi(sk: Skeleton3D, n: String) -> int:
	var want: String = n.to_lower()
	for i in sk.get_bone_count():
		var have: String = sk.get_bone_name(i).to_lower()
		if have == want or have.ends_with(":" + want) or have.ends_with("_" + want):
			return i
	return -1


func _init() -> void:
	for d in DIRS:
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".glb"):
				continue
			var scene: PackedScene = load(d + f)
			if scene == null:
				continue
			var root: Node3D = scene.instantiate()
			get_root().add_child(root)
			var aps: Array = root.find_children("*", "AnimationPlayer", true, false)
			var sks: Array = root.find_children("*", "Skeleton3D", true, false)
			if aps.is_empty() or sks.is_empty():
				root.queue_free()
				continue
			var ap: AnimationPlayer = aps[0]
			var sk: Skeleton3D = sks[0]
			var ids := {}
			for n in ["Hips", "LeftArm", "RightArm", "LeftHand", "RightHand"]:
				ids[n] = _bi(sk, n)
			if ids.values().has(-1):
				root.queue_free()
				continue
			var line: String = f.get_basename() + ":"
			for clip in ap.get_animation_list():
				var anim: Animation = ap.get_animation(clip)
				ap.play(clip)
				var bad: int = 0
				var worst: float = 0.0
				var top: float = -9.0                  # the highest RIGHT hand above its shoulder, in hips-to-shoulder heights (a paddle up)
				var knee: float = 0.0                  # the most a knee bends (deg): a standing clip past 35 reads as a crouch
				for k in 12:
					ap.seek(anim.length * (float(k) + 0.5) / 12.0, true)
					sk.force_update_all_bone_transforms()
					var c: Vector3 = sk.get_bone_global_pose(ids["Hips"]).origin
					var l: Vector3 = sk.get_bone_global_pose(ids["LeftArm"]).origin
					var r: Vector3 = sk.get_bone_global_pose(ids["RightArm"]).origin
					var half: float = maxf(Vector2(l.x - r.x, l.z - r.z).length() * 0.5, 0.01)
					var rest_h: float = absf(l.y - c.y)
					var out_any: bool = false
					for side in ["Left", "Right"]:
						var sh: Vector3 = sk.get_bone_global_pose(ids[side + "Arm"]).origin
						var h: Vector3 = sk.get_bone_global_pose(ids[side + "Hand"]).origin
						var o: float = Vector2(h.x - c.x, h.z - c.z).length() / half
						if absf(h.y - sh.y) < rest_h * 0.45:      # ~25 cm on a 1.75 m body, in the rig's own units
							worst = maxf(worst, o)
							out_any = out_any or o > OUT
					bad += 1 if out_any else 0
					top = maxf(top, (sk.get_bone_global_pose(ids["RightHand"]).origin.y - r.y) / maxf(rest_h, 0.01))
					for side in ["Left", "Right"]:
						var u: int = _bi(sk, side + "UpLeg")
						var kb: int = _bi(sk, side + "Leg")
						var fb: int = _bi(sk, side + "Foot")
						if u >= 0 and kb >= 0 and fb >= 0:
							var p1: Vector3 = sk.get_bone_global_pose(u).origin
							var p2: Vector3 = sk.get_bone_global_pose(kb).origin
							var p3: Vector3 = sk.get_bone_global_pose(fb).origin
							knee = maxf(knee, 180.0 - rad_to_deg((p1 - p2).angle_to(p3 - p2)))
				line += " %s=%d/12(%.1f|up%.2f|knee%d)" % [clip, bad, worst, top, int(knee)]
			print(line)
			root.queue_free()
	quit()
