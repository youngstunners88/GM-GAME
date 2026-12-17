extends Node
## R2 (founder 2026-12-17: "We need to see the original cows on the way past Dude's ranch with Inferno ... There should also be a patch
## of grass and some hay."): the ride-in room (WoodsQuadChamber, Inferno driving) as the player sees it from the road past Dude's,
## before any UFO. Three eyes along the road, looking toward the pasture west of it, plus one close-up.
##   xvfb-run -a -s "-screen 0 1280x720x24" <godot> --rendering-method gl_compatibility --resolution 1280x720 \
##       --path . res://tools/ep2_shots/r2_ride_in_cows_shot.tscn -- out=docs/captures/r1-2026-12-17
const UFO = preload("res://src/episode2/actors/ep2_ufo_abduction.gd")


func _ready() -> void:
	var out := ".farm/r2"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	GameManager.ep2_ufo_cow_done = false
	var w: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(w)
	w.setup(0, [], 0)
	for i in 20:
		await get_tree().process_frame
	w._riding = false
	var target: Vector3 = UFO.PASTURE_AT + Vector3(0.0, 1.0, 0.0)
	# [name, eye, look-at]: riding up the road looking ahead (as Inferno drives), then turned toward the pasture, then near it
	var eyes: Array = [["ahead_1240", Vector3(9.0, 0.0, 1240.0), Vector3(4.0, 1.0, 1330.0)],
		["ahead_1262", Vector3(7.5, 0.0, 1262.0), Vector3(-6.0, 1.0, 1330.0)],
		["toward_1285", Vector3(6.5, 0.0, 1285.0), target],
		["close", Vector3(-8.0, 0.0, 1288.0), target]]
	for e in eyes:
		var p: Vector3 = e[1]
		w._player_pos = p
		var d: Vector3 = (e[2] as Vector3) - (p + Vector3(0.0, w.eye_height, 0.0))
		w._look_yaw = atan2(d.x, d.z)
		w._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
		for i in 12:
			w._update_camera(0.0)
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/r2_ride_in_%s.png" % [out, e[0]])
	print("R2_SHOT done")
	get_tree().quit()
