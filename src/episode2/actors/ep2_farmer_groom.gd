class_name Ep2FarmerGroom
extends RefCounted
## The farmer off his seat: parked at the water he climbs down, walks round the shaft to his donkey and brushes it while it drinks. When
## somebody he knows comes near he turns to him, lifts a hand, and goes back to the brush once he has left. All places are in the cart's own
## space (nose +Z, ground 0), all poses are solved on his own skeleton each frame from `clock`, so a save only needs that one number.

const SIT_S := 1.4                               # still on the seat after the wheels stop
const CLIMB_S := 3.0
const PACE := 0.78                               # m/s
const HIPS := 0.863                              # his rig's origin over the ground when he stands
const DOWN_AT := Vector3(0.98, 0.0, -0.02)
const PAST_SHAFT := Vector3(0.96, 0.0, 1.15)
const BY_HER := Vector3(0.70, 0.0, 1.84)
const BRUSH_YAW := -PI * 0.5
const STEPS := 4                                 # footsteps from the cart to her side, and then two on the spot as he turns to her
const TURN_STEPS := 2
const ANKLE := 0.157
const KNOWS_M := 3.4                             # he looks up at this distance
const FORGETS_M := 4.8
const TALK_S := 7.0                              # then he brushes on, looking over his shoulder
const STROKE_S := 1.7
## How each hand is modelled at rest: where the fingers point and where the palm looks (the left is a fist hanging from the wrist).
const HANDS := {"l": [Vector3(0.15, -1.0, 0.15), Vector3(-0.71, 0.0, -0.70)], "r": [Vector3(-0.75, -0.16, 0.65), Vector3(0.46, 0.74, 0.50)]}
const TURN_RATE := 2.3                           # rad/s

var cart: Node3D
var body: Node3D
var clock: float = 0.0
var turned: float = 0.0                          # 0 at the brush .. 1 facing who came
var talk_left: float = 0.0
var _near: bool = false
var _to := Vector3.INF
var _yaw: float = BRUSH_YAW
var _step: float = 0.0
var _sk: Skeleton3D
var _idx: Dictionary
var _unit: float
var _own: Dictionary = {}                        # per hand: from (along, palm) axes to the hand bone
var _brush: Node3D
var _back: Callable                              # (x, y, z) on her shoulder -> cart space, moved with her


func setup(at: Node3D, farmer: Node3D, skeleton: Skeleton3D, neck_point: Callable) -> bool:
	cart = at
	body = farmer
	_sk = skeleton
	_back = neck_point
	_idx = Ep2SeatPose.bones(_sk)
	if _idx.is_empty():
		return false
	_unit = _sk.global_basis.get_scale().x / cart.global_basis.get_scale().x
	for s in ["l", "r"]:
		var h: Transform3D = _sk.get_bone_global_rest(_idx["hand_" + s])
		var along: Vector3 = (HANDS[s][0] as Vector3).normalized()
		var palm: Vector3 = HANDS[s][1]
		palm = (palm - along * along.dot(palm)).normalized()
		_own[s] = Basis(along, palm, along.cross(palm)).inverse() * h.basis.orthonormalized()
	_brush = _make_brush()
	cart.add_child(_brush)
	return true


static func walk_s() -> float:
	return float(STEPS + TURN_STEPS) * step_s()


static func step_s() -> float:
	return (DOWN_AT.distance_to(PAST_SHAFT) + PAST_SHAFT.distance_to(BY_HER)) / PACE / STEPS


## The clock at which he is at her side with the brush going.
static func settled() -> float:
	return SIT_S + CLIMB_S + walk_s() + 0.7


func is_down() -> bool:
	return clock > SIT_S


func is_brushing() -> bool:
	return clock >= settled() and turned < 0.05


## Where he stands on the ground, in the cart's space.
func spot() -> Vector3:
	return Vector3(body.position.x, 0.0, body.position.z)


func reset() -> void:
	clock = 0.0
	turned = 0.0
	talk_left = 0.0
	_near = false
	_to = Vector3.INF
	_yaw = BRUSH_YAW
	if is_instance_valid(_brush):
		_brush.visible = false


