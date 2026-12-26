class_name Ep2Actor
extends Node3D

signal arrived

const TURN_RATE := 6.0            # how fast the body swings toward its heading (1/s)
var turn_max: float = INF         # the fastest it ever turns (rad/s); INF = as TURN_RATE gives
const ARRIVE_DIST := 0.06

var model: Node3D = null
var anim: AnimationPlayer = null
var skeleton: Skeleton3D = null

## Doorway previews have no simulation tick, including the procedural grip pass.
## Carry the rendered local bone pose, not merely the source clip's clock.
func capture_skeletal_pose() -> Array:
	var pose: Array=[]
	if skeleton!=null:
		for i in skeleton.get_bone_count():pose.append(skeleton.get_bone_pose(i))
	return pose

## What he is doing at this instant, for the next room's own copy of him to carry on with (take_motion).
func capture_motion() -> Dictionary:
	var at: float = anim.current_animation_position if anim != null and anim.is_playing() else 0.0
	return {"clip": _clip, "at": at, "clock": motion_time, "pose": capture_skeletal_pose()}


func take_motion(d: Dictionary) -> void:
	motion_time = float(d.get("clock", motion_time))
	var clip: String = str(d.get("clip", ""))
	if anim != null and anim.has_animation(clip):
		play(clip, 1.0, 0.0)
		anim.seek(float(d.get("at", 0.0)), true)
	apply_skeletal_pose(d.get("pose", []))


func apply_skeletal_pose(pose: Array) -> void:
	if skeleton==null or pose.size()!=skeleton.get_bone_count():return
	for bone in pose:
		if not bone is Transform3D:return
	pose_stepped.emit(0.0)              # his arms' own layers are up to date before the first picture, not a frame after it
	for i in pose.size():skeleton.set_bone_pose(i,pose[i])
	skeleton.force_update_all_bone_transforms()
var facing: float = 0.0
var height_m: float = 2.4
var body_radius: float = 0.4
var obstacles: Array = []
var bodies: Array = []
var walls: Array = []                    # wall segments the route planner goes round
var _route: Array[Vector2] = []          # planned waypoints ahead of _goal
var _best_left: float = INF
var _stall: float = 0.0
var _replans: int = 0
const STALL_S := 1.5                      # s without getting closer before he re-plans
const STALL_REPLANS := 3                  # re-plans before he ends the walk where he is
const AVOID_LOOK := 2.6                  # m ahead a walk starts to bend round something in its way
const KEEP_CLEAR_MAX := 0.03               # m a frame beyond its own stride a body is eased out of what it touches
const CONTACT_GAP := 0.05                # m kept between two bodies
## Walking speed (m/s) of the walk clip at speed_scale 1: scales with body size (a 1.7 m body walks ~1.3 m/s).
var natural_mps: float = 1.8
## Ground speed (m/s) the RUN clip's planted foot covers at speed_scale 1, when it is not natural_mps * 2.2 (0 = that default). G9 round 2:
## the bears' charge clip is measured, so the clip is played exactly as fast as he moves and his feet do not skate.
var run_mps: float = 0.0
var idle_clip: String = ""
var walk_clip: String = "walk"
var run_clip: String = "run"

var _goal: Vector3 = Vector3.ZERO
var _walking: bool = false
var _back: Vector3 = Vector3.INF     # where back_to() puts him this frame
var _speed: float = 1.6
var _face_goal: float = NAN
var _clip: String = ""
var _reach: Dictionary = {}      # side -> {"ik": Ep2ArmIK, "w": float, "goal": float, "ramp": float}
var _attachments: Dictionary = {}
var _hop: Dictionary = {}          # a scripted jump arc: {from, to, t, dur, h}
var motion_time: float = 0.0
var motion_speed: float = 0.0
signal pose_stepped(delta: float)


