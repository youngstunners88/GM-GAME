class_name Ep2BullHipFire
extends SkeletonModifier3D

## Centre of the wood each hand closes round, in the GM Winchester's frame (measured on its mesh: the stock just behind the lever, the
## fore-end just ahead of the receiver).
const WRIST_GRIP := Vector3(0.0, -0.027, -0.335)
const FORE_GRIP := Vector3(0.0, 0.040, 0.070)
## The stock's wrist runs downhill from the bore by this much.
const WRIST_SLOPE := 0.297
## Where that wood sits in each closed hand (hand bone frame, metres of the 2.4 m model), the way to the muzzle (his thumb side) and
## the way out of the palm.
const RIGHT_GRIP_M := Vector3(0.093, 0.043, 0.011)
const LEFT_GRIP_M := Vector3(-0.090, -0.142, 0.030)
const RIGHT_MUZZLE := Vector3(-0.15, 0.0, -0.99)
const LEFT_MUZZLE := Vector3(0.43, 0.0, 0.90)
const RIGHT_NORMAL := Vector3(0.99, 0.0, -0.15)
const LEFT_NORMAL := Vector3(-0.90, 0.0, 0.43)
## How far the fingers close (radians): knuckles, middle joints, left thumb.
const RIGHT_CURL := Vector2(0.96, 0.52)
const LEFT_CURL := Vector2(0.70, 0.70)
const LEFT_THUMB_CURL := -0.79
const LEFT_THUMB_AXIS := Vector3(0.406, 0.914, 0.0)
## The carry: the barrel nearly upright, a touch forward and in, the gun's top toward his right.
const CARRY_FWD := 0.10
const CARRY_IN := 0.07
## How far each hand is turned round the wood, in the carry and at the shoulder (radians).
static var right_turn := Vector2(0.45, -2.44)
static var left_turn := Vector2(-0.87, 0.35)
## Elbow direction of the hand on the mounted rifle; that hand keeps the carry's turn.
const RIDE_POLE := Vector3(-0.8, -0.5, 0.0)
const RIDE_POLE_WIDE := Vector3(-0.9, 0.4, 0.0)      # the elbow lifts as the rifle turns out to his right
## How far the wood lies diagonally across each palm, toward the fingers (radians): 0 = square across it.
static var right_cant := Vector2(0.0, 0.3)
static var left_cant := Vector2(0.0, 0.9)
## Elbow directions (his left, up, his front), in the carry and at the shoulder.
static var right_pole := [Vector3(-0.3, -0.7, -0.6), Vector3(-0.8, -0.5, 0.0)]
static var left_pole := [Vector3(0.3, -0.95, 0.0), Vector3(0.8, -0.2, 0.0)]
## At ease: the rifle upright in his left fist, closed round the wrist of the stock, out from his hip and leaning away from his head; his
## right arm hangs free. Hand from the left shoulder and the barrel's lean (his left, up, his front; metres of the 2.4 m model).
static var stance_hand := Vector3(0.24, -0.50, 0.32)
static var stance_axis := Vector3(0.27, 0.95, 0.08)
## The same stance in a tight room (the lift cage): the rifle nearer his chest, so it stands neither in the wall nor in Lil Blunt's view.
const CLOSE_HAND := Vector3(0.07, -0.50, 0.32)
const CLOSE_AXIS := Vector3(0.08, 0.98, 0.08)
static var stance_turn := 0.35
static var stance_cant := 0.0
static var stance_pole := Vector3(0.3, -0.9, -0.5)
const BUTT := Vector3(0.0, -0.02, -0.585)
## Palm centres in each hand bone's frame (metres of the native 2.4 m model, Ep2BullHero.LEFT_PALM_M / RIGHT_PALM_M).
## Body-frame aim limits (radians): he turns his body for anything wider.
const MAX_YAW := 0.6
const MAX_UP := 0.35
const MAX_DOWN := 0.35

