class_name Ep2RifleCarry
extends Node3D
## A standing man's Winchester, held level across his middle in both hands over whatever clip is playing.

const BONE := "Spine01"
const SCALE := 0.9
const DIP := 0.05                                   # radians the muzzle hangs below level
## Skeleton rest space (metres at the model's own height, he faces +z, his right is -x).
const GRIP := Vector3(-0.18, 1.08, 0.235)           # his right wrist, on the stock
const FORE_LOCAL := Vector3(0.0, 0.03, 0.40)        # the fore-end on the gun, whose origin is the grip
const HAND_BACK := {"Right": Vector3(0.0, 0.075, 0.01), "Left": Vector3(0.0, 0.1, 0.0)}   # wrist above its hold, fingers over the gun

var rifle: Node3D = null
var hands: Array[Ep2ArmIK] = []
var _folk: Node3D = null


## Null when the model has no such rig or the rifle is missing.
static func add_to(folk: Node3D) -> Ep2RifleCarry:
	var sks: Array = folk.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty() or not ResourceLoader.exists(Ep2HammerLoadout.WIN_MODEL):
		return null
	var sk: Skeleton3D = sks[0]
	var bone: int = sk.find_bone(BONE)
	if bone < 0 or sk.find_bone("RightHand") < 0 or sk.find_bone("LeftHand") < 0:
		return null
	var seat := BoneAttachment3D.new()
	seat.name = "RifleSeat"
	sk.add_child(seat)
	seat.bone_name = BONE
	var carry := Ep2RifleCarry.new()
	carry.name = "RifleCarry"
	carry._folk = folk
	seat.add_child(carry)
	var turn := Basis(Vector3.BACK, -DIP) * Basis(Vector3.UP, PI * 0.5)       # muzzle to his left
	var held := Transform3D(turn.scaled(Vector3.ONE * SCALE), Vector3.ZERO)
	held.origin = GRIP
	var from_bone: Transform3D = sk.get_bone_global_rest(bone).affine_inverse()
	carry.transform = from_bone * held
	carry.rifle = Ep2HammerLoadout.long_gun_in_hand(Ep2ArmoryState.WIN)
	carry.add_child(carry.rifle)
	for side: String in ["Right", "Left"]:
		var ik := Ep2ArmIK.new()
		ik.name = side + "RifleHand"
		ik.side = side
		ik.follow_bone = BONE
		var at: Vector3 = Vector3.ZERO if side == "Right" else FORE_LOCAL
		ik.follow_local = from_bone * (held * at + HAND_BACK[side])
		ik.reaching = true
		sk.add_child(ik)
		carry.hands.append(ik)
	return carry


## Let the rifle go: his arms are his own again.
func drop() -> void:
	for ik in hands:
		ik.reaching = false
		ik.follow_bone = ""
		ik.influence = 0.0
	hands.clear()
	set_process(false)
	if rifle != null:
		var lie := Transform3D(Basis(Vector3.UP, _folk.global_rotation.y + 0.6) * Basis(Vector3.BACK, PI * 0.5),
			_folk.global_position + Vector3(0, 0.05, 0))
		rifle.top_level = true
		rifle.global_transform = lie.scaled_local(Vector3.ONE * SCALE * _folk.global_basis.get_scale().y)
		rifle.visible = true


func _process(_delta: float) -> void:
	if _folk != null and _folk.get("dead") == true:
		drop()