## `who`: the man he knows, in the cart's space (INF: nobody). True on the frame he looks up at him.
func attend(delta: float, who: Vector3) -> bool:
	if clock < settled():
		return false
	var far: float = Vector2(who.x - body.position.x, who.z - body.position.z).length() if who.is_finite() else INF
	var came: bool = false
	if not _near and far < KNOWS_M:
		_near = true
		came = true
		talk_left = TALK_S
	elif _near and far > FORGETS_M:
		_near = false
		talk_left = minf(talk_left, 0.6)
	if who.is_finite():
		_to = who
	talk_left = maxf(0.0, talk_left - delta)
	return came


## `calls`: the cart wants him to face `calls_to` (the worker at the tailboard, a shot).
func advance(delta: float, calls: bool, calls_to: Vector3) -> void:
	clock += delta
	if clock < settled():
		return
	var up: bool = talk_left > 0.0 or calls
	var at: Vector3 = calls_to if calls else _to
	var want: float = atan2(at.x - body.position.x, at.z - body.position.z) if up and at.is_finite() else BRUSH_YAW
	var off: float = wrapf(want - _yaw, -PI, PI)
	var turn: float = clampf(off, -TURN_RATE * delta, TURN_RATE * delta)
	_yaw = wrapf(_yaw + turn, -PI, PI)
	_step = fposmod(_step + absf(turn) * 1.1, TAU) if absf(off) > 0.02 else 0.0
	turned = move_toward(turned, 1.0 if up else 0.0, delta / 0.7)


## The seated clip has just been sampled onto his skeleton; this puts him where `clock` says. `waves` 0..1 lifts his right hand.
func pose(waves: float, wave_t: float) -> void:
	var t: float = clock - SIT_S
	_brush.visible = clock > SIT_S + CLIMB_S
	if t < CLIMB_S:
		_climb(clampf(t / CLIMB_S, 0.0, 1.0))
		return
	var q: float = minf((t - CLIMB_S) / step_s(), float(STEPS + TURN_STEPS))      # footsteps taken
	var there: float = smoothstep(walk_s() - 0.3, walk_s() + 0.7, t - CLIMB_S)
	_stand(_on_way(q), _yaw if there >= 1.0 else _way_yaw(q), q, there, waves, wave_t)


## The middle of him and the way he faces after `q` footsteps.
static func _on_way(q: float) -> Vector3:
	var first: float = DOWN_AT.distance_to(PAST_SHAFT)
	var second: float = PAST_SHAFT.distance_to(BY_HER)
	var gone: float = clampf(q / STEPS, 0.0, 1.0) * (first + second)
	return DOWN_AT.lerp(PAST_SHAFT, gone / first) if gone < first else PAST_SHAFT.lerp(BY_HER, (gone - first) / second)


static func _way_yaw(q: float) -> float:
	var leg2: Vector3 = BY_HER - PAST_SHAFT
	var yaw: float = lerp_angle(PI * 0.5, 0.0, smoothstep(0.0, 1.6, q))
	yaw = lerp_angle(yaw, atan2(leg2.x, leg2.z), smoothstep(1.8, 3.0, q))
	return lerp_angle(yaw, BRUSH_YAW, smoothstep(STEPS - 0.6, STEPS + TURN_STEPS, q))


## [where a boot is, how far its toes tip, which way it points] after `q` footsteps: one boot swings, the other stays where it landed.
func _boot(s: String, q: float) -> Array:
	var mine: int = 0 if s == "l" else 1
	var i: int = int(floor(q))
	var swings: bool = i % 2 == mine and i < STEPS + TURN_STEPS
	var last: int = i if swings else i - 1                 # the footstep before which it landed where it is (or left from)
	var from: Array = _print(s, last - 2 if swings else last)
	if not swings:
		return [from[0], 0.0, from[1]]
	var to: Array = _print(s, i)
	var k: float = q - i
	var on: Vector3 = (from[0] as Vector3).lerp(to[0], smoothstep(0.0, 1.0, k)) + Vector3.UP * 0.085 * sin(PI * k)
	return [on, 0.5 * sin(PI * k) * (1.0 - k) - 0.2 * sin(PI * k) * k, lerp_angle(from[1], to[1], smoothstep(0.1, 0.9, k))]


