extends Node
## Logan's Lake's hills from where he stands at the water, from the trail mouth and from the dock side. One PNG per view.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/lake_hills_shot.tscn -- out=DIR
const VIEWS := [["west", Vector3(-8.0, 0, 8.0), Vector3(-90.0, 24.0, 60.0)], ["south_west", Vector3(-6.0, 0, -8.0), Vector3(-110.0, 22.0, 20.0)],
	["east", Vector3(-6.0, 0, 6.0), Vector3(150.0, 14.0, 40.0)], ["north", Vector3(-6.0, 0, 20.0), Vector3(-60.0, 20.0, 170.0)]]


func _ready() -> void:
	var out := ".farm/lake_hills"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	get_viewport().disable_3d = true
	var lake: LogansLakeChamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
	add_child(lake)
	lake.setup()
	lake.set_physics_process(false)
	for i in 60: await get_tree().process_frame
	lake.set_process(false)
	for layer in lake.find_children("*", "CanvasLayer", true, false): (layer as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 75.0
	add_child(cam)
	get_viewport().disable_3d = false
	for v in VIEWS:
		var at: Vector3 = v[1]
		cam.position = at + Vector3(0, LogansLakeChamber.terrain_height(at.x, at.z) + 1.6, 0)
		cam.look_at(v[2])
		cam.make_current()
		for j in 4: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/lake_%s.png" % [out, v[0]])
		print("SHOT ", v[0])
	get_tree().quit()
