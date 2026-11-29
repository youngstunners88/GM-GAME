class_name Ep2RanchPose
extends RefCounted
## Runtime ranch clips for the supplied Tripo/Mixamo townsfolk rigs.
##
## Poses are solved from each skeleton's own rest transforms. Bones are aimed
## with shortest-arc rotations, the hands use a two-bone reach, and the results
## are keyed as ordinary animations. Installing a clip never changes the model.

const RIDE: String = "RanchRide"
const BRUSH: String = "RanchBrush"
const CARRY: String = "RanchCarry"
const MOUNT: String = "RanchMount"
## A passenger on a bench (knees together, feet on the boards, hands in the lap on what he holds) and the man on a driver's box (hands on
## the reins); and the one-shot step up onto a vehicle that ends in that bench pose (hand on the rail, foot on the step, turn, sit).
const BENCH: String = "RanchBench"
const DRIVE: String = "RanchDrive"
const BOARD: String = "RanchBoard"
const BOARD_LENGTH: float = 1.3
## Prefix of the load-carrying copies of a rig's own gait clips (install_carry_load): "Run" -> "CarryRun" (a prefix, so play_clip("Run") never picks it).
const CARRY_PREFIX: String = "Carry"
const _LOAD_BONES: Array = ["Spine", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]

const RIDE_LOOP: float = 2.4
const BRUSH_LOOP: float = 1.9
const CARRY_LOOP: float = 2.0

const _RIDE_BEATS: Array = [0.0, 0.6, 1.2, 1.8, 2.4]
const _BRUSH_BEATS: Array = [0.0, 0.475, 0.95, 1.425, 1.9]
const _CARRY_BEATS: Array = [0.0, 0.5, 1.0, 1.5, 2.0]
const _BODY_TRACKS: Array = [
	"Hips", "Spine",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot",
	"LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand",
]
# Carry supplies the held upper-body pose without stamping a new leg gait over
# either a resting stance or the assistant's walk.
const _CARRY_TRACKS: Array = [
	"Hips", "Spine", "LeftArm", "LeftForeArm", "LeftHand",
	"RightArm", "RightForeArm", "RightHand",
]


## Install the seated, gently bobbing reins pose in `player`'s default library.
## `fwd` and `up` are character axes in skeleton space; `unit` is metres per
## skeleton unit. Returns false when the supplied rig is incomplete.
static func install_ride(player: AnimationPlayer, skel: Skeleton3D, fwd: Vector3, up: Vector3, unit: float) -> bool:
	return _install(player, skel, fwd, up, unit, RIDE)


## Install the standing horse-brushing loop, including its chest-height stroke.
## Returns false when the supplied rig is incomplete.
static func install_brush(player: AnimationPlayer, skel: Skeleton3D, fwd: Vector3, up: Vector3, unit: float) -> bool:
	return _install(player, skel, fwd, up, unit, BRUSH)


## Install the hay-carrying upper-body pose and its small load bob. Leg tracks
## are deliberately omitted so the clip does not replace the rig's rest/walk
## leg animation. Returns false when the supplied rig is incomplete.
static func install_carry(player: AnimationPlayer, skel: Skeleton3D, fwd: Vector3, up: Vector3, unit: float) -> bool:
	return _install(player, skel, fwd, up, unit, CARRY)


## One-shot mounting action: reach, left leg step, right leg swing, seat.
## Root translation/heading belongs exclusively to the yard controller.
static func install_mount(player: AnimationPlayer, skel: Skeleton3D, fwd: Vector3, up: Vector3, unit: float) -> bool:
	if not player.has_animation(RIDE): return false
	var idle: String = ""
	for key in player.get_animation_list():
		if str(key).to_lower().begins_with("idle"): idle = str(key)
	if idle == "": return false
	player.play(idle)
	player.seek(0.0, true)
	player.advance(0.0)
	var rest: Dictionary = {}
	for b in skel.get_bone_count(): rest[b] = skel.get_bone_pose_rotation(b)
	var hips: int = _find(skel, "Hips")
	var start: Vector3 = skel.get_bone_pose_position(hips)
	var idx: Dictionary = {}
	for name in _BODY_TRACKS: idx[name] = _find(skel, name)
	var seated: Dictionary = _solve_ride(skel, idx, fwd, up, fwd.cross(up).normalized(), unit, 0.0)
	var anim := Animation.new()
	anim.length = 2.2
	var path: String = str(player.get_node(player.root_node).get_path_to(skel))
	for name in _BODY_TRACKS:
		var b: int = idx[name]
		var track: int = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track, NodePath("%s:%s" % [path, skel.get_bone_name(b)]))
		for frame in 67:
			var k: float = float(frame) / 66.0
			var mix: float = smoothstep(0.22, 0.90, k)
			if "Arm" in name or "Hand" in name: mix = smoothstep(0.10, 0.42, k)
			if str(name).begins_with("Left") and ("Leg" in name or "Foot" in name): mix = smoothstep(0.22, 0.55, k)
			if str(name).begins_with("Right") and ("Leg" in name or "Foot" in name): mix = smoothstep(0.48, 0.88, k)
			anim.rotation_track_insert_key(track, k * anim.length, (rest[b] as Quaternion).slerp(seated.rot[b], mix))
	var track: int = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(track, NodePath("%s:%s" % [path, skel.get_bone_name(hips)]))
	for frame in 67:
		var k: float = float(frame) / 66.0
		anim.position_track_insert_key(track, k * anim.length, start.lerp(seated.hips_pos, smoothstep(0.35, 0.95, k)))
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(player)
	if lib.has_animation(MOUNT): lib.remove_animation(MOUNT)
	lib.add_animation(MOUNT, anim)
	return true


