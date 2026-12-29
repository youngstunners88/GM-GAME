class_name Ep2CowRig
extends RefCounted

const PITCH := Vector3(0.0, 0.0, 1.0)
const YAW := Vector3(0.0, 1.0, 0.0)
const SIDE := Vector3(1.0, 0.0, 0.0)
const BONES := ["Hips", "Spine", "Neck", "Neck2", "Head", "Ear_L", "Ear_R", "Tail1", "Tail2", "Tail3",
	"Leg_FL_Upper", "Leg_FL_Lower", "Leg_FL_Hoof", "Leg_FR_Upper", "Leg_FR_Lower", "Leg_FR_Hoof",
	"Leg_BL_Upper", "Leg_BL_Lower", "Leg_BL_Hoof", "Leg_BR_Upper", "Leg_BR_Lower", "Leg_BR_Hoof"]
const GRAZE_CYCLE := 14.0                   # s: crop ~10 s, lift the head and look round, crop again
const EASE := 6.0                           # 1/s: how fast the bones follow a new target
const EASE_FAST := 16.0                     # struggling
const LEGS := ["FL", "FR", "BL", "BR"]
## Her neck's two halves share a bend. Down at the grass it also reaches: each half is this much longer, as a cow's neck stretches.
const GRAZE_NECK := -1.65
const GRAZE_HEAD := 0.30
const GRAZE_DIP := -0.10
const NECK_SHARE := 0.6
const REACH := 0.65
const MUZZLE := Vector3(1.09, 1.18, 0.0)    # her lips at rest, in the skeleton's frame
const STEP_AT := 0.12                       # m a hoof may be left behind before she picks it up
const STEP_S := 0.32
const STEP_LIFT := 0.13

var skeleton: Skeleton3D = null
## The neck's and head's pitch together as it is now (rad; < 0 head down to the grass, > 0 nose raised). The gate reads it.
var head_pitch: float = 0.0
var _idx: Dictionary = {}                   # bone -> index
var _rest: Dictionary = {}                  # bone -> rest rotation (Quaternion)
var _axes: Dictionary = {}                  # bone -> [pitch, yaw, side] axes in the bone's own frame
var _target: Dictionary = {}                # bone -> Vector3(pitch, yaw, side) wanted (rad)
var _now: Dictionary = {}                   # bone -> Vector3 as it is
var _reach_want: float = 0.0
var _reach_now: float = 0.0
var _seed: float = 0.0
var _fast: bool = false
var _cow: Node3D = null
var _planted: Dictionary = {}               # leg -> hoof position in the cow's parent frame
var _swing: Dictionary = {}                 # leg -> [lift-off position, 0..1]
var steps_taken: int = 0


## The rig of an instanced ranch_cow.glb, or null when the model has no skeleton (then nothing moves: never a broken pose).
static func attach(cow: Node3D, seed: float = 0.0) -> Ep2CowRig:
	if cow == null:
		return null
	var sk: Skeleton3D = null
	for n in cow.find_children("*", "Skeleton3D", true, false):
		sk = n as Skeleton3D
		break
	if sk == null:
		return null
	var r := Ep2CowRig.new()
	r.skeleton = sk
	r._cow = cow
	r._seed = seed
	for b in BONES:
		var i: int = sk.find_bone(b)
		if i < 0:
			continue
		r._idx[b] = i
		r._rest[b] = sk.get_bone_rest(i).basis.get_rotation_quaternion()
		var g: Basis = sk.get_bone_global_rest(i).basis.orthonormalized().inverse()
		r._axes[b] = [(g * PITCH).normalized(), (g * YAW).normalized(), (g * SIDE).normalized()]
		r._target[b] = Vector3.ZERO
		r._now[b] = Vector3.ZERO
	return r if r._idx.has("Neck") and r._idx.has("Head") else null


func _want(bone: String, pitch: float, yaw: float = 0.0, side: float = 0.0) -> void:
	if _target.has(bone):
		_target[bone] = Vector3(pitch, yaw, side)


