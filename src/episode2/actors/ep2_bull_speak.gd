class_name Ep2BullSpeak
extends SkeletonModifier3D
## Inferno talking on his feet: his right hand makes the gesture that goes with the words and his head stays on whoever he talks to.
## Runs after Ep2BullHipFire, and only while his right hand is free (rifle at his side, or lying on the bar).

const EASE_IN := 0.34
const EASE_OUT := 0.42
const LATE := 0.7                                # a gesture his hand was not free for in time is let go
const LOOK_MAX := deg_to_rad(50.0)
## Line id -> [gesture, aim ("" = none), the words it lands on, seconds held].
const CUES: Dictionary = {
	"town_bullback_00": [["point", "Gatling", "Gatling", 0.9], ["open", "", "little man", 0.7]],
	"town_bullback_01": [["beckon", "", "Come on", 0.9]],
	"town_body_00": [["brim", "", "Evening", 0.6]],
	"town_body_02": [["point", "Fallen", "who put", 1.0]],
	"town_body_04": [["open", "", "A bird", 0.9]],
	"town_inferno_license_0": [["open", "", "already got", 0.9], ["low", "", "in the door", 0.8]],
	"town_inferno_license_1": [["open", "", "real weight", 1.2], ["chest", "", "sits on the vault", 1.0], ["point", "Office", "back to Mike Dean", 1.2],
		["open", "", "Or bond", 0.9], ["away", "", "ain't carrying", 1.1]],
	"town_drinks_03": [["chest", "", "my cousin", 0.8], ["open", "", "new kettle", 0.7]],
	"town_drinks_04": [["low", "", "lie low", 0.9], ["you", "", "Stay out", 0.8]],
}

var hero: Ep2BullHero = null
## Aim name -> world point.
var aims: Dictionary = {}
## Whoever he talks to (world, at the feet); INF = nobody.
var listener := Vector3.INF
## His wrist and where it was sent on the last drawn pose (gates).
var wrist := Vector3.INF
var wrist_goal := Vector3.INF
var _pending: Array = []                         # [begin time, kind, aim, hold]
var _clock := 0.0
var _kind := ""
var _aim: Variant = null
var _ends := -1.0
var _since := 0.0
var _ramp := 0.0
var _yaw := 0.0
var _dt := 0.0


func play_line(id: String) -> void:
	_pending.clear()
	for cue in CUES.get(id, []):
		_pending.append([_clock + maxf(0.0, Ep2NpcGesture.said_at(id, cue[2]) - EASE_IN), cue[0], aims.get(cue[1]), float(cue[3])])


func drawn() -> String:
	return _kind if _ramp > 0.0 else ""


func raised() -> float:
	return smoothstep(0.0, 1.0, _ramp)


func hand_free() -> bool:
	if hero.bar != null and hero.bar.rifle_state != Ep2BullBar.BarRifle.HELD:
		return hero.bar.right_hand_free()
	return hero.hip.easy > 0.6 and hero.hip.bars < 0.001 and hero.bull.reach_weight("Right") <= 0.01


