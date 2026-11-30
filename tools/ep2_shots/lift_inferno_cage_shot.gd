extends Node
## B4 (founder 2026-11-29, image02: "Why is Inferno standing outside elevator slightly"): Inferno in the cage by the lever through the ride,
## from inside the cage looking at his corner and the left bars, at the lever pull and mid-rise. Prints the beat and his position.
##   godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/lift_inferno_cage_shot.tscn -- out=<dir> tag=<before|after>
var _out := ".farm/lift_inferno_cage"
var _tag := "after"


func _save(name: String) -> void:
	for j in 5:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, _tag, name])


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a.begins_with("tag="): _tag = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	var lift: MineLiftChamber = load("res://src/episode2/chamber/mine_lift.tscn").instantiate()
	add_child(lift)
	lift.setup()
	lift.set_process(false)
	lift.set_physics_process(false)
	await get_tree().process_frame
	lift._player_pos = Vector3(0.55, lift._player_pos.y, -0.35)      # Lil Blunt aboard, front-right of the cage
	var cam := Camera3D.new()
	cam.fov = 85.0
	add_child(cam)
	var shots: Array = [["1_lever", "LEVER", 1.2], ["2_rise", "RISE", 3.0]]
	var k := 0
	for i in 60 * 40:
		lift.step(1.0 / 60.0)
		await get_tree().process_frame
		if k >= shots.size():
			break
		var want: Array = shots[k]
		if lift.get_beat_name() == str(want[1]):
			want[2] = float(want[2]) - 1.0 / 60.0
			if float(want[2]) <= 0.0:
				var bull: Node3D = lift.get_bull()
				var b: Vector3 = bull.global_position
				cam.current = true
				# from inside the cage, front-right, looking at his corner and the left bars
				cam.global_position = b + Vector3(1.45, 1.75, -1.9)
				cam.look_at(b + Vector3(-0.55, 0.75, 0.2), Vector3.UP)
				print("LIFTCAGE %s %s beat %s inferno %s" % [_tag, str(want[0]), lift.get_beat_name(), str(bull.position.snapped(Vector3.ONE * 0.01))])
				await _save(str(want[0]))
				k += 1
	get_tree().quit()