var actor: Ep2Actor = null
## 0 = carry (low ready), 1 = shouldered on the target.
var weight: float = 0.0
## 0..1 recoil envelope (1 at the shot, decays to 0).
var recoil: float = 0.0
## World point to aim at while `has_target`.
var aim_target: Vector3 = Vector3.ZERO
var has_target: bool = false
## 0..1 how much the hold drives the arms (0 while he sits on the quad / a crate with the rifle away).
var hold: float = 1.0
## 0..1: the rifle upright in his left hand alone (STANCE), his face clear and his right hand free (standing, walking, talking).
var easy: float = 0.0
## Whether he keeps it close (CLOSE_HAND), and how far he has got there.
var close: bool = false
var _close: float = 0.0
const EASE_S := 0.55
const BOTH_HANDS_S := 0.35
## Work out the carry (`rifle_xf`) even while `hold` is 0: Ep2BullBar moves the rifle between it and the bar.
var solve_carry: bool = false
## The rifle prop's scale (the chamber's own: Ep2BullHero._scale, SmeltingFacilityChamber.BULL_RIFLE_SCALE).
var rifle_scale: float = 1.36
## The right hand carries something else (the reward Winchester on the walk to the counter): the left hand carries his rifle alone.
var right_busy: bool = false
## Kept for the lift lever (old API): the rifle stays upright while the left hand works. Now a busy left hand hands the rifle to the right.
var rifle_up: float = 0.0
var bars: float = 0.0
var bar_left: Vector3 = Vector3.INF
var bar_right: Vector3 = Vector3.INF
## The rifle at rest on the quad's handlebar mount (world), while there is one.
var gun_rest: Transform3D = Transform3D()
var gun_valid: bool = false
var bar_quad: Node3D = null
## 0 = the rifle at rest on its mount, 1 = turned onto the target, or (`ride_carry`) lifted off into both his hands.
var ride_draw: float = 0.0
## 0 = his left hand on its bar, 1 = on the fore-end (only while he lifts the rifle off the mount or lays it on).
var ride_left: float = 0.0
var ride_carry: bool = false
## How far the mounted rifle swings, radians from the quad's heading (+ = his left).
const RIDE_YAW_MIN := -1.15
const RIDE_YAW_MAX := 0.6
const RIDE_MAX_PITCH := 0.30
## The rifle's world transform this frame (scaled basis; origin = the GLB origin) - Ep2BullHero.place_on_rifle and muzzle_world read it.
var rifle_xf: Transform3D = Transform3D()
var rifle_valid: bool = false
## Last solve: palm-to-marker error (m) per hand, NAN when that hand is not on the rifle.
var right_error: float = NAN
var left_error: float = NAN