static func _install(player: AnimationPlayer, skel: Skeleton3D, fwd: Vector3, up: Vector3, unit: float, clip: String) -> bool:
	if player == null or skel == null:
		return false
	if clip != RIDE and clip != BRUSH and clip != CARRY:
		return false
	var need: Array = [
		"Hips", "Spine", "Head", "RightArm", "RightForeArm", "RightHand",
		"LeftArm", "LeftForeArm", "LeftHand", "LeftUpLeg", "LeftLeg", "LeftFoot",
		"RightUpLeg", "RightLeg", "RightFoot",
	]
	var idx: Dictionary = {}
	for name_value in need:
		var bone_name: String = str(name_value)
		var bone: int = _find(skel, bone_name)
		if bone < 0:
			return false
		idx[bone_name] = bone
	if fwd.length_squared() < 1e-10 or up.length_squared() < 1e-10:
		return false
	var forward: Vector3 = fwd.normalized()
	var vertical: Vector3 = up - forward * up.dot(forward)
	if vertical.length_squared() < 1e-10:
		return false
	vertical = vertical.normalized()
	var right: Vector3 = forward.cross(vertical).normalized()
	var metres: float = maxf(0.0001, unit)
	var beats: Array = _RIDE_BEATS
	var clip_length: float = RIDE_LOOP
	if clip == BRUSH:
		beats = _BRUSH_BEATS
		clip_length = BRUSH_LOOP
	elif clip == CARRY:
		beats = _CARRY_BEATS
		clip_length = CARRY_LOOP
	var poses: Array = []
	for beat_value in beats:
		var beat: float = float(beat_value)
		var phase: float = 0.0 if is_equal_approx(beat, clip_length) else beat / clip_length * TAU
		if clip == RIDE:
			poses.append(_solve_ride(skel, idx, forward, vertical, right, metres, phase))
		elif clip == BRUSH:
			poses.append(_solve_brush(skel, idx, forward, vertical, right, metres, phase))
		else:
			poses.append(_solve_carry(skel, idx, forward, vertical, right, metres, phase))
	var anim: Animation = Animation.new()
	anim.length = clip_length
	anim.loop_mode = Animation.LOOP_LINEAR
	var root: Node = player.get_node_or_null(player.root_node)
	if root == null:
		return false
	var path: String = str(root.get_path_to(skel))
	var first_pose: Dictionary = poses[0]
	var first_rotations: Dictionary = first_pose["rot"]
	var bones: Array = first_rotations.keys()
	for bone_value in bones:
		var bone: int = int(bone_value)
		var track: int = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track, NodePath("%s:%s" % [path, skel.get_bone_name(bone)]))
		for k in beats.size():
			var pose: Dictionary = poses[k]
			var rotations: Dictionary = pose["rot"]
			var value: Quaternion = rotations[bone]
			anim.rotation_track_insert_key(track, float(beats[k]), value)
	var hips: int = idx["Hips"]
	var position_track: int = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(position_track, NodePath("%s:%s" % [path, skel.get_bone_name(hips)]))
	for k in beats.size():
		var pose: Dictionary = poses[k]
		var hips_value: Vector3 = pose["hips_pos"]
		anim.position_track_insert_key(position_track, float(beats[k]), hips_value)
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(player)   # never the model's shared library
	if lib.has_animation(clip):
		lib.remove_animation(clip)
	lib.add_animation(clip, anim)
	return true


