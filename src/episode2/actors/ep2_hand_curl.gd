class_name Ep2HandCurl
extends RefCounted
## Finger poses for a rig whose hands have finger bones (LeftHandThumb1 .. RightHandPinky3), as rotations over its rest pose.

const FLAT := -0.07               # laid on a table: a touch back, so palm and fingertips both rest on it
const RIM := 0.42                 # round the rim of a glass from above
const GRIP := 1.0                 # closed on a bottle or a pistol grip
const BEND := [66.0, 82.0, 52.0]  # degrees each finger joint bends in a full grip
const THUMB := [24.0, 34.0, 30.0]


## The finger bones of a side, thumb first (empty when the rig has none).
static func bones(sk: Skeleton3D, side: String) -> Array:
	var out: Array = []
	for finger in ["Thumb", "Index", "Middle", "Ring", "Pinky"]:
		for joint in ["1", "2", "3"]:
			var b: int = sk.find_bone(side + "Hand" + finger + joint)
			if b >= 0:
				out.append(b)
	return out


## {bone: pose rotation} for `amount` of a grip (0 = as modelled). `palm` = the palm's outward normal in the hand bone's rest frame.
static func pose(sk: Skeleton3D, side: String, amount: float, palm: Vector3) -> Dictionary:
	var out: Dictionary = {}
	var hand: int = sk.find_bone(side + "Hand")
	var list: Array = bones(sk, side)
	if hand < 0 or list.is_empty():
		return out
	var n: Vector3 = (sk.get_bone_global_rest(hand).basis.orthonormalized() * palm).normalized()
	for b in list:
		var bone: String = sk.get_bone_name(b)
		var joint: int = int(bone.right(1)) - 1
		var rest: Basis = sk.get_bone_global_rest(b).basis.orthonormalized()
		var along: Vector3 = rest.y
		var axis: Vector3 = (rest.inverse() * along.cross(n)).normalized()
		var bend: float = (THUMB if "Thumb" in bone else BEND)[joint]
		out[b] = sk.get_bone_rest(b).basis.get_rotation_quaternion() * Quaternion(axis, deg_to_rad(bend * amount))
	return out
