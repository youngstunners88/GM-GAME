extends Node
## The mine lift as it is played: the real session in real time, one line per slow frame and a summary per beat (frame ms, draw calls,
## triangles).
##   xvfb-run -a godot --rendering-method gl_compatibility --resolution 160x90 --path . res://tools/ep2_shots/lift_smooth_probe.tscn -- [ahead=0] [slow=40] [from=0.45]
var _root: Ep2SessionRoot
var _ahead := true
var _slow := 40.0
var _from := 0.0
var _rows: Dictionary = {}
var _last_us := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "ahead=0": _ahead = false
		elif a.begins_with("from="): _from = float(a.substr(5))
		elif a.begins_with("slow="): _slow = float(a.substr(5))
	await get_tree().process_frame
	_root = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(_root)
	_root.set_process(false)
	_root.configure([{"chamber": "mine_lift", "chamber_z": 5.0}], false)
	_root.armory = Ep2ArmoryState.post_hideout()
	Ep2Extras.mount_now()
	var t0 := Time.get_ticks_msec()
	if _ahead:
		while _root.build_ahead() < 1.0:
			await get_tree().process_frame
		print("ahead built in %d ms" % (Time.get_ticks_msec() - t0))
	var lift: MineLiftChamber = _root._take_built_room("mine_lift") if _ahead else load("res://src/episode2/chamber/mine_lift.tscn").instantiate()
	_root.add_child(lift)
	_root._active = lift
	_root._wire_chamber(lift)
	_root._mode = Ep2SessionRoot.Mode.CHAMBER
	_root._chamber_segment = 0
	lift.setup(0, [], 0)
	lift.chamber_cleared.connect(_root._on_chamber_cleared, CONNECT_ONE_SHOT)
	_root.set_process(true)
	await get_tree().process_frame
	if _from > 0.0:                          # the climb from this height on
		lift._player_pos = Vector3(0.4, 0.0, -0.4)
		lift._bull.position = MineLiftChamber.CAGE_STAND_BULL
		lift._advance_to(MineLiftChamber.Beat.RISE)
		lift._rise_t = lift._rise_len * _from
	else:
		Input.action_press("move_up")
	_last_us = Time.get_ticks_usec()
	var end := Time.get_ticks_msec() + 110000
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := float(now - _last_us) / 1000.0
		_last_us = now
		if _root.get_active() != lift:
			print("handed over, frame %.0f ms" % ms)
			for i in 12:
				await get_tree().process_frame
				print("WOOD frame %.0f ms  draws %d tris %d" % [(Time.get_ticks_usec() - _last_us) / 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
				_last_us = Time.get_ticks_usec()
			break
		if lift._player_pos.z > 0.0 and lift._beat < MineLiftChamber.Beat.SURFACE:
			Input.action_release("move_up")
		if lift._beat == MineLiftChamber.Beat.SURFACE:
			Input.action_press("move_up")
			lift._look_yaw = 0.0
		_note(lift, ms)
	for b in _rows:
		var r: Array = _rows[b]
		r.sort()
		print("BEAT %-8s frames %4d  median %.1f  p95 %.1f  p99 %.1f  worst %.1f ms" % [b, r.size(), r[r.size() / 2], r[int(r.size() * 0.95)], r[int(r.size() * 0.99)], r[-1]])
	get_tree().quit()


func _note(lift: MineLiftChamber, ms: float) -> void:
	var beat := lift.get_beat_name()
	if not _rows.has(beat): _rows[beat] = []
	(_rows[beat] as Array).append(ms)
	if ms > _slow or (beat == "RISE" and Engine.get_process_frames() % 120 == 0):
		var pb: Node = _root._pb_node
		print("%s %s y %.2f k %.2f  %.0f ms  draws %d tris %d  building %s %s" % ["SLOW" if ms > _slow else "    ", beat, lift.get_cage_y(), lift.surface_light_k(), ms,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), _root._pb_id,
			"" if pb == null or not is_instance_valid(pb) else "%.2f" % pb.build_progress()])
