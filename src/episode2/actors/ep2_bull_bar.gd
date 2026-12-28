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
const BACKLIT_S := 0.5                              # his left side turns to the lamps behind the bar, or away from them again
const HANDS_OFF_S := 0.4                            # his hands leave the rifle, or close on it again
const GLASS_S := {Glass.REACHING: 0.5, Glass.RAISING: 0.6, Glass.TO_MOUTH: 0.7, Glass.SWALLOW: 1.0, Glass.DOWN: 0.85, Glass.LETTING_GO: 0.35}
const TILT_SIP := deg_to_rad(18.0)                  # as the rim reaches his mouth
const TILT_MAX := deg_to_rad(33.0)
const LEAN_MAX := 0.62
const REACH_K := 0.96
## To reach the glass on the bar he also turns his chest and brings the left shoulder forward (radians).
const REACH_TWIST := 0.25
const REACH_SHOULDER := 0.35
const HEAD_YAW_MAX := deg_to_rad(48.0)
const HEAD_BACK := deg_to_rad(13.0)
## How his left hand closes round the glass, on the bar (the hand steep, resting on the wood) and lifted (a fist, the rim standing above it):
## the glass's middle in the hand bone's frame (native metres), how far the glass leans from the thumb side toward the wrist, the bend of
## knuckles, middle joints and thumb, and the turn of the palm about the glass from facing his right toward facing him (radians).
const GRIP_BAR := {"at": Vector3(-0.107, -0.182, -0.025), "cant": 0.87, "curl": Vector2(0.31, 0.45), "thumb": 0.19, "turn": -0.45}
const GRIP_HELD := {"at": Vector3(-0.065, -0.147, 0.108), "cant": -0.02, "curl": Vector2(1.41, 0.00), "thumb": -1.14, "turn": -0.10}
const TURN_AT_MOUTH := 0.35
## The glass's radius for its height.
const GLASS_R := 0.47
## The lower lip of his drawn mouth from the head joint, metres of the native 2.4 m model: to his right of the cigar, down, out of the face.
const MOUTH := Vector3(-0.045, -0.138, 0.298)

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
var _backlit := 0.0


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


## The rifle lies on the bar and his hands have left it.
func right_hand_free() -> bool:
	return rifle_state == BarRifle.ON_BAR and _hands <= 0.0


func holds_glass() -> bool:
	return glass_state >= Glass.RAISING and glass_state <= Glass.DOWN


func _to(state: int) -> void:
	glass_state = state
	_t = 0.0


func tick(dt: float) -> void:
	_dt = dt
	var turned: float = move_toward(_backlit, 0.0 if rifle_state == BarRifle.HELD else 1.0, dt / BACKLIT_S)
	if turned != _backlit:
		_backlit = turned
		Ep2BullHero.backlit(hero.bull.model, _backlit)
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
	var low_k: float = _low()
	# --- he reaches for the glass: chest and shoulder first
	var spine: int = sk.find_bone("Spine")
	var upright: Transform3D = sk.get_bone_global_pose(spine)
	var reach: float = grip_k * low_k
	if reach > 0.0:
		var wrist_at: Vector3 = _grip(_spot, h, left, front, 0.0).origin
		turn_bone(sk, xf, spine, Basis(Vector3.UP, -REACH_TWIST * reach))
		var clavicle: int = sk.find_bone("LeftShoulder")
		var joint: Vector3 = xf * sk.get_bone_global_pose(clavicle).origin
		var arm: Vector3 = (xf * sk.get_bone_global_pose(l[0]).origin - joint).normalized()
		var to_wrist: Vector3 = joint.direction_to(wrist_at)
		turn_bone(sk, xf, clavicle, Basis(arm.cross(to_wrist).normalized(), minf(arm.angle_to(to_wrist), REACH_SHOULDER) * reach))
	# --- he bends over the bar as far as his arms need
	var need: float = 0.0
	if _hands > 0.0:
		need = maxf(_need(sk, xf, r, rifle * Ep2BullHipFire.WRIST_GRIP, left), _need(sk, xf, l, rifle * Ep2BullHipFire.FORE_GRIP, left)) * smoothstep(0.0, 1.0, _hands)
	if grip_k > 0.0:
		need = maxf(need, _need(sk, xf, l, _grip(_spot, h, left, front, 0.0).origin, left) * reach)
	lean = need
	if need > 0.0:
		turn_bone(sk, xf, spine, Basis(left, need))
	bend_back(sk, spine, upright)
	# --- his head: to Lil Blunt while they talk, straight and back a little while he drinks
	var drinking: float = _drink_k()
	var want: float = 0.0
	if look_at_point.is_finite():
		var to: Vector3 = look_at_point - bull.global_position
		want = clampf(wrapf(atan2(to.x, to.z) - bull.rotation.y, -PI, PI), -HEAD_YAW_MAX, HEAD_YAW_MAX) * (1.0 - drinking)
	_yaw = lerpf(_yaw, want, 1.0 - exp(-5.0 * _dt))
	var neck: int = sk.find_bone("neck")
	var head: int = sk.find_bone("Head")
	var turn := Basis(Vector3.UP, (_yaw + REACH_TWIST * reach) * 0.5) * Basis(left, -HEAD_BACK * drinking * 0.5 - need * 0.35)
	for b in [neck, head]:
		if b >= 0: turn_bone(sk, xf, b, turn)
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
		glass_hand_error = _hand_round(sk, l, g, h, inv, left, front, grip_k)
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


