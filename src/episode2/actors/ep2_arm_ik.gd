class_name Ep2ArmIK
extends SkeletonModifier3D
@export var side: String = "Right"
## World-space point the hand should reach (valid while `reaching`).
var target_world: Vector3 = Vector3.ZERO
var follow_bone: String = ""
var follow_local: Vector3 = Vector3.ZERO
var reaching: bool = false
## World-space direction the elbow bends toward (default: down and out), re-derived each frame from the body.
var pole_down: float = 0.8
var pole_out: float = 0.6
## Forward lean (radians) of Spine + Spine01 toward `lean_toward` (world point), for reaching farther.
var spine_lean: float = 0.0
var lean_toward: Vector3 = Vector3.ZERO
var lean_max: float = 0.0
## The lean drawn on the last solve (spine_lean + the auto part), radians.
var lean_used: float = 0.0
const LEAN_SPRING := 30.0
## The price of bending (per rad^2) against the target staying past the easy reach (per m^2): the reach is bought with lean where a
## radian of lean brings the shoulder 20+ cm nearer, and mostly left to the straightening arm where it brings it a few cm.
const LEAN_COST := 0.01
var keep_out_clear: float = 0.0
var keep_out_segs: PackedVector3Array = PackedVector3Array()
var keep_out_axis: Vector3 = Vector3.ZERO
var keep_out_crown: float = 0.15
## The head's real outline for the keep-out (head-bone frame, metres: a hat's brim and crown); empty = the head bone and the crown point.
var keep_out_points: PackedVector3Array = PackedVector3Array()
var head_bone: String = ""
## The most lean the keep-out allowed on the last solve (radians; INF = no cap).
var lean_cap: float = INF
## How fast (rad/s) the look-ahead cap may bring his lean down.
const LEAN_CAP_RATE := 2.4
var _cap_eased: float = INF
var _cap_frame: int = -1
var _segs_used: int = 0
var _lean_drawn: float = 0.0
var _lean_v: float = 0.0
var _lean_frame: int = -1
## Last solve: how far (metres) the hand fell short of the target (0 = reached).
var shortfall: float = 0.0
var bone_names: PackedStringArray = PackedStringArray()
var palm_local: Vector3 = Vector3.ZERO
var _palm_b: Basis = Basis.IDENTITY             # the hand's drawn basis (skeleton space) from the last solve
var _palm_frame: int = -100

var clip_hand_world: Transform3D = Transform3D.IDENTITY
var has_clip_hand: bool = false
var coherent: bool = false
var hand_basis: Basis = Basis.IDENTITY
var reach_weight: float = -1.0
var hand_weight: float = 0.0
## Grip (needs hand_weight): the fingers carry on from the forearm, square to `grip_axis` (world, the way the thumb points along a
## handle) or, with no axis, flat against `grip_face` (world, where the palm looks). The forearm takes half the twist. ZERO = not asked.
var grip_axis: Vector3 = Vector3.ZERO
var grip_face: Vector3 = Vector3.ZERO
var palm_thumb: Vector3 = Vector3.ZERO          # hand-bone frame
var palm_normal: Vector3 = Vector3.ZERO
var palm_line: Vector3 = Vector3.ZERO           # toward the middle knuckle
const WRIST_BEND_MAX := 0.75                    # rad between the forearm and the fingers' line
const TWIST_SHARE := 0.5
var _twist: float = 0.0                         # the forearm's share as drawn
var _twist_start: float = 0.0
var _twist_frame: int = -100
const HAND_MAX_STEP_DEG := 14.0         # the held turn's most per frame (see _turn_hand)
var _hand_prev: Quaternion = Quaternion.IDENTITY
var _hand_start: Quaternion = Quaternion.IDENTITY
var _hand_frame: int = -100
const COHERENT_RETURN_DEG := 3.0
var _coh: Dictionary = {}
const POLE_TURN_DEG := 6.0
var _pole_frame: int = -100
var _pole_start: Vector3 = Vector3.ZERO      # the pole this frame started from
var _pole_last: Vector3 = Vector3.ZERO

