extends Node
## The auction grounds: a horizon when the road is entered on its own, a horse that goes round the lamp posts, a cook fire that is
## plainly one, and the doorman with his rifle.
## Run: godot --headless --path . res://tests/ep2_horizon_post_smoke_doorman_test.tscn -> "EP2_GROUNDS_FOUR: N checks, 0 FAIL"
const DT := 1.0 / 30.0
const POST_CLEAR := 0.6          # half a horse's width and the post
const RIDDEN_CLEAR := 1.2

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _done() -> void:
	print("EP2_GROUNDS_FOUR: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _frames(s: Ep2SessionRoot, n: int) -> void:
	for i in n:
		var a: Node = s.get_active()
		a.set_physics_process(false)
		s.step(DT)
		s.world_routes.tick(s, DT)
		await get_tree().process_frame


func _ready() -> void:
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	s.armory.restore(Ep2ArmoryState.new().snapshot())
	Ep2Playtest.grant(s.armory)
	s._segment = 0
	s._chain_id = "auction_road"
	s._enter_chamber()
	await _frames(s, 90)
	var road := s.get_active() as AuctionRoadChamber
	check("the road is entered on its own, as Continue does", road != null)
	if road == null:
		_done()
		return
	var house: Ep2AuctionHouse = road._house
	while not house.built:
		house.build_next()
		await get_tree().process_frame

	var mesas: Array = road.find_children("Mesas", "MultiMeshInstance3D", true, false)
	var drawn: Array = mesas.filter(func(m): return (m as Node3D).is_visible_in_tree() and (m as MultiMeshInstance3D).multimesh.instance_count > 0)
	check("mesas stand on its horizon", not drawn.is_empty(), "%d of %d drawn" % [drawn.size(), mesas.size()])

	var rail: Vector3 = Ep2AuctionHouse.HITCH
	var by_rail: Array = Ep2AuctionHouse.LAMP_POSTS.filter(func(p): return Vector2(p.x - rail.x, p.z - rail.z).length() < 4.0)
	check("no lamp post stands by the hitching rail", by_rail.is_empty(), str(by_rail))

	var worst := INF
	var goal := Vector2(rail.x + 1.3, rail.z)
	for start_d: float in [-20.0, -9.0, -3.0, 0.0, 3.0, 8.0, 14.0, 22.0]:
		var at: Vector3 = house.collide(Vector3(start_d, 0, AuctionRoadChamber.DISMOUNT_S - AuctionRoadChamber.PORCH_S), true)
		var way: Array[Vector3] = road.hitch_way(road.from_house(at))
		var from := Vector2(at.x, at.z)
		for corner in way:
			var l: Vector3 = road.to_house(corner)
			var to := Vector2(l.x, l.z)
			for k in 41:
				var p: Vector2 = from.lerp(to, k / 40.0)
				for post: Vector3 in Ep2AuctionHouse.LAMP_POSTS:
					worst = minf(worst, p.distance_to(Vector2(post.x, post.z)))
			from = to
		if from.distance_to(goal) > 0.05:
			worst = -1.0
	check("the horse's walk to the rail clears every lamp post, from anywhere across the road", worst >= POST_CLEAR, "nearest %.2f m" % worst)

	var spots: Array[Vector3] = road.post_spots()
	var closest := INF
	for post in spots:
		for off: float in [-0.4, 0.0, 0.4]:
			var want: Vector3 = post + road._right * off
			road._player_pos = want - road._forward * 2.0
			var got: Vector3 = road._collide(want)
			closest = minf(closest, Vector2(got.x - post.x, got.z - post.z).length())
	check("a ridden horse is held clear of every lamp post", spots.size() > 6 and closest >= RIDDEN_CLEAR, "%d posts, nearest %.2f m" % [spots.size(), closest])

	road._player_pos = road.at(AuctionRoadChamber.DISMOUNT_S + 0.05, 8.0)
	road.set("debug_invulnerable", true)
	road.set("_claim_done", true)
	await _frames(s, 500)
	var end: Vector3 = road.to_house(road._horse.position)
	check("...and the horse arrives at its place", Vector2(end.x, end.z).distance_to(goal) < 0.3, str(end))

	var far: Node = road.find_child("FarMarkers", true, false)
	var bbq: Node = far.find_child("Barbecue", true, false) if far != null else null
	check("the smoke beside the hall rises from a hog on a spit", bbq != null and bbq.find_child("Spit", true, false) != null
		and (bbq.find_child("Spit", true, false) as Node).get_child_count() > 12)
	var words: Array = bbq.find_children("*", "Label3D", true, false).map(func(n): return (n as Label3D).text) if bbq != null else []
	check("...with a sign that says so", words.has("HOG ROAST"), str(words))
	check("...and the other smoke from a kettle over a fire", far != null and far.find_child("KettleFire", true, false) != null)

	var man: Ep2TownFolk = house._doorman
	check("the doorman is the founder's man in the black frock coat", man != null and man.model != null
		and man.model.scene_file_path == Ep2Extras.AUCTION_FROCK)
	var others: Array = house._folk.filter(func(f): return f != man and f != null and f.model != null and f.model.scene_file_path == Ep2Extras.AUCTION_FROCK)
	check("...and there is only one of him", others.is_empty())
	var carry: Ep2RifleCarry = house.door_rifle
	check("...holding a Winchester", carry != null and carry.rifle != null and carry.rifle.get_child_count() > 0)
	var off := {"Right": INF, "Left": INF}
	var level := INF
	if carry != null:
		road._player_pos = road.from_house(Vector3(2.6, 0, -1.5))
		var sk: Skeleton3D = carry.hands[0].get_skeleton()
		# the posed wrists are only readable while the modifiers are running
		carry.hands.back().modification_processed.connect(func() -> void:
			var gun: Transform3D = carry.rifle.global_transform
			for side: String in ["Right", "Left"]:
				var wrist: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(side + "Hand")).origin
				off[side] = wrist.distance_to(gun * (Vector3.ZERO if side == "Right" else Ep2RifleCarry.FORE_LOCAL)))
		await _frames(s, 30)
		level = absf(carry.rifle.global_basis.z.normalized().y)
	check("...in both hands", off["Right"] < 0.16 and off["Left"] < 0.16, str(off))
	check("...level across his middle", level < 0.3, str(level))
	_done()
