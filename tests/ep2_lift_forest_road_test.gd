extends Node
## Gate for the founder's 2026-11-29 lift -> forest -> quad -> road / horses reliability pass (run doc
## docs/episode2-quality/lift-forest-road-20261129/README.md). One section per founder item:
##   1 nothing floats over the lift shaft      2 the light into the wood is one continuous blend
##   3 rocks + fallen snags are solid, jumpable, and never on the quad road
##   4 fern rustle scales with speed and reaches the bears; sight locks only close + in front; smell investigates
##   5 the road back into the wood stays drawn and walkable from town; another horse can still be picked after paying
##   6 the ride starts with the rail horse's own heading (no ~180 degree snap) and turns at a horse's pace
##   7 a section's song always crossfades in under the one playing (never a cut), and a revisit never restarts it
## Run: godot --headless res://tests/ep2_lift_forest_road_test.tscn
var failures := 0
var checks := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", label, ("  (" + detail + ")") if detail != "" else ""])
	if not ok:
		failures += 1


func advance(c: Node, seconds: float) -> void:
	for i in int(seconds * 60.0):
		c.step(1.0 / 60.0)


func _ready() -> void:
	await get_tree().process_frame
	var lift: MineLiftChamber = load("res://src/episode2/chamber/mine_lift.tscn").instantiate()
	add_child(lift)
	lift.setup()
	var wood: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(wood)
	wood.setup()
	wood.debug_invulnerable = true
	_item1_shaft(lift, wood)
	_item2_light(lift)
	lift.queue_free()
	_item3_obstacles(wood)
	_item4_senses(wood)
	await _item7_music(wood)
	await _item6_mount()
	await _item5_return(wood)
	print("EP2_LIFT_FOREST_ROAD: %d checks, %d failed" % [checks, failures])
	get_tree().quit(failures)


# --- 1 ---------------------------------------------------------------------------------------------------------------
func _item1_shaft(lift: MineLiftChamber, wood: WoodsQuadChamber) -> void:
	print("-- 1 lift shaft: nothing floats")
	# Headless has no rendering server data (MultiMesh instance transforms read back as identity), so this reads the placement
	# records the builder keeps: ferns (_fern_cells), snags + rocks (_obstacles), trees (_tree_grid) - for a fresh vista build.
	var src: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.gd").new()
	var vista: Node3D = src.build_surface_vista()
	check("the lift really has its surface vista", lift._visuals.get_node_or_null("SurfaceWoods") != null and vista != null)
	var pts: Array = _placements(src)
	var floating: int = 0
	for q in pts:
		var o: Vector2 = q[0]
		var r: float = q[1]
		# the shaft footprint in wood coordinates (lift +-SHAFT_HALF, shifted by SURFACE_OFFSET.z), grown by the thing's own size
		if absf(o.x) < MineLiftChamber.SHAFT_HALF + r and o.y > -MineLiftChamber.SHAFT_HALF - MineLiftChamber.SURFACE_OFFSET.z - r \
				and o.y < MineLiftChamber.SHAFT_HALF - MineLiftChamber.SURFACE_OFFSET.z + r:
			floating += 1
	check("no fern, snag, rock or tree of the surface vista stands over the open shaft", floating == 0 and pts.size() > 100, "%d over the shaft of %d" % [floating, pts.size()])
	var wpts: Array = _placements(wood, false).filter(func(q: Array) -> bool:
		return not Ep2WoodsRim.FOOT_BOULDERS.any(func(b: Array) -> bool: return (q[0] as Vector2).distance_to(Vector2(b[0], b[1])) < 0.01))
	var vpts: Array = _placements(src, false)
	check("the vista and the wood place the first slices' ferns, snags and rocks identically (no pop at the doorway)", _near_count(vpts, 60.0) == _near_count(wpts, 60.0) and _near_count(vpts, 60.0) > 50,
		"%d vs %d" % [_near_count(vpts, 60.0), _near_count(wpts, 60.0)])
	var hill: int = 0
	for q in wpts:
		var o2: Vector2 = q[0]
		if absf(o2.x) < WoodsQuadChamber.HILL_HALF_X and o2.y < WoodsQuadChamber.HILL_FACE_Z and o2.y > Ep2WoodsRim.HOUSE_Z0:
			hill += 1
	check("no fern, snag or rock is planted inside the adit's rock hill in the wood either (trees on the hill stay)", hill == 0, str(hill))
	vista.free()
	src.free()


