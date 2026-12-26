class_name Ep2BullGait
extends RefCounted
## Inferno's walk and run with his boots on the floor. The library clips were made for another body: on his they tilt the feet and ride too
## low. The walk keeps the clip's upper body and gets legs solved on his own rig (Ep2StrideWalk); the run is lifted onto its lowest boot.
const SOLVE := Ep2StrideWalk.SOLVE
const HEEL_M := {"Left": 0.01, "Right": 0.10}        # how far each heel reaches behind the ankle (measured on the model)
const TIP_M := {"Left": 0.59, "Right": 0.48}         # and each toe cap ahead of it
const WALK := {"samples": 32, "stance": 0.62, "step_width": 0.85, "least_knee_deg": 7.0, "strike_deg": 12.0, "flat_at": 0.12,
	"heel_rises_at": 0.36, "toe_off_deg": 34.0, "swing_lift_m": 0.10, "hip_bob_m": 0.03, "hip_sway_m": 0.03, "pelvis_turn_deg": 5.0,
	"chest_turn_deg": 0.0, "lean_deg": 0.0, "arm_swing_deg": 0.0, "elbow_deg": 0.0, "rise": 0.0, "ahead": -1.0, "level_toes": true}
const SOLE_UP_M := 0.012                             # the sole sags this much, on average, as the shin leans over it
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
		clips["run"] = _run(man, lib.get_animation("run"))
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
		"ground": (inv * bull.global_position).dot(up), "heel": HEEL_M}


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


## Phase (0..1) of `clip` at which the left foot is furthest ahead: where a solved stride begins.
static func _strike_phase(man: Dictionary, clip: Animation) -> float:
	var sk: Skeleton3D = man.sk
	var best: float = -INF
	var at: float = 0.0
	for i in 32:
		var rot: Dictionary = _pose_at(sk, clip, clip.length * i / 32.0)
		var hp: Vector3 = _hips_at(sk, clip, clip.length * i / 32.0)
		var x: float = (SOLVE._global(sk, man.b.LeftFoot, rot, hp, man.b.Hips).origin - SOLVE._global(sk, man.b.RightFoot, rot, hp, man.b.Hips).origin).dot(man.fwd)
		if x > best:
			best = x
			at = i / 32.0
	return at


static func _walk(bull: Ep2Actor, man: Dictionary, clip: Animation) -> Animation:
	var sk: Skeleton3D = man.sk
	var g: Dictionary = WALK.duplicate()
	g["stride"] = bull.natural_mps * clip.length        # what he covers in one cycle, so a planted boot stays put
	g["seconds"] = clip.length
	Ep2StrideWalk._set_hip_height(man, g)
	var from: float = _strike_phase(man, clip)
	var rows: Array = []
	for i in int(g.samples):
		var phase: float = float(i) / int(g.samples)
		var pose: Dictionary = _pose_at(sk, clip, fposmod(phase + from, 1.0) * clip.length)
		for n in man.b:
			if n != "Spine" and n != "Head":
				pose[man.b[n]] = sk.get_bone_rest(man.b[n]).basis.get_rotation_quaternion()
		var row: Dictionary = Ep2StrideWalk.solve(man, pose, g, phase, true)
		row.hips += (man.up as Vector3) * SOLE_UP_M / float(man.unit)
		rows.append(row)
	return _bake(bull, clip, rows)


## The run as it is, with only his hips raised.
static func _run(man: Dictionary, clip: Animation) -> Animation:
	var sk: Skeleton3D = man.sk
	var out: Animation = clip.duplicate(true)
	for track in out.get_track_count():
		if out.track_get_type(track) != Animation.TYPE_POSITION_3D or not str(out.track_get_path(track)).ends_with(":Hips"):
			continue
		for key in out.track_get_key_count(track):
			var hips: Vector3 = out.track_get_key_value(track, key)
			var low: float = _lowest(man, _pose_at(sk, clip, out.track_get_key_time(track, key)), hips)
			out.track_set_key_value(track, key, hips + (man.up as Vector3) * maxf(-low, RUN_LIFT_MIN) / float(man.unit))
	return out


## Height (m) of the lowest heel, ball or toe cap over the floor.
static func _lowest(man: Dictionary, rot: Dictionary, hp: Vector3) -> float:
	var sk: Skeleton3D = man.sk
	var low: float = INF
	for side in ["Left", "Right"]:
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


static func _bake(bull: Ep2Actor, clip: Animation, rows: Array) -> Animation:
	var sk: Skeleton3D = bull.skeleton
	var out := Animation.new()
	out.length = clip.length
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
