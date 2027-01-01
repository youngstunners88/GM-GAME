extends Node
## Headless gate for the founder playtest preset "dude" (PROMPT 2026-11-09): the warp lands in the gold town on the STABLES beat beside
## Dude with the yard's talk open, every Episode 2 gun owned with a deep reserve, a fat BTC purse, the horse mountable once bought, and
## a save made there continues at Dude's again. Without the preset nothing changes: no warp is pending and a normal town save opens on
## the STREET beat.
var failed := 0
var checks := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failed += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _session() -> Ep2SessionRoot:
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	return s


func _town(s: Ep2SessionRoot) -> GoldTownChamber:
	var t: GoldTownChamber = s.get_active() as GoldTownChamber
	if t != null: t.set_physics_process(false)
	return t


func _ready() -> void:
	print("EP2_PLAYTEST_DUDE")
	check("no preset is pending in normal play", Ep2Playtest.take() == "")
	var overlay: String = FileAccess.get_file_as_string("res://src/autoload/debug_overlay.gd")
	check("the URL entry takes only a known preset name", "PLAYTEST_ROW.any(func(row: Array) -> bool: return row[0] == asked)" in overlay)
	check("the preset keys only work with the F3 overlay on", "k.pressed and not k.echo and _on:" in overlay and "KEY_F8" in overlay)
	var entry: String = FileAccess.get_file_as_string("res://src/episode2/ep2_entry.gd")
	check("the web warp waits for the streamed extras so Dude is cast", entry.find("while Ep2Extras.state() == \"loading\"") > 0 and entry.find("while Ep2Extras.state() == \"loading\"") < entry.find("_root.start_playtest(playtest)"))
	GameManager.token_purse["btc"] = 0
	GameManager.personal_armory = {}
	# 1. the warp
	var s := _session()
	s.start_playtest()
	var town := _town(s)
	check("the preset opens the gold town", town != null)
	if town == null:
		get_tree().quit(1)
		return
	check("on the STABLES beat (the Minister's referral)", town.get_beat_name() == "STABLES", town.get_beat_name())
	var dude: Vector3 = town._stable_yard.dude_position()
	var at: Vector3 = town.get_player_position()
	check("standing at Dude's (within his talk radius)", at.distance_to(dude) <= Ep2StableYard.TALK_RADIUS, "%.2f m" % at.distance_to(dude))
	check("talk to Dude is open", town._stable_interaction_allowed() and town._stable_yard.can_talk(at))
	var st: Ep2ArmoryState = s.armory
	var owned: int = 0
	var low: int = 1 << 30
	for id in Ep2ArmoryState.IDS:
		if st.owns(id): owned += 1
		var gun: Ep2Winchester = st.firearm(id)
		low = mini(low, gun.rounds if id == Ep2ArmoryState.BOW else gun.reserve)
	check("every Episode 2 gun owned (%d)" % Ep2ArmoryState.IDS.size(), owned == Ep2ArmoryState.IDS.size(), str(owned))
	check("every gun's ammunition >= 999", low >= 999, str(low))
	check("every gun loaded and unlocked", Ep2ArmoryState.IDS.all(func(id: String) -> bool: return st.firearm(id).rounds > 0 and not st.firearm(id).locked))
	check("the Shipment and the Sharps are bought, nothing held by the Sheriff", st.river_gear and st.sniper_owned and not st.firearms_confiscated)
	check("BTC purse >= 50", GameManager.purse_balance("btc") >= 50, str(GameManager.purse_balance("btc")))
	check("the armory is persisted for the save", (GameManager.personal_armory.get("weapons", {}) as Dictionary).size() == Ep2ArmoryState.IDS.size())
	# 2. horse bought -> GEARED -> mountable at the departure horse
	var btc_before: int = GameManager.purse_balance("btc")
	check("Dude's real horse negotiation starts", town.start_rig())
	for i in 1800:
		town.step(0.1)
		if town.get_beat_name() == "GEARED" and not town._stable_yard.conversation_active(): break      # Dude has the last word before the mount
	check("Dude sells the horse for the normal price", town.horse_bought() and GameManager.purse_balance("btc") == btc_before - Ep2StableYard.HORSE_PRICE)
	check("after Dude's horse the town is GEARED (no trip back to the counter)", town.get_beat_name() == "GEARED", town.get_beat_name())
	check("the bought horse is reachable on foot", _walk_to(town, GoldTownChamber.DEPART_HORSE + Vector3(1, 0, 0), 20.0, 1.5))
	check("the horse is mountable", town.can_mount_departure())
	# 3. Save -> Continue lands at Dude's again
	town._player_pos = at
	town._advance_to(town.Beat.STABLES)
	s.capture_section_checkpoint()
	var rec: Dictionary = s.section_checkpoint.duplicate(true)
	rec["offset"] = 0
	check("the save is a valid Episode 2 checkpoint", GameManager.valid_resume(rec))
	check("the save is the gold town, flagged playtest", str(rec.section.room) == "gold_town" and rec.section.get("playtest") == "dude")
	_forward(s, town)
	s.queue_free()
	await get_tree().process_frame
	GameManager.personal_armory = rec.state.personal_armory
	var c := _session()
	check("Continue restores the save", c.restore_section(rec))
	var back := _town(c)
	check("Continue opens at Dude's on STABLES", back != null and back.get_beat_name() == "STABLES" and back.get_player_position().distance_to(back._stable_yard.dude_position()) <= Ep2StableYard.TALK_RADIUS)
	check("Continue keeps every gun", Ep2ArmoryState.IDS.all(func(id: String) -> bool: return c.armory.owns(id) and c.armory.firearm(id).reserve >= 999 or id == Ep2ArmoryState.BOW))
	c.queue_free()
	await get_tree().process_frame
	# 4. a normal town save (no playtest flag) is unchanged: the STREET beat
	var plain: Dictionary = rec.duplicate(true)
	plain.section.erase("playtest")
	var n := _session()
	n.restore_section(plain)
	var street := _town(n)
	check("a normal town save still opens on STREET", street != null and street.get_beat_name() == "STREET", street.get_beat_name() if street else "none")
	n.queue_free()
	await get_tree().process_frame
	await _test_auction_preset()
	await _test_ridge_preset()
	await _test_overlay_row()
	print("EP2_PLAYTEST_DUDE: %d checks, %d failed" % [checks, failed])
	get_tree().quit(failed)


