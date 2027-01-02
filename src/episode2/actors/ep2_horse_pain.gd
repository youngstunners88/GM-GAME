extends SkeletonModifier3D
## A wounded horse. It throws its head up as it is struck, runs from the shot if it is free to, and from then on it is lame: the head goes
## up each time the sore leg takes weight, that leg is carried short, and standing it is rested on the toe. Laid over whatever gait it is in.

const GAIT := preload("res://src/episode2/actors/ep2_horse_gait.gd")
const START_S := 0.75                         # seconds the first throw of the head lasts
const BOLT_MPS := 7.4
const LIMP_MPS := 1.15
const BOLT_ACCEL := 9.0
const EASE := 3.4                             # m/s^2 it slows by once it is far enough away
const TURN := 2.9                             # rad/s at a run
const FEEL: Array = [0.25, 0.7, 1.4, 2.4, 3.5]   # metres ahead it looks for open ground
const WAYS: Array = [0.0, 0.35, -0.35, 0.7, -0.7, 1.1, -1.1, 1.6, -1.6, 2.2, -2.2, PI]

enum Flight { NONE, BOLT, LIMP, DONE }

var horse: Node3D                             # the actor that is moved
var nose_x: bool = true                       # the actor's own nose is its +x (else +z)
var anim: AnimationPlayer
var sore: String = "FL"
var pain: float = 0.0                         # 0 sound .. 1 can hardly use the leg
var flight: int = Flight.NONE
var speed: float = 0.0
var _start: float = INF                       # seconds since it was last struck
var _t: float = 0.0
var _load: float = 0.0                        # how much weight the sore leg has, eased
var _low: float = INF                         # the lowest the sore hoof has been lately: the ground
var _way_open: Callable
var _place: Callable
var _from := Vector3.ZERO
var _run_m: float = 0.0
var _limp_m: float = 0.0
var _gone: float = 0.0


static func of(who: Node3D) -> Node:
	return who.find_child("HorsePain", true, false) if who != null else null


## The horse is struck at `at` (world) by something coming along `dir`; `lives` wounds are still left in it. Returns its HorsePain, or null.
static func hurt(who: Node3D, at: Vector3, lives: int) -> Node:
	var p: Node = of(who)
	if p == null:
		var frame: Ep2HorseFrame = Ep2HorseFrame.of(who)
		if frame == null:
			return null
		p = (load("res://src/episode2/actors/ep2_horse_pain.gd") as GDScript).new()
		p.name = "HorsePain"
		p.horse = who
		for node in who.find_children("*", "AnimationPlayer", true, false):
			p.anim = node
			break
		frame.skel.add_child(p)
		var nose: Vector3 = Ep2ShotLine.relative(frame.skel, who).basis.x
		p.nose_x = absf(nose.x) > absf(nose.z)
	p._struck(at, lives)
	return p


## A horse with `wounds` old wounds goes lame without being struck now; 0 makes it sound again.
static func lame(who: Node3D, wounds: int) -> void:
	var p: Node = of(who)
	if wounds <= 0:
		if p != null and not p.is_fleeing():
			p.ease_off()
	elif p == null or p.pain <= 0.0:
		p = hurt(who, who.global_transform * Vector3.ZERO if who.is_inside_tree() else Vector3.ZERO, 3 - wounds)
		if p != null:
			p._start = INF


func _struck(at: Vector3, lives: int) -> void:
	var sk: Skeleton3D = get_parent()
	var p: Vector3 = sk.global_transform.affine_inverse() * at if sk.is_inside_tree() else at
	var was: float = pain
	pain = maxf(was, 1.0 if lives <= 1 else 0.68)
	if was <= 0.0:
		sore = ("F" if p.x > -0.25 else "H") + ("L" if p.z < 0.05 else "R")
	_start = 0.0
	active = true


## Free of anybody's hand, it runs from `from` (world). `open` says whether its middle may stand at a point of its parent's space;
## `place` puts it at a point facing a yaw (empty: on the flat). It runs `run_m`, limps on `limp_m` and stands.
func bolt(from: Vector3, open: Callable, run_m: float = 30.0, limp_m: float = 9.0, place: Callable = Callable()) -> void:
	if horse == null or not horse.is_inside_tree():
		return
	_from = (horse.get_parent() as Node3D).to_local(from)
	_way_open = open
	_place = place
	_run_m = run_m
	_limp_m = limp_m
	_gone = 0.0
	flight = Flight.BOLT


func is_fleeing() -> bool:
	return flight in [Flight.BOLT, Flight.LIMP]


## It is mended (or dead): the body is its own again.
func ease_off() -> void:
	pain = 0.0
	flight = Flight.NONE
	speed = 0.0
	_start = INF
	active = false


## Down for good.
func drop() -> void:
	ease_off()
	queue_free()


func heading() -> float:
	return horse.rotation.y + (PI * 0.5 if nose_x else 0.0)          # the yaw its nose points along (atan2(x, z))


func _process(delta: float) -> void:
	step(delta)


func step(delta: float) -> void:
	if not active:
		return
	_t += delta
	_start += delta
	if is_fleeing():
		_flee(delta)


