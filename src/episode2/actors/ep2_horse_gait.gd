extends RefCounted
## Every horse's legs at every pace: picks stand / walk / long walk / trot / gallop by real ground speed and plays it at the rate that
## keeps the planted hooves still on the ground. The long walk, trot and gallop are built from the horse's own standing pose.
## Preloaded by its users (no class_name), so a stale class cache never matters.
const CLIP := "horse_run"
const STRIDE := "horse_stride"
const TROT := "horse_trot"
const WALK_MPS := Ep2HorseFrame.WALK_MPS     # m/s horse_walk covers at speed_scale 1
const STRIDE_FROM := 1.1                     # m/s: over this he lengthens his walk
const TROT_FROM := 2.5
const RUN_FROM := 4.8                        # m/s: over it he gallops
const HOLD := 0.35                           # m/s he must drop under a change of gait before he goes back
const MOVING := 0.05                         # m/s: under this he stands
## reach: m the planted hoof travels either side of its shoulder or hip. duty: share of the stride it is on the ground.
## rise: m each end of the body goes up over its planted leg and down between. lift: m a hoof is picked up. at: each leg's mid-stance.
const GAITS: Dictionary = {
	STRIDE: {"cycle": 0.78, "reach": 0.36, "duty": 0.62, "rise": 0.026, "lift": 0.09, "nod": 0.05,
		"at": {"HL": 0.0, "FL": 0.25, "HR": 0.5, "FR": 0.75}},
	TROT: {"cycle": 0.58, "reach": 0.38, "duty": 0.40, "rise": 0.030, "lift": 0.16, "nod": 0.015,
		"at": {"HL": 0.0, "FR": 0.0, "HR": 0.5, "FL": 0.5}},
	CLIP: {"cycle": 0.52, "reach": 0.43, "duty": 0.21, "rise": 0.045, "lift": 0.30, "nod": 0.085,
		"at": {"HL": 0.5, "HR": 0.37, "FR": 0.98, "FL": 0.85}},
}
const KEYS := 32
const SADDLE_AT := Vector3(-0.15, 1.28, 0.0) # the seat on the standing horse, in the rig's own axes (it faces +X)
const SUSPEND_AT := 0.18                     # where in the gallop all four are gathered under him, off the ground

## Built once per source scene's skeleton layout, shared by every horse.
static var _clips: Dictionary = {}
static var _clip_path: String = ""
## Clip -> (rise, pitch) of the saddle at each key of the stride, read off the horse's own back.
static var _saddle: Dictionary = {}


## Adds the built gaits to this horse's player. True when they are there afterwards.
static func install(anim: AnimationPlayer) -> bool:
	if anim == null:
		return false
	if anim.has_animation("gait/" + CLIP):
		return true
	var root: Node = anim.get_node_or_null(anim.root_node)
	if root == null or not anim.has_animation("horse_stand"):
		return false
	var skel: Skeleton3D = null
	for node in root.find_children("*", "Skeleton3D", true, false):
		skel = node
		break
	if skel == null or ["root", "FL_ho", "FR_ho", "HL_ho", "HR_ho"].any(func(b: String) -> bool: return skel.find_bone(b) < 0):
		return false
	var path: String = str(root.get_path_to(skel))
	if _clips.is_empty() or _clip_path != path:
		_clips = {}
		_saddle = {}
		_clip_path = path
		var base: Array[Transform3D] = _standing(anim.get_animation("horse_stand"), skel, path)
		for id in GAITS:
			_clips[id] = _build(id, base, skel, path)
	var lib := AnimationLibrary.new()
	for id in _clips:
		lib.add_animation(id, _clips[id])
	if anim.has_animation_library("gait"):
		anim.stop(true)                 # it may be playing a clip of the library that goes
		anim.remove_animation_library("gait")
	anim.add_animation_library("gait", lib)
	return anim.has_animation("gait/" + CLIP)


## m/s a clip's planted hooves cover at speed_scale 1.
static func covers(clip: String) -> float:
	var id: String = clip.trim_prefix("gait/")
	if GAITS.has(id):
		var g: Dictionary = GAITS[id]
		return 2.0 * float(g["reach"]) / (float(g["duty"]) * float(g["cycle"]))
	return WALK_MPS


## True for the clips a horse travels in.
static func is_travelling(clip: String) -> bool:
	return clip.trim_prefix("gait/") in ["horse_walk", STRIDE, TROT, CLIP]


