extends Node
## H8 (FIX THE SHIT 3, founder 2026-12-12): "What the fuck is wrongh with you. Now I cant leave logan's lake after mounting!!!!"
## Cause (found by riding it, tests/ep2_lake_exits_probe): the 2026-12-10 "solid signposts" bend pushed him LEFT of every board, but the
## LOGAN'S LAKE board stands on the cabin edge of the path at z -4 - between the shore and the trail mouth. Heading out he was shoved
## off the path into the cabin yard, whose fence put him back at z 6: the lake had no way out, mounted or on foot. A second, smaller lie:
## after a ride down the auction road the sign prompt said "Mount your horse first" to a rider in the saddle (a "road_parked" flag).
## This gate rides every lake entry x every exit through the real session (Ep2SessionRoot + the rooms' own step + Ep2WorldRoutes.tick),
## steering like a thumb, and asserts he is handed on within 60 s of input with no dead state: no teleport, input never locked.
## Entries: loaded at the lake after day-88 (Continue / ?playtest=auction), back from the trail mounted and on foot, back from the
## auction road, from the ridge (day-88's own end and the revisit), the first visit. Exits: the trail mouth (mounted, on foot, horse dead),
## the ridge road (on foot and, since H8, mounted), the auction road through the trail fork.
## Run: godot --headless --path . res://tests/ep2_lake_exits_test.tscn  -> "EP2_LAKE_EXITS: N checks, 0 FAIL"
const DT := 1.0 / 30.0
const STEER := 0.09                       # rad a frame: a thumb on the stick, not a snap
const LIMIT := 60.0                       # the founder's bar: handed on within 60 s of input
const TRAIL_MOUTH := Vector3(-8.0, 0.0, -24.0)
const OVERLOOK_TOP := Vector3(-8.0, 0.0, 70.0)
const WATER_SIDE := Vector3(-4.5, 0.0, 5.0)

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 LAKE EXITS (H8)")
	await _first_visit()                     # first: before any playtest grant puts the Shipment on the water
	await _loaded_at_lake()
	await _from_the_ridge()
	await _horse_dead()
	print("EP2_LAKE_EXITS: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


# --- driving ---------------------------------------------------------------------------------------------------------------------

func _session() -> Ep2SessionRoot:
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	return s


## One frame of the real game: the active room's own step, the world routes, then an engine frame (the session parks a ridden-out-of room
## on the next process frame). Rooms never self-step here: each frame is exactly one step.
func _frame(s: Ep2SessionRoot) -> void:
	var a: Node = s.get_active()
	if a != null:
		a.set_physics_process(false)
	s.step(DT)
	s.world_routes.tick(s, DT)
	a = s.get_active()
	if a != null:
		a.set_physics_process(false)
	await get_tree().process_frame


func _steer(room: Ep2Interlude, goal: Vector3) -> void:
	var p: Vector3 = room.get_player_position()
	var want: float = atan2(goal.x - p.x, goal.z - p.z)
	room._look_yaw = room._look_yaw + clampf(wrapf(want - room._look_yaw, -PI, PI), -STEER, STEER)
	room.set_move_input(Vector2(0, 1))


## Steers `room` toward `goal` until the session hands him to another room. Asserts: handed on within LIMIT, never moved further in a
## frame than his own pace allows (no yard teleport), never without control for more than a frame. Returns the room he is in now.
func _go(s: Ep2SessionRoot, room: Ep2Interlude, goal: Vector3, label: String) -> Node:
	var t: float = 0.0
	var worst_step: float = 0.0
	var worst_at: Vector3 = Vector3.ZERO
	var locked: int = 0
	var worst_locked: int = 0
	var pace: float = room._current_speed()
	while t < LIMIT:
		_steer(room, goal)
		var before: Vector3 = room.get_player_position()
		locked = 0 if room.has_player_control() else locked + 1
		worst_locked = maxi(worst_locked, locked)
		await _frame(s)
		t += DT
		var now: Node = s.get_active()
		if now != room:
			check("%s: handed on in %.1f s (into %s)" % [label, t, now.name], true)
			check("%s: never more than his pace in a frame (no teleport; worst %.2f m at %s)" % [label, worst_step, str(worst_at)],
				worst_step <= pace * DT * 1.6 + 0.02)
			check("%s: input never locked for more than a frame (%d)" % [label, worst_locked], worst_locked <= 1)
			return now
		var after: Vector3 = room.get_player_position()
		var stepped: float = Vector2(after.x - before.x, after.z - before.z).length()
		if stepped > worst_step:
			worst_step = stepped
			worst_at = after
	check("%s: handed on within %.0f s" % [label, LIMIT], false, "still in %s at %s" % [room.name, str(room.get_player_position())])
	return s.get_active()


## The trail is ridden along its route: look along it (towards the lake) or back (towards the fork and Dude's) and push forward.
func _ride_trail(s: Ep2SessionRoot, trail: LakeTrailChamber, to_lake: bool, label: String) -> Node:
	var t: float = 0.0
	while t < LIMIT:
		trail._look_yaw = trail._travel_yaw if to_lake else wrapf(trail._travel_yaw + PI, -PI, PI)
		trail.set_move_input(Vector2(0, 1))
		await _frame(s)
		t += DT
		if s.get_active() != trail:
			check("%s: handed on in %.1f s" % [label, t], true)
			return s.get_active()
	check("%s: handed on within %.0f s" % [label, LIMIT], false, "trail s %.1f of %.1f" % [trail._route_s, trail._route_total])
	return s.get_active()


## E beside the horse, then the horse comes to him and he swings up (the lake's own F7 mount).
func _mount(s: Ep2SessionRoot, lake: LogansLakeChamber, label: String) -> bool:
	var h: Node3D = lake.get_horse_node()
	# beside the horse, in its reach, and clear of Logan (beside him E is "talk to Logan" first, the lake's own order)
	for dz in [0.0, -2.0, 2.0, -3.0, 3.0]:
		lake._player_pos = lake._collide(Vector3(h.position.x - 1.4, lake._player_pos.y, h.position.z + dz))
		if lake._player_pos.distance_to(LogansLakeChamber.LOGAN_MARK) > 3.4:
			break
	await _frame(s)
	var why: String = "horse %s beat %s can %s at %.1f m, Logan %.1f m, control %s" % [lake.get_horse_state(), lake._beat_label(lake._beat),
		str(lake.can_mount_horse()), Vector2(h.position.x - lake._player_pos.x, h.position.z - lake._player_pos.z).length(),
		lake._player_pos.distance_to(LogansLakeChamber.LOGAN_MARK), str(lake.has_player_control())]
	var asked: bool = lake.start_rig()
	var t: float = 0.0
	while t < 20.0 and (lake._mount_t >= 0.0 or not lake.is_riding_horse()):
		await _frame(s)
		t += DT
	var ok: bool = asked and lake.is_riding_horse() and lake._mount_t < 0.0
	check("%s: E mounts the horse (%.1f s)" % [label, t], ok, why)
	return ok


## Through the trail's fork onto the auction road and back again (C7: the road forks off the trail, not the lake).
func _fork_and_back(s: Ep2SessionRoot, trail: LakeTrailChamber, label: String) -> LakeTrailChamber:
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
	if road == null:
		return trail
	var back: Node = await _go(s, road, road.at(AuctionRoadChamber.TRAIL_BACK_S - 8.0), "%s: back up the auction road" % label)
	# J13 (one world): he lands where he stands, inside the fork's reach - no longer snapped to the fork's exact distance (a 4.85 m jump)
	check("%s: the road hands him back to the same trail at its fork (s %.1f, fork %.1f)" % [label, trail._route_s, Ep2LakeRoad.FORK_S],
		back == trail and absf(trail._route_s - Ep2LakeRoad.FORK_S) < LakeTrailChamber.FORK_REACH)
	return trail


# --- the scenarios -------------------------------------------------------------------------------------------------------------

## Loaded at the lake after day-88 (Continue, ?playtest=auction): no trail and no ridge in the world yet. Mount at the water and ride
## out; ride back in; out on foot; the auction road and back; the sign's prompt after a direct return from the road.
func _loaded_at_lake() -> void:
	print("- loaded at the lake after day-88")
	var s := _session()
	s.start_playtest(Ep2Playtest.AUCTION)
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	for i in 30:
		await _frame(s)
	check("the lake opens after day-88 (ROAD) with the horse at the water", lake._beat == LogansLakeChamber.Beat.ROAD and lake.get_horse_state() == "drink")
	lake._player_pos = lake._collide(WATER_SIDE)
	if not await _mount(s, lake, "at the water"):
		s.queue_free()
		return
	var trail: LakeTrailChamber = await _go(s, lake, TRAIL_MOUTH, "mounted at the water, ride for the trail") as LakeTrailChamber
	check("he rides on up the trail in the saddle (C7 builds it at its lake end)", trail != null and trail.is_mounted())
	if trail == null:
		s.queue_free()
		return
	# back down the trail into the same lake, still mounted, and straight out again
	var back: Node = await _ride_trail(s, trail, true, "trail -> lake, mounted")
	check("the same lake (after day-88 still), and he is still in the saddle", back == lake and lake.is_riding_horse() and lake.after_day88
		and lake._beat == LogansLakeChamber.Beat.ROAD, "%s riding %s" % [str(back), str(lake.is_riding_horse())])
	var again: Node = await _go(s, lake, TRAIL_MOUTH, "revisit from the trail mounted, ride out again")
	check("out onto the same trail instance", again == trail and trail.is_mounted())
	# on foot: ride in, get down, walk out; walk back in; mount; ride out
	await _ride_trail(s, trail, true, "trail -> lake, mounted (2)")
	lake.start_rig()                                                    # E in the saddle: he gets down (nothing else in reach)
	for i in 3:
		await _frame(s)
	check("E in the saddle puts him on foot, the horse stays", not lake.is_riding_horse() and lake.get_horse_state() == "graze")
	var walked: Node = await _go(s, lake, TRAIL_MOUTH, "on foot, walk out to the trail")
	check("on foot on the trail (the horse stayed at the lake)", walked == trail and not trail.is_mounted())
	var walked_back: Node = await _ride_trail(s, trail, true, "trail -> lake on foot")
	check("back at the lake on foot", walked_back == lake and not lake.is_riding_horse())
	if await _mount(s, lake, "revisit on foot"):
		await _go(s, lake, TRAIL_MOUTH, "revisit on foot, mounted, ride out")
	# the auction road through the trail's fork, and back to the lake
	if s.get_active() == trail:
		await _fork_and_back(s, trail, "loaded")
		trail._place_at_distance(trail._route_total - 20.0)               # (the long ride back to the lake is the trail's own gate)
		var home: Node = await _ride_trail(s, trail, true, "after the auction road, trail -> lake")
		check("after the auction road he is back at the lake in the saddle", home == lake and lake.is_riding_horse())
		await _go(s, lake, TRAIL_MOUTH, "after the auction road, ride out of the lake")
	# Ep2WorldRoutes.travel still knows the road -> lake hand-over: arriving that way, in the saddle at the signpost, the way out is open
	# and the board never tells a rider to mount (the old "road_parked" early return did, on every visit after the road)
	if s.get_active() == trail:
		await _fork_ride_onto_road(s, trail)
	var road: AuctionRoadChamber = s.get_active() as AuctionRoadChamber
	if road != null and road.is_mounted():
		s.world_routes.travel(s, "logans_lake", Ep2WorldRoutes.lake_from_road())
		check("the road -> lake hand-over arrives in the saddle", s.get_active() == lake and lake.is_riding_horse())
		lake._player_pos = lake._collide(LogansLakeChamber.AUCTION_SIGN + Vector3(-1.6, 0, 0.6))
		for i in 3:
			await _frame(s)
		var prompt: String = lake._hud._search.text if lake._hud != null and lake._hud._search != null else ""
		check("at the signpost in the saddle the way out is open (no road_parked lock)", lake._near_auction_sign() and lake._can_leave_for_auction())
		check("...and the board never tells a rider to mount (\"%s\")" % prompt, not ("Mount your horse" in prompt))
		await _go(s, lake, TRAIL_MOUTH, "back from the auction road, ride out")
	else:
		check("the auction road is ridden in the saddle for the road -> lake check", false, str(s.get_active()))
	s.queue_free()
	await get_tree().process_frame


## Out of the trail at the fork onto the (now parked) road, as world_routes hands him.
func _fork_ride_onto_road(s: Ep2SessionRoot, trail: LakeTrailChamber) -> void:
	trail._in_departure_area = false
	trail._place_at_distance(Ep2LakeRoad.FORK_S + 8.0)
	var t: float = 0.0
	while t < LIMIT and s.get_active() == trail:
		trail._look_yaw = wrapf(trail._travel_yaw + PI, -PI, PI)
		trail.set_move_input(Vector2(trail.fork_steer(), 1.0 if trail._route_s > Ep2LakeRoad.FORK_S + 1.5 else 0.0))
		await _frame(s)
		t += DT
	check("onto the parked auction road from the fork (%.1f s)" % t, s.get_active() is AuctionRoadChamber)


## Day-88's own end: the ridge walks him home into a new lake (after_day88), the ridge stays in the world. Up the overlook path on foot
## and back; then mounted (H8: the ridge road is a way out in the saddle too) and back; then out to the trail.
func _from_the_ridge() -> void:
	print("- from the ridge (day-88's end, then the revisit)")
	var s := _session()
	s.start_playtest(Ep2Playtest.RIDGE)
	var ridge: RiverCoverChamber = s.get_active() as RiverCoverChamber
	for i in 10:
		await _frame(s)
	ridge._beat = RiverCoverChamber.Beat.DONE                         # day-88 played out (its own gates cover the run)
	ridge._show_blocks_control = false
	var lake: LogansLakeChamber = null
	var t: float = 0.0
	while t < 20.0 and lake == null:
		ridge._player_pos = ridge._collide(RiverCoverChamber.RIDGE_POINTS[0])
		await _frame(s)
		t += DT
		lake = s.get_active() as LogansLakeChamber
	check("day-88 done, the ridge walks him home into the lake (after day-88)", lake != null and lake.after_day88)
	if lake == null:
		s.queue_free()
		return
	check("the ridge stays in the world behind him", s.world_routes.rooms.has("river_cover"))
	for i in 20:
		await _frame(s)
	# on foot up the overlook path onto the ridge, and back down
	lake._player_pos = lake._collide(Vector3(-8.0, 0.0, 30.0))
	var up: Node = await _go(s, lake, OVERLOOK_TOP, "on foot up the overlook path")
	check("on foot onto the same ridge", up == ridge)
	if up == ridge:
		var down: Node = await _ridge_home(s, ridge, "on foot")
		check("down the ridge on foot into the same lake", down == lake and not lake.is_riding_horse())
	# mounted: up the overlook path in the saddle, and back down in the saddle
	if s.get_active() == lake and await _mount(s, lake, "from the ridge"):
		lake._player_pos = lake._collide(Vector3(-8.0, 0.0, 40.0))
		var ridden: Node = await _go(s, lake, OVERLOOK_TOP, "mounted up the overlook path")
		for i in 6:
			await _frame(s)
		check("in the saddle onto the ridge, the lake's own horse under him", ridden == ridge and s.world_routes.mounted
			and is_instance_valid(s.world_routes.horse) and s.world_routes.horse == lake.get_horse_node()
			and s.world_routes.horse.get_parent() == ridge._visuals)
		if ridden == ridge:
			var h: Node3D = s.world_routes.horse
			var p: Vector3 = ridge.get_player_position()
			check("the horse stands under him on the ridge (%.2f m), his eye at saddle height (%.2f)" % [Vector2(h.position.x - p.x, h.position.z - p.z).length(), ridge.eye_height],
				Vector2(h.position.x - p.x, h.position.z - p.z).length() < 0.05 and absf(ridge.eye_height - LogansLakeChamber.MOUNTED_EYE) < 0.05)
			var home: Node = await _ridge_home(s, ridge, "mounted")
			check("down the ridge in the saddle into the same lake, still riding", home == lake and lake.is_riding_horse()
				and lake.get_horse_node().get_parent() == lake)
	if s.get_active() == lake:
		await _go(s, lake, TRAIL_MOUTH, "from the ridge, ride out to the trail")
		check("from the ridge's lake he rides on up the trail", s.get_active() is LakeTrailChamber)
	s.queue_free()
	await get_tree().process_frame


## Up the ridge a few metres (so it knows he left home), then back down until it hands him to the lake.
func _ridge_home(s: Ep2SessionRoot, ridge: RiverCoverChamber, label: String) -> Node:
	var t: float = 0.0
	while t < 6.0 and s.get_active() == ridge:
		_steer(ridge, RiverCoverChamber.RIDGE_POINTS[2])
		await _frame(s)
		t += DT
	var below: Vector3 = RiverCoverChamber.RIDGE_POINTS[0] + (RiverCoverChamber.RIDGE_POINTS[0] - RiverCoverChamber.RIDGE_POINTS[1]).normalized() * 20.0
	return await _go(s, ridge, below, "%s, back down the ridge" % label)


## The first visit (before day-88): ridden in off the trail from Dude's (its last 25 m; the whole ride is the trail's own gates), the
## trail's story resolve building the lake. Mount and ride back out; and on foot.
func _first_visit() -> void:
	print("- first visit")
	var s := _session()
	s.armory.restore(Ep2ArmoryState.new().snapshot())                 # a first ride: no Shipment bought or sent yet
	s._segment = 0
	s._chain_id = "lake_trail"
	s._resume_handoff = {"horse": true}
	s._enter_chamber()
	s._resume_handoff = {}
	var trail: LakeTrailChamber = s.get_active() as LakeTrailChamber
	trail._in_departure_area = false
	trail._place_at_distance(trail._route_total - 25.0)
	var lake: LogansLakeChamber = await _ride_trail(s, trail, true, "first ride in to the lake") as LogansLakeChamber
	check("the first visit: Logan's Lake, before day-88", lake != null and not lake.after_day88 and lake._beat <= LogansLakeChamber.Beat.STAGE,
		"%s beat %s" % [str(lake), lake._beat_label(lake._beat) if lake != null else "-"])
	if lake == null:
		s.queue_free()
		return
	var t: float = 0.0
	while t < 60.0 and (lake.get_horse_state() != "drink" or lake._beat == LogansLakeChamber.Beat.INVESTIGATE or lake._beat == LogansLakeChamber.Beat.ARRIVE):
		if lake._beat == LogansLakeChamber.Beat.ARRIVE:
			lake._player_pos = lake._collide(LogansLakeChamber.LOGAN_MARK + Vector3(-1.5, 0, -2.0))   # he walks up to Logan, who talks first
		await _frame(s)
		t += DT
	check("first visit: Logan has had his say (%.1f s), the horse drinks" % t, lake._beat >= LogansLakeChamber.Beat.STAGE and lake.get_horse_state() == "drink")
	if await _mount(s, lake, "first visit"):
		var out: Node = await _go(s, lake, TRAIL_MOUTH, "first visit, mounted, ride out")
		check("first visit: out onto the trail he came in on", out == trail and trail.is_mounted())
		var back: Node = await _ride_trail(s, trail, true, "first visit, ride back in")
		if back == lake:
			lake.start_rig()
			for i in 3:
				await _frame(s)
			var walked: Node = await _go(s, lake, TRAIL_MOUTH, "first visit, on foot, walk out")
			check("first visit: on foot onto the trail", walked == trail)
	s.queue_free()
	await get_tree().process_frame


## The horse shot dead at the water: he walks out (on foot is the only way, and it is open).
func _horse_dead() -> void:
	print("- horse dead at the water")
	var s := _session()
	s.start_playtest(Ep2Playtest.AUCTION)
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	for i in 30:
		await _frame(s)
	for i in 4:
		if lake.get_horse_state() != "dead":
			lake._wound_lake_horse()
	check("three shots put the horse down", lake.get_horse_state() == "dead")
	lake._player_pos = lake._collide(WATER_SIDE)
	var out: Node = await _go(s, lake, TRAIL_MOUTH, "horse dead, on foot, walk out")
	check("he walks on up the trail", out is LakeTrailChamber)
	s.queue_free()
	await get_tree().process_frame