static func _find(skel: Skeleton3D, n: String) -> int:
	var want: String = n.to_lower()
	# Rich retains the founder's UE skeleton; names are mapped, never rebound.
	var ue: Dictionary = {"Hips": "pelvis", "Spine": "spine_01", "Head": "head",
		"LeftArm": "upperarm_l", "LeftForeArm": "lowerarm_l", "LeftHand": "hand_l",
		"RightArm": "upperarm_r", "RightForeArm": "lowerarm_r", "RightHand": "hand_r",
		"LeftUpLeg": "thigh_l", "LeftLeg": "calf_l", "LeftFoot": "foot_l",
		"RightUpLeg": "thigh_r", "RightLeg": "calf_r", "RightFoot": "foot_r"}
	var dotted: Dictionary = {"LeftArm": "UpperArm.L", "LeftForeArm": "Forearm.L", "LeftHand": "Hand.L", "RightArm": "UpperArm.R", "RightForeArm": "Forearm.R", "RightHand": "Hand.R", "LeftUpLeg": "Thigh.L", "LeftLeg": "Shin.L", "LeftFoot": "Foot.L", "RightUpLeg": "Thigh.R", "RightLeg": "Shin.R", "RightFoot": "Foot.R"}
	for i in skel.get_bone_count():
		var have: String = skel.get_bone_name(i).to_lower()
		if have == str(dotted.get(n, "")).to_lower(): return i
		if have == want or have == str(ue.get(n, "")) or have.ends_with(":" + want) or have.ends_with("_" + want):
			return i
	return -1


static func _solve_ride(skel: Skeleton3D, idx: Dictionary, fwd: Vector3, up: Vector3, right: Vector3, unit: float, phase: float) -> Dictionary:
	var local_rot: Dictionary = _rest_rotations(skel)
	var hips: int = idx["Hips"]
	var spine: int = idx["Spine"]
	var sway: float = sin(phase)
	var hips_pos: Vector3 = skel.get_bone_rest(hips).origin
	# The ride controller puts the actor root 0.72 m above the horse root. A
	# seated hip height of 0.54 m consequently places the rider on the saddle.
	hips_pos -= up * (hips_pos.dot(up) - (0.54 + 0.012 * sway) / unit)
	hips_pos -= fwd * (0.025 / unit)
	var G: Callable = func(i: int) -> Transform3D: return _global(skel, i, local_rot, hips_pos, hips)
	_tilt(skel, spine, local_rot, G, right, 0.035 + 0.015 * sway)
	_rotate_global(skel, spine, local_rot, G, fwd, 0.016 * sway)
	for side_value in ["Left", "Right"]:
		var side: String = str(side_value)
		var side_sign: float = -1.0 if side == "Left" else 1.0
		# About 28 degrees out from forward, followed by an approximately
		# 82-degree knee bend and a nearly vertical stirrup shin.
		var thigh: Vector3 = (fwd * 0.88 + right * (side_sign * 0.46) - up * 0.12).normalized()
		var shin: Vector3 = (-up + fwd * 0.03 - right * (side_sign * 0.03)).normalized()
		var foot: Vector3 = (fwd * 0.92 - up * 0.38 - right * (side_sign * 0.05)).normalized()
		_aim(skel, idx[side + "UpLeg"], local_rot, G, thigh)
		_aim(skel, idx[side + "Leg"], local_rot, G, shin)
		_aim(skel, idx[side + "Foot"], local_rot, G, foot)
		var shoulder: Vector3 = (G.call(idx[side + "Arm"]) as Transform3D).origin
		var target: Vector3 = hips_pos + up * (0.20 / unit)
		target += fwd * ((0.36 + 0.008 * sway) / unit) + right * (side_sign * 0.14 / unit)
		var pole: Vector3 = shoulder + right * (side_sign * 0.30 / unit) - up * (0.32 / unit) - fwd * (0.10 / unit)
		var hand_dir: Vector3 = (fwd * 0.65 - up * 0.35 - right * (side_sign * 0.08)).normalized()
		_reach_arm(skel, idx, local_rot, G, side, target, pole, hand_dir)
	return _result(idx, local_rot, hips_pos, _BODY_TRACKS)


