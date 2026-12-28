extends Node
## Headless gate for the locked town -> lake trail -> Logan's Lake order, mounted movement, bandit telegraphs,
## damage, UNHORSE, checkpoint retry, and the prebuilt one-frame lake hand-off.
## Run: godot --headless res://tests/ep2_lake_trail_test.tscn

const TRAIL := preload("res://src/episode2/chamber/lake_trail.tscn")
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")

var _failures: int = 0
var _prebuild: Array = []
var _lake_ready: bool = true


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  [PASS] %s" % label)
	else:
		_failures += 1
		print("  [FAIL] %s %s" % [label, detail])


func _step(c: LakeTrailChamber, seconds: float) -> void:
	for i in int(seconds * 60.0):
		c.step(1.0 / 60.0)


func _make_trail() -> LakeTrailChamber:
	_prebuild = []
	var c: LakeTrailChamber = TRAIL.instantiate() as LakeTrailChamber
	add_child(c)
	c.set_physics_process(false)
	c.prebuild_requested.connect(func(id: String) -> void: _prebuild.append(id))
	c.setup(0, [], 0)
	return c


func _aim_at(c: LakeTrailChamber, point: Vector3) -> void:
	var eye: Vector3 = c.get_camera().global_position
	var d: Vector3 = point - eye
	c._look_yaw = atan2(d.x, d.z)
	c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	c._update_camera(0.0)


func _test_town_hook() -> void:
	print("-- TOWN HOOK")
	var town: GoldTownChamber = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	var requests: Array = []
	var results: Array = []
	town.prebuild_requested.connect(func(id: String) -> void: requests.append(id))
	town.chamber_cleared.connect(func(result: Dictionary) -> void: results.append(result))
	town.setup(0, [], 0)
	town._horse_bought = true                      # Dude sold him the horse (the town's Beat.STABLES)
	town._advance_to(town.Beat.GEARED)
	_check("GEARED prebuilds the lake trail, not the lake itself", requests.count("lake_trail") == 1 and not requests.has("logans_lake"), str(requests))
	town._advance_to(town.Beat.DONE)
	_check("DONE hands over to the trail with Dude's horse", results.size() == 1 and str(results[0].get("next_chamber", "")) == "lake_trail"
		and bool(results[0].get("horse", false)), str(results))
	_check("DONE keeps the existing story fields", results.size() == 1 and results[0].has("got_map") and results[0].has("draw_losses")
		and results[0].has("armory_visited") and results[0].has("sniper") and results[0].has("river_gear") and results[0].has("investigation"), str(results))
	_check("the session registers the new room", Ep2SessionRoot.CHAMBER_SCENES.has("lake_trail"))
	town.free()


func _test_riding() -> void:
	print("-- RIDING")
	var c: LakeTrailChamber = _make_trail()
	_check("the trail is 450-600 m and starts mounted with the horse beneath the camera",
		c.get_route_length() >= 450.0 and c.get_route_length() <= 600.0 and c.is_mounted()
		and Vector2(c.get_horse_node().position.x - c.get_player_position().x, c.get_horse_node().position.z - c.get_player_position().z).length() < 0.05
		and c.get_camera().position.y - c.get_horse_node().position.y > 1.5, "%.1f m" % c.get_route_length())
	c._place_at_distance(75.0)
	c._look_yaw = c._travel_yaw
	var start: float = c.get_route_distance()
	c.set_move_input(Vector2(0.0, 1.0))
	_step(c, 2.0)
	var measured: float = (c.get_route_distance() - start) / 2.0
	_check("W pushes the horse toward 7 m/s and travel stays inside 4-7 m/s", measured >= 4.0 and measured <= 7.0 and c.get_route_speed() > 6.9,
		"average %.2f, now %.2f" % [measured, c.get_route_speed()])
	c.set_move_input(Vector2(0.0, -1.0))
	_step(c, 2.0)
	_check("S reverses the horse toward town", c.get_route_speed() < -4.0 and c.is_riding(), "%.2f" % c.get_route_speed())
	c.set_move_input(Vector2(1.0, 1.0))
	_step(c, 1.2)
	_check("D steers to the right lane edge but never beyond it", absf(c.get_lane_offset() - 2.2) < 0.02, "%.2f" % c.get_lane_offset())
	c.set_move_input(Vector2(-1.0, 1.0))
	_step(c, 2.0)
	_check("A steers back to the opposite edge, still lane-bound", absf(c.get_lane_offset() + 2.2) < 0.02 and absf(c.get_lane_offset()) <= 2.2,
		"%.2f" % c.get_lane_offset())
	c.set_move_input(Vector2.ZERO)
	c._look_yaw = c._travel_yaw + PI
	c.look(Vector2(0.01, 0.0))
	_check("mouse can aim directly behind through 360 degrees", absf(angle_difference(c._travel_yaw, c.get_look_yaw())) > 3.1)
	_check("the armory remains usable from the saddle", c.get_viewmodel() != null and c.shoot())
	_check("the horse moves in the gait of its real speed", c.get_horse_clip() == preload("res://src/episode2/actors/ep2_horse_gait.gd").clip_for(absf(c._speed), "gait/" + c.get_horse_clip()).trim_prefix("gait/"), "%s at %.1f m/s" % [c.get_horse_clip(), c._speed])
	c.free()


