class_name Ep2HotelGuest
extends RefCounted
## One window woman of the Grand Hotel once Lil Blunt has chosen her: she takes the Bitcoin from his hand, tucks it in her blouse, walks to
## Room 2 and sits on the bed until the night is slept. Then she gets up and walks back to her window. All positions are the hotel's own.

enum Stage { HOME, TAKE, WAIT, WALK, SETTLE, LOWER, SEATED, RISE, RETURN }

const F := Ep2GrandHotel.FLOOR_UP
const PACE := 0.85                                # m/s, an easy stroll
const COIN_MODEL := "res://src/episode2/assets/btc_coin.glb"
const COIN_SIZE := 0.075
const COIN_TRAVEL := Vector2(0.15, 0.75)          # seconds into the hand-over: the coin leaves his hand, lands in hers
const COIN_FROM := Vector3(0.16, -0.34, 0.42)     # his hand from his eye: right, up, ahead
const STAGGER := 2.2                              # seconds between two women setting off
const FACING := 0.25                              # rad: turned to him this nearly, she holds out her hand
const CLEAR := 0.85                               # m she keeps to whoever stands in her way
## Where each sits, side by side along the bed: [her mark in front of the seat, the way she faces, how far the seat is over a chair's].
const SEATS: Array = [
	[Vector3(1.66, F, -8.02), -PI * 0.5, 0.15],
	[Vector3(1.66, F, -7.44), -PI * 0.5, 0.15],
	[Vector3(1.66, F, -6.86), -PI * 0.5, 0.15],
]

var folk: Ep2TownFolk = null
var window: int = 0
var seat: int = 0
var stage: int = Stage.HOME
var has_coin: bool = false                        # she was handed the Bitcoin
var tucked: bool = false                          # ...and it is in her blouse
var _reaching: bool = false
var _hand: Ep2NpcGesture = null
var _palm_mark: Node3D = null                     # rides her hand bone, after every pose is laid on
var _coin: Node3D = null
var _from: Vector3 = Vector3.ZERO
var _t: float = 0.0
var _way: Array = []
var _can_sit: bool = false


func _init(who: Ep2TownFolk, at_window: int) -> void:
	folk = who
	window = at_window


## Teach her the walk and the seat; done once, the first time she is chosen.
func _learn() -> void:
	if _hand != null:
		return
	Ep2StrideWalk.install(folk, PACE)
	_can_sit = Ep2SeatPose.install(folk)
	folk.ease_m = 0.3
	_hand = Ep2NpcGesture.install(folk, {})
	if _hand != null:
		var arm: Dictionary = _hand._rig.right
		_palm_mark = Node3D.new()
		_palm_mark.name = "PalmMark"
		if not folk.attach_prop(_palm_mark, "RightHand", (arm.along as Vector3) * 0.085 + (arm.palm as Vector3) * 0.025):
			_palm_mark.free()


func is_home() -> bool:
	return stage == Stage.HOME


func is_on_her_way() -> bool:
	return stage in [Stage.WALK, Stage.RETURN]


func is_seated() -> bool:
	return stage == Stage.SEATED


## The floor points from her window to her seat (and, reversed, home again).
static func route(at_window: int, at_seat: int) -> Array:
	var x: float = Ep2GrandHotel.WINDOWS[at_window]
	var way: Array = [Vector3(x, F, -1.2)]
	if absf(x) > 0.5:
		way.append(Vector3(signf(x) * 0.9, F, -1.6))
	way.append_array([Vector3(0.0, F, -2.3), Vector3(0.0, F, -5.0), Vector3(0.6, F, -5.4), Vector3(2.6, F, -5.4), Vector3(2.95, F, -5.8), Vector3(2.95, F, -6.35)])
	var mark: Vector3 = SEATS[at_seat][0]
	way.append_array([Vector3(1.7, F, -6.45), Vector3(1.35, F, mark.z + 0.3), mark])
	return way


## `coin_from` (hotel space): his hand, when it is she who is handed the Bitcoin; Vector3.INF for one who comes along on the same coin.
func choose(at_seat: int, coin_from: Vector3, after: float, props: Node3D) -> void:
	_learn()
	seat = at_seat
	has_coin = coin_from.is_finite()
	tucked = false
	_t = 0.0 if has_coin else -after
	_reaching = false
	stage = Stage.TAKE if has_coin else Stage.WAIT
	if has_coin:
		_from = coin_from
		folk.stop()
		folk.play_clip("Idle")
		folk._gesture_left = 0.0
		_coin = _make_coin()
		props.add_child(_coin)
		_coin.position = _from


func _make_coin() -> Node3D:
	var n := Node3D.new()
	n.name = "HandedBitcoin"
	if ResourceLoader.exists(COIN_MODEL):
		var m := (load(COIN_MODEL) as PackedScene).instantiate() as Node3D
		n.add_child(m)
		var box: AABB = Ep2TownFolk._aabb(m)
		m.scale *= COIN_SIZE / maxf(0.001, maxf(box.size.x, maxf(box.size.y, box.size.z)))
		m.position = -box.get_center() * m.scale.x
	return n


