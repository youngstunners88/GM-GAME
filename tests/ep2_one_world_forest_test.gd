extends Node
## H2 (FIX THE SHIT 3, founder 2026-12-12, image h2): "I told you already that the world is one world and the path to the forest where Lil
## Blunt came from with Inferno must still be accessible and visible after Lil Blunt mounts."
## Found on the real session path: the wood is drawn on the town's horizon (and on the mounted trail's) only while the woods room is held
## in the world. Entered any other way than riding out of the wood - Continue, the dude preset the founder plays from - there was none:
## flat desert behind the stables on foot and in the saddle, and riding north ended at nothing. The session now builds the wood in the
## background whenever the town, or the trail carrying its streets, has none.
## Through the real session (the dude preset, the room's own step, Ep2WorldRoutes):
##  - in the town the wood is in the world and on the horizon, with its road;
##  - mounted at Dude's (E at the rail horse), the wood and its road are still on the horizon of the trail he rides, and the wood's edge
##    facing the town actually draws from there (it is 270 m away; its slices were culled at 240 m, on a straight run too);
##  - from the saddle he rides the quad road back into the wood within 60 s, arriving as a revisit (no Inferno, no opening scene);
##  - and rides back out onto the trail;
##  - the wood built for the world leaves out its own copy of the town (4.4 s of build in the street he stands in).
## Run: godot --headless --path . res://tests/ep2_one_world_forest_test.tscn -> "EP2_ONE_WORLD_FOREST: N checks, 0 FAIL"
const DT := 1.0 / 30.0

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _frame(s: Ep2SessionRoot) -> void:
	var a: Node = s.get_active()
	if a != null:
		a.set_physics_process(false)
	s.step(DT)
	s.world_routes.tick(s, DT)
	await get_tree().process_frame


func _room(s: Ep2SessionRoot) -> String:
	return s.world_routes.id_of(s.get_active())


