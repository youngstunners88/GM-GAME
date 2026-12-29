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
const GLANCE := 1.5                      # s his head is turned to a noise while his hands work on
const START := 0.6                       # s his shoulders come up at a shot close by
var glance: float = 0.0                  # rad his head is turned to a noise now
var _glance_at := Vector3.ZERO
var _glance_t: float = 0.0
var _start_t: float = 0.0
var _alarm_t: float = 0.0
var _breath: float = 0.0
var _turned: Dictionary = {}             # bone -> its pose before twist, look or nod: a clip need not key every bone
const LEGS := ["UpLeg", "Leg", "Foot"]
const STANDS := ["Rest", "Observe", "Talk", "Alert"]      # the clips he idles in: his weight goes from leg to leg over still soles
const TOE_OUT := 0.26                    # rad each foot is turned out when he sets himself to work
var life: float = 1.0                    # how much he shifts about while he stands (0 = the clip alone)
var _set: Dictionary = {}                # the stance asked for this step: {yaw, drop, shift, feet}
var _set_w: float = 0.0
var _set_was: Dictionary = {}
var _hips_at := Vector3.INF              # his hips before the stance moved them
var _sway_t: float = 0.0

## Shot: `down` is "" on his feet and at work, "hurt" (out of work, holding the wound), "dead".
const LIMBS := [["head", "", "Head", "head_end", 0.150], ["head", "", "neck", "Head", 0.090], ["chest", "", "Spine01", "neck", 0.205], ["belly", "", "Hips", "Spine01", 0.205],
	["arm", "Left", "LeftArm", "LeftForeArm", 0.085], ["arm", "Left", "LeftForeArm", "LeftHand", 0.075],
	["arm", "Right", "RightArm", "RightForeArm", 0.085], ["arm", "Right", "RightForeArm", "RightHand", 0.075],
	["leg", "Left", "LeftUpLeg", "LeftLeg", 0.115], ["leg", "Left", "LeftLeg", "LeftFoot", 0.095],
	["leg", "Right", "RightUpLeg", "RightLeg", 0.115], ["leg", "Right", "RightLeg", "RightFoot", 0.095]]
const CHEST_TOP := 0.6                   # the chest's part of the way to the neck
const HOLDS_OUT := {"leg": 0.55, "belly": 1.7, "chest": 1.5, "arm": 2.4}      # s he keeps his feet before he sits down
const LONG := 1.0                        # his length on the ground, as a share of his height
const SIT_OUT := 0.85                    # m of ground in front of him for his legs
const FALL_LIE := 0.48                   # the share of the Fall clip at which his back is on the ground
const NOWHERE := Vector2(1.0e6, 1.0e6)
const WHITE := Color(0.66, 0.62, 0.54)
const WRAP := 24                         # a bandage's facets round, and its rows
const WRAP_ROWS := 7
const FOLD := Color(0.42, 0.38, 0.31)      # the edge where one turn of cloth laps the next
const SOAKED := Color(0.34, 0.03, 0.02)

var height: float = 1.75
var down: String = ""
var wound: Dictionary = {}               # {part, side, bone, local (the skin there, in the bone's frame)}
var resting: bool = false                # bandaged and out of the way
var gone: bool = false                   # carried off
var down_t: float = 0.0                  # s since he was last hit
var landed: bool = false                 # his body is on the ground for good
var pool_at := Vector3.INF               # the ground under his wound once he is down
var _yaw: float = 0.0
var _lie: Dictionary = {}
var _lift: float = 0.0
var _drop: float = 0.0


## `path` a body GLB, `tall_m` his height. False when the body or the clips are not in the pack.
func setup(who: String, path: String, tall_m: float, ground: Callable) -> bool:
	if not ResourceLoader.exists(path) or not ResourceLoader.exists(CLIPS):
		return false
	id = who
	name = who
	height = tall_m
	ground_fn = ground
	body = (load(path) as PackedScene).instantiate() as Node3D
	add_child(body)
	Ep2Mouth.install(body, path)
	for old in body.find_children("*", "AnimationPlayer", true, false):
		old.get_parent().remove_child(old)
		old.free()
	skel = body.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var head: int = skel.find_bone("head_end")
	var tall: float = (skel.get_bone_global_rest(head if head >= 0 else skel.find_bone("Head")).origin.y) * skel.global_basis.get_scale().y
	body.scale = Vector3.ONE * (tall_m / maxf(tall, 0.5))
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


