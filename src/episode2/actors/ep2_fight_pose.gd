extends RefCounted
## A fist fight between two townspeople, and the one who steps in: a guard with both fists up, one straight right from it, and both arms
## held out to keep two men apart. Solved from the person's own skeleton (the Ep2RanchPose kinematics) into their own library.

const GUARD := "FightGuard"
const SWING := "FightSwing"
const APART := "FightApart"
const SWING_LANDS := 0.34                   # s into SWING: the fist is all the way out
const DROP := 0.07                          # m the hips come down, both knees bent
const STANCE := 0.15                        # m: left foot ahead, right foot behind

## Hands are [out from his own side, up, ahead] of the shoulder, in arm lengths. `twist` turns the chest to his left (radians).
const UP := {"lean": 0.14, "twist": -0.16, "left": [-0.18, 0.20, 0.58], "right": [-0.22, 0.16, 0.42]}
const BOB := {"lean": 0.18, "twist": -0.10, "left": [-0.18, 0.15, 0.55], "right": [-0.22, 0.12, 0.45], "dip": 0.025}
const BACK := {"lean": 0.08, "twist": -0.52, "left": [-0.20, 0.20, 0.52], "right": [0.16, 0.02, 0.16]}
const OUT := {"lean": 0.26, "twist": 0.46, "left": [-0.14, 0.14, 0.38], "right": [-0.22, 0.14, 0.96]}
const WIDE := {"lean": 0.10, "twist": 0.0, "left": [0.62, 0.02, 0.58], "right": [0.62, 0.02, 0.58]}
const PUSH := {"lean": 0.16, "twist": 0.0, "left": [0.66, -0.06, 0.64], "right": [0.66, -0.06, 0.64], "dip": 0.02}
const CLIPS := {
	GUARD: {"loop": true, "length": 0.9, "beats": [[0.0, UP], [0.45, BOB], [0.9, UP]]},
	SWING: {"loop": false, "length": 0.8, "beats": [[0.0, UP], [0.18, BACK], [0.34, OUT], [0.42, OUT], [0.8, UP]]},
	APART: {"loop": true, "length": 1.1, "beats": [[0.0, WIDE], [0.5, PUSH], [1.1, WIDE]]},
}


## The clips on `f`, each made once. False when his rig cannot be read.
static func install(f: Ep2TownFolk, clips: Array) -> bool:
	var ap: AnimationPlayer = f.anim_player() if f != null and f.model != null else null
	if ap == null:
		return false
	var want: Array = clips.filter(func(c: String) -> bool: return not ap.has_animation(c))
	if want.is_empty():
		return true
	var skels: Array = f.model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return false
	var sk: Skeleton3D = skels[0]
	var rel := Transform3D.IDENTITY
	var c: Node = sk
	while c != null and c != f.model:
		if c is Node3D:
			rel = (c as Node3D).transform * rel
		c = c.get_parent()
	var inverse: Basis = rel.basis.inverse()
	var unit: float = maxf(0.0001, f.model.scale.y * rel.basis.get_scale().y)
	var axes: Array = Ep2RanchPose._axes((inverse * Vector3.BACK).normalized(), (inverse * Vector3.UP).normalized())
	var idx: Dictionary = Ep2RanchPose._indices(sk)
	if axes.is_empty() or idx.is_empty():
		return false
	for clip: String in want:
		var spec: Dictionary = CLIPS[clip]
		var poses: Array = spec.beats.map(func(b: Array) -> Dictionary: return _solve(sk, idx, axes[0], axes[1], axes[2], unit, b[1]))
		if not Ep2RanchPose._key(ap, sk, poses, spec.beats.map(func(b: Array) -> float: return b[0]), spec.length, clip, spec.loop):
			return false
	return true


static func _solve(skel: Skeleton3D, idx: Dictionary, fwd: Vector3, up: Vector3, right: Vector3, unit: float, how: Dictionary) -> Dictionary:
	var local_rot: Dictionary = Ep2RanchPose._rest_rotations(skel)
	var hips: int = idx["Hips"]
	var hips_pos: Vector3 = skel.get_bone_rest(hips).origin - up * ((DROP + float(how.get("dip", 0.0))) / unit)
	var G: Callable = func(i: int) -> Transform3D: return Ep2RanchPose._global(skel, i, local_rot, hips_pos, hips)
	Ep2RanchPose._rotate_global(skel, idx["Spine"], local_rot, G, up, how.twist)
	Ep2RanchPose._tilt(skel, idx["Spine"], local_rot, G, right, how.lean)
	Ep2RanchPose._rotate_global(skel, idx["Head"], local_rot, G, up, -float(how.twist) * 0.85)
	for side: String in ["Left", "Right"]:
		var s: float = -1.0 if side == "Left" else 1.0
		var hip: Vector3 = (G.call(idx[side + "UpLeg"]) as Transform3D).origin
		var thigh: float = skel.get_bone_rest(idx[side + "Leg"]).origin.length()
		var shin: float = skel.get_bone_rest(idx[side + "Foot"]).origin.length()
		var ankle: Vector3 = skel.get_bone_global_rest(idx[side + "Foot"]).origin - fwd * (s * STANCE / unit) + right * (s * 0.04 / unit)
		if ankle.distance_to(hip) > (thigh + shin) * 0.985:
			ankle = hip + (ankle - hip).normalized() * (thigh + shin) * 0.985
		var knee: Vector3 = Ep2RanchPose._two_bone(hip, ankle, thigh, shin, hip + fwd * (1.0 / unit) + right * (s * 0.15 / unit))
		Ep2RanchPose._aim(skel, idx[side + "UpLeg"], local_rot, G, (knee - hip).normalized())
		Ep2RanchPose._aim(skel, idx[side + "Leg"], local_rot, G, (ankle - knee).normalized())
		Ep2RanchPose._aim(skel, idx[side + "Foot"], local_rot, G, (fwd * 0.93 - up * 0.36).normalized())
		var shoulder: Vector3 = (G.call(idx[side + "Arm"]) as Transform3D).origin
		var arm: float = skel.get_bone_rest(idx[side + "ForeArm"]).origin.length() + skel.get_bone_rest(idx[side + "Hand"]).origin.length()
		var at: Array = how[side.to_lower()]
		var hand: Vector3 = shoulder + (right * (s * float(at[0])) + up * float(at[1]) + fwd * float(at[2])) * arm
		var pole: Vector3 = shoulder + right * (s * 0.5 * arm) - up * arm
		var open: bool = float(at[0]) > 0.5
		Ep2RanchPose._reach_arm(skel, idx, local_rot, G, side, hand, pole, (up * 0.9 + fwd * 0.3 if open else (hand - shoulder)).normalized())
	return Ep2RanchPose._result_chain(skel, idx, local_rot, hips_pos)
