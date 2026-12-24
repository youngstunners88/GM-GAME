extends RefCounted
## Builds the ranch horse's gallop (`horse_run`) from its own standing pose and paces stand / walk / gallop by real ground speed.
## The body keeps a gentle rise and fall, set at the height where the hardest-planted hoof just meets the ground.
## Preloaded by its users (no class_name), so a stale class cache never matters.
const CLIP := "horse_run"
const CYCLE := 0.54                          # s: one stride
const RUN_SPEED := 8.4                       # m/s the stride covers at speed_scale 1
const RUN_FROM := 4.2                        # m/s: under this a horse walks (its own clip), over it it gallops
const KEYS := 18
const BODY_RISE := 0.045                     # m the body rises and falls either side of its middle height
const HOOF_SINK := 0.03                      # m a hoof may press into the ground at full weight
const SADDLE_AT := Vector3(-0.15, 1.28, 0.0) # the seat on the standing horse, in the rig's own axes (it faces +X)
const PHASE: Dictionary = {"HL": 0.0, "HR": 0.13, "FR": 0.52, "FL": 0.65}
const SUSPEND_AT := 0.30                     # where in the stride all four are gathered under him

## Built once per source scene's skeleton layout, shared by every horse.
static var _clip: Animation = null
static var _clip_path: String = ""
## (rise, pitch) of the saddle at each key of the stride, read off the horse's own back.
static var _saddle: Array[Vector2] = []


## Adds `horse_run` to this horse's player. True when the clip is there afterwards.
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
	if skel == null or skel.find_bone("root") < 0:
		return false
	var path: String = str(root.get_path_to(skel))
	if _clip == null or _clip_path != path:
		_clip = _build(anim.get_animation("horse_stand"), skel, path)
		_clip_path = path
	if _clip == null:
		return false
	var lib := AnimationLibrary.new()
	lib.add_animation(CLIP, _clip)
	if anim.has_animation_library("gait"):
		anim.stop(true)                 # it may be playing a clip of the library that goes
		anim.remove_animation_library("gait")
	anim.add_animation_library("gait", lib)
	return anim.has_animation("gait/" + CLIP)


## Picks and paces the clip for a horse really moving at `speed` m/s: stand, walk or gallop. Returns the stride phase 0..1.
static func drive(anim: AnimationPlayer, speed: float, walk_speed: float) -> float:
	if anim == null:
		return 0.0
	var run: String = "gait/" + CLIP
	var want: String = "horse_stand"
	var rate: float = 1.0
	# a little hysteresis, so a horse at the change of gait does not flicker between two clips
	var gallop_from: float = RUN_FROM - (0.7 if anim.current_animation == run else 0.0)
	if speed >= gallop_from and anim.has_animation(run):
		want = run
		rate = clampf(speed / RUN_SPEED, 0.72, 1.35)
	elif speed > 0.15:
		want = "horse_walk"
		rate = clampf(speed / walk_speed, 0.3, 2.2)
	if anim.current_animation != want or not anim.is_playing():
		if not anim.has_animation(want):
			return 0.0
		anim.play(want, 0.28)
	anim.speed_scale = rate
	return phase(anim)


static func phase(anim: AnimationPlayer) -> float:
	if anim == null or not anim.is_playing() or anim.current_animation_length <= 0.0:
		return 0.0
	return anim.current_animation_position / anim.current_animation_length


static func is_galloping(anim: AnimationPlayer) -> bool:
	return anim != null and anim.is_playing() and anim.current_animation == "gait/" + CLIP


## How far the saddle has risen (m) and how far the rider rocks forward (rad) at this phase of the gallop: he moves WITH the horse.
static func seat(at_phase: float) -> Vector2:
	var t: float = TAU * (at_phase - SUSPEND_AT)
	var rock: float = 0.14 + 0.06 * sin(t + 0.5)
	if _saddle.is_empty():
		return Vector2(0.0, rock)
	var k: float = fposmod(at_phase, 1.0) * float(KEYS)
	var now: Vector2 = _saddle[int(k) % KEYS].lerp(_saddle[(int(k) + 1) % KEYS], k - floorf(k))
	return Vector2(now.x, rock + now.y)


