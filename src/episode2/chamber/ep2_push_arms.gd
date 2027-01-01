class_name Ep2PushArms
extends Node3D

## Shoulders from the eye, in his body's frame (x right, y up, z ahead), metres: the same points the bow's arms run to.
const SHOULDER := Vector3(0.21, -0.30, -0.04)
## His bare forearm past the bracer's cut to the elbow, glove metres: the glove's own forearm already runs most of a forearm (fist to cut 0.40),
## and on a rope at chest height a longer one folds the elbow shut (0.26 bent it to 59 degrees).
const PUSH_FOREARM := 0.09
## Glove scale in the world (1.0 = the model's metres, the size it is held at on the lake bank and in the town).
const GLOVE_SCALE := 0.95

var size: float = GLOVE_SCALE

var _hands: Array[Node3D] = []
var _glb: bool = false
var _dim: float = 0.0                           # 0: his gloves as they come


func build() -> void:
	name = "LilBluntLoadingHands"
	_glb = Ep2Extras.has(Ep2Extras.GUN_HAND)
	if _glb:
		for left in [true, false]:
			var hand: Node3D = Ep2LilBluntArms.glove(left)
			Ep2LilBluntArms.bare_fist(hand, left)
			hand.scale = Vector3.ONE * size                      # keeps glove()'s names GunHandLeft / GunHand (the gates find his gloves by them)
			add_child(hand)
			_hands.append(hand)
		return
	var skin := Ep2ViewHands._mat(Color(0.24, 0.42, 0.13), 0.95, 0.03)
	var dark := Ep2ViewHands._mat(Ep2ViewHands.GREEN_DARK, 0.95, 0.02)
	var leather := Ep2ViewHands._mat(Ep2ViewHands.LEATHER, 0.8, 0.0)
	var brass := Ep2ViewHands._mat(Ep2ViewHands.BRASS, 0.35, 0.0)
	for left in [true, false]:
		var hand := Node3D.new()
		hand.name = "PushHandLeft" if left else "PushHandRight"
		add_child(hand)
		Ep2ViewHands._arm(hand, "L" if left else "R", Vector3.ZERO, Vector3(-1, 0, 0), skin, dark, leather, brass, left, 0.32)
		_hands.append(hand)


## Light his bare hands as the held guns are lit: no world shadow falls on them, and they give back less light where the room's picture is
## exposed brighter.
func match_scene(env: Environment) -> void:
	_dim = Ep2Viewmodel.scene_dim(env)
	for hand in _hands: _light_hand(hand)


func _light_hand(hand: Node3D) -> void:
	for n in hand.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.material_override == null:
			if mi.mesh.get_surface_count() == 0 or not mi.mesh.surface_get_material(0) is BaseMaterial3D: continue
			mi.material_override = mi.mesh.surface_get_material(0).duplicate()
			mi.material_override.disable_receive_shadows = true
		Ep2Viewmodel._dim_material(mi.material_override, _dim)


## A shoulder in the world: `eye` his eye, `body_yaw` the way his body faces (yaw 0 = +z, PI/2 = +x), `side` -1 left / +1 right.
static func shoulder(eye: Vector3, body_yaw: float, side: float) -> Vector3:
	var fwd := Vector3(sin(body_yaw), 0.0, cos(body_yaw))
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	return eye + right * SHOULDER.x * side + Vector3.UP * SHOULDER.y + fwd * SHOULDER.z


## Place both arms for this frame: fists at `grips` [left, right] (world), wrapped round `around` (the rope's line), each arm solved back
## to its shoulder. `shown` false hides everything (the hands are off the crate).
func pose(eye: Vector3, body_yaw: float, grips: Array, around: Vector3, shown: bool) -> void:
	visible = shown
	if not shown or _hands.size() < 2:
		return
	for i in 2:
		var side: float = -1.0 if i == 0 else 1.0
		var hand: Node3D = _hands[i]
		var grip: Vector3 = grips[i]
		var sh: Vector3 = shoulder(eye, body_yaw, side)
		# the forearm leaves the fist toward the shoulder, the elbow a little down and out (how arms brace on a load)
		var right := Vector3(-cos(body_yaw), 0.0, sin(body_yaw))
		var forearm: Vector3 = ((sh - grip).normalized() + Vector3.DOWN * 0.35 + right * side * 0.30).normalized()
		if not _glb:
			hand.transform = Transform3D(Ep2BowView._frame(-forearm), grip)
			continue
		Ep2ArmoryGunView._regrip(hand, grip, forearm, around, i == 0)
		_grow_skin_arm(hand, i == 0, sh, eye)


## One fist at `grip` (world), closed round `around`, its arm solved back to the shoulder `sh`.
func reach(i: int, grip: Vector3, around: Vector3, sh: Vector3, body_yaw: float, eye: Vector3) -> void:
	var side: float = -1.0 if i == 0 else 1.0
	var right := Vector3(-cos(body_yaw), 0.0, sin(body_yaw))
	var forearm: Vector3 = ((sh - grip).normalized() + Vector3.DOWN * 0.30 + right * side * 0.30).normalized()
	if not _glb:
		_hands[i].transform = Transform3D(Ep2BowView._frame(-forearm), grip)
		return
	Ep2ArmoryGunView._regrip(_hands[i], grip, forearm, around, i == 0)
	_grow_skin_arm(_hands[i], i == 0, sh, eye)


## His bare arm on one glove, this frame: the muscled forearm out of the bracer to the elbow, the upper arm on to `sh` (his shoulder, this
## node's space), the veined side toward `eye`.
func _grow_skin_arm(hand: Node3D, left: bool, sh: Vector3, eye: Vector3) -> void:
	var nm: String = "Push" + ("Left" if left else "Right")
	var axis: Vector3 = Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_FOREARM, left).normalized()
	var cut: Vector3 = Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_CUT, left) - axis * Ep2LilBluntArms.OVERLAP
	var fore: float = PUSH_FOREARM + Ep2LilBluntArms.OVERLAP
	var elbow_world: Vector3 = hand.transform * (cut + axis * fore)
	var arm: MeshInstance3D = Ep2LilBluntArms.bend_arm(hand, left, cut + axis * fore, hand.transform.affine_inverse() * sh, hand.transform.affine_inverse() * eye)
	if _dim > 0.0 and arm.material_override == null: _light_hand(hand)
	# read back by the gates (this node's space): forearm from the glove's own cut to the elbow, upper arm from the elbow to the shoulder
	var wrist: Vector3 = hand.transform * Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_CUT, left)
	var axis_world: Vector3 = (hand.transform.basis * axis).normalized()
	set_meta(nm.to_lower() + "_elbow_deg", rad_to_deg((-axis_world).angle_to((sh - elbow_world).normalized())))
	set_meta(nm.to_lower() + "_upper_len_cam", elbow_world.distance_to(sh))
	set_meta(nm.to_lower() + "_segments", {"forearm": [wrist, elbow_world], "upper": [elbow_world, sh]})


## Read back by the gates: the elbow's inside angle and the upper arm's length (metres) of one side ("left" / "right").
func elbow_deg(side: String) -> float:
	return float(get_meta("push" + side + "_elbow_deg", 180.0))


func upper_len(side: String) -> float:
	return float(get_meta("push" + side + "_upper_len_cam", 0.0))


## The pieces of one arm, for the gates: {"forearm": [from, to], "upper": [from, to]} in this node's space.
func segments(side: String) -> Dictionary:
	var cap: String = "Left" if side == "left" else "Right"
	return get_meta("push" + cap.to_lower() + "_segments", {})
