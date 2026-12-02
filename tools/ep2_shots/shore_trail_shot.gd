extends Node
## New Fixes C6: the shore trail from the player's eye with the HUD hidden - at the trail head beside Logan, part-way up the climb, and
## looking back down from the overlook - each with the trail hidden ("before", as master was) and shown ("after").
##   godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/shore_trail_shot.tscn -- out=<dir>
var _out := ".farm/shore_trail"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	var c: LogansLakeChamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate() as LogansLakeChamber
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(Ep2ArmoryState.post_hideout())
	c.setup(0, [], 0)
	c.set_process(false)
	for layer in c.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false                 # the HUD hidden: the path must read on its own
	var trail: Node3D = c.find_child("ShoreTrail", true, false) as Node3D
	var stones: Node3D = c.find_child("ShoreTrailStones", true, false) as Node3D
	var cam := Camera3D.new()
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	var eye := func(z: float) -> Vector3: return Vector3(Ep2LakeShorePath.center_x(z), Ep2LakeLandform.path_height(z) + 1.6, z)
	var views: Array = [["1_trail_head", eye.call(2.0), eye.call(30.0) + Vector3(0, -1.2, 0)],
		["2_mid_climb", eye.call(38.0), eye.call(62.0) + Vector3(0, -0.6, 0)],
		["3_from_overlook", eye.call(62.0), eye.call(20.0) + Vector3(0, -1.6, 0)]]
	for shown in [false, true]:
		trail.visible = shown
		stones.visible = shown
		for v in views:
			cam.global_position = v[1]
			cam.look_at(v[2], Vector3.UP)
			for j in 6:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, v[0], "after" if shown else "before"])
	print("SHORE_TRAIL_SHOT_DONE ", _out)
	get_tree().quit()
