extends Node
## Episode 2 route sweep: Continue into each room, every room's retry, and the live hand-over from each room to the next.
## Reports the cost of each action's own frame and the long frames in the second after it.
## GM_SWEEP_IDS picks rows (names as printed), GM_SWEEP_LIMIT_MS the long-frame limit. Run with --fixed-fps 60.
const CHAIN := [["mine_lift", "woods_quad"], ["woods_quad", "gold_town"], ["gold_town", "lake_trail"], ["lake_trail", "logans_lake"],
	["logans_lake", "river_cover"], ["logans_lake", "auction_road"], ["lake_trail", "auction_road"], ["river_cover", "logans_lake"]]
const RETRIES := {"woods_quad": "_retry_from_surface", "lake_trail": "_retry_trail", "river_cover": "_retry_gate"}
const CONTINUES := ["mine_lift", "woods_quad", "gold_town", "lake_trail", "logans_lake", "river_cover", "auction_road"]
const AFTER := 60

var _limit := 50.0
var _only: Array = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	if OS.get_environment("GM_SWEEP_LIMIT_MS") != "": _limit = float(OS.get_environment("GM_SWEEP_LIMIT_MS"))
	_only = Array(OS.get_environment("GM_SWEEP_IDS").split(",", false))
	await get_tree().process_frame
	StateMachine.change_state(StateMachine.State.TRANSITIONING)
	StateMachine.change_state(StateMachine.State.PLAYING)
	for row in CHAIN:
		if _wanted("%s>%s" % row): await _hand_over(row[0], row[1])
	for id in RETRIES:
		if _wanted("retry:" + id): await _retry(id)
	for id in CONTINUES:
		if _wanted("continue:" + id): await _continue(id)
	guard.restore()
	print("EP2_ROUTES: done")
	get_tree().quit()


func _wanted(row: String) -> bool:
	return _only.is_empty() or row in _only


func _session() -> Ep2SessionRoot:
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.configure(Episode2Tracks.LEGS, false)
	return s


func _enter(id: String) -> Ep2SessionRoot:
	var s := _session()
	Ep2Playtest.grant(s.armory, Ep2Playtest.RIDGE if id == "river_cover" else Ep2Playtest.AUCTION if id == "auction_road" else Ep2Playtest.PRESET)
	s._segment = 0
	s._chain_id = id
	s._enter_chamber()
	for i in 20: await get_tree().process_frame
	return s


func _measure(row: String, action: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	action.call()
	var own := (Time.get_ticks_usec() - t0) / 1000.0
	var last := Time.get_ticks_usec()
	var long: Array = []
	for i in AFTER:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		if ms > _limit: long.append("%.0f ms @%d" % [ms, i + 1])
	print("ROUTE %-28s action=%.0fms after=%s" % [row, own, long])


func _hand_over(from: String, to: String) -> void:
	var s := await _enter(from)
	if s._pb_node != null and s._pb_id != to:             # free the one build slot of what the room asked for on arrival
		s._pb_node.queue_free()
		s._pb_vp.queue_free()
		s._pb_node = null
	s._on_prebuild_requested(to)
	var waited := 0
	while not s.is_prebuilt(to) and waited < 1500:
		if s.prebuild_held_for_speech(false): s._drive_prebuild(Ep2SessionRoot.PREBUILD_MS)     # the talk is over by the real hand-over
		await get_tree().process_frame
		waited += 1
	var ready := s.is_prebuilt(to)
	var room: Node = s.get_active()
	await _measure("%s>%s" % [from, to], func() -> void: room._resolve({"next_chamber": to, "companion": ""}))
	var now: Node = s.get_active()
	print("      prebuilt=%s after %d frames, active=%s" % [ready, waited, now.name if now != null else "none"])
	await _close(s)


func _retry(id: String) -> void:
	var s := await _enter(id)
	for i in 60: await get_tree().process_frame
	await _measure("retry:" + id, Callable(s.get_active(), RETRIES[id]))
	await _close(s)


func _continue(id: String) -> void:
	var s := await _enter(id)
	s.capture_section_checkpoint()
	var record: Dictionary = s.section_checkpoint.duplicate(true)
	await _close(s)
	var again := _session()
	var ok := [false]
	var worst := 0.0
	var frames := 0
	if again.begin_section_build(record):
		var last := Time.get_ticks_usec()
		while again.advance_section_build(24.0) < 1.0:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0)
			last = now
			frames += 1
	await _measure("continue:" + id, func() -> void: ok[0] = again.restore_section(record))
	print("      behind the bar: %d frames, worst %.0f ms" % [frames, worst])
	print("      restored=%s active=%s" % [ok[0], again.get_active().name if again.get_active() != null else "none"])
	await _close(again)


func _close(s: Ep2SessionRoot) -> void:
	s.queue_free()
	get_tree().paused = false
	await get_tree().process_frame
	await get_tree().process_frame