static func _solve_brush(skel: Skeleton3D, idx: Dictionary, fwd: Vector3, up: Vector3, right: Vector3, unit: float, phase: float) -> Dictionary:
	var local_rot: Dictionary = _rest_rotations(skel)
	var hips: int = idx["Hips"]
	var spine: int = idx["Spine"]
	var hips_pos: Vector3 = skel.get_bone_rest(hips).origin
	var G: Callable = func(i: int) -> Transform3D: return _global(skel, i, local_rot, hips_pos, hips)
	var stroke: float = 0.5 - 0.5 * cos(phase)
	_tilt(skel, spine, local_rot, G, right, 0.045 + 0.035 * stroke)
	_rotate_global(skel, spine, local_rot, G, up, -0.025 + 0.05 * stroke)
	# The free hand remains forward on the horse while the torso follows the
	# working arm by only a few centimetres.
	var left_shoulder: Vector3 = (G.call(idx["LeftArm"]) as Transform3D).origin
	var left_target: Vector3 = left_shoulder - up * (0.20 / unit)
	left_target += fwd * ((0.32 + 0.02 * stroke) / unit) + right * (0.07 / unit)
	var left_pole: Vector3 = left_shoulder - right * (0.34 / unit) - up * (0.28 / unit) - fwd * (0.10 / unit)
	_reach_arm(skel, idx, local_rot, G, "Left", left_target, left_pole, (fwd * 0.70 - up * 0.30).normalized())
	# Cosine easing gives a 0.45 m forward/back stroke with no snap at either
	# end. Both endpoints remain inside a normal human arm's reach envelope.
	var right_shoulder: Vector3 = (G.call(idx["RightArm"]) as Transform3D).origin
	var right_target: Vector3 = right_shoulder - up * (0.13 / unit) - fwd * (0.04 / unit) - right * (0.04 / unit)
	right_target += fwd * (0.45 * stroke / unit)
	var right_pole: Vector3 = right_shoulder + right * (0.34 / unit) - up * (0.26 / unit) - fwd * (0.16 / unit)
	_reach_arm(skel, idx, local_rot, G, "Right", right_target, right_pole, (fwd * 0.85 - up * 0.30).normalized())
	# Unposed leg rotations are explicitly keyed here to plant the standing
	# stance after the assistant finishes walking to the brushing spot.
	return _result(idx, local_rot, hips_pos, _BODY_TRACKS)


static func _solve_carry(skel: Skeleton3D, idx: Dictionary, fwd: Vector3, up: Vector3, right: Vector3, unit: float, phase: float,
		half_width: float = 0.175, lift: float = 0.15, reach: float = 0.36) -> Dictionary:
	var local_rot: Dictionary = _rest_rotations(skel)
	var hips: int = idx["Hips"]
	var spine: int = idx["Spine"]
	var bob: float = 0.006 * sin(phase)
	var hips_pos: Vector3 = skel.get_bone_rest(hips).origin + up * (bob / unit)
	var G: Callable = func(i: int) -> Transform3D: return _global(skel, i, local_rot, hips_pos, hips)
	_tilt(skel, spine, local_rot, G, right, 0.085 + 0.008 * sin(phase))
	for side_value in ["Left", "Right"]:
		var side: String = str(side_value)
		var side_sign: float = -1.0 if side == "Left" else 1.0
		var shoulder: Vector3 = (G.call(idx[side + "Arm"]) as Transform3D).origin
		# Wrists are exactly 0.35 m apart, at the carried bale's waist-height
		# centre. Their forward reach leaves the elbows gently bent.
		var target: Vector3 = hips_pos + up * (lift / unit) + fwd * (reach / unit)
		target += right * (side_sign * half_width / unit)
		var pole: Vector3 = shoulder + right * (side_sign * 0.26 / unit) - up * (0.24 / unit) - fwd * (0.12 / unit)
		var hand_dir: Vector3 = (fwd * 0.30 - up * 0.80 - right * (side_sign * 0.15)).normalized()
		_reach_arm(skel, idx, local_rot, G, side, target, pole, hand_dir)
	return _result(idx, local_rot, hips_pos, _CARRY_TRACKS)


static func _reach_arm(skel: Skeleton3D, idx: Dictionary, local_rot: Dictionary, G: Callable, side: String, target: Vector3, pole: Vector3, hand_dir: Vector3) -> void:
	var arm: int = idx[side + "Arm"]
	var forearm: int = idx[side + "ForeArm"]
	var hand: int = idx[side + "Hand"]
	var shoulder: Vector3 = (G.call(arm) as Transform3D).origin
	var upper: float = skel.get_bone_rest(forearm).origin.length()
	var lower: float = skel.get_bone_rest(hand).origin.length()
	if upper < 1e-6 or lower < 1e-6:
		return
	var elbow: Vector3 = _two_bone(shoulder, target, upper, lower, pole)
	_aim(skel, arm, local_rot, G, (elbow - shoulder).normalized())
	_aim(skel, forearm, local_rot, G, (target - elbow).normalized())
	_aim(skel, hand, local_rot, G, hand_dir)


static func _result(idx: Dictionary, local_rot: Dictionary, hips_pos: Vector3, tracks: Array) -> Dictionary:
	var rot: Dictionary = {}
	for name_value in tracks:
		var bone_name: String = str(name_value)
		var bone: int = idx[bone_name]
		rot[bone] = local_rot[bone]
	return {"rot": rot, "hips_pos": hips_pos}


static func _rest_rotations(skel: Skeleton3D) -> Dictionary:
	var local_rot: Dictionary = {}
	for i in skel.get_bone_count():
		local_rot[i] = skel.get_bone_rest(i).basis.get_rotation_quaternion()
	return local_rot


