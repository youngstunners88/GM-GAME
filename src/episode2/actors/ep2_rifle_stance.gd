extends RefCounted
## Clips for a rigged man with a long gun in both hands: standing, down on one knee and flat on his belly, each aimed at any pitch up to
## PITCH_MAX in PITCH_STEP steps; the ducked kneel he reloads in; the slump a man shot on his belly lies in. Kneeling pistol aims for the
## same rig. Solved on his own skeleton; every man with the same body shares the clips. Preloaded by its users (no class_name).
const POSE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const GUNMAN := preload("res://src/episode2/actors/ep2_gunman_pose.gd")
const STANCES: Array = ["Stand", "Kneel", "Prone"]
const DUCK := "RifleDuck"
const SLUMP := "RifleSlump"
const PISTOL_KNEEL := "PistolKneel%d"
const PISTOL_STAND := "PistolStand%d"
const PISTOL_DUCK := "PistolDuck"
const PITCH_STEP := 10
const PITCH_MAX := 40
const BREATH_S := 2.4
const GRIP_BACK := 0.30                       # metres from the butt plate to the wrist on the grip
const FORE_GRIP := 0.60                       # ...and to the hand under the barrel
const UNDER_BORE := 0.075                     # the hands' line under the bore
## The box a bullet has to find him in, by stance: [back end, front end (metres along his facing), low, high, radius].
const BODY: Dictionary = {"Stand": [0.0, 0.0, 0.3, 1.6, 0.5], "Kneel": [-0.1, 0.1, 0.3, 1.0, 0.45], "Prone": [-0.85, 0.65, 0.2, 0.34, 0.32]}

static var _solved: Dictionary = {}


## `rig` is what GUNMAN.install returned for this man. Adds every clip here to him; false when his skeleton cannot take them.
static func install(folk: Ep2TownFolk, rig: Dictionary) -> bool:
	if rig.is_empty() or folk.anim_player() == null:
		return false
	var skel: Skeleton3D = rig["skel"]
	var player: AnimationPlayer = folk.anim_player()
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(player)
	var key: String = "%s|%s" % [folk.model.scene_file_path, player.get_node(player.root_node).get_path_to(skel)]
	if not _solved.has(key):
		_solved[key] = _solve_all(folk, rig, player, lib)
	var clips: Dictionary = _solved[key]
	for clip in clips:
		if not lib.has_animation(clip):
			lib.add_animation(clip, clips[clip])
		if not String(clip).to_lower() in folk.floor_true_clips:
			folk.floor_true_clips.append(String(clip).to_lower())
	return true


static func clip_for(stance: String, pitch: float) -> String:
	return "Rifle%s%d" % [stance, _step(pitch)]


static func pistol_aim(stance: String, pitch: float) -> String:
	return (PISTOL_KNEEL if stance == "Kneel" else PISTOL_STAND) % _step(pitch)


static func _step(pitch: float) -> int:
	return clampi(roundi(rad_to_deg(pitch) / float(PITCH_STEP)) * PITCH_STEP, 0, PITCH_MAX)


## `gun` has its own +z along the barrel. Its origin goes `palm` metres past the right wrist (0 for a long gun from
## Ep2HammerLoadout.long_gun_in_hand, PISTOL_PALM for a pistol whose origin is its grip). It follows that hand through every clip here.
const PISTOL_PALM := 0.075
static func hold(folk: Ep2TownFolk, rig: Dictionary, gun: Node3D, palm: float = 0.0) -> void:
	var skel: Skeleton3D = rig["skel"]
	var player: AnimationPlayer = folk.anim_player()
	player.play(clip_for("Stand", 0.0) if palm == 0.0 else pistol_aim("Stand", 0.0))
	player.seek(0.0, true)
	player.advance(0.0)
	var to_folk: Transform3D = folk.model.transform * (rig["relative"] as Transform3D)
	var hand: Transform3D = to_folk * skel.get_bone_global_pose(int(rig["hand"]))
	var grip := BoneAttachment3D.new()
	grip.name = "GunHand"
	skel.add_child(grip)
	grip.bone_name = skel.get_bone_name(int(rig["hand"]))
	gun.transform = hand.affine_inverse() * Transform3D(Basis.IDENTITY, hand.origin + Vector3(0.0, 0.0, palm))
	grip.add_child(gun)