## Where footstep `i` of boot `s` lands: half a step ahead of him as it touches down.
func _print(s: String, i: int) -> Array:
	var last: float = STEPS + TURN_STEPS
	var at: float = 0.0 if i < 0 else (i + 1.5 if i < STEPS else last)
	var yaw: float = _way_yaw(at)
	var side: float = 0.105 if s == "l" else -0.105
	return [_on_way(at) + Basis(Vector3.UP, yaw) * Vector3(side, ANKLE, _rests_ahead(s) if at >= last - 1.0 or i < 0 else 0.0), yaw]


static func _rests_ahead(s: String) -> float:
	return 0.05 if s == "l" else -0.03


# --- the poses ----------------------------------------------------------------------------------------------------------------------

func _s(p: Vector3) -> Vector3:
	return _to_sk * p


func _d(v: Vector3) -> Vector3:
	return (_to_sk.basis * v).normalized()


var _to_sk: Transform3D


func _root(at: Vector3, yaw: float) -> void:
	body.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	_to_sk = _sk.global_transform.affine_inverse() * cart.global_transform


func _rest() -> void:
	for b in _sk.get_bone_count():
		if not str(_sk.get_bone_name(b)).begins_with("Lip"):
			_sk.set_bone_pose_rotation(b, _sk.get_bone_rest(b).basis.get_rotation_quaternion())
	_sk.set_bone_pose_position(_idx.hips, _sk.get_bone_rest(_idx.hips).origin)


func _leg(s: String, ankle: Vector3, toes: float, yaw: float) -> void:
	var out: Vector3 = Basis(Vector3.UP, yaw) * Vector3(0.12 if s == "l" else -0.12, 0.0, 1.0)
	Ep2ArmIK.solve_two_bone(_sk, _idx["thigh_" + s], _idx["shin_" + s], _idx["foot_" + s], _s(ankle), _d(out))
	var flat: Basis = body.basis.inverse() * Basis(Vector3.UP, yaw + (0.14 if s == "l" else -0.14)) * Basis(Vector3.RIGHT, toes)
	Ep2SeatPose._set_global(_sk, _idx["foot_" + s], flat * _sk.get_bone_global_rest(_idx["foot_" + s]).basis.orthonormalized())


func _arm(s: String, wrist: Vector3, along: Vector3, palm: Vector3, elbow: Vector3, weight: float = 1.0) -> void:
	var ids: Array = [_idx["arm_" + s], _idx["fore_" + s], _idx["hand_" + s]]
	var was: Array = ids.map(func(b: int) -> Quaternion: return _sk.get_bone_pose_rotation(b))
	Ep2ArmIK.solve_two_bone(_sk, ids[0], ids[1], ids[2], _s(wrist), _d(elbow))
	var a: Vector3 = _d(along)
	var p: Vector3 = _d(palm)
	p = (p - a * p.dot(a)).normalized()
	Ep2SeatPose._set_global(_sk, ids[2], Basis(a, p, a.cross(p)) * (_own[s] as Basis))
	if weight < 1.0:
		for i in 3:
			_sk.set_bone_pose_rotation(ids[i], (was[i] as Quaternion).slerp(_sk.get_bone_pose_rotation(ids[i]), weight))


