class_name Ep2RopeHands
extends Node3D
## Lil Blunt's two gloves on the throwing rope, in the first person: the coil in his left hand and the hook swinging from his right, the
## cast, the line running out through his fist, and the haul, one hand past the other. The room owns the rope and the crate; this node
## owns where the fists are, and says where the line leaves them.
signal released                               # the hook has left his hand

enum Phase { AWAY, SWING, CAST, PAY_OUT, REEL, HOLD }

const RAISE_S := 0.34                         # his hands come up (and go down) in this long, as the gun goes the other way
const SWING_HZ := 1.55
const SWING_R := 0.30                         # m: the hook on its short line
const CAST_S := 0.30
const CAST_RELEASE := 0.17                    # into the cast
const STROKE_S := 0.52                        # one pull on the line
const PULL_SHARE := 0.56                      # of the stroke both fists pull; then the back one reaches past the front one
const PULL_M := 0.25
const FRONT_REACH := 0.66                     # m along the line from his chest
const BACK_REACH := FRONT_REACH - PULL_M
const CHEST := Vector3(0.03, -0.20, 0.10)     # from the eye: right, up, ahead - where the line comes in to him
const LEFT_COIL := Vector3(-0.21, -0.27, 0.50)
const RIGHT_SWING := Vector3(0.25, -0.13, 0.50)
const RIGHT_BACK := Vector3(0.36, 0.00, 0.40)
const RIGHT_THROWN := Vector3(0.10, -0.12, 0.72)
const LOW := Vector3(0.24, -0.72, 0.26)

var phase: int = Phase.AWAY
var strokes: int = 0
var _arms: Ep2PushArms
var _coil: Node3D
var _up: float = 0.0
var _t: float = 0.0
var _spin: float = 0.0
var _stroke: float = STROKE_S
var _front_left: bool = true                  # which hand is the front one between pulls
var _let_fly: bool = false
var _fists: Array = [Vector3.ZERO, Vector3.ZERO]
var _yaw: float = 0.0
var _eye: Vector3 = Vector3.ZERO


func build(coil: Node3D, env: Environment) -> void:
	name = "RopeHands"
	_arms = Ep2PushArms.new()
	add_child(_arms)
	_arms.build()
	_arms.match_scene(env)
	_coil = coil
	add_child(_coil)
	hide()


func take_up() -> void:
	phase = Phase.SWING
	_t = 0.0
	_let_fly = false
	strokes = 0
	_front_left = true
	_stroke = STROKE_S


func let_go() -> void:
	phase = Phase.AWAY


func cast() -> void:
	phase = Phase.CAST
	_t = 0.0
	_let_fly = false


func hold() -> void:
	phase = Phase.HOLD
	_stroke = STROKE_S


func reel() -> void:
	phase = Phase.REEL
	_t = 0.0


func can_pull() -> bool:
	return phase == Phase.HOLD and _stroke >= STROKE_S


func pull() -> void:
	_stroke = 0.0
	strokes += 1
	_front_left = not _front_left             # the back hand ends this stroke in front


## True while both hands are up or on their way: the gun stays out of the frame.
func busy() -> bool:
	return phase != Phase.AWAY or _up > 0.05


func is_up() -> bool:
	return phase != Phase.AWAY and _up > 0.95


## 0 at rest, 1 at the hardest moment of a pull.
func strain() -> float:
	var k: float = _stroke / (STROKE_S * PULL_SHARE)
	return sin(PI * clampf(k, 0.0, 1.0))


## [left, right] fists, the room's frame.
func fists() -> Array:
	return _fists


func front_fist() -> Vector3:
	return _fists[0] if _front_is_left() else _fists[1]


func back_fist() -> Vector3:
	return _fists[1] if _front_is_left() else _fists[0]


## Where the hook hangs while he still has it: swinging on its short line from his right hand.
func hook_in_hand() -> Vector3:
	var ahead := Vector3(sin(_yaw), 0.0, cos(_yaw))
	var side := Vector3(-ahead.z, 0.0, ahead.x)
	return (_fists[1] as Vector3) + (ahead * cos(_spin) * 0.8 + Vector3.UP * (sin(_spin) * 0.55 + 0.75) + side * (0.25 - 0.55 * cos(_spin))) * SWING_R


func _front_is_left() -> bool:
	var reached: bool = _stroke >= STROKE_S * (PULL_SHARE + (1.0 - PULL_SHARE) * 0.5)
	return _front_left if reached else not _front_left


func _at(p: Vector3) -> Vector3:
	var ahead := Vector3(sin(_yaw), 0.0, cos(_yaw))
	return _eye + Vector3(-ahead.z, 0.0, ahead.x) * p.x + Vector3.UP * p.y + ahead * p.z


