extends Node
## Episode 1 section sweep. Loads each section through SceneRouter, plays it with scripted input and reports long
## frames, lost controls, a stuck pause and a stranded clock. Run with --fixed-fps 60 so one frame is one tick.
## GM_SWEEP_IDS picks sections, GM_SWEEP_SECONDS the play time of each, GM_SWEEP_LIMIT_MS the long-frame limit.
const SECTIONS := {
	"menu": "res://src/ui/main_menu.tscn",
	"level_1": "res://src/level/level_01_smoke_realm.tscn",
	"level_2": "res://src/level/level_02_crystal_caverns.tscn",
	"level_3": "res://src/level/level_03_gold_rush.tscn",
	"lounge": "res://src/level/secret_realm.tscn",
	"diamond_vault": "res://src/level/diamond_vault_realm.tscn",
	"fort_knox": "res://src/level/fort_knox_realm.tscn",
	"hall_of_blaze": "res://src/level/hall_of_blaze.tscn",
	"blaze_1": "res://src/dashmode/blaze_rush.tscn",
	"blaze_2": "res://src/dashmode/blaze_rush.tscn",
	"blaze_3": "res://src/dashmode/blaze_rush.tscn",
	"study_smoke": "res://src/protocol_portals/rooms/smoke/ReadingRing.tscn",
	"study_diamonds": "res://src/protocol_portals/rooms/diamonds/PressureStudy.tscn",
	"study_gold": "res://src/protocol_portals/rooms/gold/ClaimOffice.tscn",
}
const LEVEL_OF := {"level_1": 1, "level_2": 2, "level_3": 3, "blaze_1": 1, "blaze_2": 2, "blaze_3": 3,
	"lounge": 1, "diamond_vault": 2, "fort_knox": 3, "study_smoke": 1, "study_diamonds": 2, "study_gold": 3}
const HOP_PX := 420.0

var _limit := 33.0
var _seconds := 12.0
var _bad := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_environment("GM_SWEEP_LIMIT_MS") != "": _limit = float(OS.get_environment("GM_SWEEP_LIMIT_MS"))
	if OS.get_environment("GM_SWEEP_SECONDS") != "": _seconds = float(OS.get_environment("GM_SWEEP_SECONDS"))
	await get_tree().process_frame
	reparent(get_tree().root)
	get_tree().current_scene = null
	var ids: Array = Array(OS.get_environment("GM_SWEEP_IDS").split(",", false))
	if ids.is_empty(): ids = SECTIONS.keys()
	for id in ids: await _section(str(id))
	print("EP1_SECTIONS: %d sections, %d with findings" % [ids.size(), _bad])
	get_tree().quit()


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


func _section(id: String) -> void:
	var level: int = int(LEVEL_OF.get(id, 1))
	GameManager.current_level = level
	GameManager.lives = 99
	if id.begins_with("blaze"):
		GameManager.dash_return = {"scene_path": GameManager.LEVEL_SEQUENCE[level - 1], "position": Vector2(400, 300), "level_index": level}
	elif id in ["lounge", "diamond_vault", "fort_knox"]:
		GameManager.secret_return = {"scene_path": GameManager.LEVEL_SEQUENCE[level - 1], "position": Vector2(400, 300)}
	var path: String = SECTIONS[id]
	while SceneRouter._loading_path != "" or not SceneRouter.is_revealed():     # the last section may have walked out of its own exit
		await get_tree().process_frame
	var start := Time.get_ticks_usec()
	SceneRouter.load_scene(path)
	var last := start
	var worst_load := 0.0
	while (get_tree().current_scene == null or get_tree().current_scene.scene_file_path != path or not SceneRouter.is_revealed()) \
			and Time.get_ticks_usec() - start < 60_000_000:
		await get_tree().process_frame
		worst_load = maxf(worst_load, (Time.get_ticks_usec() - last) / 1000.0)
		last = Time.get_ticks_usec()
	var load_ms := (Time.get_ticks_usec() - start) / 1000.0
	var long: Array = []
	var total := 0.0
	var frames := int(_seconds * 60.0)
	var from := _player().global_position if _player() != null else Vector2.ZERO
	var moved := 0.0
	var still := 0
	var longest_still := 0
	var heading := &"move_right"
	var seen := from
	last = Time.get_ticks_usec()
	for f in frames:
		if still > 0 and still % 45 == 0:             # a wall: turn round, so only a player who cannot move counts as still
			Input.action_release(heading)
			heading = &"move_left" if heading == &"move_right" else &"move_right"
		Input.action_press(heading)
		if f % 45 == 0: Input.action_press(&"jump")
		if f % 45 == 12: Input.action_release(&"jump")
		if f % 30 == 0: Input.action_press(&"attack")
		if f % 30 == 3: Input.action_release(&"attack")
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := (now - last) / 1000.0
		last = now
		total += ms
		if ms > _limit: long.append([snappedf(ms, 0.1), f])
		var p := _player()
		if p != null:
			var d := p.global_position.distance_to(seen)
			moved += minf(d, 60.0)
			still = 0 if d > 0.2 or not StateMachine.is_playing() else still + 1
			longest_still = maxi(longest_still, still)
			if id.begins_with("level") and f % 60 == 59:
				p.global_position += Vector2(HOP_PX, -140.0)
			seen = p.global_position
	Input.action_release(heading)
	Input.action_release(&"jump")
	Input.action_release(&"attack")
	long.sort_custom(func(a, b): return a[0] > b[0])
	var clock_ok: bool = Engine.time_scale > 0.9
	var flags: Array = []
	if long.size() > 0: flags.append("LONG_FRAMES")
	if longest_still > 90: flags.append("STILL_%d_FRAMES" % longest_still)
	if get_tree().paused: flags.append("TREE_PAUSED")
	if not clock_ok: flags.append("CLOCK_%.2f" % Engine.time_scale)
	var left_by_exit: bool = SceneRouter._loading_path != "" or get_tree().current_scene == null or get_tree().current_scene.scene_file_path != path
	if left_by_exit: print("EP1 %s: the player walked out of its exit during the run" % id)
	elif not StateMachine.is_playing() and id != "menu": flags.append("STATE_" + StateMachine.get_current_state())
	if not flags.is_empty(): _bad += 1
	print("EP1 %s load=%.0fms (worst frame %.0f) avg=%.2fms long=%d top=%s moved=%.0f still=%d %s" % [id, load_ms, worst_load,
		total / frames, long.size(), str(long.slice(0, 6)), moved, longest_still, " ".join(flags)])
	get_tree().paused = false
	Engine.time_scale = 1.0
