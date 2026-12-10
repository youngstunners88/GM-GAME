class_name Ep2PoseInertia
extends SkeletonModifier3D
## FIX THE SHIT F4 (founder 2026-12-06, image2: Rich "spastic as fuck"; B6 had already tried deterministic blending).
## Measured with tests/ep2_rich_jitter_test (skill ep2-bone-jitter-probe): his upper body is written by several systems in turn - the
## held clips (instant cuts), the lit case's arm IK (Ep2ArmIK), a SharpsOut take SCRUBBED at speed 0 (which cannot crossfade at all) -
## and every hand-over between two writers snapped a hand 10-16 cm and up to 45 deg in a single frame.
##
## This is the FIRST modifier on his skeleton (before the arm IK, which keeps the last word on hand contact: an offset after it took his
## hand 38-50 cm off the Sharps' grip, measured) and does INERTIALIZATION, the standard game-animation answer to writer hand-overs:
##   * each upper-body bone's skeleton-space orientation is followed frame to frame;
##   * a CUT is a frame whose orientation is far from where the bone's own last turn predicted it (a smooth reach, however fast, changes
##     its turn a little each frame; a cut does not - a speed or ratio test either froze fast reaches or let small cuts through, measured);
##     a SPIKE (off by twice what it was off last frame) holds the whole skeleton, a steady deviation holds only its own bone (F4 2026-12-07);
##   * at a cut the bone keeps the orientation it was drawn with and remembers the difference as an OFFSET, which a critically damped
##     spring (OMEGA) then takes to nothing starting from rest, so a cut becomes an ease-in-ease-out instead of a pop (an exponential decay
##     starts at full speed: that first frame still read as a pop, measured);
##   * all other motion passes through exactly, however fast (a speed cap lagged Rich's reach and let it catch up in one frame, measured).
## Orientations are compared in SKELETON space, parent first: a per-bone local limit added up down the chain (spine + shoulder + arm +
## forearm turned the hand 30 deg in one frame, measured).
##
## It also carries his HEAD LOOK: while `look_weight` > 0 the head (and a share on the neck) turns toward `look_target` (world), limited
## to LOOK_MAX_DEG, so he looks at Lil Blunt while he presents the rifle instead of over his shoulder.

## The bones it follows, by bone-name key.
const KEYS: PackedStringArray = ["hand", "forearm", "arm", "shoulder", "head", "neck", "spine", "hips"]
const OMEGA := 8.0                    # the offset spring's natural frequency (1/s): a 30 deg cut eases out in about 0.5 s, at most ~90 deg/s (10: a re-keyed offset pulled his forearm 7 deg in a frame, measured)
const CUT_DEG_S := 120.0              # a frame off its predicted orientation by more than this (deg/s x the frame) is a cut
const CUT_MIN_DEG := 4.0              # ... and never under this: at a fast frame rate a walk's own 2-3.5 deg wobble counted as a cut every
                                      # frame for a second, each cut carried the old turn on, and his leaning body lagged 18 cm short of the
                                      # Sharps (measured)
const CUT_TURN_KEEP := 0.5            # once a bone has been cut LATCH_FRAMES frames running, the turn it carries on with halves each frame
const LATCH_FRAMES := 3               # (a real clip cut is one frame; a bone cut frame after frame is a latch, see _process_modification)
const LOOK_MAX_DEG := 55.0
const LOOK_EASE_S := 0.45             # look weight eases in/out over this

var look_target: Vector3 = Vector3.INF
var look_on: bool = false
var look_weight: float = 0.0
var _force_cut: bool = false
var _omega: float = OMEGA               # the spring of the offsets now running (a writer's cut may ask for a slower one)


## A writer that CUTS (a clip switch it cannot crossfade, such as the speed-0 scrub of a take) says so: the next pass carries every bone on
## from where it was drawn and eases the difference out, however small each bone's share of it is. Round 2 (founder 2026-12-09, "the Sharps
## lesson was never fixed"): the put-back's cut into the scrubbed lift take moved each bone 3-4 deg - under the cut test's 4 deg floor - and
## added up to a 3.6 cm jump of his head and shoulders in one frame (measured, tools/ep2_shots/sharps_lesson_frames).
## `omega` (1/s) eases this cut slower than OMEGA when it is a big one, such as a whole-body change of pose; it holds until every offset is out.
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
## Each bone's deviation from its prediction last frame (and at this frame's start). A cut keeps the bone's old turn for its prediction,
## so a slow change of speed read the same 5-7 deg off it frame after frame - a "cut" every frame for 20 frames, and his hips carried a
## stale 19 deg offset (measured). A cut is a SPIKE: off by the threshold AND by twice what the bone was off last frame; a steady
## deviation is the bone's new motion and passes (and re-learns its turn).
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
		if dev > deg_to_rad(maxf(CUT_DEG_S * dt, CUT_MIN_DEG)):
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
			# the cut does not count as the bone's own turn, and the turn it carries on with DIES AWAY (founder 2026-12-10, measured): kept
			# whole, a bone cut while it was turning was predicted to go on turning forever, so once it stopped every frame was another cut,
			# the offset was re-locked each frame and never eased out - Rich's right hand stayed 33.5 deg off his clip (the Sharps 26 deg
			# muzzle-down) for the whole 22 s lesson talk (tools/ep2_shots/rich_sharps_hold_views)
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
	# eased in and out (round 2, founder 2026-12-09 "the Sharps lesson was never fixed"): a linear weight turned his head at full speed to the
	# last frame and stopped dead as the look let go, while his body turned to the case - a head jolt at the put-back, measured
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
