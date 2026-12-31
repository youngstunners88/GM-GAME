extends SkeletonModifier3D
## Keeps a man's head sensibly on his shoulders over whatever clip he plays: its roll, nod and turn from the chest are held inside
## what a person standing and talking does.
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const ROLL := 0.10                 # rad off the chest: head to one side
const NOD := 0.17                  # rad: chin up or down
const TURN := 0.40                 # rad: looking left or right
const SOFT := 0.25                 # of the clip's movement beyond nothing that is kept, before the limit

var _head: int = -2
var _neck: int = -2
var _chest: int = -2


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	if _head == -2:
		_head = SOLVE._find(sk, "Head")
		_neck = SOLVE._find(sk, "Neck")
		_chest = sk.get_bone_parent(_neck) if _neck >= 0 else -1
	if _head < 0 or _neck < 0 or _chest < 0:
		return
	var chest: Basis = _off_rest(sk, _chest)
	var off: Basis = (chest.inverse() * _off_rest(sk, _head)).orthonormalized()
	var e: Vector3 = off.get_euler()
	var want := Basis.from_euler(Vector3(_held(e.x, NOD), _held(e.y, TURN), _held(e.z, ROLL)))
	# the neck takes half of it, the head arrives on the rest
	_put(sk, _neck, chest * Basis.IDENTITY.slerp(want, 0.5) * sk.get_bone_global_rest(_neck).basis.orthonormalized())
	_put(sk, _head, chest * want * sk.get_bone_global_rest(_head).basis.orthonormalized())


static func _held(angle: float, limit: float) -> float:
	return limit * tanh(angle * (1.0 - SOFT) / limit)


## How far bone `b` is turned from its rest, in the skeleton's space.
static func _off_rest(sk: Skeleton3D, b: int) -> Basis:
	return (sk.get_bone_global_pose(b).basis.orthonormalized() * sk.get_bone_global_rest(b).basis.orthonormalized().inverse()).orthonormalized()


static func _put(sk: Skeleton3D, b: int, global: Basis) -> void:
	var parent: Basis = sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.orthonormalized()
	sk.set_bone_pose_rotation(b, (parent.inverse() * global).orthonormalized().get_rotation_quaternion())
