extends Node
## The town from Lil Blunt's eye at any spot: godot --path . --rendering-driver opengl3 res://tools/ep2_shots/street_stand_shot.tscn -- <dir> <name>,<x>,<z>,<look x>,<look y>,<look z> ...


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(args[0])
	get_window().size = Vector2i(1280, 720)
	var c: GoldTownChamber = (load("res://src/episode2/chamber/gold_town.tscn") as PackedScene).instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	await get_tree().process_frame
	for i in range(1, args.size()):
		var a: PackedStringArray = args[i].split(",")
		var at := Vector3(float(a[1]), 0.0, float(a[2]))
		var to := Vector3(float(a[3]), float(a[4]), float(a[5]))
		for f in 12:
			c._player_pos = at
			c._look_yaw = atan2(to.x - at.x, to.z - at.z)
			c._look_pitch = atan2(to.y - 1.6, Vector2(to.x - at.x, to.z - at.z).length())
			c.step(1.0 / 60.0)
			await get_tree().process_frame
		for f in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [args[0], a[0]], 0.9)
	print("STREET_STAND_DONE")
	get_tree().quit()
