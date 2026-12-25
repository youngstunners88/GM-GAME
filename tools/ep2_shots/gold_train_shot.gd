extends Node
## The GoldMine train in the town's own light, in the real Compatibility renderer.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tools/ep2_shots/gold_train_shot.tscn -- out=.farm/goldtrain day=2888
var _out := ".farm/goldtrain"
var _day: int = 288


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("day="):
			_day = int(a.substr(4))
	DirAccess.make_dir_recursive_absolute(_out)
	var world := Node3D.new()
	add_child(world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	world.add_child(sun)
	Ep2GoldTown.apply_desert_grade(env.environment, sun, 1.0)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	ground.mesh = pm
	ground.material_override = Ep2GoldTown.desert_ground_mat()
	ground.position = Vector3(0, 0, 1450)
	world.add_child(ground)
	Ep2TownLife._next_train = Ep2GoldTrain.DAYS.find(_day)
	Ep2GoldTown.build(world, false)
	var life: Ep2TownLife = world.find_child("TownLife", true, false) as Ep2TownLife
	var cam := Camera3D.new()
	cam.far = 900.0
	world.add_child(cam)
	cam.current = true
	life._wait = 0.0
	life._process(0.016)
	life._train_x = 37.0
	while life._train_x > 2.0:                       # the plume is laid down in real time behind the moving funnel
		await get_tree().process_frame
	life.set_process(false)
	life._smoke.speed_scale = 0.0
	var z: float = Ep2GoldTown.TRACK_Z
	var shots: Array = [
		["street", Vector3(14.0, 1.6, 1488.0), Vector3(6.0, 3.0, z), 78.0],
		["bank", Vector3(18.0, 1.7, 1504.0), Vector3(16.0, 3.0, z), 70.0],
		["engine", Vector3(-9.5, 2.6, z - 9.0), Vector3(1.5, 2.3, z), 55.0],
		["cars", Vector3(20.0, 2.6, z - 13.0), Vector3(20.0, 2.4, z), 70.0],
		["front", Vector3(-11.5, 2.2, z - 3.0), Vector3(-3.0, 2.3, z), 50.0],
		["bridge", Vector3(-22.0, 7.6, z - 6.0), Vector3(12.0, 1.5, z), 70.0],
		["whole", Vector3(60.0, 14.0, z - 95.0), Vector3(60.0, 2.0, z), 80.0],
		["under_bridge", Vector3(78.0, 3.2, z - 13.0), Vector3(96.0, 4.2, z), 60.0],
		["arrival", Vector3(14.0, 1.6, 1488.0), Vector3(150.0, 3.0, z), 78.0],
	]
	for s in shots:
		if s[0] == "under_bridge":
			life._train.position.x = 100.5
		elif s[0] == "arrival":
			life._train.position.x = Ep2TownLife.TRAIN_FROM_X
		cam.position = s[1]
		cam.fov = s[3]
		cam.look_at(s[2], Vector3.UP)
		for i in 2:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, s[0]])
		print("GOLD_TRAIN_SHOT ", s[0], " draws=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" tris=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
