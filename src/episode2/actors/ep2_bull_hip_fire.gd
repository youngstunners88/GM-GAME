class_name Ep2BullHipFire
extends SkeletonModifier3D
## Inferno Bull's rifle hold: TWO HANDS on his Winchester (founder 2026-11-29 B1: "Inferno is absolutely trash. He isnt even holding the
## gun correctly" - image01/02: the rifle loose at the hip, the hands not on it).
##
## Since 2026-11-23 Inferno is the founder's "Inferno New" model: both hands are free (no rifle sculpted in, no fist fused into a pouch),
## so the rifle is a real prop and the arms hold it:
##   * the rifle's frame is placed from his BODY (chest / right shoulder + facing), never from a hand: a low-ready carry across the
##     body (butt by the right hip, muzzle forward-left-up) while he stands, walks and talks; shouldered at the target while he aims
##     and fires, with recoil back along the stock and the muzzle climbing;
##   * then each arm is solved (Ep2ArmIK.solve_two_bone) so its PALM lands on a grip marker measured on the rifle GLB
##     (tools-side profile of winchester_1886.glb): the right hand round the wrist of the stock behind the lever, the left hand
##     under the fore-end. The palm offset is re-read after each solve pass so the palm, not the wrist bone, meets the marker.
##   * a hand that is busy elsewhere (an IK reach: the lift lever, a hand-over; or `right_busy` while he carries the reward rifle)
##     lets go and the other hand carries the rifle upright at his side.
## Runs LAST on his skeleton (after Ep2BullRestArm, Ep2MotionLayer and the reach IK), so it is the final word on the arms it holds.
## The class keeps its old name: every chamber already adds it through Ep2BullHero.add_hip_fire().

## Grip markers in the rifle GLB's own frame (1.2 m long, muzzle +Z, centred; metres before `rifle_scale`). Measured 2026-11-29 from the
## mesh's height profile along its length: lever loop/trigger at z -0.30..-0.25 below the axis, the stock's narrow wrist behind it, the
## fore-end wood + magazine tube under the barrel at z 0.0..0.2.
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
## The rifle prop's scale (the chamber's own: Ep2BullHero._scale, SmeltingFacilityChamber.BULL_RIFLE_SCALE).
var rifle_scale: float = 1.36
## The right hand carries something else (the reward Winchester on the walk to the counter): the left hand carries his rifle alone.
var right_busy: bool = false
## Kept for the lift lever (old API): the rifle stays upright while the left hand works. Now a busy left hand hands the rifle to the right.
var rifle_up: float = 0.0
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
	if sk == null or actor == null or hold <= 0.001:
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
		# carry: low ready across the body - butt by the right hip, muzzle forward-left and up; aim: butt in the right shoulder pocket
		# port arms (B1 2026-12-01): diagonal across his chest, muzzle up past his LEFT shoulder (dir.y 0.87) - the shoulder-carried,
		# always-visible rifle of the 2026-10 hideout ruling (tests/ep2_hideout_corrections), now held in both hands. The earlier low-ready
		# (muzzle forward, dir.y 0.46) pointed it at whoever stood in front of him.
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
	# Keep both grips inside arm's reach: a rifle placed for a longer-armed man is slid toward the shoulder that cannot reach it
	# (measured: the low-ready fore-end sat 22.7 cm beyond Inferno's left reach, 2026-11-29).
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


## Solve one arm so its palm (palm_m in the hand bone's frame, metres) lands on `target_w` (world). Eight passes: the palm offset depends
## on the hand's orientation, which the solve changes (3 passes left the left palm 3-4.4 cm off the fore-end; 8 converge to < 0.2 cm,
## measured in ep2_character_motion 2026-12-01). Returns the palm-to-target error in metres.
func _hand_to(sk: Skeleton3D, b: Array, target_w: Vector3, palm_m: Vector3, inv: Transform3D, out_w: Vector3, k: float) -> float:
	var a: int = b[0]
	var f: int = b[1]
	var hnd: int = b[2]
	var q0: Array[Quaternion] = [sk.get_bone_pose_rotation(a), sk.get_bone_pose_rotation(f), sk.get_bone_pose_rotation(hnd)]
	var sc: float = maxf(sk.global_transform.basis.get_scale().x, 0.0001)
	var pole: Vector3 = (inv.basis * (out_w * 0.55 + Vector3.DOWN * 0.85)).normalized()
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
