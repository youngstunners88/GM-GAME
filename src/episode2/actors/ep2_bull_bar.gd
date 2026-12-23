class_name Ep2BullBar
extends SkeletonModifier3D
## Inferno at the saloon bar: he lays his rifle on it, takes his glass, drinks, sets the glass down and takes the rifle up again.
## Runs after Ep2BullHipFire. The rifle and the glass are moved in the world and his hands are solved onto them, so neither can slip.

signal rifle_set_down                              # the frame the rifle meets the bar
signal glass_set_down                              # the frame the glass meets the bar again
signal swallowed                                   # the rim is at his mouth and the glass tips

enum BarRifle { HELD, LAYING, ON_BAR, LIFTING }
enum Glass { NONE, REACHING, RAISING, TOAST, TO_MOUTH, SWALLOW, DOWN, LETTING_GO }

const LAY_S := 1.0
const LIFT_S := 0.9
const HANDS_OFF_S := 0.4                            # his hands leave the rifle, or close on it again
const GLASS_S := {Glass.REACHING: 0.5, Glass.RAISING: 0.6, Glass.TO_MOUTH: 0.7, Glass.SWALLOW: 1.0, Glass.DOWN: 0.85, Glass.LETTING_GO: 0.35}
const TILT_SIP := deg_to_rad(18.0)                  # as the rim reaches his mouth
const TILT_MAX := deg_to_rad(58.0)
const LEAN_MAX := 0.62
const REACH_K := 0.96
const HEAD_YAW_MAX := deg_to_rad(48.0)
const HEAD_BACK := deg_to_rad(13.0)
## The glass's middle in his left hand bone's frame (native metres): between thumb and fingertips, its rim standing clear above them.
const GLASS_IN_HAND := Vector3(0.028, -0.240, 0.040)
## His lips from the head joint, metres of the native 2.4 m model: forward, down, and to his right of the cigar.
const MOUTH := Vector3(-0.02, -0.075, 0.315)

var hero: Ep2BullHero = null
var rifle_state: int = BarRifle.HELD
var glass_state: int = Glass.NONE
var glass: Node3D = null
var glass_h := 0.11
## Who he talks to over his glass (world); INF = he looks straight ahead.
var look_at_point := Vector3.INF
var bar_xf := Transform3D()                         # the rifle at rest on the bar
var rim := Vector3.ZERO                             # the glass's rim, his mouth and his hand errors on the last drawn pose (gates)
var mouth := Vector3.ZERO
var right_palm := Vector3.ZERO
var glass_hand_error := NAN
var lean := 0.0
var _k := 0.0                                       # 0 = the rifle at his carry, 1 = on the bar
var _hands := 0.0                                   # both hands on the moving rifle
var _t := 0.0
var _spot := Transform3D()                          # the glass where it stood on the bar
var _sip := false
var _yaw := 0.0
var _dt := 0.0


static func install(h: Ep2BullHero) -> Ep2BullBar:
	if h == null or h.hip == null or h.rifle == null:
		return null
	var b := Ep2BullBar.new()
	b.name = "BullBar"
	b.hero = h
	h.bull.skeleton.add_child(b)
	return b


## Where the rifle lies: flat on its side, muzzle to his left along the bar, its origin over `at` and its lowest point on `at.y`.
func rest_on(at: Vector3, front: Vector3) -> Transform3D:
	var left: Vector3 = Vector3.UP.cross(front).normalized()
	var b := Basis(Vector3.UP, front, left).scaled(Vector3.ONE * hero._scale)
	var low: float = INF
	for mi in hero.rifle.find_children("*", "MeshInstance3D", true, false):
		var to_rifle: Transform3D = hero.rifle.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform
		for v in (mi as MeshInstance3D).mesh.get_faces():
			low = minf(low, (b * (to_rifle * v)).y)
	return Transform3D(b, at - Vector3.UP * low)


func lay(on: Transform3D) -> bool:
	if rifle_state != BarRifle.HELD or hero.hip.hold < 0.999:
		return false
	bar_xf = on
	_k = 0.0
	_hands = 1.0
	rifle_state = BarRifle.LAYING
	return true


func lift() -> bool:
	if rifle_state != BarRifle.ON_BAR or glass_state != Glass.NONE:
		return false
	rifle_state = BarRifle.LIFTING
	return true


