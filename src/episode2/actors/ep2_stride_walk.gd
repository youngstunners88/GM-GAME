class_name Ep2StrideWalk
extends RefCounted
## A full walking stride for a Mixamo-named man: heel strike, flat, roll over the ball, toe-off, a long swing, on legs that are close to
## straight under his weight. Built for one ground speed; stair versions put each boot on a tread. The planted part of the boot (heel, then
## ball) is still on the ground, because the actor's own travel cancels it exactly.
static var config: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://src/episode2/config/stride_walk.json"))
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")

## Writes GroundedWalk and GroundedCarry for `speed` m/s, and with `step` (going, rise in metres) GroundedStairsUp and GroundedStairsDown.
## Folk meta "clip_speed" maps each to the ground speed it was built for.
static func install(folk: Ep2TownFolk, speed: float, step: Vector2 = Vector2.ZERO) -> bool:
	var ap: AnimationPlayer = folk.anim_player()
	if ap == null: return false
	var found: Array = folk.model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty(): return false
	var man: Dictionary = _measure(folk, found[0])
	if man.is_empty(): return false
	var cfg: Dictionary = config
	var stride: float = float(cfg.stride_per_height_at_1_3) * folk.height_m * sqrt(speed / 1.3)
	var level: Dictionary = {"stride": stride, "seconds": stride / speed, "rise": 0.0, "ahead": -1.0}
	level.merge(cfg)
	var clips: Array = [["GroundedWalk", "Idle", level, speed], ["GroundedCarry", "Carry", level, speed]]
	if step != Vector2.ZERO:
		var stairs: Dictionary = cfg.stairs
		for way in ["up", "down"]:
			var flight: Dictionary = {"stride": step.x * 2.0, "seconds": step.x * 2.0 / float(stairs.speed), "ahead": step.x * float(stairs[way].ahead_goings),
				"rise": step.y * 2.0 * (1.0 if way == "up" else -1.0), "stance": stairs.stance, "hip_bob_m": 0.006}
			flight.merge(stairs[way])
			flight.merge(cfg)
			clips.append(["GroundedStairs" + way.capitalize(), "Idle", flight, float(stairs.speed)])
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
	var speeds: Dictionary = {}
	for row in clips:
		if not ap.has_animation(row[1]): continue
		var anim: Animation = _build(ap, man, row[1], row[2])
		if lib.has_animation(row[0]): lib.remove_animation(row[0])
		lib.add_animation(row[0], anim)
		speeds[row[0]] = row[3]
		if not folk.floor_true_clips.has(str(row[0]).to_lower()): folk.floor_true_clips.append(str(row[0]).to_lower())
	folk.set_meta("clip_speed", speeds)
	folk.procedural_bob = false
	folk.walk_clip = "GroundedWalk"
	folk.walk_clip_speed = speed
	ap.play("Idle")
	ap.advance(0.0)
	return true


static func _measure(folk: Ep2TownFolk, sk: Skeleton3D) -> Dictionary:
	var bones: Dictionary = {}
	for n in ["Hips", "Spine", "Head", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "LeftArm", "LeftForeArm",
			"RightUpLeg", "RightLeg", "RightFoot", "RightToeBase", "RightArm", "RightForeArm"]:
		bones[n] = SOLVE._find(sk, n)
		if bones[n] < 0: return {}
	var up: Vector3 = (sk.global_basis.inverse() * Vector3.UP).normalized()
	var fwd: Vector3 = (sk.global_basis.inverse() * folk.global_basis.z).normalized()
	var unit: float = sk.global_basis.get_scale().y
	var lowest: float = INF
	for b in Ep2SpatialFit.foot_bones(sk): lowest = minf(lowest, sk.get_bone_global_rest(b).origin.dot(up))
	var ground: float = lowest - Ep2SpatialFit.sole_offset(sk) / unit
	return {"sk": sk, "b": bones, "up": up, "fwd": fwd, "right": fwd.cross(up).normalized(), "unit": unit, "ground": ground}