## One frame: his eye, the way he looks, and where the far end of the line is.
func step(delta: float, eye: Vector3, look_yaw: float, look_pitch: float, far_end: Vector3) -> void:
	_eye = eye
	_up = move_toward(_up, 0.0 if phase == Phase.AWAY else 1.0, delta / RAISE_S)
	visible = _up > 0.01
	if not visible:
		return
	_t += delta
	var to_line: float = atan2(far_end.x - eye.x, far_end.z - eye.z)
	_yaw = look_yaw if phase in [Phase.SWING, Phase.CAST, Phase.AWAY] else look_yaw + clampf(wrapf(to_line - look_yaw, -PI, PI), -0.7, 0.7)
	var around := Vector3.UP
	var want: Array = [_at(LEFT_COIL), _at(RIGHT_SWING)]
	var tilt := Vector3.UP * clampf(look_pitch, -0.7, 0.5) * 0.42       # his hands follow his eyes up and down
	match phase:
		Phase.SWING:
			_spin += delta * TAU * SWING_HZ
			want = [_at(LEFT_COIL) + tilt, _at(RIGHT_SWING) + tilt + Vector3.UP * sin(_spin) * 0.035 + Vector3(sin(_yaw), 0, cos(_yaw)) * cos(_spin) * 0.035]
		Phase.CAST:
			var back: float = smoothstep(0.0, CAST_RELEASE * 0.55, _t)
			var out: float = smoothstep(CAST_RELEASE * 0.55, CAST_RELEASE * 1.25, _t)
			_spin += delta * TAU * SWING_HZ * 1.6
			want = [_at(LEFT_COIL) + tilt, _at(RIGHT_SWING.lerp(RIGHT_BACK, back).lerp(RIGHT_THROWN, out)) + tilt]
			if _t >= CAST_RELEASE and not _let_fly:
				_let_fly = true
				_fists = want
				released.emit()
			if _t >= CAST_S:
				phase = Phase.PAY_OUT
		Phase.PAY_OUT:
			var line: Vector3 = (far_end - _at(CHEST)).normalized()
			around = line
			want = [_at(LEFT_COIL) + tilt, _at(CHEST) + line * (FRONT_REACH + 0.015 * sin(_t * 34.0))]      # the line runs out through his fist
		Phase.REEL:
			var line: Vector3 = (far_end - _at(CHEST)).normalized()
			around = line
			var c: float = _t * TAU * 1.7
			want = [_at(CHEST) + line * (0.54 + 0.12 * cos(c)) + Vector3.UP * maxf(0.0, -sin(c)) * 0.07,
				_at(CHEST) + line * (0.54 - 0.12 * cos(c)) + Vector3.UP * maxf(0.0, sin(c)) * 0.07]
		Phase.HOLD:
			_stroke = minf(STROKE_S, _stroke + delta)
			var line: Vector3 = (far_end - _at(CHEST)).normalized()
			around = line
			want = _haul_fists(_at(CHEST), line)
	var e: float = _up * _up * (3.0 - 2.0 * _up)
	var ease: float = 1.0 if _up < 1.0 else 1.0 - exp(-delta * 26.0)
	for i in 2:
		var low: Vector3 = _at(Vector3(LOW.x * (-1.0 if i == 0 else 1.0), LOW.y, LOW.z))
		var goal: Vector3 = low.lerp(want[i], e)
		_fists[i] = goal if ease >= 1.0 or (_fists[i] as Vector3).distance_to(goal) > 0.9 else (_fists[i] as Vector3).lerp(goal, ease)
	_arms.pose(eye, _yaw, _fists, around, true)
	_coil.visible = phase in [Phase.SWING, Phase.CAST, Phase.PAY_OUT] or (phase == Phase.AWAY and _coil.visible)
	if _coil.visible:
		var ahead := Vector3(sin(_yaw), 0.0, cos(_yaw))
		_coil.transform = Transform3D(Basis(Vector3(-ahead.z, 0.0, ahead.x), 0.35).scaled(Vector3.ONE) * Basis(Vector3.UP, _yaw), (_fists[0] as Vector3))


## Both fists pull the line in to him; then the back one lets go, reaches over the front one and takes the next hold.
func _haul_fists(chest: Vector3, line: Vector3) -> Array:
	var front: float = FRONT_REACH
	var back: float = BACK_REACH
	var over: float = 0.0
	if _stroke < STROKE_S:
		var k: float = _stroke / STROKE_S
		if k < PULL_SHARE:
			var p: float = smoothstep(0.0, 1.0, k / PULL_SHARE)
			front -= PULL_M * p
			back -= PULL_M * p
		else:
			var r: float = smoothstep(0.0, 1.0, (k - PULL_SHARE) / (1.0 - PULL_SHARE))
			front = BACK_REACH
			back = lerpf(BACK_REACH - PULL_M, FRONT_REACH, r)
			over = sin(PI * r) * 0.09
	var a: Vector3 = chest + line * front
	var b: Vector3 = chest + line * back + Vector3.UP * over
	if _stroke >= STROKE_S:
		return _apart(a, b) if _front_left else _apart(b, a)
	return _apart(b, a) if _front_left else _apart(a, b)


## The two fists sit a little to either side of the line, never one inside the other.
func _apart(left: Vector3, right: Vector3) -> Array:
	var side := Vector3(-cos(_yaw), 0.0, sin(_yaw)) * 0.028
	return [left - side, right + side]