## Every placed fern / snag / rock (and tree, unless `trees` is false) of a woods builder as [Vector2 (x, z), radius].
func _placements(w: WoodsQuadChamber, trees: bool = true) -> Array:
	var out: Array = []
	for cell in w._fern_cells.values():
		for f in cell:
			out.append([Vector2(float(f[0]), float(f[1])), float(f[2])])
	var seen: Dictionary = {}
	for cell in w._obstacles._cells.values():
		for o in cell:
			if seen.has(o): continue
			seen[o] = true
			var a: Vector2 = o[0]
			var b: Vector2 = o[1]
			out.append([a, float(o[2])])
			out.append([b, float(o[2])])
	if trees:
		for cell in w._tree_grid.values():
			for t in cell:
				out.append([t[0], float(t[1])])
	return out


func _near_count(pts: Array, z_max: float) -> int:
	var n: int = 0
	for q in pts:
		if (q[0] as Vector2).y < z_max and (q[0] as Vector2).y > Ep2WoodsRim.FLOOR_Z: n += 1      # the cliff edge behind the building has its own rocks
	return n


# --- 2 ---------------------------------------------------------------------------------------------------------------
func _item2_light(lift: MineLiftChamber) -> void:
	print("-- 2 light into the wood")
	var top: float = MineLiftChamber.TOP_Y
	lift._cage_y = top - MineLiftChamber.SURFACE_BLEND_M - 1.0
	lift._surface_light()
	var mine_env: Environment = lift._env_node.environment
	check("down the shaft it is the mine's own light", mine_env == lift._mine_environment and lift._sun.visible and not lift._surface_sun.visible)
	var sun_rot: Vector3 = lift._sun.rotation
	var day_rot: Vector3 = lift._surface_sun.rotation
	var prev: float = mine_env.tonemap_exposure
	var prev_amb: float = mine_env.ambient_light_energy
	var worst_exp: float = 0.0
	var worst_amb: float = 0.0
	var mid_ok := false
	var y: float = top - MineLiftChamber.SURFACE_BLEND_M - 0.5
	while y <= top + 0.01:
		lift._cage_y = y
		lift._surface_light()
		var env: Environment = lift._env_node.environment
		worst_exp = maxf(worst_exp, absf(env.tonemap_exposure - prev))
		worst_amb = maxf(worst_amb, absf(env.ambient_light_energy - prev_amb))
		prev = env.tonemap_exposure
		prev_amb = env.ambient_light_energy
		if absf(y - (top - MineLiftChamber.SURFACE_BLEND_M * 0.5)) < 0.03:
			mid_ok = lift._sun.visible and lift._surface_sun.visible and env.tonemap_exposure < mine_env.tonemap_exposure \
				and env.tonemap_exposure > lift._surface_environment.tonemap_exposure
		y += 0.05
	check("half way up the blend both suns are lit and the grade is between the two", mid_ok)
	check("climbing 5 cm never jumps the exposure by more than 0.02 (was 0.50 in one frame)", worst_exp < 0.02, "%.4f" % worst_exp)
	check("...nor the ambient light by more than 0.01", worst_amb < 0.01, "%.4f" % worst_amb)
	check("neither sun changes direction (no sliding shadows)", lift._sun.rotation.is_equal_approx(sun_rot) and lift._surface_sun.rotation.is_equal_approx(day_rot))
	check("at the top it is exactly the wood's daylight (the hand-over is invisible)",
		lift._env_node.environment == lift._surface_environment and not lift._sun.visible and is_equal_approx(lift.surface_light_k(), 1.0))


