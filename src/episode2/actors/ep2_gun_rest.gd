class_name Ep2GunRest
extends SkeletonModifier3D
## Carries a man's gun and its sling with him: after every other change to his pose is made, the gun goes where his hand or his back is.
## Its children are in the skeleton's frame. Keep it the last modifier on the skeleton.
var gun: Node3D = null
var strap: Node3D = null
var hand: int = -1
var back: int = -1
var in_hand: bool = false
var seat: Transform3D = Transform3D.IDENTITY           # the gun in the frame of the bone that has it
var strap_seat: Transform3D = Transform3D.IDENTITY     # the sling in the back bone's frame
## Those two bones as last drawn, skeleton frame.
var hand_at: Transform3D = Transform3D.IDENTITY
var back_at: Transform3D = Transform3D.IDENTITY


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or gun == null:
		return
	hand_at = sk.get_bone_global_pose(hand)
	back_at = sk.get_bone_global_pose(back)
	gun.transform = (hand_at if in_hand else back_at) * seat
	if strap != null:
		strap.transform = back_at * strap_seat


## The other bone takes it where it is now.
func give(to_hand: bool) -> void:
	if to_hand != in_hand:
		in_hand = to_hand
		seat = (hand_at if in_hand else back_at).affine_inverse() * gun.transform


func world(at: Transform3D) -> Transform3D:
	return get_skeleton().global_transform * at