static func _build(ap: AnimationPlayer, man: Dictionary, base: String, gait: Dictionary) -> Animation:
	var pose: Dictionary = _base_pose(ap, man, base)
	var g: Dictionary = gait.duplicate()
	_set_hip_height(man, g)
	var n: int = int(g.samples)
	var anim: Animation = _record(ap, man, float(g.seconds), n, func(i: int) -> Dictionary:
		return solve(man, pose, g, float(i % n) / n, base == "Carry" or bool(g.get("arms_hang", false))))
	anim.loop_mode = Animation.LOOP_LINEAR
	return anim


## The upper body of `base` early in the clip over the model's own standing legs.
static func _base_pose(ap: AnimationPlayer, man: Dictionary, base: String) -> Dictionary:
	var sk: Skeleton3D = man.sk
	ap.play(base, 0.0)
	ap.seek(0.3, true)
	ap.advance(0.0)
	var pose: Dictionary = {}
	for b in sk.get_bone_count(): pose[b] = sk.get_bone_pose_rotation(b)
	for n in man.b:
		if "Leg" in n or "Foot" in n or "Toe" in n or n == "Hips": pose[man.b[n]] = sk.get_bone_rest(man.b[n]).basis.get_rotation_quaternion()
	return pose


## A clip of `seconds` from `steps` + 1 solved poses ({"rot": bone -> quaternion, "hips": position}).
static func _record(ap: AnimationPlayer, man: Dictionary, seconds: float, steps: int, solved_at: Callable) -> Animation:
	var sk: Skeleton3D = man.sk
	var anim := Animation.new()
	anim.length = seconds
	var path: String = str(ap.get_node(ap.root_node).get_path_to(sk))
	for b in sk.get_bone_count():
		anim.track_set_path(anim.add_track(Animation.TYPE_ROTATION_3D), NodePath("%s:%s" % [path, sk.get_bone_name(b)]))
	var travel: int = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(travel, NodePath("%s:%s" % [path, sk.get_bone_name(man.b.Hips)]))
	for i in steps + 1:
		var solved: Dictionary = solved_at.call(i)
		for b in sk.get_bone_count(): anim.rotation_track_insert_key(b, seconds * i / steps, solved.rot[b])
		anim.position_track_insert_key(travel, seconds * i / steps, solved.hips)
	return anim


## The boot at phase `p` of its own cycle (0 = it touches down): x ahead of the body, y of the ankle over the body's floor, toe-up pitch.
static func boot(man: Dictionary, g: Dictionary, side: String, p: float) -> Vector3:
	var s: float = float(g.stance)
	if p < s: return _planted(man, g, side, p)
	const E := 0.002
	var from: Vector3 = _planted(man, g, side, s)
	var to: Vector3 = _planted(man, g, side, 0.0)
	var span: float = 1.0 - s
	var v0: Vector3 = (from - _planted(man, g, side, s - E)) / E * span
	var v1: Vector3 = (_planted(man, g, side, E) - to) / E * span
	v0.z = 0.0
	v1.z = 0.0
	var k: float = (p - s) / span
	var out: Vector3 = from * (2 * k * k * k - 3 * k * k + 1) + v0 * (k * k * k - 2 * k * k + k) + to * (3 * k * k - 2 * k * k * k) + v1 * (k * k * k - k * k)
	# climbing, the boot rises before it travels, so the toe clears the next tread's edge; going down it travels before it drops
	var e: float = float(g.get("lead", 1.0))
	var h: float = 1.0 - pow(1.0 - k, e) if float(g.rise) >= 0.0 else pow(k, e)
	out.y = from.y * (2 * h * h * h - 3 * h * h + 1) + v0.y * (k * k * k - 2 * k * k + k) + to.y * (3 * h * h - 2 * h * h * h) + v1.y * (k * k * k - k * k)
	out.y += float(g.swing_lift_m) * pow(sin(PI * h), 2.0)
	return out