## Preset "auction" (founder brief 2026-11-11: "cannot reach the auction on live itch"): the lake AFTER day-88 through the session's own
## room entry - signpost up, horse at the water and mountable, and the lake's own hand-over at the sign lands on the auction road, mounted.
func _test_auction_preset() -> void:
	print("-- preset auction")
	# Arrange
	GameManager.token_purse["btc"] = 0
	GameManager.personal_armory = {}
	check("an unknown preset name is ignored (no warp pending)", Ep2Playtest.room("nope") == "gold_town" and not Ep2Playtest.PRESETS.has("nope"))
	var s := _session()
	# Act
	s.start_playtest(Ep2Playtest.AUCTION)
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	check("the preset opens Logan's Lake", lake != null)
	if lake == null:
		s.queue_free()
		return
	lake.set_physics_process(false)
	# Assert: the after-day-88 lake, as a save of that moment would open it
	check("...after day-88, on the ROAD beat", lake.after_day88 and lake.get_beat_name() == "ROAD", lake.get_beat_name())
	check("the AUCTION GROUNDS signpost is up", lake._auction_sign != null and lake._auction_sign.visible)
	check("the horse is at the water, sound", lake.get_horse_node().visible and lake.get_horse_state() == "drink" and s.armory.horse_is_sound(), lake.get_horse_state())
	check("every gun, the Shipment, the Sharps and the purse come with it", Ep2ArmoryState.IDS.all(func(id: String) -> bool: return s.armory.owns(id))
		and s.armory.river_gear and s.armory.sniper_owned and GameManager.purse_balance("btc") >= 50)
	check("he starts within a short walk of the signpost (%.1f m)" % lake.get_player_position().distance_to(LogansLakeChamber.AUCTION_SIGN),
		lake.get_player_position().distance_to(LogansLakeChamber.AUCTION_SIGN) < 12.0)
	# the ride (New Fixes C7, the region map): mount at the water, walk back off the shore onto the trail, ride to its fork, take the branch
	for i in 30: lake.step(1.0 / 30.0)
	lake._player_pos = lake.get_horse_node().position + Vector3(-1.2, 0, 0)
	check("the horse is mountable", lake.can_mount_horse())
	check("interact mounts it", lake.start_rig() and lake.is_riding_horse())
	for i in 90: lake.step(1.0 / 30.0)
	check("the lake no longer hands him onto a road at its signpost", not lake._on_road_start())
	lake._player_pos = LogansLakeChamber.SPAWN + Vector3(0.0, 0.0, -1.5)
	lake._show_blocks_control = false
	lake.set_move_input(Vector2(0, 1))                 # riding on, away from the water
	s.world_routes.cooldown = 0
	s.world_routes.tick(s, 0.1)
	if s.get_active() == lake:                         # the trail still builds behind the lake: he waits at the mouth, then rides on
		_built(s)
		s.world_routes.tick(s, 0.1)
	var trail := s.get_active() as LakeTrailChamber
	check("walking back off the shore (a run loaded at the lake) builds the trail and starts him at its lake end, still mounted",
		trail != null and trail._route_s > trail._route_total - 5.0 and trail.is_mounted(), str(s.get_active()))
	if trail == null:
		s.queue_free()
		return
	trail.set_physics_process(false)
	s.world_routes.cooldown = 0
	s.world_routes.tick(s, 0.1)
	check("after day-88 the trail's fork to the auction is open", trail.auction_fork_open)
	trail._place_at_distance(Ep2LakeRoad.FORK_S)
	await get_tree().process_frame                  # the lake's own road build (freed when this trail was built) is gone by now
	trail._tick_fork()
	s._drive_prebuild(1.0e9)
	check("the road to the auction builds behind the trail as he nears the fork", s.is_prebuilt("auction_road"))
	for i in 900: trail.preview_road(s._pb_node)       # one root child per frame, as the session copies it during the ~30 s ride back
	var ahead: Node3D = trail._visuals.get_node_or_null("RoadAhead") as Node3D
	# founder 2026-11-22 ("why are we teleporting") + 2026-11-29 ("shouldn't all of a sudden appear"): the road and the grounds are THERE
	check("from the fork the road ahead and the grounds' far markers are already in view", ahead != null and ahead.visible
		and ahead.find_child("AuctionRoad", true, false) != null and ahead.find_child("FarMarkers", true, false) != null)
	trail._lane = trail._fork_side() * (LakeTrailChamber.FORK_TAKE + 0.6)
	trail._show_blocks_control = false
	trail.set_move_input(Vector2(0, 1))
	trail._player_pos = Ep2LakeRoad.fork_point() + Vector3(-cos(trail._travel_yaw), 0.0, sin(trail._travel_yaw)) * trail._lane
	var cross_at: Vector3 = trail.get_player_position()
	var cross_yaw: float = trail._look_yaw
	s.world_routes.cooldown = 0
	s.world_routes.tick(s, 0.1)                   # founder 2026-11-15: riding onto the road IS leaving - no [E]
	var road: AuctionRoadChamber = s.get_active() as AuctionRoadChamber
	check("steering onto the branch at the fork takes him onto the auction road, still in the saddle", road != null and road.is_mounted(), str(s.get_active()))
	if road != null:
		var landed: Vector3 = AuctionRoadChamber.to_trail(road.get_player_position())
		check("he lands exactly where he left the trail, not at the road's own start (%.2f m)" % landed.distance_to(cross_at), landed.distance_to(cross_at) < 0.05)
		check("...looking exactly where he looked (shared axes: no turn, no reset)", absf(angle_difference(road._look_yaw, cross_yaw)) < 0.01)
		check("the real trail stands behind him on the road (its road, not a stand-in)", road._lake_root != null and road._lake_root.name == "TrailBehindReal"
			and road._lake_root.find_child("LakeTrail", true, false) != null and not (road._visuals.get_node("Desert") as Node3D).visible)
	# a save at the warped lake is an ordinary after-day-88 lake checkpoint: Continue opens there again, signpost and all
	s.queue_free()
	await get_tree().process_frame
	var again := _session()
	again.start_playtest(Ep2Playtest.AUCTION)
	again.capture_section_checkpoint()
	var rec: Dictionary = again.section_checkpoint.duplicate(true)
	rec["offset"] = 0
	check("a save there is a valid lake checkpoint flagged after day-88", GameManager.valid_resume(rec) and str(rec.section.room) == "logans_lake"
		and bool(rec.section.get("after_day88", false)) and not rec.section.has("playtest"))
	again.queue_free()
	await get_tree().process_frame
	GameManager.personal_armory = rec.state.personal_armory
	var c := _session()
	var resumed: bool = c.restore_section(rec)
	var back: LogansLakeChamber = c.get_active() as LogansLakeChamber
	check("Continue opens the lake after day-88 again", resumed and back != null and back.after_day88 and back._auction_sign.visible)
	c.queue_free()
	await get_tree().process_frame


