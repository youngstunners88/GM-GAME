class_name Ep2LadyMoves
extends RefCounted
## How the Grand Hotel's women stand, talk, wave, step round and walk. Every pose is built from the ground up: both boots planted, her
## weight on one hip and then the other, shoulders and head answering the hips, and each hand put where it belongs (a hip, her hair, her
## skirt, her lips). Each woman has her own manner (`WAYS`). `install` once, after setup(): it puts on the clips tools/ep2_shots/bake_ladies.tscn
## wrote with `build`, so no frame is spent posing them in the game.

const BAKED := "res://src/episode2/extras/people/clips/lady_moves_%s.res"
const STEP_S := 1.0 / 12.0
const LONG := {"Idle": 9.6, "Talk": 7.2, "Greet": 2.8, "Shift": 3.4, "Beckon": 2.6, "Kiss": 2.4, "StepRound": 0.96, "WalkStance": 0.5}
const LOOPS := ["Idle", "Talk", "StepRound", "WalkStance"]
## A hand's place: [out to her own side from the middle, up from the shoulders, ahead of them] in arm lengths; then where the palm looks:
## [out, up, ahead]; then where the elbow goes: [out, up, ahead].
const HIP := [[0.56, -0.58, -0.06], [-0.8, -0.5, 0.0], [0.55, 0.1, -0.85]]
const SKIRT := [[0.52, -0.93, 0.02], [-0.9, 0.0, 0.1], [0.4, 0.0, -0.9]]
const FRONT := [[0.13, -0.70, 0.40], [-0.5, -0.3, -0.7], [0.8, -0.3, -0.4]]
const HAIR := [[0.46, 0.10, 0.10], [-0.9, 0.0, -0.2], [0.9, -0.5, 0.1]]
const CURL := [[0.36, -0.18, 0.28], [-0.7, 0.2, -0.6], [0.7, -0.8, -0.1]]
const NECK := [[0.27, -0.24, 0.24], [-0.2, 0.0, -1.0], [0.7, -0.8, -0.1]]
const OFFER := [[0.46, -0.36, 0.60], [-0.2, 1.0, 0.2], [0.5, -0.8, -0.3]]
const EASY := [[0.38, -0.48, 0.52], [-0.5, 0.7, 0.1], [0.6, -0.6, -0.4]]
const HEART := [[0.08, -0.30, 0.34], [-0.2, 0.0, -1.0], [0.8, -0.5, 0.0]]
const WAVE := [[0.66, 0.06, 0.34], [-0.1, 0.1, 1.0], [0.4, -1.0, -0.1]]
const CALL := [[0.30, -0.16, 0.66], [-0.3, 0.9, -0.3], [0.5, -0.9, -0.1]]
const LIPS := [[0.19, -0.08, 0.30], [-0.1, 0.1, -1.0], [0.8, -0.7, 0.0]]
const BLOWN := [[0.30, -0.08, 0.74], [-0.1, 1.0, 0.1], [0.6, -0.8, -0.2]]
## Per woman: the hands she stands with, and what each clip does with them. Rows are [s, right hand, left hand]; null = as she stands.
const WAYS := {
	"garnet": {"r": HIP, "l": SKIRT, "tilt": 1.0,
		"Idle": [[0.0, null, null], [2.6, null, null], [3.6, null, HAIR], [4.8, null, CURL], [6.0, null, null], [9.6, null, null]],
		"Shift": [[0.0, null, null], [1.0, SKIRT, HIP], [2.4, SKIRT, HIP], [3.4, null, null]]},
	"peacock": {"r": FRONT, "l": FRONT, "tilt": -1.0,
		"Idle": [[0.0, null, null], [2.2, null, null], [3.2, NECK, null], [4.6, NECK, HIP], [5.8, null, HIP], [7.6, null, null], [9.6, null, null]],
		"Shift": [[0.0, null, null], [1.0, HIP, HIP], [2.4, HIP, HIP], [3.4, null, null]]},
	"violet": {"r": SKIRT, "l": HIP, "tilt": 1.0,
		"Idle": [[0.0, null, null], [1.8, null, null], [2.8, CURL, null], [3.6, HAIR, null], [4.6, CURL, null], [5.8, null, null], [9.6, null, null]],
		"Shift": [[0.0, null, null], [1.0, HAIR, null], [2.2, NECK, null], [3.4, null, null]]},
	"scarlett": {"r": HIP, "l": HIP, "tilt": -1.0,
		"Idle": [[0.0, null, null], [3.2, null, null], [4.4, null, SKIRT], [6.8, null, SKIRT], [8.0, null, null], [9.6, null, null]],
		"Shift": [[0.0, null, null], [1.0, null, CURL], [2.3, null, CURL], [3.4, null, null]]},
	"daisy": {"r": FRONT, "l": SKIRT, "tilt": 1.0,
		"Idle": [[0.0, null, null], [2.0, null, null], [3.0, null, CURL], [5.2, null, CURL], [6.4, null, null], [9.6, null, null]],
		"Shift": [[0.0, null, null], [1.0, SKIRT, HIP], [2.4, SKIRT, HIP], [3.4, null, null]]},
}
## The clips every one of them makes her own way of: said with the hand that is freer, the other stays as she stands.
const SAID := {
	"Talk": [[0.0, null, null], [0.6, EASY, null], [1.4, OFFER, null], [2.2, HEART, null], [3.0, null, null], [3.8, null, EASY], [4.5, null, OFFER],
		[5.3, OFFER, OFFER], [6.3, EASY, null], [7.2, null, null]],
	"Greet": [[0.0, null, null], [0.55, WAVE, null], [1.75, WAVE, null], [2.8, null, null]],
	"Beckon": [[0.0, null, null], [0.55, CALL, null], [1.8, CALL, null], [2.6, null, null]],
	"Kiss": [[0.0, null, null], [0.6, LIPS, null], [0.95, LIPS, null], [1.45, BLOWN, null], [1.8, BLOWN, null], [2.4, null, null]],
}
const HAND_BEAT := {"Talk": 0.030, "Greet": 0.0, "Beckon": 0.0, "Kiss": 0.0, "Idle": 0.0, "Shift": 0.0}
const BODY_CLEAR := 1.22                         # a wrist from her spine, in half shoulder widths (less front to back)
const SHORTEST_ARM := 0.44                       # shoulder to wrist, of the whole arm
const SWAY_M := 0.042                            # her hips over the standing foot
const ROLL := 0.095                              # rad: the hip she stands on rides up
const STANCE_M := 0.085                          # each ankle from the middle
const AHEAD_M := 0.035                           # one boot a little before the other
const TOE_OUT := 0.16                            # rad
const DROP_M := 0.016                            # hips under a locked-knee stand
const STEP_LIFT_M := 0.045
## Her walk (Ep2StrideWalk): short steps close to one line, hips rolling, shoulders quiet, hands low and loose.
const GAIT := {"stride_per_height_at_1_3": 0.62, "step_width": 0.30, "strike_deg": 11.0, "toe_off_deg": 40.0, "swing_lift_m": 0.035, "hip_bob_m": 0.016,
	"hip_sway_m": 0.030, "hip_roll_deg": 5.5, "pelvis_turn_deg": 8.0, "chest_turn_deg": 6.0, "lean_deg": -1.0, "arm_swing_deg": 15.0, "elbow_deg": 5.0,
	"flat_at": 0.13}


