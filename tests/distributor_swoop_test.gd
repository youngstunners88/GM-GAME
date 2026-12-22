extends Node
## The Distributor's swoop: a visible tell, a steering dive that closes on Lil
## Blunt's live position, one heart (never a level restart) on a hit, and an
## open window when the dive is dodged.
## Run: godot --headless res://tests/distributor_swoop_test.tscn

const DISTRIBUTOR := preload("res://src/boss/distributor.tscn")
const PLAYER := preload("res://src/player/player.tscn")
const PHASE_PATROL := 0
const PHASE_VULNERABLE := 4
const PHASE_SWOOP_TELL := 5
const PHASE_SWOOP := 6

var _failures: int = 0
var _boss: Node2D
var _player: CharacterBody2D

func _ready() -> void:
	await _run()
	print("DISTRIBUTOR_SWOOP: %s" % ("ALL PASS" if _failures == 0 else "%d FAILURE(S)" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)

func _check(label: String, cond: bool, detail: String = "") -> void:
	if cond:
		print("  [PASS] %s" % label)
	else:
		_failures += 1
		print("  [FAIL] %s %s" % [label, detail])

func _floor() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(3000, 80)
	cs.shape = rect
	body.add_child(cs)
	body.global_position = Vector2(0, 400)
	add_child(body)

func _state() -> int:
	return int(_boss.get("current_phase_state"))

func _run() -> void:
	_floor()
	StateMachine.change_state(StateMachine.State.TRANSITIONING)
	StateMachine.change_state(StateMachine.State.PLAYING)
	GameManager.player_health = GameManager.max_health
	_player = PLAYER.instantiate() as CharacterBody2D
	add_child(_player)
	_player.global_position = Vector2(-300, 300)
	_boss = DISTRIBUTOR.instantiate() as Node2D
	add_child(_boss)
	_boss.global_position = Vector2(100, 0)
	for i in 90:
		await get_tree().physics_frame

	print("Distributor swoop:")
	_check("health raised to 16", int(_boss.get("health")) == 16, str(_boss.get("health")))

	# --- hit path ---
	_boss.set_physics_process(false)
	_boss.global_position = Vector2(150, 0)
	_boss.set("velocity", Vector2.ZERO)
	_boss.set_physics_process(true)
	_boss.call("_begin_swoop_tell")
	_check("tell state entered", _state() == PHASE_SWOOP_TELL)
	var start_centre: Vector2 = _boss.call("hit_centre")
	var frames := 0
	while _state() == PHASE_SWOOP_TELL and frames < 120:
		await get_tree().physics_frame
		frames += 1
	var tell_s: float = frames / 60.0
	_check("tell lasts 0.4-0.7 s (readable warning)", tell_s >= 0.4 and tell_s <= 0.7, "%.2f s" % tell_s)
	var drift: float = (_boss.call("hit_centre") as Vector2).distance_to(start_centre)
	_check("he holds still during the tell", drift < 40.0, "%.0f px" % drift)
	_check("dive starts after the tell", _state() == PHASE_SWOOP, str(_state()))
	_check("game is in PLAYING (damage can apply)", StateMachine.is_playing())
	var hp_before: int = GameManager.player_health
	var d0: float = (_boss.call("hit_centre") as Vector2).distance_to(_player.global_position)
	var closest: float = d0
	frames = 0
	while _state() == PHASE_SWOOP and frames < 120:
		await get_tree().physics_frame
		frames += 1
		closest = minf(closest, (_boss.call("hit_centre") as Vector2).distance_to(_player.global_position))
	_check("the dive closes on Lil Blunt", closest < d0 * 0.4, "from %.0f to %.0f px (hitbox monitoring %s)" % [d0, closest, str(_boss.get_node("Hitbox").monitoring)])
	_check("a hit costs exactly one heart", GameManager.player_health == hp_before - 1,
		"%d -> %d" % [hp_before, GameManager.player_health])
	_check("the test scene survived (no level restart)", is_instance_valid(_boss) and _boss.is_inside_tree())
	_check("after a hit he goes back to hunting, not open", _state() == PHASE_PATROL, str(_state()))

	# --- steering: the player moves after the dive starts ---
	for i in 90:
		await get_tree().physics_frame
	GameManager.player_health = GameManager.max_health
	_player.global_position = Vector2(-300, 300)
	_boss.global_position = Vector2(-120, -40)
	_boss.set("velocity", Vector2.ZERO)
	_boss.call("_begin_swoop")
	var v0: Vector2 = _boss.get("velocity")
	_player.global_position = Vector2(900, 300)
	for i in 20:
		await get_tree().physics_frame
	var v1: Vector2 = _boss.get("velocity")
	var to_player: Vector2 = (_boss.call("hit_centre") as Vector2).direction_to(_player.global_position)
	_check("the dive steers toward where he is now",
		v1.normalized().dot(to_player) > v0.normalized().dot(to_player) + 0.2,
		"dot %.2f -> %.2f" % [v0.normalized().dot(to_player), v1.normalized().dot(to_player)])

	# --- dodge path: out of reach, the dive ends open ---
	frames = 0
	while _state() == PHASE_SWOOP and frames < 120:
		await get_tree().physics_frame
		frames += 1
	_check("a dodged dive leaves him open", _state() == PHASE_VULNERABLE, str(_state()))
	var open_frames := 0
	while _state() == PHASE_VULNERABLE and open_frames < 200:
		await get_tree().physics_frame
		open_frames += 1
	_check("the open window is short (<= 0.95 s)", open_frames / 60.0 <= 0.95, "%.2f s" % (open_frames / 60.0))
