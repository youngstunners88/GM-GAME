extends Node

func _ready() -> void:
	var save_guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	var session := Ep2SessionRoot.new()
	add_child(session)
	session.configure(Episode2Tracks.LEGS, false)
	session.armory = Ep2ArmoryState.post_hideout()
	var room: SmeltingFacilityChamber = load("res://src/episode2/chamber/smelting_facility.tscn").instantiate()
	room.intro_film = false
	session.add_child(room)
	session._active = room
	session._wire_chamber(room)
	room.setup(0, [], 0)
	room.chamber_cleared.connect(session._on_chamber_cleared, CONNECT_ONE_SHOT)
	session._chamber_segment = 0
	session._mode = Ep2SessionRoot.Mode.CHAMBER
	await get_tree().process_frame
	room._on_video_film_finished()
	room.prebuild_requested.emit("mine_lift")
	session._drive_prebuild(1.0e9)
	var lift := session._pb_node as MineLiftChamber
	room._enter_fps()
	room._show_blocks_control = false
	room._beat = SmeltingFacilityChamber.Beat.EXIT
	room._show_active = false
	room._hold = 0.0
	room._player_pos = Vector3(0.3, 0, room.PORTAL_Z - 0.5)
	room._look_yaw = 0.0
	room._bull.position = Vector3(0.0, 0, room.PORTAL_Z + 2.0)
	Input.action_press(&"move_up")
	var worst := 0.0
	var last := Time.get_ticks_usec()
	var steps := 0
	var boarded := false
	for frame in 2400:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		worst = maxf(worst, ms)
		if session.get_active() != lift: continue
		if lift._beat >= MineLiftChamber.Beat.LEVER:
			boarded = true
			break
		if session._pb_node is WoodsQuadChamber:
			steps = session._pb_node._pb_i
			if ms > 80.0: print("walkway ms=", ms, " z=", lift._player_pos.z, " steps=", steps)
	print("WALKWAY boarded=", boarded, " steps=", steps, " worst_ms=", worst, " position=", session.get_active()._player_pos)
	Input.action_release(&"move_up")
	var ready := false
	if boarded:
		lift.set_move_input(Vector2.ZERO)
		for frame in 6000:
			await get_tree().process_frame
			if session.is_prebuilt("woods_quad"):
				ready = true
				break
			if lift._beat >= MineLiftChamber.Beat.SURFACE: break
	print("WALKWAY woods ready by surface=", ready)
	session.queue_free()
	await get_tree().process_frame
	save_guard.call("restore")
	get_tree().quit(0 if boarded and steps == 0 and ready else 1)
