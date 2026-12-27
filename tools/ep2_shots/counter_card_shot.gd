extends Node
## The counter's card pictures: each gun alone, broadside, muzzle to the left, 480 x 240 on a transparent ground, from the case's own models.
##   xvfb-run -a godot --rendering-driver opengl3 --path . res://tools/ep2_shots/counter_card_shot.tscn -- [out=<dir>] [only=<weapon id>]
const SS := 3                          # drawn this many times larger, then scaled down
const SIZE := Vector2i(480, 240)


func _ready() -> void:
	var out: String = ""
	var only: String = ""
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=", true, 1)
		match kv[0]:
			"out": out = kv[1]
			"only": only = kv[1]
	var vp := SubViewport.new()
	vp.size = SIZE * SS
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.92, 0.95)
	env.ambient_light_energy = 0.9
	var sky := Sky.new()                 # nothing of it is drawn: the metal needs something to reflect
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.95, 0.95, 0.95)
	sky_mat.sky_horizon_color = Color(0.85, 0.82, 0.76)
	sky_mat.ground_horizon_color = Color(0.6, 0.56, 0.5)
	sky_mat.ground_bottom_color = Color(0.3, 0.27, 0.24)
	sky.sky_material = sky_mat
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	we.environment = env
	vp.add_child(we)
	for spec in [[Vector3(-0.7, PI * 0.5 - 0.5, 0.0), 1.5], [Vector3(-0.2, PI * 0.5 + 0.8, 0.0), 0.7]]:
		var sun := DirectionalLight3D.new()
		sun.rotation = spec[0]
		sun.light_energy = spec[1]
		vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.05
	cam.far = 12.0
	vp.add_child(cam)
	cam.current = true
	var shop := Ep2ArmoryShop.new()
	for id in Ep2ArmoryShop.CARD_ART:
		if only != "" and only != id:
			continue
		var piece: Node3D = shop._showcase_model(id)
		Ep2ArmoryRacks.make_solid(piece)
		vp.add_child(piece)
		var bb: AABB = Ep2ArmoryShop._bounds(piece)
		cam.look_at_from_position(bb.get_center() + Vector3(5.0, 0.6, 0.0), bb.get_center())
		cam.size = bb.size.length() * 1.2
		for pass_no in 2:                    # fitted to the pixels really drawn
			for i in 6:
				await RenderingServer.frame_post_draw
			var px: float = cam.size / float(vp.size.y)
			var used: Rect2i = vp.get_texture().get_image().get_used_rect()
			var off: Vector2 = Vector2(used.get_center()) - Vector2(vp.size) * 0.5
			cam.global_position += (cam.global_basis.x * off.x - cam.global_basis.y * off.y) * px
			cam.size = maxf(used.size.y * 1.3, used.size.x * 0.5 * 1.05) * px      # a tall pistol keeps clear of the name over it
		for i in 6:
			await RenderingServer.frame_post_draw
		var img: Image = vp.get_texture().get_image()
		img.resize(SIZE.x, SIZE.y, Image.INTERPOLATE_LANCZOS)
		var path: String = str(Ep2ArmoryShop.CARD_ART[id])
		if out != "":
			path = out.path_join(path.get_file())
		img.save_png(path)
		print("CARD ", id, " ", path, " ", bb.size)
		piece.queue_free()
		await get_tree().process_frame
	shop.free()
	print("CARDS_DONE")
	get_tree().quit()
