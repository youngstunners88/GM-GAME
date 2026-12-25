extends Node
## The saloon barman's hands are hands: five separate digits each, the right size, laid flat on the bar when he leans, closed round the
## bottle when he pours, joined to his forearms in every pose.
## Prints EP2_BARMAN_HANDS: N checks, M FAIL.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const DIGITS := ["Thumb", "Index", "Middle", "Ring", "Pinky"]
var _checks := 0
var _fails := 0
var c: GoldTownChamber = null
var man: Ep2TownFolk = null
var sk: Skeleton3D = null


func check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _step(seconds: float) -> void:
	for i in roundi(seconds * 60.0):
		c.step(1.0 / 60.0)
	await get_tree().process_frame


## The drawn skin of one bone (world).
func _skin(bone: String) -> PackedVector3Array:
	return Ep2SpatialFit.skinned_bone_points(man, bone, 0.5, 1)


func _ready() -> void:
	GameManager.personal_armory = {}
	c = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	c.skip_armory_intro()
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(1.2, 0.0, -7.4))
	c._beat = GoldTownChamber.Beat.STABLES
	man = c._bartender
	sk = Ep2SpatialFit.skeleton_of(man)
	var boned := true
	var skinned := true
	for side in ["Left", "Right"]:
		for d in DIGITS:
			for j in ["1", "2", "3"]:
				boned = boned and sk.find_bone(side + "Hand" + d + j) >= 0
			skinned = skinned and boned and _skin(side + "Hand" + d + "3").size() >= 8
	check("both his hands have a thumb and four fingers, each on its own bones", boned)
	if not boned:
		_end()
		return
	check("...and each digit has skin of its own to its tip", skinned)
	# --- leaning: flat on the bar, nothing through it, the fingers apart
	var top: float = Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(0.0, GoldTownChamber.BAR_TOP_Y, 0.0)).y
	await _step(0.3)
	var guard := 0.0
	while man.current_clip() != "lean" and guard < 20.0:
		await _step(0.25)
		guard += 0.25
	await _step(0.8)
	for side in ["Left", "Right"]:
		var low := INF
		var high := -INF
		var tips: Array = []
		for d in DIGITS:
			var pts: PackedVector3Array = _skin(side + "Hand" + d + "3")
			tips.append(Ep2SpatialFit.centroid(pts))
			for p in pts:
				low = minf(low, p.y - top)
				high = maxf(high, p.y - top)
		check("leaning, his %s fingers lie on the bar, not through it" % side.to_lower(), low > -0.012 and high < 0.075, "%.1f..%.1f cm over it" % [low * 100.0, high * 100.0])
		var apart := INF
		for i in range(1, 4):
			apart = minf(apart, (tips[i] as Vector3).distance_to(tips[i + 1]))
		check("...each fingertip beside the next, not fused", apart > 0.014, "%.1f cm between middles" % (apart * 100.0))
		var wrist: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(side + "Hand")).origin
		var length: float = wrist.distance_to(tips[2])
		check("...a man's hand in size", length > 0.17 and length < 0.23, "%.1f cm wrist to middle fingertip" % (length * 100.0))
	# --- the pour: his fingers go round the bottle
	c._glass.visible = false
	c._serve(c._glass, Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(-0.6, 1.2, -8.7)))
	var joined := 0.0
	var held := INF
	for i in 34:
		await _step(0.1)
		joined = maxf(joined, _wrist_gap())
		if c._barman._phase == "pour" and c._barman._t > 1.55 and c._barman._t < 2.05:
			var b: Transform3D = c._barman.bottle.global_transform
			var worst := 0.0
			for d in ["Index", "Middle", "Ring"]:
				var l: Vector3 = b.affine_inverse() * Ep2SpatialFit.centroid(_skin("RightHand" + d + "3"))
				worst = maxf(worst, Vector2(l.x, l.z).length() * b.basis.get_scale().x)
			held = minf(held, worst)
	check("pouring, his fingers are closed round the bottle", held < Ep2BarmanArms.BOTTLE_R + 0.035, "furthest fingertip %.1f cm from its middle" % (held * 100.0))
	check("his hands stay joined to his forearms while he works", joined < 0.075, "%.1f cm between the two sides of a wrist" % (joined * 100.0))
	_end()


## How far the middle of the hand's skin beside the wrist strays from the middle of the forearm's.
func _wrist_gap() -> float:
	var worst := 0.0
	for side in ["Left", "Right"]:
		var w: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(side + "Hand")).origin
		var mids: Array = []
		for bone in ["Hand", "ForeArm"]:
			var near := PackedVector3Array()
			for p in _skin(side + bone):
				if p.distance_to(w) < 0.07: near.append(p)
			if near.size() < 4: return 9.0
			mids.append(Ep2SpatialFit.centroid(near))
		worst = maxf(worst, (mids[0] as Vector3).distance_to(mids[1]))
	return worst


func _end() -> void:
	print("EP2_BARMAN_HANDS: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
