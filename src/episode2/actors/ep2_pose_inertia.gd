class_name Ep2PoseInertia
extends SkeletonModifier3D
## FIX THE SHIT F4 (founder 2026-12-06, image2: Rich "spastic as fuck"; B6 had already tried deterministic blending).
## Measured with tests/ep2_rich_jitter_test (skill ep2-bone-jitter-probe): his upper body is written by several systems in turn - the
## held clips (instant cuts), the lit case's arm IK (Ep2ArmIK, released in one frame), a SharpsOut take SCRUBBED at speed 0 (which
## cannot crossfade at all) - and every hand-over between two writers snapped a hand 10-16 cm and up to 45 deg in a single frame.
##
## This is the last modifier on his skeleton (inertialisation, the standard game-animation answer to writer hand-overs): it remembers
## the pose it drew last frame and lets each upper-body bone turn toward the incoming pose at no more than a human angular speed, so a
## cut or an IK release becomes a short ease instead of a pop. Smooth motion slower than the caps passes through untouched.
##
## It also carries his HEAD LOOK: while `look_weight` > 0 the head (and a share on the neck) turns toward `look_target` (world), limited
## to LOOK_MAX_DEG, so he looks at Lil Blunt while he presents the rifle instead of over his shoulder.

## Angular speed caps, degrees per second, by bone-name key (first match wins; checked in order).
const CAPS: Array = [
	["hand", 260.0], ["forearm", 240.0], ["arm", 200.0], ["shoulder", 120.0],
	["head", 160.0], ["neck", 140.0], ["spine", 90.0], ["hips", 110.0],
]
const LOOK_MAX_DEG := 55.0
const LOOK_EASE_S := 0.45            # look weight eases in/out over this

var look_target: Vector3 = Vector3.INF
var look_on: bool = false
var look_weight: float = 0.0

var _bones: PackedInt32Array = PackedInt32Array()
var _caps: PackedFloat32Array = PackedFloat32Array()
var _last: Array[Quaternion] = []
var _primed: bool = false
var _head: int = -1
var _neck: int = -1
var _head_fwd: Vector3 = Vector3.FORWARD          # the head's face direction in its own bone frame (from the rest pose)


## Install on `sk` as its LAST modifier. `forward_skeleton` is the character's facing in skeleton space (model +Z).
static func install(sk: Skeleton3D, forward_skeleton: Vector3) -> Ep2PoseInertia:
	var old: Node = sk.get_node_or_null("PoseInertia")
	if old != null:
		sk.move_child(old, -1)
		return old as Ep2PoseInertia
	var m := Ep2PoseInertia.new()
	m.name = "PoseInertia"
	sk.add_child(m)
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
		for c in CAPS:
			if str(c[0]) in n:
				_bones.append(b)
				_caps.append(float(c[1]))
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
	var dt: float = clampf(get_process_delta_time(), 1.0 / 240.0, 0.1)
	look_weight = move_toward(look_weight, 1.0 if look_on and look_target.is_finite() else 0.0, dt / LOOK_EASE_S)
	if look_weight > 0.0 and _head >= 0 and look_target.is_finite():
		_apply_look(sk)
	if not _primed or _last.size() != _bones.size():
		_last.resize(_bones.size())
		for i in _bones.size():
			_last[i] = sk.get_bone_pose_rotation(_bones[i])
		_primed = true
		return
	for i in _bones.size():
		var b: int = _bones[i]
		var cur: Quaternion = sk.get_bone_pose_rotation(b).normalized()
		var prev: Quaternion = _last[i]
		var ang: float = prev.angle_to(cur)
		var cap: float = deg_to_rad(_caps[i]) * dt
		var q: Quaternion = cur if ang <= cap else prev.slerp(cur, cap / ang)
		if ang > cap:
			sk.set_bone_pose_rotation(b, q)
		_last[i] = q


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
	var turn: float = minf(ang, deg_to_rad(LOOK_MAX_DEG)) * look_weight
	var shares: Array = [[_neck, 0.35], [_head, 0.65]] if _neck >= 0 else [[_head, 1.0]]
	for s in shares:
		var b: int = int(s[0])
		var g: Basis = sk.get_bone_global_pose(b).basis
		var parent: int = sk.get_bone_parent(b)
		var pg: Basis = sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
		var new_g: Basis = Basis(axis, turn * float(s[1])) * g
		sk.set_bone_pose_rotation(b, (pg.inverse() * new_g).get_rotation_quaternion())