## Gives `folk` her clips and her walk at `pace` m/s. `way`: a key of WAYS. False when her rig lacks a bone (she keeps her own clips).
static func install(folk: Ep2TownFolk, way: String, pace: float) -> bool:
	var ap: AnimationPlayer = folk.anim_player()
	if ap == null or not ResourceLoader.exists(BAKED % way):
		return build(folk, way, pace)
	var was: String = folk.current_clip()
	var made: AnimationLibrary = load(BAKED % way)
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
	ap.stop(true)
	for clip in made.get_animation_list():
		Ep2TownFolk.put_clip(lib, clip, made.get_animation(clip))
	if not folk.floor_true_clips.has("groundedwalk"): folk.floor_true_clips.append("groundedwalk")
	folk.set_meta("clip_speed", {"GroundedWalk": pace})
	folk.procedural_bob = false
	folk.walk_clip = "GroundedWalk"
	folk.walk_clip_speed = pace
	_ready_to_stand(folk, way, was)
	return true


static func _ready_to_stand(folk: Ep2TownFolk, way: String, was: String) -> void:
	for clip in LOOPS:
		if not folk.looping_clips.has(clip): folk.looping_clips.append(clip)
	folk.set_meta("lady_way", way)
	folk._clip = ""
	folk.play_clip(was if was != "" else "Idle")


