class_name Ep2BullHipFire
extends SkeletonModifier3D

const WRIST_GRIP := Vector3(0.0, 0.004, -0.335)
const FORE_GRIP := Vector3(0.0, 0.040, 0.070)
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
var boot_xf: Transform3D = Transform3D()
var boot_valid: bool = false
var bar_quad: Node3D = null
var ride_right: float = 0.0
var ride_draw: float = 0.0
var ride_left: float = 0.0
var ride_two: bool = false
var ride_carry: bool = false
## Ride-shot aim arcs, radians from the quad's heading (+ = his left): one-handed the right arm swings from back past his right side to
## just across his chest; two-handed he twists on the saddle either way.
const RIDE_ONE_YAW_MIN := -1.9
const RIDE_ONE_YAW_MAX := 0.45
const RIDE_TWO_YAW := 0.9
const RIDE_MAX_PITCH := 0.35
const RIDE_BUTT_FWD := -0.06
## The rifle's world transform this frame (scaled basis; origin = the GLB origin) - Ep2BullHero.place_on_rifle and muzzle_world read it.
var rifle_xf: Transform3D = Transform3D()
var rifle_valid: bool = false
## Last solve: palm-to-marker error (m) per hand, NAN when that hand is not on the rifle.
var right_error: float = NAN
var left_error: float = NAN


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
		boot_xf = bar_quad.global_transform * Ep2TownQuad.boot_local(rifle_scale)
	if bars > 0.001 and bar_left.is_finite() and bar_right.is_finite():
		_hold_bars(sk)
		if boot_valid:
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
	var left_busy: bool = actor.reach_weight("Left") > 0.01
	var right_hand_busy: bool = right_busy or actor.reach_weight("Right") > 0.01
	if left_busy and right_hand_busy:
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
	var axis: Vector3
	var grip: Vector3          # world point of the WRIST_GRIP marker
	if left_busy:
		# right hand only: rifle upright at his right side, muzzle up and a touch forward (a one-handed carry by the wrist of the stock)
		axis = (up * 0.92 + fwd * 0.30 - left * 0.08).normalized()
		grip = rsh - up * 0.70 * h + fwd * 0.10 * h - left * 0.12 * h
	elif right_hand_busy:
		# left hand only: rifle upright at his left side, held by the fore-end
		axis = (up * 0.92 + fwd * 0.30 + left * 0.08).normalized()
		var fore_at: Vector3 = lsh - up * 0.62 * h + fwd * 0.12 * h + left * 0.10 * h
		grip = fore_at - axis * ((FORE_GRIP.z - WRIST_GRIP.z) * s)
	else:
		var carry_axis: Vector3 = (fwd * 0.18 + left * 0.46 + up * 0.87).normalized()
		var carry_grip: Vector3 = rsh - up * 0.66 * h + fwd * 0.34 * h + left * 0.16 * h
		var w: float = clampf(weight, 0.0, 1.0)
		axis = carry_axis.slerp(aim_dir, w).normalized()
		var butt_aim: Vector3 = rsh + fwd * 0.10 * h + left * 0.07 * h - up * 0.07 * h
		var aim_grip: Vector3 = butt_aim + aim_dir * ((WRIST_GRIP.z - BUTT.z) * s)
		grip = carry_grip.lerp(aim_grip, w)
		if recoil > 0.001:
			grip -= axis * 0.06 * h * recoil                                    # the stock drives back into him
			axis = (axis + up * 0.22 * recoil).normalized()                     # and the muzzle climbs
	if not left_busy and not right_hand_busy:
		var fore0: Vector3 = grip + axis * ((FORE_GRIP.z - WRIST_GRIP.z) * s)
		var lreach: float = _reach_m(sk, ids["Left"], xf) * 0.96
		var dl: float = fore0.distance_to(lsh)
		if dl > lreach:
			grip += (lsh - fore0).normalized() * (dl - lreach)
		var rreach: float = _reach_m(sk, ids["Right"], xf) * 0.96
		var dr: float = grip.distance_to(rsh)
		if dr > rreach:
			grip += (rsh - grip).normalized() * (dr - rreach)
	var lift: Vector3 = up - axis * up.dot(axis)
	lift = lift.normalized() if lift.length_squared() > 1e-6 else fwd
	var side: Vector3 = lift.cross(axis).normalized()
	var rb := Basis(side, lift, axis)
	rifle_xf = Transform3D(rb.scaled(Vector3.ONE * s), grip - rb * (WRIST_GRIP * s))
	rifle_valid = true
	var fore_world: Vector3 = rifle_xf * FORE_GRIP
	var k: float = clampf(hold, 0.0, 1.0)
	if not right_hand_busy:
		right_error = _hand_to(sk, ids["Right"], grip, Ep2BullHero.RIGHT_PALM_M * h, inv, -left, k)
	if not left_busy:
		left_error = _hand_to(sk, ids["Left"], fore_world, Ep2BullHero.LEFT_PALM_M * h, inv, left, k)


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
	_lean_to_bars(sk, l, bar_left, k)
	_lean_to_bars(sk, r, bar_right, k)
	right_error = _hand_to(sk, r, bar_right, Ep2BullHero.RIGHT_PALM_M * h, inv, -left, k)
	left_error = _hand_to(sk, l, bar_left, Ep2BullHero.LEFT_PALM_M * h, inv, left, k)


