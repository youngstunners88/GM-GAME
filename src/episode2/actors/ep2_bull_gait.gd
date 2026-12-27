class_name Ep2BullGait
extends RefCounted
## Inferno's own walk and run clips with his boots on the floor. The clips were made for another body: on his they point the boots down and
## ride too low. The walk keeps the clip's stride, knees, heel kick and upper body; only a boot that carries him is levelled and held still on
## the ground. The run is lifted onto its lowest boot.
const SOLVE := Ep2StrideWalk.SOLVE
const HEEL_M := {"Left": 0.01, "Right": 0.10}        # how far each heel reaches behind the ankle (measured on the model)
const TIP_M := {"Left": 0.59, "Right": 0.48}         # and each toe cap ahead of it
const WALK_SAMPLES := 48
const WALK_REACH := 1.0                              # his stride against the clip's; the rest of the difference in ground speed goes to the tempo
const SOLE_UP_M := 0.015                             # the sole sags this much, on average, as the shin leans over it
const CLEAR_M := 0.03
const LEAST_KNEE_DEG := 7.0
const EASE_PHASE := 0.10                             # share of a cycle over which a boot passes between the clip and the floor
const RUN_LIFT_MIN := 0.15                           # the lift between footfalls: near the lift at them, so his height does not jerk


## Replaces "walk" and "run" in the clip library every Inferno shares. Call once he is in the tree, before his first play().
static func install(bull: Ep2Actor) -> bool:
	if bull == null or bull.anim == null or bull.skeleton == null or not bull.is_inside_tree():
		return false
	var lib: AnimationLibrary = bull.anim.get_animation_library("")
	if lib == null or lib.has_meta("bull_gait"):
		return lib != null
	var man: Dictionary = _measure(bull)
	if man.is_empty() or not lib.has_animation("walk"):
		return false
	var clips: Dictionary = {"walk": _walk(bull, man, lib.get_animation("walk"))}
	if lib.has_animation("run"):
		clips["run"] = _lifted(man, lib.get_animation("run"), RUN_LIFT_MIN)
	bull.anim.stop()
	Ep2TownFolk.put_clips(lib, clips)
	lib.set_meta("bull_gait", true)
	bull.skeleton.reset_bone_poses()
	return true


static func _measure(bull: Ep2Actor) -> Dictionary:
	var sk: Skeleton3D = bull.skeleton
	var bones: Dictionary = {}
	for n in ["Hips", "Spine", "Head", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]:
		bones[n] = sk.find_bone(n)
		if bones[n] < 0:
			return {}
	var inv: Transform3D = sk.global_transform.affine_inverse()
	var up: Vector3 = (inv.basis * Vector3.UP).normalized()
	var fwd: Vector3 = (inv.basis * bull.global_basis.z).normalized()
	return {"sk": sk, "b": bones, "up": up, "fwd": fwd, "right": fwd.cross(up).normalized(), "unit": sk.global_basis.get_scale().y,
		"ground": (inv * bull.global_position).dot(up), "hip_x": sk.get_bone_global_rest(bones.Hips).origin.dot(fwd)}


## His bones as `clip` poses them at `t`.
static func _pose_at(sk: Skeleton3D, clip: Animation, t: float) -> Dictionary:
	var out: Dictionary = {}
	for b in sk.get_bone_count():
		out[b] = sk.get_bone_rest(b).basis.get_rotation_quaternion()
	for track in clip.get_track_count():
		if clip.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			var b: int = sk.find_bone(str(clip.track_get_path(track)).get_slice(":", 1))
			if b >= 0:
				out[b] = clip.rotation_track_interpolate(track, t)
	return out


static func _hips_at(sk: Skeleton3D, clip: Animation, t: float) -> Vector3:
	for track in clip.get_track_count():
		if clip.track_get_type(track) == Animation.TYPE_POSITION_3D and str(clip.track_get_path(track)).ends_with(":Hips"):
			return clip.position_track_interpolate(track, t)
	return sk.get_bone_rest(sk.find_bone("Hips")).origin


## The angle (rad, toes up positive) of a boot or toe cap, and its heading.
static func _pitch_yaw(man: Dictionary, bone: int, rot: Dictionary, hp: Vector3) -> Vector2:
	var sk: Skeleton3D = man.sk
	var ahead: Vector3 = SOLVE._global(sk, bone, rot, hp, man.b.Hips).basis.orthonormalized() * sk.get_bone_global_rest(bone).basis.orthonormalized().inverse() * (man.fwd as Vector3)
	return Vector2(asin(clampf(ahead.dot(man.up), -1.0, 1.0)), atan2(ahead.dot(man.right), ahead.dot(man.fwd)))


