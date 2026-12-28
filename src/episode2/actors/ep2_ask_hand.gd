class_name Ep2AskHand
extends SkeletonModifier3D
## "Your papers": the right forearm comes up and out in front of the chest with the palm turned up, laid over whatever clip is playing.
## Works on any humanoid rig whose arm bones end in RightArm / RightForeArm / RightHand (Mixamo prefixes included).
## ask(seconds) raises the hand, holds it, and lowers it again; `amount` (0..1) is how far it is up.

const RISE := 0.45                    # seconds to bring the hand up
const FALL := 0.6                     # seconds to let it down
## Directions in the body's own frame (x = his right, y = up, z = the way he faces).
const UPPER_DIR := Vector3(0.16, -0.78, 0.6)       # the upper arm hangs a little forward and out
const FORE_DIR := Vector3(0.18, 0.22, 0.96)        # the forearm reaches forward, just above level

var upper_dir: Vector3 = UPPER_DIR
var fore_dir: Vector3 = FORE_DIR
var amount: float = 0.0
var _hold: float = 0.0
var _up: bool = false
var _bones: PackedInt32Array = PackedInt32Array()
var _palm_local: Vector3 = Vector3.ZERO           # the palm's normal in the hand bone's own frame


## Attach to the first Skeleton3D under `folk`. Returns null when the rig has no right arm.
static func add_to(folk: Node3D) -> Ep2AskHand:
	var sks: Array = folk.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return null
	var sk: Skeleton3D = sks[0]
	if find_arm(sk).size() != 3:
		return null
	var m := Ep2AskHand.new()
	m.name = "AskHand"
	sk.add_child(m)
	return m


## [RightArm, RightForeArm, RightHand] bone indices, or fewer when the rig lacks them.
static func find_arm(sk: Skeleton3D) -> PackedInt32Array:
	var out := PackedInt32Array()
	for want in ["RightArm", "RightForeArm", "RightHand"]:
		for i in sk.get_bone_count():
			var n: String = sk.get_bone_name(i)
			if n == want or n.ends_with(":" + want) or n.ends_with("_" + want):
				out.append(i)
				break
	return out


## Hold the open hand out for `seconds` (the rise and fall are on top).
func ask(seconds: float) -> void:
	_up = true
	_hold = maxf(seconds, 0.1)


func lower() -> void:
	_up = false
	_hold = 0.0


func is_asking() -> bool:
	return _up or amount > 0.01


func _process(delta: float) -> void:
	step(delta)


## Advance the rise / hold / fall (runs every frame on its own).
func step(delta: float) -> void:
	if _up:
		amount = minf(1.0, amount + delta / RISE)
		if amount >= 1.0:
			_hold -= delta
			if _hold <= 0.0:
				_up = false
	else:
		amount = maxf(0.0, amount - delta / FALL)


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or amount <= 0.001:
		return
	if _bones.size() != 3:
		_bones = find_arm(sk)
		if _bones.size() != 3:
			return
		# the rest pose is a T-pose: arms out level, palms down; that "down" in the hand bone's frame is the palm's normal
		var rest_h: Basis = sk.get_bone_global_rest(_bones[2]).basis.orthonormalized()
		_palm_local = (rest_h.inverse() * Vector3.DOWN).normalized()
	var k: float = amount * amount * (3.0 - 2.0 * amount)
	var a: int = _bones[0]
	var f: int = _bones[1]
	var h: int = _bones[2]
	# the body's frame in skeleton space: up, forward from the owner node, right from the shoulder's side of the hips
	var inv: Basis = sk.global_transform.basis.inverse()
	var owner3d: Node3D = sk
	while owner3d.get_parent() is Node3D and not (owner3d is Ep2TownFolk):
		owner3d = owner3d.get_parent() as Node3D
	var up: Vector3 = (inv * Vector3.UP).normalized()
	var fwd: Vector3 = (inv * owner3d.global_basis.z).normalized()
	fwd = (fwd - up * fwd.dot(up)).normalized()
	var right: Vector3 = up.cross(fwd).normalized()
	var shoulder: Vector3 = sk.get_bone_global_pose(a).origin
	var hips_side: Vector3 = shoulder - sk.get_bone_global_pose(maxi(sk.get_bone_parent(a), 0)).origin
	if hips_side.dot(right) < 0.0:
		right = -right
	var want_u: Vector3 = (right * upper_dir.x + up * upper_dir.y + fwd * upper_dir.z).normalized()
	var want_f: Vector3 = (right * fore_dir.x + up * fore_dir.y + fwd * fore_dir.z).normalized()
	# upper arm
	var ga: Transform3D = sk.get_bone_global_pose(a)
	var gf: Transform3D = sk.get_bone_global_pose(f)
	var ba: Basis = _aim(ga.basis, gf.origin - ga.origin, want_u, k)
	_set_global_rot(sk, a, ba)
	# forearm (its global follows the new upper arm)
	ga = sk.get_bone_global_pose(a)
	gf = ga * sk.get_bone_pose(f)
	var gh: Transform3D = gf * sk.get_bone_pose(h)
	var bf: Basis = _aim(gf.basis, gh.origin - gf.origin, want_f, k)
	# twist the forearm about its own line until the palm faces up
	var hand_b: Basis = bf.orthonormalized() * sk.get_bone_pose(h).basis.orthonormalized()
	var palm: Vector3 = hand_b * _palm_local
	var axis: Vector3 = want_f.slerp((gh.origin - gf.origin).normalized(), 1.0 - k).normalized()
	var p0: Vector3 = (palm - axis * palm.dot(axis))
	var p1: Vector3 = (up - axis * up.dot(axis))
	if p0.length() > 0.001 and p1.length() > 0.001:
		var ang: float = p0.normalized().signed_angle_to(p1.normalized(), axis)
		bf = Basis(axis, ang * k) * bf.orthonormalized()
	_set_global_rot(sk, f, bf)


## `b` turned so that its bone line `line` points along `want`, blended by `k`.
static func _aim(b: Basis, line: Vector3, want: Vector3, k: float) -> Basis:
	var from: Vector3 = line.normalized()
	if from.length() < 0.5:
		return b.orthonormalized()
	var to: Vector3 = from.slerp(want, k).normalized()
	var axis: Vector3 = from.cross(to)
	if axis.length() < 0.00001:
		return b.orthonormalized()
	return Basis(axis.normalized(), from.angle_to(to)) * b.orthonormalized()


## Write a skeleton-space rotation back as the bone's local pose rotation.
static func _set_global_rot(sk: Skeleton3D, bone: int, global_b: Basis) -> void:
	var parent: int = sk.get_bone_parent(bone)
	var pb: Basis = sk.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(bone, (pb.inverse() * global_b.orthonormalized()).get_rotation_quaternion())