static func _solve_all(folk: Ep2TownFolk, rig: Dictionary, player: AnimationPlayer, lib: AnimationLibrary) -> Dictionary:
	var skel: Skeleton3D = rig["skel"]
	var idx: Dictionary = {}
	for n in GUNMAN.TRACKS:
		idx[n] = POSE._find(skel, str(n))
	var inverse: Basis = (rig["relative"] as Transform3D).basis.inverse()
	var fwd: Vector3 = (inverse * Vector3.BACK).normalized()
	var up: Vector3 = (inverse * Vector3.UP).normalized()
	up = (up - fwd * up.dot(fwd)).normalized()
	var ax: Array = [fwd, up, fwd.cross(up).normalized(), maxf(0.0001, folk.model.scale.y * (rig["relative"] as Transform3D).basis.get_scale().y)]
	var out: Dictionary = {}
	var wrist: Basis = _wrist(skel, idx, ax)
	for stance in STANCES:
		for deg in range(0, PITCH_MAX + 1, PITCH_STEP):
			_clip(player, lib, skel, idx, ax, "Rifle%s%d" % [stance, deg], stance, deg_to_rad(float(deg)), wrist, out)
	_clip(player, lib, skel, idx, ax, DUCK, "Duck", 0.0, wrist, out)
	_clip(player, lib, skel, idx, ax, SLUMP, "Slump", 0.0, wrist, out)
	for deg in range(0, PITCH_MAX + 1, PITCH_STEP):
		_clip(player, lib, skel, idx, ax, PISTOL_KNEEL % deg, "Pistol", deg_to_rad(float(deg)), wrist, out)
		_clip(player, lib, skel, idx, ax, PISTOL_STAND % deg, "PistolStand", deg_to_rad(float(deg)), wrist, out)
	_clip(player, lib, skel, idx, ax, PISTOL_DUCK, "PistolDuck", 0.0, wrist, out)
	return out


static func _clip(player: AnimationPlayer, lib: AnimationLibrary, skel: Skeleton3D, idx: Dictionary, ax: Array, clip: String, stance: String,
		pitch: float, wrist: Basis, out: Dictionary) -> void:
	var poses: Array = []
	for breath in [0.0, 1.0, 0.0]:
		poses.append(_pose(skel, idx, ax, stance, pitch, float(breath) if stance != "Slump" else 0.0, wrist))
	POSE._key(player, skel, poses, [0.0, BREATH_S * 0.5, BREATH_S], BREATH_S, clip, true)
	out[clip] = lib.get_animation(clip)


## The right hand's turn against the gun, taken once from the standing aim, so one grip fits every stance.
static func _wrist(skel: Skeleton3D, idx: Dictionary, ax: Array) -> Basis:
	var rot: Dictionary = POSE._rest_rotations(skel)
	var hips: int = idx["Hips"]
	var at: Vector3 = skel.get_bone_rest(hips).origin
	var G: Callable = func(i: int) -> Transform3D: return POSE._global(skel, i, rot, at, hips)
	var shoulder: Vector3 = (G.call(idx["RightArm"]) as Transform3D).origin
	POSE._reach_arm(skel, idx, rot, G, "Right", shoulder + ax[0] * (0.30 / float(ax[3])), shoulder - ax[1] * 100.0 + ax[2] * 60.0, ax[0])
	return _frame(ax[0], ax).inverse() * (G.call(idx["RightHand"]) as Transform3D).basis.orthonormalized()


## A gun's own axes when it points along `dir` with its sights up.
static func _frame(dir: Vector3, ax: Array) -> Basis:
	var left: Vector3 = -(ax[2] as Vector3)
	return Basis(left, dir.cross(left).normalized(), dir)


static func _set_global(skel: Skeleton3D, bone: int, rot: Dictionary, G: Callable, basis: Basis) -> void:
	var parent: int = skel.get_bone_parent(bone)
	var above: Basis = (G.call(parent) as Transform3D).basis if parent >= 0 else Basis()
	rot[bone] = (above.inverse() * basis).orthonormalized().get_rotation_quaternion()