# --- 3 ---------------------------------------------------------------------------------------------------------------
func _item3_obstacles(wood: WoodsQuadChamber) -> void:
	print("-- 3 rocks and fallen logs")
	var obs: Ep2GroundObstacles = wood._obstacles
	var logs: int = 0
	var drawn_snags: int = 0
	var on_road: int = 0
	var a_log: Array = []
	var a_rock: Array = []
	var road_c: Dictionary = Ep2GroundObstacles.corridor(wood._ride_pts)
	for cell in obs._cells.values():
		for o in cell:
			if (o[0] as Vector2) != (o[1] as Vector2):
				if a_log.is_empty() and float(o[3]) > 0.7: a_log = o
			elif a_rock.is_empty() and float(o[3]) > 0.9 and float(o[2]) > 0.6:
				a_rock = o
			if Ep2GroundObstacles.crosses(o[0], o[1], o[2], road_c, WoodsQuadChamber.ROAD_HALF):
				on_road += 1
	for mmi in wood._visuals.find_children("*", "MultiMeshInstance3D", true, false):
		if (mmi as MultiMeshInstance3D).multimesh.mesh == wood._kit_meshes.get("Snag"):
			drawn_snags += (mmi as MultiMeshInstance3D).multimesh.instance_count
	for cell in obs._cells.values():
		for o in cell:
			if (o[0] as Vector2) != (o[1] as Vector2): logs += 1
	check("every snag drawn in the wood is a solid log", drawn_snags > 0 and logs >= drawn_snags, "%d drawn, %d log cells" % [drawn_snags, logs])
	check("no rock or fallen snag lies on the quad's road (the quad never drives through one)", on_road == 0, str(on_road))
	check("a log and a rock were found to test against", not a_log.is_empty() and not a_rock.is_empty())
	if a_log.is_empty() or a_rock.is_empty():
		return
	# walk straight at the log's middle from the side: he stops at its side
	var c: Vector2 = ((a_log[0] as Vector2) + (a_log[1] as Vector2)) * 0.5
	var along: Vector2 = ((a_log[1] as Vector2) - (a_log[0] as Vector2)).normalized()
	var side := Vector2(-along.y, along.x)
	var from := Vector3(c.x + side.x * 2.0, 0.0, c.y + side.y * 2.0)
	var into := Vector3(c.x, 0.0, c.y)
	var held: Vector3 = obs.resolve(from, into)
	check("walking into a fallen log he stops at its side", Vector2(held.x, held.z).distance_to(c) >= float(a_log[2]) + Ep2GroundObstacles.FOOT_R - 0.01)
	var over: Vector3 = obs.resolve(Vector3(from.x, float(a_log[3]) + 0.05, from.z), Vector3(into.x, float(a_log[3]) + 0.05, into.z))
	check("in the air above it he passes over", Vector2(over.x, over.z).distance_to(c) < 0.01)
	check("standing on top of it he stands on it", is_equal_approx(obs.ground_at(Vector3(c.x, float(a_log[3]), c.y)), float(a_log[3])))
	check("one step off its end he is back on the forest floor", obs.ground_at(Vector3(c.x + side.x * 3.0, 0.0, c.y + side.y * 3.0)) == 0.0)
	# the real room: run at a rock for a second, then jump onto / over a low log
	var rc: Vector2 = a_rock[0]
	wood._riding = false
	wood._glide = {}
	wood._show_active = false
	wood._player_pos = Vector3(rc.x - float(a_rock[2]) - 1.6, 0.0, rc.y)
	wood._ground_y = 0.0
	wood._vel_y = 0.0
	wood._look_yaw = PI * 0.5                       # facing +x, at the rock
	wood.set_move_input(Vector2(0.0, 1.0), true)
	var deepest: float = 99.0
	for i in 60:
		wood.step(1.0 / 60.0)
		deepest = minf(deepest, Vector2(wood._player_pos.x, wood._player_pos.z).distance_to(rc))
	wood.set_move_input(Vector2.ZERO)
	check("running at a boulder in the real wood he never gets inside it", deepest >= float(a_rock[2]) + Ep2GroundObstacles.FOOT_R - 0.05,
		"closest %.2f vs %.2f" % [deepest, float(a_rock[2]) + Ep2GroundObstacles.FOOT_R])