## Instance `scene_path`, scale it so `native_height` becomes `height`, and register extra clips.
## `clips` is {clip_name: res:// path of an armature-only GLB}; `loops` lists clips that must repeat.
func setup(scene_path: String, native_height: float, height: float, clips: Dictionary = {}, loops: Array = []) -> bool:
	if not ResourceLoader.exists(scene_path):
		return false
	model = (load(scene_path) as PackedScene).instantiate() as Node3D
	if model == null:
		return false
	height_m = height
	model.scale = Vector3.ONE * (height / native_height)
	natural_mps = 0.77 * height
	add_child(model)
	Ep2Mouth.install(model, scene_path)
	var aps: Array = model.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		anim = aps[0]
		# Choreography, movement and clips share ONE clock, including headless tests and pause.
		anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var sks: Array = model.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		skeleton = sks[0]
		skeleton.reset_bone_poses()
	for cn in clips:
		add_clip(str(cn), str(clips[cn]))
	if anim:
		var own_lib: AnimationLibrary = anim.get_animation_library("")
		if own_lib:
			for an in own_lib.get_animation_list():
				_drop_bone_translations(own_lib.get_animation(an))
		for c in loops:
			if anim.has_animation(c):
				anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR
		for c in [walk_clip, run_clip]:
			if anim.has_animation(c):
				anim.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	if skeleton:
		for bn in ["LeftHand", "RightHand", "Head"]:
			attachment(bn)
		for sd in ["Left", "Right"]:
			var ik := Ep2ArmIK.new()
			ik.name = "ArmIK_" + sd
			ik.side = sd
			ik.influence = 0.0
			skeleton.add_child(ik)
			_reach[sd] = {"ik": ik, "w": 0.0, "goal": 0.0, "ramp": 0.35}
	return true


static func _drop_bone_translations(a: Animation) -> void:
	var hips_scale: float = 1.0
	for track in a.get_track_count():
		if a.track_get_type(track) == Animation.TYPE_SCALE_3D and str(a.track_get_path(track)).ends_with(":Hips") and a.track_get_key_count(track) > 0:
			hips_scale = (a.track_get_key_value(track, 0) as Vector3).y
	if absf(hips_scale - 1.0) > 0.01:
		for track in a.get_track_count():
			if a.track_get_type(track) == Animation.TYPE_POSITION_3D and str(a.track_get_path(track)).ends_with(":Hips"):
				for key in a.track_get_key_count(track):
					a.track_set_key_value(track, key, (a.track_get_key_value(track, key) as Vector3) / hips_scale)
	for i in range(a.get_track_count() - 1, -1, -1):
		if a.track_get_type(i) == Animation.TYPE_SCALE_3D or (a.track_get_type(i) == Animation.TYPE_POSITION_3D and not str(a.track_get_path(i)).ends_with(":Hips")):
			a.remove_track(i)


## Transfer motion relative to the source rest, not its human/T-pose coordinates.
## The bears' A pose and short hips differ substantially from the library Bull rig.
func _retarget_clip(a: Animation, source: Node) -> void:
	var sks: Array = source.find_children("*", "Skeleton3D", true, false)
	if skeleton == null or sks.is_empty():
		_drop_bone_translations(a)
		return
	var from: Skeleton3D = sks[0]
	for track in range(a.get_track_count() - 1, -1, -1):
		if a.track_get_type(track) == Animation.TYPE_SCALE_3D:
			a.remove_track(track)
			continue
		var name: String = str(a.track_get_path(track)).get_slice(":", 1)
		var s: int = from.find_bone(name)
		var t: int = skeleton.find_bone(name)
		if s < 0 or t < 0:
			continue
		var sr: Transform3D = from.get_bone_rest(s)
		var tr: Transform3D = skeleton.get_bone_rest(t)
		if a.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			var qs: Quaternion = sr.basis.get_rotation_quaternion()
			var qt: Quaternion = tr.basis.get_rotation_quaternion()
			for k in a.track_get_key_count(track):
				var q: Quaternion = a.track_get_key_value(track, k)
				a.track_set_key_value(track, k, (qt * qs.inverse() * q).normalized())
		elif a.track_get_type(track) == Animation.TYPE_POSITION_3D:
			if name != "Hips":
				a.remove_track(track)
			else:
				var ratio: float = tr.origin.length() / maxf(sr.origin.length(), 0.001)
				for k in a.track_get_key_count(track):
					var p: Vector3 = a.track_get_key_value(track, k)
					a.track_set_key_value(track, k, tr.origin + (p - sr.origin) * ratio)