## Poses every clip and the walk on her own rig.
static func build(folk: Ep2TownFolk, way: String, pace: float) -> bool:
	var ap: AnimationPlayer = folk.anim_player()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(folk)
	if ap == null or sk == null or not WAYS.has(way):
		return false
	var idx: Dictionary = Ep2SeatPose.bones(sk)
	if idx.is_empty():
		return false
	var rig: Dictionary = _rig(sk, folk, idx)
	var was: String = folk.current_clip()
	var path: String = str(ap.get_node(ap.root_node).get_path_to(sk))
	ap.stop(true)
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
	for clip in LONG:
		var long: float = LONG[clip]
		var poses: Array = []
		var n: int = roundi(long / STEP_S)
		for k in n + 1:
			_pose(sk, idx, rig, WAYS[way], clip, long * float(k) / float(n), long)
			poses.append(Ep2SeatPose._read(sk, idx.hips))
		Ep2TownFolk.put_clip(lib, clip, Ep2SeatPose._clip(sk, path, idx.hips, poses, long, clip in LOOPS))
	Ep2StrideWalk.install(folk, pace, Vector2.ZERO, GAIT, "WalkStance")
	_ready_to_stand(folk, way, was)
	return true


## Standing but not yet facing her way: she steps round on her own feet. Call before folk.step().
static func step_round(folk: Ep2TownFolk) -> void:
	if folk.is_walking() or folk.anim_player() == null or not folk.anim_player().has_animation("StepRound"):
		return
	var off: float = absf(wrapf(folk.facing - folk.rotation.y, -PI, PI))
	var now: String = folk.current_clip()
	if off > 0.30 and now == "idle":
		folk.hold_clip("StepRound")
	elif off < 0.07 and now == "stepround":
		folk.hold_clip("Idle")


static func _rig(sk: Skeleton3D, folk: Ep2TownFolk, idx: Dictionary) -> Dictionary:
	var to_sk: Transform3D = Ep2SpatialFit.to_actor(sk, folk).affine_inverse()
	var up: Vector3 = (to_sk.basis * Vector3.UP).normalized()
	var fwd: Vector3 = (to_sk.basis * Vector3.BACK).normalized()
	var left: Vector3 = up.cross(fwd).normalized()
	var unit: float = to_sk.basis.get_scale().x
	var out: Dictionary = {"up": up, "fwd": fwd, "left": left, "unit": unit}
	var middle: Vector3 = (sk.get_bone_global_rest(idx.thigh_l).origin + sk.get_bone_global_rest(idx.thigh_r).origin) * 0.5
	var ride := INF
	for s in ["l", "r"]:
		var side: Vector3 = left if s == "l" else -left
		var h: Transform3D = sk.get_bone_global_rest(idx["hand_" + s])
		var along: Vector3 = (h.origin - sk.get_bone_global_rest(idx["fore_" + s]).origin).normalized()
		var palm: Vector3 = -up - side * 0.5
		palm = (palm - along * palm.dot(along)).normalized()
		var foot: Transform3D = sk.get_bone_global_rest(idx["foot_" + s])
		var thigh: Vector3 = sk.get_bone_global_rest(idx["thigh_" + s]).origin
		var shin: Vector3 = sk.get_bone_global_rest(idx["shin_" + s]).origin
		var leg: float = thigh.distance_to(shin) + shin.distance_to(foot.origin)
		var plant: Vector3 = middle - up * (middle - foot.origin).dot(up) + (side * STANCE_M + fwd * (AHEAD_M * (1.0 if s == "l" else -1.0))) * unit
		var gap: Vector3 = thigh - plant
		var flat: Vector3 = gap - up * gap.dot(up)
		ride = minf(ride, sqrt(maxf(0.0, pow(leg * 0.998, 2.0) - flat.length_squared())) - gap.dot(up))
		out[s] = {"side": side, "own": Basis(along, palm, along.cross(palm)).inverse() * h.basis.orthonormalized(), "plant": plant,
			"sole": Basis(up, TOE_OUT * (1.0 if s == "l" else -1.0)) * foot.basis.orthonormalized()}
	out["ride"] = ride - DROP_M * unit              # how far her hips move from the model's own height, so both knees stay soft
	return out


