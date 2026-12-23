extends Node3D
## One man of the stockpile crew: a Meshy body on the shared crew clips (crew_clips.res), two arm solvers for whatever he holds, and a
## walk that turns and stops by easing. Two kinds of motion: `play` runs a clip, `scrub` holds a clip at a chosen place (a stoop that
## goes exactly as deep as the job needs). Front is +Z, origin between his feet.

const CLIPS := "res://src/episode2/extras/stockpile/crew/crew_clips.res"
const FOLK := preload("res://src/episode2/extras/folk_mpfb/mpfb_folk.gd")
const WALK_MPS := 1.02                  # the Walk clip's ground speed on a 1 m hips height
const STRAIN_MPS := 0.58                # the Strain clip's
const TURN := 2.6                       # rad/s, standing or walking
const BLEND := 0.35
const PALM := 0.075                     # m from the wrist joint to the middle of the palm
const SIDES := ["Left", "Right"]
const FINGERS := ["Thumb", "Index", "Middle", "Ring", "Pinky"]
const FIST := [[0.45, 0.55, 0.75], [1.30, 1.50, 1.0], [1.35, 1.50, 1.0], [1.35, 1.50, 1.0], [1.35, 1.45, 1.0]]   # rad per joint, closed
const RELAXED := [0.15, 0.17, 0.21, 0.25, 0.29]      # how far each finger hangs closed in an idle hand
const SKIN := 0.020                     # m from the hand bone down to the skin of the palm
const CLOSE := 3.2                      # fists per second

var id: String = ""
var body: Node3D = null
var skel: Skeleton3D = null
var ap: AnimationPlayer = null
var ik: Dictionary = {}                  # "Left"/"Right" -> Ep2ArmIK
var hips: float = 1.0
var ground_fn: Callable
var clip: String = ""
var speed: float = 0.0                   # m/s along the ground now
var circle: Array = [Vector2.ZERO, 0.42]
var _want: Dictionary = {}               # side -> [world point, weight wanted]
var _hold: Dictionary = {}               # side -> how far the fingers are to close on it (0 flat .. 1 fist)
var _curl: Dictionary = {}               # side -> [finger's closing now]
var _finger: Dictionary = {}             # side -> [[bone, rest rotation] x 3] x 5; empty for a body without fingers
var _scrub: float = -1.0
var twist: float = 0.0                   # rad his chest is turned from his hips (+ to his left), shared over the spine
var look: float = 0.0                    # rad his head is turned from his chest
var nod: float = 0.0                     # rad his head is bent forward
var _turned: Dictionary = {}             # bone -> its pose before twist, look or nod: a clip need not key every bone


## `path` a body GLB, `height` in metres. False when the body or the clips are not in the pack.
func setup(who: String, path: String, height: float, ground: Callable) -> bool:
	if not ResourceLoader.exists(path) or not ResourceLoader.exists(CLIPS):
		return false
	id = who
	name = who
	ground_fn = ground
	body = (load(path) as PackedScene).instantiate() as Node3D
	add_child(body)
	for old in body.find_children("*", "AnimationPlayer", true, false):
		old.get_parent().remove_child(old)
		old.free()
	skel = body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var head: int = skel.find_bone("head_end")
	var tall: float = (skel.get_bone_global_rest(head if head >= 0 else skel.find_bone("Head")).origin.y) * skel.global_basis.get_scale().y
	body.scale = Vector3.ONE * (height / maxf(tall, 0.5))
	hips = skel.get_bone_rest(skel.find_bone("Hips")).origin.y
	ap = AnimationPlayer.new()
	ap.name = "AnimationPlayer"
	body.add_child(ap)
	ap.root_node = NodePath("..")
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var to: String = str(body.get_path_to(skel)) + ":"
	var lib := AnimationLibrary.new()
	var src := load(CLIPS) as AnimationLibrary
	for c in src.get_animation_list():
		var a: Animation = src.get_animation(c).duplicate(true)
		for t in a.get_track_count():
			var bone: String = str(a.track_get_path(t))
			a.track_set_path(t, NodePath(to + bone))
			if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
				for k in a.track_get_key_count(t):
					a.track_set_key_value(t, k, (a.track_get_key_value(t, k) as Vector3) * hips)
			elif bone == "Head":                                     # kept in the library as a turn from the head's rest
				var rest: Quaternion = skel.get_bone_rest(skel.find_bone(bone)).basis.get_rotation_quaternion()
				for k in a.track_get_key_count(t):
					a.track_set_key_value(t, k, rest * (a.track_get_key_value(t, k) as Quaternion))
		lib.add_animation(c, a)
	ap.add_animation_library("", lib)
	for side in SIDES:
		var s := Ep2ArmIK.new()
		s.name = side + "ArmIK"
		s.side = side
		s.coherent = true
		s.influence = 1.0
		var h: int = skel.find_bone(side + "Hand")
		s.palm_local = skel.get_bone_rest(h).basis.inverse() * skel.get_bone_rest(h).origin.normalized() * PALM
		_find_fingers(side, s, h)
		skel.add_child(s)
		ik[side] = s
		_want[side] = [Vector3.ZERO, 0.0]
		_hold[side] = 0.0
	play("Observe")
	ap.advance(0.0)
	return true