func take_glass(g: Node3D, height: float) -> bool:
	if rifle_state != BarRifle.ON_BAR or _hands > 0.0 or glass_state != Glass.NONE:
		return false
	glass = g
	glass_h = height
	_spot = g.global_transform
	_sip = false
	_to(Glass.REACHING)
	return true


## Drink as soon as the glass is up.
func sip() -> void:
	_sip = true


## The rifle back in his hands and the glass back on the bar at once (the scene is left early).
func reset() -> void:
	if is_instance_valid(glass) and glass_state != Glass.NONE:
		glass.global_transform = _spot
	glass_state = Glass.NONE
	if rifle_state != BarRifle.HELD:
		hero.hip.hold = 1.0
	rifle_state = BarRifle.HELD
	hero.hip.solve_carry = false
	_k = 0.0
	_hands = 0.0


func holds_glass() -> bool:
	return glass_state >= Glass.RAISING and glass_state <= Glass.DOWN


func _to(state: int) -> void:
	glass_state = state
	_t = 0.0


func tick(dt: float) -> void:
	_dt = dt
	var hip: Ep2BullHipFire = hero.hip
	match rifle_state:
		BarRifle.LAYING:
			hip.hold = 1.0
			_k = minf(1.0, _k + dt / LAY_S)
			if _k >= 1.0:
				rifle_state = BarRifle.ON_BAR
				rifle_set_down.emit()
		BarRifle.ON_BAR:
			hip.hold = 0.0
			_hands = move_toward(_hands, 0.0, dt / HANDS_OFF_S)
		BarRifle.LIFTING:
			hip.hold = 0.0
			_hands = move_toward(_hands, 1.0, dt / HANDS_OFF_S)
			if _hands >= 1.0:
				_k = maxf(0.0, _k - dt / LIFT_S)
				if _k <= 0.0:
					rifle_state = BarRifle.HELD
					_hands = 0.0
					hip.hold = 1.0
	hip.solve_carry = rifle_state != BarRifle.HELD
	if glass_state == Glass.NONE:
		return
	_t += dt
	if glass_state == Glass.TOAST:
		if _sip:
			_to(Glass.TO_MOUTH)
		return
	if _t < float(GLASS_S[glass_state]):
		return
	match glass_state:
		Glass.TO_MOUTH: swallowed.emit()
		Glass.DOWN:
			glass.global_transform = _spot
			glass_set_down.emit()
	_to(Glass.NONE if glass_state == Glass.LETTING_GO else glass_state + 1)


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or hero == null or rifle_state == BarRifle.HELD:
		_yaw = 0.0
		return
	var bull: Ep2Actor = hero.bull
	var hip: Ep2BullHipFire = hero.hip
	var xf: Transform3D = sk.global_transform
	var front: Vector3 = Basis(Vector3.UP, bull.rotation.y) * Vector3.BACK
	var left: Vector3 = Vector3.UP.cross(front)
	var h: float = bull.height_m / 2.4
	var l: Array = [sk.find_bone("LeftArm"), sk.find_bone("LeftForeArm"), sk.find_bone("LeftHand")]
	var r: Array = [sk.find_bone("RightArm"), sk.find_bone("RightForeArm"), sk.find_bone("RightHand")]
	# --- the rifle, between his carry and the bar
	var rifle: Transform3D = bar_xf
	if _k < 1.0 and hip.rifle_valid:
		var e: float = _k * _k * (2.2 - 1.2 * _k)
		var q: Quaternion = hip.rifle_xf.basis.get_rotation_quaternion().slerp(bar_xf.basis.get_rotation_quaternion(), e)
		rifle = Transform3D(Basis(q).scaled(Vector3.ONE * hero._scale), hip.rifle_xf.origin.lerp(bar_xf.origin, e) + Vector3.UP * 0.14 * sin(PI * e))
	hip.rifle_xf = rifle
	hip.rifle_valid = true
	# --- the glass
	var grip_k: float = 0.0
	if glass_state != Glass.NONE:
		grip_k = 1.0
		if glass_state == Glass.REACHING: grip_k = smoothstep(0.0, 1.0, _t / float(GLASS_S[Glass.REACHING]))
		elif glass_state == Glass.LETTING_GO: grip_k = 1.0 - smoothstep(0.0, 1.0, _t / float(GLASS_S[Glass.LETTING_GO]))
	var held: Vector3 = _held(front, left, bull, h)
	var at_glass: Vector3 = _spot.origin + Vector3.UP * glass_h * 0.5
	var low_k: float = _low()
	# --- he bends over the bar as far as his arms need
	var need: float = 0.0
	if _hands > 0.0:
		need = maxf(_need(sk, xf, r, rifle * Ep2BullHipFire.WRIST_GRIP, left), _need(sk, xf, l, rifle * Ep2BullHipFire.FORE_GRIP, left)) * smoothstep(0.0, 1.0, _hands)
	if grip_k > 0.0:
		need = maxf(need, _need(sk, xf, l, at_glass, left) * grip_k * low_k)
	lean = need
	var spine: int = sk.find_bone("Spine")
	if need > 0.0 and spine >= 0:
		_turn(sk, xf, spine, Basis(left, need))
	# --- his head: to Lil Blunt while they talk, straight and back a little while he drinks
	var drinking: float = _drink_k()
	var want: float = 0.0
	if look_at_point.is_finite():
		var to: Vector3 = look_at_point - bull.global_position
		want = clampf(wrapf(atan2(to.x, to.z) - bull.rotation.y, -PI, PI), -HEAD_YAW_MAX, HEAD_YAW_MAX) * (1.0 - drinking)
	_yaw = lerpf(_yaw, want, 1.0 - exp(-5.0 * _dt))
	var neck: int = sk.find_bone("neck")
	var head: int = sk.find_bone("Head")
	var turn := Basis(Vector3.UP, _yaw * 0.5) * Basis(left, -HEAD_BACK * drinking * 0.5 - need * 0.35)
	for b in [neck, head]:
		if b >= 0: _turn(sk, xf, b, turn)
	var hw: Transform3D = xf * sk.get_bone_global_pose(head)
	var face: Basis = _face(sk, xf, head, left)
	mouth = hw.origin + face * (MOUTH * h)
	# --- hands
	var inv: Transform3D = xf.affine_inverse()
	if _hands > 0.0:
		var w: float = smoothstep(0.0, 1.0, _hands)
		hip.right_error = hip._hand_to(sk, r, rifle * Ep2BullHipFire.WRIST_GRIP, Ep2BullHero.RIGHT_PALM_M * h, inv, -left, w)
		hip.left_error = hip._hand_to(sk, l, rifle * Ep2BullHipFire.FORE_GRIP, Ep2BullHero.LEFT_PALM_M * h, inv, left, w)
	glass_hand_error = NAN
	if grip_k > 0.0 and is_instance_valid(glass):
		var g: Transform3D = _glass_pose(held, face)
		if holds_glass():
			glass.global_transform = g
		rim = g * Vector3(0.0, glass_h, 0.0)
		glass_hand_error = _hand_round(sk, xf, l, g, h, left, front, grip_k)
	right_palm = xf * sk.get_bone_global_pose(r[2]).origin