func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	var named: bool = bone_names.size() == 4
	var a: int = sk.find_bone(bone_names[0] if named else side + "Arm")
	var f: int = sk.find_bone(bone_names[1] if named else side + "ForeArm")
	var h: int = sk.find_bone(bone_names[2] if named else side + "Hand")
	if a < 0 or f < 0 or h < 0:
		return
	clip_hand_world = sk.global_transform * sk.get_bone_global_pose(h)
	has_clip_hand = true
	if follow_bone != "":
		var fb: int = sk.find_bone(follow_bone)
		if fb >= 0:
			target_world = sk.global_transform * sk.get_bone_global_pose(fb) * follow_local
	var rw: float = reach_weight if coherent and reach_weight >= 0.0 else influence
	if not reaching or rw <= 0.001:
		if _lean_drawn > spine_lean + 0.001 or absf(_lean_v) > 0.01:
			lean_used = _eased_lean(spine_lean)                      # an auto lean straightens gradually after the reach ends
			_lean(sk, sk.global_transform.affine_inverse(), lean_used)
		else:
			lean_used = spine_lean
		if hand_weight > 0.001:
			_turn_hand(sk, f, h, sk.global_transform.affine_inverse())   # the hand still lets go of its held turn gradually
		return
	var inv_xf: Transform3D = sk.global_transform.affine_inverse()
	lean_used = spine_lean
	lean_cap = INF
	if lean_max > spine_lean:
		var want: float = _auto_lean(sk, inv_xf, a, f, h, rw)
		var upto: float = maxf(want, _lean_drawn)
		var cap_now: float = _keep_out_lean(sk, inv_xf, upto, 2)
		lean_cap = minf(cap_now, _eased_cap(_keep_out_lean(sk, inv_xf, upto, keep_out_segs.size())))
		lean_used = _eased_lean(minf(want, lean_cap))
		if lean_used > cap_now:                                   # the spring's lag never carries the head into the slab
			lean_used = maxf(cap_now, spine_lean)
			_lean_drawn = lean_used
			_lean_v = minf(_lean_v, 0.0)
	elif _lean_drawn > spine_lean + 0.001 or absf(_lean_v) > 0.01:
		lean_used = _eased_lean(spine_lean)
	else:
		_lean_drawn = spine_lean                                    # no auto lean: the fixed lean as before (Bull's reach)
		_lean_v = 0.0
	if absf(lean_used) > 0.001:
		_lean(sk, inv_xf, lean_used)
	var up: Vector3 = (inv_xf.basis * Vector3.UP).normalized()
	var s: Vector3 = sk.get_bone_global_pose(a).origin
	var e0: Vector3 = sk.get_bone_global_pose(f).origin
	var h0: Vector3 = sk.get_bone_global_pose(h).origin
	var l1: float = s.distance_to(e0)
	var l2: float = e0.distance_to(h0)
	var t: Vector3 = inv_xf * target_world
	if palm_local != Vector3.ZERO:
		# the wrist goes where the palm then lands on the target: the hand's turn from the last solve (it changes little a frame), else the clip's
		var hb: Basis = _palm_b if Engine.get_process_frames() - _palm_frame <= 2 else sk.get_bone_global_pose(h).basis
		t -= hb * palm_local
	var w: float = rw
	if coherent:
		t = h0.lerp(t, rw)
		w = 1.0
	var d_full: float = s.distance_to(t)
	var lmax: float = l1 + l2 - 0.005
	if coherent:
		lmax = lerpf(maxf(lmax, minf(s.distance_to(h0), l1 + l2 - 0.0001)), lmax, clampf(rw, 0.0, 1.0))
	var d: float = clampf(d_full, absf(l1 - l2) + 0.01, lmax)
	if coherent:
		var knee: float = lmax * 0.9
		if d_full > knee:
			# (in proportion to the reach: at no weight the clip's own near-straight arm stays as it is)
			d = lerpf(d, knee + (lmax - knee) * tanh((d_full - knee) / (lmax - knee)), clampf(rw, 0.0, 1.0))
	shortfall = maxf(0.0, d_full - (l1 + l2)) * sk.global_transform.basis.get_scale().x     # metres
	var dir_st: Vector3 = (t - s).normalized()
	var x: float = (d * d + l1 * l1 - l2 * l2) / (2.0 * d)
	var hgt: float = sqrt(maxf(l1 * l1 - x * x, 0.0))
	var hips: int = sk.find_bone(bone_names[3] if named else "Hips")
	var out_v: Vector3 = (s - sk.get_bone_global_pose(hips).origin) if hips >= 0 else Vector3.RIGHT
	out_v = (out_v - up * out_v.dot(up)).normalized()
	var pole: Vector3 = (out_v * pole_out - up * pole_down).normalized()
	if coherent:
		# the elbow starts where the clip has it and turns to the reach's own pole as the reach takes over
		var clip_pole: Vector3 = (e0 - s) - dir_st * (e0 - s).dot(dir_st)
		if clip_pole.length_squared() > 1e-8:
			pole = clip_pole.normalized().lerp(pole, rw)
	pole = (pole - dir_st * pole.dot(dir_st))
	pole = pole.normalized() if pole.length_squared() > 1e-8 else up
	if coherent:
		var now: int = Engine.get_process_frames()
		if now - _pole_frame <= 2 and _pole_last != Vector3.ZERO:
			if now != _pole_frame: _pole_start = _pole_last
			var from: Vector3 = _pole_start - dir_st * _pole_start.dot(dir_st)
			if from.length_squared() > 1e-8:
				from = from.normalized()
				var turn: float = from.angle_to(pole)
				var lim: float = deg_to_rad(POLE_TURN_DEG)
				if turn > lim:
					var ax: Vector3 = from.cross(pole)
					ax = ax.normalized() if ax.length_squared() > 1e-10 else dir_st
					pole = from.rotated(ax, lim).normalized()
		else:
			_pole_start = pole
		_pole_frame = now
		_pole_last = pole
		var cp: Vector3 = (e0 - s) - dir_st * (e0 - s).dot(dir_st)
		if cp.length_squared() > 1e-8 and rw < 1.0:
			pole = pole.lerp(cp.normalized(), 1.0 - rw).normalized()
	var e: Vector3 = s + dir_st * x + pole * hgt
	_aim(sk, a, f, ((e0 - s).normalized()).slerp((e - s).normalized(), w))
	var e1: Vector3 = sk.get_bone_global_pose(f).origin
	var cur_f: Vector3 = (sk.get_bone_global_pose(h).origin - e1).normalized()
	var want_f: Vector3 = (s + dir_st * d - e1).normalized() if d_full > l1 + l2 else (t - e1).normalized()
	_aim(sk, f, h, cur_f.slerp(want_f, w))
	if hand_weight > 0.001:
		_turn_hand(sk, f, h, inv_xf)
	if palm_local != Vector3.ZERO:
		_palm_b = sk.get_bone_global_pose(h).basis
		_palm_frame = Engine.get_process_frames()

