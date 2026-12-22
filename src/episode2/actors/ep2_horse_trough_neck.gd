class_name Ep2HorseTroughNeck
extends SkeletonModifier3D
## Lays a standing horse's neck out over a trough rim and puts its muzzle in the water. Runs over the horse_stand clip.
const BONES: Array = ["neck1", "neck2", "head"]
## Turn of each bone from the standing pose, nose down, in the horse's own frame (degrees). Bent this way it clears the rim by a hand.
const DOWN: Array = [-53.0, -52.0, -32.0]
const MUZZLE_M := 0.40
const SIP_DEG := 2.5
const SIP_HZ := 0.55

var horse: Node3D
var weight: float = 0.0                      # 0 head up .. 1 drinking
var clock: float = 0.0                       # seconds of drinking: paces the swallows


static func fit(who: Node3D) -> Ep2HorseTroughNeck:
	for node in who.find_children("*", "Skeleton3D", true, false):
		var neck := Ep2HorseTroughNeck.new()
		neck.name = "TroughNeck"
		neck.horse = who
		node.add_child(neck)
		return neck
	return null


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or horse == null or weight <= 0.0:
		return
	var eased: float = smoothstep(0.0, 1.0, weight)
	var side: Vector3 = (sk.global_basis.inverse() * horse.global_basis.z).normalized()
	var turned: Array = []
	for i in BONES.size():
		var b: int = sk.find_bone(BONES[i])
		if b < 0: return
		var deg: float = float(DOWN[i]) * eased
		if i == 2: deg += sin(clock * TAU * SIP_HZ) * SIP_DEG * eased
		turned.append([b, Basis(side, deg_to_rad(deg)) * sk.get_bone_global_pose(b).basis.orthonormalized()])
	for row in turned:
		var parent: Basis = sk.get_bone_global_pose(sk.get_bone_parent(row[0])).basis.orthonormalized()
		sk.set_bone_pose_rotation(row[0], (parent.inverse() * (row[1] as Basis)).get_rotation_quaternion())


## The muzzle in world space for the pose as it stands now.
func muzzle() -> Vector3:
	var sk: Skeleton3D = get_skeleton()
	var h: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head"))
	return h.origin + h.basis.y.normalized() * MUZZLE_M
