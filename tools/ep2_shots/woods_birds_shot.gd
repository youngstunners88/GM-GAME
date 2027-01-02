extends Node
## The ravens in the real wood from the player's height, closest one in frame.   -- out=<dir>
func _ready() -> void:
	var out := ".farm/woodbirds"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	Ep2Playtest.grant(s.armory)
	s._segment = 0
	s._chain_id = "woods_quad"
	s._enter_chamber()
	var room := s.get_active()
	room.set_physics_process(false)
	for i in 60:
		s.step(1.0 / 30.0)
		await get_tree().process_frame
	for c in get_viewport().find_children("*", "CanvasLayer", true, false): (c as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 40.0
	cam.far = 900.0
	add_child(cam)
	cam.current = true
	var life: Ep2Wildlife = room._wildlife
	var eye: Vector3 = room._player_pos + Vector3(0.0, 1.6, 0.0)
	var birds: Array = life.get_birds()
	for i in mini(4, birds.size()):
		birds[i].launch(eye + Vector3(-7.0 + i * 1.5, 3.0 + i * 1.2, 8.0 + i * 4.0), Vector3(5.0, 0.6, 3.0 - i * 2.0))
		birds[i].goal = birds[i].position + Vector3(40.0, 6.0, 4.0)
	for shot in 4:
		for i in 12: life.step(1.0 / 60.0)
		cam.global_position = eye
		cam.look_at(birds[shot % birds.size()].global_position)
		RenderingServer.render_loop_enabled = true      # only the pictures are drawn
		for i in 2: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%d.png" % [out, shot])
	get_tree().quit()