## Which foot she stands on at `t`: 1 her left, -1 her right.
static func _weight(clip: String, t: float, long: float) -> float:
	match clip:
		"Idle": return smoothstep(0.6, 1.8, t) * 2.0 - 1.0 - 2.0 * smoothstep(6.4, 7.8, t) if t < 8.2 else -1.0
		"Talk": return -cos(TAU * t / long * 2.0)
		"Shift": return -1.0 + 2.0 * smoothstep(0.2, 1.1, t) * (1.0 - smoothstep(2.3, 3.2, t))
		"Greet", "Beckon", "Kiss": return -1.0 + 1.7 * smoothstep(0.1, 0.7, t) * (1.0 - smoothstep(long - 0.9, long - 0.1, t))
		"StepRound": return sin(TAU * t / long)
	return 0.0


static func _pose(sk: Skeleton3D, idx: Dictionary, rig: Dictionary, way: Dictionary, clip: String, t: float, long: float) -> void:
	for b in sk.get_bone_count():
		sk.set_bone_pose_rotation(b, sk.get_bone_rest(b).basis.get_rotation_quaternion())
	sk.set_bone_pose_position(idx.hips, sk.get_bone_rest(idx.hips).origin)
	var up: Vector3 = rig.up
	var fwd: Vector3 = rig.fwd
	var left: Vector3 = rig.left
	var unit: float = rig.unit
	var turn: float = TAU * t / long
	var w: float = _weight(clip, t, long)
	var breath: float = sin(turn * (3.0 if clip == "Idle" else 2.0))
	var still: bool = clip == "WalkStance"
	# hips over the foot she stands on, that hip high, the other knee soft
	var amount: float = 0.0 if still else (0.55 if clip == "StepRound" else 1.0)
	var moved: Vector3 = left * (SWAY_M * w * amount * unit) + up * (float(rig.ride) - 0.010 * absf(w) * amount * unit)
	var parent: int = sk.get_bone_parent(idx.hips)
	var pb: Basis = sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_position(idx.hips, sk.get_bone_pose_position(idx.hips) + pb.inverse() * moved)
	var roll: float = ROLL * w * amount
	Ep2SeatPose._turn(sk, idx.hips, Basis(up, 0.07 * w * amount) * Basis(fwd, roll))
	Ep2SeatPose._turn(sk, idx.spine, Basis(up, -0.05 * w * amount) * Basis(fwd, -roll * 0.95) * Basis(left, -0.03 + 0.006 * breath))
	Ep2SeatPose._turn(sk, idx.chest, Basis(fwd, -roll * 0.55) * Basis(left, -0.010 * breath))
	Ep2SeatPose._turn(sk, idx.neck, Basis(fwd, roll * 0.35))
	var tilt: float = float(way.tilt) * 0.07 + 0.05 * w
	if clip == "Talk":
		tilt += 0.05 * sin(turn * 3.0)
		Ep2SeatPose._turn(sk, idx.head, Basis(left, 0.045 * sin(turn * 5.0) * sin(turn * 0.5)))
	elif clip == "Kiss":
		Ep2SeatPose._turn(sk, idx.head, Basis(left, 0.10 * smoothstep(0.3, 0.7, t) * (1.0 - smoothstep(0.95, 1.4, t))))
	Ep2SeatPose._turn(sk, idx.head, Basis(fwd, 0.0 if still else tilt * amount))
	for s in ["l", "r"]:
		var foot: int = idx["foot_" + s]
		var plant: Vector3 = rig[s].plant
		if clip == "StepRound":
			plant += up * (STEP_LIFT_M * unit * pow(maxf(0.0, sin(turn) * (-1.0 if s == "l" else 1.0)), 1.4))
		Ep2ArmIK.solve_two_bone(sk, idx["thigh_" + s], idx["shin_" + s], foot, plant, (fwd + (rig[s].side as Vector3) * 0.10).normalized())
		Ep2SeatPose._set_global(sk, foot, rig[s].sole)
	_arms(sk, idx, rig, way, clip, t, breath)


