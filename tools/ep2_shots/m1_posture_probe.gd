extends Node
## FIX THE SHIT 7 M1 probe: Inferno's riding posture on the flame quad (woods ride), measured in the quad's frame, plus a side shot.
##   godot --rendering-method gl_compatibility res://tools/ep2_shots/m1_posture_probe.tscn -- out=<dir> [at=120] [z=0]
const WOODS := preload("res://src/episode2/chamber/woods_quad.tscn")
const DT := 1.0 / 60.0


func _ready() -> void:
	var out := "/tmp/m1probe"
	var at := 120
	var shot := true
	var bars := true
	var off := ""
	var sit := -1.0
	var fwd := 0.0
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2 and kv[0] == "out": out = kv[1]
		if kv.size() == 2 and kv[0] == "at": at = int(kv[1])
		if kv.size() == 2 and kv[0] == "shot": shot = kv[1] != "0"
		if kv.size() == 2 and kv[0] == "bars": bars = kv[1] != "0"
		if kv.size() == 2 and kv[0] == "off": off = kv[1]
		if kv.size() == 2 and kv[0] == "sit": sit = float(kv[1])
		if kv.size() == 2 and kv[0] == "fwd": fwd = float(kv[1])
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1280, 720)
	var w: WoodsQuadChamber = WOODS.instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.set_physics_process(false)
	w.debug_invulnerable = true
	await get_tree().process_frame
	var mode := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("mode="): mode = a.substr(5)
	if mode == "mount":
		w._bull_mount()
	elif mode == "seat":
		w._bull_mount()
		w._seat_riders()
	elif mode == "begin":
		w._beat = w.Beat.RIDE
		w._begin_ride()
	elif mode == "stop":
		w._bull.stop()
		w._bull_mount()
	elif mode == "play":
		w._bull.add_all_clips(SmeltingFacilityChamber.BULL_SIT_CLIPS)
		w._bull.play("Chair_Sit_Idle_M", 0.0, 0.0)
		w._bull.anim.seek(4.0, true)
	else:
		w._beat = w.Beat.RIDE
		w._begin_ride()
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	for i in at:
		if mode == "":
			w.step(DT)
		if sit >= 0.0:
			w._bull.anim.seek(sit, true)
		w._bull.position += Vector3(sin(w._quad_yaw), 0.0, cos(w._quad_yaw)) * fwd
		if not bars:
			Ep2TownQuad.hands_on_bars(w._bull, null, 0.0)
		await get_tree().process_frame
	if sit >= 0.0:
		w._bull.anim.seek(sit, true)
	await get_tree().process_frame
	var sk: Skeleton3D = w._bull.skeleton
	for c in sk.get_children():
		if off != "" and c is SkeletonModifier3D and _hit(String(c.name), off):
			c.active = false
		print("M1 MOD %s %s active=%s" % [c.name, c.get_class(), c.get("active")])
	var res := {}
	var per := {}
	for c in sk.get_children():
		if c is SkeletonModifier3D:
			var nm: String = c.name
			c.modification_processed.connect(func():
				var ib2: Transform3D = w._bull.global_transform.affine_inverse()
				var hp2: Vector3 = ib2 * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hips")).origin)
				var hd2: Vector3 = ib2 * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin)
				var t2: Vector3 = hd2 - hp2
				per[nm] = rad_to_deg(atan2(t2.z, t2.y)))
	sk.skeleton_updated.connect(func():
		var ib: Transform3D = w._bull.global_transform.affine_inverse()
		var hp: Vector3 = ib * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hips")).origin)
		var hd: Vector3 = ib * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin)
		var tt: Vector3 = hd - hp
		res["p"] = rad_to_deg(atan2(tt.z, tt.y))
		var segs := ""
		var chain := ["Hips", "Spine02", "Spine01", "Spine", "neck", "Head"]
		for k in chain.size() - 1:
			var a0: Vector3 = ib * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(chain[k])).origin)
			var a1: Vector3 = ib * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(chain[k + 1])).origin)
			var d: Vector3 = a1 - a0
			segs += " %s->%s %.0f" % [chain[k], chain[k + 1], rad_to_deg(atan2(d.z, d.y))]
		res["s"] = segs)
	await get_tree().process_frame
	await get_tree().process_frame
	var an: AnimationPlayer = w._bull.anim
	print("M1 ANIM cur=%s assigned=%s pos=%.2f speed=%.2f playing=%s" % [an.current_animation, an.assigned_animation, an.current_animation_position, an.speed_scale, an.is_playing()])
	for n in w._bull.find_children("*", "AnimationMixer", true, false):
		print("M1 MIXER ", n.get_path(), " active=", n.active)
	print("M1 SEGS ", res.get("s", ""))
	print("M1 PER ", per)
	for bn in ["Hips", "Spine02", "Spine01", "Spine", "neck", "Head"]:
		var bi: int = sk.find_bone(bn)
		print("M1 BASEPOSE %s rot %s pos %s scl %s" % [bn, sk.get_bone_pose_rotation(bi).get_euler(), sk.get_bone_pose_position(bi), sk.get_bone_pose_scale(bi)])
	w.set_process(false)
	for c in sk.get_children():
		if c is SkeletonModifier3D:
			print("M1 MODSTATE ", c.name, " ", c.get_script().resource_path if c.get_script() else "")
	print("M1 FINAL_PITCH_ACTOR_DEG %.1f  bull rot %s scale %s" % [res.get("p", -999.0), w._bull.rotation_degrees, w._bull.scale])
	var names: PackedStringArray = []
	for b in sk.get_bone_count():
		names.append(sk.get_bone_name(b))
	print("M1 BONES ", ",".join(names.slice(0, 30)))
	var qx: Transform3D = w._quad.global_transform.orthonormalized()
	var inv := qx.affine_inverse()
	for bn in ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head", "LeftArm", "RightArm", "LeftHand", "RightHand"]:
		var i: int = sk.find_bone(bn)
		if i >= 0:
			print("M1 BONE %s %s" % [bn, inv * (sk.global_transform * sk.get_bone_global_pose(i).origin)])
	var hips: Vector3 = inv * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Hips")).origin)
	var head: Vector3 = inv * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("Head")).origin)
	var t: Vector3 = head - hips
	print("M1 TORSO_PITCH_DEG %.1f (0 = upright, + = forward)" % rad_to_deg(atan2(t.z, t.y)))
	var hold: Ep2BullHipFire = Ep2BullHipFire.of(w._bull)
	print("M1 ERR L %.3f R %.3f reachL %.2f reachR %.2f" % [hold.left_error, hold.right_error,
		Ep2BullHipFire._reach_m(sk, [sk.find_bone("LeftArm"), sk.find_bone("LeftForeArm"), sk.find_bone("LeftHand")], sk.global_transform),
		Ep2BullHipFire._reach_m(sk, [sk.find_bone("RightArm"), sk.find_bone("RightForeArm"), sk.find_bone("RightHand")], sk.global_transform)])
	if shot:
		var q: Node3D = w._quad
		var b: Transform3D = q.global_transform
		cam.current = true
		cam.near = 3.2
		cam.global_position = b * Vector3(-4.2, 2.1, 0.2)
		cam.look_at(b * Vector3(0, 1.9, -0.1), Vector3.UP)
		for i in 3:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out + "/side_%s_%s.png" % ["bars" if bars else "clip", str(sit)])
	get_tree().quit()


func _hit(n: String, off: String) -> bool:
	for o in off.split(","):
		if n.contains(o):
			return true
	return false
