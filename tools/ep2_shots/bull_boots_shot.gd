extends Node3D
## Inferno walking past a side camera on a plain floor: eight moments of one stride in a strip.
##   xvfb-run -a godot --rendering-method gl_compatibility --resolution 480x720 --path . res://tools/ep2_shots/bull_boots_shot.tscn -- out=<file.png> [old] [speed=2.2] [from=6.0,1.3,0.6: where the camera stands beside him]
func _ready() -> void:
	var out := "user://bull_boots.png"
	var speed := 2.2
	var old := false
	var from := Vector3(6.0, 1.3, 0.6)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("speed="): speed = float(a.substr(6))
		if a == "old": old = true
		if a.begins_with("from="):
			var v: PackedFloat64Array = a.substr(5).split_floats(",")
			from = Vector3(v[0], v[1], v[2])
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.48, 0.52)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 40, 0)
	sun.shadow_enabled = true
	add_child(sun)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	floor_mesh.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.52, 0.38)
	floor_mesh.material_override = mat
	add_child(floor_mesh)
	var b := Ep2Actor.new()
	add_child(b)
	b.setup(SmeltingFacilityChamber.BULL_RIG_MODEL, SmeltingFacilityChamber.BULL_RIG_H, SmeltingFacilityChamber.BULL_HEIGHT,
		{"walk": SmeltingFacilityChamber.BULL_WALK_CLIP, "run": SmeltingFacilityChamber.BULL_RUN_CLIP}, ["Idle_02"])
	if not old:
		Ep2BullGait.install(b)
	Ep2Interlude._fix_bull_materials(b.model)
	Ep2BullHero.dress(b)
	b.idle_clip = "Idle_02"
	b.play("Idle_02", 1.0, 0.0)
	var cam := Camera3D.new()
	cam.fov = 36.0
	add_child(cam)
	b.walk_to(Vector3(0, 0, 25), speed)
	RenderingServer.render_loop_enabled = false       # needs --fixed-fps; nothing here uses GPU particles
	for i in 90:
		b.step(1.0 / 60.0)
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	var strip: Image = null
	for k in 8:
		for i in 8: b.step(1.0 / 60.0)
		cam.look_at_from_position(b.position + from, b.position + Vector3(0, 1.35, 0.1))
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im: Image = get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		if strip == null: strip = Image.create(im.get_width() * 8, im.get_height(), false, Image.FORMAT_RGB8)
		strip.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(im.get_width() * k, 0))
	strip.save_png(out)
	print("BULL_BOOTS strip ", out)
	get_tree().quit()
