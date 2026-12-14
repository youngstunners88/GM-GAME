class_name Ep2PushArms
extends Node3D
## LIL BLUNT'S TWO ARMS ON SOMETHING HE PUSHES (H11, founder 2026-12-12: "I want Lil Blunt's arms to be proper when he ... pushes the
## shipment into the river. The poles on his arms are unacceptable").
##
## The old push hung two gloves in front of a scripted camera, each trailing a straight 2 m sleeve to the bottom of the frame: two poles.
## These arms are solved every frame in the WORLD, from his own shoulders (beside and below his eye, turned with his body) to his two fists
## on the crate's rope, with the same parts as every other first-person arm of his:
##  - HIS glove and bracer (`Ep2LilBluntArms.glove`: the guns' `Ep2Extras.GUN_HAND`, the left one its true mirror image, never re-tinted);
##  - NO SLEEVE (founder lock 2026-12-13, "he never has sleeves", repeated as FIX THE SHIT 4 J16): past the bracer his bare leafy forearm is
##    grown from his own skin tile at the glove's own cut radius (`Ep2LilBluntArms.arm_mesh`), it bends at the elbow and the upper arm
##    ends at his shoulder, behind and below the eye, so the end of an arm is never on screen and nothing reads as a pole.
## World units are metres; the arms node sits at the origin of the room's visuals (the same space as the crate and the player).

## Shoulders from the eye, in his body's frame (x right, y up, z ahead), metres: the same points the bow's arms run to.
const SHOULDER := Vector3(0.21, -0.30, -0.04)
## His bare forearm past the bracer's cut to the elbow, glove metres: the glove's own forearm already runs most of a forearm (fist to cut 0.40),
## and on a rope at chest height a longer one folds the elbow shut (0.26, the lock's ELBOW_AT for a free arm, bent it to 59 degrees).
const PUSH_FOREARM := 0.09
## Glove scale in the world (1.0 = the model's metres, the size it is held at on the lake bank and in the town).
const GLOVE_SCALE := 0.95

var _hands: Array[Node3D] = []
var _glb: bool = false


## Build both arms. Without the streamed glove (an early web frame) two plain short procedural forearms stand in (never a long sleeve).
## FIX THE SHIT 4 J16 (founder 2026-12-14: "he never has sleeves and you still gave him poles when pushing the shipment"): the gloves are HIS
## (Ep2LilBluntArms.glove, the guns' glove, never re-tinted) and past the bracer his bare leafy forearm is grown from his own skin
## (Ep2LilBluntArms, the 2026-12-13 lock), bent at the elbow, the upper arm ending at his shoulder behind and below the eye.
func build() -> void:
	name = "LilBluntLoadingHands"
	_glb = Ep2Extras.has(Ep2Extras.GUN_HAND)
	if _glb:
		for left in [true, false]:
			var hand: Node3D = Ep2LilBluntArms.glove(left)
			hand.scale = Vector3.ONE * GLOVE_SCALE                      # keeps glove()'s names GunHandLeft / GunHand (the gates find his gloves by them)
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
		_grow_skin_arm(hand, i == 0, sh)


## His bare arm on one glove, this frame: the forearm on from the glove's cut (Ep2LilBluntArms.ELBOW_AT, a hand and a half), the elbow, the
## upper arm to `sh` (his shoulder, this node's space). The mesh is rebuilt only when the elbow turns by more than a degree or the upper arm
## changes length by more than a centimetre (a push is a few seconds of small changes).
func _grow_skin_arm(hand: Node3D, left: bool, sh: Vector3) -> void:
	var nm: String = "Push" + ("Left" if left else "Right")
	var axis: Vector3 = Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_FOREARM, left).normalized()
	var cut: Vector3 = Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_CUT, left) - axis * Ep2LilBluntArms.OVERLAP
	var fore: float = PUSH_FOREARM + Ep2LilBluntArms.OVERLAP
	var elbow_world: Vector3 = hand.transform * (cut + axis * fore)
	var to_sh_local: Vector3 = hand.transform.basis.inverse() * (sh - elbow_world)       # glove metres
	var dir: Vector3 = to_sh_local.normalized()
	var ulen: float = to_sh_local.length()
	var arm: MeshInstance3D = hand.get_node_or_null("ForearmSkin") as MeshInstance3D
	var last_dir: Vector3 = arm.get_meta("dir", Vector3.ZERO) if arm != null else Vector3.ZERO
	var last_len: float = float(arm.get_meta("ulen", -1.0)) if arm != null else -1.0
	if arm == null or last_dir.angle_to(dir) > deg_to_rad(1.0) or absf(last_len - ulen) > 0.01:
		var bend := {"at": fore, "to": dir, "r": Ep2LilBluntArms.ELBOW_TURN_R, "min_deg": 0.0}
		var mesh: ArrayMesh = Ep2LilBluntArms.arm_mesh(cut, axis, Ep2ArmoryGunView.HAND_CUT_R, fore, ulen, bend)
		if arm == null:
			arm = MeshInstance3D.new()
			arm.name = "ForearmSkin"
			arm.set_meta("his_own", true)
			hand.add_child(arm)
		arm.mesh = mesh
		arm.set_meta("dir", dir)
		arm.set_meta("ulen", ulen)
		var e: Dictionary = Ep2BowView._elbow(cut, axis, bend)
		arm.set_meta("arm_cut", {"at": cut, "axis": axis, "elbow": fore, "to": e.get("to", dir), "bend": bend,
			"r": Ep2ArmoryGunView.HAND_CUT_R, "r_max": Ep2ArmoryGunView.HAND_CUT_R * 1.01, "len": fore + float(e.get("arc", 0.0)) + ulen})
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