static func _pose(skel: Skeleton3D, idx: Dictionary, ax: Array, stance: String, pitch: float, breath: float, wrist: Basis) -> Dictionary:
	var fwd: Vector3 = ax[0]
	var up: Vector3 = ax[1]
	var right: Vector3 = ax[2]
	var unit: float = ax[3]
	var rot: Dictionary = POSE._rest_rotations(skel)
	var hips: int = idx["Hips"]
	var rest: Vector3 = skel.get_bone_rest(hips).origin
	var G0: Callable = func(i: int) -> Transform3D: return POSE._global(skel, i, rot, rest, hips)
	var ankle: float = (G0.call(idx["LeftFoot"]) as Transform3D).origin.dot(up)
	var sole: Vector3 = (G0.call(idx["LeftFoot"]) as Transform3D).basis * POSE._child_offset(skel, idx["LeftFoot"])
	sole = (fwd * absf(sole.dot(fwd)) + up * sole.dot(up)).normalized()
	var head_rest: Basis = (G0.call(idx["Head"]) as Transform3D).basis
	var kneeling: bool = stance in ["Kneel", "Duck", "Pistol", "PistolDuck"]
	var flat: bool = stance in ["Prone", "Slump"]
	var ducked: bool = stance in ["Duck", "PistolDuck"]
	var pistol: bool = stance in ["Pistol", "PistolStand", "PistolDuck"]
	var high: float = rest.dot(up) - 0.045 * (rest.dot(up) - ankle)
	if kneeling:
		high = (0.44 if ducked else 0.52) / unit
	elif flat:
		high = 0.15 / unit
	var at: Vector3 = rest + up * (high - rest.dot(up) + 0.005 * breath / unit)
	var G: Callable = func(i: int) -> Transform3D: return POSE._global(skel, i, rot, at, hips)
	if flat:
		POSE._tilt(skel, hips, rot, G, right, PI * 0.5 - 0.04)
		POSE._tilt(skel, idx["Spine"], rot, G, right, -(0.30 + 0.55 * pitch) if stance == "Prone" else 0.02)
	else:
		var lean: float = 0.72 if ducked else (0.16 if kneeling else 0.08)
		POSE._tilt(skel, idx["Spine"], rot, G, right, lean - pitch * 0.45 + 0.012 * breath)
	if not pistol:
		POSE._rotate_global(skel, idx["Spine"], rot, G, up, -0.30 if flat else -0.55)            # bladed: the butt's shoulder back
	_legs(skel, idx, rot, G, ax, stance, ankle, sole)
	var dir: Vector3 = fwd * cos(pitch) + up * sin(pitch)
	if ducked:
		dir = (fwd * 0.55 + up * 0.25 - right * 0.80).normalized() if not pistol else (fwd * 0.6 + up * 0.8).normalized()
	elif stance == "Slump":
		dir = (fwd - right * 0.25).normalized()
	var over: Vector3 = _frame(dir, ax).y if absf(dir.dot(right)) < 0.1 else up
	var bow: float = 0.45 if ducked else (0.62 if stance == "Slump" else -pitch * 0.9 + 0.10)
	_set_global(skel, idx["Head"], rot, G, Basis(right, -bow) * Basis(up, 0.0 if pistol else 0.12) * head_rest)
	var shoulder: Vector3 = (G.call(idx["RightArm"]) as Transform3D).origin
	if pistol:
		_pistol_arms(skel, idx, rot, G, ax, dir, ducked, pitch, wrist, kneeling)
		return POSE._result_chain(skel, idx, rot, at)
	var butt: Vector3 = shoulder + (dir * 0.05 + over * 0.03 - right * 0.05) / unit
	if ducked:
		butt = shoulder + (fwd * 0.10 - up * 0.20) / unit
	elif stance == "Slump":
		butt = shoulder + (fwd * 0.10 - right * 0.02) / unit
		butt -= up * (butt.dot(up) - 0.10 / unit)
	var grip: Vector3 = butt + (dir * GRIP_BACK - over * UNDER_BORE) / unit
	var fore: Vector3 = butt + (dir * FORE_GRIP - over * (UNDER_BORE + 0.02) - right * 0.02) / unit
	var droop: Vector3 = up * (0.45 / unit) if not flat else up * (0.30 / unit)
	POSE._reach_arm(skel, idx, rot, G, "Right", grip, shoulder - droop + right * (0.32 / unit) - fwd * (0.05 / unit), dir)
	var gun_basis := Basis(-right if absf(dir.dot(right)) < 0.1 else over.cross(dir).normalized(), over, dir).orthonormalized()
	_set_global(skel, idx["RightHand"], rot, G, gun_basis * wrist)
	var left: Vector3 = (G.call(idx["LeftArm"]) as Transform3D).origin
	POSE._reach_arm(skel, idx, rot, G, "Left", fore, left - droop * 1.4 + fwd * (0.15 / unit) - right * (0.05 / unit), (dir * 0.97 + right * 0.12 + over * 0.10).normalized())
	return POSE._result_chain(skel, idx, rot, at)