static func _arms(sk: Skeleton3D, idx: Dictionary, rig: Dictionary, way: Dictionary, clip: String, t: float, breath: float) -> void:
	var up: Vector3 = rig.up
	var mid: Vector3 = (sk.get_bone_global_pose(idx.arm_l).origin + sk.get_bone_global_pose(idx.arm_r).origin) * 0.5
	var chest: Basis = sk.get_bone_global_pose(idx.chest).basis.orthonormalized() * sk.get_bone_global_rest(idx.chest).basis.orthonormalized().inverse()
	var keys: Array = way.get(clip, SAID.get(clip, []))
	for s in ["r", "l"]:
		var arm: int = idx["arm_" + s]
		var fore: int = idx["fore_" + s]
		var hand: int = idx["hand_" + s]
		var reach: float = sk.get_bone_global_pose(arm).origin.distance_to(sk.get_bone_global_pose(fore).origin) \
			+ sk.get_bone_global_pose(fore).origin.distance_to(sk.get_bone_global_pose(hand).origin)
		var stands: Array = way[s] if clip != "WalkStance" else SKIRT
		var at: Array = [stands.map(_vec), 0.0] if keys.is_empty() else _place(stands, keys, 1 if s == "r" else 2, t)
		var place: Array = at[0]
		var said: float = at[1]
		var spot: Vector3 = place[0]
		if clip == "Talk":
			spot.y += float(HAND_BEAT.Talk) * said * sin(t * 7.5)
		elif clip == "Greet":
			spot.x += 0.13 * said * sin(t * 11.0)                  # the wave comes from the elbow, side to side
		elif clip == "Beckon":
			spot += Vector3(0.0, 0.10, -0.10) * said * (0.5 - 0.5 * cos(t * 9.0))
		spot.y += 0.006 * breath
		var side: Vector3 = rig[s].side
		var side_c: Vector3 = chest * side
		var to: Vector3 = mid + (side_c * spot.x + up * spot.y + chest * (rig.fwd as Vector3) * spot.z) * reach
		to = _clear_of_body(sk, idx, rig, to, sk.get_bone_global_pose(arm).origin, reach)
		Ep2ArmIK.solve_two_bone(sk, arm, fore, hand, to, _dir(place[2], rig, side))
		var along: Vector3 = (sk.get_bone_global_pose(hand).origin - sk.get_bone_global_pose(fore).origin).normalized()
		var palm: Vector3 = _dir(place[1], rig, side)
		palm = (palm - along * palm.dot(along)).normalized()
		Ep2SeatPose._set_global(sk, hand, Basis(along, palm, along.cross(palm)) * (rig[s].own as Basis))


## A wrist's way between two places goes round her, not through her, and never folds the elbow shut.
static func _clear_of_body(sk: Skeleton3D, idx: Dictionary, rig: Dictionary, to: Vector3, shoulder: Vector3, reach: float) -> Vector3:
	var up: Vector3 = rig.up
	var hips: Vector3 = sk.get_bone_global_pose(idx.hips).origin
	var top: Vector3 = sk.get_bone_global_pose(idx.head).origin
	var spine: Vector3 = hips.lerp(top, clampf((to - hips).dot(up) / (top - hips).dot(up), 0.0, 1.0))
	var wide: float = sk.get_bone_global_pose(idx.arm_l).origin.distance_to(sk.get_bone_global_pose(idx.arm_r).origin) * 0.5
	var off: Vector3 = to - spine
	off -= up * off.dot(up)
	var far: float = Vector2(off.dot(rig.left) / wide, off.dot(rig.fwd) / (wide * 0.62)).length()
	to += off * (maxf(far, BODY_CLEAR) / maxf(far, 0.05) - 1.0)
	var arm: Vector3 = to - shoulder
	return shoulder + arm.normalized() * maxf(arm.length(), reach * SHORTEST_ARM)


static func _dir(v: Vector3, rig: Dictionary, side: Vector3) -> Vector3:
	return (side * v.x + (rig.up as Vector3) * v.y + (rig.fwd as Vector3) * v.z).normalized()


## The hand at `t` along `keys`: [[place, palm, elbow] as vectors, how far it is from the way she stands (0..1)].
static func _place(stands: Array, keys: Array, col: int, t: float) -> Array:
	var i: int = 0
	while i < keys.size() - 2 and t >= float(keys[i + 1][0]):
		i += 1
	var a: Array = keys[i][col] if keys[i][col] != null else stands
	var b: Array = keys[i + 1][col] if keys[i + 1][col] != null else stands
	var k: float = smoothstep(float(keys[i][0]), float(keys[i + 1][0]), t)
	return [range(3).map(func(c: int) -> Vector3: return _vec(a[c]).lerp(_vec(b[c]), k)),
		lerpf(0.0 if keys[i][col] == null else 1.0, 0.0 if keys[i + 1][col] == null else 1.0, k)]


static func _vec(v: Variant) -> Vector3:
	return v if v is Vector3 else Vector3(v[0], v[1], v[2])