## One boot through the clip: when it lands and leaves (phases), how far the clip points it down, and its speed over the ground.
static func _step_of(man: Dictionary, clip: Animation, side: String) -> Dictionary:
	var n: int = WALK_SAMPLES
	var x: Array = []
	var pitch: Array = []
	for i in n:
		var t: float = clip.length * i / n
		var rot: Dictionary = _pose_at(man.sk, clip, t)
		var hp: Vector3 = _hips_at(man.sk, clip, t)
		x.append(SOLVE._global(man.sk, man.b[side + "Foot"], rot, hp, man.b.Hips).origin.dot(man.fwd) * float(man.unit))
		pitch.append(_pitch_yaw(man, man.b[side + "Foot"], rot, hp).x)
	var land: int = x.find(x.max()) + 2
	var leave: int = x.find(x.min())
	while leave < land: leave += n
	var mid: Array = range(land + (leave - land) / 3, land + (leave - land) * 2 / 3 + 1)
	var down: float = 0.0
	for i in mid: down += float(pitch[i % n]) / mid.size()
	var pace: float = (float(x[mid[0] % n]) - float(x[mid[-1] % n])) / (float(mid.size() - 1) / n * clip.length)
	return {"land": float(land) / n, "span": float(leave - land) / n, "down": down, "pace": pace}


## Ankle (ahead, up; m) over the point a boot at `pitch` stands on, and how far that point is ahead of the ankle's rest place.
static func _stand(man: Dictionary, side: String, pitch: float) -> Vector2:
	var sk: Skeleton3D = man.sk
	var ankle: Vector3 = sk.get_bone_global_rest(man.b[side + "Foot"]).origin
	var ball: float = (sk.get_bone_global_rest(man.b[side + "ToeBase"]).origin - ankle).dot(man.fwd) * float(man.unit)
	var pivot: float = ball if pitch < 0.0 else -float(HEEL_M[side])
	var high: float = (ankle.dot(man.up) - float(man.ground)) * float(man.unit)
	return Vector2(pivot - pivot * cos(pitch) - high * sin(pitch), high * cos(pitch) - pivot * sin(pitch))


static func _walk(bull: Ep2Actor, man: Dictionary, clip: Animation) -> Animation:
	var sk: Skeleton3D = man.sk
	var unit: float = float(man.unit)
	var up: Vector3 = man.up
	var fwd: Vector3 = man.fwd
	var right: Vector3 = man.right
	var steps: Dictionary = {"Left": _step_of(man, clip, "Left"), "Right": _step_of(man, clip, "Right")}
	var seconds: float = clip.length * (float(steps.Left.pace) + float(steps.Right.pace)) * 0.5 * WALK_REACH / bull.natural_mps
	var travel: float = bull.natural_mps * seconds
	var frames: Array = []
	var lift: float = INF
	for i in WALK_SAMPLES:
		var phase: float = float(i) / WALK_SAMPLES
		var pose: Dictionary = _pose_at(sk, clip, phase * clip.length)
		var hp: Vector3 = _hips_at(sk, clip, phase * clip.length)
		var frame: Dictionary = {"pose": pose, "hips": hp}
		for side in steps:
			var step: Dictionary = steps[side]
			var p: float = fposmod(phase - float(step.land), 1.0)
			var middle: float = float(step.span) * 0.5
			var py: Vector2 = _pitch_yaw(man, man.b[side + "Foot"], pose, hp)
			var tilt: float = py.x - float(step.down)
			if p < float(step.span) and absf(tilt) < deg_to_rad(4.0): tilt = 0.0
			var there: Vector3 = _clip_ankle(man, clip, side, phase)
			there += fwd * (there.dot(fwd) - float(man.hip_x)) * (WALK_REACH - 1.0)
			frame[side] = {"p": p, "tilt": tilt, "yaw": py.y, "at": there,
				"off": _floor_offset(man, clip, side, step, p, tilt, there, travel, middle)}
			var hip: Vector3 = SOLVE._global(sk, man.b[side + "UpLeg"], pose, hp, man.b.Hips).origin
			var to: Vector3 = there + (frame[side].off as Vector3) - hip
			var flat: float = (to - up * to.dot(up)).length() * unit
			var reach: float = Ep2StrideWalk._reach(man, side, LEAST_KNEE_DEG)
			lift = minf(lift, to.dot(up) * unit + sqrt(maxf(0.0001, reach * reach - flat * flat)))
		frames.append(frame)
	var want: float = 0.0
	for side in steps:
		var at: Dictionary = frames[int(round((float(steps[side].land) + float(steps[side].span) * 0.5) * WALK_SAMPLES)) % WALK_SAMPLES][side]
		want += (at.off as Vector3).dot(up) * unit * 0.5
	lift = minf(lift, want)
	var rows: Array = []
	for frame in frames:
		rows.append(_plant(man, frame, steps, lift))
	return _bake(bull, seconds, rows)


