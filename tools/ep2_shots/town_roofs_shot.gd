extends Node
## New Fixes C1 (founder 2026-11-29, images 07-09): closed roofs. The Treasury's doorway looked up at from the step (image07: sky above
## the doors), the backs and gables from the side lanes on both rows (image08/09), and the street from above.
##   godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/town_roofs_shot.tscn -- out=<dir>
var _out := ".farm/town_roofs"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	town.set_process(false)
	var cam := Camera3D.new()
	cam.fov = 75.0
	add_child(cam)
	cam.current = true
	var L := func(piece: String, p: Vector3) -> Vector3: return Ep2GoldTown.local_to_world(piece, p)
	var views: Array = [
		["treasury_door_up", L.call("Bldg_Treasury", Vector3(0.0, 1.5, 0.9)), L.call("Bldg_Treasury", Vector3(0.0, 3.6, -1.0))],
		["treasury_back", L.call("Bldg_Treasury", Vector3(-7.0, 4.0, -19.0)), L.call("Bldg_Treasury", Vector3(0.0, 7.5, -6.0))],
		["right_row_back_lane", Vector3(24.0, 1.7, 1405.0), Vector3(16.0, 7.0, 1430.0)],
		["left_row_back_lane", Vector3(-24.0, 1.7, 1405.0), Vector3(-16.0, 7.0, 1430.0)],
		["left_row_from_lane_image08", Vector3(-34.0, 1.7, 1452.0), Vector3(-16.0, 6.5, 1430.0)],
		["armory_side_lane", L.call("Bldg_Armory", Vector3(-13.0, 2.0, 6.0)), L.call("Bldg_Armory", Vector3(0.0, 8.0, -5.0))],
		["armory_back", L.call("Bldg_Armory", Vector3(9.0, 3.0, -22.0)), L.call("Bldg_Armory", Vector3(0.0, 8.0, -6.0))],
		["armory_above", L.call("Bldg_Armory", Vector3(14.0, 18.0, 8.0)), L.call("Bldg_Armory", Vector3(0.0, 7.5, -6.0))],
		["windows_left_row_back_image09", Vector3(-22.0, 1.7, 1419.0), Vector3(-13.0, 2.4, 1430.0)],
		["windows_right_row_side", Vector3(18.0, 1.7, 1442.0), Vector3(12.0, 2.6, 1430.0)],
		["windows_street_front", Vector3(-2.0, 1.7, 1440.0), Vector3(-9.0, 2.6, 1430.0)],
		["street_above", Vector3(0.0, 26.0, 1400.0), Vector3(0.0, 4.0, 1432.0)],
	]
	for v in views:
		cam.global_position = v[1]
		cam.look_at(v[2], Vector3.UP)
		for j in 6:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, v[0]])
	print("TOWN_ROOFS_SHOT_DONE ", _out)
	get_tree().quit()