## One step between the one-handed stance and both hands on the rifle.
func ease_toward(one_hand: bool, dt: float) -> void:
	easy = move_toward(easy, 1.0 if one_hand else 0.0, dt / (EASE_S if one_hand else BOTH_HANDS_S))
	_close = move_toward(_close, 1.0 if close else 0.0, dt / EASE_S)


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	rifle_valid = false
	right_error = NAN
	left_error = NAN
	if sk == null or actor == null:
		return
	if bars > 0.001 and is_instance_valid(bar_quad) and bar_quad.is_inside_tree():
		bar_left = Ep2TownQuad.grip_world(bar_quad, "Left")
		bar_right = Ep2TownQuad.grip_world(bar_quad, "Right")
		gun_rest = bar_quad.global_transform * Ep2TownQuad.gun_local(rifle_scale)
	if bars > 0.001 and bar_left.is_finite() and bar_right.is_finite():
		if gun_valid and not ride_carry:
			bar_right = _mounted_rifle() * WRIST_GRIP
		_hold_bars(sk)
		if gun_valid:
			_ride_rifle(sk)
		return
	if hold <= 0.001 and not solve_carry:
		return
	var ids: Dictionary = {}
	for side in ["Left", "Right"]:
		ids[side] = [sk.find_bone(side + "Arm"), sk.find_bone(side + "ForeArm"), sk.find_bone(side + "Hand"), sk.find_bone(side + "Shoulder")]
		if (ids[side] as Array).slice(0, 3).has(-1):
			return
	var chest: int = sk.find_bone("Spine02")
	if chest < 0:
		chest = sk.find_bone("Spine01")
	if chest < 0:
		return
	var xf: Transform3D = sk.global_transform
	var inv: Transform3D = xf.affine_inverse()
	var h: float = actor.height_m / 2.4
	# how far each hand has left the rifle for something else (0 on it, 1 away): the hold hands over along the reach, never in one frame
	var left_away: float = smoothstep(0.0, 1.0, actor.reach_weight("Left"))
	var right_off: float = 1.0 if right_busy else smoothstep(0.0, 1.0, actor.reach_weight("Right"))
	if left_away >= 0.999 and right_off >= 0.999:
		return
	# --- the body frame (x = his LEFT, y = UP, z = his FRONT), turned toward a target inside the aim limits
	var front: Vector3 = Basis(Vector3.UP, actor.facing) * Vector3.BACK
	var rsh: Vector3 = xf * sk.get_bone_global_pose(ids["Right"][0]).origin
	var lsh: Vector3 = xf * sk.get_bone_global_pose(ids["Left"][0]).origin
	var yaw: float = 0.0
	var aim_dir: Vector3 = (front + Vector3.UP * 0.02).normalized()
	if has_target:
		var to: Vector3 = aim_target - rsh
		var flat := Vector3(to.x, 0.0, to.z)
		if flat.length_squared() > 1e-6:
			yaw = clampf(front.signed_angle_to(flat.normalized(), Vector3.UP), -MAX_YAW, MAX_YAW)
			var pitch: float = clampf(atan2(to.y, flat.length()), -MAX_DOWN, MAX_UP)
			aim_dir = ((Basis(Vector3.UP, yaw) * front) * cos(pitch) + Vector3.UP * sin(pitch)).normalized()
	var body := Basis(Vector3.UP, actor.facing + yaw * weight)
	var left: Vector3 = body * Vector3.RIGHT
	var fwd: Vector3 = body * Vector3.BACK
	var up := Vector3.UP
	var s: float = rifle_scale
	var rb: Basis              # the rifle's frame: x = its left side, y = its top, z = the muzzle
	var grip: Vector3          # world point of the WRIST_GRIP marker
	var w: float = clampf(weight, 0.0, 1.0)
	var carry_grip: Vector3 = rsh - up * 0.66 * h + fwd * 0.34 * h + left * 0.10 * h
	var butt_aim: Vector3 = rsh + fwd * 0.10 * h + left * 0.07 * h - up * 0.07 * h
	var aim_grip: Vector3 = butt_aim + aim_dir * ((WRIST_GRIP.z - BUTT.z) * s)
	grip = carry_grip.lerp(aim_grip, w)
	rb = Basis(_carry_basis(up, fwd, left).get_rotation_quaternion().slerp(_rifle_basis(aim_dir, up).get_rotation_quaternion(), w))
	if recoil > 0.001:
		grip -= rb.z * 0.06 * h * recoil                                    # the stock drives back into him
		rb = _rifle_basis((rb.z + up * 0.22 * recoil).normalized(), rb.y)   # and the muzzle climbs
	var e: float = smoothstep(0.0, 1.0, easy) * (1.0 - w)
	var right_away: float = right_off * (1.0 - e)            # in the stance his right hand is free already: the rifle stays where it is
	grip = _in_reach(sk, ids, xf, rb, grip, s, h, _hand_basis(rb, true, w), _hand_basis(rb, false, w))
	var held: Vector3 = FORE_GRIP                 # where his left hand is on the rifle
	var stance: float = 0.0                       # how much of that hand's hold is the stance's
	if e > 0.0:
		stance = e * (1.0 - right_away)
		var from: Vector3 = grip + rb * ((FORE_GRIP - WRIST_GRIP) * s)
		var side_at: Vector3 = lsh + body * (stance_hand.lerp(CLOSE_HAND, _close) * h)
		rb = Basis(rb.get_rotation_quaternion().slerp(_rifle_basis((body * stance_axis.lerp(CLOSE_AXIS, _close)).normalized(), -left).get_rotation_quaternion(), e))
		held = FORE_GRIP.lerp(WRIST_GRIP, e)
		var in_hand: Basis = _left_hold(rb, w, e)
		var at: Vector3 = from.lerp(side_at, e) + fwd * 0.14 * h * sin(PI * e)
		var wrist: Vector3 = at - in_hand * (LEFT_GRIP_M * h)
		var over: float = wrist.distance_to(lsh) - _reach_m(sk, ids["Left"], xf) * 0.97
		if over > 0.0:
			at += (lsh - wrist).normalized() * over
		grip = at - rb * ((held - WRIST_GRIP) * s)
		held = FORE_GRIP.lerp(WRIST_GRIP, stance)
	if right_away > 0.0:
		# left hand only: rifle upright at his left side, held by the fore-end
		var in_left: Basis = _rifle_basis((up * 0.92 + fwd * 0.30 + left * 0.08).normalized(), -left)
		var fore_at: Vector3 = lsh - up * 0.62 * h + fwd * 0.12 * h + left * 0.10 * h
		grip = grip.lerp(fore_at - in_left * ((FORE_GRIP - WRIST_GRIP) * s), right_away)
		rb = Basis(rb.get_rotation_quaternion().slerp(in_left.get_rotation_quaternion(), right_away))
	if left_away > 0.0:
		# right hand only: rifle upright at his right side, muzzle up and a touch forward (a one-handed carry by the wrist of the stock)
		var in_right: Basis = _rifle_basis((up * 0.92 + fwd * 0.30 - left * 0.08).normalized(), -left)
		grip = grip.lerp(rsh - up * 0.70 * h + fwd * 0.10 * h - left * 0.12 * h, left_away)
		rb = Basis(rb.get_rotation_quaternion().slerp(in_right.get_rotation_quaternion(), left_away))
	w *= (1.0 - left_away) * (1.0 - right_away)
	e *= 1.0 - left_away                            # the right hand is on the rifle again before the left lets go of it
	var rhand: Basis = _hand_basis(rb, true, w)
	var lhand: Basis = _left_hold(rb, w, stance)
	var lpole: Vector3 = (left_pole[0] as Vector3).lerp(left_pole[1], w).lerp(stance_pole, stance)
	rifle_xf = Transform3D(rb.scaled(Vector3.ONE * s), grip - rb * (WRIST_GRIP * s))
	rifle_valid = true
	var k: float = clampf(hold, 0.0, 1.0)
	if right_off < 0.999 and e < 1.0:
		var kr: float = k * (1.0 - right_off) * (1.0 - smoothstep(0.0, 0.45, e))
		var off: float = _grip_hand(sk, ids["Right"], true, grip, rhand, h, inv, body * (right_pole[0] as Vector3).lerp(right_pole[1], w), kr)
		right_error = off if e <= 0.0 and right_away <= 0.0 else NAN
	if left_away < 0.999:
		var on: float = _grip_hand(sk, ids["Left"], false, rifle_xf * held, lhand, h, inv, body * lpole, k * (1.0 - left_away))
		left_error = on if left_away <= 0.0 else NAN


