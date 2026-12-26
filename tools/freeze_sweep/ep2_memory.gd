extends Node
## Episode 2 memory sweep. Plays each room through Ep2SessionRoot (walking, looking round, shooting, using) and prints what the engine
## holds, sampled at even steps: static memory, objects, nodes, resources and orphans. A room that keeps growing leaks.
## GM_SWEEP_IDS picks rooms, GM_SWEEP_SECONDS the game time in each, GM_SWEEP_LOOK=0 stands still, GM_SWEEP_LIMIT_MB_MIN the allowed growth.
const ROOMS := ["gold_town", "lake_trail", "logans_lake", "river_cover", "auction_road", "woods_quad"]
const SAMPLES := 8
const MB := 1048576.0

var _seconds := 80.0
var _limit := 6.0
var _busy := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	if OS.get_environment("GM_SWEEP_SECONDS") != "": _seconds = float(OS.get_environment("GM_SWEEP_SECONDS"))
	if OS.get_environment("GM_SWEEP_LIMIT_MB_MIN") != "": _limit = float(OS.get_environment("GM_SWEEP_LIMIT_MB_MIN"))
	_busy = OS.get_environment("GM_SWEEP_LOOK") != "0"
	await get_tree().process_frame
	StateMachine.change_state(StateMachine.State.TRANSITIONING)
	StateMachine.change_state(StateMachine.State.PLAYING)
	var ids: Array = Array(OS.get_environment("GM_SWEEP_IDS").split(",", false))
	if ids.is_empty(): ids = ROOMS
	var leaks: int = 0
	for id in ids:
		if not await _room(str(id)): leaks += 1
	guard.restore()
	print("EP2_MEMORY: %d rooms, %d growing" % [ids.size(), leaks])
	get_tree().quit(1 if leaks > 0 else 0)


func _held() -> float:
	return Performance.get_monitor(Performance.MEMORY_STATIC) / MB


func _room(id: String) -> bool:
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.configure(Episode2Tracks.LEGS, false)
	Ep2Playtest.grant(s.armory, Ep2Playtest.RIDGE if id == "river_cover" else Ep2Playtest.AUCTION if id == "auction_road" else Ep2Playtest.PRESET)
	s._segment = 0
	s._chain_id = id
	s._enter_chamber()
	var frames: int = int(_seconds * 60.0)
	var every: int = maxi(1, frames / SAMPLES)
	var rows: Array = []
	for f in frames:
		var a: Node = s.get_active()
		if _busy and a != null and a.has_method("set_move_input"):
			a.set_move_input(Vector2(0.0, 1.0 if (f / 240) % 2 == 0 else -1.0), (f / 480) % 2 == 0)
			if "_look_yaw" in a: a._look_yaw += 0.01
			if f % 40 == 0 and a.has_method("shoot"): a.shoot()
			if f % 200 == 0: s.chamber_start_rig("eth")
			if f % 300 == 0 and s.armory != null: s.armory.active_gun().refill() if s.armory.active_gun().has_method("refill") else null
		await get_tree().process_frame
		if (f + 1) % every == 0:
			rows.append([(f + 1) / 60.0, _held(), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT),
				Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
				str(s.get_active().name) if s.get_active() != null else "-", s._pb_id if s._pb_node != null else "-"])
	for r in rows: print("  %-14s %5.0fs  %7.1f MB  objects %6d  nodes %5d  resources %6d  orphans %4d  in %s, next %s" % ([id] + r))
	# the first half still builds the next rooms; what grows after it is not a build
	var half: Array = rows[rows.size() / 2]
	var last: Array = rows[-1]
	var pace: float = (last[1] - half[1]) / maxf((last[0] - half[0]) / 60.0, 0.01)
	var ok: bool = pace <= _limit
	print("MEMORY %-14s %+.1f MB a minute  %s" % [id, pace, "steady" if ok else "GROWING"])
	s.queue_free()
	get_tree().paused = false
	for i in 4: await get_tree().process_frame
	return ok
