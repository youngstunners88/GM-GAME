class_name Ep2TorsoAim
extends SkeletonModifier3D
## Turns a man's chest, head and both arms together from the waist over whatever clip he plays, so a gun solved level in his hands
## points up, down or to one side with his boots still. Add it before any arm reach.
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
var pitch: float = 0.0                       # rad, + raises the barrel
var yaw: float = 0.0                         # rad, + turns him to his left
var jolt: float = 0.0                        # 0..1, a shot pushing his shoulder back
var forward: Vector3 = Vector3.BACK          # world, the way his body faces
const JOLT_PITCH := 0.045
var _spine: int = -2


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or absf(pitch) + absf(yaw) + absf(jolt) < 0.0005:
		return
	if _spine == -2:
		_spine = SOLVE._find(sk, "Spine")
	if _spine < 0:
		return
	var inv: Basis = sk.global_basis.inverse()
	var up: Vector3 = (inv * Vector3.UP).normalized()
	var fwd: Vector3 = (inv * forward).normalized()
	var right: Vector3 = fwd.cross(up).normalized()
	var above: Basis = sk.get_bone_global_pose(sk.get_bone_parent(_spine)).basis.orthonormalized()
	var turned: Basis = Basis(up, yaw) * Basis(right, pitch + jolt * JOLT_PITCH) * sk.get_bone_global_pose(_spine).basis.orthonormalized()
	sk.set_bone_pose_rotation(_spine, (above.inverse() * turned).get_rotation_quaternion())