## The rifle's frame with the muzzle along `axis` and its top toward `top`.
static func _rifle_basis(axis: Vector3, top: Vector3) -> Basis:
	var lift: Vector3 = (top - axis * top.dot(axis)).normalized()
	return Basis(lift.cross(axis).normalized(), lift, axis)


static func _carry_basis(up: Vector3, fwd: Vector3, left: Vector3) -> Basis:
	return _rifle_basis((up + fwd * CARRY_FWD + left * CARRY_IN).normalized(), -left)


## The hand's frame when it is closed round a rifle of frame `rb` (`w`: 0 carry, 1 shouldered): thumb side to the muzzle. At turn 0 the
## right palm is on top of the stock and the left palm under the fore-end.
static func _hand_basis(rb: Basis, right: bool, w: float) -> Basis:
	var muzzle: Vector3 = (RIGHT_MUZZLE if right else LEFT_MUZZLE).normalized()
	var normal: Vector3 = (RIGHT_NORMAL if right else LEFT_NORMAL).normalized()
	var turn: float = lerpf(right_turn.x, right_turn.y, w) if right else lerpf(left_turn.x, left_turn.y, w)
	var cant: float = lerpf(right_cant.x, right_cant.y, w) if right else lerpf(left_cant.x, left_cant.y, w)
	muzzle = muzzle * cos(cant) + (Vector3.UP if right else Vector3.DOWN) * sin(cant)
	var in_hand: Basis = _rifle_basis(muzzle, -normal if right else normal)
	var wood: Basis = rb * Basis(Vector3.RIGHT, -WRIST_SLOPE) if right else rb
	return wood * Basis(Vector3.BACK, turn) * in_hand.transposed()


