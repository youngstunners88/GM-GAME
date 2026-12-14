class_name Ep2PushArms
extends Node3D
## LIL BLUNT'S TWO ARMS ON SOMETHING HE PUSHES (H11, founder 2026-12-12: "I want Lil Blunt's arms to be proper when he ... pushes the
## shipment into the river. The poles on his arms are unacceptable").
##
## The old push hung two gloves in front of a scripted camera, each trailing a straight 2 m sleeve to the bottom of the frame: two poles.
## These arms are solved every frame in the WORLD, from his own shoulders (beside and below his eye, turned with his body) to his two fists
## on the crate's rope, with the same parts as every other first-person arm of his:
##  - the glove, bracer and forearm of the Golden Remington's hand (`Ep2Extras.GUN_HAND`, the left one its true mirror image);
##  - a short leafy sleeve on from the bracer's cut, an elbow, and an upper arm running back to the shoulder
##    (`Ep2BowView._build_arm` / `_solve_arm`, the bow's H11 arms), so the arms bend at the elbow and leave the frame toward their own side.
## World units are metres; the arms node sits at the origin of the room's visuals (the same space as the crate and the player).

## Shoulders from the eye, in his body's frame (x right, y up, z ahead), metres: the same points the bow's arms run to.
const SHOULDER := Vector3(0.21, -0.30, -0.04)
## The sleeve between the glove's bracer cut and the elbow (the Remington glove's forearm already runs most of the way there).
const FOREARM_LEN := 0.09
## How far each forearm turns from the glove's own line toward its shoulder (the elbow takes the rest of the bend).
const FOREARM_TURN := 0.35
## Glove scale in the world (1.0 = the model's metres, the size it is held at on the lake bank and in the town).
const GLOVE_SCALE := 0.95

var _hands: Array[Node3D] = []
var _glb: bool = false


## Build both arms. Without the streamed glove (an early web frame) two plain short procedural forearms stand in (never a long sleeve).
func build() -> void:
	name = "LilBluntLoadingHands"
	_glb = Ep2Extras.has(Ep2Extras.GUN_HAND)
	if _glb:
		var packed := load(Ep2Extras.GUN_HAND) as PackedScene
		for left in [true, false]:
			var hand: Node3D = Ep2ArmoryGunView.left_hand(packed) if left else packed.instantiate() as Node3D
			hand.name = "PushHandLeft" if left else "PushHandRight"
			hand.scale = Vector3.ONE * GLOVE_SCALE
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
		var cut := {"at": Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_CUT, i == 0),
			"axis": Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_FOREARM, i == 0).normalized(),
			"r": Ep2ArmoryGunView.HAND_CUT_R}
		Ep2BowView._solve_arm(self, "Push" + ("Left" if i == 0 else "Right"), hand.transform, cut, sh, FOREARM_LEN, 1.0, true, FOREARM_TURN)


## Read back by the gates: the elbow's inside angle and the upper arm's length (metres) of one side ("left" / "right").
func elbow_deg(side: String) -> float:
	return float(get_meta("push" + side + "_elbow_deg", 180.0))


func upper_len(side: String) -> float:
	return float(get_meta("push" + side + "_upper_len_cam", 0.0))


## The pieces of one arm, for the gates: {"forearm": [from, to], "upper": [from, to]} in this node's space.
func segments(side: String) -> Dictionary:
	var cap: String = "Left" if side == "left" else "Right"
	var fore: Node3D = get_node_or_null("Push" + cap + "Forearm")
	var upper: Node3D = get_node_or_null("Push" + cap + "UpperArm")
	if fore == null or upper == null:
		return {}
	return {"forearm": [fore.get_meta("from"), fore.get_meta("to")], "upper": [upper.get_meta("from"), upper.get_meta("to")]}
