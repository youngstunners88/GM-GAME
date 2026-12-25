extends Node
## Real-render stills of the woods' back: the painted headhouse walls, the way round it, the cliff and the fall.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --path . res://tools/ep2_shots/woods_rim_shot.tscn -- <outdir>
const VIEWS := [
	["back_wall", Vector3(1.5, 0, -20.5), Vector3(0, 3.0, -12.3)], ["side_wall", Vector3(14.5, 0, -8.8), Vector3(7.2, 3.0, -9.1)],
	["corner", Vector3(13.5, 0, -18.5), Vector3(4.0, 3.2, -9.0)], ["walk_round", Vector3(12.0, 0, 5.0), Vector3(8.0, 2.4, -9.0)],
	["front", Vector3(0.0, 0, 19.0), Vector3(0, 3.0, -4.0)], ["front_left", Vector3(-14.0, 0, 12.0), Vector3(-4, 3.0, -6.0)],
	["edge", Vector3(4.0, 0, -18.5), Vector3(6.0, -6.0, -40.0)], ["over", Vector3(-2.0, 0, -21.6), Vector3(-6.0, -20.0, -32.0)],
	["edge_along", Vector3(-24.0, 0, -20.0), Vector3(10.0, -3.0, -25.0)]]

func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "/tmp/rim"
	DirAccess.make_dir_recursive_absolute(out)
	var w: WoodsQuadChamber = (load("res://src/episode2/chamber/woods_quad.tscn") as PackedScene).instantiate()
	add_child(w)
	w.setup()
	w.set_physics_process(false)
	w._bull.position = Vector3(0.4, 0, 30)
	for v in VIEWS:
		_look(w, v[1], v[2])
		for i in 4:
			w.step(1.0 / 30.0)
			_look(w, v[1], v[2])
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
	# the drop itself: the face from a point in the air beside it, and what he sees going down
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 500.0
	add_child(cam)
	cam.look_at_from_position(Vector3(26, -8, -52), Vector3(-4, -14, -24))
	cam.make_current()
	await _still("%s/face.png" % out)
	cam.queue_free()
	_look(w, Vector3(3, 0, -22.0), Vector3(3, -6, -30))
	w._camera.make_current()
	w.set_move_input(Vector2(0, 1), false)
	for k in 3:
		for i in 22:
			w.step(1.0 / 30.0)
		await _still("%s/fall_%d.png" % [out, k])
	print("DRESSED ", w.rim.is_dressed())
	get_tree().quit()


func _still(path: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)


func _look(w: WoodsQuadChamber, at: Vector3, to: Vector3) -> void:
	w._player_pos = at
	w._prev_player = at
	var d: Vector3 = to - (at + Vector3(0, w.eye_height, 0))
	w._look_yaw = atan2(d.x, d.z)
	w._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