## His left hand's frame between its hold on the fore-end (`e` 0) and round the wrist of the stock (1).
static func _left_hold(rb: Basis, w: float, e: float) -> Basis:
	var fore: Basis = _hand_basis(rb, false, w)
	return fore if e <= 0.0 else Basis(fore.get_rotation_quaternion().slerp(_stance_hand(rb).get_rotation_quaternion(), e))


## His left hand's frame round the wrist of the stock, thumb side to the muzzle.
static func _stance_hand(rb: Basis) -> Basis:
	var muzzle: Vector3 = LEFT_MUZZLE.normalized() * cos(stance_cant) + Vector3.DOWN * sin(stance_cant)
	return rb * Basis(Vector3.RIGHT, -WRIST_SLOPE) * Basis(Vector3.BACK, stance_turn) * _rifle_basis(muzzle, LEFT_NORMAL.normalized()).transposed()


## The WRIST_GRIP point, moved the least that lets both wrists be reached.
func _in_reach(sk: Skeleton3D, ids: Dictionary, xf: Transform3D, rb: Basis, grip: Vector3, s: float, h: float, rhand: Basis, lhand: Basis) -> Vector3:
	var fore: Vector3 = rb * ((FORE_GRIP - WRIST_GRIP) * s)
	for i in 4:
		for side in ["Left", "Right"]:
			var b: Array = ids[side]
			var sh: Vector3 = xf * sk.get_bone_global_pose(b[0]).origin
			var wrist: Vector3 = grip - rhand * (RIGHT_GRIP_M * h) if side == "Right" else grip + fore - lhand * (LEFT_GRIP_M * h)
			var over: float = wrist.distance_to(sh) - _reach_m(sk, b, xf) * 0.97
			if over > 0.0:
				grip += (sh - wrist).normalized() * over
	return grip


## Close one hand round the wood at `at` (world): the wrist goes where the hand's own frame puts it, the turn is shared
## by the forearm and the wrist (and the shoulder, when it is a big one), and the fingers bend. Returns how far (m) the hand's grip centre is from `at`.
func _grip_hand(sk: Skeleton3D, b: Array, right: bool, at: Vector3, hand_w: Basis, h: float, inv: Transform3D, pole_w: Vector3, k: float) -> float:
	var err: float = _place_hand(sk, b, at, hand_w, (RIGHT_GRIP_M if right else LEFT_GRIP_M) * h, inv, pole_w, k)
	_curl(sk, right, k)
	return err


## The arm of _grip_hand: the point `in_hand` (hand bone frame, metres) on `at`, the hand turned to `hand_w`.
static func _place_hand(sk: Skeleton3D, b: Array, at: Vector3, hand_w: Basis, in_hand: Vector3, inv: Transform3D, pole_w: Vector3, k: float) -> float:
	var a: int = b[0]
	var f: int = b[1]
	var hnd: int = b[2]
	var q0: Array[Quaternion] = [sk.get_bone_pose_rotation(a), sk.get_bone_pose_rotation(f), sk.get_bone_pose_rotation(hnd)]
	Ep2ArmIK.solve_two_bone(sk, a, f, hnd, inv * (at - hand_w * in_hand), (inv.basis * pole_w).normalized())
	var want: Quaternion = (inv.basis.orthonormalized() * hand_w).get_rotation_quaternion()
	var rest: Quaternion = sk.get_bone_rest(hnd).basis.get_rotation_quaternion()
	var along: Vector3 = sk.get_bone_rest(hnd).origin.normalized()
	var fore_q: Quaternion = sk.get_bone_global_pose(f).basis.get_rotation_quaternion()
	var off: Quaternion = fore_q.inverse() * want * rest.inverse()
	var twist: float = wrapf(2.0 * atan2(Vector3(off.x, off.y, off.z).dot(along), off.w), -PI, PI)
	var roll: float = signf(twist) * maxf(absf(twist) - 1.2, 0.0) * 0.3
	var arm_axis: Vector3 = sk.get_bone_rest(f).origin.normalized()
	sk.set_bone_pose_rotation(a, sk.get_bone_pose_rotation(a) * Quaternion(arm_axis, roll))
	var arm_q: Quaternion = sk.get_bone_global_pose(a).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(f, arm_q.inverse() * fore_q * Quaternion(along, (twist + roll) * 0.5))
	fore_q = sk.get_bone_global_pose(f).basis.get_rotation_quaternion()
	sk.set_bone_pose_rotation(hnd, fore_q.inverse() * want)
	if k < 0.999:
		var j: int = 0
		for bone in [a, f, hnd]:
			sk.set_bone_pose_rotation(bone, q0[j].slerp(sk.get_bone_pose_rotation(bone), k))
			j += 1
	var hp: Transform3D = sk.global_transform * sk.get_bone_global_pose(hnd)
	return (hp.origin + hp.basis.orthonormalized() * in_hand).distance_to(at)


