extends Node
## Close views of the cows and their meadow, with the friend stepping round.
##   godot res://tools/ep2_shots/pasture_shot.tscn -- out=docs/captures/pasture
var out := "docs/captures/pasture"


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="): out = arg.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	GameManager.ep2_ufo_cow_done = false
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var c: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	vp.add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	await get_tree().process_frame
	var u: Ep2UfoAbduction = c._ufo
	u.manual = true
	var cam := Camera3D.new()
	c._visuals.add_child(cam)
	cam.fov = 62.0
	cam.current = true
	await _view(vp, cam, Vector3(-8.0, 1.7, 1304.0), Vector3(-18.0, 0.5, 1299.0), "near")
	await _view(vp, cam, Vector3(-14.5, 0.9, 1296.0), Vector3(-20.0, 0.7, 1297.0), "friend_close")
	u.friend_state = "watching"
	u._friend_yaw_goal = u.friend.rotation.y + 1.4
	u._friend_turn_t = 99.0
	for k in 4:
		for i in 22:
			u.step_friend(1.0 / 60.0)
		await _view(vp, cam, Vector3(-15.5, 1.0, 1293.0), Vector3(-20.0, 0.6, 1297.0), "turn_%d" % k)
	get_tree().quit()


func _view(vp: SubViewport, cam: Camera3D, eye: Vector3, at: Vector3, label: String) -> void:
	cam.position = eye
	cam.look_at_from_position(cam.global_position, (cam.get_parent() as Node3D).to_global(at), Vector3.UP)
	for i in 6: await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_jpg(out.path_join(label + ".jpg"), 0.92)
