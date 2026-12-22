extends Node

class EntryProbe extends "res://src/episode2/ep2_entry.gd":
	func _ready() -> void:
		set_process(false)
		set_process_unhandled_input(false)


func _ready() -> void:
	var guard = preload("res://tests/ep2_save_guard.gd").new()
	var entry := EntryProbe.new()
	add_child(entry)
	entry._banner = Label.new()
	var session := Ep2SessionRoot.new()
	add_child(session)
	entry._root = session
	var ok := true
	var checkpoint: Dictionary
	for attempt in 3:
		Ep2HideoutWarm.force = true
		var start := Time.get_ticks_msec()
		if attempt == 2:
			entry._resume_session(checkpoint)
		else:
			entry._start_session()
		for frame in 600:
			if not entry._warm_hold:
				break
			entry._tick_hideout_warm()
			await get_tree().process_frame
		var lift := session._pb_node
		var ready := session.is_prebuilt("mine_lift")
		ok = ok and ready and session._pb_vp.render_target_update_mode == SubViewport.UPDATE_DISABLED
		print("INFERNO cart ready=", ready, " load_ms=", Time.get_ticks_msec()-start)
		if attempt < 2:
			ok = ok and ready and session.get_mode() == Ep2SessionRoot.Mode.RUNNER
			session._on_chamber_reached()
			checkpoint = session.section_checkpoint.duplicate(true)
		ok = ok and session.get_mode() == Ep2SessionRoot.Mode.CHAMBER
		var room := session.get_active() as SmeltingFacilityChamber
		var video := room.get_video_film()
		if video == null:
			ok = false
			break
		while not room._room_ready and room.get_video_film() != null:
			await get_tree().process_frame
		if room.get_video_film() != null and OS.get_environment("GM_FULL_FILM") != "1":
			video.skip()
		while room.get_beat_name() == "CINEMATIC":
			await get_tree().process_frame
		var sun := room.get_node("Sun") as DirectionalLight3D
		for frame in 5:
			room._track_range_frames(0.08)
		room._track_range_frames(0.016)
		for frame in 5:
			room._track_range_frames(0.08)
		ok = ok and sun.shadow_enabled and room._range_key.shadow_enabled
		room._track_range_frames(0.08)
		ok = ok and not sun.shadow_enabled and not room._range_key.shadow_enabled
		var pos := room.get_player_position()
		Input.action_press(&"move_up")
		var last := Time.get_ticks_usec()
		var worst := 0
		for frame in 240:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxi(worst, now-last)
			last = now
		Input.action_release(&"move_up")
		ok = ok and not session._portal_on and room.has_player_control()
		var moved := pos.distance_to(room.get_player_position())
		print("INFERNO attempt=", attempt, " worst_ms=", worst/1000.0, " moved=", moved, " lesson=", room.get_lesson_name())
		ok = ok and moved > 0.1 and session._pb_node == lift and session.is_prebuilt("mine_lift")
	Ep2HideoutWarm.force = false
	entry._banner.free()
	entry.free()
	session.queue_free()
	await get_tree().process_frame
	guard.restore()
	get_tree().quit(0 if ok else 1)
