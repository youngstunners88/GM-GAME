extends Node
## G2 probe: every rotation/position track of Rich's (and Utah's) clips sampled at 30 fps; prints any frame-to-frame step over 3 deg / 2 cm
## (a key discontinuity - the founder's "spastic" pop that happens at the same clip time every play).
##   godot --headless --path . res://tools/ep2_shots/g2_clip_seam_probe.tscn [-- clips=Counter,Idle]
func _ready() -> void:
	var c: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var only: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("clips="): only = a.substr(6).split(",")
	for who in [c.get_rich(), c._utah]:
		var ap: AnimationPlayer = who.anim_player()
		for an in ap.get_animation_list():
			if not only.is_empty() and not (str(an).get_file() in only): continue
			var a: Animation = ap.get_animation(an)
			for ti in a.get_track_count():
				var ty: int = a.track_get_type(ti)
				if ty != Animation.TYPE_ROTATION_3D and ty != Animation.TYPE_POSITION_3D: continue
				var worst := 0.0
				var at := 0.0
				var n: int = int(a.length * 30.0)
				for i in n:
					var t0: float = float(i) / 30.0
					var t1: float = minf(float(i + 1) / 30.0, a.length)
					var step: float
					if ty == Animation.TYPE_ROTATION_3D:
						step = rad_to_deg(a.rotation_track_interpolate(ti, t0).angle_to(a.rotation_track_interpolate(ti, t1)))
					else:
						step = a.position_track_interpolate(ti, t0).distance_to(a.position_track_interpolate(ti, t1)) * 100.0
					if step > worst: worst = step; at = t0
				var lim: float = 3.0 if ty == Animation.TYPE_ROTATION_3D else 2.0
				if worst > lim:
					print("SEAM %s %s %s %s %.1f at %.2f/%.2f keys=%d" % [who.name, an, str(a.track_get_path(ti)).get_slice(":", 1), "rot" if ty == Animation.TYPE_ROTATION_3D else "pos", worst, at, a.length, a.track_get_key_count(ti)])
	# ---- transitions: play A, then B with the man's own blend, step 1/30 s and measure each bone's LOCAL pose step
	var rich: Ep2TownFolk = c.get_rich()
	var ap2: AnimationPlayer = rich.anim_player()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(rich.model)
	print("default blend %.2f deterministic=%s" % [ap2.playback_default_blend_time, str(ap2.deterministic)])
	for pair in [["GroundedWalk", "Counter"], ["GroundedWalk", "Idle"], ["Counter", "Greet"], ["Idle", "Counter"], ["GroundedWalk", "InspectRifle"]]:
		var a_name: String = _find(ap2, pair[0])
		var b_name: String = _find(ap2, pair[1])
		if a_name == "" or b_name == "": continue
		ap2.play(a_name)
		ap2.seek(0.5, true)
		ap2.play(b_name, -1.0)
		var prev: Dictionary = {}
		for i in 30:
			ap2.advance(1.0 / 30.0)
			for b in sk.get_bone_count():
				var q: Quaternion = sk.get_bone_pose_rotation(b)
				var o: Vector3 = sk.get_bone_pose_position(b)
				if prev.has(b):
					var dq: float = rad_to_deg((prev[b][0] as Quaternion).angle_to(q))
					var dp: float = (prev[b][1] as Vector3).distance_to(o) * sk.global_basis.get_scale().y * 100.0
					if dq > 3.0 or dp > 1.0:
						print("XFADE %s->%s t=%.2f %s rot %.1f pos %.1f cm" % [pair[0], pair[1], float(i + 1) / 30.0, sk.get_bone_name(b), dq, dp])
				prev[b] = [q, o]
	get_tree().quit(0)


func _find(ap: AnimationPlayer, n: String) -> String:
	for a in ap.get_animation_list():
		if str(a).get_file().to_lower() == n.to_lower() or str(a).to_lower().ends_with("/" + n.to_lower()): return str(a)
	return ""