## He sets himself for this step: soles still, hips turned by `hips_yaw`, sunk by `drop` and carried `shift` (x to his left, y ahead) over
## them. `feet` is (width, how far the left leads); zero = his feet stay where the clip has them. Ask every step; it eases in and out.
func brace(hips_yaw: float, drop: float, shift: Vector2, feet: Vector2 = Vector2.ZERO) -> void:
	_set = {"yaw": hips_yaw, "drop": drop, "shift": shift, "feet": feet}


## The weight his hand is wanted with, and where.
func wants(side: String) -> float:
	return float(_want[side][1])


func wanted_at(side: String) -> Vector3:
	return _want[side][0]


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


## Look round at a noise without leaving off what he is doing.
func glance_at(where: Vector3) -> void:
	_glance_at = where
	_glance_t = GLANCE


## Jump at a shot close by: he ducks his head and shoulders, comes up again and looks about for `watch` seconds.
func start(watch: float = 0.0) -> void:
	_start_t = START
	_alarm_t = watch


func _step_nerves(delta: float) -> void:
	_breath += delta * (2.6 if _alarm_t > 0.0 else 1.5)
	_turn_bone("Spine01", Vector3.RIGHT, 0.014 * sin(_breath))
	if _alarm_t > 0.0:                                                 # he looks this way and that for where it came from
		_alarm_t -= delta
		_turn_bone("Head", Vector3.UP, 0.22 * sin(_breath * 1.3) * smoothstep(0.0, 0.5, _alarm_t))
	_glance_t = maxf(0.0, _glance_t - delta)
	_start_t = maxf(0.0, _start_t - delta)
	var want: float = clampf(wrapf(yaw_to(_glance_at) - rotation.y - twist, -PI, PI), -1.15, 1.15) if _glance_t > 0.35 else 0.0
	glance = move_toward(glance, want, delta * 4.5)
	if absf(glance) > 0.001:
		_turn_bone("Spine", Vector3.UP, glance * 0.25)
		_turn_bone("Head", Vector3.UP, glance * 0.75)
	if _start_t > 0.0:
		var k: float = sin(PI * clampf(1.0 - _start_t / START, 0.0, 1.0))
		_turn_bone("Spine01", Vector3.RIGHT, 0.22 * k)
		_turn_bone("Head", Vector3.RIGHT, 0.20 * k)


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
	if _hips_at != Vector3.INF:
		skel.set_bone_pose_position(skel.find_bone("Hips"), _hips_at)
		_hips_at = Vector3.INF
	if _scrub >= 0.0:
		var at: float = minf(_scrub * ap.get_animation(clip).length, ap.get_animation(clip).length - 0.01)
		ap.seek(maxf(at - delta, 0.0), false)
		ap.advance(delta)                                          # lands on `at`, and carries the cross-fade on
	else:
		ap.advance(delta)
	_stand(delta)
	if absf(twist) > 0.001:
		for b in ["Spine02", "Spine01", "Spine"]:                    # the rig's chain runs Hips, Spine02, Spine01, Spine
			_turn_bone(b, Vector3.UP, twist / 3.0)
	if absf(look) > 0.001:
		_turn_bone("Head", Vector3.UP, look)
	if absf(nod) > 0.001:
		_turn_bone("Head", Vector3.RIGHT, nod)
	_step_nerves(delta)
	_ground(delta)


