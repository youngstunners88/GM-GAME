extends Node3D
## One person's clips from the front and three-quarter, as the game plays them.
## godot --path . --fixed-fps 60 --rendering-driver opengl3 res://tools/ep2_shots/clip_sheet_shot.tscn -- <out dir> <people/model> <height> <rest|own> <wide> <clip:t,clip:t...> [stance clip]


func _ready() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	get_window().size = Vector2i(420, 620)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.35, 0.36, 0.4)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	sun.rotation = Vector3(-0.7, 0.5, 0.0)
	var f := Ep2TownFolk.new()
	f.looping_clips.assign(["Idle", "Talk", "Observe"])
	f.procedural_bob = false
	add_child(f)
	f.setup("res://src/episode2/extras/people/%s.glb" % a[1], float(a[2]))
	if a[3] != "own":
		print("INSTALLED ", Ep2TalkArms.install(f, a[3], float(a[4]), ["Idle", "Talk", "Greet", "Laugh", "Shift"], a[6] if a.size() > 6 else "Idle"))
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40.0
	var h: float = float(a[2])
	for spec in a[5].split(","):
		var c: PackedStringArray = spec.split(":")
		f.play_clip(c[0])
		f.anim_player().seek(float(c[1]), true)
		f.anim_player().pause()
		for v in [["f", 0.0], ["s", 0.9]]:
			cam.position = Vector3(sin(v[1]), 0.0, cos(v[1])) * h * 1.45 + Vector3.UP * h * 0.60
			cam.look_at(Vector3.UP * h * 0.58)
			for i in 3: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%s_%s_%s.jpg" % [a[0], a[1], c[0], c[1], v[0]], 0.9)
	get_tree().quit()
