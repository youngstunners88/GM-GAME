extends Node
## Inferno's shot at Hattie as Lil Blunt sees it: before, the round in the air, and after with its words on the screen.
##   xvfb-run -a godot --fixed-fps 60 --rendering-driver opengl3 --path . res://tools/ep2_shots/inferno_kill_shot.tscn -- out=<dir>
func _ready() -> void:
	var out := ".farm/inferno_kill"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1280, 720)
	var w: WoodsQuadChamber = (load("res://src/episode2/chamber/woods_quad.tscn") as PackedScene).instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.debug_invulnerable = true
	w.set_physics_process(false)
	w.set_process(false)
	var hattie: Ep2BearBrain = w.get_bear("Hattie")
	var her: Vector3 = hattie.actor.position
	for k in 72:
		var a: float = TAU * k / 72.0
		var d := Vector3(sin(a), 0.0, cos(a))
		var at: Vector3 = her + d * 15.0
		var by: Vector3 = at - d * 3.0 + d.cross(Vector3.UP) * -1.7
		w._player_pos = at
		w._look_yaw = atan2(-d.x, -d.z)
		if w._bear_in_his_sight(hattie) and not w._los_blocked(Vector2(by.x, by.z), Vector2(her.x, her.z)):
			w._bull.position = by
			break
	w._look_yaw = atan2(her.x - w._player_pos.x, her.z - w._player_pos.z)
	w._bull.face_point(her)
	for i in 90:
		w._bull_fire_cd = 9.0
		w._player_vel = Vector3.ZERO
		w.step(1.0 / 60.0)
	await _grab(out, "1_before")
	hattie.alarm(w._player_pos)
	w._bull_fire_cd = 0.0
	RenderingServer.render_loop_enabled = false                     # needs --fixed-fps; drawn again for each picture
	for i in 60 * 40:
		hattie._hit_t = 0.5                                       # she holds still for the picture
		w.step(1.0 / 60.0)
		await get_tree().process_frame
		if hattie.is_dead():
			break
	await _grab(out, "2_the_round")
	RenderingServer.render_loop_enabled = false
	for i in 240:
		w.step(1.0 / 60.0)
		await get_tree().process_frame
	await _grab(out, "3_after")
	print("INFERNO_KILL_SHOT done")
	get_tree().quit()


func _grab(out: String, label: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, label])