## Copy the first animation of an armature-only Meshy GLB into this actor's player under `clip_name`.
func add_clip(clip_name: String, path: String) -> void:
	if anim == null or not ResourceLoader.exists(path):
		return
	var own: AnimationLibrary = anim.get_animation_library("")
	if own != null and own.has_animation(clip_name):
		return                      # the library is shared by every instance of the rig: a crowd of bears loads the clip once
	var src: Node = (load(path) as PackedScene).instantiate()
	var aps: Array = src.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		var sp: AnimationPlayer = aps[0]
		var names: PackedStringArray = sp.get_animation_list()
		var lib: AnimationLibrary = anim.get_animation_library("")
		if not names.is_empty() and lib and not lib.has_animation(clip_name):
			var cl: Animation = sp.get_animation(names[0]).duplicate(true)
			_retarget_clip(cl, src)
			lib.add_animation(clip_name, cl)
	src.free()


## A BoneAttachment3D on `bone` (created once); children follow the bone (hand props, the lamp, the glass).
func attachment(bone: String) -> BoneAttachment3D:
	if _attachments.has(bone):
		return _attachments[bone]
	if skeleton == null or skeleton.find_bone(bone) < 0:
		return null
	var ba := BoneAttachment3D.new()
	ba.name = "Att_" + bone
	ba.bone_name = bone
	skeleton.add_child(ba)
	_attachments[bone] = ba
	return ba


## A metre-scaled holder under the bone attachment: bone space is in rig units (a 2.4 m Meshy body has a ~0.0121
## skeleton scale), so anything parented straight to the attachment is invisibly tiny. Children of the holder use
## world metres, in the bone's orientation. (This is why the Bull's whiskey glass was never visible.)
func holder(bone: String) -> Node3D:
	var key: String = "holder_" + bone
	if _attachments.has(key):
		return _attachments[key]
	var ba: BoneAttachment3D = attachment(bone)
	if ba == null:
		return null
	var h := Node3D.new()
	h.name = "Holder"
	ba.add_child(h)
	var sc: float = maxf(skeleton.global_transform.basis.get_scale().x, 0.0001)
	h.scale = Vector3.ONE / sc
	_attachments[key] = h
	return h


## Copy EVERY clip of a GLB that carries its own AnimationPlayer (e.g. the seated clip set).
func add_all_clips(path: String) -> void:
	if anim == null or not ResourceLoader.exists(path):
		return
	var own: AnimationLibrary = anim.get_animation_library("")
	if own != null and own.has_meta("merged_" + path.md5_text()):
		return                      # already merged into this (shared) library
	var src: Node = (load(path) as PackedScene).instantiate()
	var aps: Array = src.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		var sp: AnimationPlayer = aps[0]
		var lib: AnimationLibrary = anim.get_animation_library("")
		for cn in sp.get_animation_list():
			if lib and not lib.has_animation(cn):
				var cl: Animation = sp.get_animation(cn).duplicate(true)
				_retarget_clip(cl, src)
				lib.add_animation(cn, cl)
		if lib:
			lib.set_meta("merged_" + path.md5_text(), true)
	src.free()


## World position of a hand (Left/Right), for props and hand-overs.
func hand_world(side: String) -> Vector3:
	var ba: BoneAttachment3D = attachment(side + "Hand")
	if ba and ba.is_inside_tree():
		return ba.global_position
	return global_position + Vector3(0.0, height_m * 0.5, 0.0)


func head_world() -> Vector3:
	var ba: BoneAttachment3D = attachment("Head")
	if ba and ba.is_inside_tree():
		return ba.global_position
	return global_position + Vector3(0.0, height_m * 0.9, 0.0)


# --- locomotion ------------------------------------------------------------------------------------------

## Walk to `p` (y ignored) and emit `arrived`. `speed` <= 0 uses the default walking speed.
## `way`: points (x, z) to pass on the way there.
func walk_to(p: Vector3, speed: float = -1.0, way: PackedVector2Array = PackedVector2Array()) -> void:
	_goal = Vector3(p.x, position.y, p.z)
	_speed = speed if speed > 0.0 else natural_mps
	_walking = true
	_face_goal = NAN
	_replans = 0
	_plan()
	if not way.is_empty():
		_route.clear()
		for q in way:
			_route.append(q)


## Step backward to `p` this frame, still facing the way he faces (hauling something after him). Call it every frame of the haul.
func back_to(p: Vector3) -> void:
	_walking = false
	_back = Vector3(p.x, position.y, p.z)