## His stance, laid over the clip: the one his work asked for, else the slow life of a man on his feet.
func _stand(delta: float) -> void:
	_sway_t += delta
	var chest: Vector2 = Vector2.ZERO                                  # turned, bent forward
	if _set.is_empty() and down == "" and clip in STANDS and _scrub < 0.0 and speed < 0.05 and life > 0.0:
		var own: float = float(absi(id.hash()) % 100) * 0.13
		var beat: float = sin((_sway_t + own) * TAU / (8.0 + fmod(own, 3.0)))
		var on: float = signf(beat) * smoothstep(0.15, 0.75, absf(beat))       # he stands on one leg a while, then on the other
		_set = {"yaw": -0.09 * on * life, "drop": (0.012 + 0.012 * absf(on)) * life, "shift": Vector2(0.034 * on * life, 0.0), "feet": Vector2.ZERO}
		chest = Vector2(0.06 * on, 0.018 * sin((_sway_t + own) * TAU / 3.7)) * life
	_set_w = move_toward(_set_w, 0.0 if _set.is_empty() else 1.0, delta * 2.2)
	if not _set.is_empty():
		if _set_was.is_empty():
			_set_was = _set
		var ease_: float = 1.0 - exp(-14.0 * delta)
		for k in _set:
			_set_was[k] = lerp(_set_was[k], _set[k], ease_)
	_set = {}
	if _set_w <= 0.0:
		_set_was = {}
		return
	var w: float = smoothstep(0.0, 1.0, _set_w)
	var to_sk: Transform3D = skel.global_transform.affine_inverse() * global_transform
	var up: Vector3 = (to_sk.basis * Vector3.UP).normalized()
	var ahead: Vector3 = (to_sk.basis * Vector3.BACK).normalized()
	var left: Vector3 = up.cross(ahead)
	var hips_b: int = skel.find_bone("Hips")
	var soles: Dictionary = {}
	for side in SIDES:
		var foot: int = skel.find_bone(side + "Foot")
		var now: Transform3D = skel.get_bone_global_pose(foot)
		var feet: Vector2 = _set_was.feet
		if feet.x > 0.01:
			var s: float = 1.0 if side == "Left" else -1.0
			var rest: Transform3D = skel.get_bone_global_rest(foot)
			var under: Vector3 = to_sk * Vector3(s * feet.x * 0.5, 0.0, s * feet.y * 0.5)
			var at: Vector3 = under + up * (rest.origin.dot(up) - to_sk.origin.dot(up))
			var turned: Basis = Basis(up, s * TOE_OUT) * rest.basis.orthonormalized()
			now = Transform3D(Basis(now.basis.get_rotation_quaternion().slerp(turned.get_rotation_quaternion(), w)), now.origin.lerp(at, w))
		soles[side] = now
	_keep(hips_b)
	_hips_at = skel.get_bone_pose_position(hips_b)
	var move: Vector3 = to_sk.basis * Vector3(_set_was.shift.x, -float(_set_was.drop), _set_was.shift.y)
	var over: int = skel.get_bone_parent(hips_b)
	var frame: Basis = skel.get_bone_global_pose(over).basis if over >= 0 else Basis.IDENTITY
	skel.set_bone_pose_position(hips_b, _hips_at + frame.inverse() * move * w)
	_turn_bone("Hips", Vector3.UP, float(_set_was.yaw) * w)
	for side in SIDES:
		var b: Array = LEGS.map(func(n: String) -> int: return skel.find_bone(side + n))
		for i in b:
			_keep(i)
		var sole: Transform3D = soles[side]
		var toes: Vector3 = (sole.basis.orthonormalized() * skel.get_bone_global_rest(b[2]).basis.orthonormalized().inverse() * ahead).slide(up).normalized()
		Ep2ArmIK.solve_two_bone(skel, b[0], b[1], b[2], sole.origin, (toes + left * (0.12 if side == "Left" else -0.12)).normalized())
		var shin: Quaternion = skel.get_bone_global_pose(b[1]).basis.get_rotation_quaternion()
		skel.set_bone_pose_rotation(b[2], (shin.inverse() * sole.basis.get_rotation_quaternion()).normalized())
	if chest != Vector2.ZERO:
		_turn_bone("Spine01", Vector3.UP, chest.x * w)
		_turn_bone("Spine01", Vector3.RIGHT, chest.y * w)


func _keep(b: int) -> void:
	if not _turned.has(b):
		_turned[b] = skel.get_bone_pose_rotation(b)


## Turn a posed bone about an axis of the whole body.
func _turn_bone(bone: String, axis: Vector3, angle: float) -> void:
	var b: int = skel.find_bone(bone)
	if b < 0:
		return
	_keep(b)
	var over: int = skel.get_bone_parent(b)
	var up: Quaternion = skel.get_bone_global_pose(over).basis.get_rotation_quaternion() if over >= 0 else Quaternion.IDENTITY
	skel.set_bone_pose_rotation(b, (up.inverse() * Quaternion(axis, angle) * up * skel.get_bone_pose_rotation(b)).normalized())