func _test_ambush_shoulders() -> void:
	var c: LakeTrailChamber = _make_trail()
	c.debug_invulnerable = true
	c._place_at_distance(140.0)
	c._look_yaw = c._travel_yaw
	c.set_move_input(Vector2(-1.0, 0.0))
	_step(c, 4.0)
	_check("horse reaches the rock shoulder without passing through the rock",
		c.get_lane_offset() < -4.0 and c.get_lane_offset() > -7.0,
		"lane %.2f" % c.get_lane_offset())
	c._lane = 0.0
	c._place_at_distance(133.0)
	c._look_yaw = c._travel_yaw
	_step(c, 4.0)
	_check("horse can steer around the end of the rocks onto open ground",
		c.get_lane_offset() < -10.0, "lane %.2f" % c.get_lane_offset())
	c._lane = 0.0
	c._place_at_distance(137.0)
	c._look_yaw = c._travel_yaw + deg_to_rad(95.0)
	c._ride_dir = 1.0
	c.set_move_input(Vector2(1.0, 0.0))
	_step(c, 0.4)
	_check("a sideways look does not flip the reins", c.get_lane_offset() > 1.0, "%.2f" % c.get_lane_offset())
	c.auction_fork_open = false
	c._place_at_distance(Ep2LakeRoad.FORK_S)
	var early: Ep2AuctionEarly = c.early                # with the claim men on the road he may turn off early (ep2_one_world_ride_test)
	c.early = null
	var closed: Array = c._lane_bounds()
	c.early = early
	c.auction_fork_open = true
	c._place_at_distance(Ep2LakeRoad.FORK_S - 15.0)
	var normal: Array = c._lane_bounds()
	c._place_at_distance(Ep2LakeRoad.FORK_S)
	var fork: Array = c._lane_bounds()
	var basic: Array = [-LakeTrailChamber.LANE_LIMIT, LakeTrailChamber.LANE_LIMIT]
	_check("the shoulder tapers before the junction and the auction road widens only after it opens",
		closed == basic and normal == basic and
		maxf(absf(float(fork[0])), absf(float(fork[1]))) == LakeTrailChamber.FORK_LANE)
	c.free()


func _test_approaching_bandit_cue() -> void:
	var c: LakeTrailChamber = _make_trail()
	c.debug_invulnerable = true
	var index := 1
	var b: Dictionary = c._bandits[index]
	for i in c._bandits.size():
		if i != index and not bool(c._bandits[i]["rider"]):
			c._bandits[i]["state"] = "outrun"
	c._place_at_distance(float(b["s"]) - 27.0)
	c._look_yaw = c._travel_yaw
	c.set_move_input(Vector2.ZERO)
	var cue := false
	var shot_during_approach := false
	var shot_at := Vector3.ZERO
	var moved_after := false
	for f in 60 * 9:
		c.step(1.0 / 60.0)
		if str(b["state"]) == "telegraph" and bool(b.get("resume_approach", false)):
			cue = cue or (b["glint"] as MeshInstance3D).visible
		if int(b["shots"]) > 0 and not shot_during_approach and str(b["state"]) == "rush":
			shot_during_approach = true
			shot_at = c._bandit_world_position(b)
		if shot_during_approach and c._bandit_world_position(b).distance_to(shot_at) > 0.35:
			moved_after = true
			break
	_check("the approaching NPC gives a visible cue before its first shot", cue)
	_check("the first shot happens during the approach, and the NPC then resumes walking", shot_during_approach and moved_after)
	c.free()