## Along the driver's floor, out over the edge, one boot to the ground and then the other, a hand on the side of the cart.
func _climb(u: float) -> void:
	var seat: Array = []
	for b in _sk.get_bone_count(): seat.append(_sk.get_bone_pose_rotation(b))
	var ankles: Dictionary = {}
	var toes: Dictionary = {}
	for s in ["l", "r"]:
		ankles[s] = cart.global_transform.affine_inverse() * (_sk.global_transform * _sk.get_bone_global_pose(_idx["foot_" + s]).origin)
	var yaw: float = PI * 0.5 * smoothstep(0.05, 0.42, u)
	var at: Vector3 = _curve([Vector3(0.0, 1.333, -0.77), Vector3(0.30, 1.46, -0.52), Vector3(0.70, 1.16, -0.22), DOWN_AT + Vector3(0, HIPS - 0.02, 0)], u)
	_root(at, yaw)
	_rest()
	var up: float = smoothstep(0.04, 0.5, u)
	for b in _sk.get_bone_count():
		if not str(_sk.get_bone_name(b)).begins_with("Lip"):
			_sk.set_bone_pose_rotation(b, (seat[b] as Quaternion).slerp(_sk.get_bone_pose_rotation(b), up))
	var lean: float = sin(PI * smoothstep(0.1, 1.0, u)) * 0.30
	Ep2SeatPose._turn(_sk, _idx.spine, Basis(Vector3.RIGHT, lean))
	var ground: Dictionary = {"l": _print("l", -1)[0], "r": _print("r", -1)[0]}
	var board: Dictionary = {"l": Vector3(0.52, 0.87 + ANKLE, -0.62), "r": Vector3(0.46, 0.87 + ANKLE, -0.44)}
	var goes: Dictionary = {"l": [0.06, 0.28, 0.40, 0.70], "r": [0.14, 0.38, 0.62, 0.94]}
	for s in ["l", "r"]:
		var g: Array = goes[s]
		var on: float = smoothstep(g[0], g[1], u)
		var off: float = smoothstep(g[2], g[3], u)
		var p: Vector3 = (ankles[s] as Vector3).lerp(board[s], on) + Vector3.UP * 0.07 * sin(PI * on)
		p = p.lerp(ground[s], off) + Vector3(0.10, 0.10, 0.0) * sin(PI * off)
		_leg(s, p, 0.35 * sin(PI * off), yaw)
	var hold: float = smoothstep(0.12, 0.32, u) * (1.0 - smoothstep(0.80, 0.98, u))
	_arm("l", Vector3(0.66, 1.43, -0.62), Vector3(0.5, -0.4, -0.6), Vector3.DOWN, Vector3(0.4, 0.2, -1.0), hold)
	var hang: float = smoothstep(0.10, 0.5, u)
	_hang("r", yaw, 0.10 * sin(PI * u), hang)
	_hang("l", yaw, 0.0, smoothstep(0.82, 1.0, u))


func _hang(s: String, yaw: float, swing: float, weight: float) -> void:
	if weight <= 0.0:
		return
	var face := Basis(Vector3.UP, yaw)
	var out: Vector3 = face * (Vector3.RIGHT if s == "l" else Vector3.LEFT)
	var fwd: Vector3 = face * Vector3.BACK
	var shoulder: Vector3 = _to_sk.affine_inverse() * _sk.get_bone_global_pose(_idx["arm_" + s]).origin
	_arm(s, shoulder + out * 0.05 + fwd * (0.05 + swing) + Vector3.DOWN * 0.47, Vector3.DOWN + fwd * 0.12, -out, -fwd + out * 0.3, weight)