## The hand turned to `hand_basis` (world) by `hand_weight`, under its forearm as drawn.
func _turn_hand(sk: Skeleton3D, f: int, h: int, inv_xf: Transform3D) -> void:
	var hg: Basis = sk.get_bone_global_pose(h).basis
	if grip_axis != Vector3.ZERO or grip_face != Vector3.ZERO:
		var g: Basis = _grip_basis(sk, f, h, inv_xf.basis)
		hand_basis = sk.global_transform.basis.orthonormalized() * g
		_twist_forearm(sk, f, h, g)
	var want_q: Quaternion = (inv_xf.basis * hand_basis).orthonormalized().get_rotation_quaternion()
	var q: Quaternion = hg.orthonormalized().get_rotation_quaternion().slerp(want_q, clampf(hand_weight, 0.0, 1.0))
	var pb: Basis = sk.get_bone_global_pose(f).basis.orthonormalized()
	var local: Quaternion = (pb.get_rotation_quaternion().inverse() * q).normalized()
	var now: int = Engine.get_process_frames()
	if now - _hand_frame <= 2:
		var from: Quaternion = _hand_prev if now != _hand_frame else _hand_start
		if now != _hand_frame: _hand_start = _hand_prev
		var gap: float = from.angle_to(local)
		if gap > deg_to_rad(HAND_MAX_STEP_DEG):
			local = from.slerp(local, deg_to_rad(HAND_MAX_STEP_DEG) / gap).normalized()
	else:
		_hand_start = local
	_hand_prev = local
	_hand_frame = now
	sk.set_bone_pose_rotation(h, local)