## The clip for `speed` m/s. `now` is the clip playing: a little hysteresis keeps a horse at a change of gait from flickering.
static func clip_for(speed: float, now: String = "") -> String:
	if speed <= MOVING:
		return "horse_stand"
	var order: Array = ["horse_walk", "gait/" + STRIDE, "gait/" + TROT, "gait/" + CLIP]
	var from: Array = [0.0, STRIDE_FROM, TROT_FROM, RUN_FROM]
	var was: int = order.find(now)
	var pick: int = 0
	for i in range(1, order.size()):
		if speed >= float(from[i]) - (HOLD if was >= i else 0.0):
			pick = i
	return order[pick]


## Picks and paces the clip for a horse really moving at `speed` m/s. Returns the stride phase 0..1.
static func drive(anim: AnimationPlayer, speed: float, blend: float = 0.28) -> float:
	if anim == null:
		return 0.0
	install(anim)
	var want: String = clip_for(speed, anim.current_animation)
	if not anim.has_animation(want):
		want = "horse_walk" if speed > MOVING else "horse_stand"
	if not anim.has_animation(want):
		return 0.0
	if anim.current_animation != want or not anim.is_playing():
		anim.play(want, blend)
	anim.speed_scale = clampf(speed / covers(want), 0.1, 1.7) if speed > MOVING else 1.0
	return phase(anim)


static func phase(anim: AnimationPlayer) -> float:
	if anim == null or not anim.is_playing() or anim.current_animation_length <= 0.0:
		return 0.0
	return anim.current_animation_position / anim.current_animation_length


static func is_galloping(anim: AnimationPlayer) -> bool:
	return anim != null and anim.is_playing() and anim.current_animation == "gait/" + CLIP


## How far the saddle has risen (m) and how far the rider rocks forward (rad) at this moment: he moves WITH the horse.
static func seat(anim: AnimationPlayer) -> Vector2:
	if anim == null or not anim.is_playing():
		return Vector2.ZERO
	var id: String = anim.current_animation.trim_prefix("gait/")
	if not _saddle.has(id):
		return Vector2.ZERO
	var saddle: Array = _saddle[id]
	var rock: float = 0.14 + 0.06 * sin(TAU * (phase(anim) - SUSPEND_AT) + 0.5) if id == CLIP else 0.03
	var keys: int = saddle.size()
	var k: float = fposmod(phase(anim), 1.0) * float(keys)
	var now: Vector2 = (saddle[int(k) % keys] as Vector2).lerp(saddle[(int(k) + 1) % keys], k - floorf(k))
	return Vector2(now.x, rock + now.y)


## The standing pose: every bone's own local transform at the first frame of horse_stand.
static func _standing(stand: Animation, skel: Skeleton3D, path: String) -> Array[Transform3D]:
	var base: Array[Transform3D] = []
	for b in skel.get_bone_count():
		var rest: Transform3D = skel.get_bone_rest(b)
		var q: Quaternion = rest.basis.get_rotation_quaternion()
		var p: Vector3 = rest.origin
		var np := NodePath("%s:%s" % [path, skel.get_bone_name(b)])
		var rt: int = stand.find_track(np, Animation.TYPE_ROTATION_3D)
		if rt >= 0:
			q = stand.rotation_track_interpolate(rt, 0.0)
		var pt: int = stand.find_track(np, Animation.TYPE_POSITION_3D)
		if pt >= 0:
			p = stand.position_track_interpolate(pt, 0.0)
		base.append(Transform3D(Basis(q), p))
	return base


## Turns a bone about the horse's own left-right axis (the rig faces +X, so that is Z). + swings a leg back.
static func _bend(skel: Skeleton3D, base: Array[Transform3D], pose: Array[Transform3D], bone: String, angle: float) -> void:
	var i: int = skel.find_bone(bone)
	if i >= 0:
		var axis: Vector3 = (_global(skel, base, i).basis.inverse() * Vector3(0, 0, -1)).normalized()
		pose[i] = Transform3D(base[i].basis * Basis(axis, angle), pose[i].origin)


