extends Node3D
## The certificate men's open hand ("your papers"), front and side, at rest and fully out. Prints the arm's bone lines.
##   xvfb-run -a -s "-screen 0 960x540x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility \
##       --path . res://tools/ep2_shots/ask_hand_shot.tscn -- out=.farm/ask_hand

var _out := ".farm/ask_hand"


func _shot(name: String) -> void:
	for j in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("SHOT ", name)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	Ep2Extras.start(self)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.5, 0.55, 0.6)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	add_child(sun)
	var men: Array = []
	var x := -0.9
	for path in [Ep2Extras.CHECKER_A, Ep2Extras.CHECKER_B]:
		for i in 2:
			var f := Ep2TownFolk.new()
			f.looping_clips.assign(["Idle", "Talk"])
			add_child(f)
			f.setup(path, 1.78)
			f.place(Vector3(x, 0, 0))
			f.face_point(Vector3(x, 0, 5))
			f.rotation.y = f.facing
			f.hold_clip("Idle")
			if i == 1:
				var h := Ep2AskHand.add_to(f)
				if h != null:
					h.ask(100.0)
				else:
					print("NO_ARM ", path)
			men.append(f)
			x += 0.9 if i == 0 else 1.2
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 40
	for k in 90:
		for m in men:
			(m as Ep2TownFolk).step(1.0 / 60.0)
		await get_tree().process_frame
	cam.global_position = Vector3(0.6, 1.3, 6.0)
	cam.look_at(Vector3(0.6, 1.1, 0), Vector3.UP)
	await _shot("front")
	cam.global_position = Vector3(7.0, 1.3, 1.0)
	cam.look_at(Vector3(0.6, 1.1, 0.5), Vector3.UP)
	await _shot("side")
	for m in men:
		for sk in (m as Node).find_children("*", "Skeleton3D", true, false):
			var arm: PackedInt32Array = Ep2AskHand.find_arm(sk)
			if arm.size() == 3:
				var g := func(i: int) -> Vector3: return (sk as Skeleton3D).global_transform * (sk as Skeleton3D).get_bone_global_pose(i).origin
				print("%s upper=%s fore=%s" % [(m as Node).name, ((g.call(arm[1]) as Vector3) - g.call(arm[0])).normalized(), ((g.call(arm[2]) as Vector3) - g.call(arm[1])).normalized()])
	get_tree().quit()
