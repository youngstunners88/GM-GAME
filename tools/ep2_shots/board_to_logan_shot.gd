extends Node3D
## The end of the trail board ride through Lil Blunt's eyes: the ridge planks, the hill, the shore, and Logan fishing the board aboard.
##   xvfb-run -a -s "-screen 0 960x540x24" godot --fixed-fps 30 --rendering-driver opengl3 --resolution 960x540 --path . \
##       res://tools/ep2_shots/board_to_logan_shot.tscn -- out=<dir> [lake]
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")
const LAKE := preload("res://src/episode2/chamber/logans_lake.tscn")
const DT := 1.0 / 30.0

var out := ".farm/board_to_logan"


func _snap(label: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, label], 0.9)
	RenderingServer.render_loop_enabled = false
	print("SHOT ", label)


func _run(c: Node, seconds: float) -> void:
	for i in maxi(1, roundi(seconds / DT)):
		c.step(DT)
		if i % 5 == 0:
			await get_tree().process_frame


func _face(c: Node, at: Vector3) -> void:
	var to: Vector3 = at - c._player_pos - Vector3(0, c.eye_height, 0)
	c._look_yaw = atan2(to.x, to.z)
	c._look_pitch = atan2(to.y, Vector2(to.x, to.z).length())


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	var st := Ep2ArmoryState.post_hideout()
	Ep2Playtest.grant(st, Ep2Playtest.RIDGE)
	if "lake" in OS.get_cmdline_user_args():
		await _shore(st)
	else:
		await _ridge(st)
	get_tree().quit()


func _ridge(st: Ep2ArmoryState) -> void:
	var c: RiverCoverChamber = RIVER.instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.debug_no_ranged = true
	c.bind_armory(st)
	c.setup(0, [], 0)
	c._camera.current = true
	c._beat = RiverCoverChamber.Beat.DONE
	c._player_pos = Ep2DockRide.TOP_SPOT + Vector3(0.5, 0, 1.6)
	c._rich.visible = true
	c._rich.place(c._on_dock(Vector3(-5.2, 0, 2.9)))
	c._rich_state = "gone"
	GameManager.purse_add_btc(5.0)
	await _run(c, 9.0)
	_face(c, c._rich.global_position + Vector3(0, 1.2, 0))
	await _run(c, 0.3)
	await _snap("01_rich_calls_up")
	c.start_rig()
	await _run(c, 5.0)
	_face(c, c._ride.board.global_position)
	await _run(c, 0.1)
	await _snap("02_rope_haul")
	await _run(c, 6.0)
	c._player_pos = c._ride.board.position
	c._look_yaw = PI
	c._look_pitch = -0.3
	c.start_rig()
	c._move_input = Vector2(0, 1)
	await _run(c, 1.9)
	c._look_pitch = -0.3
	await _run(c, 0.1)
	await _snap("03_on_the_planks")
	c._player_pos = Vector3(-33, 19, -75)
	await _run(c, 1.2)
	await _snap("04_down_the_hill")
	c.queue_free()


func _shore(st: Ep2ArmoryState) -> void:
	st.trail_board_owned = true
	var c: LogansLakeChamber = LAKE.instantiate() as LogansLakeChamber
	c.handoff = {"after_day88": true, "lake_player": Vector3(-8, 6, 61), "lake_yaw": PI,
		"board_ride": {"mounted": true, "speed": 12.0, "at": Vector3(-8, 6, 61), "yaw": PI, "said": {}}}
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	c._camera.current = true
	var m: Ep2Day88Meeting = c._meeting
	c._move_input = Vector2(0, 1)
	await _run(c, 1.0)
	await _snap("05_down_to_the_lake")
	while m.step < Ep2Day88Meeting.Step.GREETING:
		await _run(c, 0.2)
	c._move_input = Vector2.ZERO
	var skiff: Ep2LoganSkiff = c._skiff
	_face(c, skiff.boat.global_position + Vector3(0, 0.9, 0))
	await _run(c, 3.0)
	await _snap("06_logan_speaks")
	while not m.can_trade():
		await _run(c, 0.2)
	await _snap("07_trade_prompt")
	c.start_rig()
	while skiff._catch_at != Ep2LoganSkiff.Catch.CAST or skiff._fish_c < 2.1:
		await _run(c, DT * 2.0)
	await _snap("08_he_casts")
	while skiff._catch_at != Ep2LoganSkiff.Catch.HOOKED or skiff._fish_c < 15.9:
		await _run(c, DT * 2.0)
	_face(c, m.ride.board.global_position.lerp(skiff.boat.global_position, 0.5) + Vector3(0, 0.5, 0))
	await _run(c, DT)
	await _snap("09_hooked")
	while skiff._fish_c < 17.3:
		await _run(c, DT * 2.0)
	_face(c, m.ride.board.global_position.lerp(skiff.boat.global_position, 0.6) + Vector3(0, 0.5, 0))
	await _run(c, DT)
	await _snap("10_over_the_water")
	while skiff._fish_c < 20.9:
		await _run(c, DT * 2.0)
	_face(c, skiff.boat.global_position + Vector3(0, 0.9, 0))
	await _run(c, DT)
	await _zoom(skiff, "11_up_out_of_the_water")
	while m.is_open():
		await _run(c, DT * 2.0)
	await _zoom(skiff, "12_in_the_skiff")
	c.queue_free()


## A close look from beside the boat, a little above it.
func _zoom(skiff: Ep2LoganSkiff, label: String) -> void:
	var was: Camera3D = get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 50.0
	cam.look_at_from_position(skiff.boat.global_position + Vector3(-3.4, 2.6, 2.6), skiff.boat.global_position + Vector3(-0.6, 0.5, 0))
	cam.current = true
	await _snap(label)
	cam.free()
	was.current = true