## Where the glass is held between the bar and his mouth (its rim's centre).
func _held(front: Vector3, left: Vector3, bull: Ep2Actor, h: float) -> Vector3:
	return bull.global_position + front * 0.62 * h + left * 0.34 * h + Vector3.UP * 1.62 * h


## 1 while the glass is down on the bar, 0 once it is up.
func _low() -> float:
	match glass_state:
		Glass.REACHING, Glass.LETTING_GO: return 1.0
		Glass.RAISING: return 1.0 - smoothstep(0.0, 1.0, _t / float(GLASS_S[Glass.RAISING]))
		Glass.DOWN: return smoothstep(0.0, 1.0, _t / float(GLASS_S[Glass.DOWN]))
	return 0.0


## 1 while the rim is at his mouth.
func _drink_k() -> float:
	match glass_state:
		Glass.TO_MOUTH: return smoothstep(0.0, 1.0, _t / float(GLASS_S[Glass.TO_MOUTH]))
		Glass.SWALLOW: return 1.0
		Glass.DOWN: return 1.0 - smoothstep(0.0, 0.5, _t / float(GLASS_S[Glass.DOWN]))
	return 0.0


## The glass this frame. It is placed by its rim, and tips toward him: the base lifts away.
func _glass_pose(held: Vector3, face: Basis) -> Transform3D:
	var up_at: Vector3 = _spot.origin + Vector3.UP * glass_h
	var at: Vector3 = up_at
	var tilt: float = 0.0
	match glass_state:
		Glass.RAISING:
			at = up_at.lerp(held, smoothstep(0.0, 1.0, _t / float(GLASS_S[Glass.RAISING])))
		Glass.TOAST:
			at = held
		Glass.TO_MOUTH:
			var k: float = _drink_k()
			at = held.lerp(mouth, k)
			tilt = TILT_SIP * smoothstep(0.6, 1.0, k)
		Glass.SWALLOW:
			at = mouth
			tilt = lerpf(TILT_SIP, TILT_MAX, smoothstep(0.0, 0.7, _t / float(GLASS_S[Glass.SWALLOW])))
		Glass.DOWN:
			var k: float = _t / float(GLASS_S[Glass.DOWN])
			at = mouth.lerp(up_at, smoothstep(0.0, 1.0, k)) + (held - (mouth + up_at) * 0.5) * 0.8 * sin(PI * smoothstep(0.0, 1.0, k))
			tilt = TILT_MAX * (1.0 - smoothstep(0.0, 0.35, k))
	var b: Basis = Basis(face.x, -tilt) * Basis(_spot.basis.get_rotation_quaternion())
	return Transform3D(b, at - b * Vector3(0.0, glass_h, 0.0))


