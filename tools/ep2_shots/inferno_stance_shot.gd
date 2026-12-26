extends Node3D
## Inferno at ease with his rifle, on a plain ground, beside the founder's picture (artifacts are compared by eye).
##   xvfb-run godot --rendering-driver opengl3 --path . res://tools/ep2_shots/inferno_stance_shot.tscn -- out=<dir> [turn= cant= pole=x,y,z]
func _ready() -> void:
	var out := ".farm/stance"
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=")
		match kv[0]:
			"out": out = kv[1]
			"turn": Ep2BullHipFire.stance_turn = float(kv[1])
			"cant": Ep2BullHipFire.stance_cant = float(kv[1])
			"pole":
				var v := kv[1].split_floats(",")
				Ep2BullHipFire.stance_pole = Vector3(v[0], v[1], v[2])
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.85, 0.84, 0.82)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.9
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, 25.0, 0.0)
	add_child(sun)
	var bull := Ep2Actor.new()
	add_child(bull)
	bull.setup(SmeltingFacilityChamber.BULL_RIG_MODEL, 2.4, 2.9, {}, [SmeltingFacilityChamber.BULL_IDLE])
	bull.idle_clip = SmeltingFacilityChamber.BULL_IDLE
	bull.play(bull.idle_clip, 1.0, 0.0)
	var hero := Ep2BullHero.dress(bull)
	hero.at_ease = true
	for i in 90:
		bull.step(1.0 / 60.0)
		await get_tree().process_frame
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	for view in [["front", Vector3(-0.9, 1.45, 4.4), Vector3(0.15, 1.3, 0)], ["left", Vector3(4.2, 1.5, 1.2), Vector3(0.1, 1.3, 0)], ["hand", Vector3(0.9, 1.5, 2.0), Vector3(0.55, 1.35, 0.3)],
			["right", Vector3(-3.6, 1.5, 2.2), Vector3(0.1, 1.3, 0)]]:
		cam.look_at_from_position(view[1], view[2])
		RenderingServer.render_loop_enabled = true
		for f in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, view[0]], 0.9)
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