static func _curl(sk: Skeleton3D, right: bool, k: float) -> void:
	_bend_fingers(sk, right, (RIGHT_CURL if right else LEFT_CURL) * k, LEFT_THUMB_CURL * k)


## Bend one hand's fingers by `bend` (radians: knuckles, middle joints) and, on the left hand, its thumb.
static func _bend_fingers(sk: Skeleton3D, right: bool, bend: Vector2, thumb_bend: float) -> void:
	var side: String = "Right" if right else "Left"
	var fingers: Vector3 = Vector3.UP if right else Vector3.DOWN
	var axis: Vector3 = fingers.cross((RIGHT_NORMAL if right else LEFT_NORMAL).normalized())
	var f1: int = sk.find_bone(side + "Fingers1")
	var f2: int = sk.find_bone(side + "Fingers2")
	if f1 < 0 or f2 < 0:
		return
	sk.set_bone_pose_rotation(f1, Quaternion(axis, bend.x))
	sk.set_bone_pose_rotation(f2, Quaternion(axis, bend.y))
	var thumb: int = sk.find_bone("LeftThumb1")
	if not right and thumb >= 0:
		sk.set_bone_pose_rotation(thumb, Quaternion(LEFT_THUMB_AXIS.normalized(), thumb_bend))


func _hand_to(sk: Skeleton3D, b: Array, target_w: Vector3, palm_m: Vector3, inv: Transform3D, out_w: Vector3, k: float, pole_w: Vector3 = Vector3.ZERO) -> float:
	var a: int = b[0]
	var f: int = b[1]
	var hnd: int = b[2]
	var q0: Array[Quaternion] = [sk.get_bone_pose_rotation(a), sk.get_bone_pose_rotation(f), sk.get_bone_pose_rotation(hnd)]
	var sc: float = maxf(sk.global_transform.basis.get_scale().x, 0.0001)
	var pole: Vector3 = (inv.basis * (out_w * 0.55 + Vector3.DOWN * 0.85 if pole_w == Vector3.ZERO else pole_w)).normalized()
	var t: Vector3 = inv * target_w
	for i in 8:
		var hp: Transform3D = sk.get_bone_global_pose(hnd)
		var palm: Vector3 = hp.origin + hp.basis.orthonormalized() * (palm_m / sc)
		var wrist_t: Vector3 = t - (palm - hp.origin)
		Ep2ArmIK.solve_two_bone(sk, a, f, hnd, wrist_t, pole)
	if k < 0.999:
		var q1: Array[Quaternion] = [sk.get_bone_pose_rotation(a), sk.get_bone_pose_rotation(f), sk.get_bone_pose_rotation(hnd)]
		sk.set_bone_pose_rotation(a, q0[0].slerp(q1[0], k))
		sk.set_bone_pose_rotation(f, q0[1].slerp(q1[1], k))
		sk.set_bone_pose_rotation(hnd, q0[2].slerp(q1[2], k))
	var hp2: Transform3D = sk.get_bone_global_pose(hnd)
	var palm2: Vector3 = hp2.origin + hp2.basis.orthonormalized() * (palm_m / sc)
	return (sk.global_transform * palm2).distance_to(target_w)


