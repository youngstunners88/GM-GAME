class_name Ep2DockGait
extends RefCounted
## The dock crew's walks, solved on each man's own rig: heel strike, a flat sole through stance, the heel peeling off the ball of the
## foot, arms opposite the legs. "DockWalk" is a man's own stride, "LoadWalk" the short stride under a load, "StepTurn" steps on the spot.
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const SAMPLES := 48
const GAITS := {
	"DockWalk": {"cycle": 1.06, "speed": 1.25, "stance": 0.60, "lift": 0.045, "heel": 0.30, "toe": 0.62, "arm": 0.36, "elbow": 0.22, "yaw": 0.09, "crouch": 0.0},
	"LoadWalk": {"cycle": 0.96, "speed": 0.95, "stance": 0.63, "lift": 0.040, "heel": 0.18, "toe": 0.42, "arm": 0.0, "elbow": 0.0, "yaw": 0.03, "crouch": 0.025},
	"StepTurn": {"cycle": 0.80, "speed": 0.0, "stance": 0.62, "lift": 0.055, "heel": 0.0, "toe": 0.25, "arm": 0.05, "elbow": 0.05, "yaw": 0.0, "crouch": 0.01},
}


## Adds the three clips to `folk` and makes DockWalk his walk; await it (in a background build it pauses between samples). `phase` (0..1) starts his load step on another foot than his mate's.
static func install(folk: Ep2TownFolk, phase: float = 0.0) -> bool:
	var ap: AnimationPlayer = folk.anim_player()
	if ap == null or not ap.has_animation("Idle"):
		return false
	var skel: Skeleton3D = Ep2SpatialFit.skeleton_of(folk.model)
	if skel == null:
		return false
	var hips: int = SOLVE._find(skel, "Hips")
	if hips < 0:
		return false
	for side in ["Left", "Right"]:
		for part in ["UpLeg", "Leg", "Foot", "ToeBase", "Arm", "ForeArm"]:
			if SOLVE._find(skel, side + part) < 0:
				return false
	var inv: Basis = skel.global_basis.inverse()
	var up: Vector3 = (inv * Vector3.UP).normalized()
	var fwd: Vector3 = (inv * folk.global_basis.z).normalized()
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
	ap.play("Idle")
	ap.seek(0.3, true)
	ap.advance(0.0)
	var upper: Dictionary = {}
	for b in skel.get_bone_count():
		upper[b] = skel.get_bone_pose_rotation(b)
	var path: String = str(ap.get_node(ap.root_node).get_path_to(skel))
	for clip in GAITS:
		var g: Dictionary = GAITS[clip]
		var anim := Animation.new()
		anim.length = float(g.cycle)
		anim.loop_mode = Animation.LOOP_LINEAR
		var tracks: Array[int] = []
		for b in skel.get_bone_count():
			var t: int = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(t, NodePath("%s:%s" % [path, skel.get_bone_name(b)]))
			tracks.append(t)
		var pt: int = anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(pt, NodePath("%s:%s" % [path, skel.get_bone_name(hips)]))
		for i in SAMPLES + 1:
			if Ep2Slice.due(): await Ep2Slice.next()
			var at: float = fposmod(float(i % SAMPLES) / SAMPLES + (phase if clip == "LoadWalk" else 0.0), 1.0)
			var pose: Dictionary = _pose(skel, hips, upper, fwd, up, skel.global_basis.get_scale().y, at, g)
			var time: float = float(i) / SAMPLES * anim.length
			for b in tracks.size():
				anim.rotation_track_insert_key(tracks[b], time, pose.rot[b])
			anim.position_track_insert_key(pt, time, pose.hips)
		Ep2TownFolk.put_clip(lib, clip, anim)
	folk.procedural_bob = false
	use(folk, "DockWalk")
	ap.play("Idle")
	ap.advance(0.0)
	return true


## Which gait he walks with; the clip's speed follows the ground speed, so a planted foot stays planted.
static func use(folk: Ep2TownFolk, clip: String) -> void:
	if folk.anim_player() == null or not folk.anim_player().has_animation(clip):
		return
	folk.walk_clip = clip
	folk.walk_clip_speed = float(GAITS[clip].speed)


## Standing still but not yet facing his way: he steps round instead of spinning on his soles. Call before folk.step().
static func step_round(folk: Ep2TownFolk) -> void:
	if folk.anim_player() == null or not folk.anim_player().has_animation("StepTurn") or folk.is_walking():
		return
	var off: float = absf(wrapf(folk.facing - folk.rotation.y, -PI, PI))
	if off > 0.30 and folk.current_clip() != "stepturn":
		folk.hold_clip("StepTurn")
	elif off < 0.06 and folk.current_clip() == "stepturn":
		folk.hold_clip("Idle")


