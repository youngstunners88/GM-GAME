class_name Ep2TalkArms
extends RefCounted
## Standing, talking and greeting clips for a speaker, built on the way he already stands: legs, hips and back come from his own Idle, and
## the arms are laid out here by where each hand goes, clear of the body, one hand talking at a time. `install` once after setup().

const STEP_S := 1.0 / 12.0
const IDLE_S := 6.4
const TALK_S := 7.2
const GREET_S := 2.4
const SHIFT_S := 3.2
## A hand's place: [toward his own side from the middle, up from the shoulders, ahead of them] in arm lengths, and how the palm faces
## (0 = in toward the body, 1 = up and open).
const RESTS := {
	"clasp": {"r": [0.15, -0.70, 0.43, 0.0], "l": [0.17, -0.76, 0.37, 0.0]},
	"side": {"r": [0.62, -0.90, 0.16, 0.0], "l": [0.62, -0.90, 0.14, 0.0]},
	"half": {"r": [0.12, -0.68, 0.45, 0.0], "l": [0.64, -0.90, 0.14, 0.0]},
}
const OPEN := [0.42, -0.42, 0.66, 1.0]           # a hand offered to whoever listens
const EASY := [0.34, -0.52, 0.58, 0.7]
const LOW := [0.40, -0.60, 0.52, 0.8]
const HEART := [0.27, -0.44, 0.48, 0.0]
const BELLY := [0.30, -0.62, 0.44, 0.0]
## [s, right hand, left hand]; null = at rest.
const TALK := [[0.0, null, null], [0.5, EASY, null], [1.3, OPEN, null], [2.1, EASY, null], [2.9, null, null], [3.7, null, LOW],
	[4.5, null, OPEN], [5.2, LOW, LOW], [6.0, EASY, null], [7.2, null, null]]
const GREET := [[0.0, null, null], [0.55, HEART, null], [1.35, HEART, null], [1.8, LOW, null], [2.4, null, null]]
const LAUGH := [[0.0, null, null], [0.45, BELLY, BELLY], [1.75, BELLY, BELLY], [2.4, null, null]]     # both hands on a shaking belly
const SHIFT := [[0.0, null, null], [0.9, LOW, null], [2.0, LOW, null], [3.2, null, null]]          # a small change of stand, one hand loose
const KEYS := {"Shift": SHIFT, "Talk": TALK, "Greet": GREET, "Laugh": LAUGH}
const LOOPS := ["Idle", "Talk"]
const BEAT := 0.030                              # arm lengths a talking hand goes up and down with the words
const BOW := 0.10                                # rad his back bends in the greeting


## Replaces his Idle, Talk and Greet. `rest`: how his hands are when he says nothing (RESTS). `wide`: his girth, x the hands' distance from
## the middle and ahead. `clips`: which to make (Laugh and Shift are there for the asking). `stance`: his own clip whose first
## frame he stands like. False when his rig lacks a bone (he keeps his own clips).
static func install(folk: Ep2TownFolk, rest: String, wide: float = 1.0, clips: Array = ["Idle", "Talk", "Greet"], stance: String = "Idle") -> bool:
	var ap: AnimationPlayer = folk.anim_player()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(folk)
	if ap == null or sk == null or not ap.has_animation(stance):
		return false
	var idx: Dictionary = Ep2SeatPose.bones(sk)
	if idx.is_empty():
		return false
	var rig: Dictionary = _rig(sk, folk, idx)
	var was: String = folk.current_clip()
	var path: String = str(ap.get_node(ap.root_node).get_path_to(sk))
	var made: Dictionary = {}
	ap.play(stance, 0.0)
	for clip in clips:
		var long: float = {"Idle": IDLE_S, "Talk": TALK_S, "Greet": GREET_S, "Laugh": GREET_S, "Shift": SHIFT_S}[clip]
		var poses: Array = []
		var n: int = roundi(long / STEP_S)
		for k in n + 1:
			var t: float = long * float(k) / float(n)
			ap.seek(0.0, true)                       # one steady stance: his own sway is far slower than a line
			ap.advance(0.0)
			_pose(sk, idx, rig, rest, wide, clip, t, long)
			poses.append(Ep2SeatPose._read(sk, idx.hips))
		made[clip] = Ep2SeatPose._clip(sk, path, idx.hips, poses, long, clip in LOOPS)
	ap.stop(true)
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
	for clip in made:
		Ep2TownFolk.put_clip(lib, clip, made[clip])
	folk.set_meta("talk_arms", rest)
	folk._clip = ""
	folk.play_clip(was if was != "" else "Idle")
	return true


