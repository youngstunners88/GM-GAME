class_name Ep2BullRestArm
extends SkeletonModifier3D
## His arms hang still instead of following the clip: both while `resting`, the left one (the rifle hand) also while `hold_left`.
const EASE_S := 0.25
## Its clock: with an actor the right arm eases between the clip and hanging still; without one, or `at_once`, it switches in one frame.
var actor: Ep2Actor = null
var resting: bool = false
var at_once: bool = false
var hold_left: bool = false
var _right: float = -1.0
var _time: float = 0.0


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	var goal: float = 1.0 if resting else 0.0
	if actor == null or at_once or _right < 0.0:
		_right = goal
	else:
		_right = move_toward(_right, goal, maxf(0.0, actor.motion_time - _time) / EASE_S)
	_time = actor.motion_time if actor != null else 0.0
	if _right > 0.0:
		_hang(sk, "Right", smoothstep(0.0, 1.0, _right))
	if resting or hold_left:
		_hang(sk, "Left", 1.0)


func _hang(sk: Skeleton3D, side: String, k: float) -> void:
	for part in ["Shoulder", "Arm", "ForeArm", "Hand"]:
		var bone: int = sk.find_bone(side + part)
		if bone >= 0:
			sk.set_bone_pose_rotation(bone, sk.get_bone_pose_rotation(bone).slerp(sk.get_bone_rest(bone).basis.get_rotation_quaternion(), k))