static func _planted(man: Dictionary, g: Dictionary, side: String, p: float) -> Vector3:
	var pitch: float = deg_to_rad(float(g.strike_deg)) * (1.0 - smoothstep(0.0, float(g.flat_at), p))
	if p > float(g.heel_rises_at):
		pitch = -deg_to_rad(float(g.toe_off_deg)) * pow((p - float(g.heel_rises_at)) / (float(g.stance) - float(g.heel_rises_at)), 1.7)
	var sk: Skeleton3D = man.sk
	var ankle: Vector3 = sk.get_bone_global_rest(man.b[side + "Foot"]).origin
	var ball: float = (sk.get_bone_global_rest(man.b[side + "ToeBase"]).origin - ankle).dot(man.fwd) * man.unit
	var pivot: float = ball if pitch < 0.0 else -0.05
	var high: float = (ankle.dot(man.up) - float(man.ground)) * man.unit
	var x: float = float(g.ahead) - float(g.stride) * p + pivot - pivot * cos(pitch) - high * sin(pitch)
	# on a flight the tread he steps on is one riser up as he lands (climbing), or level with him (going down: the top tread is the landing)
	var tread: float = maxf(float(g.rise), 0.0) * 0.5 - float(g.rise) * p
	return Vector3(x, tread - pivot * sin(pitch) + high * cos(pitch), pitch)


## The highest the hips can ride with neither knee under its least bend, and (on the level) the foot placement that lets them ride highest.
static func _set_hip_height(man: Dictionary, g: Dictionary) -> void:
	var tries: Array = [float(g.ahead)]
	if float(g.ahead) < 0.0:
		tries = range(16, 32).map(func(k: int) -> float: return float(g.stride) * k * 0.01)
	var best: float = -INF
	var place: float = 0.0
	for t in tries:
		g.ahead = t
		var ride: float = INF
		for i in 40:
			for side in ["Left", "Right"]:
				var p: float = fposmod(i / 40.0 + (0.5 if side == "Right" else 0.0), 1.0)
				var at: Vector3 = boot(man, g, side, p)
				var reach: float = _reach(man, side, float(g.least_knee_deg))
				var out: float = _inset(man, g, side)
				ride = minf(ride, at.y + sqrt(maxf(0.0001, reach * reach - pow(at.x - _hip_x(man, side), 2.0) - out * out)) - _bob(g, i / 40.0))
		if ride > best:
			best = ride
			place = t
	g.ahead = place
	g["ride"] = best


static func _bob(g: Dictionary, phase: float) -> float:
	return -float(g.hip_bob_m) * cos((phase - 0.05) * TAU * 2.0)


static func _reach(man: Dictionary, side: String, bend_deg: float) -> float:
	var sk: Skeleton3D = man.sk
	var a: float = sk.get_bone_rest(man.b[side + "Leg"]).origin.length() * man.unit
	var b: float = sk.get_bone_rest(man.b[side + "Foot"]).origin.length() * man.unit
	return sqrt(a * a + b * b + 2.0 * a * b * cos(deg_to_rad(bend_deg)))


static func _hip_x(man: Dictionary, side: String) -> float:
	return (man.sk as Skeleton3D).get_bone_global_rest(man.b[side + "UpLeg"]).origin.dot(man.fwd) * man.unit


## Sideways distance from a hip to where its ankle walks.
static func _inset(man: Dictionary, g: Dictionary, side: String) -> float:
	var sk: Skeleton3D = man.sk
	return (sk.get_bone_global_rest(man.b[side + "Foot"]).origin.dot(man.right) * float(g.step_width)
		- sk.get_bone_global_rest(man.b[side + "UpLeg"]).origin.dot(man.right)) * man.unit


