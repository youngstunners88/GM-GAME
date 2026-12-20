class_name Ep2CowerPose
extends RefCounted
## A frightened person after gunfire: crouched low on their own feet, back bent, head down, both hands over the head, trembling.
## Solved from the person's own skeleton (the Ep2RanchPose kinematics), keyed into their own default library as CLIP.

const CLIP := "HallCower"                           # no "sit" in the name: Ep2TownFolk keeps the soles on the floor
const LOOP := 0.6
const BEATS := [0.0, 0.15, 0.3, 0.45, 0.6]
const DROP := 0.4                                   # how far the hips come down (metres)
const BACK := 0.07                                  # and back, over the heels
const LEAN := 0.62                                  # radians the spine bends forward
const HEAD_DOWN := 0.3
const TREMBLE := 0.03                               # radians of shake in the back


## Install the clip on `f`. Returns false when the rig cannot be read (the caller then leaves them standing, alert).
static func install(f: Ep2TownFolk) -> bool:
	if f == null or f.model == null:
		return false
	var sks: Array = f.model.find_children("*", "Skeleton3D", true, false)
	var ap: AnimationPlayer = f.anim_player()
	if sks.is_empty() or ap == null:
		return false
	var sk: Skeleton3D = sks[0]
	var rel: Transform3D = Transform3D.IDENTITY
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
	var poses: Array = []
	for b in BEATS:
		poses.append(_solve(sk, idx, axes[0], axes[1], axes[2], unit, float(b) / LOOP * TAU))
	return Ep2RanchPose._key(ap, sk, poses, BEATS, LOOP, CLIP, true)


## Put `f` into the pose (installed on first use), facing away from `threat`, at a random point of the tremble.
static func cower(f: Ep2TownFolk, threat: Vector3, rng: RandomNumberGenerator) -> bool:
	if f == null or f.dead:
		return false
	var ap: AnimationPlayer = f.anim_player()
	if ap == null:
		return false
	if not ap.has_animation(CLIP) and not install(f):
		return false
	f.stop()
	var away: Vector3 = (f.position - threat) * Vector3(1, 0, 1)
	if away.length() > 0.01:
		f.face_point(f.position + away.rotated(Vector3.UP, rng.randf_range(-0.6, 0.6)))
		f.rotation.y = f.facing
	f.hold_clip(CLIP)
	f.play_clip(CLIP, rng.randf_range(0.85, 1.2))
	ap.seek(rng.randf_range(0.0, LOOP), true)
	f.set_meta("cowering", true)
	return true


static func _solve(skel: Skeleton3D, idx: Dictionary, fwd: Vector3, up: Vector3, right: Vector3, unit: float, phase: float) -> Dictionary:
	var local_rot: Dictionary = Ep2RanchPose._rest_rotations(skel)
	var hips: int = idx["Hips"]
	var shake: float = sin(phase)
	var feet: Dictionary = {}
	for side in ["Left", "Right"]:
		feet[side] = skel.get_bone_global_rest(idx[side + "Foot"]).origin
	var hips_pos: Vector3 = skel.get_bone_rest(hips).origin - up * ((DROP + 0.006 * shake) / unit) - fwd * (BACK / unit)
	var G: Callable = func(i: int) -> Transform3D: return Ep2RanchPose._global(skel, i, local_rot, hips_pos, hips)
	Ep2RanchPose._tilt(skel, idx["Spine"], local_rot, G, right, LEAN + TREMBLE * shake)
	Ep2RanchPose._rotate_global(skel, idx["Spine"], local_rot, G, fwd, TREMBLE * 0.5 * sin(phase * 2.0))
	Ep2RanchPose._tilt(skel, idx["Head"], local_rot, G, right, HEAD_DOWN)
	for side in ["Left", "Right"]:
		var s: float = -1.0 if side == "Left" else 1.0
		var hip: Vector3 = (G.call(idx[side + "UpLeg"]) as Transform3D).origin
		var thigh: float = skel.get_bone_rest(idx[side + "Leg"]).origin.length()
		var shin: float = skel.get_bone_rest(idx[side + "Foot"]).origin.length()
		var ankle: Vector3 = feet[side] + fwd * (0.06 / unit)
		if ankle.distance_to(hip) > (thigh + shin) * 0.98:
			ankle = hip + (ankle - hip).normalized() * (thigh + shin) * 0.98
		var knee: Vector3 = Ep2RanchPose._two_bone(hip, ankle, thigh, shin, hip + fwd * (1.0 / unit) + right * (s * 0.18 / unit))
		Ep2RanchPose._aim(skel, idx[side + "UpLeg"], local_rot, G, (knee - hip).normalized())
		Ep2RanchPose._aim(skel, idx[side + "Leg"], local_rot, G, (ankle - knee).normalized())
		Ep2RanchPose._aim(skel, idx[side + "Foot"], local_rot, G, (fwd * 0.93 - up * 0.36).normalized())
	var head: Vector3 = (G.call(idx["Head"]) as Transform3D).origin
	for side in ["Left", "Right"]:
		var s: float = -1.0 if side == "Left" else 1.0
		var shoulder: Vector3 = (G.call(idx[side + "Arm"]) as Transform3D).origin
		var target: Vector3 = head + up * (0.1 / unit) + fwd * (0.04 / unit) + right * (s * 0.07 / unit)
		var pole: Vector3 = shoulder + right * (s * 0.4 / unit) + fwd * (0.25 / unit)
		var hand_dir: Vector3 = (-fwd * 0.5 - right * (s * 0.6) + up * 0.15).normalized()
		Ep2RanchPose._reach_arm(skel, idx, local_rot, G, side, target, pole, hand_dir)
	return Ep2RanchPose._result_chain(skel, idx, local_rot, hips_pos)