## Both palms on the handlebar grips (B2): the same palm solve as the rifle hold, elbows out and down.
func _hold_bars(sk: Skeleton3D) -> void:
	var inv: Transform3D = sk.global_transform.affine_inverse()
	var h: float = actor.height_m / 2.4
	var left: Vector3 = Basis(Vector3.UP, actor.facing) * Vector3.RIGHT
	var r: Array = [sk.find_bone("RightArm"), sk.find_bone("RightForeArm"), sk.find_bone("RightHand")]
	var l: Array = [sk.find_bone("LeftArm"), sk.find_bone("LeftForeArm"), sk.find_bone("LeftHand")]
	if r.has(-1) or l.has(-1):
		return
	var k: float = clampf(bars, 0.0, 1.0)
	var spine: int = sk.find_bone("Spine")
	var upright: Transform3D = sk.get_bone_global_pose(spine)
	_lean_to_bars(sk, l, bar_left, k)
	_lean_to_bars(sk, r, bar_right, k)
	Ep2BullBar.bend_back(sk, spine, upright)
	right_error = _hand_to(sk, r, bar_right, Ep2BullHero.RIGHT_PALM_M * h, inv, -left, k)
	left_error = _hand_to(sk, l, bar_left, Ep2BullHero.LEFT_PALM_M * h, inv, left, k)


## The rifle on its mount (world): it turns about the cradle its fore-end lies in, from straight ahead (`ride_draw` 0) onto `aim_target` (1).
func _mounted_rifle() -> Transform3D:
	var pivot: Vector3 = gun_rest * FORE_GRIP
	var rb: Basis = gun_rest.basis.orthonormalized()
	var d: float = clampf(ride_draw, 0.0, 1.0)
	if d > 0.0:
		var front: Vector3 = Basis(Vector3.UP, actor.facing) * Vector3.BACK
		var to: Vector3 = aim_target - pivot
		var flat := Vector3(to.x, 0.0, to.z)
		if flat.length_squared() > 1e-6:
			var yaw: float = clampf(front.signed_angle_to(flat.normalized(), Vector3.UP), RIDE_YAW_MIN, RIDE_YAW_MAX)
			var pitch: float = clampf(atan2(to.y, flat.length()), -RIDE_MAX_PITCH, RIDE_MAX_PITCH)
			var aim_dir: Vector3 = (Basis(Vector3.UP, yaw) * front) * cos(pitch) + Vector3.UP * sin(pitch)
			rb = Basis(rb.get_rotation_quaternion().slerp(_rifle_basis(aim_dir.normalized(), Vector3.UP).get_rotation_quaternion(), smoothstep(0.0, 1.0, d)))
	if recoil > 0.001:
		pivot -= rb.z * 0.05 * recoil                                    # it slides back in the cradle and the muzzle lifts
		rb = _rifle_basis((rb.z + rb.y * 0.10 * recoil).normalized(), rb.y)
	return Transform3D(rb.scaled(Vector3.ONE * rifle_scale), pivot - rb * (FORE_GRIP * rifle_scale))