func _ground(delta: float) -> void:
	if down == "dead":
		return
	var y: float = float(ground_fn.call(position))
	position.y = move_toward(position.y, y, delta * 0.8)
	circle[0] = Vector2(position.x, position.z)


# ---------------------------------------------------------------- shot
func _joint(bone: String) -> Vector3:
	return (skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone))).origin


## Where a round along `dir` from `eye` meets him: {t, part, side, bone}, empty when it passes him by.
func shot_line(eye: Vector3, dir: Vector3, far: float) -> Dictionary:
	if gone or not visible:
		return {}
	var mid: Vector3 = global_position + Vector3.UP * height * 0.5
	var along: float = (mid - eye).dot(dir)
	if along < -height or (eye + dir * maxf(along, 0.0)).distance_to(mid) > height * 1.25:
		return {}
	var best: Dictionary = {}
	for l in LIMBS:
		var a: Vector3 = _joint(l[2])
		var b: Vector3 = _joint(l[3]) if skel.find_bone(l[3]) >= 0 else a + Vector3.UP * 0.2
		if l[0] == "chest":
			b = a.lerp(b, CHEST_TOP)
		var q: PackedVector3Array = Geometry3D.get_closest_points_between_segments(eye, eye + dir * far, a, b)
		var off: float = q[0].distance_to(q[1])
		if off >= float(l[4]):
			continue
		var t: float = maxf(0.02, (q[0] - eye).dot(dir) - sqrt(float(l[4]) * float(l[4]) - off * off))
		if t < far and (best.is_empty() or t < best.t):
			best = {"t": t, "part": l[0], "side": l[1], "bone": l[2]}
	return best


## A round has struck him at `hit` (from `shot_line`). `open_way(from, to) -> bool` says whether a body may lie along that ground. True
## when it kills him: a shot in the head, or any on a man already hurt.
func take_round(hit: Dictionary, dir: Vector3, eye: Vector3, open_way: Callable) -> bool:
	var kills: bool = hit.part == "head" or down == "hurt"
	var was_sitting: bool = down == "hurt" and down_t > float(HOLDS_OUT.get(wound.part, 1.0))
	var skin: Vector3 = _skin_under(eye, dir, hit.t)
	_mark(hit, skin, -dir)
	down_t = 0.0
	pool_at = Vector3.INF
	speed = 0.0
	twist = 0.0
	look = 0.0
	nod = 0.0
	release()
	if kills:
		_die(dir, open_way, was_sitting)
	else:
		down = "hurt"
		_yaw = _clear_yaw(rotation.y, SIT_OUT, 1.0, open_way)
	return kills


## A round into a man already dead: it only marks him.
func mark_body(hit: Dictionary, dir: Vector3, eye: Vector3) -> void:
	_mark(hit, _skin_under(eye, dir, hit.t), -dir)


## The skin nearest to where the round's line meets him.
func _skin_under(eye: Vector3, dir: Vector3, t: float) -> Vector3:
	var at: Vector3 = eye + dir * t
	var best: Vector3 = at
	var least: float = INF
	for p in Ep2SpatialFit.skinned_points(self, 3):
		var d: Vector3 = p - at
		var fwd: float = d.dot(dir)
		var score: float = (d - dir * fwd).length() * 3.0 + absf(fwd)
		if score < least:
			least = score
			best = p
	return best


func _mark(hit: Dictionary, at: Vector3, out: Vector3) -> void:
	var b: int = skel.find_bone(hit.bone)
	var hold := BoneAttachment3D.new()
	hold.name = "Wound"
	skel.add_child(hold)
	hold.bone_name = hit.bone
	hold.transform = skel.get_bone_global_pose(b)
	Ep2BloodFx.stain(hold, at + out * 0.006, out, 0.9)
	hit.local = (skel.global_transform * skel.get_bone_global_pose(b)).affine_inverse() * at
	wound = hit


func wound_at() -> Vector3:
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(wound.bone)) * (wound.local as Vector3)