## Preset "day88_ridge": the overlook with the Shipment bought and the Sharps owned, so the river run is not refused.
func _test_ridge_preset() -> void:
	print("-- preset day88_ridge")
	# Arrange
	GameManager.personal_armory = {}
	var s := _session()
	# Act
	s.start_playtest(Ep2Playtest.RIDGE)
	var ridge: RiverCoverChamber = s.get_active() as RiverCoverChamber
	# Assert
	check("the preset opens the day-88 ridge", ridge != null)
	if ridge != null:
		ridge.set_physics_process(false)
		check("...with nothing missing: the Shipment is bought and the Sharps is his", ridge.blocked_reason() == "" and s.armory.river_gear and s.armory.sniper_owned, ridge.blocked_reason())
		check("...on its opening beat with control his", ridge.get_beat_name() == "APPROACH" and ridge.has_player_control(), ridge.get_beat_name())
	s.queue_free()
	await get_tree().process_frame


## The overlay's preset row: hidden in normal play and under ?debug=1, shown by F3 or five corner taps, one button per preset.
func _test_overlay_row() -> void:
	print("-- overlay preset row")
	var row: HBoxContainer = DebugOverlay._row
	check("the row exists with one button per preset, hidden by default", row != null and row.get_child_count() == Ep2Playtest.PRESETS.size() and not row.visible)
	if row == null:
		return
	var names: Array = DebugOverlay.PLAYTEST_ROW.map(func(r: Array) -> String: return str(r[0]))
	check("its presets are exactly the ones Ep2Playtest knows", names.all(func(n: String) -> bool: return Ep2Playtest.PRESETS.has(n)) and names.size() == Ep2Playtest.PRESETS.size(), str(names))
	var size: Vector2 = get_viewport().get_visible_rect().size
	for i in DebugOverlay.CORNER_TAPS - 1:
		var t := InputEventScreenTouch.new()
		t.pressed = true
		t.position = Vector2(size.x * 0.05, size.y * 0.08)
		DebugOverlay._input(t)
	check("four corner taps are not enough", not row.visible)
	var last := InputEventScreenTouch.new()
	last.pressed = true
	last.position = Vector2(size.x * 0.05, size.y * 0.08)
	DebugOverlay._input(last)
	check("the fifth brings the row up (a phone's F3)", row.visible)
	var away := InputEventScreenTouch.new()
	away.pressed = true
	away.position = size * 0.5
	for i in DebugOverlay.CORNER_TAPS: DebugOverlay._input(away)
	check("taps anywhere else never toggle it", row.visible)
	row.visible = false