## Along the ground (m, from under the hip), up (m) and the sole's pitch (rad, + heel up, - toe up) for one foot at `p` of its cycle.
static func _foot(p: float, g: Dictionary) -> Vector3:
	var st: float = g.stance
	var span: float = float(g.speed) * float(g.cycle) * st
	if p < st:
		var q: float = p / st
		return Vector3(span * (0.5 - q), 0.0, float(g.toe) * smoothstep(0.62, 1.0, q) - float(g.heel) * (1.0 - smoothstep(0.0, 0.2, q)))
	var k: float = (p - st) / (1.0 - st)
	# Hermite: the foot leaves and meets the ground at the ground's own speed
	var m: float = -span * (1.0 - st) / st
	var h: float = (2.0 * k * k * k - 3.0 * k * k + 1.0) * -0.5 * span + (k * k * k - 2.0 * k * k + k) * m \
		+ (-2.0 * k * k * k + 3.0 * k * k) * 0.5 * span + (k * k * k - k * k) * m
	return Vector3(h, float(g.lift) * pow(sin(k * PI), 2.0), lerpf(float(g.toe), -float(g.heel), smoothstep(0.0, 0.8, k)))


static func _pose(skel: Skeleton3D, hips: int, upper: Dictionary, fwd: Vector3, up: Vector3, unit: float, phase: float, g: Dictionary) -> Dictionary:
	var right: Vector3 = fwd.cross(up).normalized()
	var rot: Dictionary = upper.duplicate()
	var hp: Vector3 = skel.get_bone_rest(hips).origin - up * ((0.006 + float(g.crouch)) / unit)
	var G: Callable = func(b: int) -> Transform3D: return SOLVE._global(skel, b, rot, hp, hips)
	var turn: float = float(g.yaw) * cos(phase * TAU)              # the hip goes with the leading leg, the chest stays square
	SOLVE._rotate_global(skel, hips, rot, G, up, -turn)
	SOLVE._rotate_global(skel, SOLVE._find(skel, "Spine"), rot, G, up, turn * 1.5)
	var ankles: Dictionary = {}
	var pitches: Dictionary = {}
	for side in ["Left", "Right"]:
		var f: Vector3 = _foot(fposmod(phase + (0.5 if side == "Right" else 0.0), 1.0), g)
		var ankle: Vector3 = skel.get_bone_global_rest(SOLVE._find(skel, side + "Foot")).origin
		var ball: Vector3 = skel.get_bone_global_rest(SOLVE._find(skel, side + "ToeBase")).origin
		var tall: float = (ankle - ball).dot(up) * unit + 0.02
		var arm := Vector2(-(ball - ankle).dot(fwd) * unit, tall) if f.z > 0.0 else Vector2(0.05, tall + 0.03)      # ball or heel -> ankle
		var c: float = cos(f.z)
		var s: float = sin(f.z)
		var moved := Vector2(arm.x * c + arm.y * s, arm.y * c - arm.x * s) - arm
		ankles[side] = ankle + (fwd * (f.x + moved.x) + up * (f.y + moved.y)) / unit
		pitches[side] = f.z
	# the hips ride only as low as the longer leg needs
	var lower: float = 0.0
	for side in ["Left", "Right"]:
		var off: Vector3 = (G.call(SOLVE._find(skel, side + "UpLeg")) as Transform3D).origin - (ankles[side] as Vector3)
		var flat: Vector3 = off - up * off.dot(up)
		var leg: float = (skel.get_bone_rest(SOLVE._find(skel, side + "Leg")).origin.length() + skel.get_bone_rest(SOLVE._find(skel, side + "Foot")).origin.length()) * 0.993
		lower = maxf(lower, off.dot(up) - sqrt(maxf(0.0001, leg * leg - flat.length_squared())))
	hp -= up * lower
	for side in ["Left", "Right"]:
		var thigh: int = SOLVE._find(skel, side + "UpLeg")
		var shin: int = SOLVE._find(skel, side + "Leg")
		var foot: int = SOLVE._find(skel, side + "Foot")
		var toe: int = SOLVE._find(skel, side + "ToeBase")
		var pitch: float = pitches[side]
		var start: Vector3 = (G.call(thigh) as Transform3D).origin
		var knee: Vector3 = SOLVE._two_bone(start, ankles[side], skel.get_bone_rest(shin).origin.length(), skel.get_bone_rest(foot).origin.length(), start + fwd)
		SOLVE._aim(skel, thigh, rot, G, knee - start)
		SOLVE._aim(skel, shin, rot, G, (ankles[side] as Vector3) - (G.call(shin) as Transform3D).origin)
		var sole: Basis = Basis(right, -pitch) * skel.get_bone_global_rest(foot).basis
		rot[foot] = ((G.call(skel.get_bone_parent(foot)) as Transform3D).basis.inverse() * sole).orthonormalized().get_rotation_quaternion()
		if pitch > 0.0:                                                 # the toes stay flat on the boards while the heel comes up
			var flat_toe: Basis = Basis(right, -pitch * 0.15) * skel.get_bone_global_rest(toe).basis
			rot[toe] = (sole.inverse() * flat_toe).orthonormalized().get_rotation_quaternion()
		var swing: float = -cos((fposmod(phase + (0.5 if side == "Right" else 0.0), 1.0) - 0.04) * TAU)      # + the arm is forward
		SOLVE._rotate_global(skel, SOLVE._find(skel, side + "Arm"), rot, G, right, swing * float(g.arm))
		SOLVE._rotate_global(skel, SOLVE._find(skel, side + "ForeArm"), rot, G, right, (0.6 + 0.4 * swing) * float(g.elbow))
	return {"rot": rot, "hips": hp}
