class_name Ep2PoseInertia
extends SkeletonModifier3D

## The bones it follows, by bone-name key.
const KEYS: PackedStringArray = ["hand", "forearm", "arm", "shoulder", "head", "neck", "spine", "hips"]
const OMEGA := 8.0                    # the offset spring's natural frequency (1/s): a 30 deg cut eases out in about 0.5 s, at most ~90 deg/s (10: a re-keyed offset pulled his forearm 7 deg in a frame, measured)
const CUT_DEG_S := 120.0              # a frame off its predicted orientation by more than this (deg/s x the frame) is a cut
const CUT_MIN_DEG := 4.0              # ... and never under this: at a fast frame rate a walk's own 2-3.5 deg wobble counted as a cut every
const CUT_TURN_KEEP := 0.5            # once a bone has been cut LATCH_FRAMES frames running, the turn it carries on with halves each frame
const LATCH_FRAMES := 3               # (a real clip cut is one frame; a bone cut frame after frame is a latch, see _process_modification)
const LOOK_MAX_DEG := 55.0
const LOOK_EASE_S := 0.45             # look weight eases in/out over this

var look_target: Vector3 = Vector3.INF
var look_on: bool = false
var look_weight: float = 0.0
## An authored take is on the body: its quick moves are meant, so nothing in it counts as a cut (an offset already running still eases out).
var authored: bool = false
var _force_cut: bool = false
var _omega: float = OMEGA               # the spring of the offsets now running (a writer's cut may ask for a slower one)


func mark_cut(omega: float = OMEGA) -> void:
	_force_cut = true
	_omega = minf(omega, OMEGA)

var _bones: PackedInt32Array = PackedInt32Array()
# per bone, skeleton space: what came IN last pass (before the offset), the offset (rotation vector), its rate, and the incoming turn.
var _in: Array[Quaternion] = []
var _off: PackedVector3Array = PackedVector3Array()
var _vel: PackedVector3Array = PackedVector3Array()
var _turn: Array[Quaternion] = []                 # the incoming turn of the last frame (skeleton space)
# the same three as they stood at the start of this FRAME: a skeleton can update several times a frame (a scrubbed clip's seek() forces
# a pass) and every pass is judged against the frame's start, or three passes count as three frames (measured).
var _in0: Array[Quaternion] = []
var _off0: PackedVector3Array = PackedVector3Array()
var _vel0: PackedVector3Array = PackedVector3Array()
var _turn0: Array[Quaternion] = []
var _run: PackedInt32Array = PackedInt32Array()     # frames in a row each bone has been cut (LATCH_FRAMES)
var _run0: PackedInt32Array = PackedInt32Array()
var _frame: int = -1
var _dev: PackedFloat32Array = PackedFloat32Array()
var _dev0: PackedFloat32Array = PackedFloat32Array()
const SETTLE_FRAMES := 3
var _settle: int = SETTLE_FRAMES
var _primed: bool = false
var _head: int = -1
var _neck: int = -1
var _head_fwd: Vector3 = Vector3.FORWARD          # the head's face direction in its own bone frame (from the rest pose)
## Probe numbers from the last pass (the G2 trace in tests/ep2_rich_everywhere_test reads them): a whole-skeleton spike, how many bones
## were held alone, the largest offset (deg) and which bone carried it.
var dbg_cut: bool = false
var dbg_own: int = 0
var dbg_off_deg: float = 0.0
var dbg_off_bone: String = ""


## Install on `sk` as its FIRST modifier (the clips' cuts are smoothed before any IK reads them). `forward_skeleton` is the character's
## facing in skeleton space (model +Z).
static func install(sk: Skeleton3D, forward_skeleton: Vector3) -> Ep2PoseInertia:
	var old: Node = sk.get_node_or_null("PoseInertia")
	if old != null:
		sk.move_child(old, 0)
		return old as Ep2PoseInertia
	var m := Ep2PoseInertia.new()
	m.name = "PoseInertia"
	sk.add_child(m)
	sk.move_child(m, 0)
	m._setup(sk, forward_skeleton)
	return m


## He stood dead still (a finished clip draws no new pose, so no pass ran) and a new clip starts now: carry on from the pose he holds. Without
## this the gap reads as a teleport and the new clip's first frame is taken raw (his hand jumped 6 cm, measured).
func wake() -> void:
	if not _primed or _in.size() != _bones.size() or Engine.get_process_frames() - _frame <= 2:
		return
	_frame = Engine.get_process_frames() - 1
	_settle = 0
	_vel.fill(Vector3.ZERO)
	_turn.fill(Quaternion.IDENTITY)
	_dev.fill(0.0)