## The way he may face with `out` metres of open ground on the `sign` side of him, as near `want` as there is one.
func _clear_yaw(want: float, out: float, sign: float, open_way: Callable) -> float:
	for turn in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.2, -2.2, 2.8, -2.8, PI]:
		var y: float = want + turn
		if open_way.call(global_position, global_position + Vector3(sin(y), 0.0, cos(y)) * out * sign):
			return y
	return want


func _die(dir: Vector3, open_way: Callable, sitting: bool) -> void:
	down = "dead"
	resting = false
	landed = false
	circle[0] = NOWHERE
	var long: float = height * LONG
	var floor_at := func(p: Vector3) -> float:
		return float(ground_fn.call(p)) if open_way.call(global_position, p) else NAN
	var flat := Vector2(dir.x, dir.z)
	var fall: float = atan2(flat.x, flat.y) if flat.length() > 0.2 and absf(wrapf(atan2(flat.x, flat.y) - rotation.y - PI, -PI, PI)) < 1.7 else rotation.y + PI
	_lie = Ep2CorpseSettle.lie(Vector3(position.x, float(ground_fn.call(position)), position.z), fall, long, floor_at)
	if is_nan(float(_lie.y)):
		_lie.y = float(ground_fn.call(position))
	_yaw = float(_lie.yaw) - PI
	_measure_lie()
	_scrub = -1.0
	clip = "Fall"
	ap.play("Fall", 0.12)
	ap.speed_scale = 1.15
	if sitting:
		ap.seek(ap.get_animation("Fall").length * 0.45, false)


## How far his back is from the ground in the Fall clip's last pose: his own build decides it.
func _measure_lie() -> void:
	var keep: Array = []
	for b in skel.get_bone_count():
		keep.append([skel.get_bone_pose_position(b), skel.get_bone_pose_rotation(b)])
	var a: Animation = ap.get_animation("Fall")
	for t in a.get_track_count():
		var b: int = skel.find_bone(a.track_get_path(t).get_concatenated_subnames())
		if b < 0:
			continue
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			skel.set_bone_pose_position(b, a.position_track_interpolate(t, a.length))
		else:
			skel.set_bone_pose_rotation(b, a.rotation_track_interpolate(t, a.length))
	skel.force_update_all_bone_transforms()
	var low: float = INF
	for p in Ep2SpatialFit.skinned_points(self, 5):
		low = minf(low, p.y)
	_lift = global_position.y - low if low < INF else 0.0
	for b in keep.size():
		skel.set_bone_pose_position(b, keep[b][0])
		skel.set_bone_pose_rotation(b, keep[b][1])
	skel.force_update_all_bone_transforms()


## A man who is down, one step: he falls, or holds his wound and sinks to the ground. `watch` is what a resting man looks at (INF: nothing).
func step_down(delta: float, watch: Vector3 = Vector3.INF, seen: bool = true) -> void:
	if gone or landed:
		return
	down_t += delta
	if down == "dead":
		_fall(delta)
	else:
		_nurse(delta, watch)
		step(delta, seen)


func _fall(delta: float) -> void:
	var a: Animation = ap.get_animation("Fall")
	step(delta)
	rotation.y = lerp_angle(rotation.y, _yaw, 1.0 - exp(-9.0 * delta))
	var k: float = smoothstep(0.25, FALL_LIE, ap.current_animation_position / a.length if ap.is_playing() else 1.0)
	body.rotation.x = float(_lie.pitch) * k
	body.rotation.z = float(_lie.roll) * k
	body.position.y = _lift * k
	var y: float = float(_lie.y)
	if position.y > y + 0.001:
		_drop += 9.8 * delta
		position.y = maxf(y, position.y - _drop * delta)
	else:
		position.y = move_toward(position.y, y, delta)
	if not ap.is_playing() and absf(position.y - y) < 0.002:
		landed = true
		rotation.y = _yaw
		pool_at = _on_ground(wound_at())


