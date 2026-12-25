extends Node
## Inferno and the rifle on the quad's handlebar mount: sitting down with it and laying it there, riding, and shooting ahead and to his
## right, from beside the moving quad and over his right shoulder.
##   godot --rendering-method gl_compatibility res://tools/ep2_shots/ride_fire_shot.tscn -- out=<dir> [ride=1 skips the sitting down]
const WOODS := preload("res://src/episode2/chamber/woods_quad.tscn")
const DT := 1.0 / 60.0


func _ready() -> void:
	var out := ".farm/ride_fire"
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2 and kv[0] == "out": out = kv[1]
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1280, 720)
	var w: WoodsQuadChamber = WOODS.instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.set_physics_process(false)
	w.debug_invulnerable = true
	await get_tree().process_frame
	get_viewport().disable_3d = true        # nothing is drawn between the pictures
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	var hero: Ep2BullHero = w._bull.get_node_or_null("BullHero") as Ep2BullHero
	var hold: Ep2BullHipFire = Ep2BullHipFire.of(w._bull)
	if not OS.get_cmdline_user_args().has("ride=1"):
		# the mount: he sits down with the rifle in both hands and lays it on the mount
		w._bull.position = w.QUAD_POS + Vector3(1.4, 0.0, 0.0)
		for i in 30:
			w.step(DT)
			await get_tree().process_frame
		w._bull_swing_on()
		var mtook: Dictionary = {}
		for i in 150:
			w.step(DT)
			await get_tree().process_frame
			if hold.bars >= 0.999 and hold.ride_left >= 0.85 and not mtook.has("a"):
				mtook.a = true
				await _snap(w, cam, out, "m_a_sat_carry")
			if hold.bars >= 0.999 and hold.ride_draw > 0.4 and hold.ride_draw < 0.55 and not mtook.has("b"):
				mtook.b = true
				await _snap(w, cam, out, "m_b_stowing")
			if hold.bars >= 0.999 and hero.ride_state == hero.RideShot.IDLE and mtook.has("b") and not mtook.has("c"):
				mtook.c = true
				await _snap(w, cam, out, "m_c_stowed")
	w._beat = w.Beat.RIDE
	w._begin_ride()
	w._bull_ride_cd = 1e9
	for i in 240:
		w.step(DT)
		await get_tree().process_frame
	await _snap(w, cam, out, "0_ride")
	for ahead in [false, true]:
		var f := Vector3(sin(w._quad_yaw), 0.0, cos(w._quad_yaw))
		var lft := Vector3(f.z, 0.0, -f.x)
		var off: Vector3 = (f * 20.0 + lft * 4.0) if ahead else (f * 7.0 - lft * 8.0)
		hero.ride_shoot(w._bull.position + off + Vector3.UP * 1.2)
		var tag: String = "2_ahead" if ahead else "1_side"
		var took: Dictionary = {}
		for i in 240:
			hero.ride_target = w._bull.position + off + Vector3.UP * 1.2
			w.step(DT)
			await get_tree().process_frame
			if hold.ride_draw >= 0.45 and hold.ride_draw < 0.6 and not took.has("draw"):
				took.draw = true
				await _snap(w, cam, out, tag + "_b_draw")
			if hero.take_ride_shot():
				hero.fire_at(hero.ride_target)
				await _snap(w, cam, out, tag + "_c_fire")
			if not hero.ride_busy():
				break
		for i in 60:
			w.step(DT)
			await get_tree().process_frame
	print("@@ride_fire done")
	get_tree().quit(0)


func _snap(w: WoodsQuadChamber, cam: Camera3D, out: String, tag: String) -> void:
	var b: Transform3D = w._quad.global_transform
	var f: Vector3 = b.basis.z.normalized()
	var l: Vector3 = b.basis.x.normalized()
	var mid: Vector3 = b * Vector3(0.0, 1.9, -0.2)
	var views: Dictionary = {
		"right": [mid - l * 3.4 + f * 0.6 + Vector3.UP * 0.3, mid + f * 0.2],
		"mount": [b * Vector3(-1.55, 2.25, 1.75), b * Vector3(-0.55, 1.68, 0.70)],
		"front34": [mid + f * 3.6 - l * 2.2 + Vector3.UP * 0.4, mid],
		"over": [b * Vector3(-0.9, 3.2, -2.4), b * Vector3(-0.3, 1.8, 1.2)],
	}
	get_viewport().disable_3d = false
	for v in views:
		cam.global_position = views[v][0]
		cam.look_at(views[v][1], Vector3.UP)
		cam.current = true
		for i in 2: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, tag, v])
	get_viewport().disable_3d = true
