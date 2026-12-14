extends Node
## Pack trim proof (2026-12-14): the three Chill Bud patch plants (grove, tree, frost) side by side under a fixed sun, so a capture
## taken before and after they share ONE PurpleHaze_Foliage material (purple_haze_foliage.tres) can be compared pixel for pixel.
##   xvfb-run -a ... --rendering-method gl_compatibility --path . res://tools/ep2_shots/purple_haze_dedupe_shot.tscn -- out=<png>
func _ready() -> void:
	var out := ".farm/purple_haze.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.55, 0.65)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	add_child(sun)
	var x := -3.0
	for p in [Ep2Extras.PATCH_GROVE, Ep2Extras.PATCH_TREE, Ep2Extras.PATCH_FROST]:
		var n: Node3D = (load(p) as PackedScene).instantiate()
		n.position = Vector3(x, 0, 0)
		add_child(n)
		x += 3.0
	var cam := Camera3D.new()
	cam.position = Vector3(0, 2.2, 7.5)
	add_child(cam)
	cam.look_at(Vector3(0, 1.4, 0))
	cam.make_current()
	for _i in 8: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	print("SHOT ", out)
	get_tree().quit()