func _ready() -> void:
	print("EP2_ONE_WORLD_FOREST: the wood behind Dude's, on foot and in the saddle")
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	# a clean armory first: CI runs every gate on one shared save, where an earlier gate had shot all six ridge men (armory.corpses),
	# and the playtest preset keeps what the save holds
	s.armory.restore(Ep2ArmoryState.new().snapshot())
	s.start_playtest(Ep2Playtest.PRESET)
	var town: GoldTownChamber = s.get_active() as GoldTownChamber
	for i in 30:
		await _frame(s)
	var horizon: Node3D = town._visuals.get_node_or_null(Ep2WoodsHorizon.NAME) as Node3D
	check("in the town (entered without riding out of the wood) the wood is in the world", s.world_routes.rooms.has("woods_quad"))
	check("...and on the town's horizon with its road back", horizon != null and Ep2WoodsHorizon.road(town._visuals) != null and town.woods_return_open())
	var woods: Node = s.world_routes.rooms.get("woods_quad", {}).get("node", null)
	check("the wood built for the world leaves out its own copy of the town", woods != null and bool(woods.get("world_backdrop")))
	# Dude sold him the horse; E at the rail horse
	town._horse_bought = true
	town._advance_to(GoldTownChamber.Beat.GEARED)
	for i in 60:
		await _frame(s)
	var horse: Node3D = town._stable_yard.horses[Ep2StableYard.RAIL]
	var at: Vector3 = Ep2ShotLine.relative(horse, town).origin
	at.y = 0.0
	town._player_pos = at + Vector3(1.4, 0, 0)
	for i in 3600:                                     # Dude finishes what he is saying first
		if not town._stable_yard.conversation_active(): break
		town._stable_yard._tick_conversation(1.0 / 30.0, false)
	for i in 1800:                                     # and carries the saddle to him
		if not town._stable_yard.sale.coming(): break
		await _frame(s)
	await _frame(s)
	check("Dude's rail offers the mount", town.can_mount_departure())
	var town_wood: Node = town._visuals.get_node_or_null(Ep2WoodsHorizon.NAME)
	town.start_rig()
	var t: float = 0.0
	while t < 20.0 and s.get_active() == town:
		await _frame(s)
		t += DT
	var trail: LakeTrailChamber = s.get_active() as LakeTrailChamber
	for i in 30:
		await _frame(s)
	check("he mounts and rides off on the trail", trail != null and trail.is_mounted(), _room(s))
	if trail == null:
		_done()
		return
	var road: MeshInstance3D = Ep2WoodsHorizon.road(trail._visuals)
	# K3 (founder 2026-12-15, "the scene changes" at the mount): the forest he saw from Dude's IS the one he rides under, not a second copy with more in it
	var trail_wood: Node = trail._visuals.get_node_or_null(Ep2WoodsHorizon.NAME)
	check("K3: the trail keeps the town's own forest across the mount (same node, no forest floor added)", town_wood != null and trail_wood == town_wood
		and trail_wood.get_node_or_null("ForestFloor") == null, "town %s trail %s" % [town_wood, trail_wood])
	check("in the saddle the wood and its road are still on the horizon, where they stood", road != null and road.is_visible_in_tree()
		and trail._visuals.get_node(Ep2WoodsHorizon.NAME).position.is_equal_approx(-GoldTownChamber.DEPART_HORSE))
	# the wood's edge that faces the town is 270 m from Dude's rail: its slices must not be culled at that distance (they were, at 240 m)
	var edge: int = 0
	var culled: Array = []
	for g in trail._visuals.get_node(Ep2WoodsHorizon.NAME).get_children():
		if g is GeometryInstance3D and String(g.name).begins_with("Forest"):
			var gi3: GeometryInstance3D = g
			if Ep2WoodsHorizon.slice_far_z(String(gi3.name)) >= Ep2WoodsHorizon.EDGE_Z:
				edge += 1
				if gi3.visibility_range_end > 0.0 and gi3.visibility_range_end < 300.0:
					culled.append("%s %.0f m" % [gi3.name, gi3.visibility_range_end])
	check("the wood's edge facing the town draws from Dude's (none of its slices culled at the 270 m from the rail)", edge >= 8 and culled.is_empty(),
		"%d edge slices, culled: %s" % [edge, culled])
	# ride the quad road north: past the stables' east side, up the road, into the wood
	var goals: Array = [Vector3(22, 0, -10), Vector3(22, 0, -40), Vector3(15, 0, -120)]
	var gi: int = 0
	t = 0.0
	while t < 60.0 and s.get_active() == trail:
		var p: Vector3 = trail.get_player_position()
		var g: Vector3 = goals[gi]
		if Vector2(g.x - p.x, g.z - p.z).length() < 3.0 and gi < goals.size() - 1:
			gi += 1
		trail._look_yaw = atan2(g.x - p.x, g.z - p.z)
		trail.set_move_input(Vector2(0, 1))
		await _frame(s)
		t += DT
	var w: Node = s.get_active()
	check("from the saddle he rides the quad road back into the wood within 60 s", _room(s) == "woods_quad", "%s at %s after %.0f s" % [_room(s), w.get_player_position(), t])
	if _room(s) == "woods_quad":
		for i in 30:
			await _frame(s)
		var bull_seen: bool = w._bull != null and (w._bull as Node3D).is_visible_in_tree()
		check("he arrives as a revisit: no Inferno, no opening scene, still in the saddle", w._world_revisit and not bull_seen and s.world_routes.mounted,
			"revisit %s, Inferno shown %s, mounted %s" % [w._world_revisit, bull_seen, s.world_routes.mounted])
		t = 0.0
		while t < 40.0 and s.get_active() == w:
			w._look_yaw = 0.0
			w.set_move_input(Vector2(0, 1))
			await _frame(s)
			t += DT
		check("...and rides back out of the wood onto the trail", _room(s) == "lake_trail", _room(s))
	_done()


func _done() -> void:
	print("EP2_ONE_WORLD_FOREST: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