func tick(dt: float) -> void:
	_dt = dt
	_clock += dt
	_since += dt
	var free: bool = hand_free() and not hero.bull.is_walking()
	while not _pending.is_empty() and _clock > float(_pending[0][0]) + LATE:
		_pending.pop_front()
	if not free:
		_ends = -1.0
	elif not _pending.is_empty() and _clock >= float(_pending[0][0]):
		if _ramp <= 0.0:
			var cue: Array = _pending.pop_front()
			_kind = cue[1]
			_aim = cue[2]
			_ends = _clock + EASE_IN + float(cue[3])
			_since = 0.0
		else:
			_ends = -1.0
	var held: bool = _ends > _clock
	_ramp = move_toward(_ramp, 1.0 if held else 0.0, dt / (EASE_IN if held else EASE_OUT))


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or hero == null:
		return
	var bull: Ep2Actor = hero.bull
	var xf: Transform3D = sk.global_transform
	var body := Basis(Vector3.UP, bull.rotation.y)
	var left: Vector3 = body.x
	var fwd: Vector3 = body.z
	var up := Vector3.UP
	if not hero.rifle_at_bar():
		_turn_head(sk, bull)
	var w: float = raised()
	if w <= 0.0:
		return
	var h: float = bull.height_m / 2.4
	var b: Array = [sk.find_bone("RightArm"), sk.find_bone("RightForeArm"), sk.find_bone("RightHand")]
	var sh: Vector3 = xf * sk.get_bone_global_pose(b[0]).origin
	var beat: float = sin(_since * 5.0)
	var at: Vector3 = sh + (fwd * 0.46 - up * (0.34 - 0.03 * beat) - left * 0.10) * h
	var along: Vector3 = fwd * 0.85 - left * 0.35 + up * 0.20
	var palm: Vector3 = up + left * 0.25
	match _kind:
		"point":
			var to: Vector3 = (_aim as Vector3) - sh if _aim is Vector3 else fwd
			var flat := Vector3(to.x, 0.0, to.z)
			var off: float = clampf(wrapf(atan2(flat.x, flat.z) - bull.rotation.y, -PI, PI), deg_to_rad(-120.0), deg_to_rad(35.0))
			var dir: Vector3 = (Basis(up, off) * fwd + up * clampf(to.y / maxf(flat.length(), 0.1), -0.45, 0.30)).normalized()
			at = sh + dir * Ep2BullHipFire._reach_m(sk, b, xf) * 0.94
			along = dir
			palm = left * 0.8 - up * 0.6
		"you":
			at = sh + (fwd * 0.60 - up * (0.16 - 0.03 * beat) + left * 0.12) * h
			along = fwd + left * 0.10
			palm = left * 0.8 - up * 0.6
		"beckon":
			var pull: float = 0.5 + 0.5 * sin(_since * 7.0)
			at = sh + (fwd * (0.52 - 0.12 * pull) - up * 0.26 - left * 0.14) * h
			along = fwd * (1.0 - 0.7 * pull) + up * (0.25 + 0.9 * pull)
			palm = up * (1.0 - 0.6 * pull) - fwd * (0.3 + 0.7 * pull)
		"brim":
			var head: Vector3 = xf * sk.get_bone_global_pose(sk.find_bone("Head")).origin
			at = head + (fwd * 0.24 + up * 0.02 - left * 0.27) * h
			along = up * 0.75 + left * 0.45 + fwd * 0.15
			palm = -fwd * 0.3 + left * 0.8 - up * 0.3
		"chest":
			var other: Vector3 = xf * sk.get_bone_global_pose(sk.find_bone("LeftArm")).origin
			at = (sh + other) * 0.5 + (fwd * 0.40 - up * 0.22 - left * 0.20) * h
			along = left * 0.9 + up * 0.25 - fwd * 0.15
			palm = -fwd
		"low":
			at = sh + (fwd * 0.44 - up * (0.52 + 0.05 * beat) - left * 0.14) * h
			along = fwd + left * 0.10
			palm = -up
		"away":
			var sweep: float = smoothstep(0.15, 0.7, _since)
			at = sh + (fwd * 0.46 - up * 0.28 + left * lerpf(0.18, -0.30, sweep)) * h
			along = fwd * 0.6 + (left * lerpf(0.5, -0.8, sweep)) + up * 0.15
			palm = -up * 0.8 + fwd * 0.4
	along = along.normalized()
	palm = (palm - along * palm.dot(along)).normalized()
	var hand: Basis = Ep2BullHipFire._rifle_basis(along, palm) * Ep2BullHipFire._rifle_basis(up, Ep2BullHipFire.RIGHT_NORMAL.normalized()).transposed()
	Ep2BullHipFire._place_hand(sk, b, at, hand, Vector3.ZERO, xf.affine_inverse(), -left * 0.7 - up - fwd * 0.2, w)
	Ep2BullHipFire._bend_fingers(sk, true, Vector2(0.22, 0.25) * w, 0.0)
	wrist = xf * sk.get_bone_global_pose(b[2]).origin
	wrist_goal = at


## His face to whoever he talks to, with a small nod on the beat of a gesture.
func _turn_head(sk: Skeleton3D, bull: Ep2Actor) -> void:
	var want: float = 0.0
	if listener.is_finite() and hero.hip.easy > 0.0 and not bull.is_walking():
		var to: Vector3 = listener - bull.global_position
		want = clampf(wrapf(atan2(to.x, to.z) - bull.rotation.y, -PI, PI), -LOOK_MAX, LOOK_MAX)
	_yaw = lerpf(_yaw, want, 1.0 - exp(-5.0 * _dt))
	var nod: float = 0.07 * raised() * sin(_since * 5.0) + (0.16 * raised() if _kind == "brim" else 0.0)
	if absf(_yaw) < 0.001 and absf(nod) < 0.001:
		return
	var turn := Basis(Vector3.UP, _yaw * 0.5) * Basis(Basis(Vector3.UP, bull.rotation.y).x, nod * 0.5)
	for name in ["neck", "Head"]:
		var b: int = sk.find_bone(name)
		if b >= 0:
			Ep2BullBar.turn_bone(sk, sk.global_transform, b, turn)
