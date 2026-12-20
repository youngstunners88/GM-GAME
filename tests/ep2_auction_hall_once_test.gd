extends Node
## J15 (FIX THE SHIT 4, founder 2026-12-14, image j15_auction_duplicated.png - the gold-suited auctioneer drawn twice, overlapping):
## "Why is everyone duplicated here!!!! I also ready addressed this whyy must i fucking repeat myself!!!"
## Cause: on the trail the auction road is built ahead and COPIED into the trail (LakeTrailChamber.preview_road: the hall, the auctioneer,
## Jack Hammer, every bidder, frozen). At the fork the road room borrows the trail's visuals so the trail stays behind him
## (AuctionRoadChamber.adopt_trail) - and the frozen copy came with them, standing on the real hall. Every person was drawn twice.
## This gate rides it through the real session: loaded at the lake after day-88, mount, out onto the trail, the road prebuilt and copied
## ahead as the session does every frame, off at the fork into the road room - and counts, in the live room, every visible person in
## an auction hall: each must be drawn exactly once. Then back to the trail and onto the road again (the revisit), and counts again.
## Run: godot --headless --path . res://tests/ep2_auction_hall_once_test.tscn  -> "EP2_AUCTION_HALL_ONCE: N checks, 0 FAIL"
const DT := 1.0 / 30.0
const STEER := 0.09
const LIMIT := 60.0
const TRAIL_MOUTH := Vector3(-8.0, 0.0, -24.0)
const WATER_SIDE := Vector3(-4.5, 0.0, 5.0)

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 AUCTION HALL: EVERYONE ONCE (J15)")
	await _run()
	print("EP2_AUCTION_HALL_ONCE: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _session() -> Ep2SessionRoot:
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	return s


## One frame of the real game, the session's own per-frame work included: the room's step, the world routes, the next room's budgeted
## build and the copy of its scenery into the current room (Ep2SessionRoot._process).
func _frame(s: Ep2SessionRoot) -> void:
	var a: Node = s.get_active()
	if a != null:
		a.set_physics_process(false)
	s.step(DT)
	s.world_routes.tick(s, DT)
	s._drive_prebuild(Ep2SessionRoot.PREBUILD_MS)
	s.drive_previews()
	a = s.get_active()
	if a != null:
		a.set_physics_process(false)
	await get_tree().process_frame


## People drawn in auction halls in the live room: [visible skinned figures under any "AuctionHouse" node, those under the real one].
func _people_in_halls(room: Node, real: Node) -> Array:
	var all: int = 0
	var own: int = 0
	for house in room.find_children("AuctionHouse", "", true, false):
		for sk in house.find_children("*", "Skeleton3D", true, false):
			if not (sk as Node3D).is_visible_in_tree():
				continue
			all += 1
			if house == real:
				own += 1
	return [all, own]


func _named(room: Node, who: String) -> int:
	var n: int = 0
	for f in room.find_children(who, "", true, false):
		if (f as Node3D).is_visible_in_tree() and not f.find_children("*", "Skeleton3D", true, false).is_empty():
			n += 1
	return n


func _hall_once(s: Ep2SessionRoot, label: String) -> void:
	var road: AuctionRoadChamber = s.get_active() as AuctionRoadChamber
	var real: Node = road._house
	for i in 20:
		await _frame(s)
	var counts: Array = _people_in_halls(road, real)
	check("%s: the hall's people are built (%d)" % [label, counts[1]], counts[1] >= 3)
	check("%s: every person in the hall is drawn once - %d figures in view, %d of them the real hall's" % [label, counts[0], counts[1]],
		counts[0] == counts[1])
	check("%s: one auctioneer (%d)" % [label, _named(road, "Renegade")], _named(road, "Renegade") == 1)
	check("%s: Jack Hammer at most once (%d)" % [label, _named(road, "JackHammer")], _named(road, "JackHammer") <= 1)


func _to_fork(s: Ep2SessionRoot, trail: LakeTrailChamber, label: String) -> AuctionRoadChamber:
	trail._in_departure_area = false
	trail._place_at_distance(Ep2LakeRoad.FORK_S + 8.0)
	var t: float = 0.0
	while t < LIMIT and s.get_active() == trail:
		trail._look_yaw = wrapf(trail._travel_yaw + PI, -PI, PI)
		trail.set_move_input(Vector2(trail.fork_steer(), 1.0 if trail._route_s > Ep2LakeRoad.FORK_S + 1.5 else 0.0))
		await _frame(s)
		t += DT
	var road: AuctionRoadChamber = s.get_active() as AuctionRoadChamber
	check("%s: off the trail fork onto the auction road (%.1f s)" % [label, t], road != null)
	return road


func _run() -> void:
	var s := _session()
	s.start_playtest(Ep2Playtest.AUCTION)
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	for i in 30:
		await _frame(s)
	lake._player_pos = lake._collide(WATER_SIDE)
	var h: Node3D = lake.get_horse_node()
	lake._player_pos = lake._collide(Vector3(h.position.x - 1.4, 0.0, h.position.z - 2.0))
	await _frame(s)
	lake.start_rig()
	var t: float = 0.0
	while t < 20.0 and (lake._mount_t >= 0.0 or not lake.is_riding_horse()):
		await _frame(s)
		t += DT
	# out of the trail mouth onto the trail
	t = 0.0
	while t < LIMIT and s.get_active() == lake:
		var p: Vector3 = lake.get_player_position()
		var want: float = atan2(TRAIL_MOUTH.x - p.x, TRAIL_MOUTH.z - p.z)
		lake._look_yaw += clampf(wrapf(want - lake._look_yaw, -PI, PI), -STEER, STEER)
		lake.set_move_input(Vector2(0, 1))
		await _frame(s)
		t += DT
	var trail: LakeTrailChamber = s.get_active() as LakeTrailChamber
	check("out of the lake onto the trail", trail != null)
	if trail == null:
		return
	# the road is built ahead and copied into the trail, as the session does while he rides to the fork. In the full run the lake's ROAD
	# beat asks for it (LogansLakeChamber._advance_to); the playtest load starts the lake in ROAD, so it is asked for here the same way.
	if not s.is_prebuilt("auction_road") and s._pb_node == null:
		s._on_prebuild_requested("auction_road")
	t = 0.0
	while t < 40.0 and not (s.is_prebuilt("auction_road") and trail._road_ahead != null and trail._road_ahead.find_child("AuctionHouse", true, false) != null):
		trail.set_move_input(Vector2.ZERO)
		await _frame(s)
		t += DT
	for i in 30:
		await _frame(s)
	var copied: bool = trail._road_ahead != null and trail._road_ahead.find_child("AuctionHouse", true, false) != null
	check("the trail shows the road ahead - a copy of the hall stands in the trail before the fork (%.1f s)" % t, copied)
	var road: AuctionRoadChamber = await _to_fork(s, trail, "first time")
	if road == null:
		return
	await _hall_once(s, "first time at the hall")
	# back to the trail and onto the road again
	t = 0.0
	var goal: Vector3 = road.at(AuctionRoadChamber.TRAIL_BACK_S - 8.0)
	while t < LIMIT and s.get_active() == road:
		var p: Vector3 = road.get_player_position()
		var want: float = atan2(goal.x - p.x, goal.z - p.z)
		road._look_yaw += clampf(wrapf(want - road._look_yaw, -PI, PI), -STEER, STEER)
		road.set_move_input(Vector2(0, 1))
		await _frame(s)
		t += DT
	check("back up the road onto the same trail", s.get_active() == trail)
	if s.get_active() != trail:
		return
	s._on_prebuild_requested("auction_road")
	check("a parked road does not start a second hall build", s._pb_node == null)
	var again: AuctionRoadChamber = await _to_fork(s, trail, "revisit")
	if again != null:
		await _hall_once(s, "revisit at the hall")
	s.queue_free()