func _test_bandits_and_damage() -> void:
	print("-- BANDIT TELLS, SHOOTING AND HEARTS")
	var c: LakeTrailChamber = _make_trail()
	c.debug_invulnerable = true
	c._place_at_distance(122.0)
	c.set_aim(true)
	var btc_before: float = GameManager.purse_btc_balance()
	var hammer_reacted: bool = false
	var kill_lines: Array[String] = []
	c.line_spoken.connect(func(id: String) -> void:
		if id.begins_with("ep2_vo_man_down_"):
			kill_lines.append(id))
	var reward_flew_to_tabs: bool = false
	var previous_shots: Array = []
	previous_shots.resize(c.get_bandit_count())
	previous_shots.fill(0)
	var tell_seen: bool = false
	var shot_seen: bool = false
	var visual_ok: bool = true
	var timing_ok: bool = true
	var dropped: bool = false
	var shot_a_telegraph: bool = false
	for frame in 60 * 14:
		c.step(1.0 / 60.0)
		for i in c.get_bandit_count():
			if c.is_bandit_telegraphing(i):
				tell_seen = true
				if c.get_bandit_state(i) != "telegraph" or not (c._bandits[i]["glint"] as MeshInstance3D).visible \
						or (c._bandits[i]["folk"] as Ep2TownFolk).pose_name != "draw":
					visual_ok = false
				if not dropped:
					_aim_at(c, c.get_bandit_aim_position(i))
					if c.shoot():
						shot_a_telegraph = true
						dropped = c.get_bandit_state(i) == "dead" and c.get_bandits_down() == 1
						if dropped:
							hammer_reacted = kill_lines.size() == 1 and VoiceBank.CATEGORIES["man_down"]["ids"].has(kill_lines[0])   # F14: voiced, varied
							c._drop_bandit(i, true)
							var flight: Ep2BtcFlight = c._hud._btc_flight
							reward_flew_to_tabs = flight.destination == c._hud._hold_button and flight._flights.size() == 1 \
								and str(flight._flights[0]["amount"]) == "+0.25 BTC"
							flight._process(Ep2BtcFlight.FLY_TIME + Ep2BtcFlight.SETTLE_TIME)
							reward_flew_to_tabs = reward_flew_to_tabs and flight._flights.is_empty()
			var shots: int = c.get_bandit_shots(i)
			if shots > int(previous_shots[i]):
				shot_seen = true
				if c.get_bandit_last_tell(i) < 0.6:
					timing_ok = false
				previous_shots[i] = shots
	_check("bandits rise, Draw and show a visible gun glint before firing", tell_seen and visual_ok)
	_check("every recorded shot has at least 0.6 s of visible tell (authored tells are 0.85-1.2 s)", shot_seen and timing_ok)
	_check("shooting a telegraphing bandit drops him with fall_dead", shot_a_telegraph and dropped and c.get_bandits_down() == 1)
	_check("a confirmed Hammer kill pays a quarter BTC once and Lil Blunt reacts",
		GameManager.purse_btc_balance() == btc_before + 0.25 and hammer_reacted)
	_check("one quarter-BTC flight heads to Tabs and expires", reward_flew_to_tabs)
	_check("a full-health room never heals above three hearts", c.get_health() == 3 and not c._heal_full() and c.get_health() == 3)
	c.debug_invulnerable = false
	c._invuln = 0.0
	c._hurt_player()
	_check("one bandit hit costs exactly one heart", c.get_health() == 2, "%d" % c.get_health())
	c._invuln = 0.0
	c._hurt_player()
	_check("a second separate hit costs one more, never more than the three-heart cap", c.get_health() == 1)
	c.free()