## Evaluate skeleton-space forward kinematics for the trial pose.
static func _global(skel: Skeleton3D, i: int, local_rot: Dictionary, hips_pos: Vector3, hips: int) -> Transform3D:
	var chain: Array = []
	var bone: int = i
	while bone >= 0:
		chain.push_front(bone)
		bone = skel.get_bone_parent(bone)
	var transform: Transform3D = Transform3D()
	for c in chain:
		var origin: Vector3 = hips_pos if c == hips else skel.get_bone_rest(c).origin
		transform = transform * Transform3D(Basis(local_rot[c] as Quaternion), origin)
	return transform


## Shortest-arc aim of a bone's rest child direction onto `dir`.
static func _aim(skel: Skeleton3D, i: int, local_rot: Dictionary, G: Callable, dir: Vector3) -> void:
	var child_dir: Vector3 = _child_offset(skel, i)
	if child_dir.length() < 1e-6 or dir.length() < 1e-6:
		return
	var wanted: Vector3 = dir.normalized()
	var global_transform: Transform3D = G.call(i)
	var now: Vector3 = (global_transform.basis * child_dir).normalized()
	var q: Quaternion = Quaternion(now, wanted) if now.dot(wanted) > -0.999 else Quaternion(global_transform.basis.x.normalized(), PI)
	var new_global: Basis = Basis(q) * global_transform.basis
	var parent: int = skel.get_bone_parent(i)
	var parent_global: Basis = (G.call(parent) as Transform3D).basis if parent >= 0 else Basis()
	local_rot[i] = (parent_global.inverse() * new_global).orthonormalized().get_rotation_quaternion()


## Lean a bone forward about the character's right axis.
static func _tilt(skel: Skeleton3D, i: int, local_rot: Dictionary, G: Callable, right: Vector3, angle: float) -> void:
	_rotate_global(skel, i, local_rot, G, right, -angle)


static func _rotate_global(skel: Skeleton3D, i: int, local_rot: Dictionary, G: Callable, axis: Vector3, angle: float) -> void:
	var global_transform: Transform3D = G.call(i)
	var new_global: Basis = Basis(axis.normalized(), angle) * global_transform.basis
	var parent: int = skel.get_bone_parent(i)
	var parent_global: Basis = (G.call(parent) as Transform3D).basis if parent >= 0 else Basis()
	local_rot[i] = (parent_global.inverse() * new_global).orthonormalized().get_rotation_quaternion()


static func _child_offset(skel: Skeleton3D, i: int) -> Vector3:
	var longest := Vector3.ZERO
	for child in skel.get_bone_children(i):
		var offset: Vector3 = skel.get_bone_rest(child).origin
		if offset.length_squared() > longest.length_squared(): longest = offset
	# Blender leaf hands retain their bone-local +Y axis even without finger joints.
	if longest.is_zero_approx() and "hand" in skel.get_bone_name(i).to_lower(): return Vector3.UP
	return longest.normalized()


## Elbow position for an upper/lower arm chain reaching from `s` to `t`.
static func _two_bone(s: Vector3, t: Vector3, a: float, b: float, pole: Vector3) -> Vector3:
	var to_target: Vector3 = t - s
	var distance: float = clampf(to_target.length(), 0.001, (a + b) * 0.999)
	var direction: Vector3 = to_target.normalized()
	var cos_a: float = clampf((a * a + distance * distance - b * b) / (2.0 * a * distance), -1.0, 1.0)
	var perpendicular: Vector3 = (pole - s) - direction * (pole - s).dot(direction)
	perpendicular = perpendicular.normalized() if perpendicular.length() > 1e-5 else Vector3.UP
	return s + direction * a * cos_a + perpendicular * a * sqrt(maxf(0.0, 1.0 - cos_a * cos_a))


