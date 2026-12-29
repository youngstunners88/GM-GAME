extends RefCounted
## Clips for a rigged pistol man, solved on his own skeleton: run, run while aiming, stand and aim, and aim from the saddle.
## The legs are two-bone solves to a foot path, so a planted boot travels back exactly as fast as he runs forward.
## Preloaded by its users (no class_name).
const RUN := "GunmanRun"
const RUN_AIM := "GunmanRunAim"
const AIM := "GunmanAim"
const RIDE_AIM := "GunmanRideAim"
const AIM_UP := "GunmanAimUp%d"             # degrees, in AIM_UP_STEP steps
const AIM_UP_STEP := 8
const AIM_UP_MAX := 48
const RUN_SPEED := 4.6                       # m/s the run covers at speed_scale 1
const RUN_AIM_SPEED := 2.6
const RUN_CYCLE := 0.64
const RUN_AIM_CYCLE := 0.78
const KEYS := 12
const POSE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const TRACKS: Array = ["Hips", "Spine", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "RightUpLeg", "RightLeg", "RightFoot"]


## Installs every clip on `folk`. {} when his rig is incomplete, else {"skel", "relative", "hand"} for holding a gun.
## `uphill` adds the raised aims (`aim_clip`). The solved clips are shared by every man with the same body.
static var _solved: Dictionary = {}

## `most` clips at most are solved in one call; out["more"] says to call again (a background build pauses between the calls).
static func install(folk: Ep2TownFolk, uphill: bool = false, most: int = 99) -> Dictionary:
	if folk == null or folk.model == null or not folk.has_clips():
		return {}
	var skel: Skeleton3D = null
	for node in folk.model.find_children("*", "Skeleton3D", true, false):
		skel = node
		break
	if skel == null:
		return {}
	var idx: Dictionary = {}
	for name in TRACKS:
		var bone: int = POSE._find(skel, str(name))
		if bone < 0:
			return {}
		idx[name] = bone
	var relative: Transform3D = relative_to(skel, folk.model)
	var inverse: Basis = relative.basis.inverse()
	var fwd: Vector3 = (inverse * Vector3.BACK).normalized()
	var up: Vector3 = (inverse * Vector3.UP).normalized()
	up = (up - fwd * up.dot(fwd)).normalized()
	var right: Vector3 = fwd.cross(up).normalized()
	var unit: float = maxf(0.0001, folk.model.scale.y * relative.basis.get_scale().y)
	var player: AnimationPlayer = folk.anim_player()
	var out: Dictionary = {"skel": skel, "relative": relative, "hand": idx["RightHand"]}
	var key: String = "%s|%s" % [folk.model.scene_file_path, player.get_node(player.root_node).get_path_to(skel)]
	var have: Dictionary = _solved.get(key, {})
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(player)
	for clip in have:
		if not lib.has_animation(clip):
			lib.add_animation(clip, have[clip])
	if uphill and not lib.has_animation(AIM_UP % AIM_UP_STEP):
		for deg in range(AIM_UP_STEP, AIM_UP_MAX + 1, AIM_UP_STEP):
			_add(player, skel, idx, fwd, up, right, unit, AIM_UP % deg, 1.6, 0.0, true, deg_to_rad(float(deg)))
			have[AIM_UP % deg] = lib.get_animation(AIM_UP % deg)
	for row in [[RUN, RUN_CYCLE, RUN_SPEED, false], [RUN_AIM, RUN_AIM_CYCLE, RUN_AIM_SPEED, true], [AIM, 1.6, 0.0, true], [RIDE_AIM]]:
		var clip: String = row[0]
		if lib.has_animation(clip):
			continue
		if most <= 0:
			out["more"] = true
			break
		most -= 1
		if clip == RIDE_AIM:
			var seat: Array = []
			var beats: Array = [0.0, 0.8, 1.6]
			for b in beats:
				seat.append(_ride_aim(skel, idx, fwd, up, right, unit, TAU * float(b) / 1.6))
			POSE._key(player, skel, seat, beats, 1.6, RIDE_AIM, true)
		else:
			_add(player, skel, idx, fwd, up, right, unit, clip, row[1], row[2], row[3])
		have[clip] = lib.get_animation(clip)
	_solved[key] = have
	return out