## Forget the last drawn pose (a teleport, a new scene): the next frame is taken as it comes.
func reset() -> void:
	_primed = false


func _setup(sk: Skeleton3D, forward_skeleton: Vector3) -> void:
	for b in sk.get_bone_count():
		var n: String = sk.get_bone_name(b).to_lower()
		if "leg" in n or "foot" in n or "toe" in n:
			continue                       # the legs keep their clips exactly (ground contact gates)
		if n.contains("thumb") or n.contains("index") or n.contains("middle") or n.contains("ring") or n.contains("pinky"):
			continue
		for k in KEYS:
			if k in n:
				_bones.append(b)
				break
		if n.ends_with("head") and _head < 0: _head = b
		if n.ends_with("neck") and _neck < 0: _neck = b
	if _head >= 0:
		var rest: Basis = sk.get_bone_global_rest(_head).basis.orthonormalized()
		_head_fwd = (rest.inverse() * forward_skeleton.normalized()).normalized()


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	# at most a 30 fps step: a stalled frame (or a test stepping its clips by hand) must not take one huge, unstable spring step
	var dt: float = clampf(get_process_delta_time(), 1.0 / 240.0, 1.0 / 30.0)
	look_weight = move_toward(look_weight, 1.0 if look_on and look_target.is_finite() else 0.0, dt / LOOK_EASE_S)
	if look_weight > 0.0 and _head >= 0 and look_target.is_finite():
		_apply_look(sk)
	var n: int = _bones.size()
	var now: int = Engine.get_process_frames()
	# take the pose as it comes (no cut) until the skeleton has run a few frames in a row: its first clip lands on the rest pose in one
	# frame at setup, and a room built off screen or a teleport resumes after a gap (an eased rest pose read 14 cm off at his mouth, measured)
	if now - _frame > 2:
		_settle = SETTLE_FRAMES
	if _settle > 0:
		_settle -= 1
		_primed = false
	if not _primed or _in.size() != n:
		var g0: Dictionary = {}
		_in.resize(n); _off.resize(n); _vel.resize(n); _turn.resize(n)
		for i in n:
			_in[i] = _global_rot(sk, _bones[i], g0)
			_off[i] = Vector3.ZERO
			_vel[i] = Vector3.ZERO
			_turn[i] = Quaternion.IDENTITY
		_dev.resize(n); _dev.fill(0.0)
		_run.resize(n); _run.fill(0)
		_in0 = _in.duplicate(); _off0 = _off.duplicate(); _vel0 = _vel.duplicate(); _turn0 = _turn.duplicate(); _dev0 = _dev.duplicate()
		_run0 = _run.duplicate()
		_frame = now
		_primed = true
		return
	if now != _frame:
		_frame = now
		_in0 = _in.duplicate(); _off0 = _off.duplicate(); _vel0 = _vel.duplicate(); _turn0 = _turn.duplicate()
		_dev0 = _dev.duplicate()
		_run0 = _run.duplicate()
	# what the writers drew this pass, in skeleton space, with no offsets (each bone's offset is its own, in skeleton space)
	var incoming: Array[Quaternion] = []
	incoming.resize(n)
	var raw: Dictionary = {}
	var cut: bool = _force_cut              # a SPIKE somewhere (or a writer said it cut): the whole skeleton carries on as drawn
	_force_cut = false
	var own_cut: Array[bool] = []           # this bone alone is off its prediction (a steady change of speed: only it is held)
	own_cut.resize(n)
	own_cut.fill(false)
	if _dev.size() != n:
		_dev.resize(n); _dev.fill(0.0)
		_dev0 = _dev.duplicate()
	for i in n:
		incoming[i] = _global_rot(sk, _bones[i], raw)
		# a clip switch moves many bones at once, a few degrees each can add up to a 7 cm hand jump (measured): one bone off its prediction
		# makes the frame a cut for the whole skeleton
		var dev: float = (_turn0[i] * _in0[i]).normalized().angle_to(incoming[i])
		_dev[i] = dev
		if not authored and dev > deg_to_rad(maxf(CUT_DEG_S * dt, CUT_MIN_DEG)):
			own_cut[i] = true
			if dev > 2.0 * _dev0[i]:
				cut = true
	var drawn: Dictionary = {}
	for i in n:
		var b: int = _bones[i]
		var cur: Quaternion = incoming[i]
		var off: Vector3 = _off0[i]
		var vel: Vector3 = _vel0[i]
		if cut or own_cut[i]:
			# every bone carries on from where it was drawn, at its own last turn; the difference to what came in goes into its offset
			var keep: Quaternion = (_turn0[i] * _rotq(off) * _in0[i]).normalized()
			off = _rotv(keep * cur.inverse())
			_run[i] = _run0[i] + 1
			_turn[i] = _turn0[i] if _run[i] < LATCH_FRAMES else Quaternion.IDENTITY.slerp(_turn0[i], CUT_TURN_KEEP)
		else:
			_run[i] = 0
			_turn[i] = (cur * _in0[i].inverse()).normalized()
		# critically damped spring toward no offset (semi-implicit Euler, one step per frame)
		vel += (-2.0 * _omega * vel - _omega * _omega * off) * dt
		off += vel * dt
		if off.length() < 0.0005 and vel.length() < 0.005:
			off = Vector3.ZERO
			vel = Vector3.ZERO
		_in[i] = cur
		_off[i] = off
		_vel[i] = vel
		drawn[b] = (_rotq(off) * cur).normalized()
	if _omega != OMEGA:
		var any: bool = false
		for i in n:
			if _off[i] != Vector3.ZERO: any = true; break
		if not any: _omega = OMEGA
	dbg_cut = cut
	dbg_own = own_cut.count(true)
	dbg_off_deg = 0.0
	for i in n:
		if rad_to_deg(_off[i].length()) > dbg_off_deg:
			dbg_off_deg = rad_to_deg(_off[i].length())
			dbg_off_bone = sk.get_bone_name(_bones[i])
	# write the drawn orientations back as local rotations (a bone whose parent and own offsets are both zero is left as it came)
	for i in n:
		var b: int = _bones[i]
		var parent: int = sk.get_bone_parent(b)
		var pd: Quaternion = drawn[parent] if drawn.has(parent) else (_global_rot(sk, parent, raw) if parent >= 0 else Quaternion.IDENTITY)
		var pr: Quaternion = raw[parent] if raw.has(parent) else pd
		if _off[i] == Vector3.ZERO and pd.is_equal_approx(pr):
			continue
		sk.set_bone_pose_rotation(b, (pd.inverse() * (drawn[b] as Quaternion)).normalized())


