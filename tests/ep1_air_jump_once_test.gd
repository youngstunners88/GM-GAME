extends Node2D
## One jump in the air, and only one, until his feet touch the ground. Real Player, real input actions, heights in px.
## Run: godot --headless --fixed-fps 60 res://tests/ep1_air_jump_once_test.tscn

const PLAYER := preload("res://src/player/player.tscn")
const LADDER := preload("res://src/level/ladder.tscn")
const FLOOR_TOP := 1000.0
const LEDGE_TOP := 400.0

class Dummy extends CharacterBody2D:
	var is_dead := false
	func take_damage(_n: int) -> void: is_dead = true

var p: Player
var failed: int = 0
var checks: int = 0

func _ready() -> void:
	_solid(Rect2(-3000, FLOOR_TOP, 6000, 60))
	_solid(Rect2(-600, LEDGE_TOP, 600, 20))      # the ledge ends at x 0
	_solid(Rect2(800, 200, 40, 800))             # the wall's left face is x 800
	StateMachine.change_state(StateMachine.State.TRANSITIONING)
	StateMachine.change_state(StateMachine.State.PLAYING)
	print("EP1 AIR JUMP ONCE:")
	await _presses_in_the_air()
	await _one_after_a_ledge()
	await _coyote_then_one()
	await _buffered_landing()
	await _wall_jump()
	await _stomp()
	await _ladder()
	await _dash_once()
	await _flight()
	print("EP1_AIR_JUMP_ONCE: %s (%d checks)" % ["ALL PASS" if failed == 0 else "%d FAILED" % failed, checks])
	get_tree().quit(1 if failed else 0)

func _check(what: String, ok: bool, seen: String) -> void:
	checks += 1
	if not ok: failed += 1
	print("  [%s] %s: %s" % ["PASS" if ok else "FAIL", what, seen])

func _solid(r: Rect2) -> void:
	var body := StaticBody2D.new()
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = r.size
	col.shape = shape
	body.position = r.get_center()
	body.add_child(col)
	add_child(body)

func _frames(n: int) -> void:
	for i in n: await get_tree().physics_frame

## A fresh player standing on the surface at `top`.
func _stand(x: float, top: float) -> void:
	for a in ["jump", "dash", "move_left", "move_right", "move_up"]: Input.action_release(a)
	if p: p.free()
	GameManager.player_health = GameManager.max_health
	p = PLAYER.instantiate()
	p.position = Vector2(x, top - 34.0)
	add_child(p)
	await _frames(12)

## Press jump, hold it `n` frames, let go for one; returns the highest point (smallest y) on the way.
func _jump(n: int = 20) -> float:
	var best: float = p.global_position.y
	Input.action_press("jump")
	for i in n:
		await get_tree().physics_frame
		best = minf(best, p.global_position.y)
	Input.action_release("jump")
	await get_tree().physics_frame
	return minf(best, p.global_position.y)

## How far a press lifts him above where he is, once he has stopped rising.
func _lift(n: int = 20) -> float:
	while p.velocity.y < 0.0: await get_tree().physics_frame
	var from: float = p.global_position.y
	return from - await _jump(n)

func _presses_in_the_air() -> void:
	await _stand(400, FLOOR_TOP)
	await _jump()
	var second: float = await _jump()
	while p.velocity.y < 0.0:
		await get_tree().physics_frame
		second = minf(second, p.global_position.y)
	var gained: float = 0.0
	for i in 10:                                 # presses 3 to 12, all before he lands
		gained += maxf(0.0, second - await _jump(3))
	_check("height gained by presses 3 to 12 in the air is zero", is_zero_approx(gained) and not p.is_on_floor(),
		"%.1f px, on floor %s" % [gained, p.is_on_floor()])
	await _frames(90)
	await _jump()
	var again: float = await _lift()
	_check("the ground gives the air jump back", again > 50.0, "%.1f px" % again)

func _one_after_a_ledge() -> void:
	await _stand(-60, LEDGE_TOP)
	Input.action_press("move_right")
	while p.is_on_floor(): await get_tree().physics_frame
	await _frames(12)
	var first: float = await _lift()
	var next: float = await _lift(3)
	_check("walking off a ledge leaves one air jump", first > 50.0 and next < 1.0, "first %.1f px, second %.1f px" % [first, next])

func _coyote_then_one() -> void:
	await _stand(-60, LEDGE_TOP)
	Input.action_press("move_right")
	while p.is_on_floor(): await get_tree().physics_frame
	await _frames(2)
	var late: float = await _lift(26)
	var air: float = await _lift()
	var next: float = await _lift(3)
	_check("coyote time gives the full jump, then one air jump", late > 80.0 and air > 50.0 and next < 1.0,
		"%.1f, %.1f, %.1f px" % [late, air, next])