## The glass this frame. It is placed by its rim, whose near edge rests on his lip, and tips toward him: the base lifts away.
func _glass_pose(held: Vector3, face: Basis) -> Transform3D:
	var up_at: Vector3 = _spot.origin + Vector3.UP * glass_h
	var at: Vector3 = up_at
	var tilt: float = _tilt()
	var tip := Basis(face.x, -tilt)
	var sip_at: Vector3 = mouth + tip * face.z * glass_h * GLASS_R
	match glass_state:
		Glass.RAISING: at = up_at.lerp(held, 1.0 - _low())
		Glass.TOAST: at = held
		Glass.TO_MOUTH: at = held.lerp(sip_at, _drink_k())
		Glass.SWALLOW: at = sip_at
		Glass.DOWN:
			var k: float = _low()
			at = sip_at.lerp(up_at, k) + (held - (sip_at + up_at) * 0.5) * 0.8 * sin(PI * k)
	var b: Basis = tip * Basis(_spot.basis.get_rotation_quaternion())
	return Transform3D(b, at - b * Vector3(0.0, glass_h, 0.0))


## How far the glass is tipped toward him (radians).
func _tilt() -> float:
	match glass_state:
		Glass.TO_MOUTH: return TILT_SIP * smoothstep(0.6, 1.0, _drink_k())
		Glass.SWALLOW: return lerpf(TILT_SIP, TILT_MAX, smoothstep(0.0, 0.7, _t / float(GLASS_S[Glass.SWALLOW])))
		Glass.DOWN: return TILT_MAX * (1.0 - smoothstep(0.0, 0.35, _t / float(GLASS_S[Glass.DOWN])))
	return 0.0


## His left hand closed round the glass, from GRIP_BAR to GRIP_HELD as it leaves the bar. Returns how far (m) the grip is from the glass's middle.
func _hand_round(sk: Skeleton3D, l: Array, g: Transform3D, h: float, inv: Transform3D, left: Vector3, front: Vector3, w: float) -> float:
	var k: float = 1.0 - _low()
	var in_hand: Vector3 = (GRIP_BAR.at as Vector3).lerp(GRIP_HELD.at, k) * h
	var hand_w: Basis = _grip(g, h, left, front, k).basis
	var err: float = Ep2BullHipFire._place_hand(sk, l, g * Vector3(0.0, glass_h * 0.5, 0.0), hand_w, in_hand, inv, left * 0.8 + Vector3.DOWN - front * 0.3, w)
	Ep2BullHipFire._bend_fingers(sk, false, (GRIP_BAR.curl as Vector2).lerp(GRIP_HELD.curl, k) * w, lerpf(GRIP_BAR.thumb, GRIP_HELD.thumb, k) * w)
	return err


## The hand bone's frame (world) closed round the glass `g`, at `k` from GRIP_BAR to GRIP_HELD.
func _grip(g: Transform3D, h: float, left: Vector3, front: Vector3, k: float) -> Transform3D:
	var cant: float = lerpf(GRIP_BAR.cant, GRIP_HELD.cant, k)
	var turn: float = lerpf(lerpf(GRIP_BAR.turn, GRIP_HELD.turn, k), TURN_AT_MOUTH, _drink_k())
	var palm: Vector3 = -left * cos(turn) - front * sin(turn)
	var along: Vector3 = Ep2BullHipFire.LEFT_MUZZLE.normalized() * cos(cant) + Vector3.UP * sin(cant)
	var hand: Basis = Ep2BullHipFire._rifle_basis(g.basis.y.normalized(), palm) * Ep2BullHipFire._rifle_basis(along, Ep2BullHipFire.LEFT_NORMAL.normalized()).transposed()
	return Transform3D(hand, g * Vector3(0.0, glass_h * 0.5, 0.0) - hand * ((GRIP_BAR.at as Vector3).lerp(GRIP_HELD.at, k) * h))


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


## The skin of his back and the back of his shoulders goes the way "Spine" went since `was` (its pose in the skeleton's frame):
## each follower joint (tools/ep2_forge/inferno_back_joints.py) lies on its parent until it is turned here.
static func bend_back(sk: Skeleton3D, spine: int, was: Transform3D) -> void:
	var turn: Transform3D = sk.get_bone_global_pose(spine) * was.affine_inverse()
	for bone in ["BackHips", "BackSpine02", "BackSpine01"]:
		var b: int = sk.find_bone(bone)
		if b >= 0:
			var parent: Transform3D = sk.get_bone_global_pose(sk.get_bone_parent(b))
			sk.set_bone_pose(b, parent.affine_inverse() * turn * parent)


## Turn bone `b` by `by` (a world rotation) about its own joint.
static func turn_bone(sk: Skeleton3D, xf: Transform3D, b: int, by: Basis) -> void:
	var world: Basis = xf.basis.orthonormalized()
	var p: int = sk.get_bone_parent(b)
	var pb: Basis = sk.get_bone_global_pose(p).basis.orthonormalized() if p >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(b, (pb.inverse() * world.inverse() * by * world * sk.get_bone_global_pose(b).basis.orthonormalized()).get_rotation_quaternion())