func _stand(at: Vector3, yaw: float, steps: float, there: float, waves: float, wave_t: float) -> void:
	var face := Basis(Vector3.UP, yaw)
	var fwd: Vector3 = face * Vector3.BACK
	var left: Vector3 = face * Vector3.RIGHT
	var shuffle: float = sin(_step)
	var stepping: float = smoothstep(0.0, 0.5, steps) * (1.0 - smoothstep(STEPS - 0.5, STEPS + 0.5, steps))
	var phase: float = steps * 0.5
	var breath: float = sin(clock * 1.7)
	var brushing: float = there * (1.0 - turned)
	var since: float = TALK_S - talk_left
	if talk_left > 0.0 and waves <= 0.0:                                   # he lifts a hand to him, once
		waves = smoothstep(0.7, 1.1, since) * (1.0 - smoothstep(2.3, 2.8, since))
		wave_t = since
	var stroke: float = clock * TAU / STROKE_S
	var bob: float = 0.018 * cos(phase * TAU * 2.0) * stepping
	_root(at + Vector3.UP * (HIPS - 0.022 - 0.028 * stepping + bob) + left * (0.018 * sin(clock * 0.45) * (1.0 - stepping)) - fwd * 0.05 * brushing, yaw)
	_rest()
	Ep2SeatPose._turn(_sk, _idx.spine, Basis(Vector3.RIGHT, 0.16 * brushing + 0.05 + 0.008 * breath) * Basis(Vector3.UP, 0.07 * sin(stroke) * brushing + 0.09 * sin(phase * TAU) * stepping))
	Ep2SeatPose._turn(_sk, _idx.head, Basis(Vector3.RIGHT, 0.16 * brushing - 0.04))
	if brushing > 0.0 and _near and _to.is_finite():                       # back at the brush, he still looks round at him now and then
		var round_: float = clampf(wrapf(atan2(_to.x - at.x, _to.z - at.z) - yaw, -PI, PI), -1.0, 1.0)
		Ep2SeatPose._turn(_sk, _idx.head, Basis(Vector3.UP, round_ * brushing * smoothstep(0.55, 0.8, sin(clock * 0.8))))
	for s in ["l", "r"]:
		var side: Vector3 = left if s == "l" else -left
		if there >= 1.0:
			_leg(s, at + side * 0.105 + fwd * _rests_ahead(s) + Vector3.UP * (ANKLE + 0.05 * maxf(0.0, shuffle if s == "l" else -shuffle)), 0.0, yaw)
		else:
			var boot: Array = _boot(s, steps)
			_leg(s, boot[0], boot[1], boot[2])
		_hang(s, yaw, 0.13 * cos(phase * TAU) * stepping * (1.0 if s == "l" else -1.0), 1.0)
	if brushing > 0.0:
		# down her shoulder with the hair, off, back up; the other hand on her neck
		var down: float = 0.5 - 0.5 * cos(stroke)
		var lift: float = 0.05 * maxf(0.0, -sin(stroke))
		var along: float = 0.10 * sin(clock * 0.37)
		var on_her: Vector3 = _back.call(Vector3(lerpf(0.17, 0.225, down) + 0.045 + lift, lerpf(1.31, 1.00, down), 0.17 + along))
		_arm("r", on_her + Vector3(0.05, -0.09, -0.03), Vector3(-0.30, 0.9, 0.25), Vector3.LEFT, Vector3(0.5, -0.6, -0.6), brushing)
		var neck: Vector3 = _back.call(Vector3(0.15, 1.33, 0.42))
		_arm("l", neck + Vector3(0.12, 0.03, 0.0), Vector3(-0.85, 0.05, 0.4), Vector3(-0.5, -0.8, 0.0), Vector3(0.5, -0.8, 0.5), brushing)
	if turned > 0.0 and there >= 1.0:
		var shoulder: Vector3 = _to_sk.affine_inverse() * _sk.get_bone_global_pose(_idx.arm_r).origin
		var up: Vector3 = shoulder - left * (0.20 + 0.10 * sin(wave_t * 9.0)) + fwd * 0.20 + Vector3.UP * 0.18
		_arm("l", shoulder + left * 0.53 + fwd * 0.05 + Vector3.DOWN * (0.42 + 0.03 * sin(clock * 3.1)), Vector3.DOWN + fwd * 0.5, -left, -fwd + left * 0.5, turned)
		if waves > 0.0:
			_arm("r", up, Vector3.UP + fwd * 0.1, fwd, Vector3.DOWN - left * 0.4, waves * turned)
	_hold_brush()


func _hold_brush() -> void:
	var hand: Transform3D = _sk.get_bone_global_pose(_idx.hand_r)
	var axes: Basis = hand.basis.orthonormalized() * (_own.r as Basis).inverse()      # (along, palm, across) in skeleton space
	var back: Transform3D = _to_sk.affine_inverse()
	var turn: Basis = (back.basis.orthonormalized() * axes).orthonormalized()
	_brush.transform = Transform3D(turn, back * hand.origin + turn.x * 0.085 + turn.y * 0.035)


## A dandy brush: a wooden back and stiff pale bristles, lying in his palm (x along the hand, +y out of the palm).
func _make_brush() -> Node3D:
	var n := Node3D.new()
	n.name = "DandyBrush"
	n.visible = false
	for row in [[Vector3(0.125, 0.018, 0.055), 0.0, Color(0.42, 0.24, 0.12)], [Vector3(0.112, 0.024, 0.046), 0.02, Color(0.80, 0.70, 0.48)]]:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = row[0]
		mi.mesh = box
		mi.position.y = row[1]
		var mat := StandardMaterial3D.new()
		mat.albedo_color = row[2]
		mat.roughness = 0.9
		mi.material_override = mat
		n.add_child(mi)
	return n


static func _curve(p: Array, u: float) -> Vector3:
	var s: float = clampf(smoothstep(0.0, 1.0, u), 0.0, 0.9999) * (p.size() - 1)
	var i: int = int(s)
	var f: float = s - i
	return (p[i] as Vector3).cubic_interpolate(p[mini(i + 1, p.size() - 1)], p[maxi(i - 1, 0)], p[mini(i + 2, p.size() - 1)], f)