## The fingers' joints, and from them the palm's middle, the way it faces and the way the thumb points (the rest pose is palms down,
## thumbs forward).
func _find_fingers(side: String, s: Ep2ArmIK, h: int) -> void:
	_curl[side] = RELAXED.duplicate()
	_finger[side] = []
	if skel.find_bone(side + "HandIndex1") < 0:
		return
	for f in FINGERS:
		var joints: Array = []
		for k in 3:
			var b: int = skel.find_bone("%sHand%s%d" % [side, f, k + 1])
			joints.append([b, skel.get_bone_rest(b).basis.get_rotation_quaternion()])
		(_finger[side] as Array).append(joints)
	var inv: Basis = skel.get_bone_global_rest(h).basis.orthonormalized().inverse()
	var line: Vector3 = skel.get_bone_rest(skel.find_bone(side + "HandMiddle1")).origin
	s.palm_normal = (inv * Vector3.DOWN).slide(line.normalized()).normalized()
	s.palm_thumb = (inv * Vector3.BACK).slide(line.normalized()).slide(s.palm_normal).normalized()
	s.palm_line = line.normalized()
	s.palm_local = line * 0.80 + s.palm_normal * SKIN / body.scale.x
	_bend(side)


func _bend(side: String) -> void:
	for i in (_finger[side] as Array).size():
		for k in 3:
			var j: Array = _finger[side][i][k]
			skel.set_bone_pose_rotation(j[0], (j[1] as Quaternion) * Quaternion(Vector3.RIGHT, float(FIST[i][k]) * float(_curl[side][i])))


func shoulder_height() -> float:
	return (skel.global_transform * skel.get_bone_global_rest(skel.find_bone("RightArm"))).origin.y - global_position.y


func arm_length() -> float:
	var a: Vector3 = (skel.global_transform * skel.get_bone_global_rest(skel.find_bone("RightArm"))).origin
	var h: Vector3 = (skel.global_transform * skel.get_bone_global_rest(skel.find_bone("RightHand"))).origin
	return a.distance_to(h)


## `at` (world) drawn in toward his chest until both palms, `half` to either side of it, are within his arms.
func within_reach(at: Vector3, half: float) -> Vector3:
	var l: Vector3 = (skel.global_transform * skel.get_bone_global_pose(skel.find_bone("LeftArm"))).origin
	var r: Vector3 = (skel.global_transform * skel.get_bone_global_pose(skel.find_bone("RightArm"))).origin
	var chest: Vector3 = (l + r) * 0.5
	var far: float = (arm_length() + PALM) * 0.95
	var out: float = half - l.distance_to(r) * 0.5
	var d: Vector3 = at - chest
	return chest + d.limit_length(sqrt(maxf(0.01, far * far - out * out)))


func hand(side: String) -> Vector3:
	return (skel.global_transform * skel.get_bone_global_pose(skel.find_bone(side + "Hand"))).origin


func forward() -> Vector3:
	return global_basis.z


func stand_at(p: Vector3, yaw: float) -> void:
	position = p
	position.y = float(ground_fn.call(p))
	rotation.y = yaw


func play(c: String, rate: float = 1.0, blend: float = BLEND) -> void:
	_scrub = -1.0
	if clip != c or not ap.is_playing():
		clip = c
		ap.play(c, blend)
	ap.speed_scale = rate


## Hold `c` at fraction `k` of its length.
func scrub(c: String, k: float, blend: float = BLEND) -> void:
	if clip != c or _scrub < 0.0:
		clip = c
		ap.play(c, blend)
	ap.speed_scale = 1.0
	_scrub = clampf(k, 0.0, 1.0)


## His hand on `at` (world) with weight `w`; the weight eases, so a hand is never snatched to or from a thing.
## `hold` is how far the fingers close on it, `thumb` (world) the way the thumb points along a handle, `face` (world) where the palm looks.
func reach(side: String, at: Vector3, w: float = 1.0, hold: float = 0.5, thumb := Vector3.ZERO, face := Vector3.ZERO) -> void:
	_want[side] = [at, w]
	_hold[side] = hold
	var s: Ep2ArmIK = ik[side]
	s.grip_axis = thumb
	s.grip_face = face


