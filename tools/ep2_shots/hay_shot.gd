extends Node
## The pasture on the way to Dude: the hay heap and the bales, close.   -- out=<dir>
func _ready() -> void:
	var out := ".farm/pasture"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	var sun := DirectionalLight3D.new()
	add_child(world)
	add_child(sun)
	Ep2GoldTown.apply_desert_grade(world.environment, sun, 1.0)
	var show := Ep2UfoAbduction.new()
	show.position = Ep2UfoAbduction.COW_AT
	add_child(show)
	if show.find_child("Pasture", true, false) == null: show.build_pasture()
	var cam := Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	cam.current = true
	for view in [["heap", Ep2UfoAbduction.HAY_PILE_AT, Vector3(-2.4, 1.3, 2.2)], ["bales", Ep2UfoAbduction.HAY_BALES[0][0], Vector3(1.4, 1.2, -2.6)]]:
		cam.global_position = (view[1] as Vector3) + (view[2] as Vector3)
		cam.look_at((view[1] as Vector3) + Vector3(0.0, 0.3, 0.0))
		for i in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, view[0]])
	get_tree().quit()