# --- 4 ---------------------------------------------------------------------------------------------------------------
func _item4_senses(wood: WoodsQuadChamber) -> void:
	print("-- 4 rustle, sight, smell")
	var fern: Array = []
	for cell in wood._fern_cells.values():
		for f in cell:
			if float(f[2]) > 0.5 and float(f[1]) > 30.0:
				fern = f
				break
		if not fern.is_empty():
			break
	check("the wood knows where its ferns are", not fern.is_empty() and wood._fern_cells.size() > 50)
	if fern.is_empty():
		return
	var at := Vector3(float(fern[0]), 0.0, float(fern[1]))
	check("standing in a fern is found as a fern", not wood.fern_at(at).is_empty())
	var bears: Array = wood.get_bears("scout")
	var br: Ep2BearBrain = bears[0]
	var heard: Array = []
	for run in [false, true]:
		br.aware = Ep2BearBrain.Aware.UNAWARE
		br.suspicion = 0.0
		br.p["routine"] = "patrol"
		br.actor.position = at + Vector3(13.0, 0.0, 0.0)
		br.actor.visible = true
		wood._player_pos = at
		wood._in_fern = false
		wood._rustle_cd = 0.0
		wood._moving = true
		wood._run_input = run
		var n0: int = wood.rustle_count()
		wood._tick_rustle(1.0 / 60.0)
		heard.append([wood.rustle_count() > n0, br.aware != Ep2BearBrain.Aware.UNAWARE, wood._last_rustle_m])
	wood._run_input = false
	wood._moving = false
	check("walking through a fern rustles it", bool(heard[0][0]))
	check("a careful walk through the ferns is not heard 13 m off (even by sharp ears)", not bool(heard[0][1]))
	# FIX THE SHIT 2 G9 (founder 2026-12-09: "bears should be alerted by the noise in the grass"): a run he hears is ALERT, not a look
	check("a run through them is heard: the bear is ALERT ('!') on that frame", bool(heard[1][1]) and br.aware == Ep2BearBrain.Aware.ALERT, str(br.aware))
	check("running through the ferns carries much further than walking", float(heard[1][2]) > float(heard[0][2]) * 2.0,
		"walk %.1f m, run %.1f m" % [float(heard[0][2]), float(heard[1][2])])
	# sight: far but dead ahead -> investigate only; close + in front -> lock; close but at the edge of his view -> investigate
	var cases: Array = [["18 m away, dead ahead", 18.0, 0.0, false], ["5 m away, dead ahead", 5.0, 0.0, true], ["6 m away, 50 degrees off", 6.0, 50.0, false]]
	for cs in cases:
		br.aware = Ep2BearBrain.Aware.UNAWARE
		br.suspicion = 0.0
		br._roared = true
		br.p["sight"] = 24.0
		br.p["fov"] = 120.0
		br.actor.position = Vector3(0.0, 0.0, 300.0)
		br.actor.facing = 0.0
		var ang: float = deg_to_rad(float(cs[2]))
		var pl: Vector3 = br.actor.position + Vector3(sin(ang), 0.0, cos(ang)) * float(cs[1])
		for i in 60:
			br.actor.facing = 0.0                     # he keeps looking the same way (the test holds the angle)
			br.look(pl, 1.0, false, 0.2)
		var locked: bool = br.aware == Ep2BearBrain.Aware.ALERT
		check("sight %s: %s" % [cs[0], "locks on ('!')" if cs[3] else "never locks, only '?'"], locked == bool(cs[3]),
			"%s, meter %.2f" % [br.awareness_name(), br.suspicion])
	# smell: downwind -> investigates, upwind -> nothing; never a lock
	var wind: Vector3 = WoodsQuadChamber.WIND_DIR.normalized()
	for down in [true, false]:
		br.aware = Ep2BearBrain.Aware.UNAWARE
		br.scent = 0.0
		var pl2 := Vector3(0.0, 0.0, 300.0)
		br.actor.position = pl2 + wind * (5.0 if down else -5.0)
		for i in 30:
			br.smell(pl2, wind, 0.2)
		var noticed: bool = br.aware != Ep2BearBrain.Aware.UNAWARE
		check("smell %s 5 m: %s" % ["downwind" if down else "upwind", "he catches the scent and comes to look" if down else "nothing"],
			noticed == down and br.aware != Ep2BearBrain.Aware.ALERT, br.awareness_name())


