class_name Ep2BullRestArm
extends SkeletonModifier3D
var resting: bool = false
var hold_left: bool = false


func _process_modification() -> void:
	if not resting and not hold_left:
		return
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	var bones: Array = ["RightShoulder", "RightArm", "RightForeArm", "RightHand",
		"LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand"] if resting else ["LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand"]
	for bn in bones:
		var bone: int = sk.find_bone(bn)
		if bone >= 0:
			sk.set_bone_pose_rotation(bone, sk.get_bone_rest(bone).basis.get_rotation_quaternion())