## His left hand round the glass: its grip axis (Ep2BullHero.RIFLE_AXIS, thumb side up) along the glass, GLASS_IN_HAND on the glass's middle.
func _hand_round(sk: Skeleton3D, xf: Transform3D, l: Array, g: Transform3D, h: float, left: Vector3, front: Vector3, w: float) -> float:
	var was: Array = [sk.get_bone_pose_rotation(l[0]), sk.get_bone_pose_rotation(l[1]), sk.get_bone_pose_rotation(l[2])]
	var up: Vector3 = g.basis.y.normalized()
	var at: Vector3 = g * Vector3(0.0, glass_h * 0.5, 0.0)
	var err: float = 0.0
	for i in 4:
		err = hero.hip._hand_to(sk, l, at, GLASS_IN_HAND * h, xf.affine_inverse(), left, 1.0, left * 0.8 + Vector3.DOWN - front * 0.3)
		var axis: Vector3 = (xf.basis.orthonormalized() * sk.get_bone_global_pose(l[2]).basis.orthonormalized() * Ep2BullHero.RIFLE_AXIS).normalized()
		var cross: Vector3 = axis.cross(up)
		if cross.length() > 1e-4:
			_turn(sk, xf, l[2], Basis(cross.normalized(), axis.angle_to(up)))
	var hand: Transform3D = xf * sk.get_bone_global_pose(l[2])
	err = (hand.origin + hand.basis.orthonormalized() * (GLASS_IN_HAND * h)).distance_to(at)
	for i in 3:
		sk.set_bone_pose_rotation(l[i], (was[i] as Quaternion).slerp(sk.get_bone_pose_rotation(l[i]), w))
	return err


## The face's own axes (x = his left, y = up, z = out of his face) from the head bone on this pose.
func _face(sk: Skeleton3D, xf: Transform3D, head: int, _left: Vector3) -> Basis:
	var rest: Basis = sk.get_bone_global_rest(head).basis.orthonormalized()
	var body := Basis(Vector3.RIGHT, Vector3.UP, Vector3.BACK)
	return (xf.basis.orthonormalized() * sk.get_bone_global_pose(head).basis.orthonormalized() * rest.inverse() * body).orthonormalized()


## The smallest forward bend of the spine that brings arm `b` within reach of `to`.
func _need(sk: Skeleton3D, xf: Transform3D, b: Array, to: Vector3, left: Vector3) -> float:
	var spine: int = sk.find_bone("Spine")
	var pivot: Vector3 = xf * sk.get_bone_global_pose(spine).origin
	var arm: Vector3 = xf * sk.get_bone_global_pose(b[0]).origin - pivot
	var reach: float = Ep2BullHipFire._reach_m(sk, b, xf) * REACH_K
	if (pivot + arm).distance_to(to) <= reach:
		return 0.0
	var lo: float = 0.0
	var hi: float = LEAN_MAX
	for i in 12:
		var mid: float = (lo + hi) * 0.5
		if (pivot + arm.rotated(left, mid)).distance_to(to) > reach: lo = mid
		else: hi = mid
	return hi


## Turn bone `b` by `by` (a world rotation) about its own joint.
func _turn(sk: Skeleton3D, xf: Transform3D, b: int, by: Basis) -> void:
	var world: Basis = xf.basis.orthonormalized()
	var p: int = sk.get_bone_parent(b)
	var pb: Basis = sk.get_bone_global_pose(p).basis.orthonormalized() if p >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(b, (pb.inverse() * world.inverse() * by * world * sk.get_bone_global_pose(b).basis.orthonormalized()).get_rotation_quaternion())