func _flee(delta: float) -> void:
	var here: Vector3 = horse.position
	var away := Vector2(here.x - _from.x, here.z - _from.z)
	var yaw: float = heading()
	var want: float = atan2(away.x, away.y) if flight == Flight.BOLT and _gone < _run_m * 0.5 else yaw
	var best: float = INF
	var go: float = NAN
	for turn in WAYS:
		var way: float = want + float(turn)
		var cost: float = absf(float(turn)) + 0.45 * absf(angle_difference(yaw, way))
		if cost >= best:
			continue
		var ahead := Vector3(sin(way), 0.0, cos(way))
		if FEEL.all(func(m: float) -> bool: return _way_open.call(here + ahead * m)):
			best = cost
			go = way
	var goal: float = 0.0 if is_nan(go) else (BOLT_MPS if flight == Flight.BOLT else LIMP_MPS)
	if not is_nan(go):
		var off: float = angle_difference(yaw, go)
		goal *= clampf(1.25 - absf(off) / 1.1, 0.0, 1.0)          # it spins on its hocks first, then goes
		yaw += clampf(off, -TURN * delta, TURN * delta)
	speed = move_toward(speed, goal, (BOLT_ACCEL if goal > speed else EASE if flight == Flight.LIMP and not is_nan(go) else BOLT_ACCEL * 1.6) * delta)
	var next: Vector3 = here + Vector3(sin(yaw), 0.0, cos(yaw)) * speed * delta
	if not _way_open.call(next) and _way_open.call(here):
		next = here
		speed = 0.0
	var gone: float = Vector2(next.x - here.x, next.z - here.z).length()
	_gone += gone
	if flight == Flight.LIMP and speed <= LIMP_MPS + 0.1:
		_limp_m -= gone
	if _place.is_valid():
		_place.call(next, yaw)
	else:
		horse.position = Vector3(next.x, here.y, next.z)
		horse.rotation.y = yaw - (PI * 0.5 if nose_x else 0.0)
	GAIT.drive(anim, speed)
	if flight == Flight.BOLT and (_gone >= _run_m or _start > 9.0):
		flight = Flight.LIMP
	elif flight == Flight.LIMP and (_limp_m <= 0.0 or _start > 24.0):
		flight = Flight.DONE
		speed = 0.0
		GAIT.drive(anim, 0.0, 0.4)


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or pain <= 0.0:
		return
	var hoof: float = sk.get_bone_global_pose(sk.find_bone(sore + "_ho")).origin.y
	_low = minf(_low + 0.0006, hoof)
	var moving: bool = anim != null and anim.is_playing() and GAIT.is_travelling(anim.current_animation)
	var bears: float = 1.0 - smoothstep(0.015, 0.06, hoof - _low)
	_load = lerpf(_load, bears if moving else 1.0, 0.35)
	var fore: bool = sore.begins_with("F")
	var fast: float = 0.55 if GAIT.is_galloping(anim) else 1.0
	var side: float = -1.0 if sore.ends_with("L") else 1.0
	# the sore leg gives under him: knee and fetlock bent, so the hoof barely takes the ground
	var give: float = pain * _load * (0.62 if moving else 0.95) * fast
	_bend(sk, sore + "_up", (-0.30 if fore else -0.26) * give)
	_bend(sk, sore + "_lo", (0.62 if fore else 0.50) * give)
	_bend(sk, sore + "_ho", 0.55 * give)
	# the head goes up as the sore leg lands and drops as the sound one does (behind: the other way about); standing it hangs
	var nod: float = (0.20 - 0.34 * _load) * (1.0 if fore else -0.7) if moving else 0.46 + 0.04 * sin(_t * 2.1)
	_bend(sk, "neck1", nod * pain * fast)
	_bend(sk, "head", -nod * pain * 0.35 * fast)
	_tip(sk, "spine", -side * 0.045 * _load * pain)
	if not moving:
		_bend(sk, "spine", 0.008 * sin(_t * 5.2))                  # blowing hard
	# struck: the head flies up, the quarters drop, the tail clamps
	if _start < START_S:
		var k: float = sin(PI * clampf(_start / START_S, 0.0, 1.0))
		_bend(sk, "neck1", -0.50 * k)
		_bend(sk, "neck2", -0.22 * k)
		_bend(sk, "head", 0.34 * k)
		_bend(sk, "spine", -0.07 * k)
		_bend(sk, "tail1", 0.45 * k)


## Turn `bone` about the horse's own left-right axis: + carries a leg back, the head down.
func _bend(sk: Skeleton3D, bone: String, angle: float) -> void:
	_turn(sk, bone, Vector3(0, 0, -1), angle)


func _tip(sk: Skeleton3D, bone: String, angle: float) -> void:
	_turn(sk, bone, Vector3(1, 0, 0), angle)


func _turn(sk: Skeleton3D, bone: String, axis: Vector3, angle: float) -> void:
	var i: int = sk.find_bone(bone)
	if i < 0 or absf(angle) < 1e-5:
		return
	var parent: int = sk.get_bone_parent(i)
	var up: Quaternion = sk.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(i, (up.inverse() * Quaternion(axis, angle) * up * sk.get_bone_pose_rotation(i)).normalized())