## The gripping hand's basis (skeleton space).
func _grip_basis(sk: Skeleton3D, f: int, h: int, inv: Basis) -> Basis:
	var arm: Vector3 = (sk.get_bone_global_pose(h).origin - sk.get_bone_global_pose(f).origin).normalized()
	var on_handle: bool = grip_axis != Vector3.ZERO
	var key: Vector3 = (inv * (grip_axis if on_handle else grip_face)).normalized()
	var key_local: Vector3 = palm_thumb if on_handle else palm_normal
	var line: Vector3 = arm.slide(key)
	if line.length_squared() < 0.01:
		line = (sk.get_bone_global_pose(h).basis.orthonormalized() * palm_line).slide(key)
	line = line.normalized()
	var b: Basis = Basis(key, line, key.cross(line)) * Basis(key_local, palm_line, key_local.cross(palm_line)).transposed()
	var bend: float = line.angle_to(arm)
	if bend > WRIST_BEND_MAX:
		b = Basis(line.cross(arm).normalized(), bend - WRIST_BEND_MAX) * b
	return b


## The forearm rolled about its own line by its share of the hand's twist, at most HAND_MAX_STEP_DEG a frame. The hand stays put.
func _twist_forearm(sk: Skeleton3D, f: int, h: int, hand: Basis) -> void:
	var fb: Basis = sk.get_bone_global_pose(f).basis.orthonormalized()
	var arm: Vector3 = (sk.get_bone_global_pose(h).origin - sk.get_bone_global_pose(f).origin).normalized()
	var off: Quaternion = (hand * (fb * sk.get_bone_rest(h).basis.orthonormalized()).inverse()).get_rotation_quaternion()
	var want: float = wrapf(2.0 * atan2(Vector3(off.x, off.y, off.z).dot(arm), off.w), -PI, PI) * TWIST_SHARE * clampf(hand_weight, 0.0, 1.0)
	var now: int = Engine.get_process_frames()
	if now != _twist_frame:
		_twist_start = _twist if now - _twist_frame <= 2 else want
	_twist = move_toward(_twist_start, want, deg_to_rad(HAND_MAX_STEP_DEG))
	_twist_frame = now
	var nb: Basis = Basis(arm, _twist) * fb
	var parent: int = sk.get_bone_parent(f)
	var pb: Basis = sk.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(f, (pb.inverse() * nb).get_rotation_quaternion())


func _aim(sk: Skeleton3D, bone: int, child: int, dir: Vector3) -> void:
	if not coherent:
		aim_bone(sk, bone, child, dir)
		return
	var now: int = Engine.get_process_frames()
	var g: Transform3D = sk.get_bone_global_pose(bone)
	var d_clip: Vector3 = sk.get_bone_global_pose(child).origin - g.origin
	if d_clip.length_squared() < 1e-10 or dir.length_squared() < 1e-10:
		return
	var clip_b: Basis = g.basis.orthonormalized()
	var nb: Basis = Basis(Quaternion(d_clip.normalized(), dir.normalized())) * clip_b
	var rec: Array = _coh.get(bone, [])
	var start_b: Basis = nb
	if not rec.is_empty() and now - int(rec[0]) <= 2:
		# a skeleton can update several times a frame: every pass starts from the pose the FRAME started with, so the return is per frame
		var prev_b: Basis = rec[2] if int(rec[0]) != now else rec[1]
		start_b = prev_b
		# from the last solve: rotate its bone direction onto `dir` (a small arc), then ease its twist toward the clip-based answer
		var local_dir: Vector3 = (clip_b.inverse() * d_clip.normalized()).normalized()
		var prev_dir: Vector3 = (prev_b * local_dir).normalized()
		var coh: Basis = Basis(Quaternion(prev_dir, dir.normalized())) * prev_b
		var q_coh: Quaternion = coh.get_rotation_quaternion()
		var q_clip: Quaternion = nb.get_rotation_quaternion()
		var gap: float = q_coh.angle_to(q_clip)
		var w_prev: float = (float(rec[3]) if int(rec[0]) == now else float(rec[4])) if rec.size() > 4 else _rw()
		var fade: float = 1.0 - clampf(_rw() / maxf(w_prev, 0.001), 0.0, 1.0) if _rw() < w_prev else 0.0
		var ret: float = maxf(maxf(deg_to_rad(COHERENT_RETURN_DEG) / gap, fade), pow(1.0 - clampf(_rw(), 0.0, 1.0), 4.0)) if gap >= 0.0001 else 1.0
		var q: Quaternion = q_coh if gap < 0.0001 else q_coh.slerp(q_clip, minf(1.0, ret))
		# keep the bone exactly on `dir` after the twist return (the slerp may tip it a hair)
		var b: Basis = Basis(q)
		var tipped: Vector3 = (b * local_dir).normalized()
		nb = Basis(Quaternion(tipped, dir.normalized())) * b
	var w_start: float = (float(rec[3]) if rec.size() > 3 and int(rec[0]) == now else (float(rec[4]) if rec.size() > 4 else _rw()))
	_coh[bone] = [now, (start_b if not rec.is_empty() and int(rec[0]) == now else (rec[2] if not rec.is_empty() else nb)), nb.orthonormalized(), w_start, _rw()]
	var parent: int = sk.get_bone_parent(bone)
	var pb: Basis = sk.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(bone, (pb.inverse() * nb).get_rotation_quaternion())