## The night is over: up, and back to her window.
func dismiss() -> void:
	match stage:
		Stage.HOME, Stage.RETURN:
			return
		Stage.LOWER, Stage.SEATED:
			stage = Stage.RISE
			_t = 0.0
			_clip("StandUp", 0.2)
		_:
			_drop_coin()
			_go_home()


func _drop_coin() -> void:
	if is_instance_valid(_coin):
		_coin.queue_free()
	_coin = null


func _go_home() -> void:
	stage = Stage.RETURN
	_way = route(window, seat)
	_way.reverse()
	while _way.size() > 1 and _flat(_way[0]) > _flat(_way[1]) - 0.05:
		_way.pop_front()                               # from wherever on the way she turned back
	_way.append(home())
	folk.stop()
	folk.hold_clip("Idle")


func home() -> Vector3:
	return Vector3(Ep2GrandHotel.WINDOWS[window], F + Ep2GrandHotel.WINDOW_STEP, Ep2GrandHotel.CAST_Z)


func _flat(p: Vector3) -> float:
	return Vector2(p.x - folk.position.x, p.z - folk.position.z).length()


func _clip(name: String, blend: float) -> void:
	var was: float = folk.clip_blend
	folk.clip_blend = blend
	folk.hold_clip(name)
	folk.clip_blend = was


## `him` and `others`: Lil Blunt and the women she gives way to, in hotel space.
func tick(delta: float, him: Vector3, others: Array) -> void:
	_t += delta
	match stage:
		Stage.TAKE:
			folk.face_point(him)
			if not _reaching:
				if absf(wrapf(folk.facing - folk.rotation.y, -PI, PI)) > FACING and _t < 2.5:
					return                                 # she turns to him first
				_reaching = true
				_t = 0.0
				if _hand != null:
					_hand.play_gesture("keepsake", null, Ep2NpcGesture.KEEPSAKE_S)
			_tick_coin()
			if _t >= Ep2NpcGesture.KEEPSAKE_S + 0.5:
				_set_off()
		Stage.WAIT:
			folk.face_point(him)
			if _t >= 0.0:
				_set_off()
		Stage.WALK:
			if _advance(him, others):
				stage = Stage.SETTLE
				_t = 0.0
		Stage.SETTLE:
			folk.face_yaw(SEATS[seat][1])
			if absf(wrapf(folk.rotation.y - float(SEATS[seat][1]), -PI, PI)) < 0.06 or _t > 3.0:
				_t = 0.0
				stage = Stage.LOWER if _can_sit else Stage.SEATED
				_clip("SitDown" if _can_sit else "Idle", 0.25)
		Stage.LOWER:
			_seat_height(clampf(_t / Ep2SeatPose.MOVE_S, 0.0, 1.0))
			if _t >= Ep2SeatPose.MOVE_S:
				stage = Stage.SEATED
				_clip("SitIdle", 0.25)
		Stage.RISE:
			_seat_height(1.0 - clampf(_t / Ep2SeatPose.MOVE_S, 0.0, 1.0))
			if _t >= Ep2SeatPose.MOVE_S:
				_go_home()
		Stage.RETURN:
			if _advance(him, others):
				stage = Stage.HOME
				has_coin = false
				folk.hold_clip("Idle")


func _seat_height(k: float) -> void:
	folk._floor_y = F + float(SEATS[seat][2]) * smoothstep(0.0, 1.0, k)


func _set_off() -> void:
	_drop_coin()
	stage = Stage.WALK
	_way = route(window, seat)


## Along the route; stands still while Lil Blunt, or a woman who set off before her, is close ahead. True at the last point.
func _advance(him: Vector3, others: Array) -> bool:
	while not _way.is_empty() and _flat(_way[0]) < (0.25 if _way.size() > 1 else 0.08):
		_way.pop_front()
	if _way.is_empty():
		return not folk.is_walking()
	var ahead := Vector3(sin(folk.rotation.y), 0.0, cos(folk.rotation.y))
	for p in [him] + others:
		var to := Vector3(p.x - folk.position.x, 0.0, p.z - folk.position.z)
		if absf(p.y - folk.position.y) < 1.0 and to.length() < CLEAR and to.normalized().dot(ahead) > 0.35:
			folk.stop()
			return false
	if not folk.is_walking():
		folk.walk_path(_way, PACE)
	return false


func _tick_coin() -> void:
	if not is_instance_valid(_coin):
		return
	var k: float = smoothstep(COIN_TRAVEL.x, COIN_TRAVEL.y, _t)
	var palm: Vector3 = _palm()
	_coin.position = _from.lerp(palm, k) + Vector3.UP * 0.05 * sin(PI * k)
	_coin.rotation.x = -PI * 0.5 * (1.0 - k)
	if _t >= Ep2NpcGesture.KEEPSAKE_TUCK:
		tucked = true
		_drop_coin()


## The middle of her right palm as drawn (the gesture included), in hotel space.
func _palm() -> Vector3:
	return (folk.get_parent() as Node3D).to_local(_palm_mark.global_position) if is_instance_valid(_palm_mark) else folk.position + Vector3(0.0, 1.1, 0.0)