## Carrying a two-handled load WITH THE LEGS STILL WALKING (the heist's strongbox and chest): each clip in `gaits` the rig has (its Walk,
## Run, Idle) is copied to "Carry<clip>" with its spine and arm rotation tracks replaced by the carry solve for a load whose handles are
## `half_width` m either side of the body's centre, `lift` m above the hips and `reach` m in front of them. Its legs, hips bob and head keep
## the gait's own motion, so the man walks or runs with the load at his belly instead of arms floating over a swinging torso. Returns the
## names installed.
static func install_carry_load(player: AnimationPlayer, skel: Skeleton3D, fwd: Vector3, up: Vector3, unit: float, gaits: Array,
		half_width: float, lift: float = 0.15, reach: float = 0.36) -> PackedStringArray:
	var made := PackedStringArray()
	var idx: Dictionary = _indices(skel)
	if player == null or idx.is_empty():
		return made
	var axes: Array = _axes(fwd, up)
	if axes.is_empty():
		return made
	var metres: float = maxf(0.0001, unit)
	var held: Dictionary = _solve_carry(skel, idx, axes[0], axes[1], axes[2], metres, 0.0, half_width, lift, reach)
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(player)
	for gait_value in gaits:
		var gait: String = str(gait_value)
		if not player.has_animation(gait):
			continue
		var anim: Animation = player.get_animation(gait).duplicate(true)
		var prefix: String = ""
		for t in range(anim.get_track_count() - 1, -1, -1):
			var path := NodePath(anim.track_get_path(t))
			var bone: int = skel.find_bone(path.get_concatenated_subnames())
			if bone < 0:
				continue
			prefix = str(path.get_concatenated_names())
			for name_value in _LOAD_BONES:
				if int(idx[str(name_value)]) == bone and anim.track_get_type(t) == Animation.TYPE_ROTATION_3D:
					anim.remove_track(t)
		if prefix == "":
			continue
		for name_value in _LOAD_BONES:
			var bone: int = idx[str(name_value)]
			var track: int = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(track, NodePath("%s:%s" % [prefix, skel.get_bone_name(bone)]))
			anim.rotation_track_insert_key(track, 0.0, held.rot[bone])
			anim.rotation_track_insert_key(track, anim.length, held.rot[bone])
		var clip: String = CARRY_PREFIX + gait
		if lib.has_animation(clip):
			lib.remove_animation(clip)
		lib.add_animation(clip, anim)
		made.append(clip)
	return made


## The seated passenger (`reins` false) or driver (`reins` true) on a bench whose boards are `drop` m under his hips: the thighs go forward,
## knees together, the shins come down so the feet stand on the boards `foot_reach` m ahead of the hips (less on a cramped rear bench), and
## the hands rest in the lap `half_width` m apart, `lift` m above the hips (on the loot he holds) - or forward on the reins. A slow 2.4 s
## sway, the road under the wheels. Hips stay at their rest height in the skeleton, so the caller seats the root `rest hips` under the
## cushion (read it back with hips_height).
static func install_bench(player: AnimationPlayer, skel: Skeleton3D, fwd: Vector3, up: Vector3, unit: float, drop: float, foot_reach: float,
		reins: bool, half_width: float = 0.14, lift: float = 0.1, clip_name: String = "") -> bool:
	var idx: Dictionary = _indices(skel)
	var axes: Array = _axes(fwd, up)
	if player == null or idx.is_empty() or axes.is_empty():
		return false
	var poses: Array = []
	for beat_value in _RIDE_BEATS:
		var phase: float = float(beat_value) / RIDE_LOOP * TAU
		poses.append(_solve_bench(skel, idx, axes[0], axes[1], axes[2], maxf(0.0001, unit), phase, drop, foot_reach, reins, half_width, lift))
	return _key(player, skel, poses, _RIDE_BEATS, RIDE_LOOP, clip_name if clip_name != "" else (DRIVE if reins else BENCH), true)


