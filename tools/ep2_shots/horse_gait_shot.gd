extends Node
## The ranch horse in every gait, from the side on a marked floor: eight moments of one stride per pace, in one strip.
##   xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --path . res://tools/ep2_shots/horse_gait_shot.tscn -- out=<dir> [old=1]
## old=1 draws the walk clip at pace / 1.9 for every pace (the BEFORE strips).
const GAIT := preload("res://src/episode2/actors/ep2_horse_gait.gd")


func _ready() -> void:
	var out := ".farm/horse_gait"
	var old := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a == "old=1": old = true
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(480, 360)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.68, 0.74)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.6
	add_child(we)
	for i in 90:
		var tile := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.5, 0.02, 4.0)
		tile.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.72, 0.60, 0.42) if i % 2 == 0 else Color(0.50, 0.40, 0.27)
		tile.material_override = mat
		tile.position = Vector3(i * 0.5 - 4.0, -0.01, 0.0)
		add_child(tile)
	var horse: Node3D = (load("res://src/episode2/assets/town/horse.glb") as PackedScene).instantiate()
	add_child(horse)
	var anim: AnimationPlayer = horse.find_children("*", "AnimationPlayer", true, false)[0]
	for clip in anim.get_animation_list():
		anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	var cam := Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	cam.make_current()
	for speed in [0.8, 2.0, 3.6, 7.0]:
		horse.position = Vector3.ZERO
		var strip := Image.create(480 * 4, 360 * 2, false, Image.FORMAT_RGB8)
		for k in 9:
			if old:
				anim.play("horse_walk")
				anim.speed_scale = clampf(speed / 1.9, 0.1, 3.8)
			else:
				GAIT.drive(anim, speed, 0.0)
			if k == 8:
				break
			var stride: float = anim.current_animation_length / anim.speed_scale
			var steps: int = maxi(1, roundi(stride / 8.0 * 60.0))
			for i in steps:
				horse.position.x += speed / 60.0
				anim.advance(1.0 / 60.0)
			cam.look_at_from_position(Vector3(horse.position.x - 0.1, 1.15, 4.6), Vector3(horse.position.x - 0.1, 0.95, 0.0))
			anim.speed_scale = 0.0
			for i in 3: await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img: Image = get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			strip.blit_rect(img, Rect2i(0, 0, 480, 360), Vector2i(480 * (k % 4), 360 * (k / 4)))
		strip.save_jpg("%s/%s_%.1f.jpg" % [out, "old" if old else "new", speed], 0.88)
		print("horse gait strip ", speed, " ", anim.current_animation)
	get_tree().quit()