func _test_unhorse_to_shore() -> void:
	print("-- UNHORSE AND ARRIVAL ON FOOT")
	var c: LakeTrailChamber = _make_trail()
	var results: Array = []
	c._place_at_distance(80.0)
	c._look_yaw = c._travel_yaw
	c.chamber_cleared.connect(func(result: Dictionary) -> void: results.append(result))
	for i in 3:
		c._invuln = 0.0
		c._hurt_horse()
	_check("three horse wounds trigger exactly one UNHORSE event, not a game over", c.get_horse_hp() == 0 and not c.is_mounted()
		and c.is_unhorsing() and c.get_unhorse_count() == 1 and not c.is_failing() and not c.is_resolved())
	var lowest_eye: float = 99.0
	for i in 100:
		c.step(1.0 / 60.0)
		lowest_eye = minf(lowest_eye, c.eye_height)
	_check("the stumble drops and rolls the camera without a blackout, then returns to walking eye height",
		lowest_eye < 1.0 and not c.is_unhorsing() and absf(c.eye_height - Ep2Interlude.FPS_EYE_HEIGHT) < 0.02, "lowest %.2f" % lowest_eye)
	c.debug_invulnerable = true
	c.set_move_input(Vector2(0.0, 1.0))
	var seconds: float = 0.0
	while results.is_empty() and seconds < 260.0:
		c.step(1.0 / 30.0)
		seconds += 1.0 / 30.0
	_check("he continues on foot at walking speed and still reaches Logan's Lake", results.size() == 1
		and str(results[0].get("next_chamber", "")) == "logans_lake" and not bool(results[0].get("arrived_mounted", true)), str(results))
	c.free()


func _test_retry() -> void:
	print("-- OUT OF HEARTS: FRESH TRAIL ATTEMPT")
	var c: LakeTrailChamber = _make_trail()
	GameManager.chill_buds = 0          # no Chill Bud in Tabs: the last heart is a death (with one, it is used automatically)
	c._place_at_distance(30.0)
	c._invuln = 0.0
	c._hurt_horse()
	for i in 3:
		c._invuln = 0.0
		c._hurt_player()
	_check("zero hearts ends the attempt like the woods", c.is_failing() and c.get_health() == 0)
	# step to the restart itself (it fires 0.9 s into the fall; a fresh horse rides on at once after it)
	for i in 120:
		if c.get_attempt() == 1:
			break
		c.step(1.0 / 60.0)
	_check("retry starts at the trail start with three hearts and a fresh horse", not c.is_failing() and c.get_attempt() == 1
		and c.get_route_distance() < 0.01 and c.get_health() == 3 and c.get_horse_hp() == 3 and c.is_mounted())
	var living: int = 0
	for i in c.get_bandit_count():
		if c.get_bandit_state(i) != "dead":
			living += 1
	_check("the ambush and the kill count are restored together", living == c.get_bandit_count() and c.get_bandits_down() == 0)
	c.free()


func _test_mounted_arrival_and_prebuild() -> void:
	print("-- MOUNTED ARRIVAL AND PREBUILT LAKE")
	var c: LakeTrailChamber = _make_trail()
	c.debug_invulnerable = true
	c._place_at_distance(80.0)
	c._look_yaw = c._travel_yaw
	var results: Array = []
	c.chamber_cleared.connect(func(result: Dictionary) -> void: results.append(result))
	_lake_ready = false
	c.handoff_ready = func() -> bool: return _lake_ready
	_check("the lake is requested at the start of the ride", _prebuild.size() == 1 and str(_prebuild[0]) == "logans_lake", str(_prebuild))
	c.set_move_input(Vector2(0.0, 1.0))
	var seconds: float = 0.0
	while not c._ending and seconds < 140.0:
		c.step(1.0 / 30.0)
		seconds += 1.0 / 30.0
	_step(c, c._shore_time + 0.2)
	_check("the shore waits for the already-requested lake instead of building at the cut", c._ending and results.is_empty()
		and c.is_waiting_for_handoff() and _prebuild.size() == 1)
	_check("a living horse walks on to the water as he slides off on the move (on foot)", preload("res://src/episode2/actors/ep2_horse_gait.gd").is_travelling(c.get_horse_clip())
		and c.get_horse_hp() == 3 and absf(c.eye_height - Ep2Interlude.FPS_EYE_HEIGHT) < 0.001)
	_lake_ready = true
	_step(c, 0.2)
	_check("arrival resolves to logans_lake mounted, with time and bandit count", results.size() == 1
		and str(results[0].get("next_chamber", "")) == "logans_lake" and bool(results[0].get("arrived_mounted", false))
		and typeof(results[0].get("trail_seconds")) == TYPE_FLOAT and float(results[0].get("trail_seconds")) > 1.0
		and typeof(results[0].get("bandits_down")) == TYPE_INT, str(results))
	_check("resolution makes no second prebuild request", _prebuild.size() == 1, str(_prebuild))
	c.free()