## The one-shot step up onto a vehicle from the walk-in side: right hand up onto the rail and left foot onto the step (0 - 0.45), the
## weight comes up (the caller lifts the root), the right leg follows over the side and he turns and sits into the bench pose (0.45 - 1).
## Needs install_bench (or the driver's box) installed first; `seat_clip` names it.
static func install_board(player: AnimationPlayer, skel: Skeleton3D, fwd: Vector3, up: Vector3, unit: float, seat_clip: String) -> bool:
	var idx: Dictionary = _indices(skel)
	var axes: Array = _axes(fwd, up)
	if player == null or idx.is_empty() or axes.is_empty() or not player.has_animation(seat_clip):
		return false
	var f: Vector3 = axes[0]
	var u: Vector3 = axes[1]
	var r: Vector3 = axes[2]
	var m: float = maxf(0.0001, unit)
	var seat: Animation = player.get_animation(seat_clip)
	var rest: Dictionary = _rest_rotations(skel)
	var hips: int = idx["Hips"]
	var hips_rest: Vector3 = skel.get_bone_rest(hips).origin
	# the step: left thigh up and forward onto a step 0.35 m high, the right hand up on the rail at shoulder height, a lean into it
	var local_rot: Dictionary = rest.duplicate()
	var G: Callable = func(i: int) -> Transform3D: return _global(skel, i, local_rot, hips_rest, hips)
	_tilt(skel, idx["Spine"], local_rot, G, r, 0.16)
	var hip_l: Vector3 = (G.call(idx["LeftUpLeg"]) as Transform3D).origin
	var thigh: float = skel.get_bone_rest(idx["LeftLeg"]).origin.length()
	var shin: float = skel.get_bone_rest(idx["LeftFoot"]).origin.length()
	var step: Vector3 = hip_l - u * ((hip_l.dot(u) - 0.35 / m)) + f * (0.28 / m)
	var knee: Vector3 = _two_bone(hip_l, step, thigh, shin, hip_l + f * (1.0 / m) + u * (0.4 / m))
	_aim(skel, idx["LeftUpLeg"], local_rot, G, (knee - hip_l).normalized())
	_aim(skel, idx["LeftLeg"], local_rot, G, (step - knee).normalized())
	_aim(skel, idx["LeftFoot"], local_rot, G, (f * 0.95 - u * 0.3).normalized())
	var sh_r: Vector3 = (G.call(idx["RightArm"]) as Transform3D).origin
	_reach_arm(skel, idx, local_rot, G, "Right", sh_r + u * (0.12 / m) + f * (0.42 / m) - r * (0.08 / m),
		sh_r + r * (0.3 / m) - u * (0.2 / m), (f * 0.8 + u * 0.2).normalized())
	var sh_l: Vector3 = (G.call(idx["LeftArm"]) as Transform3D).origin
	_reach_arm(skel, idx, local_rot, G, "Left", sh_l - u * (0.25 / m) + f * (0.30 / m) + r * (0.05 / m),
		sh_l - r * (0.3 / m) - u * (0.3 / m), (f * 0.6 - u * 0.4).normalized())
	var step_pose: Dictionary = _result_chain(skel, idx, local_rot, hips_rest)
	var anim := Animation.new()
	anim.length = BOARD_LENGTH
	var root: Node = player.get_node_or_null(player.root_node)
	if root == null:
		return false
	var path: String = str(root.get_path_to(skel))
	var frames: int = 40
	for bone_value in (step_pose.rot as Dictionary).keys():
		var b: int = int(bone_value)
		var seated: Quaternion = rest[b]
		for t in seat.get_track_count():
			if seat.track_get_type(t) == Animation.TYPE_ROTATION_3D and NodePath(seat.track_get_path(t)).get_concatenated_subnames() == skel.get_bone_name(b):
				seated = seat.rotation_track_interpolate(t, 0.0)
		var stepped: Quaternion = step_pose.rot[b]
		var track: int = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track, NodePath("%s:%s" % [path, skel.get_bone_name(b)]))
		for frame in frames + 1:
			var k: float = float(frame) / float(frames)
			var q: Quaternion = (rest[b] as Quaternion).slerp(stepped, smoothstep(0.0, 0.42, k))
			q = q.slerp(seated, smoothstep(0.45, 0.95, k))
			anim.rotation_track_insert_key(track, k * anim.length, q)
	var pos_track: int = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(pos_track, NodePath("%s:%s" % [path, skel.get_bone_name(hips)]))
	anim.position_track_insert_key(pos_track, 0.0, hips_rest)
	anim.position_track_insert_key(pos_track, anim.length, hips_rest)
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(player)
	if lib.has_animation(BOARD):
		lib.remove_animation(BOARD)
	lib.add_animation(BOARD, anim)
	return true


static func _solve_bench(skel: Skeleton3D, idx: Dictionary, fwd: Vector3, up: Vector3, right: Vector3, unit: float, phase: float,
		drop: float, foot_reach: float, reins: bool, half_width: float, lift: float) -> Dictionary:
	var local_rot: Dictionary = _rest_rotations(skel)
	var hips: int = idx["Hips"]
	var sway: float = sin(phase)
	var hips_pos: Vector3 = skel.get_bone_rest(hips).origin + up * (0.006 * sway / unit)
	var G: Callable = func(i: int) -> Transform3D: return _global(skel, i, local_rot, hips_pos, hips)
	_tilt(skel, idx["Spine"], local_rot, G, right, (0.12 if reins else 0.05) + 0.012 * sway)
	_rotate_global(skel, idx["Spine"], local_rot, G, fwd, 0.012 * sway)
	for side_value in ["Left", "Right"]:
		var side: String = str(side_value)
		var side_sign: float = -1.0 if side == "Left" else 1.0
		var hip: Vector3 = (G.call(idx[side + "UpLeg"]) as Transform3D).origin
		var thigh: float = skel.get_bone_rest(idx[side + "Leg"]).origin.length()
		var shin: float = skel.get_bone_rest(idx[side + "Foot"]).origin.length()
		# the ankle on the boards (the foot's own height ~6 cm above them), knees together: the feet a hand apart under the knees
		var ankle_drop: float = maxf(0.05, drop - 0.06) / unit
		var ahead: float = foot_reach / unit
		var reach_max: float = (thigh + shin) * 0.97
		# `drop` is measured from the hips bone, not this hip joint (which sits a little under it)
		var want: Vector3 = hip - up * (ankle_drop + (hip - hips_pos).dot(up)) + fwd * ahead
		want += right * ((side_sign * 0.11 / unit) - (hip - hips_pos).dot(right))
		if want.distance_to(hip) > reach_max:
			want = hip + (want - hip).normalized() * reach_max
		var knee: Vector3 = _two_bone(hip, want, thigh, shin, hip + fwd * (1.0 / unit) + up * (0.6 / unit) - right * (side_sign * 0.12 / unit))
		_aim(skel, idx[side + "UpLeg"], local_rot, G, (knee - hip).normalized())
		_aim(skel, idx[side + "Leg"], local_rot, G, (want - knee).normalized())
		_aim(skel, idx[side + "Foot"], local_rot, G, (fwd * 0.93 - up * 0.36).normalized())
		var shoulder: Vector3 = (G.call(idx[side + "Arm"]) as Transform3D).origin
		var target: Vector3
		var hand_dir: Vector3
		if reins:
			target = hips_pos + up * (0.30 / unit) + fwd * ((0.44 + 0.01 * sway) / unit) + right * (side_sign * 0.12 / unit)
			hand_dir = (fwd * 0.8 - up * 0.2).normalized()
		else:
			target = hips_pos + up * (lift / unit) + fwd * (0.30 / unit) + right * (side_sign * half_width / unit)
			hand_dir = (fwd * 0.55 - up * 0.6 - right * (side_sign * 0.2)).normalized()
		var pole: Vector3 = shoulder + right * (side_sign * 0.30 / unit) - up * (0.30 / unit) - fwd * (0.12 / unit)
		_reach_arm(skel, idx, local_rot, G, side, target, pole, hand_dir)
	return _result_chain(skel, idx, local_rot, hips_pos)