static func _build(stand: Animation, skel: Skeleton3D, path: String) -> Animation:
	# the standing pose: every bone's own local transform at the first frame of horse_stand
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
	var hooves: Array[int] = []
	for leg in PHASE:
		var ho: int = skel.find_bone(str(leg) + "_ho")
		if ho < 0:
			return null
		hooves.append(ho)
	var root: int = skel.find_bone("root")
	var ground: float = _lowest(skel, base, hooves)
	var out := Animation.new()
	out.length = CYCLE
	out.loop_mode = Animation.LOOP_LINEAR
	var tracks: Array[int] = []
	for b in skel.get_bone_count():
		var t: int = out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(t, NodePath("%s:%s" % [path, skel.get_bone_name(b)]))
		tracks.append(t)
	var root_pos: int = out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(root_pos, NodePath("%s:root" % path))
	var poses: Array = []
	var height: float = -INF
	for k in KEYS:
		var u: float = float(k) / float(KEYS)
		var pose: Array[Transform3D] = base.duplicate()
		var bend: Dictionary = _angles(u)
		for name in bend:
			var i: int = skel.find_bone(str(name))
			if i >= 0:
				# turn about the horse's own left-right axis (the rig faces +X, so that is Z), in the bone's standing frame
				var axis: Vector3 = (_global(skel, base, i).basis.inverse() * Vector3(0, 0, -1)).normalized()
				pose[i] = Transform3D(base[i].basis * Basis(axis, float(bend[name])), base[i].origin)
		poses.append(pose)
		height = maxf(height, ground - _lowest(skel, pose, hooves) - _rise(u))
	var parent: int = skel.get_bone_parent(root)
	var up: Vector3 = Vector3.UP if parent < 0 else _global(skel, base, parent).basis.inverse() * Vector3.UP
	var spine: int = maxi(skel.find_bone("spine"), root)
	var stood: Transform3D = _global(skel, base, spine)
	_saddle.clear()
	for k in KEYS + 1:
		var pose: Array[Transform3D] = poses[k % KEYS]
		var lift: float = height - HOOF_SINK + _rise(float(k % KEYS) / float(KEYS))
		var at: float = CYCLE * float(k) / float(KEYS)
		for b in skel.get_bone_count():
			out.rotation_track_insert_key(tracks[b], at, pose[b].basis.get_rotation_quaternion())
		out.position_track_insert_key(root_pos, at, base[root].origin + up * lift)
		if k < KEYS:
			var moved: Transform3D = _global(skel, pose, spine) * stood.affine_inverse()
			_saddle.append(Vector2((moved * SADDLE_AT).y + lift - SADDLE_AT.y, -moved.basis.get_euler().z))
	return out


static func _rise(u: float) -> float:
	return BODY_RISE * cos(TAU * (u - SUSPEND_AT))


## The gallop's bends (rad) at `u` of the stride. + swings a leg back, - reaches it forward.
static func _angles(u: float) -> Dictionary:
	var a: Dictionary = {}
	for leg in PHASE:
		var s: float = TAU * (u + float(PHASE[leg]))
		var fore: bool = str(leg)[0] == "F"
		var fold: float = pow(maxf(0.0, cos(s)), 1.5)          # coming forward: folded clear of the ground
		a[leg + "_up"] = -(0.52 if fore else 0.50) * sin(s)
		a[leg + "_lo"] = 1.05 * fold if fore else -0.80 * fold
		a[leg + "_ho"] = 0.55 * fold if fore else 0.70 * fold
	var t: float = TAU * u
	a["root"] = 0.055 * sin(t + 0.6)
	a["spine"] = 0.045 * sin(t + 2.2)
	a["neck1"] = 0.20 + 0.085 * sin(t + 3.4)                  # he stretches out his neck and works it with the stride
	a["neck2"] = 0.05 * sin(t + 3.9)
	a["head"] = -0.10 + 0.05 * sin(t + 4.4)
	a["tail1"] = 0.24 + 0.08 * sin(t)              # the tail streams out behind
	a["tail2"] = 0.10 + 0.12 * sin(t - 0.9)
	return a


static func _global(skel: Skeleton3D, pose: Array[Transform3D], bone: int) -> Transform3D:
	var t: Transform3D = pose[bone]
	var p: int = skel.get_bone_parent(bone)
	while p >= 0:
		t = pose[p] * t
		p = skel.get_bone_parent(p)
	return t


static func _lowest(skel: Skeleton3D, pose: Array[Transform3D], hooves: Array[int]) -> float:
	var low: float = INF
	for h in hooves:
		low = minf(low, _global(skel, pose, h).origin.y)
	return low
