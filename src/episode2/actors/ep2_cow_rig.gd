class_name Ep2CowRig
extends RefCounted
## L3 (FIX THE SHIT 6, founder 2026-12-17): "The cow is trash. It doesnt move properly and it doesnt even look like a cow."
##
## The Holstein is now one Meshy mesh skinned to a real quadruped skeleton (tools/ep2_blender/rig_meshy_cow.py builds ranch_cow.glb).
## This drives that skeleton from code, the way a cow actually moves, instead of swinging rigid boxes:
##   graze   neck and head down to the grass, a bite and a tug every second or so while the muzzle sweeps across it, a pause every
##           ~14 s to lift the head half up, chew and look round, a front or hind hoof shifted now and then, ears flicking at flies,
##           the tail swishing in bursts with the lag of a real tail (each joint follows the one above it);
##   alert   head up fast, ears forward (the light over her friend);
##   sky     head and nose raised to the sky, slowly searching it, calls with the neck stretched;
##   struggle  in the beam: legs kicking at nothing, head tossing, the tail thrashing.
## Every pose is a target; `commit()` eases the bones toward it, so a change of mood is never a snap.
##
## Axes (Godot, the cow's frame: she faces +X, up +Y, her left +Z): a pitch is a rotation about +Z (positive lifts what points
## forward, swings a hanging leg's hoof forward); a yaw is about +Y; the tail and ears swing side to side about +X.

const PITCH := Vector3(0.0, 0.0, 1.0)
const YAW := Vector3(0.0, 1.0, 0.0)
const SIDE := Vector3(1.0, 0.0, 0.0)
const BONES := ["Hips", "Spine", "Neck", "Head", "Ear_L", "Ear_R", "Tail1", "Tail2", "Tail3",
	"Leg_FL_Upper", "Leg_FL_Lower", "Leg_FL_Hoof", "Leg_FR_Upper", "Leg_FR_Lower", "Leg_FR_Hoof",
	"Leg_BL_Upper", "Leg_BL_Lower", "Leg_BL_Hoof", "Leg_BR_Upper", "Leg_BR_Lower", "Leg_BR_Hoof"]
const GRAZE_CYCLE := 14.0                   # s: crop ~10 s, lift the head and look round, crop again
const EASE := 6.0                           # 1/s: how fast the bones follow a new target
const EASE_FAST := 16.0                     # struggling

var skeleton: Skeleton3D = null
## The neck + head pitch as it is now (rad; < 0 head down to the grass, > 0 nose raised). The gate reads it.
var head_pitch: float = 0.0
var _idx: Dictionary = {}                   # bone -> index
var _rest: Dictionary = {}                  # bone -> rest rotation (Quaternion)
var _axes: Dictionary = {}                  # bone -> [pitch, yaw, side] axes in the bone's own frame
var _target: Dictionary = {}                # bone -> Vector3(pitch, yaw, side) wanted (rad)
var _now: Dictionary = {}                   # bone -> Vector3 as it is
var _seed: float = 0.0
var _fast: bool = false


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


func _clear() -> void:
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
	_want("Neck", lerpf(-0.95, -0.25, up) + 0.05 * bite, lerpf(sweep, look * 0.6, up))
	_want("Head", lerpf(-0.55 + 0.14 * bite, -0.12 + chew, up), lerpf(0.08 * bite * signf(sweep + 0.01), look * 0.4, up))
	_want("Spine", lerpf(-0.04, 0.0, up))                              # the withers dip a little with the head down
	# a hoof shifted forward now and then (front while cropping, a hind one after looking round)
	var fl: float = _pulse(c, 4.2, 0.9)
	var br: float = _pulse(c, 12.6, 1.0)
	_want("Leg_FL_Upper", 0.18 * fl)
	_want("Leg_FL_Lower", -0.85 * fl)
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
	_want("Neck", lerpf(-0.9, 0.15, k), 0.1 * sin(t * 2.0) * k)
	_want("Head", lerpf(-0.5, 0.2, k))
	_want("Ear_L", 0.0, 0.0, -0.35 * k)
	_want("Ear_R", 0.0, 0.0, 0.35 * k)
	_tail(t, 0.9)


## Nose to the sky where her friend went, slowly searching it. `calling` stretches the neck as she moos.
func sky(t: float, calling: float = 0.0) -> void:
	_fast = false
	_clear()
	var scan: float = 0.35 * sin(t * 0.3 + _seed) + 0.1 * sin(t * 0.83)
	_want("Neck", 0.42 + 0.05 * sin(t * 0.45) + 0.12 * calling, scan)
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
	_want("Neck", amount * (0.3 + 0.25 * sin(t * 5.0)), amount * 0.3 * sin(t * 3.1))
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
func commit(delta: float) -> void:
	if skeleton == null or not is_instance_valid(skeleton):
		return
	var k: float = 1.0 - exp(-(EASE_FAST if _fast else EASE) * delta)
	for b in _idx:
		var now: Vector3 = (_now[b] as Vector3).lerp(_target[b] as Vector3, k)
		_now[b] = now
		var ax: Array = _axes[b]
		var q := Quaternion(ax[0] as Vector3, now.x) * Quaternion(ax[1] as Vector3, now.y) * Quaternion(ax[2] as Vector3, now.z)
		skeleton.set_bone_pose_rotation(_idx[b], (_rest[b] as Quaternion) * q)
	head_pitch = (_now["Neck"] as Vector3).x + (_now["Head"] as Vector3).x