func _buffered_landing() -> void:
	await _stand(400, FLOOR_TOP)
	await _jump()
	await _jump()
	while p.global_position.y < FLOOR_TOP - 32.0 - 40.0: await get_tree().physics_frame
	Input.action_press("jump")                   # a little early: the buffer jumps on landing
	var up: float = 0.0
	for i in 20:
		await get_tree().physics_frame
		up = p.velocity.y
		if up < 0.0: break
	Input.action_release("jump")
	await _frames(2)                             # still inside the coyote time of that landing
	Input.action_press("jump")
	await _frames(2)
	var first: float = p.velocity.y
	await _frames(16)
	Input.action_release("jump")
	await _frames(2)
	var next: float = await _lift(3)
	_check("an early press still jumps on landing", up < -350.0, "%.0f px/s" % up)
	_check("a press right after that jump is the air jump, and the only one", first < -300.0 and first > p.double_jump_force - 1.0 and next < 1.0,
		"it sets %.0f px/s, the next lifts %.1f px" % [first, next])

func _wall_jump() -> void:
	await _stand(700, FLOOR_TOP)
	Input.action_press("move_right")
	await _jump()
	await _jump()
	for i in 60:
		if p.input_handler.is_wall_sliding: break
		await get_tree().physics_frame
	var x: float = p.global_position.x
	Input.action_press("jump")
	await _frames(2)
	Input.action_release("move_right")
	Input.action_release("jump")
	_check("wall jump after a spent air jump", p.velocity.x < -200.0 and p.velocity.y < 0.0, "from x %.0f: velocity %s" % [x, p.velocity])
	var spent: float = await _lift(3)
	_check("a wall jump does not give a spent air jump back", spent < 1.0, "%.1f px" % spent)
	await _stand(700, FLOOR_TOP)
	Input.action_press("move_right")
	await _jump()
	var best: float = p.global_position.y
	var offs: int = 0
	for i in 400:                                # as greedy as he can be on one wall
		if p.is_on_floor(): break
		Input.action_release("jump")
		await get_tree().physics_frame
		if p.input_handler.is_wall_sliding or p.velocity.y > 0.0:
			Input.action_press("jump")
			await _frames(3)
			if p.velocity.x < -200.0: offs += 1
		best = minf(best, p.global_position.y)
	_check("one wall gives one wall jump, so he comes down again", offs == 1 and p.is_on_floor(),
		"%d wall jumps, %.0f px up, on floor %s" % [offs, FLOOR_TOP - 32.0 - best, p.is_on_floor()])
	_solid(Rect2(600, 200, 40, 700))             # a second wall opposite, for the way up between two
	await _stand(700, FLOOR_TOP)
	Input.action_press("move_right")
	await _jump()
	var sides: Array = []
	for i in 200:
		if sides.size() == 3: break
		Input.action_release("jump")
		await get_tree().physics_frame
		if p.input_handler.is_wall_sliding:
			var right: bool = p.input_handler.facing_right
			Input.action_press("jump")
			await _frames(2)
			sides.append("right" if right else "left")
			Input.action_release("move_right" if right else "move_left")
			Input.action_press("move_left" if right else "move_right")
	_check("two walls can still be climbed side to side", sides == ["right", "left", "right"], str(sides))

func _stomp() -> void:
	await _stand(400, FLOOR_TOP)
	await _jump()
	await _jump()
	while p.velocity.y < 60.0: await get_tree().physics_frame
	var foe := Dummy.new()
	foe.position = p.position + Vector2(0, 40)
	add_child(foe)
	var hit: bool = p._try_stomp(foe)
	var bounce: float = p.velocity.y
	await _frames(20)
	var first: float = await _lift()
	var next: float = await _lift(3)
	foe.free()
	_check("the bounce off an enemy gives one air jump", hit and bounce < -250.0 and first > 50.0 and next < 1.0,
		"bounce %.0f px/s, then %.1f and %.1f px" % [bounce, first, next])

func _ladder() -> void:
	var ladder: Node2D = LADDER.instantiate()
	ladder.position = Vector2(416, 700)
	ladder.height = 300.0
	add_child(ladder)
	await _stand(400, FLOOR_TOP)
	ladder.position.x = 5000.0                   # out of the way until the air jump is spent
	await _frames(3)
	await _jump()
	await _jump()
	ladder.position.x = 416.0
	await _frames(3)
	Input.action_press("move_up")
	await _frames(6)
	var on: bool = p._climbing
	Input.action_release("move_up")
	await _jump(26)
	ladder.position.x = 5000.0
	await _frames(3)
	var first: float = await _lift()
	var next: float = await _lift(3)
	ladder.free()
	_check("a jump off a ladder leaves one air jump", on and first > 50.0 and next < 1.0, "climbing %s, then %.1f and %.1f px" % [on, first, next])

func _dash_once() -> void:
	await _stand(-1500, FLOOR_TOP)
	await _jump(26)
	var dashes: int = 0
	for i in 3:                                  # one every 0.5 s cooldown, all in the air
		Input.action_press("dash")
		await _frames(2)
		if p.velocity.x > 350.0: dashes += 1
		Input.action_release("dash")
		p.position.y = 300.0
		await _frames(34)
	_check("one air dash until he lands", dashes == 1 and not p.is_on_floor(), "%d of 3 presses dashed" % dashes)

func _flight() -> void:
	await _stand(400, FLOOR_TOP)
	GameManager.activate_power_up("fly", 5.0)
	var from: float = p.global_position.y
	Input.action_press("jump")
	await _frames(120)
	Input.action_release("jump")
	var rose: float = from - p.global_position.y
	GameManager.deactivate_power_up()
	_check("the bong still flies while jump is held", rose > 480.0, "%.0f px in 2 s" % rose)