## The standing aim nearest to `pitch` (radians above level).
static func aim_clip(pitch: float) -> String:
	var deg: int = clampi(roundi(rad_to_deg(pitch) / float(AIM_UP_STEP)) * AIM_UP_STEP, 0, AIM_UP_MAX)
	return AIM if deg == 0 else AIM_UP % deg


## Puts `gun` (its own +z the barrel, origin the grip) in his right hand, square to his aim. The gun then follows the hand.
static func hold_gun(folk: Ep2TownFolk, rig: Dictionary, gun: Node3D) -> void:
	var skel: Skeleton3D = rig["skel"]
	var player: AnimationPlayer = folk.anim_player()
	var was: String = str(player.current_animation)
	player.play(AIM)
	player.seek(0.0, true)
	player.advance(0.0)
	var to_folk: Transform3D = folk.model.transform * (rig["relative"] as Transform3D)
	var hand: Transform3D = to_folk * skel.get_bone_global_pose(int(rig["hand"]))
	var hold := BoneAttachment3D.new()
	hold.name = "GunHand"
	skel.add_child(hold)
	hold.bone_name = skel.get_bone_name(int(rig["hand"]))
	var palm: Vector3 = hand.origin + Vector3(0.0, 0.0, 0.075)
	gun.transform = hand.affine_inverse() * Transform3D(Basis.IDENTITY, palm)
	hold.add_child(gun)
	if was != "" and player.has_animation(was):
		player.play(was)