static func _pistol_arms(skel: Skeleton3D, idx: Dictionary, rot: Dictionary, G: Callable, ax: Array, dir: Vector3, ducked: bool, pitch: float,
		wrist: Basis, kneeling: bool) -> void:
	var unit: float = ax[3]
	var shoulder: Vector3 = (G.call(idx["RightArm"]) as Transform3D).origin
	if ducked:
		POSE._reach_arm(skel, idx, rot, G, "Right", shoulder + (ax[0] * 0.24 - ax[1] * 0.10 - ax[2] * 0.08) / unit,
			shoulder - ax[1] * (0.5 / unit) + ax[2] * (0.2 / unit), dir)
	else:
		GUNMAN._point(skel, idx, rot, G, shoulder, dir, ax[1] * cos(pitch) - ax[0] * sin(pitch), ax[2], unit)
	_set_global(skel, idx["RightHand"], rot, G, _frame(dir, ax) * wrist)
	var left: Vector3 = (G.call(idx["LeftArm"]) as Transform3D).origin
	var knee: Vector3 = (G.call(idx["LeftLeg"]) as Transform3D).origin
	if not kneeling:
		POSE._reach_arm(skel, idx, rot, G, "Left", left - ax[1] * (0.44 / unit) + (ax[0] * 0.10 - ax[2] * 0.14) / unit, left - (ax[0] * 0.5 + ax[2] * 0.2) / unit, (ax[0] * 0.5 - ax[1]).normalized())
		return
	POSE._reach_arm(skel, idx, rot, G, "Left", knee + (ax[1] * 0.10 - ax[0] * 0.06) / unit, left - ax[1] * (0.4 / unit) - ax[2] * (0.3 / unit), ax[0])


static func _legs(skel: Skeleton3D, idx: Dictionary, rot: Dictionary, G: Callable, ax: Array, stance: String, ankle: float,
		sole: Vector3) -> void:
	var fwd: Vector3 = ax[0]
	var up: Vector3 = ax[1]
	var right: Vector3 = ax[2]
	var unit: float = ax[3]
	for side in ["Left", "Right"]:
		var sgn: float = -1.0 if side == "Left" else 1.0
		var hip: Vector3 = (G.call(idx[side + "UpLeg"]) as Transform3D).origin
		if stance in ["Prone", "Slump"]:
			var out: Vector3 = (-fwd + right * sgn * (0.26 if side == "Right" else 0.12) - up * 0.10).normalized()
			POSE._aim(skel, idx[side + "UpLeg"], rot, G, out)
			POSE._aim(skel, idx[side + "Leg"], rot, G, (-fwd + right * sgn * 0.10 + up * 0.02).normalized())
			POSE._aim(skel, idx[side + "Foot"], rot, G, (-fwd * 0.75 + right * sgn * 0.45 - up * 0.45).normalized())
			continue
		var target: Vector3 = hip + right * (sgn * 0.09 / unit)
		var pole: Vector3 = hip + fwd * (1.0 / unit) + right * (sgn * 0.10 / unit)
		var toe: Vector3 = sole
		var lift: float = 0.0
		if stance in ["Stand", "PistolStand"]:
			target += fwd * ((0.20 if side == "Left" else -0.20) / unit)
			pole -= up * (0.3 / unit)
		elif side == "Left":
			target += fwd * (0.34 / unit)
			pole += up * (0.6 / unit)
		else:                                                     # the knee on the deck, the boot behind him on its toes
			target -= fwd * (0.36 / unit)
			pole -= up * (1.2 / unit)
			toe = (fwd * 0.35 - up).normalized()
			lift = 0.05 / unit
		target += up * (ankle + lift - target.dot(up))
		var thigh: float = skel.get_bone_rest(idx[side + "Leg"]).origin.length()
		var shin: float = skel.get_bone_rest(idx[side + "Foot"]).origin.length()
		var knee: Vector3 = POSE._two_bone(hip, target, thigh, shin, pole)
		POSE._aim(skel, idx[side + "UpLeg"], rot, G, (knee - hip).normalized())
		POSE._aim(skel, idx[side + "Leg"], rot, G, (target - knee).normalized())
		POSE._aim(skel, idx[side + "Foot"], rot, G, toe)