static func _clip_ankle(man: Dictionary, clip: Animation, side: String, phase: float) -> Vector3:
	var t: float = fposmod(phase, 1.0) * clip.length
	return SOLVE._global(man.sk, man.b[side + "Foot"], _pose_at(man.sk, clip, t), _hips_at(man.sk, clip, t), man.b.Hips).origin


## What to add to the clip's ankle: on the floor, whatever holds the boot still on it; in the air, a smooth way from one such value to the next.
static func _floor_offset(man: Dictionary, clip: Animation, side: String, step: Dictionary, p: float, tilt: float, there: Vector3, travel: float, middle: float) -> Vector3:
	if p <= float(step.span):
		var anchor: Vector3 = _clip_ankle(man, clip, side, float(step.land) + middle)
		var from: float = anchor.dot(man.fwd) + (anchor.dot(man.fwd) - float(man.hip_x)) * (WALK_REACH - 1.0)
		var stand: Vector2 = _stand(man, side, tilt)
		var x: float = from + (stand.x + travel * (middle - p)) / float(man.unit)
		var y: float = float(man.ground) + (stand.y + SOLE_UP_M) / float(man.unit)
		return (man.fwd as Vector3) * (x - there.dot(man.fwd)) + (man.up as Vector3) * (y - there.dot(man.up)) \
			+ (man.right as Vector3) * (anchor - there).dot(man.right)
	var ends: Array = []
	for q in [float(step.span), 0.0]:
		var at: Vector3 = _clip_ankle(man, clip, side, float(step.land) + q)
		at += (man.fwd as Vector3) * (at.dot(man.fwd) - float(man.hip_x)) * (WALK_REACH - 1.0)
		var t: float = fposmod(float(step.land) + q, 1.0) * clip.length
		var bent: float = _pitch_yaw(man, man.b[side + "Foot"], _pose_at(man.sk, clip, t), _hips_at(man.sk, clip, t)).x - float(step.down)
		ends.append(_floor_offset(man, clip, side, step, q, bent, at, travel, middle))
	return (ends[0] as Vector3).lerp(ends[1], smoothstep(0.0, 1.0, (p - float(step.span)) / (1.0 - float(step.span))))


static func _plant(man: Dictionary, frame: Dictionary, steps: Dictionary, lift: float) -> Dictionary:
	var sk: Skeleton3D = man.sk
	var rot: Dictionary = (frame.pose as Dictionary).duplicate()
	var hp: Vector3 = (frame.hips as Vector3) + (man.up as Vector3) * lift / float(man.unit)
	var G: Callable = func(i: int) -> Transform3D: return SOLVE._global(sk, i, rot, hp, man.b.Hips)
	for side in steps:
		var foot: int = man.b[side + "Foot"]
		var toes: int = man.b[side + "ToeBase"]
		var at: Dictionary = frame[side]
		var span: float = float(steps[side].span)
		var boot: Basis = (G.call(foot) as Transform3D).basis.orthonormalized()
		var cap: Basis = (G.call(toes) as Transform3D).basis.orthonormalized()
		var hip: Vector3 = (G.call(man.b[side + "UpLeg"]) as Transform3D).origin
		var knee: Vector3 = (G.call(man.b[side + "Leg"]) as Transform3D).origin
		var target: Vector3 = (at.at as Vector3) + (at.off as Vector3)
		var bend: Vector3 = SOLVE._two_bone(hip, target, sk.get_bone_rest(man.b[side + "Leg"]).origin.length(),
			sk.get_bone_rest(foot).origin.length(), knee + (knee - hip).length() * (man.fwd as Vector3))
		SOLVE._aim(sk, man.b[side + "UpLeg"], rot, G, bend - hip)
		SOLVE._aim(sk, man.b[side + "Leg"], rot, G, target - (G.call(man.b[side + "Leg"]) as Transform3D).origin)
		var level := Basis(man.right, -float(steps[side].down))
		var p: float = at.p
		var held: float = 1.0 if p <= span else maxf(1.0 - smoothstep(0.0, EASE_PHASE, p - span), smoothstep(1.0 - EASE_PHASE, 1.0, p))
		var stood: Basis = Basis(man.right, at.tilt) * sk.get_bone_global_rest(foot).basis.orthonormalized()
		Ep2StrideWalk._set_global(sk, foot, rot, G, _between(level * boot, stood, held))
		var toe_tilt: float = 0.0 if p <= span and float(at.tilt) < 0.0 else float(at.tilt)
		var toe_stood: Basis = Basis(man.right, toe_tilt) * sk.get_bone_global_rest(toes).basis.orthonormalized()
		if p > span and p < 0.8: toe_stood = Basis(man.right, minf(0.0, float(at.tilt)) * smoothstep(0.0, EASE_PHASE, p - span)) * sk.get_bone_global_rest(toes).basis.orthonormalized()
		Ep2StrideWalk._set_global(sk, toes, rot, G, _between(level * cap, toe_stood, held))
		if p > span:                                      # his boots are long: in the air the toe comes up as far as it must to clear the floor
			var clear: float = CLEAR_M * sin(PI * (p - span) / (1.0 - span))
			var foot_now: Basis = (G.call(foot) as Transform3D).basis.orthonormalized()
			var toes_now: Basis = (G.call(toes) as Transform3D).basis.orthonormalized()
			var raised: float = 0.0
			while raised < 80.0 and _lowest(man, rot, hp, [side]) < clear:
				raised += 1.0
				var up_by := Basis(man.right, deg_to_rad(raised))
				Ep2StrideWalk._set_global(sk, foot, rot, G, up_by * foot_now)
				Ep2StrideWalk._set_global(sk, toes, rot, G, up_by * toes_now)
	return {"rot": rot, "hips": hp}