func _rw() -> float:
	return reach_weight if coherent and reach_weight >= 0.0 else influence

static func solve_two_bone(sk: Skeleton3D, a: int, f: int, h: int, t: Vector3, pole: Vector3) -> float:
	var s: Vector3 = sk.get_bone_global_pose(a).origin
	var e0: Vector3 = sk.get_bone_global_pose(f).origin
	var h0: Vector3 = sk.get_bone_global_pose(h).origin
	var l1: float = s.distance_to(e0)
	var l2: float = e0.distance_to(h0)
	var d_full: float = s.distance_to(t)
	var d: float = clampf(d_full, absf(l1 - l2) + 0.01, l1 + l2 - 0.005)
	var dir_st: Vector3 = (t - s).normalized()
	var x: float = (d * d + l1 * l1 - l2 * l2) / (2.0 * d)
	var hgt: float = sqrt(maxf(l1 * l1 - x * x, 0.0))
	var p: Vector3 = pole - dir_st * pole.dot(dir_st)
	p = p.normalized() if p.length_squared() > 1e-8 else Vector3.DOWN
	aim_bone(sk, a, f, (s + dir_st * x + p * hgt - s).normalized())
	var e1: Vector3 = sk.get_bone_global_pose(f).origin
	aim_bone(sk, f, h, (s + dir_st * d - e1).normalized())
	return maxf(0.0, d_full - (l1 + l2))

## Rotate `bone` so that bone -> child points along `dir` (skeleton space).
static func aim_bone(sk: Skeleton3D, bone: int, child: int, dir: Vector3) -> void:
	var g: Transform3D = sk.get_bone_global_pose(bone)
	var d0: Vector3 = sk.get_bone_global_pose(child).origin - g.origin
	if d0.length_squared() < 1e-10 or dir.length_squared() < 1e-10:
		return
	var nb: Basis = Basis(Quaternion(d0.normalized(), dir.normalized())) * g.basis.orthonormalized()
	var parent: int = sk.get_bone_parent(bone)
	var pb: Basis = sk.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(bone, (pb.inverse() * nb).get_rotation_quaternion())

## The look-ahead cap as drawn this frame: it rises at once, and comes down from the lean he has at most LEAN_CAP_RATE (once per frame).
func _eased_cap(cap: float) -> float:
	var frame: int = Engine.get_process_frames()
	if frame == _cap_frame:
		return _cap_eased
	_cap_frame = frame
	var dt: float = get_process_delta_time()
	if dt <= 0.0:
		dt = 1.0 / 60.0
	if cap >= _cap_eased:
		_cap_eased = cap
	else:
		var from: float = minf(_cap_eased, maxf(_lean_drawn, spine_lean))
		_cap_eased = maxf(cap, from - LEAN_CAP_RATE * dt)
	return _cap_eased