## One gait. On the ground a hoof moves straight back at one speed; in the air it swings forward and lands at that speed.
static func _build(id: String, base: Array[Transform3D], skel: Skeleton3D, path: String) -> Animation:
	var g: Dictionary = GAITS[id]
	var out := Animation.new()
	out.length = float(g["cycle"])
	out.loop_mode = Animation.LOOP_LINEAR
	for b in skel.get_bone_count():
		out.track_set_path(out.add_track(Animation.TYPE_ROTATION_3D), NodePath("%s:%s" % [path, skel.get_bone_name(b)]))
	var root_pos: int = out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(root_pos, NodePath("%s:root" % path))
	var root: int = skel.find_bone("root")
	var parent: int = skel.get_bone_parent(root)
	var up: Vector3 = Vector3.UP if parent < 0 else _global(skel, base, parent).basis.inverse() * Vector3.UP
	var spine: int = maxi(skel.find_bone("spine"), root)
	var stood: Transform3D = _global(skel, base, spine)
	var saddle: Array = []
	var sink: float = 0.0
	for tries in 3:                                     # the body rides just low enough for every planted hoof to reach the ground
		var short: float = 0.0
		for k in KEYS:
			var u: float = float(k) / float(KEYS)
			var pose: Array[Transform3D] = base.duplicate()
			_carry_body(skel, base, pose, up, u, sink, g)
			for leg in g["at"]:
				short = maxf(short, _step_leg(skel, base, pose, str(leg), _from_mid(u, g, str(leg)), g))
		sink += short
	for k in KEYS + 1:
		var u: float = float(k % KEYS) / float(KEYS)
		var pose: Array[Transform3D] = base.duplicate()
		_carry_body(skel, base, pose, up, u, sink, g)
		_carry_head(skel, base, pose, u, id == CLIP, float(g["nod"]))
		for leg in g["at"]:
			_step_leg(skel, base, pose, str(leg), _from_mid(u, g, str(leg)), g)
		var at: float = float(g["cycle"]) * float(k) / float(KEYS)
		for b in skel.get_bone_count():
			out.rotation_track_insert_key(b, at, pose[b].basis.get_rotation_quaternion())
		out.position_track_insert_key(root_pos, at, pose[root].origin)
		if k < KEYS:
			var moved: Transform3D = _global(skel, pose, spine) * stood.affine_inverse()
			saddle.append(Vector2((moved * SADDLE_AT).y - SADDLE_AT.y, -moved.basis.get_euler().z))
	_saddle[id] = saddle
	return out


## Strides since `leg` was in the middle of its time on the ground (-0.5 .. 0.5).
static func _from_mid(u: float, g: Dictionary, leg: String) -> float:
	return fposmod(u - float(g["at"][leg]) + 0.5, 1.0) - 0.5


## The body at `u` of the stride, `sink` m under its standing height: the shoulders rise over each planted foreleg, the hips over each
## planted hind leg, so a leg that carries him is nearly straight.
static func _carry_body(skel: Skeleton3D, base: Array[Transform3D], pose: Array[Transform3D], up: Vector3, u: float, sink: float, g: Dictionary) -> void:
	var root: int = skel.find_bone("root")
	if g["duty"] < 0.3:                                 # a gallop: one leap a stride, rocking from his hind legs onto his forelegs
		pose[root].origin += up * (float(g["rise"]) * cos(TAU * (u - SUSPEND_AT)) - sink)
		_bend(skel, base, pose, "root", 0.055 * sin(TAU * u + 0.6))
		_bend(skel, base, pose, "spine", 0.045 * sin(TAU * u + 2.2))
		return
	var at: float = _global(skel, base, root).origin.x
	var fore: float = _global(skel, base, skel.find_bone("FL_up")).origin.x
	var hind: float = _global(skel, base, skel.find_bone("HL_up")).origin.x
	var y_fore: float = float(g["rise"]) * cos(2.0 * TAU * _from_mid(u, g, "FL"))
	var y_hind: float = float(g["rise"]) * cos(2.0 * TAU * _from_mid(u, g, "HL"))
	var slope: float = (y_fore - y_hind) / (fore - hind)
	pose[root].origin += up * (y_fore - slope * (fore - at) - sink)
	_bend(skel, base, pose, "root", -slope)


