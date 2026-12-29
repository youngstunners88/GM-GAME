extends Node3D
## The Grand Hotel's five women side by side, dressed with the clips the game gives them: one picture per moment, stacked to a sheet.
## xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . res://tools/ep2_shots/ladies_motion_sheet.tscn -- <out.jpg> <yaw deg> <clip:t,clip:t...>
const CAST := [["hotel_window_garnet", 1.70], ["hotel_window_peacock", 1.70], ["hotel_window_violet", 1.70], ["hotel_scarlett", 1.68], ["hotel_daisy", 1.64]]


func _ready() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	get_window().size = Vector2i(1200, 460)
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
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(9, 3)
	add_child(floor_)
	var women: Array = []
	for i in CAST.size():
		var f := Ep2TownFolk.new()
		f.looping_clips.assign(["Idle", "Talk"])
		f.procedural_bob = false
		add_child(f)
		f.setup("res://src/episode2/extras/people/%s.glb" % CAST[i][0], CAST[i][1])
		f.position = Vector3((i - 2) * 1.12, 0, 0)
		f.rotation.y = deg_to_rad(float(a[1]))
		Ep2GrandHotel.teach(f, CAST[i][0])
		women.append(f)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 24.0
	cam.position = Vector3(0, 1.0, 5.4)
	cam.look_at(Vector3(0, 0.87, 0))
	var rows: Array = []
	for spec in a[2].split(","):
		var c: PackedStringArray = spec.split(":")
		for f in women:
			var clip: String = f.walk_clip if c[0] == "Walk" else c[0]
			f._clip = ""
			f.play_clip(clip)
			f.anim_player().seek(float(c[1]) * (f.anim_player().current_animation_length if c[0] == "Walk" else 1.0), true)
			f.anim_player().pause()
		for i in 3: await RenderingServer.frame_post_draw
		rows.append(get_viewport().get_texture().get_image())
	var sheet := Image.create(1200, 460 * rows.size(), false, rows[0].get_format())
	for i in rows.size():
		sheet.blit_rect(rows[i], Rect2i(0, 0, 1200, 460), Vector2i(0, 460 * i))
	sheet.save_jpg(a[0], 0.88)
	get_tree().quit()
