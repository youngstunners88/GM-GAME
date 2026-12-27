extends Node
## The magic skateboard of Blaze Rush, on every course: it waits at the start of its stretch, carries him over the gap and the candles with
## no key pressed and no crash, picks up every token of the stretch, pops on a tap, leans on left / right, sets him down on the floor with
## room to jump, and waits there again after a crash.
##   godot --headless --path . res://tests/blaze_board_test.tscn  ->  "BLAZE_BOARD: ALL PASS"
const RUN := preload("res://src/dashmode/blaze_rush.tscn")
var _failed: int = 0


func _check(what: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", what, "" if detail == "" else "  (" + detail + ")"])
	if not ok:
		_failed += 1


func _ready() -> void:
	var here := Node.new()
	get_tree().root.add_child.call_deferred(here)
	await get_tree().process_frame
	get_tree().current_scene = here
	Engine.time_scale = 1.0
	for level in [1, 2, 3]:
		await _course(level)
	print("BLAZE_BOARD: %s" % ("ALL PASS" if _failed == 0 else "%d FAILED" % _failed))
	get_tree().quit(1 if _failed > 0 else 0)


func _open(level: int) -> Node:
	GameManager.dash_return = {"level_index": level}
	var run: Node = RUN.instantiate()
	add_child(run)
	await get_tree().process_frame
	await get_tree().process_frame
	return run


func _course(level: int) -> void:
	print("-- course ", level)
	var run: Node = await _open(level)
	var zone: Dictionary = run._board_zone
	var player: CharacterBody2D = run._player
	var board: BlazeBoard = run._board
	_check("the board waits at the start of its stretch", board.visible and not board.is_ridden() and is_equal_approx(board.position.x, float(zone["start"])))
	player.position = Vector2(float(zone["start"]) - 40.0, run.RESPAWN_Y)
	player.velocity = Vector2.ZERO
	var highest: float = 0.0
	var gap_low: float = 9999.0
	var off: float = 0.0
	while player.position.x < float(zone["end"]) - 2.0 and run._attempts == 1:
		await get_tree().physics_frame
		highest = maxf(highest, run.GROUND_Y - player.position.y)
		if run._x_over_gap(player.position.x, 0.0):
			gap_low = minf(gap_low, run.GROUND_Y - player.position.y)
		if board.is_ridden():
			off = maxf(off, absf(board.position.y - player.position.y - BlazeBoard.DECK_UNDER_HIM))
	_check("it carries him the whole stretch, hands off, with no crash", run._attempts == 1 and player.position.x > float(zone["end"]) - 20.0,
		"attempts %d x %.0f" % [run._attempts, player.position.x])
	_check("...high over the gap", gap_low > 60.0 and highest > 120.0, "gap %.0f, top %.0f" % [gap_low, highest])
	_check("...the deck under his feet all the way", off < 30.0, "%.0f px" % off)
	var missed: int = 0
	for token in run._smoke_tokens:
		if board.covers(token.position.x) and token.visible:
			missed += 1
	_check("every token of the stretch is his without a jump", missed == 0, "%d missed" % missed)
	while not player.is_on_floor() and run._attempts == 1:
		await get_tree().physics_frame
	var next: float = 1e9
	for x in run._hazard_x:
		if x > player.position.x:
			next = minf(next, x)
	_check("it sets him down with room for the next jump", run._attempts == 1 and next - player.position.x > 60.0, "%.0f px" % (next - player.position.x))
	run._crash()
	await get_tree().physics_frame
	await get_tree().physics_frame
	_check("after a crash it waits for him again", board.visible and not board.is_ridden() and is_equal_approx(board.position.x, float(zone["start"])) and board.modulate.a == 1.0)

	player.position = Vector2(float(zone["start"]) + 5.0, run.GROUND_Y - float(zone["path_height"]))
	for i in 10: await get_tree().physics_frame
	var level_y: float = player.position.y
	run._queue_jump()
	var peak: float = level_y
	for i in 40:
		await get_tree().physics_frame
		peak = minf(peak, player.position.y)
	_check("a tap pops the board", level_y - peak > 25.0, "%.0f px" % (level_y - peak))
	_check("...and it comes back to its height", absf(player.position.y - (run.GROUND_Y - float(zone["path_height"]))) < 16.0 or not run._on_board)
	player.position.x = float(zone["start"]) + 20.0
	Input.action_press("move_left")
	for i in 15: await get_tree().physics_frame
	var slow: float = player.velocity.x
	Input.action_release("move_left")
	Input.action_press("move_right")
	for i in 30: await get_tree().physics_frame
	var fast: float = player.velocity.x
	Input.action_release("move_right")
	_check("left holds back, right leans ahead", slow < run.RUN_SPEED - 80.0 and fast > run.RUN_SPEED + 80.0, "%.0f / %.0f" % [slow, fast])
	run.queue_free()
	GameManager.dash_return = {}
	await get_tree().process_frame