func stop() -> void:
	_walking = false


## The point the walk is heading for right now.
func next_point() -> Vector3:
	return _goal if _route.is_empty() else Vector3(_route[0].x, position.y, _route[0].y)


## Routes round anything solid on the straight line to _goal.
func _plan() -> void:
	_route.clear()
	_best_left = INF
	_stall = 0.0
	if obstacles.is_empty() and walls.is_empty():
		return
	var me := Vector2(position.x, position.z)
	var g := Vector2(_goal.x, _goal.z)
	var solids: Array = _solids()
	if Ep2LocalPath.clear(me, g, solids, walls, body_radius):
		return
	_route = Ep2LocalPath.find(me, g, solids, walls, body_radius)
	if not _route.is_empty():
		_route.remove_at(_route.size() - 1)          # the last point is _goal itself


## A walk that stops getting closer is re-planned, and ends where he stands if no plan helps.
func _watch_stall(left: float, delta: float) -> void:
	if left < _best_left - 0.15:
		_best_left = left
		_stall = 0.0
		return
	_stall += delta
	if _stall < STALL_S:
		return
	_replans += 1
	if _replans > STALL_REPLANS:
		_walking = false
		arrived.emit()
		return
	_plan()


## Pick the pace up on the walk he is already on (never slows him): a companion who has fallen behind runs to catch up instead of
## strolling while the player stands waiting for him. A later walk_to() sets its own speed again.
func hurry(speed: float) -> void:
	if _walking:
		_speed = maxf(_speed, speed)


## A scripted HOP: leap from where he stands to `p` over `duration` seconds along a parabola `height` metres high
## (the lava river, a ledge). Emits `arrived` on landing. Skill: ep2-lava-hop.
func hop_to(p: Vector3, duration: float = 0.9, height: float = 1.5) -> void:
	_walking = false
	_hop = {"from": position, "to": Vector3(p.x, position.y, p.z), "t": 0.0, "dur": maxf(duration, 0.1), "h": height}


func is_hopping() -> bool: return not _hop.is_empty()


## Forget any earlier face_point() goal (a rider's heading belongs to the vehicle, not to a spot he once looked at).
func clear_face_goal() -> void:
	_face_goal = NAN


## Turn (smoothly) to look at world point `p`.
func face_point(p: Vector3) -> void:
	var d: Vector3 = p - global_position
	_face_goal = atan2(d.x, d.z)


func face_yaw(yaw: float) -> void:
	_face_goal = yaw


func is_walking() -> bool: return _walking


func is_facing(p: Vector3, tol: float = 0.2) -> bool:
	var d: Vector3 = p - global_position
	return absf(angle_difference(facing, atan2(d.x, d.z))) <= tol


## Play a clip with a crossfade. Re-requesting the playing clip is a no-op.
func play(clip: String, speed: float = 1.0, blend: float = 0.3) -> void:
	if anim == null or not anim.has_animation(clip):
		return
	if clip == _clip:
		anim.speed_scale = speed
		return
	_clip = clip
	# custom_speed=0 would permanently freeze a gait first entered during a pivot.
	# Own speed in one place so subsequent stride / pause requests can resume it.
	anim.speed_scale = speed
	anim.play(clip, blend, 1.0)


func current_clip() -> String: return _clip


# --- reaching --------------------------------------------------------------------------------------------

## Ease the `side` hand onto world point `p` (arm IK). `lean` (radians) bends the spine toward `p` to extend the reach.
func reach(side: String, p: Vector3, ramp: float = 0.35, lean: float = 0.0) -> void:
	if not _reach.has(side):
		return
	var r: Dictionary = _reach[side]
	var ik: Ep2ArmIK = r["ik"]
	ik.target_world = p
	ik.lean_toward = p
	ik.spine_lean = lean
	ik.reaching = true
	r["goal"] = 1.0
	r["ramp"] = maxf(ramp, 0.01)


func release(side: String, ramp: float = 0.35) -> void:
	if _reach.has(side):
		_reach[side]["goal"] = 0.0
		_reach[side]["ramp"] = maxf(ramp, 0.01)


