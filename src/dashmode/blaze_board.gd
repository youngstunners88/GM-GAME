class_name BlazeBoard
extends Node2D
## The magic skateboard of a Blaze Rush course. It waits, glowing, at the start of the course's board stretch; Lil Blunt rides onto it, it
## lifts him over the gap and the candles, left / right leans him forward or back, a tap pops it, and it sets him down at the far end.

enum State { WAITING, RIDDEN, LEAVING }

const STEER_MAX: float = 140.0            # px/s on top of the run's own speed
const STEER_ACCEL: float = 900.0
const STEER_DECEL: float = 1100.0
const LIFT_RATE: float = 8.0              # how briskly it closes on its flying height, 1/s
const BOB_PX: float = 6.0
const BOB_S: float = 1.8
const POP_VELOCITY: float = -430.0
const LANDING_PX: float = 70.0            # the last stretch, where it comes down to the floor
const REST_HEIGHT: float = 16.0           # the deck above the floor while it waits
const DECK_UNDER_HIM: float = 19.0        # from his centre down to the deck
const LANDED_HEIGHT: float = 34.0         # his centre above the floor when it lets him off
const LEAVE_S: float = 0.7

const DECK := Color(0.16, 0.52, 0.18)
const DECK_LIP := Color(0.55, 1.0, 0.25)
const GRIP := Color(0.34, 0.78, 0.30)
const TRUCK := Color(0.66, 0.66, 0.72)
const WHEEL := Color(0.98, 0.78, 0.25)
const OUTLINE := Color(0.03, 0.08, 0.04)

var state: int = State.WAITING
var zone: Dictionary = {}
var ground_y: float = 500.0
var steer: float = 0.0
var popping: bool = false
var _t: float = 0.0
var _leave_t: float = 0.0
var _smoke: CPUParticles2D = null
var _glow: Sprite2D = null


func setup(board_zone: Dictionary, floor_y: float, glow: Texture2D) -> void:
	zone = board_zone
	ground_y = floor_y
	name = "MagicBoard"
	_glow = Sprite2D.new()
	_glow.texture = glow
	_glow.modulate = Color(1.0, 0.88, 0.55, 0.55)
	_glow.scale = Vector2(120.0, 46.0) / Vector2(glow.get_size())
	_glow.position = Vector2(0.0, 12.0)
	_glow.show_behind_parent = true
	add_child(_glow)
	var leaf_path := "res://src/assets/sprites/sprite_item_weed-leaf.png"
	if ResourceLoader.exists(leaf_path):
		var leaf := Sprite2D.new()
		leaf.texture = load(leaf_path)
		leaf.scale = Vector2.ONE * 15.0 / float(leaf.texture.get_height())
		leaf.position = Vector2(0.0, 2.0)
		add_child(leaf)
	_smoke = CPUParticles2D.new()
	_smoke.texture = load("res://src/assets/sprites/fx_dot.png")
	_smoke.amount = 22
	_smoke.lifetime = 0.7
	_smoke.position = Vector2(-34.0, 8.0)
	_smoke.direction = Vector2(-1.0, 0.25)
	_smoke.spread = 14.0
	_smoke.gravity = Vector2(0.0, -30.0)
	_smoke.initial_velocity_min = 30.0
	_smoke.initial_velocity_max = 80.0
	_smoke.scale_amount_min = 0.3
	_smoke.scale_amount_max = 0.7
	_smoke.color = Color(0.86, 0.86, 0.88, 0.5)
	_smoke.emitting = false
	add_child(_smoke)
	park()


func park() -> void:
	state = State.WAITING
	steer = 0.0
	popping = false
	modulate.a = 1.0
	rotation = 0.0
	visible = not zone.is_empty()
	_smoke.emitting = false
	position = Vector2(float(zone.get("start", 0.0)), ground_y - REST_HEIGHT)


func covers(x: float) -> bool:
	return not zone.is_empty() and x >= float(zone["start"]) and x < float(zone["end"])


func is_ridden() -> bool:
	return state == State.RIDDEN


func mount() -> void:
	state = State.RIDDEN
	steer = 0.0
	popping = false
	_t = 0.0
	_smoke.emitting = true


func leave() -> void:
	state = State.LEAVING
	_leave_t = 0.0


## His velocity while he rides: the run's speed plus his lean, and the lift that holds the flying height (or a pop on its way back to it).
func ride(at: Vector2, velocity: Vector2, run_speed: float, lean: float, pop: bool, gravity: float, delta: float) -> Vector2:
	_t += delta
	steer = move_toward(steer, lean * STEER_MAX, (STEER_ACCEL if absf(lean) > 0.05 else STEER_DECEL) * delta)
	var height: float = float(zone["path_height"]) + BOB_PX * sin(_t * TAU / BOB_S)
	var landing: bool = at.x > float(zone["end"]) - LANDING_PX
	if landing:
		height = LANDED_HEIGHT
	var target: float = ground_y - height
	var up: float = velocity.y
	if pop and not popping and not landing:
		popping = true
		up = POP_VELOCITY
	if popping:
		up += gravity * delta
		popping = not (up > 0.0 and at.y >= target)
	if not popping:
		up = (target - at.y) * LIFT_RATE
	return Vector2(run_speed + steer, up)


## The board's own movement each frame: bobbing where it waits, under his feet, or off ahead on its own once he is down.
func follow(rider: Vector2, velocity: Vector2, delta: float) -> void:
	match state:
		State.WAITING:
			_t += delta
			position.y = ground_y - REST_HEIGHT - 3.0 * (1.0 + sin(_t * 3.0))
		State.RIDDEN:
			position = position.lerp(rider + Vector2(0.0, DECK_UNDER_HIM), minf(1.0, delta * 30.0))
			position.x = rider.x
			rotation = lerp_angle(rotation, clampf(velocity.y / 1400.0, -0.35, 0.35), minf(1.0, delta * 10.0))
		State.LEAVING:
			_leave_t += delta
			position += Vector2(620.0, -260.0 * _leave_t / LEAVE_S) * delta
			rotation = lerp_angle(rotation, -0.3, minf(1.0, delta * 6.0))
			modulate.a = clampf(1.0 - _leave_t / LEAVE_S, 0.0, 1.0)
			visible = _leave_t < LEAVE_S
			_smoke.emitting = false
	_glow.modulate.a = 0.45 + 0.15 * sin(_t * 5.0)


func _draw() -> void:
	for x: float in [-19.0, 19.0]:
		draw_rect(Rect2(x - 4.0, 3.0, 8.0, 5.0), TRUCK)
		draw_circle(Vector2(x, 11.0), 6.5, OUTLINE)
		draw_circle(Vector2(x, 11.0), 5.0, WHEEL)
		draw_circle(Vector2(x, 11.0), 1.8, OUTLINE)
	var top := PackedVector2Array([Vector2(-37, -8), Vector2(-27, -3), Vector2(27, -3), Vector2(37, -8)])
	var bottom := PackedVector2Array([Vector2(38, -3), Vector2(28, 4), Vector2(-28, 4), Vector2(-38, -3)])
	var deck: PackedVector2Array = top + bottom
	draw_colored_polygon(deck, DECK)
	draw_polyline(deck + PackedVector2Array([deck[0]]), OUTLINE, 2.0, true)
	draw_polyline(top, DECK_LIP, 3.0, true)
	draw_line(Vector2(-24, 1.0), Vector2(24, 1.0), GRIP, 2.0)