# One production session, real room resolutions and the existing armory. Position/time are
# accelerated; combat rules remain covered by ep2_river_cover_test.
func _advance(room: Node, seconds: float) -> void:
	for i in int(seconds * 30.0):
		if room._resolved: break
		room.step(1.0 / 30.0)


func _built(s: Ep2SessionRoot) -> void:
	if is_instance_valid(s._pb_node): s._pb_node.prebuild_finish()


func _forward(s: Ep2SessionRoot, town: GoldTownChamber) -> void:
	town._after_story()
	town._player_pos = GoldTownChamber.DEPART_HORSE + Vector3(1.0, 0, 0)
	_built(s)
	check("mount starts the forward handoff", town.start_rig())
	_advance(town, 2.0 + Ep2SaddleSale.SADDLE_SECONDS)      # the saddle goes on first
	var trail := s.get_active() as LakeTrailChamber
	check("mount reaches the real lake trail", trail != null and trail.is_mounted())
	if trail == null: return
	trail.set_physics_process(false)
	trail.debug_invulnerable = true
	_built(s)
	var left_yard: bool = true
	for i in range(1, 7):                                   # the survey's own points (C7 turned the road east past the yard's gate)
		var point := Vector3(float(Ep2LakeRoad.POINTS[i].x), 0.0, float(Ep2LakeRoad.POINTS[i].y))
		left_yard = _walk_to(trail, point, 20.0, 4.0) and left_yard
	check("the horse can ride out of the ranch onto the trail", left_yard and not trail._in_departure_area)
	trail._place_at_distance(trail.get_route_length() - 1.0)
	# Exercise the slow-machine path: the lake wasn't prebuilt. Held W must survive
	# this handoff too; the root only forwards movement when its value changes.
	if is_instance_valid(s._pb_vp): s._pb_vp.free()
	s._pb_node = null
	s._pb_vp = null
	s._pb_id = ""
	trail.set_move_input(Vector2(0, 1))
	trail._begin_shore()
	_advance(trail, 5.0)
	var lake := s.get_active() as LogansLakeChamber
	check("the trail reaches Logan's first visit, no day-88 skip", lake != null and not lake.after_day88 and lake.get_beat_name() == "ARRIVE")
	if lake == null: return
	check("cold lake handoff keeps his shore position and held forward", lake.get_player_position().distance_to(trail.get_handoff().lake_player) < 0.01 and lake._move_input == Vector2(0, 1))
	lake.set_move_input(Vector2.ZERO)
	lake.set_physics_process(false)
	check("Logan is reachable from the trail arrival", _walk_to(lake, LogansLakeChamber.LOGAN_MARK + Vector3(-1.0, 0, 0), 20.0, 1.5))
	lake.step(0.1)                                # he sees Lil Blunt: the talk begins by itself (founder 2026-11-15)
	check("Logan's investigation starts", lake.get_beat_name() == "INVESTIGATE")
	_advance(lake, 60.0)
	check("the staging marker is reachable", _walk_to(lake, LogansLakeChamber.STAGING_MARK, 20.0, 2.0))
	lake._look_yaw = PI * 0.5
	check("cargo can be checked once", lake.start_rig() and lake._stage_calls == 1)
	# H11: his hands are on it; he leans in (toward the water) and his shove sends it down the slipway
	lake.set_move_input(Vector2(0, 1))
	for i in 600:
		lake.step(1.0 / 60.0)
		if not lake.pushing() and lake.push_state() != LogansLakeChamber.Push.STEP_IN:
			lake.set_move_input(Vector2.ZERO)
		if lake.staging_complete():
			break
	check("his shove puts the Shipment in the water", lake.staging_complete())
	_built(s)
	_walk_to(lake, Vector3(-8, 0, 64), 30.0, 0.1)
	var ridge := s.get_active() as RiverCoverChamber
	check("checked cargo reaches the real day-88 ridge with its gear", ridge != null and ridge._blocked_reason == "" and not ridge.is_launched())
	if ridge == null: return
	ridge.set_physics_process(false)
	ridge.debug_no_ranged = true
	ridge._player_pos = RiverCoverChamber.MARKER + Vector3(0, 0, 1)
	_advance(ridge, 0.2)
	ridge._player_pos = RiverCoverChamber.OVERLOOKS[0]
	var d: Vector3 = ridge.river_point(ridge.river_s_of(RiverCoverChamber.LAUNCH_POINT)) - (ridge._player_pos + Vector3(0, ridge.eye_height, 0))
	ridge._look_yaw = atan2(d.x, d.z)
	ridge._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	_advance(ridge, 1.0)
	check("the founder must launch the shipment at the overlook", ridge.is_launched())
	for gate in 3:
		ridge._player_pos = RiverCoverChamber.OVERLOOKS[gate]
		ridge._ground_y = ridge._player_pos.y
		for i in 3600:
			if ridge._resolved: break
			for bear in ridge.get_bears(): ridge.damage_bear(bear, 99)
			for man in ridge.get_raiders(): ridge.damage_raider(man)
			var pin: int = ridge.pinned_obstacle()             # J10: the river's boulders and the jam are shot apart as the crate fetches up
			if pin >= 0: ridge.damage_obstacle(ridge.get_obstacles()[pin], 2)
			ridge.step(1.0 / 30.0)
			if gate < 2 and ridge.get_gate() > gate: break     # J10: the next gate begins when the CRATE reaches it
	# one world (2026-11-17): Utah has it; he walks home up the same ridge and the lake takes over on Logan's path
	var pts: Array = RiverCoverChamber.RIDGE_POINTS
	for i in range(pts.size() - 1, -1, -1):
		if s.get_active() != ridge: break
		var from: Vector3 = ridge._player_pos
		for k in 8:
			if s.get_active() != ridge: break
			ridge._player_pos = ridge._collide(from.lerp(pts[i], float(k + 1) / 8.0))
			ridge._ground_y = ridge._player_pos.y
			for f in 3: if s.get_active() == ridge: s.step(1.0 / 30.0)
	for f in 30:
		if s.get_active() != ridge: break
		s.step(1.0 / 30.0)
	lake = s.get_active() as LogansLakeChamber
	check("only day-88 success returns to the lake with the auction sign", lake != null and lake.after_day88 and lake.get_beat_name() == "ROAD" and lake._auction_sign.visible)
	if lake == null: return
	lake.set_physics_process(false)
	_built(s)
	# Logan speaks as he passes him on the shore: the walking budget covers the listening too.
	var return_spot := lake.get_player_position()
	lake.set_move_input(Vector2(0, 1))
	for frame in 30 * 30:
		if lake._talk_t <= 1.0 / 30.0: break
		lake.step(1.0 / 30.0)
	check("Logan finishes the directions before the walk to the horse", lake._talk_t <= 1.0 / 30.0 and Vector2(lake.get_player_position().x, lake.get_player_position().z).is_equal_approx(Vector2(return_spot.x, return_spot.z)))
	check("the drinking horse is reachable from the bank", _walk_to(lake, Vector3(-4.1, 0, 5), 32.0, 0.15))
	check("the returned horse can be mounted", lake.start_rig() and lake.is_riding_horse())
	# F7 (2026-12-07): the horse walks FORWARD out of the shallows, turns side-on and he swings up; ride on once he is up
	_advance(lake, 1.0)
	for i in 30 * 14:
		if lake._mount_t < 0.0: break
		lake.step(1.0 / 30.0)
	check("...and he is up before riding on", lake._mount_t < 0.0, "%.2f" % lake._mount_t)
	# C7: back off the shore onto the trail, down it to the fork, onto the branch (the region map's road)
	lake._player_pos = LogansLakeChamber.SPAWN + Vector3(0.0, 0.0, -1.5)
	lake._show_blocks_control = false
	lake.set_move_input(Vector2(0, 1))
	s.world_routes.cooldown = 0
	s.world_routes.tick(s, 0.1)
	var trail2 := s.get_active() as LakeTrailChamber
	check("walking back off the shore he is on the trail again", trail2 != null)
	if trail2 == null: return
	s.world_routes.cooldown = 0
	s.world_routes.tick(s, 0.1)
	trail2._place_at_distance(Ep2LakeRoad.FORK_S)
	trail2._tick_fork()
	s._drive_prebuild(1.0e9)
	trail2._lane = trail2._fork_side() * (LakeTrailChamber.FORK_TAKE + 0.6)
	trail2._show_blocks_control = false
	trail2.set_move_input(Vector2(0, 1))
	s.world_routes.cooldown = 0
	s.world_routes.tick(s, 0.1)
	check("the trail's fork opens the road", s.get_active() is AuctionRoadChamber)
	check("the real auction road and house are reachable", s.get_active() is AuctionRoadChamber and s._chain_id == "auction_road")


func _walk_to(room: Node, target: Vector3, seconds: float, reach: float) -> bool:
	for i in int(seconds * 30.0):
		if room._resolved: return true
		var d: Vector3 = target - room.get_player_position()
		if Vector2(d.x, d.z).length() <= reach:
			room.set_move_input(Vector2.ZERO)
			return true
		room._look_yaw = atan2(d.x, d.z)
		room.set_move_input(Vector2(0, 1))
		room.step(1.0 / 30.0)
	room.set_move_input(Vector2.ZERO)
	print("  WALK STOP target=", target, " at=", room.get_player_position())
	return false
