extends Node
## The ride from Dude's to Logan's Lake is one world, on the real session path (Continue on the trail; Ep2WorldRoutes):
##  - a run continued on the trail has the wood, the mesas and the desert's rocks round him, as a run ridden in from the town has;
##  - the wood's edge stands along the northern horizon at every station of the ride, not as one thin strip;
##  - the auction grounds (road, gate, hall, flags, smoke, the two claim men) are in sight before the river battle, on one road;
##  - turned off to them early, he is stopped short of the claim office, told he is way too early, brought round and led back;
##  - he cannot get past however he rides, he can come back to the trail, and the men say it again if he returns;
##  - when the auction opens, the real road takes the early one's place and the fork takes him to it;
##  - every time he rides back into the wood its trees are planted afresh, even if every piece had been lost.
## Run: godot --headless --path . res://tests/ep2_one_world_ride_test.tscn -> "EP2_ONE_WORLD_RIDE: N checks, 0 FAIL"
const DT := 1.0 / 30.0
const STOP_BEFORE := 125.0        # metres down the auction road the two men let him come

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _frame(s: Ep2SessionRoot) -> void:
	var a: Node = s.get_active()
	if a != null:
		a.set_physics_process(false)
	s.step(DT)
	s.world_routes.tick(s, DT)
	await get_tree().process_frame


