class_name Ep2RemingtonView
extends RefCounted
const MODEL := preload("res://src/episode2/assets/weapons/armory/remington_1875_gold.glb")

const FOUNDER_MODEL := preload("res://src/episode2/assets/weapons/armory/golden_revolver_founder.glb")
const FOUNDER_TURN := PI * 0.5
const FOUNDER_OFFSET := Vector3(0.0, -0.45, -0.157)

## Gun only (glove and bracer stripped in Blender: tools/ep2_blender/revolver_gun_only.py) for the third-person
## director, where the hero's own hand holds it.
const FOUNDER_GUN_MODEL := preload("res://src/episode2/assets/weapons/armory/golden_revolver_gun.glb")

static func make_held() -> Node3D:
	var root := Node3D.new()
	root.name = "GoldenRemington1875"
	var model: Node3D = FOUNDER_GUN_MODEL.instantiate()
	model.name = "FounderRevolverGun"
	model.rotation.y = FOUNDER_TURN
	model.position = FOUNDER_OFFSET
	root.add_child(model)
	return root

static func make_founder() -> Node3D:
	var root := Node3D.new()
	root.name = "GoldenRemington1875"
	var model: Node3D = FOUNDER_MODEL.instantiate()
	model.name = "FounderRevolver"
	model.rotation.y = FOUNDER_TURN
	model.position = FOUNDER_OFFSET
	root.add_child(model)
	root.set_meta("hip_rotation", Vector3(0.03, PI + 0.28, -0.04))
	root.set_meta("hip_offset", Vector3(0.015, 0.055, -0.08))
	root.set_meta("arm_pivot", Vector3(-0.14, -0.23, -0.33))
	root.set_meta("ads_cam", Vector3(0, 0.095, -0.60))
	var carry := Transform3D(Basis.from_euler(root.get_meta("hip_rotation")).scaled(Vector3.ONE * Ep2Viewmodel.VM_SCALE), Ep2Viewmodel.VM_HIP_POS + Vector3(root.get_meta("hip_offset")))
	Ep2GoldCoat.on_hand(model, (carry * model.transform).affine_inverse() * Vector3.ZERO - Ep2LilBluntArms.mouth(false))
	return root

static func make() -> Node3D:
	var root: Node3D = MODEL.instantiate()
	root.name = "GoldenRemington1875"
	var hand: Node3D = preload("res://src/episode2/assets/weapons/armory/remington_grip_hand.glb").instantiate()
	hand.name = "RightArm"
	root.add_child(hand)
	root.set_meta("hip_rotation", Vector3(0.03, PI + 0.28, -0.04))
	root.set_meta("hip_offset", Vector3(0.015, 0.055, -0.08))
	root.set_meta("arm_pivot", Vector3(-0.14, -0.23, -0.33))
	root.set_meta("ads_cam", Vector3(0, 0.063, -0.52))
	return root