static func _rig(sk: Skeleton3D, folk: Ep2TownFolk, idx: Dictionary) -> Dictionary:
	var to_sk: Transform3D = Ep2SpatialFit.to_actor(sk, folk).affine_inverse()
	var up: Vector3 = (to_sk.basis * Vector3.UP).normalized()
	var fwd: Vector3 = (to_sk.basis * Vector3.BACK).normalized()
	var out: Dictionary = {"up": up, "fwd": fwd, "left": up.cross(fwd).normalized()}
	for s in ["l", "r"]:
		var side: Vector3 = (out.left as Vector3) * (1.0 if s == "l" else -1.0)
		var h: Transform3D = sk.get_bone_global_rest(idx["hand_" + s])
		var along: Vector3 = (h.origin - sk.get_bone_global_rest(idx["fore_" + s]).origin).normalized()
		var palm: Vector3 = -up - side * 0.5         # a palm at rest looks down (arms out) or at the thigh (arms hanging)
		palm = (palm - along * palm.dot(along)).normalized()
		out[s] = {"side": side, "own": Basis(along, palm, along.cross(palm)).inverse() * h.basis.orthonormalized()}
	return out


static func _pose(sk: Skeleton3D, idx: Dictionary, rig: Dictionary, rest: String, wide: float, clip: String, t: float, long: float) -> void:
	var left: Vector3 = rig.left
	var fwd: Vector3 = rig.fwd
	var turn: float = TAU * t / long
	var sway: float = sin(turn)
	Ep2SeatPose._turn(sk, idx.spine, Basis(fwd, 0.016 * sway) * Basis(left, 0.008 * sin(turn * 2.0)))
	Ep2SeatPose._turn(sk, idx.head, Basis(fwd, -0.02 * sway))
	if clip == "Greet":
		var bow: float = BOW * smoothstep(0.15, 0.8, t) * (1.0 - smoothstep(1.3, 2.1, t))
		Ep2SeatPose._turn(sk, idx.spine, Basis(left, bow))
		Ep2SeatPose._turn(sk, idx.head, Basis(left, bow * 0.8))
	elif clip == "Laugh":
		var on: float = smoothstep(0.2, 0.6, t) * (1.0 - smoothstep(1.6, 2.2, t))
		Ep2SeatPose._turn(sk, idx.spine, Basis(left, (-0.07 + 0.022 * sin(t * 27.0)) * on))
		Ep2SeatPose._turn(sk, idx.head, Basis(left, -0.06 * on))
	elif clip == "Shift":
		Ep2SeatPose._turn(sk, idx.spine, Basis(fwd, 0.035 * sin(PI * t / long)))
	elif clip == "Talk":
		Ep2SeatPose._turn(sk, idx.head, Basis(left, 0.045 * sin(turn * 5.0) * sin(turn * 0.5)))
	var a_l: Vector3 = sk.get_bone_global_pose(idx.arm_l).origin
	var a_r: Vector3 = sk.get_bone_global_pose(idx.arm_r).origin
	var mid: Vector3 = (a_l + a_r) * 0.5
	for s in ["r", "l"]:
		var arm: int = idx["arm_" + s]
		var fore: int = idx["fore_" + s]
		var hand: int = idx["hand_" + s]
		var reach: float = sk.get_bone_global_pose(arm).origin.distance_to(sk.get_bone_global_pose(fore).origin) \
			+ sk.get_bone_global_pose(fore).origin.distance_to(sk.get_bone_global_pose(hand).origin)
		var at: Array = _place(RESTS[rest][s], KEYS[clip], 1 if s == "r" else 2, t) if clip != "Idle" else [RESTS[rest][s], 0.0]
		var p: Array = at[0]
		var side: Vector3 = rig[s].side
		var to: Vector3 = mid + (side * float(p[0]) * wide + (rig.up as Vector3) * (float(p[1]) + (0.0 if clip == "Shift" else BEAT) * float(at[1]) * sin(t * (27.0 if clip == "Laugh" else 7.5)) * (0.5 if clip == "Laugh" else 1.0) + 0.008 * sin(turn * 2.0))
			+ fwd * float(p[2]) * wide) * reach
		Ep2ArmIK.solve_two_bone(sk, arm, fore, hand, to, (side * 0.75 - fwd * 0.55 - (rig.up as Vector3) * 0.5).normalized())
		var along: Vector3 = (sk.get_bone_global_pose(hand).origin - sk.get_bone_global_pose(fore).origin).normalized()
		var palm: Vector3 = (-side * 0.8 - fwd * 0.5).lerp((rig.up as Vector3) - side * 0.45, float(p[3]))
		palm = (palm - along * palm.dot(along)).normalized()
		Ep2SeatPose._set_global(sk, hand, Basis(along, palm, along.cross(palm)) * (rig[s].own as Basis))


## Where the hand is at `t` along `keys`, and how much it is talking (0 at rest).
static func _place(rest: Array, keys: Array, col: int, t: float) -> Array:
	var i: int = 0
	while i < keys.size() - 2 and t >= float(keys[i + 1][0]):
		i += 1
	var a: Array = keys[i][col] if keys[i][col] != null else rest
	var b: Array = keys[i + 1][col] if keys[i + 1][col] != null else rest
	var k: float = smoothstep(float(keys[i][0]), float(keys[i + 1][0]), t)
	var out: Array = []
	for c in 4:
		out.append(lerpf(float(a[c]), float(b[c]), k))
	return [out, lerpf(0.0 if keys[i][col] == null else 1.0, 0.0 if keys[i + 1][col] == null else 1.0, k)]