static func relative_to(node: Node3D, top: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var c: Node = node
	while c != null and c != top:
		if c is Node3D:
			t = (c as Node3D).transform * t
		c = c.get_parent()
	return t


static func _add(player: AnimationPlayer, skel: Skeleton3D, idx: Dictionary, fwd: Vector3, up: Vector3, right: Vector3, unit: float,
		clip: String, cycle: float, speed: float, aim: bool, pitch: float = 0.0) -> void:
	var poses: Array = []
	var beats: Array = []
	for k in KEYS + 1:
		beats.append(cycle * float(k) / float(KEYS))
		poses.append(_stride(skel, idx, fwd, up, right, unit, float(k % KEYS) / float(KEYS), cycle, speed, aim, pitch))
	POSE._key(player, skel, poses, beats, cycle, clip, true)


## Where a boot is at `p` of its own cycle: (metres ahead of the hips, metres off the ground, toe pitch down in radians).
static func _foot(p: float, reach: float, stance: float, running: bool) -> Vector3:
	if not running:
		return Vector3.ZERO
	if p < stance:
		var k: float = p / stance
		return Vector3(lerpf(reach, -reach, k), 0.0, 0.0 if k < 0.6 else (k - 0.6) * 1.6)
	var s: float = (p - stance) / (1.0 - stance)
	var ease: float = s * s * (3.0 - 2.0 * s)
	return Vector3(lerpf(-reach, reach, ease), 0.34 * sin(PI * pow(s, 0.72)), 0.75 * (1.0 - s) * (1.0 - s))


static func _stride(skel: Skeleton3D, idx: Dictionary, fwd: Vector3, up: Vector3, right: Vector3, unit: float, u: float,
		cycle: float, speed: float, aim: bool, pitch: float = 0.0) -> Dictionary:
	var rot: Dictionary = POSE._rest_rotations(skel)
	var hips: int = idx["Hips"]
	var running: bool = speed > 0.0
	var stance: float = 0.36 if speed > 4.0 else 0.46
	var reach: float = speed * cycle * stance * 0.5          # half the ground a planted boot covers
	var rest_hips: Vector3 = skel.get_bone_rest(hips).origin
	var G0: Callable = func(i: int) -> Transform3D: return POSE._global(skel, i, rot, rest_hips, hips)
	var ankle_up: float = (G0.call(idx["LeftFoot"]) as Transform3D).origin.dot(up)
	var stand: float = rest_hips.dot(up) - ankle_up
	var drop: float = (0.075 if running else 0.045) * stand
	var bob: float = 0.032 * cos(TAU * 2.0 * u) if running else 0.004 * cos(TAU * u)
	var hips_pos: Vector3 = rest_hips - up * (drop - bob / unit)
	var G: Callable = func(i: int) -> Transform3D: return POSE._global(skel, i, rot, hips_pos, hips)
	var swing: float = sin(TAU * u)
	POSE._tilt(skel, idx["Spine"], rot, G, right, (0.20 if speed > 4.0 else 0.10) if running else 0.03 - pitch * 0.38)
	POSE._rotate_global(skel, idx["Spine"], rot, G, up, (0.05 if aim else 0.16) * swing if running else 0.0)
	if pitch > 0.0:
		POSE._tilt(skel, idx["Head"], rot, G, right, -pitch * 0.5)
	for side in ["Left", "Right"]:
		var sgn: float = -1.0 if side == "Left" else 1.0
		var phase: float = fposmod(u + (0.0 if side == "Left" else 0.5), 1.0)
		var foot: Vector3 = _foot(phase, reach, stance, running)
		if not running:
			foot.x = 0.16 if side == "Left" else -0.16
		var hip: Vector3 = (G.call(idx[side + "UpLeg"]) as Transform3D).origin
		var spread: float = 0.05 if running else 0.10
		var target: Vector3 = hip + right * (sgn * spread / unit) + fwd * (foot.x / unit)
		target += up * (ankle_up + foot.y / unit - target.dot(up))
		var thigh: float = skel.get_bone_rest(idx[side + "Leg"]).origin.length()
		var shin: float = skel.get_bone_rest(idx[side + "Foot"]).origin.length()
		var knee: Vector3 = POSE._two_bone(hip, target, thigh, shin, hip + fwd * (1.0 / unit) + right * (sgn * 0.08 / unit) - up * (0.3 / unit))
		POSE._aim(skel, idx[side + "UpLeg"], rot, G, (knee - hip).normalized())
		POSE._aim(skel, idx[side + "Leg"], rot, G, (target - knee).normalized())
		var toe: Vector3 = (fwd * cos(foot.z) - up * (sin(foot.z) + 0.28)).normalized()
		POSE._aim(skel, idx[side + "Foot"], rot, G, toe)
		var shoulder: Vector3 = (G.call(idx[side + "Arm"]) as Transform3D).origin
		if aim and side == "Right":
			_point(skel, idx, rot, G, shoulder, fwd * cos(pitch) + up * sin(pitch), up * cos(pitch) - fwd * sin(pitch), right, unit)
			continue
		var pump: float = (swing if side == "Left" else -swing) if running else 0.0
		var hand: Vector3 = shoulder - up * ((0.36 - 0.07 * absf(pump)) / unit) + fwd * ((0.16 - 0.26 * pump) / unit) + right * (sgn * 0.05 / unit)
		var pole: Vector3 = shoulder - fwd * (0.5 / unit) - up * (0.35 / unit) + right * (sgn * 0.22 / unit)
		POSE._reach_arm(skel, idx, rot, G, side, hand, pole, (fwd * 0.9 - up * 0.2).normalized())
	return POSE._result(idx, rot, hips_pos, TRACKS)


## The right arm out along his aim, elbow just short of straight.
static func _point(skel: Skeleton3D, idx: Dictionary, rot: Dictionary, G: Callable, shoulder: Vector3, fwd: Vector3, up: Vector3,
		right: Vector3, unit: float) -> void:
	var arm: float = skel.get_bone_rest(idx["RightForeArm"]).origin.length() + skel.get_bone_rest(idx["RightHand"]).origin.length()
	var hand: Vector3 = shoulder + (fwd * 0.985 - right * 0.13 + up * 0.03).normalized() * arm * 0.955
	var pole: Vector3 = shoulder - up * (0.5 / unit) + right * (0.25 / unit)
	POSE._reach_arm(skel, idx, rot, G, "Right", hand, pole, fwd)


static func _ride_aim(skel: Skeleton3D, idx: Dictionary, fwd: Vector3, up: Vector3, right: Vector3, unit: float, phase: float) -> Dictionary:
	var seated: Dictionary = POSE._solve_ride(skel, idx, fwd, up, right, unit, phase)
	var rot: Dictionary = POSE._rest_rotations(skel)
	for bone in seated["rot"]:
		rot[bone] = seated["rot"][bone]
	var hips_pos: Vector3 = seated["hips_pos"]
	var G: Callable = func(i: int) -> Transform3D: return POSE._global(skel, i, rot, hips_pos, idx["Hips"])
	_point(skel, idx, rot, G, (G.call(idx["RightArm"]) as Transform3D).origin, fwd, up, right, unit)
	return POSE._result(idx, rot, hips_pos, TRACKS)