## Every bone from the hips out to both hands, both feet and the head, keyed: a seated clip that left the upper spine, the shoulders or the
## neck unkeyed would let them keep the last clip's pose, and the solved hands would land wherever that chest pointed (measured on the
## heist's surrey: hands 9-17 cm off to one side before this).
static func _result_chain(skel: Skeleton3D, idx: Dictionary, local_rot: Dictionary, hips_pos: Vector3) -> Dictionary:
	var rot: Dictionary = {}
	for end_name in ["LeftHand", "RightHand", "LeftFoot", "RightFoot", "Head"]:
		var b: int = idx[end_name]
		while b >= 0:
			rot[b] = local_rot[b]
			if b == int(idx["Hips"]):
				break
			b = skel.get_bone_parent(b)
	return {"rot": rot, "hips_pos": hips_pos}


## The rig's rest hips height above its feet in metres along `up` (where a seated root goes: the seat height minus this).
static func hips_height(skel: Skeleton3D, up: Vector3, unit: float) -> float:
	var idx: Dictionary = _indices(skel)
	if idx.is_empty():
		return -1.0
	var hips: Vector3 = skel.get_bone_global_rest(idx["Hips"]).origin
	var foot: Vector3 = skel.get_bone_global_rest(idx["LeftFoot"]).origin
	return (hips - foot).dot(up.normalized()) * unit + 0.07


static func _indices(skel: Skeleton3D) -> Dictionary:
	if skel == null:
		return {}
	var idx: Dictionary = {}
	for name_value in _BODY_TRACKS + ["Head"]:
		var bone: int = _find(skel, str(name_value))
		if bone < 0:
			return {}
		idx[str(name_value)] = bone
	return idx


## [forward, up, right] made orthonormal from a rig's character axes, or [] when they are degenerate.
static func _axes(fwd: Vector3, up: Vector3) -> Array:
	if fwd.length_squared() < 1e-10 or up.length_squared() < 1e-10:
		return []
	var forward: Vector3 = fwd.normalized()
	var vertical: Vector3 = up - forward * up.dot(forward)
	if vertical.length_squared() < 1e-10:
		return []
	vertical = vertical.normalized()
	return [forward, vertical, forward.cross(vertical).normalized()]


## Key solved poses (rotations + the hips' position) at `beats` into `clip` in the player's own library.
static func _key(player: AnimationPlayer, skel: Skeleton3D, poses: Array, beats: Array, length: float, clip: String, loop: bool) -> bool:
	var root: Node = player.get_node_or_null(player.root_node)
	if root == null or poses.is_empty():
		return false
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var path: String = str(root.get_path_to(skel))
	var first: Dictionary = (poses[0] as Dictionary)["rot"]
	for bone_value in first.keys():
		var bone: int = int(bone_value)
		var track: int = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(track, NodePath("%s:%s" % [path, skel.get_bone_name(bone)]))
		for k in beats.size():
			anim.rotation_track_insert_key(track, float(beats[k]), ((poses[k] as Dictionary)["rot"] as Dictionary)[bone])
	var hips: int = _find(skel, "Hips")
	var pos_track: int = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(pos_track, NodePath("%s:%s" % [path, skel.get_bone_name(hips)]))
	for k in beats.size():
		anim.position_track_insert_key(pos_track, float(beats[k]), (poses[k] as Dictionary)["hips_pos"])
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(player)
	if lib.has_animation(clip):
		lib.remove_animation(clip)
	lib.add_animation(clip, anim)
	return true
