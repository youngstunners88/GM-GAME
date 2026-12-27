extends Node
## Pictures of the magic skateboard on a Blaze Rush course: waiting, picked up, over the gap, popped, coming down.
##   godot --rendering-method gl_compatibility --path . res://tools/blaze_shots/board_shot.tscn -- out=<dir> level=<1|2|3>
func _ready() -> void:
	var out := ".farm/board"
	var level := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("level="): level = int(a.substr(6))
	DirAccess.make_dir_recursive_absolute(out)
	GameManager.dash_return = {"level_index": level}
	var run: Node = load("res://src/dashmode/blaze_rush.tscn").instantiate()
	add_child(run)
	for i in 5: await get_tree().process_frame
	run._armed = true
	var start: float = float(run._board_zone["start"])
	run._player.position = Vector2(start - 45.0, run.RESPAWN_Y)
	run._player.velocity = Vector2.ZERO
	var popped := false
	for mark in [-25.0, 20.0, 130.0, 260.0, 400.0, float(run._board_zone["end"]) - start + 40.0]:
		while run._player.position.x < start + mark:
			if not popped and run._player.position.x > start + 340.0:
				popped = true
				run._queue_jump()
			await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/l%d_%04d.jpg" % [out, level, int(mark)], 0.9)
	print("BOARD_SHOT attempts ", run._attempts)
	get_tree().quit()