# --- 6 ---------------------------------------------------------------------------------------------------------------
func _item6_mount() -> void:
	print("-- 6 mount facing")
	var trail: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate()
	add_child(trail)
	trail.set_physics_process(false)
	trail.handoff = {"yaw": 0.4, "pitch": -0.05, "horse": true, "horse_index": Ep2StableYard.RAIL}
	trail.setup(0, [], 0)
	await get_tree().process_frame
	var rail_yaw: float = float(Ep2StableYard.HORSES[Ep2StableYard.RAIL][1]) + Ep2StableYard.HORSE_FORWARD_YAW
	var route_yaw: float = float(trail._route_sample(0.0)[1])
	check("the rail horse and the road really point different ways (the old snap was this angle)",
		absf(angle_difference(rail_yaw, route_yaw)) > 1.5, "%.0f deg" % rad_to_deg(absf(angle_difference(rail_yaw, route_yaw))))
	check("the ride starts with the horse facing the way it stood at the rail", absf(angle_difference(trail._travel_yaw, rail_yaw)) < 0.02,
		"travel %.2f rail %.2f" % [trail._travel_yaw, rail_yaw])
	trail._update_horse(0.0)
	check("the horse under him is turned that way too", absf(angle_difference(trail.get_horse_node().rotation.y, rail_yaw)) < 0.02)
	check("his gaze is the one he mounted with", absf(angle_difference(trail._look_yaw, 0.4)) < 0.02)
	var y0: float = trail._travel_yaw
	advance(trail, 0.5)
	check("sitting still she does not turn", absf(angle_difference(trail._travel_yaw, y0)) < 0.001)
	trail._look_yaw = route_yaw
	trail.set_move_input(Vector2(0.0, 1.0))
	var worst: float = 0.0
	var prev: float = trail._travel_yaw
	for i in 60:
		trail.step(1.0 / 60.0)
		worst = maxf(worst, absf(angle_difference(prev, trail._travel_yaw)))
		prev = trail._travel_yaw
	trail.set_move_input(Vector2.ZERO)
	check("riding off she turns at a horse's pace (never more than HORSE_TURN_RATE per second)",
		worst <= LakeTrailChamber.HORSE_TURN_RATE / 60.0 + 0.001, "%.3f rad/frame" % worst)
	trail.queue_free()


# --- 7 ---------------------------------------------------------------------------------------------------------------
func _item7_music(wood: WoodsQuadChamber) -> void:
	print("-- 7 section music")
	var am: Node = get_node_or_null("/root/AudioManager")
	if am == null:
		check("AudioManager present", false)
		return
	am.crossfade_music(MineLiftChamber.MUSIC, 0.5)
	await get_tree().create_timer(0.7).timeout
	var old: AudioStreamPlayer = am.current_music_player
	check("the lift's song is playing", old != null and old.playing)
	check("the same song again does not restart it", not Ep2SectionMusic.enter(wood, MineLiftChamber.MUSIC) and am.current_music_player == old)
	wood._mount()
	var fresh: AudioStreamPlayer = am.current_music_player
	check("mounting the quad brings Deep Mining 3 in as a NEW deck...", fresh != null and fresh != old and fresh.stream != null and fresh.stream.resource_path == WoodsQuadChamber.MUSIC)
	await get_tree().create_timer(1.2).timeout
	check("...while the lift's song is still fading out under it (a crossfade, not a cut)", is_instance_valid(old) and old.playing and old.volume_db > -30.0,
		"%.1f dB" % (old.volume_db if is_instance_valid(old) else -999.0))
	await get_tree().create_timer(WoodsQuadChamber.QUAD_MUSIC_FADE).timeout
	check("...and is gone when the blend is done", not is_instance_valid(old) or not old.playing)
	wood._riding = false
	if wood._engine != null:
		wood._engine.stop()