## Rotation vector (axis * angle) of `q`, shortest way round.
static func _rotv(q: Quaternion) -> Vector3:
	var u: Quaternion = q.normalized()
	if u.w < 0.0:
		u = -u
	var ang: float = 2.0 * acos(clampf(u.w, -1.0, 1.0))
	var ax: Vector3 = Vector3(u.x, u.y, u.z)
	return ax.normalized() * ang if ax.length_squared() > 1e-12 else Vector3.ZERO


static func _rotq(v: Vector3) -> Quaternion:
	var ang: float = v.length()
	return Quaternion(v / ang, ang) if ang > 1e-6 else Quaternion.IDENTITY


## This pass's skeleton-space rotation of bone `b`, using the values already settled this pass (parents first).
func _global_rot(sk: Skeleton3D, b: int, glob: Dictionary) -> Quaternion:
	if glob.has(b):
		return glob[b]
	var parent: int = sk.get_bone_parent(b)
	var pg: Quaternion = _global_rot(sk, parent, glob) if parent >= 0 else Quaternion.IDENTITY
	var g: Quaternion = (pg * sk.get_bone_pose_rotation(b)).normalized()
	glob[b] = g
	return g


## Turn the head (and a third of it on the neck) toward the look target, limited, by the eased weight.
func _apply_look(sk: Skeleton3D) -> void:
	var to_sk: Vector3 = sk.global_transform.affine_inverse() * look_target
	var head_g: Transform3D = sk.get_bone_global_pose(_head)
	var face: Vector3 = (head_g.basis.orthonormalized() * _head_fwd).normalized()
	var want: Vector3 = (to_sk - head_g.origin).normalized()
	if face.length() < 0.5 or want.length() < 0.5:
		return
	var ang: float = face.angle_to(want)
	if ang < 0.001:
		return
	var axis: Vector3 = face.cross(want).normalized()
	if axis.length() < 0.5:
		return
	var w: float = look_weight * look_weight * (3.0 - 2.0 * look_weight)
	var turn: float = minf(ang, deg_to_rad(LOOK_MAX_DEG)) * w
	var shares: Array = [[_neck, 0.35], [_head, 0.65]] if _neck >= 0 else [[_head, 1.0]]
	for s in shares:
		var b: int = int(s[0])
		var g: Basis = sk.get_bone_global_pose(b).basis
		var parent: int = sk.get_bone_parent(b)
		var pg: Basis = sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
		var new_g: Basis = Basis(axis, turn * float(s[1])) * g
		sk.set_bone_pose_rotation(b, (pg.inverse() * new_g).get_rotation_quaternion())