## The auto lean drawn this frame: a critically damped spring (LEAN_SPRING) toward `want`, stepped once per drawn frame.
func _eased_lean(want: float) -> float:
	var frame: int = Engine.get_process_frames()
	if frame == _lean_frame:
		return _lean_drawn
	_lean_frame = frame
	var dt: float = get_process_delta_time()
	if dt <= 0.0:
		dt = 1.0 / 60.0
	# the critically damped spring stepped exactly (an Euler step oscillated and grew at 25/s and 30 fps: his head shook)
	var c1: float = _lean_drawn - want
	var c2: float = _lean_v + LEAN_SPRING * c1
	var e: float = exp(-LEAN_SPRING * dt)
	_lean_drawn = want + (c1 + c2 * dt) * e
	_lean_v = (c2 - LEAN_SPRING * (c1 + c2 * dt)) * e
	if _lean_drawn < spine_lean:                                  # never past upright
		_lean_drawn = spine_lean
		_lean_v = maxf(_lean_v, 0.0)
	return _lean_drawn

func _lean(sk: Skeleton3D, inv_xf: Transform3D, amount: float) -> void:
	var ax: Array = _lean_axis(sk, inv_xf)
	if ax.is_empty():
		return
	var axis: Vector3 = ax[0]
	for b in _spine_bones(sk):
		var gb: Basis = sk.get_bone_global_pose(b).basis.orthonormalized()
		var nb: Basis = Basis(axis, -amount * 0.5 * influence) * gb
		var parent: int = sk.get_bone_parent(b)
		var pb: Basis = sk.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
		sk.set_bone_pose_rotation(b, (pb.inverse() * nb).get_rotation_quaternion())

## [axis] the spine tilts about (skeleton space) to lean "up" toward `lean_toward`, or [] (no hips, or the point is straight above them).
func _lean_axis(sk: Skeleton3D, inv_xf: Transform3D) -> Array:
	var hips: int = sk.find_bone(bone_names[3]) if bone_names.size() == 4 else sk.find_bone("Hips")
	if hips < 0:
		return []
	var up: Vector3 = (inv_xf.basis * Vector3.UP).normalized()
	var to: Vector3 = (inv_xf * lean_toward) - sk.get_bone_global_pose(hips).origin
	to = to - up * to.dot(up)
	if to.length_squared() < 1e-6:
		return []
	return [to.normalized().cross(up).normalized()]      # tilting about this leans "up" toward `to` when the angle is negative

var _spine_cache: PackedInt32Array = []
var _spine_cache_sk: int = 0

## The two lower spine bones the lean turns: the Meshy rig's Spine + Spine01, Mixamo's Spine + Spine1 (Rich: mixamorig:Spine, imported
## as written or with the colon made "_"), the UE skeleton's spine_01 + spine_02.
func _spine_bones(sk: Skeleton3D) -> PackedInt32Array:
	if _spine_cache_sk == sk.get_instance_id():
		return _spine_cache
	_spine_cache_sk = sk.get_instance_id()
	_spine_cache = PackedInt32Array()
	for wants in [["spine", "spine_01"], ["spine01", "spine1", "spine_02"]]:
		for i in sk.get_bone_count():
			var n: String = sk.get_bone_name(i).to_lower()
			n = n.get_slice(":", n.get_slice_count(":") - 1).trim_prefix("mixamorig_")
			if n in wants:
				_spine_cache.append(i)
				break
	return _spine_cache

func _auto_lean(sk: Skeleton3D, inv_xf: Transform3D, a: int, f: int, h: int, rw: float) -> float:
	var ax: Array = _lean_axis(sk, inv_xf)
	var sp: PackedInt32Array = _spine_bones(sk)
	if ax.is_empty() or sp.size() < 2:
		return spine_lean
	var axis: Vector3 = ax[0]
	var p1: Vector3 = sk.get_bone_global_pose(sp[0]).origin
	var p2: Vector3 = sk.get_bone_global_pose(sp[1]).origin
	var s0: Vector3 = sk.get_bone_global_pose(a).origin
	var h0: Vector3 = sk.get_bone_global_pose(h).origin
	var reach: float = (s0.distance_to(sk.get_bone_global_pose(f).origin) + sk.get_bone_global_pose(f).origin.distance_to(h0) - 0.005) * 0.9
	var t: Vector3 = inv_xf * target_world
	var unit: float = sk.global_transform.basis.get_scale().y     # skeleton units -> metres (Rich's rig is scaled)
	var span: float = lean_max - spine_lean
	var d0: float = _past_reach(axis, p1, p2, s0, h0, t, rw, reach, spine_lean) * unit
	if d0 <= 0.0 or span <= 0.0:
		return spine_lean
	var g: float = (d0 - _past_reach(axis, p1, p2, s0, h0, t, rw, reach, lean_max) * unit) / span
	if g <= 0.0:
		return spine_lean
	return spine_lean + clampf(g * d0 / (g * g + LEAN_COST), 0.0, span)

