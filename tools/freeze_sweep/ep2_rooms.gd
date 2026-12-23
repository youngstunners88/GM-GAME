extends Node
## Episode 2 room sweep. Enters each room through Ep2SessionRoot and lets the session's own _process run, walking forward.
## Reports entry cost and long frames with the beat and background build step running at that moment.
## GM_SWEEP_IDS picks rooms ("leg_0" is a runner leg), GM_SWEEP_SECONDS the time in each, GM_SWEEP_LIMIT_MS the limit.
## GM_SWEEP_BEATS=1 also steps through every beat of the room. Run with --fixed-fps 60.
const ROOMS := ["leg_0", "leg_1", "smelting_facility", "mine_lift", "woods_quad", "gold_town", "lake_trail", "logans_lake", "river_cover", "auction_road"]

var _limit := 33.0
var _seconds := 10.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	if OS.get_environment("GM_SWEEP_LIMIT_MS") != "": _limit = float(OS.get_environment("GM_SWEEP_LIMIT_MS"))
	if OS.get_environment("GM_SWEEP_SECONDS") != "": _seconds = float(OS.get_environment("GM_SWEEP_SECONDS"))
	await get_tree().process_frame
	StateMachine.change_state(StateMachine.State.TRANSITIONING)
	StateMachine.change_state(StateMachine.State.PLAYING)
	var ids: Array = Array(OS.get_environment("GM_SWEEP_IDS").split(",", false))
	if ids.is_empty(): ids = ROOMS
	for id in ids: await _room(str(id))
	guard.restore()
	print("EP2_ROOMS: %d rooms swept" % ids.size())
	get_tree().quit()


func _where(s: Ep2SessionRoot) -> String:
	var a: Node = s.get_active()
	var out := "?"
	if a != null and is_instance_valid(a):
		out = str(a.name)
		if a.has_method("get_beat_name"): out += ":" + str(a.call("get_beat_name"))
	var b: Node = s._pb_node
	if b != null and is_instance_valid(b) and "_pb_steps" in b:
		var i: int = int(b._pb_i)
		out += " build=%s#%d" % [s._pb_id, i]
		if b._pb_slice.running: out += ":" + str((b._pb_steps[i] as Callable).get_method()) + "(part)"
		elif i > 0 and i <= b._pb_steps.size(): out += ":" + str((b._pb_steps[i - 1] as Callable).get_method())
		elif b.is_prebuilt(): out += ":built"
	if s._ww_node != null and is_instance_valid(s._ww_node): out += " horizon#%d" % int(s._ww_node._pb_i)
	return out


func _room(id: String) -> void:
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.configure(Episode2Tracks.LEGS, false)
	Ep2Playtest.grant(s.armory, Ep2Playtest.RIDGE if id == "river_cover" else Ep2Playtest.AUCTION if id == "auction_road" else Ep2Playtest.PRESET)
	if id == "smelting_facility":             # the web build reads the hideout before its film; do the same
		Ep2HideoutWarm.force = true
		Ep2HideoutWarm.step(1.0e9)
	var t0 := Time.get_ticks_usec()
	if id.begins_with("leg_"):
		s._segment = int(id.trim_prefix("leg_"))
		s._enter_runner()
	else:
		s._segment = 0
		s._chain_id = id
		s._enter_chamber()
	var enter_ms := (Time.get_ticks_usec() - t0) / 1000.0
	var room: Node = s.get_active()
	var beats: Array = [-1]
	if OS.get_environment("GM_SWEEP_BEATS") == "1" and room is Ep2Interlude:
		var n: int = (room.get_script().get_script_constant_map().get("Beat", {}) as Dictionary).size()
		beats.append_array(range(1, n))
	var long: Array = []
	var total := 0.0
	var count := 0
	var last := Time.get_ticks_usec()
	for beat in beats:
		if beat >= 0:
			if s.get_active() != room: break
			room._advance_to(beat)
		for f in int(_seconds * 60.0):
			if is_instance_valid(room) and s.get_active() == room and room.has_method("set_move_input"):
				room.set_move_input(Vector2(0, 1), false)
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			var ms := (now - last) / 1000.0
			last = now
			total += ms
			count += 1
			if ms > _limit: long.append([snappedf(ms, 0.1), count, _where(s)])
	long.sort_custom(func(a, b): return a[0] > b[0])
	print("EP2 %s enter=%.0fms avg=%.2fms frames=%d long=%d paused=%s" % [id, enter_ms, total / maxi(count, 1), count, long.size(), get_tree().paused])
	for row in long.slice(0, 14): print("    %7.1f ms  frame %d  %s" % row)
	s.queue_free()
	get_tree().paused = false
	await get_tree().process_frame
	await get_tree().process_frame