func _nurse(delta: float, watch: Vector3) -> void:
	var up_for: float = 0.0 if resting else float(HOLDS_OUT[wound.part])
	if down_t < up_for:
		var sink: float = 0.30 if wound.part != "leg" else 0.55
		turn_to(_yaw, delta, 1.4)
		scrub("Stoop", sink * smoothstep(0.0, 0.35, down_t) + 0.03 * sin(down_t * 8.0), 0.15)
		nod = 0.30 * smoothstep(0.0, 0.3, down_t)
	else:
		turn_to(_yaw, delta, 4.0)
		play("Sit", 1.0, 0.0 if resting and down_t < 0.2 else 0.7)
		var t: float = down_t
		nod = (0.10 if resting else 0.30) + 0.03 * sin(t * (1.6 if resting else 3.4))
		var see: float = 0.0
		if resting and watch != Vector3.INF and global_position.distance_to(watch) < 9.0:
			see = clampf(wrapf(yaw_to(watch) - rotation.y, -PI, PI), -0.9, 0.9)
		look = move_toward(look, see, delta * 1.2)
		if pool_at == Vector3.INF and down_t > up_for + 1.2 and not resting:
			pool_at = _on_ground(wound_at())
	_clutch()


func _on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, float(ground_fn.call(p)), p.z)


## His hands go to the wound: the other hand to an arm, both to anything else.
func _clutch() -> void:
	var at: Vector3 = wound_at()
	var from: Vector3 = _joint(wound.bone)
	for side in SIDES:
		if wound.part == "arm" and side == wound.side:
			reach(side, hand(side), 0.0)
			continue
		var to: Vector3 = at + global_basis.x.normalized() * (0.05 if side == "Left" else -0.05)
		if wound.part != "arm" and side == "Left" and resting:
			reach(side, hand(side), 0.0)
			continue
		reach(side, within_reach(to, 0.05), 1.0, 0.35, Vector3.ZERO, (from - at).normalized() if from.distance_to(at) > 0.01 else Vector3.ZERO)


## Clean cloth round the wound, and he sits quietly at `p` facing `yaw`.
func patch_up(p: Vector3, yaw: float) -> void:
	for old in skel.find_children("Wound*", "BoneAttachment3D", false, false):
		old.queue_free()
	if not resting:
		_bind()
	resting = true
	down_t = 0.0
	pool_at = _on_ground(p)
	stand_at(p, yaw)
	_yaw = yaw
	speed = 0.0
	release()
	step_down(0.05)


func _bind() -> void:
	var b: int = skel.find_bone(wound.bone)
	var pose: Transform3D = skel.get_bone_global_pose(b)
	var child: int = -1
	for l in LIMBS:
		if l[2] == wound.bone:
			child = skel.find_bone(l[3])
	var axis: Vector3 = (pose.affine_inverse() * skel.get_bone_global_pose(child).origin) if child >= 0 else Vector3.UP * 0.1
	var long: float = axis.length()
	var up: Vector3 = axis.normalized()
	var trunk: bool = wound.part in ["chest", "belly"]
	var at: float = clampf((wound.local as Vector3).dot(up), long * (0.55 if trunk else 0.25), long * (0.9 if trunk else 0.75))
	var x: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.8 else Vector3.BACK).normalized()
	var z: Vector3 = x.cross(up)
	var half: float = (0.085 if trunk else 0.055) / body.scale.x
	var pts := PackedVector3Array()
	for from in (["Hips", "Spine02", "Spine01", "Spine"] if trunk else [wound.bone]):
		pts.append_array(Ep2SpatialFit.skinned_bone_points(self, from, 0.2 if trunk else 0.5, 1))
	var inv: Transform3D = (skel.global_transform * pose).affine_inverse()
	var rows: Array = []
	for r in WRAP_ROWS:
		rows.append(_girth(pts, inv, up, x, z, at + half * (2.0 * r / (WRAP_ROWS - 1) - 1.0), half * 0.45))
	if rows.any(func(g: Array) -> bool: return g.is_empty()):
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var hit: Vector3 = wound.local
	var mid_row: Vector2 = rows[WRAP_ROWS / 2][WRAP]
	var hit_at: float = atan2(hit.dot(z) - mid_row.y, hit.dot(x) - mid_row.x)    # the round's side of him
	for r in WRAP_ROWS - 1:
		for i in WRAP:
			var ring: Array = []
			for c in [[r, i], [r + 1, i], [r, i + 1], [r + 1, i + 1]]:
				var a: float = TAU * float(c[1]) / WRAP
				var h: float = at + half * (2.0 * c[0] / (WRAP_ROWS - 1) - 1.0)
				var mid: Vector2 = rows[c[0]][WRAP]
				ring.append(up * h + x * mid.x + z * mid.y + (x * cos(a) + z * sin(a)) * (float(rows[c[0]][c[1] % WRAP]) + (0.012 if trunk else 0.006) / body.scale.x))
			for v in [0, 2, 1, 2, 3, 1]:
				var row: int = r + v % 2
				var turn: float = TAU * float(i + v / 2) / WRAP
				var soak: float = clampf(1.6 - absf(angle_difference(turn, hit_at)) / 0.35 - absf(row - WRAP_ROWS / 2) * 0.45, 0.0, 1.0)
				st.set_color((FOLD if row % 2 == 1 else WHITE).lerp(SOAKED, soak))
				st.add_vertex(ring[v])
	st.generate_normals()
	var cloth := StandardMaterial3D.new()
	cloth.vertex_color_use_as_albedo = true
	cloth.roughness = 1.0
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	var band := MeshInstance3D.new()
	band.name = "Bandage"
	band.mesh = st.commit()
	band.material_override = cloth
	var hold := BoneAttachment3D.new()
	hold.name = "BandageHold"
	skel.add_child(hold)
	hold.bone_name = wound.bone
	hold.add_child(band)