## 0..1 how far the reach has eased in.
## Move a running reach's target without restarting it (its ramp, lean and release are untouched): a hand that follows a moving handle.
func retarget_reach(side: String, p: Vector3) -> void:
	if not _reach.has(side):
		return
	var ik: Ep2ArmIK = _reach[side]["ik"]
	ik.target_world = p


func reach_weight(side: String) -> float:
	return float(_reach[side]["w"]) if _reach.has(side) else 0.0


func reach_shortfall(side: String) -> float:
	return (_reach[side]["ik"] as Ep2ArmIK).shortfall if _reach.has(side) else 0.0


# --- per-frame -------------------------------------------------------------------------------------------

func _turned(heading: float, rate: float, delta: float) -> float:
	var by: float = angle_difference(facing, heading) * clampf(rate * delta, 0.0, 1.0)
	return facing + clampf(by, -turn_max * delta, turn_max * delta) if turn_max < INF else facing + by


func step(delta: float) -> void:
	motion_time += delta
	var before: Vector3 = position
	if not _hop.is_empty():
		_step_hop(delta)
		_advance_pose(delta, before)
		return
	var heading: float = facing
	if _walking:
		if not _route.is_empty() and Vector2(position.x, position.z).distance_to(_route[0]) <= 0.3:
			_route.remove_at(0)
			_best_left = INF
		var to: Vector3 = next_point() - position
		to.y = 0.0
		var dist: float = to.length()
		if dist <= ARRIVE_DIST and _route.is_empty():
			position.x = _goal.x
			position.z = _goal.z
			_walking = false
			arrived.emit()
		else:
			var dir: Vector3 = _steer(to / dist, dist)
			heading = atan2(dir.x, dir.z)
			# turn first, walk once roughly facing the goal (a person pivots, then strides)
			var off: float = absf(angle_difference(facing, heading))
			var go: float = clampf(1.0 - off / 1.2, 0.0, 1.0)
			_watch_stall(dist, delta)
			var stride: float = minf(_speed * go * delta, dist)
			position += dir * stride
			_keep_clear(stride + KEEP_CLEAR_MAX)
			# walking to someone (the goal is inside a body): he stops at contact, he never walks into him
			if _goal_blocked() and Vector2(position.x, position.z).distance_to(_blocked_c) <= _blocked_r + 0.1:
				_walking = false
				arrived.emit()
	elif not is_nan(_face_goal):
		heading = _face_goal
	var backing: bool = _back.is_finite()
	if backing:
		position = _back
		_back = Vector3.INF
	facing = _turned(heading, TURN_RATE, delta)
	rotation.y = facing
	if anim:
		if _walking:
			var run: bool = _speed > natural_mps * 1.6 and anim.has_animation(run_clip)
			var c: String = run_clip if run else walk_clip
			if anim.has_animation(c):
				var base: float = (run_mps if run_mps > 0.0 else natural_mps * 2.2) if run else natural_mps
				# Feet slow during a pivot instead of striding at full speed on the spot.
				var actual: float = position.distance_to(before) / maxf(delta, 0.0001)
				play(c, clampf(actual / base, 0.0, 2.2 if run_mps <= 0.0 or not run else 3.0), 0.25)
		elif backing and anim.has_animation(walk_clip):
			play(walk_clip, -clampf(position.distance_to(before) / maxf(delta, 0.0001) / natural_mps, 0.0, 1.6), 0.25)
		elif idle_clip != "" and (_clip == walk_clip or _clip == run_clip):
			play(idle_clip, 1.0, 0.3)
	for sd in _reach:
		var r: Dictionary = _reach[sd]
		var w: float = r["w"]
		var goal: float = r["goal"]
		w = move_toward(w, goal, delta / float(r["ramp"]))
		r["w"] = w
		var ik: Ep2ArmIK = r["ik"]
		ik.influence = w
		if w <= 0.0 and goal <= 0.0:
			ik.reaching = false
	_advance_pose(delta, before)


# --- solid bodies (K2) -------------------------------------------------------------------------------------------------------------
var _blocked_c: Vector2 = Vector2.ZERO
var _blocked_r: float = 0.0