## His neck, head and tail at `u` of the stride: a nod at each step, or stretched out with the tail streaming at a gallop.
static func _carry_head(skel: Skeleton3D, base: Array[Transform3D], pose: Array[Transform3D], u: float, gallop: bool, nod: float) -> void:
	var t: float = TAU * u if gallop else 2.0 * TAU * u
	var bend: Dictionary = {"neck1": 0.20 + nod * sin(t + 3.4), "neck2": 0.05 * sin(t + 3.9), "head": -0.10 + 0.05 * sin(t + 4.4),
		"tail1": 0.24 + 0.08 * sin(t), "tail2": 0.10 + 0.12 * sin(t - 0.9)} if gallop else {"neck1": 0.06 + nod * sin(t + 0.8),
		"neck2": nod * 0.5 * sin(t + 0.3), "head": -0.04 - nod * 0.6 * sin(t), "tail1": 0.08 + 0.05 * sin(TAU * u), "tail2": 0.06 * sin(TAU * u - 0.9)}
	for bone in bend:
		_bend(skel, base, pose, str(bone), float(bend[bone]))


## Poses one leg `t` strides after its mid-stance (-0.5 .. 0.5): the hoof goes where the gait wants it and the leg is solved onto it.
## Returns how far (m) a planted hoof is out of the leg's reach.
static func _step_leg(skel: Skeleton3D, base: Array[Transform3D], pose: Array[Transform3D], leg: String, t: float, g: Dictionary) -> float:
	var hip: Vector2 = _side(_global(skel, pose, skel.find_bone(leg + "_up")).origin)
	var b_hip: Vector2 = _side(_global(skel, base, skel.find_bone(leg + "_up")).origin)
	var b_knee: Vector2 = _side(_global(skel, base, skel.find_bone(leg + "_lo")).origin)
	var b_heel: Vector2 = _side(_global(skel, base, skel.find_bone(leg + "_ho")).origin)
	var fore: bool = leg.begins_with("F")
	var reach: float = float(g["reach"])
	var half: float = float(g["duty"]) * 0.5
	var sole := Vector2(-reach * t / half, 0.0)
	var fold: float = 0.0
	if absf(t) > half:
		var air: float = 1.0 - 2.0 * half
		var s: float = fposmod(t - half, 1.0) / air        # 0 as it leaves the ground behind him, 1 as it lands in front
		var pull: float = maxf(-reach / half * air, -1.3)  # leaves and lands at the ground's own speed
		sole.x = lerpf(-reach, reach, s * s * (3.0 - 2.0 * s)) + pull * (s * (1.0 - s) * (1.0 - s) - s * s * (1.0 - s))
		fold = sin(PI * s)
		sole.y = float(g["lift"]) * fold * fold
	sole.x += b_hip.x
	# the pastern leans with the leg on the ground and tucks back in the air
	var pastern: float = atan2(hip.x - sole.x, hip.y - sole.y) * 0.7 + (0.9 if fore else 0.7) * fold
	var heel: Vector2 = sole + Vector2(0.0, b_heel.y).rotated(-pastern)
	var a: float = b_hip.distance_to(b_knee)
	var b: float = b_knee.distance_to(b_heel)
	var to: Vector2 = heel - hip
	var d: float = clampf(to.length(), absf(a - b) + 0.01, a + b - 0.0005)
	var open: float = acos(clampf((a * a + d * d - b * b) / (2.0 * a * d), -1.0, 1.0)) * (1.0 if fore else -1.0)
	var thigh: Vector2 = to.normalized().rotated(open) * a          # a knee bends forward, a hock back
	var shin: Vector2 = hip + to.normalized() * d - (hip + thigh)
	var turn_up: float = (b_knee - b_hip).angle_to(thigh)
	var turn_lo: float = (b_heel - b_knee).angle_to(shin)
	var root: int = skel.find_bone("root")
	var pitched: Basis = _global(skel, pose, root).basis * _global(skel, base, root).basis.inverse()
	_bend(skel, base, pose, leg + "_up", atan2(pitched.x.y, pitched.x.x) - turn_up)          # the body's own pitch already turns the leg
	_bend(skel, base, pose, leg + "_lo", -(turn_lo - turn_up))
	_bend(skel, base, pose, leg + "_ho", pastern + turn_lo)
	return maxf(0.0, to.length() - (a + b) * 0.997) if absf(t) <= half else 0.0


static func _side(p: Vector3) -> Vector2:
	return Vector2(p.x, p.y)


static func _global(skel: Skeleton3D, pose: Array[Transform3D], bone: int) -> Transform3D:
	var t: Transform3D = pose[bone]
	var p: int = skel.get_bone_parent(bone)
	while p >= 0:
		t = pose[p] * t
		p = skel.get_bone_parent(p)
	return t