## Founder 2026-11-03: "an invisible wall prevents the horse from moving forward on the route to Logan's Lake". Out of the ranch the
## horse roams free until the trail takes him; the old hand-off needed him within 2 m of the road's centre line, so a rider on the
## visible road's edge (it is 5.8 m wide) - or a little off it - rode into the departure bound (z = -80, ~116 m out) and stopped dead.
func _test_departure_never_walls() -> void:
	for offset in [2.8, -2.8, 8.0]:
		var c: LakeTrailChamber = _make_trail()
		c.debug_invulnerable = true   # this is a movement gate; the separate ambush gate exercises damage
		var s0: float = 90.0
		var smp: Array = c._route_sample(s0)
		var yaw: float = float(smp[1])
		c._in_departure_area = true
		c._route_s = s0
		c._player_pos = (smp[0] as Vector3) + Vector3(-cos(yaw), 0.0, sin(yaw)) * offset
		c.set_move_input(Vector2(0.0, 1.0))
		for i in 900:                                            # up to 15 s, looking down the road the way a rider does
			c._look_yaw = float(c._route_sample(c.get_route_distance() + 4.0)[1])
			c.step(1.0 / 60.0)
			if c.get_route_distance() > 150.0 and not c._in_departure_area and absf(c.get_lane_offset()) <= 2.2 + 0.001:
				break                                                # past the old wall at ~128 m: stop before the first ambush
		_check("riding %.1f m off the road's centre line out of the ranch, the horse passes the old wall (route %.0f m > 150) onto the trail lane" % [offset, c.get_route_distance()],
			c.get_route_distance() > 150.0 and not c._in_departure_area and absf(c.get_lane_offset()) <= 2.2 + 0.001, "lane %.2f" % c.get_lane_offset())
		c.free()


func _ready() -> void:
	print("-- EP2 LAKE TRAIL")
	if "shoulders-only" in OS.get_cmdline_user_args():
		_test_ambush_shoulders()
		_test_approaching_bandit_cue()
		print("EP2 LAKE TRAIL LOCAL CHANGES: %s" % ("ALL PASS" if _failures == 0 else "%d failed" % _failures))
		get_tree().quit(_failures)
		return
	_test_departure_never_walls()
	_test_town_hook()
	_test_riding()
	_test_ambush_shoulders()
	_test_approaching_bandit_cue()
	_test_bandits_and_damage()
	_test_unhorse_to_shore()
	_test_retry()
	_test_mounted_arrival_and_prebuild()
	var shore: LakeTrailChamber=_make_trail()
	shore._mounted=false
	shore._begin_shore()
	shore._tick_shore(.5)
	_check("an unhorsed arrival keeps walking eye height throughout the shore beat",absf(shore.eye_height-Ep2Interlude.FPS_EYE_HEIGHT)<.001)
	# founder 2026-11-07 "no pause, no sudden swap": the last metres are one motion - his speed carries in and eases to a walk, he slides
	# off on the move, and the hand-over comes the moment he reaches the water (it was an 8 s stop at the shore before the cut)
	shore._mounted=true
	shore._ending=false
	shore._place_at_distance(shore._route_total-shore.SHORE_RUN)
	shore._speed=shore.MAX_RIDE_SPEED
	shore._begin_shore()
	var shore_from: float=shore.get_route_distance()
	shore._tick_shore(shore._shore_time*.5)
	_check("halfway through the last metres he is still moving and part-way out of the saddle",shore.get_route_distance()>shore_from+1.0
		and shore.eye_height<shore.MOUNTED_EYE-.05 and shore.eye_height>Ep2Interlude.FPS_EYE_HEIGHT+.05 and not shore.is_resolved(),"eye %.2f"%shore.eye_height)
	shore._tick_shore(shore._shore_time*.5+.02)
	shore._update_horse(0.0)
	_check("at the water he is on foot beside the horse and the lake takes over in that frame (no wait at the shore)",shore.is_resolved()
		and absf(shore.eye_height-Ep2Interlude.FPS_EYE_HEIGHT)<.001 and absf(shore.get_route_speed()-3.4)<.05
		and absf(Vector2(shore._player_pos.x-shore.get_horse_node().position.x,shore._player_pos.z-shore.get_horse_node().position.z).length()-shore.DISMOUNT_SIDE)<.05)
	shore.free()
	if _failures == 0:
		print("EP2_LAKE_TRAIL: ALL PASS")
	else:
		print("EP2_LAKE_TRAIL: %d FAILURE(S)" % _failures)
	get_tree().quit(_failures)