## The whole neck bent by this much, shared by its two halves.
func _neck(pitch: float, yaw: float = 0.0) -> void:
	_want("Neck", pitch * NECK_SHARE, yaw * NECK_SHARE)
	_want("Neck2", pitch * (1.0 - NECK_SHARE), yaw * (1.0 - NECK_SHARE))


func _clear() -> void:
	_reach_want = 0.0
	for b in _target:
		_target[b] = Vector3.ZERO


## Smooth 0..1..0 pulse of `width` s starting at `start` inside a looping time `t`.
static func _pulse(t: float, start: float, width: float) -> float:
	var u: float = (t - start) / width
	if u <= 0.0 or u >= 1.0:
		return 0.0
	return sin(u * PI)


static func _smooth(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## Head down, cropping. `t` is her own clock (s).
func graze(t: float) -> void:
	_fast = false
	_clear()
	var tt: float = t + _seed * 5.3
	var c: float = fmod(tt, GRAZE_CYCLE)
	# up = 0 cropping, 1 head half up (chewing, looking round) from 9.5 to 12.5 s of each cycle
	var up: float = _smooth(9.3, 10.1, c) * (1.0 - _smooth(12.2, 13.2, c))
	var bite: float = maxf(0.0, sin(tt * TAU / 1.15)) ** 3          # the tug: head jerks up a touch as she tears the grass
	var sweep: float = 0.16 * sin(tt * 0.55 + _seed)                  # the muzzle works across the patch
	var look: float = 0.45 * sin((c - 9.3) * 0.9) * up                # looking round while she chews
	var chew: float = 0.03 * sin(tt * 9.0) * up
	_neck(lerpf(GRAZE_NECK, -0.25, up) + 0.05 * bite, lerpf(sweep, look * 0.6, up))
	_want("Head", lerpf(GRAZE_HEAD + 0.10 * bite, -0.12 + chew, up), lerpf(0.08 * bite * signf(sweep + 0.01), look * 0.4, up))
	_want("Spine", lerpf(GRAZE_DIP, 0.0, up))                          # the withers dip with the head down
	_reach_want = 1.0 - up
	# a hoof shifted forward now and then (front while cropping, a hind one after looking round)
	var fl: float = _pulse(c, 4.2, 0.9)
	var br: float = _pulse(c, 12.6, 1.0)
	var give: float = 1.0 - up                                         # her front knees give forward as the withers dip
	_want("Leg_FL_Upper", 0.18 * fl + 0.2 * give)
	_want("Leg_FL_Lower", -0.85 * fl - 0.4 * give)
	_want("Leg_FR_Upper", 0.2 * give)
	_want("Leg_FR_Lower", -0.4 * give)
	_want("Leg_FL_Hoof", 0.35 * fl)
	_want("Leg_BR_Upper", 0.22 * br)
	_want("Leg_BR_Lower", -0.45 * br)
	_want("Leg_BR_Hoof", 0.3 * br)
	_ears(tt, up)
	_tail(tt, 0.35)


## Startled: head up fast toward the light, ears pricked. `k` 0..1 how far into it.
func alert(t: float, k: float) -> void:
	_fast = true
	_clear()
	_neck(lerpf(GRAZE_NECK, 0.15, k), 0.1 * sin(t * 2.0) * k)
	_want("Head", lerpf(GRAZE_HEAD, 0.2, k))
	_reach_want = 1.0 - k
	_want("Ear_L", 0.0, 0.0, -0.35 * k)
	_want("Ear_R", 0.0, 0.0, 0.35 * k)
	_tail(t, 0.9)


## Nose to the sky where her friend went, slowly searching it. `calling` stretches the neck as she moos.
func sky(t: float, calling: float = 0.0) -> void:
	_fast = false
	_clear()
	var scan: float = 0.35 * sin(t * 0.3 + _seed) + 0.1 * sin(t * 0.83)
	_neck(0.42 + 0.05 * sin(t * 0.45) + 0.12 * calling, scan)
	_want("Head", 0.5 + 0.08 * sin(t * 0.37) + 0.18 * calling, scan * 0.4)
	_want("Ear_L", 0.0, 0.0, -0.2 + 0.1 * sin(t * 0.7))
	_want("Ear_R", 0.0, 0.0, 0.2 - 0.1 * sin(t * 0.7 + 1.0))
	_want("Leg_FL_Upper", 0.04)
	_tail(t, 0.25)


## In the beam: kicking at nothing, head tossing, tail thrashing. `amount` 0..1.
func struggle(t: float, amount: float) -> void:
	_fast = true
	_clear()
	var legs := ["FL", "FR", "BL", "BR"]
	for i in legs.size():
		var ph: float = t * 11.0 + float(i) * 1.7
		var front: bool = i < 2
		_want("Leg_%s_Upper" % legs[i], amount * 0.32 * sin(ph))
		_want("Leg_%s_Lower" % legs[i], amount * (0.35 + 0.35 * sin(ph + 1.2)) * (-1.0 if front else 1.0))
		_want("Leg_%s_Hoof" % legs[i], amount * 0.3 * sin(ph + 2.0))
	_neck(amount * (0.3 + 0.25 * sin(t * 5.0)), amount * 0.3 * sin(t * 3.1))
	_want("Head", amount * (0.2 + 0.3 * sin(t * 5.0 + 0.8)))
	_want("Spine", amount * 0.06 * sin(t * 4.0))
	_want("Ear_L", 0.0, 0.0, amount * 0.5)
	_want("Ear_R", 0.0, 0.0, -amount * 0.5)
	_want("Tail1", amount * -0.35, 0.0, amount * 0.6 * sin(t * 9.0))
	_want("Tail2", 0.0, 0.0, amount * 0.6 * sin(t * 9.0 - 0.7))
	_want("Tail3", 0.0, 0.0, amount * 0.6 * sin(t * 9.0 - 1.4))


func _ears(t: float, up: float) -> void:
	# a flick of one ear every few seconds (flies), the other a beat later; more alert while the head is up
	var f1: float = _pulse(fmod(t * 1.0 + _seed * 2.0, 3.7), 0.0, 0.25)
	var f2: float = _pulse(fmod(t * 1.0 + _seed * 3.0 + 1.6, 4.9), 0.0, 0.22)
	_want("Ear_L", 0.25 * f1, 0.0, -0.15 * up - 0.3 * f1)
	_want("Ear_R", 0.25 * f2, 0.0, 0.15 * up + 0.3 * f2)


func _tail(t: float, base: float) -> void:
	# swishes in bursts (flies), each joint following the one above it
	var burst: float = maxf(base, _smooth(0.55, 0.9, sin(t * 0.37 + _seed * 4.0)))
	var w: float = 3.1
	_want("Tail1", 0.0, 0.0, 0.18 * burst * sin(t * w))
	_want("Tail2", 0.0, 0.0, 0.35 * burst * sin(t * w - 0.7))
	_want("Tail3", 0.0, 0.0, 0.45 * burst * sin(t * w - 1.4))


## Eases every bone toward its target and writes the pose. Call once a frame after one of the poses above.
func commit(delta: float, hooves_down: bool = false) -> void:
	if skeleton == null or not is_instance_valid(skeleton):
		return
	var k: float = 1.0 - exp(-(EASE_FAST if _fast else EASE) * delta)
	for b in _idx:
		var now: Vector3 = (_now[b] as Vector3).lerp(_target[b] as Vector3, k)
		_now[b] = now
		var ax: Array = _axes[b]
		var q := Quaternion(ax[0] as Vector3, now.x) * Quaternion(ax[1] as Vector3, now.y) * Quaternion(ax[2] as Vector3, now.z)
		skeleton.set_bone_pose_rotation(_idx[b], (_rest[b] as Quaternion) * q)
	_reach_now = lerpf(_reach_now, _reach_want, k)
	for b in ["Neck2", "Head"]:
		if _idx.has("Neck2"):
			skeleton.set_bone_pose_position(_idx[b], skeleton.get_bone_rest(_idx[b]).origin * (1.0 + REACH * _reach_now))
	head_pitch = 0.0
	for b in ["Neck", "Neck2", "Head"]:
		head_pitch += (_now[b] as Vector3).x if _now.has(b) else 0.0
	if hooves_down:
		_keep_hooves(delta)
	else:
		_planted.clear()
		_swing.clear()


## Skeleton space -> the cow's parent frame.
func _to_ground() -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = skeleton
	while n is Node3D:
		xf = (n as Node3D).transform * xf
		if n == _cow:
			break
		n = n.get_parent()
	return xf


## Hooves stay where they stand while her body turns over them; one left behind is lifted and set down again, one leg at a time.
func _keep_hooves(delta: float) -> void:
	var to_ground: Transform3D = _to_ground()
	var back: Transform3D = to_ground.affine_inverse()
	for leg in LEGS:
		var upper: int = _idx.get("Leg_%s_Upper" % leg, -1)
		var lower: int = _idx.get("Leg_%s_Lower" % leg, -1)
		var hoof: int = _idx.get("Leg_%s_Hoof" % leg, -1)
		if upper < 0 or lower < 0 or hoof < 0:
			continue
		var home: Vector3 = to_ground * skeleton.get_bone_global_rest(hoof).origin
		if not _planted.has(leg):
			_planted[leg] = home
		var at: Vector3 = _planted[leg]
		if not _swing.has(leg) and _swing.is_empty() and at.distance_to(home) > STEP_AT:
			_swing[leg] = [at, 0.0]
			steps_taken += 1
		if _swing.has(leg):
			var row: Array = _swing[leg]
			var u: float = minf(1.0, float(row[1]) + delta / STEP_S)
			row[1] = u
			at = (row[0] as Vector3).lerp(home, smoothstep(0.0, 1.0, u)) + Vector3.UP * STEP_LIFT * sin(u * PI)
			if u >= 1.0:
				_planted[leg] = home
				_swing.erase(leg)
		_reach(upper, lower, hoof, back * at)
		_set_global_basis(hoof, skeleton.get_bone_global_rest(hoof).basis)


## How high her lips are over the ground she stands on (m).
func muzzle_height() -> float:
	var head: int = _idx["Head"]
	return (_to_ground() * (skeleton.get_bone_global_pose(head) * skeleton.get_bone_global_rest(head).affine_inverse() * MUZZLE)).y


## The hoof position in the cow's parent frame as posed now (the gate reads it).
func hoof_at(leg: String) -> Vector3:
	return _to_ground() * skeleton.get_bone_global_pose(_idx["Leg_%s_Hoof" % leg]).origin


func _reach(upper: int, lower: int, hoof: int, target: Vector3) -> void:
	for pass_i in 8:
		for bone in [lower, upper]:
			var pose: Transform3D = skeleton.get_bone_global_pose(bone)
			var tip: Vector3 = skeleton.get_bone_global_pose(hoof).origin - pose.origin
			var want: Vector3 = target - pose.origin
			if tip.length() < 0.001 or want.length() < 0.001 or tip.normalized().dot(want.normalized()) > 0.999999:
				continue
			_set_global_basis(bone, Basis(Quaternion(tip.normalized(), want.normalized())) * pose.basis)


func _set_global_basis(bone: int, basis: Basis) -> void:
	var parent: int = skeleton.get_bone_parent(bone)
	var up: Basis = skeleton.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	skeleton.set_bone_pose_rotation(bone, (up.orthonormalized().inverse() * basis.orthonormalized()).get_rotation_quaternion())