func release() -> void:
	for side in SIDES:
		(_want[side] as Array)[1] = 0.0


func held() -> float:
	return minf((ik["Left"] as Ep2ArmIK).reach_weight, (ik["Right"] as Ep2ArmIK).reach_weight)


func yaw_to(p: Vector3) -> float:
	return atan2(p.x - position.x, p.z - position.z)


## Ease round to `yaw`; returns the angle still to go.
func turn_to(yaw: float, delta: float, rate: float = TURN) -> float:
	var left: float = wrapf(yaw - rotation.y, -PI, PI)
	var step: float = clampf(left * 4.0, -rate, rate) * delta
	rotation.y += step if absf(step) < absf(left) else left
	return absf(left)


## One step toward `p` at up to `mps`, slowing into it. `gait` is the clip he walks in. True on arrival.
func walk_to(p: Vector3, mps: float, delta: float, gait: String = "Walk") -> bool:
	var d := Vector2(p.x - position.x, p.z - position.z)
	if d.length() < 0.03:
		speed = move_toward(speed, 0.0, delta * 3.0)
		return true
	var off: float = turn_to(atan2(d.x, d.y), delta)
	var goal: float = 0.0 if off > 0.9 else mps * clampf(d.length() / 0.35, 0.3, 1.0) * cos(minf(off, 1.2))
	speed = move_toward(speed, goal, delta * 1.6)
	var step: float = minf(speed * delta, d.length())
	position.x += d.x / d.length() * step
	position.z += d.y / d.length() * step
	stride(speed, gait)
	return false


## The gait clip at the rate that keeps his soles still on the ground at `mps`; turning on the spot he takes short steps.
func stride(mps: float, gait: String = "Walk") -> void:
	var own: float = (WALK_MPS if gait == "Walk" else STRAIN_MPS) * hips * body.scale.y
	play(gait, signf(mps if mps != 0.0 else 1.0) * maxf(absf(mps) / own, 0.45))


## `seen` false: nobody is near enough to see him, so he only moves.
func step(delta: float, seen: bool = true) -> void:
	if not seen:
		_ground(delta)
		return
	for side in SIDES:
		var s: Ep2ArmIK = ik[side]
		var w: Array = _want[side]
		s.reach_weight = move_toward(maxf(s.reach_weight, 0.0), w[1], delta * 2.8)
		s.reaching = s.reach_weight > 0.001
		if s.reaching:
			s.target_world = w[0]
		if (_finger[side] as Array).is_empty():
			continue
		s.hand_weight = s.reach_weight if s.grip_axis != Vector3.ZERO or s.grip_face != Vector3.ZERO else 0.0
		var on: float = smoothstep(0.55, 1.0, s.reach_weight)            # the fingers close as the palm arrives
		for i in FINGERS.size():
			_curl[side][i] = move_toward(_curl[side][i], lerpf(RELAXED[i], _hold[side], on), delta * CLOSE)
		_bend(side)
	for b in _turned:
		skel.set_bone_pose_rotation(b, _turned[b])
	_turned.clear()
	if _scrub >= 0.0:
		var at: float = minf(_scrub * ap.get_animation(clip).length, ap.get_animation(clip).length - 0.01)
		ap.seek(maxf(at - delta, 0.0), false)
		ap.advance(delta)                                          # lands on `at`, and carries the cross-fade on
	else:
		ap.advance(delta)
	if absf(twist) > 0.001:
		for b in ["Spine02", "Spine01", "Spine"]:                    # the rig's chain runs Hips, Spine02, Spine01, Spine
			_turn_bone(b, Vector3.UP, twist / 3.0)
	if absf(look) > 0.001:
		_turn_bone("Head", Vector3.UP, look)
	if absf(nod) > 0.001:
		_turn_bone("Head", Vector3.RIGHT, nod)
	_ground(delta)


## Turn a posed bone about an axis of the whole body.
func _turn_bone(bone: String, axis: Vector3, angle: float) -> void:
	var b: int = skel.find_bone(bone)
	if b < 0:
		return
	if not _turned.has(b):
		_turned[b] = skel.get_bone_pose_rotation(b)
	var up: Quaternion = skel.get_bone_global_pose(skel.get_bone_parent(b)).basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(b, (up.inverse() * Quaternion(axis, angle) * up * skel.get_bone_pose_rotation(b)).normalized())


func _ground(delta: float) -> void:
	var y: float = float(ground_fn.call(position))
	position.y = move_toward(position.y, y, delta * 0.8)
	circle[0] = Vector2(position.x, position.z)