static func _between(a: Basis, b: Basis, k: float) -> Basis:
	return Basis(a.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), k))


## `clip` as it is, with only his hips raised onto his lowest boot, by `least` metres or more.
static func _lifted(man: Dictionary, clip: Animation, least: float) -> Animation:
	var sk: Skeleton3D = man.sk
	var out: Animation = clip.duplicate(true)
	for track in out.get_track_count():
		if out.track_get_type(track) != Animation.TYPE_POSITION_3D or not str(out.track_get_path(track)).ends_with(":Hips"):
			continue
		for key in out.track_get_key_count(track):
			var hips: Vector3 = out.track_get_key_value(track, key)
			var low: float = _lowest(man, _pose_at(sk, clip, out.track_get_key_time(track, key)), hips)
			out.track_set_key_value(track, key, hips + (man.up as Vector3) * maxf(-low, least) / float(man.unit))
	return out


## Height (m) of the lowest heel, ball or toe cap over the floor.
static func _lowest(man: Dictionary, rot: Dictionary, hp: Vector3, sides: Array = ["Left", "Right"]) -> float:
	var sk: Skeleton3D = man.sk
	var low: float = INF
	for side in sides:
		var ankle: Vector3 = sk.get_bone_global_rest(man.b[side + "Foot"]).origin
		var ball: Vector3 = sk.get_bone_global_rest(man.b[side + "ToeBase"]).origin
		for row in [["Foot", ankle, -float(HEEL_M[side])], ["Foot", ball, 0.0], ["ToeBase", ball, 0.0], ["ToeBase", ankle, float(TIP_M[side])]]:
			var p: Vector3 = row[1]
			p += (man.fwd as Vector3) * float(row[2]) / float(man.unit)
			p += (man.up as Vector3) * (float(man.ground) - p.dot(man.up))
			var b: int = man.b[side + row[0]]
			var now: Vector3 = SOLVE._global(sk, b, rot, hp, man.b.Hips) * sk.get_bone_global_rest(b).affine_inverse() * p
			low = minf(low, (now.dot(man.up) - float(man.ground)) * float(man.unit))
	return low


static func _bake(bull: Ep2Actor, seconds: float, rows: Array) -> Animation:
	var sk: Skeleton3D = bull.skeleton
	var out := Animation.new()
	out.length = seconds
	out.loop_mode = Animation.LOOP_LINEAR
	var path: String = str(bull.anim.get_node(bull.anim.root_node).get_path_to(sk))
	for b in sk.get_bone_count():
		out.track_set_path(out.add_track(Animation.TYPE_ROTATION_3D), NodePath("%s:%s" % [path, sk.get_bone_name(b)]))
	var travel: int = out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(travel, NodePath(path + ":Hips"))
	for i in rows.size() + 1:
		var row: Dictionary = rows[i % rows.size()]
		var t: float = out.length * i / rows.size()
		for b in sk.get_bone_count():
			out.rotation_track_insert_key(b, t, row.rot[b])
		out.position_track_insert_key(travel, t, row.hips)
	return out