# --- 5 ---------------------------------------------------------------------------------------------------------------
func _item5_return(wood: WoodsQuadChamber) -> void:
	print("-- 5 the road back into the wood")
	var session := Ep2SessionRoot.new()
	add_child(session)
	session.set_process(false)
	wood.get_parent().remove_child(wood)
	session.add_child(wood)
	session.world_routes.park(session, wood)
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	session.add_child(town)
	town.setup()
	town.set_physics_process(false)
	var shut: Vector3 = town._collide(Vector3(0.0, 0.0, 1140.0))
	check("before the wood is kept, the town still ends at the ranch", shut.z >= Ep2StableYard.PADDOCK.position.y - 2.01)
	town.open_woods_return(session.world_routes.rooms.woods_quad.node)
	var road: MeshInstance3D = Ep2WoodsHorizon.road(town._visuals)
	check("the town draws the wood's road north of the ranch (it does not end at the yard)", road != null and road.is_visible_in_tree())
	check("...and the forest the road runs into", town._visuals.get_node(Ep2WoodsHorizon.NAME).get_child_count() >= 4)
	var open: Vector3 = town._collide(Vector3(0.0, 0.0, 1140.0))
	check("the town lets him walk up to the line where the wood takes over", open.z < GoldTownChamber.WOODS_LINE_Z)
	# walk it in the real session: town -> wood on foot, and back
	town._beat = town.Beat.GEARED
	town._horse_bought = true
	town._show_active = false
	town._hold = 0.0
	town._running = true
	town._resolved = false
	session._active = town
	session._mode = session.Mode.CHAMBER
	session._chain_id = "gold_town"
	town._player_pos = Vector3(-4.0, 0.0, GoldTownChamber.WOODS_LINE_Z + 1.5)
	town._look_yaw = PI                       # facing -z, toward the wood
	town.set_move_input(Vector2(0.0, 1.0))
	var into_wood := false
	for i in 240:
		session._active.step(1.0 / 60.0)
		session.world_routes.tick(session, 1.0 / 60.0)
		if session._active is WoodsQuadChamber:
			into_wood = true
			break
	check("walking north out of town he is in the real wood again", into_wood)
	if into_wood:
		var w: WoodsQuadChamber = session._active
		check("...free to roam it (not a replayed sneak)", w._world_revisit and not w._riding)
		w._look_yaw = 0.0
		w.set_move_input(Vector2(0.0, 1.0))
		var back := false
		for i in 600:
			session._active.step(1.0 / 60.0)
			session.world_routes.tick(session, 1.0 / 60.0)
			if session._active is GoldTownChamber:
				back = true
				break
		check("...and walking south again brings him back to the town", back)
		if back:
			var t2: GoldTownChamber = session._active
			check("bought but not yet ridden out: the departure is still there (he can mount at the rail)", not t2._world_revisit and t2._beat == t2.Beat.GEARED)
			check("the road north is still drawn when he comes back", Ep2WoodsHorizon.road(t2._visuals) != null)
	# any horse, even after paying
	var yard: Ep2StableYard = town._stable_yard
	# FIX THE SHIT 2 G7 (founder 2026-12-09): no choose step - after paying, E beside ANY horse for sale mounts that horse.
	var any_ok: bool = yard != null and yard.horses.size() > 2
	if any_ok:
		for hi in [1, yard.horses.size() - 1]:
			var hp: Vector3 = Ep2ShotLine.relative(yard.horses[hi], town).origin + Vector3(1.2, 0.0, 0.0)
			if yard.mount_candidate(hp) != hi:
				any_ok = false
	check("after paying he may mount any horse for sale where it stands (no choose step)", any_ok)
	session.queue_free()
