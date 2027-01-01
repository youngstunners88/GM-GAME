extends SkeletonModifier3D
## Closes a townsperson's fingers into fists, over whatever clip he plays. A rig without finger bones keeps its modelled hand.

const TIGHT := 1.05
var _fingers: Dictionary = {}


## Fists on or off for `f`; made the first time he needs them.
static func clench(f: Ep2TownFolk, on: bool) -> void:
	if f.model == null:
		return
	for sk: Skeleton3D in f.model.find_children("*", "Skeleton3D", true, false):
		var fists: SkeletonModifier3D = sk.get_node_or_null("Fists") as SkeletonModifier3D
		if fists == null and on:
			fists = new()
			fists.name = "Fists"
			fists._read(sk)
			sk.add_child(fists)
		if fists != null and fists.active != on:
			fists.active = on
			if not on:
				for b: int in fists._fingers:
					sk.reset_bone_pose(b)


## The rig stands arms out, palms down, in its rest pose.
func _read(sk: Skeleton3D) -> void:
	var up: Vector3 = (sk.get_bone_global_rest(Ep2DrinkPose._find(sk, "Head")).origin - sk.get_bone_global_rest(Ep2DrinkPose._find(sk, "Hips")).origin).normalized()
	for side: String in ["Left", "Right"]:
		var hand: int = sk.find_bone(side + "Hand")
		if hand >= 0:
			_fingers.merge(Ep2HandCurl.pose(sk, side, TIGHT, sk.get_bone_global_rest(hand).basis.orthonormalized().inverse() * -up))


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	for b: int in _fingers:
		sk.set_bone_pose_rotation(b, _fingers[b])
