extends Node
## The trail board from the sale to the ridge top, through Lil Blunt's own eyes, and Rich at the knot.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 \
##     --resolution 1280x720 --path . res://tools/ep2_shots/board_heave_shot.tscn -- out=<dir>
var c: RiverCoverChamber
var out := ".farm/heave"


func _run(s: float) -> void:
	for i in int(s * 30.0):
		c.step(1.0 / 30.0)
		await get_tree().process_frame


func _snap(label: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, label], 0.92)
	RenderingServer.render_loop_enabled = false
	print("SHOT %s haul=%.2f rich=%s" % [label, c._ride.haul, c._rich_state])


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	var st := Ep2ArmoryState.post_hideout()
	Ep2Playtest.grant(st, Ep2Playtest.RIDGE)
	c = load("res://src/episode2/chamber/river_cover.tscn").instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.debug_no_ranged = true
	c.bind_armory(st)
	c.setup(0, [], 0)
	c._beat = RiverCoverChamber.Beat.DONE
	c._player_pos = Ep2DockRide.TOP_SPOT + Vector3(0.9, 0, -0.9)
	for who in [[c._rich, Vector3(-5.2, 0, 2.9)], [c._utah, Vector3(-5.4, 0, 1.6)]]:
		who[0].visible = true
		who[0].place(c._on_dock(who[1]))
	c._utah_state = "door"
	c._rich_state = "gone"
	GameManager.purse_add_btc(4.0)
	await _run(9.0)
	var to: Vector3 = c._on_dock(Ep2DockRide.BOARD_SPOT) + Vector3(0, 5.0, 0) - c._player_pos - Vector3(0, c.eye_height, 0)
	c._look_yaw = atan2(to.x, to.z)
	c._look_pitch = atan2(to.y, Vector2(to.x, to.z).length())
	c._camera.make_current()
	c.start_rig()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 45.0
	for i in 40:
		await _run(0.2)
		if c._ride._tie_t > 0.9: break
	cam.look_at_from_position(c._on_dock(Vector3(0.9, 1.3, 0.2)), c._on_dock(Vector3(-1.2, 0.6, -1.9)))
	cam.make_current()
	await _snap("1_rich_ties_it_on")
	c._camera.make_current()
	await _run(1.5)
	await _snap("2_tied_his_eyes")
	c.start_rig()
	for k in range(3, 13):
		await _run(0.75)
		await _snap("%02d_heave" % k)
		c.start_rig()
	await _run(1.5)
	await _snap("99_landed")
	get_tree().quit()
