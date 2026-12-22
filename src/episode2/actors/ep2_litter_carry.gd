class_name Ep2LitterCarry
extends RefCounted
## Two men and a heavy load between them on four pole ends: squat to the poles, stand up with the legs, walk short and heavy with the arms
## hanging, squat to set it down. Writes LitterLift, LitterWalk and LitterSet; the hands are put on the poles by the caller (Ep2ArmIK).
static var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/episode2/config/litter_carry.json"))
const STRIDE := preload("res://src/episode2/actors/ep2_stride_walk.gd")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const ARMORY_POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")


static func install(folk: Ep2TownFolk) -> bool:
	var ap: AnimationPlayer = folk.anim_player()
	if ap == null or not ap.has_animation("Idle"): return false
	var found: Array = folk.model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty(): return false
	var man: Dictionary = STRIDE._measure(folk, found[0])
	if man.is_empty(): return false
	var gait: Dictionary = {"stride": config.stride, "seconds": float(config.stride) / float(config.speed), "rise": 0.0, "ahead": -1.0, "arms_hang": true}
	gait.merge(config.walk)
	gait.merge(STRIDE.config)
	man["fist"] = _fists(man.sk)
	var walk: Animation = STRIDE._build(ap, man, "Idle", gait)
	for b in man.fist:
		for k in walk.track_get_key_count(b): walk.track_set_key_value(b, k, man.fist[b])
	var clips: Dictionary = {"LitterWalk": walk, "LitterLift": _squat(ap, man, config.lift), "LitterSet": _squat(ap, man, config.set)}
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
	for clip in clips:
		if lib.has_animation(clip): lib.remove_animation(clip)
		lib.add_animation(clip, clips[clip])
		if not folk.floor_true_clips.has(str(clip).to_lower()): folk.floor_true_clips.append(str(clip).to_lower())
	ap.play("Idle")
	ap.advance(0.0)
	return true


static func length(part: String) -> float:
	var c: Dictionary = config[part]
	return float(c.down_s) + float(c.hold_s) + float(c.up_s)


## How far down he is, 0 standing to 1 at the poles, `t` seconds into a squat.
static func depth(part: String, t: float) -> float:
	var c: Dictionary = config[part]
	return smoothstep(0.0, float(c.down_s), t) * (1.0 - smoothstep(float(c.down_s) + float(c.hold_s), length(part), t))


## The load's own movement `walked` metres into the walk: height (m) and turns (pitch, yaw, roll in radians).
static func sway(walked: float) -> Array:
	var c: Dictionary = config.crate
	var a: float = walked / float(config.stride) * TAU
	return [-float(c.bob_m) * cos(a * 2.0 - 0.6), Vector3(deg_to_rad(float(c.pitch_deg)) * sin(a * 2.0), deg_to_rad(float(c.yaw_deg)) * sin(a), deg_to_rad(float(c.roll_deg)) * cos(a - 0.5))]


