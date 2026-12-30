extends Node3D
## The farmer and his donkey cart on a bare floor: the drive, the climb down, the brushing and the greeting, one picture per moment, stacked.
## xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . res://tools/ep2_shots/farmer_groom_shot.tscn -- <out.jpg> <seconds parked,...> [near=<s>] [cam=x,y,z] [at=x,y,z]


func _ready() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	get_window().size = Vector2i(900, 520)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.6, 0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation = Vector3(-0.8, 0.9, 0.0)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	(ground.mesh as PlaneMesh).size = Vector2(12, 12)
	add_child(ground)
	var cart := Ep2RoadCart.new()
	add_child(cart)
	await cart.build("", 1.0)
	var eye := Vector3(3.4, 1.5, 3.0)
	var at := Vector3(0.0, 1.0, 0.6)
	var near := INF
	for s in a:
		if s.begins_with("cam="): eye = _vec(s)
		if s.begins_with("at="): at = _vec(s)
		if s.begins_with("near="): near = float(s.substr(5))
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 50.0
	cam.position = eye
	cam.look_at(at)
	var rows: Array = []
	var t := 0.0
	for spec in a[1].split(","):
		var to: float = float(spec)
		if to < 0.0:
			cart.advance_motion(0.3, 0.7)
		else:
			cart.drink_at_trough = true
			cart.parked = true
			while t < to:
				if cart.has_method("attend"): cart.call("attend", 1.0 / 30.0, Vector3(3.0, 0.0, 2.6) if t > near else Vector3.INF)
				cart.advance_motion(1.0 / 30.0, 0.0)
				t += 1.0 / 30.0
		for i in 3: await RenderingServer.frame_post_draw
		rows.append(get_viewport().get_texture().get_image())
	var sheet := Image.create(900, 520 * rows.size(), false, rows[0].get_format())
	for i in rows.size(): sheet.blit_rect(rows[i], Rect2i(0, 0, 900, 520), Vector2i(0, 520 * i))
	sheet.save_jpg(a[0], 0.88)
	get_tree().quit()


func _vec(s: String) -> Vector3:
	var p: PackedStringArray = s.split("=")[1].split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))