func _keep_out_lean(sk: Skeleton3D, inv_xf: Transform3D, upto: float, segs: int) -> float:
	_segs_used = mini(segs, keep_out_segs.size())
	if keep_out_clear <= 0.0 or head_bone == "" or upto <= spine_lean or _segs_used < 2:
		return INF
	var hb: int = sk.find_bone(head_bone)
	var ax: Array = _lean_axis(sk, inv_xf)
	var sp: PackedInt32Array = _spine_bones(sk)
	if hb < 0 or ax.is_empty() or sp.size() < 2:
		return INF
	var axis: Vector3 = ax[0]
	var p1: Vector3 = sk.get_bone_global_pose(sp[0]).origin
	var p2: Vector3 = sk.get_bone_global_pose(sp[1]).origin
	var hx: Transform3D = sk.get_bone_global_pose(hb)
	var unit: float = maxf(sk.global_transform.basis.get_scale().y, 1e-4)
	var pts := PackedVector3Array()
	if keep_out_points.is_empty():
		pts.append(hx.origin)
		pts.append(hx.origin + hx.basis.y.normalized() * (keep_out_crown / unit))
	else:
		for q in keep_out_points:
			pts.append(hx * (q / unit))                          # head-bone metres -> skeleton space (the bone's frame carries no scale)
	if _keep_out_gap(sk, axis, p1, p2, pts, upto) >= keep_out_clear:
		return upto
	var lo: float = spine_lean
	if _keep_out_gap(sk, axis, p1, p2, pts, lo) < keep_out_clear:
		return spine_lean
	var hi: float = upto
	for _i in 12:
		var mid: float = (lo + hi) * 0.5
		if _keep_out_gap(sk, axis, p1, p2, pts, mid) >= keep_out_clear:
			lo = mid
		else:
			hi = mid
	return lo

## The head outline's gap to the keep-out slabs (metres, the smallest) with the spine leaned `l`.
func _keep_out_gap(sk: Skeleton3D, axis: Vector3, p1: Vector3, p2: Vector3, pts: PackedVector3Array, l: float) -> float:
	var r: Basis = Basis(axis, -l * 0.5 * influence)
	var p2r: Vector3 = p1 + r * (p2 - p1)
	var gap: float = INF
	for q in pts:
		var qr: Vector3 = p2r + r * ((p1 + r * (q - p1)) - p2r)
		gap = minf(gap, _slab_gap(sk.global_transform * qr))
	return gap

func _slab_gap(p: Vector3) -> float:
	var ax: Vector3 = keep_out_axis.normalized() if keep_out_axis.length_squared() > 1e-8 else Vector3.ZERO
	var best: float = INF
	for i in range(0, _segs_used - 1, 2):
		var ab: Vector3 = keep_out_segs[i + 1] - keep_out_segs[i]
		var ap: Vector3 = p - keep_out_segs[i]
		ab -= ax * ab.dot(ax)
		ap -= ax * ap.dot(ax)
		var k: float = clampf(ap.dot(ab) / maxf(ab.length_squared(), 1e-8), 0.0, 1.0)
		best = minf(best, (ap - ab * k).length())
	return best

## How far (skeleton units) the target stands past the easy reach with the spine leaned `l`.
func _past_reach(axis: Vector3, p1: Vector3, p2: Vector3, s0: Vector3, h0: Vector3, t: Vector3, rw: float, reach: float, l: float) -> float:
	var r: Basis = Basis(axis, -l * 0.5 * influence)
	var p2r: Vector3 = p1 + r * (p2 - p1)
	var s: Vector3 = p2r + r * ((p1 + r * (s0 - p1)) - p2r)
	var hr: Vector3 = p2r + r * ((p1 + r * (h0 - p1)) - p2r)
	var tb: Vector3 = hr.lerp(t, clampf(rw, 0.0, 1.0)) if coherent else t
	return s.distance_to(tb) - reach