static func solve(man: Dictionary, pose: Dictionary, g: Dictionary, phase: float, carrying: bool) -> Dictionary:
	var sk: Skeleton3D = man.sk
	var b: Dictionary = man.b
	var up: Vector3 = man.up
	var fwd: Vector3 = man.fwd
	var right: Vector3 = man.right
	var rot: Dictionary = pose.duplicate()
	var beat: float = cos(phase * TAU)                      # 1 as the left heel lands, -1 as the right does
	var hip_rest: Vector3 = sk.get_bone_rest(b.Hips).origin
	var thigh_up: float = sk.get_bone_global_rest(b.LeftUpLeg).origin.dot(up)
	var hp: Vector3 = hip_rest + up * ((float(g.ride) + _bob(g, phase)) / man.unit + float(man.ground) - thigh_up)
	hp += right * float(g.hip_sway_m) * cos((phase - 0.8) * TAU) / man.unit
	var G: Callable = func(i: int) -> Transform3D: return SOLVE._global(sk, i, rot, hp, b.Hips)
	var turn: float = deg_to_rad(float(g.pelvis_turn_deg)) * beat
	var chest: float = deg_to_rad(float(g.chest_turn_deg)) * beat * (0.4 if carrying else 1.0)
	SOLVE._rotate_global(sk, b.Hips, rot, G, up, -turn)
	SOLVE._rotate_global(sk, b.Spine, rot, G, up, chest)
	SOLVE._tilt(sk, b.Spine, rot, G, right, deg_to_rad(float(g.lean_deg)))
	SOLVE._rotate_global(sk, b.Head, rot, G, up, turn - chest)
	for side in ["Left", "Right"]:
		var p: float = fposmod(phase + (0.5 if side == "Right" else 0.0), 1.0)
		var at: Vector3 = boot(man, g, side, p)
		var foot_rest: Transform3D = sk.get_bone_global_rest(b[side + "Foot"])
		var target: Vector3 = fwd * at.x / man.unit + up * (at.y / man.unit + float(man.ground)) + right * foot_rest.origin.dot(right) * float(g.step_width)
		var hip: Vector3 = (G.call(b[side + "UpLeg"]) as Transform3D).origin
		var knee: Vector3 = SOLVE._two_bone(hip, target, sk.get_bone_rest(b[side + "Leg"]).origin.length(),
			sk.get_bone_rest(b[side + "Foot"]).origin.length(), hip + fwd * 10.0 / man.unit)
		SOLVE._aim(sk, b[side + "UpLeg"], rot, G, knee - hip)
		SOLVE._aim(sk, b[side + "Leg"], rot, G, target - (G.call(b[side + "Leg"]) as Transform3D).origin)
		_set_global(sk, b[side + "Foot"], rot, G, Basis(right, at.z) * foot_rest.basis)
		# the toes stay on the ground while the heel comes up over them
		if at.z < 0.0 and p < float(g.stance): _set_global(sk, b[side + "ToeBase"], rot, G, sk.get_bone_global_rest(b[side + "ToeBase"]).basis)
		elif p >= float(g.stance):
			var ease_back: float = 1.0 - smoothstep(0.0, 0.35, (p - float(g.stance)) / (1.0 - float(g.stance)))
			_set_global(sk, b[side + "ToeBase"], rot, G, Basis(right, at.z * (1.0 - ease_back)) * sk.get_bone_global_rest(b[side + "ToeBase"]).basis)
		if not carrying:
			var forward: float = -beat if side == "Left" else beat
			SOLVE._rotate_global(sk, b[side + "Arm"], rot, G, right, deg_to_rad(float(g.arm_swing_deg)) * forward)
			SOLVE._rotate_global(sk, b[side + "ForeArm"], rot, G, right, deg_to_rad(float(g.elbow_deg)) * (1.0 + 0.6 * forward))
	return {"rot": rot, "hips": hp}


static func _set_global(sk: Skeleton3D, i: int, rot: Dictionary, G: Callable, want: Basis) -> void:
	rot[i] = ((G.call(sk.get_bone_parent(i)) as Transform3D).basis.inverse() * want).orthonormalized().get_rotation_quaternion()