func _solids() -> Array:
	var out: Array = []
	var me := Vector2(position.x, position.z)
	for list in [obstacles, bodies]:
		for o in list:
			if not (o is Array) or (o as Array).size() < 2:
				continue
			var c: Vector2 = o[0]
			if c.distance_to(me) < 0.15:
				continue                         # its own blocker
			out.append([c, float(o[1]) + body_radius + CONTACT_GAP])
	return out


## True (and _blocked_stop set) when the walk's goal lies inside a solid: the walk can only end at its edge.
func _goal_blocked() -> bool:
	var g := Vector2(_goal.x, _goal.z)
	for o in _solids():
		var c: Vector2 = o[0]
		var r: float = o[1]
		if g.distance_to(c) < r:
			_blocked_c = c
			_blocked_r = r
			return true
	return false


## The walking direction bent round whatever stands in the way within AVOID_LOOK (never round the thing the goal is inside).
func _steer(dir: Vector3, dist: float) -> Vector3:
	var solids: Array = _solids()
	if solids.is_empty():
		return dir
	var me := Vector2(position.x, position.z)
	var d2 := Vector2(dir.x, dir.z)
	var g := Vector2(_goal.x, _goal.z)
	var push := Vector2.ZERO
	for o in solids:
		var c: Vector2 = o[0]
		var r: float = o[1]
		if g.distance_to(c) < r:
			continue
		var rel: Vector2 = c - me
		var along: float = rel.dot(d2)
		if along < -r * 0.5 or along > minf(dist, AVOID_LOOK) + r:
			continue
		var lateral: Vector2 = rel - d2 * along
		var ld: float = lateral.length()
		if ld >= r:
			continue
		var away: Vector2 = (-lateral / ld) if ld > 0.01 else Vector2(-d2.y, d2.x)
		push += away * (r - ld) / r * (1.6 if along < r else 1.0)
	if push == Vector2.ZERO:
		return dir
	var out: Vector2 = (d2 + push * 1.8).normalized()
	if out.dot(d2) < -0.2:                     # never turn back on itself
		out = (out + d2 * 0.6).normalized()
	return Vector3(out.x, 0.0, out.y)


## Pushes the body back out of anything it overlaps. True if it was touching something.
func _keep_clear(max_push: float = INF) -> bool:
	var touched: bool = false
	for o in _solids():
		var c: Vector2 = o[0]
		var r: float = o[1]
		var me := Vector2(position.x, position.z)
		var d: float = me.distance_to(c)
		if d < r:
			var n: Vector2 = (me - c) / d if d > 0.001 else Vector2(sin(facing), cos(facing))
			# Eased, not snapped: a body that begins a walk already touching something (stood up beside a crate) slides clear
			# over a few frames instead of popping sideways.
			var out: Vector2 = me + n * minf(r - d, max_push)
			position.x = out.x
			position.z = out.y
			touched = true
	return touched


## Is this body overlapping any solid now (tests / owners)?
func overlaps_solid(tolerance: float = 0.02) -> bool:
	var me := Vector2(position.x, position.z)
	for o in _solids():
		if me.distance_to(o[0]) < float(o[1]) - CONTACT_GAP - tolerance:
			return true
	return false


func _advance_pose(delta: float, before: Vector3) -> void:
	motion_speed = position.distance_to(before) / maxf(delta, 0.0001)
	if anim:
		# Imported immutable tracks are omitted. Restore their rest values before additive
		# modifiers, otherwise an untracked spine accumulates yesterday's breathing/recoil.
		if skeleton:
			skeleton.reset_bone_poses()
		anim.advance(delta)
	pose_stepped.emit(delta)


func _step_hop(delta: float) -> void:
	_hop["t"] = float(_hop["t"]) + delta
	var k: float = clampf(float(_hop["t"]) / float(_hop["dur"]), 0.0, 1.0)
	var a: Vector3 = _hop["from"]
	var b: Vector3 = _hop["to"]
	position = a.lerp(b, k) + Vector3(0.0, float(_hop["h"]) * 4.0 * k * (1.0 - k), 0.0)
	var d: Vector3 = b - a
	if Vector2(d.x, d.z).length() > 0.01:
		facing = _turned(atan2(d.x, d.z), TURN_RATE * 2.0, delta)
	rotation.y = facing
	if anim and anim.has_animation(run_clip):
		play(run_clip, 0.7, 0.15)
	if k >= 1.0:
		position = b
		_hop = {}
		arrived.emit()
