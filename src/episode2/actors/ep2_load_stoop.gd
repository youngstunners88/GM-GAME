class_name Ep2LoadStoop
extends SkeletonModifier3D
## Bends a man to a low load over whatever clip he plays: the hips go down and back, the knees fold, the chest tips forward, the boots
## stay where the clip put them. Add it before the arm reaches, which then work from the lowered shoulders.
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const LEAN_PER_M := 1.15                     # rad of chest lean per metre of drop
const BACK := 0.35                           # hips back, of the drop
const FINGERS := ["Index", "Middle", "Ring", "Pinky"]
const CURL := [0.95, 1.25, 0.7]              # rad per joint in a closed fist
var drop: float = 0.0                        # metres the hips go down
var grip: float = 0.0                        # 0 open hand .. 1 closed on a bar
var forward: Vector3 = Vector3.FORWARD       # world, the way he faces
var _bones: Dictionary = {}


func _bone(sk: Skeleton3D, part: String) -> int:
	if not _bones.has(part):
		_bones[part] = SOLVE._find(sk, part)
	return _bones[part]


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	if grip > 0.001:
		_close_hands(sk)
	var hips: int = _bone(sk, "Hips")
	if drop <= 0.0005 or hips < 0:
		return
	var inv: Basis = sk.global_basis.inverse()
	var unit: float = sk.global_basis.get_scale().y
	var up: Vector3 = (inv * Vector3.UP).normalized()
	var fwd: Vector3 = (inv * forward).normalized()
	var right: Vector3 = fwd.cross(up).normalized()
	var feet: Dictionary = {}
	for side in ["Left", "Right"]:
		feet[side] = sk.get_bone_global_pose(_bone(sk, side + "Foot"))
	var parent: int = sk.get_bone_parent(hips)
	var pb: Basis = sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_position(hips, sk.get_bone_pose_position(hips) - pb.inverse() * (up + fwd * BACK) * (drop / unit))
	var lean: float = drop * LEAN_PER_M
	for part in [["Spine", 0.5], ["Spine1", 0.5], ["Neck", -0.45]]:
		_tip(sk, _bone(sk, part[0]), right, -lean * float(part[1]))
	for side in ["Left", "Right"]:
		var foot: int = _bone(sk, side + "Foot")
		var at: Transform3D = feet[side]
		Ep2ArmIK.solve_two_bone(sk, _bone(sk, side + "UpLeg"), _bone(sk, side + "Leg"), foot, at.origin, fwd)
		sk.set_bone_pose_rotation(foot, (sk.get_bone_global_pose(sk.get_bone_parent(foot)).basis.orthonormalized().inverse() * at.basis.orthonormalized()).get_rotation_quaternion())


func _tip(sk: Skeleton3D, bone: int, axis: Vector3, angle: float) -> void:
	if bone < 0:
		return
	var pb: Basis = sk.get_bone_global_pose(sk.get_bone_parent(bone)).basis.orthonormalized()
	sk.set_bone_pose_rotation(bone, (pb.inverse() * Basis(axis, angle) * sk.get_bone_global_pose(bone).basis.orthonormalized()).get_rotation_quaternion())


func _close_hands(sk: Skeleton3D) -> void:
	for side in ["Left", "Right"]:
		for f in FINGERS:
			for k in 3:
				var b: int = _bone(sk, "%sHand%s%d" % [side, f, k + 1])
				if b < 0:
					continue
				var shut: Quaternion = sk.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, CURL[k])
				sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(shut, grip))
