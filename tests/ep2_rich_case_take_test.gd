extends Node
## Rich opens the glass, takes the Sharps out, and locks it back - judged on the DRAWN pose of every real frame, not on the code's own plan:
##   one bend per stage (he used to fold, straighten and fold again), the lid moves only under a hand, the rifle leaves the felt only in his
##   hand, and he stands upright before and after.
##   godot --headless --fixed-fps 30 --path . res://tests/ep2_rich_case_take_test.tscn
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")
const BEND_DEG := 6.0            # a bend counts when his back goes down and comes up again by this much
const LID_HAND_CM := 14.0        # wrist to the lid's pull: the length of a hand
const GRIP_CM := 6.0             # wrist to its place on the rifle while the rifle moves
const UPRIGHT_DEG := 8.0
var _fail := 0


func _check(what: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", what, "" if detail == "" else "  (" + detail + ")"])
	if not ok: _fail += 1


## How many times the back goes down and up again.
static func bends(lean: PackedFloat32Array) -> int:
	var n := 0
	var low: float = lean[0]
	var high: float = lean[0]
	var down := false
	for v in lean:
		if not down:
			low = minf(low, v)
			if v - low > BEND_DEG:
				down = true
				high = v
				n += 1
		else:
			high = maxf(high, v)
			if high - v > BEND_DEG:
				down = false
				low = v
	return n


func _ready() -> void:
	get_viewport().disable_3d = true
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	c._advance_to(GoldTownChamber.Beat.ARMORY)
	var intro: Ep2ArmoryIntro = c.get_intro()
	var rich: Ep2TownFolk = c.get_rich()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(rich.model)
	var tap: Ep2SpatialTap = Ep2SpatialFit.attach_tap(rich.model)
	var cs: Ep2SharpsCase = c.get("_case")
	var S := Ep2ArmoryIntro.Stage
	var pull_rest: Vector3 = cs._xf * Vector3(2.36, 1.105, -5.45)      # on the shut lid; carried by the lid's own transform from there
	var shut: Transform3D = cs.lid.global_transform
	var lean := {S.SHARPS_REACH: PackedFloat32Array(), S.SHARPS_BACK: PackedFloat32Array()}
	var lid_was: float = cs.lid_angle
	var gun_was: Vector3 = cs.rifle.global_position
	var lid_worst := 0.0
	var lid_at := ""
	var gun_worst := 0.0
	var gun_at := ""
	var lid_n := 0
	var gun_n := 0
	for i in 30 * 120:
		await get_tree().process_frame
		if intro.stage == S.SHARPS_TALK and intro.stage_time() > 0.6:
			intro._i = 99
			intro._line_t = 0.0
		if intro.stage >= S.GATLING_WALK: break
		var hands: Array = []
		for h in ["LeftHand", "RightHand"]: hands.append(tap.world(SOLVE._find(sk, h)).origin)
		if lean.has(intro.stage):
			var at: String = "%s %.2f s" % [S.keys()[intro.stage], intro.stage_time()]
			lean[intro.stage].append(rad_to_deg((tap.world(SOLVE._find(sk, "Spine2")).origin - tap.world(SOLVE._find(sk, "Hips")).origin).angle_to(Vector3.UP)))
			if absf(cs.lid_angle - lid_was) > 0.002:
				var pull: Vector3 = cs.lid.global_transform * shut.affine_inverse() * pull_rest
				var d: float = minf(pull.distance_to(hands[0]), pull.distance_to(hands[1])) * 100.0
				lid_n += 1
				if d > lid_worst:
					lid_worst = d
					lid_at = at
			if cs.rifle.visible and cs.rifle.global_position.distance_to(gun_was) > 0.002:
				var g: float = (hands[1] as Vector3).distance_to(cs.rifle.global_transform * POSE.wrist_on_rifle("Right")) * 100.0
				gun_n += 1
				if g > gun_worst:
					gun_worst = g
					gun_at = at
		lid_was = cs.lid_angle
		gun_was = cs.rifle.global_position
	for st in lean:
		var a: PackedFloat32Array = lean[st]
		_check("%s: he bends to the case once" % S.keys()[st], a.size() > 60 and bends(a) == 1, "%d bends in %d frames" % [bends(a), a.size()])
		if a.size() > 0:
			_check("%s: he starts and ends upright" % S.keys()[st], a[0] < UPRIGHT_DEG and a[-1] < UPRIGHT_DEG, "%.1f and %.1f deg" % [a[0], a[-1]])
	_check("the lid only moves under his hand (wrist to pull <= %.0f cm)" % LID_HAND_CM, lid_n > 20 and lid_worst <= LID_HAND_CM, "%d frames, worst %.1f cm at %s" % [lid_n, lid_worst, lid_at])
	_check("the rifle only moves in his right hand (<= %.0f cm)" % GRIP_CM, gun_n > 20 and gun_worst <= GRIP_CM, "%d frames, worst %.1f cm at %s" % [gun_n, gun_worst, gun_at])
	_check("the lid ends shut and the rifle home", absf(cs.lid_angle) < 0.001 and cs.rifle.visible and cs.rifle.global_position.distance_to(cs.rest_point()) < 0.001)
	print("RICH_CASE_TAKE_TEST %s" % ("PASS" if _fail == 0 else "FAIL %d" % _fail))
	get_tree().quit(1 if _fail > 0 else 0)