## Riding: his right hand is round the wrist of the mounted rifle, which he steers by and shoots with, and his left is on its bar. With
## `ride_carry` both hands take the rifle between the mount (`ride_draw` 0) and the carry (1). Runs after _hold_bars.
func _ride_rifle(sk: Skeleton3D) -> void:
	var r: Array = [sk.find_bone("RightArm"), sk.find_bone("RightForeArm"), sk.find_bone("RightHand")]
	var l: Array = [sk.find_bone("LeftArm"), sk.find_bone("LeftForeArm"), sk.find_bone("LeftHand")]
	if r.has(-1) or l.has(-1):
		return
	var xf: Transform3D = sk.global_transform
	var inv: Transform3D = xf.affine_inverse()
	var h: float = actor.height_m / 2.4
	var s: float = rifle_scale
	var up := Vector3.UP
	var front: Vector3 = Basis(Vector3.UP, actor.facing) * Vector3.BACK
	var left: Vector3 = Basis(Vector3.UP, actor.facing) * Vector3.RIGHT
	var rifle: Transform3D = gun_rest if ride_carry else _mounted_rifle()
	var e: float = 0.0
	if ride_carry and ride_draw > 0.0:
		e = smoothstep(0.0, 1.0, ride_draw)
		var rsh: Vector3 = xf * sk.get_bone_global_pose(r[0]).origin
		var rb: Basis = _carry_basis(up, front, left)
		var grip: Vector3 = rsh - up * 0.42 * h + front * 0.42 * h + left * 0.10 * h
		grip = _in_reach(sk, {"Left": l, "Right": r}, xf, rb, grip, s, h, _hand_basis(rb, true, 0.0), _hand_basis(rb, false, 0.0))
		var g0: Vector3 = gun_rest * WRIST_GRIP - rsh
		var g1: Vector3 = grip - rsh
		var b := Basis(gun_rest.basis.get_rotation_quaternion().slerp(rb.get_rotation_quaternion(), e)).scaled(Vector3.ONE * s)
		rifle = Transform3D(b, rsh + g0.normalized().slerp(g1.normalized(), e) * lerpf(g0.length(), g1.length(), e) - b * WRIST_GRIP)
	rifle_xf = rifle
	rifle_valid = true
	var held: Basis = rifle.basis.orthonormalized()
	var body := Basis(Vector3.UP, actor.facing)
	var wide: float = smoothstep(0.4, 1.0, held.z.signed_angle_to(front, Vector3.UP))
	right_error = _grip_hand(sk, r, true, rifle * WRIST_GRIP, _hand_basis(held, true, 0.0), h, inv, body * RIDE_POLE.lerp(RIDE_POLE_WIDE, wide).lerp(right_pole[0], e), clampf(bars, 0.0, 1.0))
	var kl: float = clampf(ride_left, 0.0, 1.0)
	if kl > 0.001:
		left_error = _grip_hand(sk, l, false, rifle * FORE_GRIP, _hand_basis(held, false, 0.0), h, inv, body * (left_pole[0] as Vector3), kl)


## Most the upper spine swings toward a handlebar grip that is out of a shoulder's reach (radians).
const BARS_LEAN_MAX := 0.35


## Swing the upper spine (bone "Spine", pivot at its head) so arm `b`'s shoulder comes within 95 % of its reach of `grip_w` (world).
func _lean_to_bars(sk: Skeleton3D, b: Array, grip_w: Vector3, k: float) -> void:
	var sp: int = sk.find_bone("Spine")
	if sp < 0:
		return
	var xf: Transform3D = sk.global_transform
	var reach: float = _reach_m(sk, b, xf) * 0.95
	var pivot: Vector3 = xf * sk.get_bone_global_pose(sp).origin
	var sh: Vector3 = xf * sk.get_bone_global_pose(b[0]).origin
	if sh.distance_to(grip_w) <= reach:
		return
	var a: Vector3 = sh - pivot
	var to: Vector3 = grip_w - pivot
	if a.length_squared() < 1e-6 or to.length_squared() < 1e-6:
		return
	var axis: Vector3 = a.cross(to)
	if axis.length_squared() < 1e-10:
		return
	axis = axis.normalized()
	var full: float = minf(a.angle_to(to), BARS_LEAN_MAX)
	var ang: float = full
	for i in 12:                                  # the smallest swing that brings the shoulder in reach
		var f: float = float(i + 1) / 12.0 * full
		if (pivot + a.rotated(axis, f)).distance_to(grip_w) <= reach:
			ang = f
			break
	ang *= k
	var axis_s: Vector3 = (xf.basis.inverse() * axis).normalized()
	var g: Basis = sk.get_bone_global_pose(sp).basis.orthonormalized()
	var nb: Basis = Basis(axis_s, ang) * g
	var parent: int = sk.get_bone_parent(sp)
	var pb: Basis = sk.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(sp, (pb.inverse() * nb).get_rotation_quaternion())


## Shoulder-to-wrist length of an arm (world metres, rest lengths of its two bones).
static func _reach_m(sk: Skeleton3D, b: Array, xf: Transform3D) -> float:
	var s: Vector3 = xf * sk.get_bone_global_rest(b[0]).origin
	var e: Vector3 = xf * sk.get_bone_global_rest(b[1]).origin
	var w: Vector3 = xf * sk.get_bone_global_rest(b[2]).origin
	return s.distance_to(e) + e.distance_to(w)


## The hold node on `b`'s skeleton (null when not dressed).
static func of(b: Ep2Actor) -> Ep2BullHipFire:
	if b == null or b.skeleton == null:
		return null
	return b.skeleton.get_node_or_null("BullHipFire") as Ep2BullHipFire