static func _squat(ap: AnimationPlayer, man: Dictionary, c: Dictionary) -> Animation:
	var sk: Skeleton3D = man.sk
	var b: Dictionary = man.b
	var pose: Dictionary = STRIDE._base_pose(ap, man, "Idle")
	var whole: float = float(c.down_s) + float(c.hold_s) + float(c.up_s)
	var part: String = "lift" if c == config.lift else "set"
	var steps: int = int(ceil(whole * 30.0))
	return STRIDE._record(ap, man, whole, steps, func(i: int) -> Dictionary:
		var d: float = depth(part, whole * i / steps)
		var rot: Dictionary = pose.duplicate()
		var hp: Vector3 = sk.get_bone_rest(b.Hips).origin - (man.up * (0.015 + float(c.drop_m) * d) + man.fwd * float(c.back_m) * d) / man.unit
		var G: Callable = func(k: int) -> Transform3D: return SOLVE._global(sk, k, rot, hp, b.Hips)
		SOLVE._tilt(sk, b.Hips, rot, G, man.right, deg_to_rad(float(c.lean_deg)) * 0.45 * d)
		SOLVE._tilt(sk, b.Spine, rot, G, man.right, deg_to_rad(float(c.lean_deg)) * 0.55 * d)
		SOLVE._tilt(sk, b.Head, rot, G, man.right, -deg_to_rad(float(c.lean_deg)) * 0.6 * d)
		for side in ["Left", "Right"]:
			var foot: Transform3D = sk.get_bone_global_rest(b[side + "Foot"])
			var hip: Vector3 = (G.call(b[side + "UpLeg"]) as Transform3D).origin
			var out: Vector3 = man.right * signf(foot.origin.dot(man.right)) * 0.22
			var knee: Vector3 = SOLVE._two_bone(hip, foot.origin, sk.get_bone_rest(b[side + "Leg"]).origin.length(), sk.get_bone_rest(b[side + "Foot"]).origin.length(), hip + (man.fwd + out) * 10.0 / man.unit)
			SOLVE._aim(sk, b[side + "UpLeg"], rot, G, knee - hip)
			SOLVE._aim(sk, b[side + "Leg"], rot, G, foot.origin - (G.call(b[side + "Leg"]) as Transform3D).origin)
			STRIDE._set_global(sk, b[side + "Foot"], rot, G, foot.basis)
		var t: float = whole * i / steps
		var shut: float = smoothstep(float(c.down_s) * 0.7, float(c.down_s) + 0.15, t) if part == "lift" else 1.0 - smoothstep(float(c.down_s) + 0.05, float(c.down_s) + 0.35, t)
		for f in man.fist: rot[f] = (rot[f] as Quaternion).slerp(man.fist[f], shut)
		return {"rot": rot, "hips": hp})


## Each hand's axes at rest (skeleton space): along the fingers, across from the little finger to the first, and out of the palm.
static func _hand_axes(sk: Skeleton3D, side: String) -> Array:
	var at: Array = []
	for n in ["Hand", "HandMiddle1", "HandIndex1", "HandPinky1"]:
		var b: int = SOLVE._find(sk, side + n)
		if b < 0: return []
		at.append(sk.get_bone_global_rest(b).origin)
	var along: Vector3 = (at[1] - at[0]).normalized()
	var across: Vector3 = at[2] - at[3]
	across = (across - along * across.dot(along)).normalized()
	return [along, across, along.cross(across) * (1.0 if side == "Left" else -1.0), (at[1] as Vector3).distance_to(at[0])]


## The hand bone's world turn that hangs its fingers along `down` with the first finger toward `ahead` (so the palm faces his leg).
static func hand_turn(sk: Skeleton3D, side: String, down: Vector3, ahead: Vector3) -> Basis:
	var ax: Array = _hand_axes(sk, side)
	if ax.is_empty(): return Basis()
	var fore: Vector3 = (ahead - down * ahead.dot(down)).normalized()
	return Basis(down, fore, down.cross(fore)) * Basis(ax[0], ax[1], (ax[0] as Vector3).cross(ax[1])).inverse() * sk.get_bone_global_rest(SOLVE._find(sk, side + "Hand")).basis.orthonormalized()


## Finger bone -> its turn when the hand is shut round a pole across the palm.
static func _fists(sk: Skeleton3D) -> Dictionary:
	var rot: Dictionary = {}
	for b in sk.get_bone_count(): rot[b] = sk.get_bone_rest(b).basis.get_rotation_quaternion()
	var open: Dictionary = rot.duplicate()
	var hips: int = SOLVE._find(sk, "Hips")
	var hp: Vector3 = sk.get_bone_rest(hips).origin
	var G: Callable = func(k: int) -> Transform3D: return SOLVE._global(sk, k, rot, hp, hips)
	var unit: float = sk.global_basis.get_scale().y
	for side in ["Left", "Right"]:
		var ax: Array = _hand_axes(sk, side)
		if ax.is_empty(): continue
		var on: Vector3 = sk.get_bone_global_rest(SOLVE._find(sk, side + "Hand")).origin + ax[0] * float(ax[3]) * 0.95 + ax[2] * 0.034 / unit
		ARMORY_POSE._close_fingers(sk, rot, G, side, on, ax[1], 0.024 / unit)
	var shut: Dictionary = {}
	for b in rot:
		if not (rot[b] as Quaternion).is_equal_approx(open[b]): shut[b] = rot[b]
	return shut