## How far the skin is from his middle all the way round at height `at`, and last where that middle is off the bone's axis. A few stray
## points (a cuff, a shoulder) do not count.
func _girth(pts: PackedVector3Array, inv: Transform3D, up: Vector3, x: Vector3, z: Vector3, at: float, near: float) -> Array:
	var got: Array = []
	for i in WRAP:
		got.append([])
	var slab: Array = []
	for p in pts:
		var l: Vector3 = inv * p
		if absf(l.dot(up) - at) <= near:
			slab.append(Vector2(l.dot(x), l.dot(z)))
	if slab.size() < 6:
		return []
	var box := Rect2(slab[0], Vector2.ZERO)
	for q in slab:
		box = box.expand(q)
	var mid: Vector2 = box.get_center()
	var all: Array = []
	for q in slab:
		var d: Vector2 = (q as Vector2) - mid
		(got[posmod(roundi(d.angle() / TAU * WRAP), WRAP)] as Array).append(d.length())
		all.append(d.length())
	all.sort()
	var usual: float = all[all.size() / 2]
	var rim: Array = []
	for i in WRAP:
		var here: Array = (got[i] as Array).filter(func(r: float) -> bool: return r < usual * 1.6)
		here.sort()
		rim.append(here[int(here.size() * 0.8)] if not here.is_empty() else -1.0)
	for i in WRAP:                                                    # a bare stretch takes its neighbours' width
		if float(rim[i]) < 0.0:
			var a: int = 1
			while float(rim[posmod(i - a, WRAP)]) < 0.0 and a < WRAP: a += 1
			rim[i] = maxf(float(rim[posmod(i - a, WRAP)]), 0.0)
	var smooth: Array = []
	for i in WRAP:                                                    # cloth is drawn straight over a hollow
		smooth.append(maxf(rim[i], (float(rim[i - 1]) + float(rim[(i + 1) % WRAP])) * 0.5))
	smooth.append(mid)
	return smooth


## The undertaker has been.
func carry_off() -> void:
	gone = true
	visible = false
	circle[0] = NOWHERE


## The ground he takes up, for others to go round.
func body_points() -> Array:
	if gone:
		return []
	if down == "dead":
		var back: Vector3 = -Vector3(sin(_yaw), 0.0, cos(_yaw)) * height
		return [global_position, global_position + back * 0.5, global_position + back * 0.95]
	if down == "hurt" and down_t > 0.5:
		return [global_position, global_position + Vector3(sin(_yaw), 0.0, cos(_yaw)) * SIT_OUT * 0.8]
	return [global_position]


## How far from his wound the nearer of the hands he puts to it is meant to rest (INF: neither is).
func held_wound() -> float:
	var least: float = INF
	for side in SIDES:
		if float(_want[side][1]) > 0.5:
			least = minf(least, (_want[side][0] as Vector3).distance_to(wound_at()))
	return least