## Riding: the rifle in its boot, or drawn and aimed at `aim_target` with one hand (the left stays on its bar) or both. Runs after
## _hold_bars, so a hand that has not left its bar keeps the bar solve; one that is leaving blends from it (`ride_right` / `ride_left`).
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
	var rifle: Transform3D = boot_xf
	var d: float = clampf(ride_draw, 0.0, 1.0)
	if d > 0.0:
		var rsh: Vector3 = xf * sk.get_bone_global_pose(r[0]).origin
		var lsh: Vector3 = xf * sk.get_bone_global_pose(l[0]).origin
		var to: Vector3 = aim_target - rsh
		var flat := Vector3(to.x, 0.0, to.z)
		var yaw: float = 0.0
		var pitch: float = 0.0
		if flat.length_squared() > 1e-6:
			yaw = front.signed_angle_to(flat.normalized(), Vector3.UP)
			yaw = clampf(yaw, -RIDE_TWO_YAW, RIDE_TWO_YAW) if ride_two else clampf(yaw, RIDE_ONE_YAW_MIN, RIDE_ONE_YAW_MAX)
			pitch = clampf(atan2(to.y, flat.length()), -RIDE_MAX_PITCH, RIDE_MAX_PITCH)
		var aim_dir: Vector3 = ((Basis(Vector3.UP, yaw) * front) * cos(pitch) + up * sin(pitch)).normalized()
		var grip: Vector3
		var carry_axis := Vector3.ZERO
		if ride_carry:
			carry_axis = (front * 0.18 + left * 0.46 + up * 0.87).normalized()
			grip = rsh - up * 0.42 * h + front * 0.42 * h + left * 0.12 * h
			var fore_c: Vector3 = grip + carry_axis * ((FORE_GRIP.z - WRIST_GRIP.z) * s)
			var lreach_c: float = _reach_m(sk, l, xf) * 0.96
			if fore_c.distance_to(lsh) > lreach_c:
				grip += (lsh - fore_c).normalized() * (fore_c.distance_to(lsh) - lreach_c)
		elif ride_two:
			var fwd: Vector3 = Basis(Vector3.UP, actor.facing + yaw) * Vector3.BACK
			var lft: Vector3 = Basis(Vector3.UP, actor.facing + yaw) * Vector3.RIGHT
			var butt_at: Vector3 = rsh + fwd * RIDE_BUTT_FWD * h + lft * 0.07 * h - up * 0.07 * h
			grip = butt_at + aim_dir * ((WRIST_GRIP.z - BUTT.z) * s)
			var fore0: Vector3 = grip + aim_dir * ((FORE_GRIP.z - WRIST_GRIP.z) * s)
			var lreach: float = _reach_m(sk, l, xf) * 0.96
			if fore0.distance_to(lsh) > lreach:
				grip += (lsh - fore0).normalized() * (fore0.distance_to(lsh) - lreach)
		else:
			# one hand, arm out along the shot: the stock clamped under the forearm (a horseman's one-handed long gun)
			grip = rsh + aim_dir * (_reach_m(sk, r, xf) * 0.80) - up * 0.06 * h
		var rreach: float = _reach_m(sk, r, xf) * 0.96
		if grip.distance_to(rsh) > rreach:
			grip += (rsh - grip).normalized() * (grip.distance_to(rsh) - rreach)
		var axis: Vector3 = carry_axis if ride_carry else aim_dir
		if recoil > 0.001 and not ride_carry:
			grip -= axis * 0.06 * h * recoil
			axis = (axis + up * (0.22 if ride_two else 0.40) * recoil).normalized()     # one-handed, the muzzle climbs further
		var lift: Vector3 = up - axis * up.dot(axis)
		lift = lift.normalized() if lift.length_squared() > 1e-6 else front
		var rb := Basis(lift.cross(axis).normalized(), lift, axis)
		var aim_xf := Transform3D(rb.scaled(Vector3.ONE * s), grip - rb * (WRIST_GRIP * s))
		var e: float = d * d * (3.0 - 2.0 * d)
		var g0: Vector3 = boot_xf * WRIST_GRIP - rsh
		var g1: Vector3 = aim_xf * WRIST_GRIP - rsh
		var dir: Vector3 = g0.normalized().slerp(g1.normalized(), e)
		var q: Quaternion = boot_xf.basis.get_rotation_quaternion().slerp(aim_xf.basis.get_rotation_quaternion(), e)
		var b := Basis(q).scaled(Vector3.ONE * s)
		rifle = Transform3D(b, rsh + dir * lerpf(g0.length(), g1.length(), e) - b * WRIST_GRIP)
	rifle_xf = rifle
	rifle_valid = true
	var kr: float = clampf(ride_right, 0.0, 1.0)
	if kr > 0.001:
		var pole_r: Vector3 = (-left * 0.6 - front * 0.6 + Vector3.DOWN * 0.3) if ride_carry else Vector3.ZERO
		right_error = _hand_to(sk, r, rifle * WRIST_GRIP, Ep2BullHero.RIGHT_PALM_M * h, inv, -left, kr, pole_r)
	var kl: float = clampf(ride_left, 0.0, 1.0)
	if kl > 0.001:
		left_error = _hand_to(sk, l, rifle * FORE_GRIP, Ep2BullHero.LEFT_PALM_M * h, inv, left, kl)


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