func _done() -> void:
	print("EP2_ONE_WORLD_RIDE: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


## The share of a 90 degree view to the north, from `eye`, that has a tree of the wood's near edge in it (0..1, by 3 degree slots). The trees
## are read from the wood's own list: a MultiMesh keeps no placements in a headless run.
func _north_cover(trail: Node3D, trees: Array, eye: Vector3) -> float:
	if not _shown(trail.get("_visuals"), Ep2WoodsHorizon.NAME):
		return 0.0
	var slots: Dictionary = {}
	for e in trees:
		var p: Vector2 = e[0]
		if p.y < WoodsQuadChamber.FOREST_END_Z - 60.0:
			continue
		var at := Vector3(p.x, 0, p.y) - GoldTownChamber.DEPART_HORSE - eye
		var deg: float = rad_to_deg(atan2(at.x, -at.z))
		if at.z < 0.0 and absf(deg) < 45.0:
			slots[int(floor(deg / 3.0))] = true
	return minf(1.0, slots.size() / 30.0)


func _shown(root: Node, n: String) -> bool:
	for c in root.find_children(n, "Node3D", true, false):
		if (c as Node3D).is_visible_in_tree():
			return true
	return false


func _road_s(p: Vector3) -> float:
	return AuctionRoadChamber.from_trail(p).dot(Vector3(sin(AuctionRoadChamber.ROAD_YAW), 0, cos(AuctionRoadChamber.ROAD_YAW)))


## Forward, with his own left or right key toward the branch while he is still on the trail.
func _ride_out(trail: LakeTrailChamber) -> void:
	var out: bool = trail.get("_on_branch") == true
	if out:
		trail._look_yaw = AuctionRoadChamber.ROAD_YAW
	trail.set_move_input(Vector2(0, 1) if out else Vector2(trail.fork_steer(), 0.4))


func _ready() -> void:
	print("EP2_ONE_WORLD_RIDE: the forest, the auction and the wood he comes back to")
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	s.armory.restore(Ep2ArmoryState.new().snapshot())
	Ep2Playtest.grant(s.armory)
	s._segment = 0
	s._chain_id = "lake_trail"
	s._enter_chamber()
	var trail := s.get_active() as LakeTrailChamber
	trail.debug_invulnerable = true
	for i in 30:
		await _frame(s)
	_world_round_him(s, trail)
	await _auction_too_early(s, trail)
	await _back_into_the_wood(s, trail)
	_done()


func _world_round_him(s: Ep2SessionRoot, trail: LakeTrailChamber) -> void:
	check("Continue on the trail: the wood he came out of is on the horizon", _shown(trail._visuals, Ep2WoodsHorizon.NAME))
	var mesas := trail._visuals.find_child("Mesas", true, false) as MultiMeshInstance3D
	var want: Vector3 = (Ep2GoldTown.mesa_transforms(mesas.multimesh.mesh.get_aabb())[0] as Transform3D).origin - GoldTownChamber.DEPART_HORSE if mesas != null else Vector3.ZERO
	var got: Vector3 = Ep2ShotLine.relative(mesas, trail) * (Ep2GoldTown.mesa_transforms(mesas.multimesh.mesh.get_aabb())[0] as Transform3D).origin if mesas != null else Vector3.INF
	check("...the mesas stand where the town sees them", mesas != null and mesas.is_visible_in_tree() and got.distance_to(want) < 0.5, "%s want %s" % [got, want])
	check("...and the desert's rocks and scrub", _shown(trail._visuals, "DesertRocks") and _shown(trail._visuals, "DesertScrub_*"))
	var woods: Node = s.world_routes.rooms.get("woods_quad", {}).get("node", null)
	var trees: Array = woods.get("_trees") if woods != null else []
	var low: float = 1.0
	var at: String = ""
	for d in [20.0, 60.0, 110.0, 172.0, 220.0, 260.0]:
		trail._place_at_distance(d)
		var c: float = _north_cover(trail, trees, trail._player_pos)
		at += " %d m: %d%%" % [int(d), roundi(c * 100.0)]
		low = minf(low, c)
	check("looking north, trees fill at least 60% of the view all along the ride", low >= 0.6, at)


func _auction_too_early(s: Ep2SessionRoot, trail: LakeTrailChamber) -> void:
	trail._place_at_distance(Ep2LakeRoad.FORK_S - 60.0)
	await _frame(s)
	var missing: Array = []
	for n in ["AuctionRoad", "Auc_Building", "FarSmoke?", "ClaimClerk", "CertificateOfficer"]:
		if not _shown(trail._visuals, n):
			missing.append(n)
	check("before the river battle the auction grounds and their men are in sight from the trail", missing.is_empty() and not trail.auction_fork_open, str(missing))
	var roads: int = 0
	for n in ["AuctionRoad", "AuctionBranch"]:
		for r in trail._visuals.find_children(n, "", true, false):
			roads += 1 if (r as Node3D).is_visible_in_tree() else 0
	check("...on one road, not two over each other", roads == 1, "%d" % roads)
	# he turns off at the fork and rides on at full speed
	trail._place_at_distance(Ep2LakeRoad.FORK_S - 5.0)
	trail._in_departure_area = false
	var far: float = 0.0
	var wide: float = 0.0
	var step_max: float = 0.0
	var held: bool = false
	var mouths: Dictionary = {}                        # line -> its speaker's mouth said it
	var before: Vector3 = trail._player_pos
	var t: float = 0.0
	var early: Object = trail.get("early")
	while t < 100.0 and early != null:
		_ride_out(trail)
		await _frame(s)
		t += DT
		step_max = maxf(step_max, trail._player_pos.distance_to(before))
		before = trail._player_pos
		far = maxf(far, _road_s(trail._player_pos))
		if early != null:
			held = held or early.call("holds_him")
			var line: String = (early.get("said") as Array).back() if not (early.get("said") as Array).is_empty() else ""
			if line != "" and early.call("holds_him"):
				var who: Ep2Mouth = Ep2Mouth.of(early.get("officer" if "officer" in line else "clerk"))
				mouths[line] = mouths.get(line, false) or (who != null and who.line == line and Ep2TownVoiceBank.stream(line) != null)
			if early.call("turns_him"):
				break
	var said: Array = early.get("said") if early != null else []
	check("he can turn off onto the auction road and ride down it", far > 60.0, "%.0f m, %s" % [far, trail.get_script().resource_path.get_file()])
	check("the two claim men stop him and speak: three lines, both men", held and said.size() == 3, str(said))
	check("...in recorded voices, each man's own mouth moving with his line", mouths.size() == 3 and not mouths.values().has(false), str(mouths))
	check("...and the words are 'way too early'", trail._hud.speech_log.any(func(l: String) -> bool: return "way too early" in l.to_lower()))
	check("he never gets past them", far > 60.0 and far < STOP_BEFORE, "%.1f m of %.0f" % [far, AuctionRoadChamber.CLAIM_S])
	if early == null:
		return
	var turned_from: float = _road_s(trail._player_pos)
	t = 0.0
	while t < 15.0 and early.call("turns_him"):
		await _frame(s)
		t += DT
		step_max = maxf(step_max, trail._player_pos.distance_to(before))
		before = trail._player_pos
	var facing: float = rad_to_deg(absf(angle_difference(trail._travel_yaw, AuctionRoadChamber.ROAD_YAW + PI)))
	check("his horse is brought round and led back the way he came", turned_from - _road_s(trail._player_pos) > 5.0 and facing < 15.0,
		"%.1f m back in %.1f s, %.0f deg off" % [turned_from - _road_s(trail._player_pos), t, facing])
	check("...ridden all the way, never moved by a jump", step_max < 0.6, "%.2f m in a frame" % step_max)
	check("...and he looks back up the road, with the reins again", absf(angle_difference(trail._look_yaw, AuctionRoadChamber.ROAD_YAW + PI)) < 0.6 and trail.has_player_control())
	# stubborn: straight back at them, then weaving from side to side
	var past: float = 0.0
	for i in 1200:
		var weave: float = 0.9 * sin(i * 0.05)
		trail._look_yaw = AuctionRoadChamber.ROAD_YAW + weave
		trail.set_move_input(Vector2(0, 1))
		await _frame(s)
		past = maxf(past, _road_s(trail._player_pos))
		wide = maxf(wide, absf((_on_road(trail._player_pos)).y))
	check("riding at them again, weaving, he still gets no further", past < STOP_BEFORE and wide < 7.0, "%.1f m, %.1f m off the crown" % [past, wide])
	# back to the trail
	t = 0.0
	while t < 60.0 and trail.get("_on_branch"):
		trail._look_yaw = AuctionRoadChamber.ROAD_YAW + PI
		trail.set_move_input(Vector2(0, 1))
		await _frame(s)
		t += DT
	check("he rides back onto the lake trail and on to the lake", not trail.get("_on_branch") and absf(trail._route_s - Ep2LakeRoad.FORK_S) < 25.0 and absf(trail._lane) < 4.0,
		"after %.0f s at %.0f m, lane %.1f" % [t, trail._route_s, trail._lane])
	var n: int = (early.get("said") as Array).size()
	trail._place_at_distance(Ep2LakeRoad.FORK_S - 5.0)
	t = 0.0
	while t < 45.0 and (early.get("said") as Array).size() == n:
		_ride_out(trail)
		await _frame(s)
		t += DT
	check("coming back too early he is told again", (early.get("said") as Array).size() > n)
	early.call("shoot", early.get("clerk"))
	await _frame(s)
	check("a claim man shot there drops and says no more", not early.call("holds_him") and (early.get("down") as Dictionary).size() == 1
		and not AudioManager.is_voice_playing())
	check("before the river battle the timber bar closes the road and no donkey cart stands there", _shown(trail._visuals, "RoadBar")
		and not _shown(trail._visuals, "ClaimWagon"))
	# the river battle is won: with the road room not even begun, the bar is gone and the man with the donkey stands there
	trail._place_at_distance(Ep2LakeRoad.FORK_S - 60.0)
	s.armory.mark_river_won()
	trail.set_move_input(Vector2.ZERO)                  # even standing still
	await _frame(s)
	await _frame(s)
	check("the river battle won opens the road at once, before its own room is built", trail.auction_fork_open and trail.get("early") != null)
	check("...the timber bar is gone and the farmer's donkey cart stands at the claim office", not _shown(trail._visuals, "RoadBar")
		and _shown(trail._visuals, "ClaimWagon"))
	var saved := Ep2ArmoryState.new()
	saved.restore(s.armory.snapshot())
	check("...and a save keeps it, whichever room it is made in", saved.river_won and s._river_done())
	var old: Dictionary = Ep2ArmoryState.new().snapshot()
	old.erase("river_won")
	old["trail_board_traded"] = true
	saved.restore(old)
	check("...and an older save with Rich's board in it has the road open too", saved.river_won)
	var road: Node = load("res://src/episode2/chamber/auction_road.tscn").instantiate()
	add_child(road)
	road.set_physics_process(false)
	road.setup(0, [], 0)
	var gap: bool = false
	for i in 200:
		trail.preview_road(road)
		gap = gap or not _shown(trail._visuals, "AuctionRoad")
		if trail.get("early") == null:
			break
	await get_tree().process_frame
	check("once the auction opens the real road takes its place with no frame of empty desert", trail.get("early") == null and not gap
		and trail._visuals.find_child("AuctionEarly", true, false) == null)
	check("...and the man he shot there lies dead on it", road.get("_clerk").dead)
	trail._place_at_distance(Ep2LakeRoad.FORK_S)
	trail._lane = trail._fork_side() * (LakeTrailChamber.FORK_TAKE + 0.5)
	check("...and the fork takes him to the auction", trail.on_auction_fork())
	road.queue_free()
	s.armory.river_won = false
	trail.river_done = false
	trail.auction_fork_open = false
	trail._lane = 0.0


func _on_road(p: Vector3) -> Vector2:
	var q: Vector3 = AuctionRoadChamber.from_trail(p)
	var yaw: float = AuctionRoadChamber.ROAD_YAW
	return Vector2(_road_s(p), q.dot(Vector3(cos(yaw), 0, -sin(yaw))))


func _back_into_the_wood(s: Ep2SessionRoot, trail: LakeTrailChamber) -> void:
	var woods: Node = s.world_routes.rooms.get("woods_quad", {}).get("node", null)
	check("the wood is in the world to ride back into", woods != null)
	if woods == null:
		return
	# the founder's picture: every trunk, crown and fern gone. Lose them all while the wood is parked
	var trees: Array = woods.get("_visuals").find_children("Forest*", "MultiMeshInstance3D", true, false)
	var had: Dictionary = {}
	var shared: int = 0
	var copies: Dictionary = {}
	for c in trail._visuals.find_children("Forest*", "MultiMeshInstance3D", true, false):
		copies[(c as MultiMeshInstance3D).multimesh.get_rid()] = true
	for m in trees:
		had[m] = m.multimesh.instance_count
		shared += 1 if copies.has(m.multimesh.get_rid()) else 0
		m.multimesh.instance_count = 0
		m.visible = false
	check("the trail's forest and the wood hold their trees apart (losing one cannot empty the other)", shared == 0 and not copies.is_empty(), "%d shared of %d" % [shared, trees.size()])
	trail._place_at_distance(0.0)
	trail._in_departure_area = true
	trail._player_pos = Vector3(15, 0, -70)
	var t: float = 0.0
	while t < 60.0 and s.get_active() == trail:
		trail._look_yaw = PI
		trail.set_move_input(Vector2(0, 1))
		await _frame(s)
		t += DT
	check("he rides back into the wood", s.get_active() == woods, s.world_routes.id_of(s.get_active()))
	var empty: int = 0
	var instances: int = 0
	for m in trees:
		instances += m.multimesh.instance_count
		if not m.is_visible_in_tree() or m.multimesh.instance_count != int(had[m]) or m.layers != 1:
			empty += 1
	check("every trunk, crown and fern is there again", empty == 0 and instances > 5000, "%d of %d pieces missing, %d plants" % [empty, trees.size(), instances])
	var t0: int = Time.get_ticks_usec()
	if woods.has_method("renew_forest"):
		woods.call("renew_forest")
	check("planting them afresh takes under 60 ms", Time.get_ticks_usec() - t0 < 60000, "%.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
