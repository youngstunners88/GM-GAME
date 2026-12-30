extends Node
## The river battle is won and he rides to the auction before its road room has finished building, on the real session path:
##  - at the AUCTION GROUNDS sign he turns off and rides on; he is never held at the sign;
##  - nobody sends him back, his reins and his view stay his;
##  - the road room takes over where he is, with no jump, and he rides on to the claim office;
##  - no single frame of the hand-over takes a second.
## Run: godot --headless --path . res://tests/ep2_auction_ride_through_test.tscn -> "EP2_AUCTION_RIDE_THROUGH: N checks, 0 FAIL"
const DT := 1.0 / 30.0

var failures: int = 0
var checks: int = 0
var worst_ms: float = 0.0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _frame(s: Ep2SessionRoot) -> void:
	var from: int = Time.get_ticks_usec()
	var a: Node = s.get_active()
	if a != null and s._mode == Ep2SessionRoot.Mode.CHAMBER:
		a.set_physics_process(false)
		a.step(DT)                                     # not s.step(): that one finishes the hidden build at once
	await get_tree().process_frame
	worst_ms = maxf(worst_ms, (Time.get_ticks_usec() - from) / 1000.0)


func _ready() -> void:
	print("EP2_AUCTION_RIDE_THROUGH: the sign, the road, the claim office")
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.configure(Episode2Tracks.LEGS, true)
	s.armory.restore(Ep2ArmoryState.new().snapshot())
	Ep2Playtest.grant(s.armory, Ep2Playtest.AUCTION)
	s._segment = 0
	s._chain_id = "lake_trail"
	s._enter_chamber()
	var trail := s.get_active() as LakeTrailChamber
	trail.set_physics_process(false)
	trail.debug_invulnerable = true
	trail.river_done = true
	trail._place_at_distance(Ep2LakeRoad.FORK_S - 8.0)
	trail._in_departure_area = false
	var built_at_sign: bool = s.is_prebuilt("auction_road")
	var at_sign: float = 0.0
	var lost_reins: int = 0
	var jump: float = 0.0
	var t: float = 0.0
	var before: Vector3 = trail._player_pos
	worst_ms = 0.0
	while t < 60.0 and s.get_active() == trail:
		var out: bool = Ep2AuctionEarly.on_road(trail._player_pos).x > 4.0 or trail.get("_on_branch")
		if out:
			trail._look_yaw = AuctionRoadChamber.ROAD_YAW
		trail.set_move_input(Vector2(0, 1) if out else Vector2(trail.fork_steer(), 0.4))
		await _frame(s)
		t += DT
		if s.get_active() == trail:
			jump = maxf(jump, trail._player_pos.distance_to(before))
			before = trail._player_pos
			if absf(Ep2AuctionEarly.on_road(trail._player_pos).x) < 12.0:
				at_sign += DT
			if not trail.has_player_control():
				lost_reins += 1
	check("the road was still being built when he reached the sign", not built_at_sign)
	check("he is past the sign within 6 s", at_sign < 6.0, "%.1f s at the sign" % at_sign)
	var early: Object = trail.get("early") if is_instance_valid(trail) else null
	check("nobody sends him back, and he keeps the reins", lost_reins == 0 and (early == null or (early.get("said") as Array).is_empty()), "%d frames without them" % lost_reins)
	var road := s.get_active() as AuctionRoadChamber
	check("the auction road takes over", road != null, "after %.1f s, %s down the road" % [t, Ep2AuctionEarly.on_road(before)])
	if road != null:
		var landed: Vector3 = AuctionRoadChamber.to_trail(road.get_player_position())
		check("...where he is, with no jump", landed.distance_to(before) < 1.5 and jump < 0.8, "%.2f m at the change, %.2f m in a frame" % [landed.distance_to(before), jump])
		check("...and he has the reins", road.has_player_control())
		var from_s: float = road.road_s(road.get_player_position())
		var far: float = from_s
		for i in 30 * 30:
			road._look_yaw = AuctionRoadChamber.ROAD_YAW
			road.set_move_input(Vector2(0, 1))
			await _frame(s)
			far = maxf(far, road.road_s(road.get_player_position()))
			if far > AuctionRoadChamber.CLAIM_S - 9.0:
				break
		check("he rides on to the claim office", far > AuctionRoadChamber.CLAIM_S - 10.0, "from %.0f m to %.0f m" % [from_s, far])
	check("no frame of the ride through takes a second", worst_ms < 1000.0, "worst %.0f ms" % worst_ms)
	print("EP2_AUCTION_RIDE_THROUGH: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
