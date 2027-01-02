extends Node
## The dead are fetched and buried, and their blood stays: godot --headless --path . res://tests/ep2_burials_test.tscn -- only=<town|yard|duel|road>
## With no option it runs all four.

const DT := 0.1
var checks: int = 0
var failed: int = 0
var session: Ep2SessionRoot
var town: GoldTownChamber
var law: Ep2TownLaw
var dead: Ep2BurialDetail


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok:
		failed += 1
	print("%s %s%s" % ["ok   " if ok else "FAIL ", label, "" if detail == "" else "  (%s)" % detail])


func _ready() -> void:
	var guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	var only: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
	GameManager.town_people_state = {}
	if only in ["", "town"]: await _town()
	if only in ["", "yard"]: await _yard()
	if only in ["", "duel"]: await _duel()
	if only in ["", "road"]: await _road()
	guard = null
	print("EP2_BURIALS%s: %d checks, %d FAIL" % ["" if only == "" else " " + only, checks, failed])
	get_tree().quit(1 if failed else 0)


func _enter(room: String) -> Node:
	if session == null:
		session = Ep2SessionRoot.new()
		add_child(session)
		dead = session.burials
	session.set_process(false)
	session.set_physics_process(false)
	session._mode = session.Mode.CHAMBER
	session._chain_id = room
	session._enter_chamber_chained(0)
	session._active.set_process(false)
	session._active.set_physics_process(false)
	return session._active


func _new_town() -> void:
	town = _enter("gold_town")
	law = town.get_town_law()
	town._beat = town.Beat.ARMORY
	town._player_pos = Vector3(2.0, 0.0, 1392.0)
	for i in 3:
		await get_tree().process_frame


func _close() -> void:
	session.free()
	session = null
	town = null


func _run(until: Callable, most: float = 900.0) -> float:
	var n: float = 0.0
	while n < most and not until.call():
		dead.tick(session, DT)
		n += DT
	return n


func _pools(root: Node) -> Array:
	return root.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool:
		var q: QuadMesh = (n as MeshInstance3D).mesh as QuadMesh
		var m: StandardMaterial3D = (n as MeshInstance3D).material_override as StandardMaterial3D
		return q != null and q.size == Vector2(2.0, 2.0) and m != null and m.albedo_texture == Ep2BloodFx._splat and (n as Node3D).is_visible_in_tree())


func _stand(id: String, p: Vector3) -> Ep2TownFolk:
	var folk: Ep2TownFolk = town.get_people().person(id).folk
	folk.stop()
	folk.use_height = false
	folk.place(p)
	folk.step(0.01)
	return folk


func _shoot_at(p: Vector3) -> Dictionary:
	var eye: Vector3 = p + Vector3(0.0, 0.1, -3.5)
	return law.player_shot(eye, (p - eye).normalized())


func _json(v: Variant) -> Variant:
	return JSON.parse_string(JSON.stringify(v))


# ---------------------------------------------------------------- two townspeople
func _town() -> void:
	print("-- two people shot in the street")
	await _new_town()
	var reports: Array = []
	town.person_died.connect(func(who: String, _b: Node3D, _l: bool) -> void: reports.append(who))
	var a: Ep2TownFolk = _stand("rancher", Vector3(1.5, 0.0, 1427.0))
	var b: Ep2TownFolk = _stand("clerk", Vector3(-1.5, 0.0, 1421.0))
	_shoot_at(a.position + Vector3.UP * 1.1)
	_shoot_at(b.position + Vector3.UP * 1.1)
	check("both are reported once each", reports == ["town_rancher", "town_clerk"] and dead.ledger.size() == 2, str(reports))
	check("the shooting still brings the Sheriff", law.is_arrest_active())
	for i in 30:
		a.step(0.1)
		b.step(0.1)
	await get_tree().process_frame
	check("a round into a body is still a round into a body", law.trace(a.position + Vector3(-0.3, 4.0, 0.0), Vector3(0.3, -3.75, 0.0) + _along(a) * 0.9).get("kind") == "corpse" and dead.ledger.size() == 2)
	var blood: int = _pools(town).size()
	check("each lies in his own blood", blood >= 2, "%d pools" % blood)
	_run(func() -> bool: return false, 30.0)
	check("nobody fetches them while the Sheriff is at it", dead.phase == "home" and a.visible and b.visible, law.law_state)
	law._enter_cell()
	check("the undertaker, his man and one cart are there", dead.men.size() == 2 and dead.cart != null)
	_run(func() -> bool: return false, 0.5)
	var man: Node3D = dead.men[0]
	var from: Vector3 = man.position + dead.cart_xform().basis.x * 3.0 + Vector3.UP * 1.3
	var struck: Dictionary = law.trace(from, (man.position + Vector3.UP * 1.1 - from).normalized())
	check("a round at the undertaker is a round at a man, and the law's business", struck.get("id") == "undertaker" and struck.get("kind") == "story", str(struck.get("kind")))
	law._set_state("idle")
	town._player_pos = dead.cart_xform() * Vector3(0.1, 0.0, -1.0)
	_run(func() -> bool: return false, 0.5)
	var me: Vector3 = dead.cart_xform().affine_inverse() * town._player_pos
	check("nobody stands inside their cart", absf(me.x) > 1.0 or me.z < -2.9 or me.z > 2.6, str(me))
	town._player_pos = Vector3(2.0, 0.0, 1392.0)
	law._enter_cell()
	_run(func() -> bool: return dead.phase == "collect")
	check("one goes out for the nearer of them once he is locked up", dead.phase == "collect" and dead.target == "town_rancher", "%s %s" % [dead.phase, dead.target])
	check("...and no wall is in the way of it", _clear(dead.way), str(dead.way.size()))
	_run(func() -> bool: return dead.t > float(dead._steps()[1]) + 2.0)
	check("he lies there until the canvas is over him", a.visible and dead.entry("town_rancher").stage == "down")
	var under: Vector3 = dead._bundles["town_rancher"].position
	var sk: Skeleton3D = a.model.find_children("*", "Skeleton3D", true, false)[0]
	var hips: Vector3 = Vector3.ZERO
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).to_lower().ends_with("hips"):
			hips = sk.global_transform * sk.get_bone_global_pose(i).origin
	check("...which is drawn over him, not beside him", Vector2(under.x - hips.x, under.z - hips.z).length() < 1.3 and absf((under - hips).dot(Vector3(cos(dead.entry("town_rancher").yaw), 0.0, -sin(dead.entry("town_rancher").yaw)))) < 0.2,
		"%.2f m" % Vector2(under.x - hips.x, under.z - hips.z).length())
	# saved in the middle of the pick-up
	var mid: Dictionary = dead.snapshot()
	var twin := Ep2BurialDetail.new()
	twin.restore(_json(mid))
	check("a save at the pick-up resumes at the pick-up", twin.phase == "collect" and twin.target == dead.target and absf(twin.t - dead.t) < 0.001
		and twin.cart_xform().origin.distance_to(dead.cart_xform().origin) < 0.01 and twin.ledger.size() == 2, "%s %.1f" % [twin.phase, twin.t])
	_run(func() -> bool: return dead.entry("town_rancher").stage != "down")
	var spot: Vector3 = a.position + _along(a) * 0.9
	check("then he is gone from the street, and no round finds him there", not a.visible and law.trace(spot + Vector3(0.0, 4.0, 0.3), Vector3(0.0, -1.0, -0.06).normalized()).get("kind") != "corpse")
	check("...and his blood is not", _pools(town).size() == blood)
	_run(func() -> bool: return dead.count("aboard") == 2)
	check("they go on for the other on the same trip", dead.count("aboard") == 2 and dead.phase == "out", "%s" % dead.phase)
	# the release goes on round them
	law._cell_t = law.CELL_SECONDS
	law.step(0.01)
	for i in 400:
		law.step(0.1)
	check("Lil Blunt serves his time and is let go", law.law_state == "idle" and law.release_count == 1, law.law_state)
	# no room of theirs loaded
	var away := Node.new()
	session.add_child(away)
	session._active = away
	var s0: float = dead.s
	_run(func() -> bool: return dead.s > s0 + 120.0, 120.0)
	check("the cart drives on while he is somewhere else", dead.s > s0 + 119.0 and not dead._frame.visible, "%.0f m" % (dead.s - s0))
	var road: Dictionary = dead.snapshot()
	twin.restore(_json(road))
	check("a save on the road resumes on the road with both aboard", twin.phase == "out" and absf(twin.s - dead.s) < 0.01 and twin.count("aboard") == 2)
	session._active = town
	dead.tick(session, DT)
	check("back in the town's world it is the same cart and the same two men", dead._frame.get_parent() == town._visuals and dead._frame.visible and dead.men.size() == 2
		and town._visuals.find_children("UndertakersCart*", "", true, false).size() == 1)
	session._active = away
	_run(func() -> bool: return dead.phase == "bury" and dead.t > float(dead._steps()[3]))
	check("they come to the cemetery", dead.phase == "bury" and dead.cart_xform().origin.distance_to(Ep2Cemetery.in_town(Vector3(0, 0, 6))) < 0.1)
	twin.restore(_json(dead.snapshot()))
	check("a save at the graveside resumes at the graveside", twin.phase == "bury" and twin.target == dead.target and twin.way.size() == dead.way.size())
	while twin.phase != "home" and twin.s > 0.0 and twin.count("buried") < 2 or twin.phase == "bury":
		twin.advance(0.25)
	check("...and ends with one grave for each of them", twin.count("buried") == 2 and twin.ledger.size() == 2)
	_run(func() -> bool: return dead.phase == "home")
	check("the crew drives home", dead.phase == "home" and dead.count("buried") == 2, dead.phase)
	session._active = town
	dead.tick(session, DT)
	var graves: Array = dead._frame.find_children("Grave_*", "", false, false)
	check("two graves, each in its own plot", graves.size() == 2 and (graves[0] as Node3D).position.distance_to((graves[1] as Node3D).position) > 1.9)
	check("the blood is in the street yet", _pools(town).size() == blood)
	check("the rest of the town is nobody's worse", town.get_people().people.filter(func(p) -> bool: return p.folk.visible).size() == town.get_people().people.size() - 2)
	# the whole game saved and loaded
	session._persist_town()
	var saved: Dictionary = _json(GameManager.session_data())
	check("the save stays well inside its limit", JSON.stringify(saved.town_people_state).length() < 60000, "%d" % JSON.stringify(saved.town_people_state).length())
	twin.clear()
	away.free()
	_close()
	GameManager.restore_session_data(saved)
	session = Ep2SessionRoot.new()
	add_child(session)
	dead = session.burials
	dead.restore(SaveSafe.to_dict(saved.town_people_state).get("burials"))
	await _new_town()
	dead.tick(session, DT)
	check("loaded again, the two are not standing in the street", not town.get_people().person("rancher").folk.visible and not town.get_people().person("clerk").folk.visible)
	check("...their blood is on the ground and their graves are dug", _pools(town).size() == 2 and dead.count("buried") == 2 and dead._frame.find_children("Grave_*", "", false, false).size() == 2, "%d pools" % _pools(town).size())
	dead.restore({"version": 1, "dead": [{"id": 4}, {"id": "town_x", "stage": "aboard", "at": [0, 0, 1420], "stain": [0, 0, INF], "plot": 1}, "x"], "phase": "bury", "target": "town_x"})
	check("a damaged save is no reason to stop", dead.ledger.is_empty() and dead.phase == "home")
	_close()


func _along(folk: Ep2TownFolk) -> Vector3:
	return Vector3(-sin(folk.rotation.y), 0.0, -cos(folk.rotation.y))


func _clear(way: PackedVector3Array) -> bool:
	for i in range(2, way.size()):
		var n: int = ceili(way[i].distance_to(way[i - 1]) / 0.3)
		for k in n:
			var p: Vector3 = way[i - 1].lerp(way[i], float(k) / n)
			var q := Vector2(p.x, p.z)
			if Ep2GoldTown.collide(q, 0.1, town._town_col["walls"], []).distance_to(q) > 0.05:
				return false
	return true


# ---------------------------------------------------------------- the depot's men
func _yard() -> void:
	print("-- the depot: one killed, one wounded")
	await _new_town()
	var loss: RefCounted = town._stockpile.loss
	var killed: Node3D = loss.body(loss._job("digger"))
	var hurt: Node3D = loss.body(loss._job("stacker"))
	for row in [[killed, "Head"], [hurt, "RightUpLeg"]]:
		law._set_state("idle")
		var m: Node3D = row[0]
		var at: Vector3 = m._joint(row[1]) + (Vector3.UP * 0.08 if row[1] == "Head" else Vector3.ZERO)
		for i in 24:
			var eye: Vector3 = at + Vector3(sin(i * TAU / 24.0), 0.12, cos(i * TAU / 24.0)) * 5.0
			var see: Dictionary = law.trace(eye, (at - eye).normalized())
			if see.get("folk") == m and (see.get("part") == "head") == (row[1] == "Head"):
				law.player_shot(eye, (at - eye).normalized())
				break
	check("one is dead and one is wounded", killed.down == "dead" and hurt.down == "hurt", "%s %s" % [killed.down, hurt.down])
	check("nobody is fetched from the yard before it is put right", dead.ledger.is_empty())
	for i in 60:
		town._stockpile.tick(0.1)
	law._enter_cell()
	for i in 90:
		law.step(0.1)
		town._stockpile.tick(0.1)
	var who: String = "yard_" + str(killed.id)
	check("the dead man is laid out wrapped by the street", killed.gone and dead.entry(who).get("stage") == "shrouded")
	check("the wounded man is not the undertaker's business", dead.ledger.size() == 1 and hurt.visible and hurt.resting and not hurt.gone)
	dead.tick(session, DT)
	check("...and he is to be seen there", dead._bundles.has(who) and (dead._bundles[who] as Node3D).visible and (dead._bundles[who] as Node3D).position.distance_to(Ep2BurialDetail.LAY_OUT) < 1.0)
	var q := Vector2(Ep2BurialDetail.LAY_OUT.x, Ep2BurialDetail.LAY_OUT.z)
	check("...in nobody's way", Ep2GoldTown.collide(q, 1.0, town._town_col["walls"], town._town_col["props"]).distance_to(q) < 0.02)
	law._set_state("idle")
	_run(func() -> bool: return dead.count("buried") == 1)
	check("he is buried", dead.count("buried") == 1 and hurt.visible)
	_close()


# ---------------------------------------------------------------- the stranger
func _duel() -> void:
	print("-- the stranger, killed in the draw")
	await _new_town()
	town._beat = town.Beat.BAR
	law._resolve_hit({"kind": "person", "id": "opponent", "folk": town.get_opponent(), "point": town.get_opponent().position + Vector3.UP * 1.2, "t": 3.0}, Vector3(0, 0, 1))
	check("shot before the bell he is only patched up: nobody is sent for", dead.ledger.is_empty() and law.is_in_cell())
	law._cell_t = law.CELL_SECONDS
	for i in 400:
		law.step(0.1)
	check("...and he stands again", not town.get_opponent().dead and town.get_opponent().visible and law.law_state == "idle")
	town._advance_to(town.Beat.DRAW)
	town._player_pos = GoldTownChamber.DUEL_MARK
	town._start_round()
	town._draw_state = "go"
	town._player_drawn = true
	var him: Ep2TownFolk = town.get_opponent()
	var eye: Vector3 = GoldTownChamber.DUEL_MARK + Vector3.UP * 1.6
	town._camera.look_at_from_position(eye, him.position + Vector3.UP * 1.25)
	town._on_player_shot()
	check("the draw is won and he is down once", town.get_draw_state() == "won" and him.dead and dead.ledger.size() == 1)
	for i in 40:
		him.step(0.1)
		town._tick_draw(0.05)
	var early: Array = []
	for b in [town.Beat.WON, town.Beat.LOOT, town.Beat.JOB, town.Beat.JAIL, town.Beat.ARMORY, town.Beat.BULL_BACK, town.Beat.BODY]:
		town._beat = b
		town._got_peacemaker = b > town.Beat.LOOT
		_run(func() -> bool: return dead.phase != "home", 25.0)
		if dead.phase != "home" or not him.visible:
			early.append(b)
	check("he lies there for everybody who has still to come to him", early.is_empty(), str(early))
	town._beat = town.Beat.LOOT
	town._got_peacemaker = false
	town._show_active = false
	town._player_pos = him.position + Vector3(0.5, 0.0, 0.5)
	check("...his gun and the map can be taken", town.can_loot())
	town._player_pos = Vector3(2.0, 0.0, 1392.0)
	town._got_peacemaker = true
	town._beat = town.Beat.MINISTER2
	_run(func() -> bool: return dead.entry("town_stranger").stage == "aboard")
	check("with all that said and done he is taken", dead.entry("town_stranger").stage == "aboard" and not him.visible)
	check("...his blood stays on the mark", is_instance_valid(town._opp_pool) and town._opp_pool.is_visible_in_tree())
	town._update_keep_clear()
	check("...and nobody walks round a body that is not there", not town.get_people().keep_clear.has("fallen"))
	_run(func() -> bool: return dead.count("buried") == 1)
	check("he has his grave", dead.count("buried") == 1)
	var saved: Dictionary = _json(dead.snapshot())
	_close()
	session = Ep2SessionRoot.new()
	add_child(session)
	dead = session.burials
	dead.restore(saved)
	await _new_town()
	check("a town whose story is before the draw again has him alive and no grave of his", dead.ledger.is_empty() and town.get_opponent().visible and not town.get_opponent().dead)
	_close()


# ---------------------------------------------------------------- the road and the place itself
func _road() -> void:
	print("-- the cemetery, far past the auction hall on the way to the train station")
	var road: AuctionRoadChamber = _enter("auction_road")
	for i in 3:
		await get_tree().process_frame
	for i in 200:
		if road.house().built: break
		road.house().build_next()
		await get_tree().process_frame
	var gate: Vector3 = Ep2Cemetery.in_town(Vector3.ZERO)
	var l: Vector3 = Ep2Cemetery.GATE
	var station: Vector3 = Ep2HeistGetaway.STATION
	check("it lies well beyond the hall, toward the train's stop", l.z > 120.0 and l.length() > 150.0 and l.distance_to(station) < 90.0,
		"%.0f m past the porch, %.0f m short of the stop" % [l.length(), l.distance_to(station)])
	check("it is there to be seen from the road", road.find_child("Cemetery", true, false) != null and road.find_child("CemeteryTrack", true, false) != null
		and road.find_child("StationRoadRibbon", true, false) != null)
	check("the station stands with its train at the end of the carriage road", road.find_child("GoldMineStation", true, false) != null
		and road.find_child("GoldMineStation", true, false).find_child("Depot", true, false) != null
		and road.find_child("GoldMineStation", true, false).find_child("WaterTower", true, false) != null
		and road.find_child("HeistTrain", true, false) != null and road.find_child("HeistTrain", true, false).find_child("Train", true, false) != null)
	# nothing the yard stands on
	var least: Dictionary = {"town railway": INF, "the station's line": INF, "carriage road": INF, "gang's track": INF, "mesa": INF, "lamp post": INF, "hall": INF}
	var posts: Array[Vector3] = road.post_spots()
	var house: Transform3D = Ep2Cemetery.house_xform()
	var ground: Array = []
	for x in [-13.0, 0.0, 13.0]:
		for z in [0.0, 12.0, 25.5]:
			ground.append(Ep2Cemetery.yard_xform() * Vector3(x, 0, z))
	var mesas: Array = Ep2GoldTown.mesa_transforms(Ep2GoldTown.desert_meshes()[1].get_aabb())
	var road_line: PackedVector3Array = Ep2TrainStation.road_line()
	for p: Vector3 in ground:
		var w: Vector3 = house * p
		least["town railway"] = minf(least["town railway"], Vector2(maxf(0.0, absf(w.x) - 400.0), w.z - Ep2GoldTown.TRACK_Z).length())
		least["the station's line"] = minf(least["the station's line"], Vector2(maxf(0.0, absf(p.x - 15.0) - 155.0), p.z - Ep2TrainStation.RAIL_Z).length())
		least["carriage road"] = minf(least["carriage road"], Ep2TrainStation._nearest_on(road_line, p).distance_to(p))
		for m: Transform3D in mesas:
			var half: Vector3 = (m * Ep2GoldTown.desert_meshes()[1].get_aabb()).size * 0.5
			least["mesa"] = minf(least["mesa"], maxf(absf(w.x - m.origin.x) - half.x, absf(w.z - m.origin.z) - half.z))
		for kind in Ep2HeistGetaway.ROUTES:
			for r: Vector3 in Ep2HeistGetaway.ROUTES[kind]:
				least["gang's track"] = minf(least["gang's track"], r.distance_to(p))
		for o: Vector3 in posts:
			least["lamp post"] = minf(least["lamp post"], road.from_house(p).distance_to(o))
		for r: Rect2 in road.house()._rects:
			least["hall"] = minf(least["hall"], Vector2(p.x, p.z).distance_to(Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.z, r.position.y, r.end.y))))
	check("clear of the railways, the carriage road, the gang's track, the mesas, the lamps and the hall", least["town railway"] > 100.0
		and least["the station's line"] > 15.0 and least["carriage road"] > 10.0 and least["gang's track"] > 12.0
		and least["mesa"] > 20.0 and least["lamp post"] > 10.0 and least["hall"] > 3.0, str(least))
	# the spur meets the carriage road, and its track stays off the graves
	var spur: PackedVector3Array = Ep2Cemetery.track()
	var joins: float = Ep2TrainStation._nearest_on(road_line, spur[0]).distance_to(spur[0])
	check("its spur leaves the carriage road", joins < 1.0 and joins == minf(joins, Ep2TrainStation._nearest_on(road_line, spur[spur.size() / 2]).distance_to(spur[spur.size() / 2])),
		"%.2f m from the middle of the road at its first post" % joins)
	# the cart's own way, from the church to the last plot
	var walls: Array = []
	var props: Array = []
	var holder := Node3D.new()
	add_child(holder)
	var info: Dictionary = Ep2GoldTown.build(holder, true)
	var tight: float = 0.0
	for i in int(200.0):
		var p: Vector3 = Ep2BurialDetail.new().cart_at(i * 1.0, false).origin
		var q := Vector2(p.x, p.z)
		tight = maxf(tight, Ep2GoldTown.collide(q, 1.05, info.walls, info.props).distance_to(q))
	check("the cart comes down the street touching nothing", tight < 0.02, "%.2f m into something" % tight)
	holder.free()
	var bend: float = 0.0
	var one := Ep2BurialDetail.new()
	for i in range(3, int(Ep2BurialDetail.length()) - 3):
		bend = maxf(bend, rad_to_deg(one.cart_at(i, false).basis.z.angle_to(one.cart_at(i + 1, false).basis.z)))
	check("...and turns no corner sharper than a cart can", bend < 22.0, "%.1f deg in a metre" % bend)
	check("...all the way round the hall and out to the spur", Ep2BurialDetail.length() > 700.0, "%.0f m" % Ep2BurialDetail.length())
	# he rides there: down the road, past the porch, along the carriage road and up the spur
	road._claim_done = true
	road._spooked = true
	road._player_pos = road.at(270.0)
	var route: Array = [road.at(292.0)]
	for ri in range(0, road_line.size(), 5):
		if road_line[ri].z > 141.0:
			break
		route.append(road.from_house(road_line[ri]))
	for pi in range(0, spur.size(), 2):
		route.append(road.from_house(spur[pi]))
	var far: float = 0.0
	var log_at: Dictionary = {}
	var story: float = 0.0
	for goal: Vector3 in route:
		for i in 400:
			var to: Vector3 = goal - road._player_pos
			to.y = 0.0
			if to.length() < 0.4:
				break
			var next: Vector3 = road._collide(road._player_pos + to.normalized() * minf(0.35, to.length()))
			far += next.distance_to(road._player_pos)
			road._player_pos = next
			story = maxf(story, road.story_s())
			var h: Vector3 = road.to_house(next)
			var y: Vector3 = Ep2Cemetery.yard_xform().affine_inverse() * h
			for row in [["past the hall's porch", h.z > 0.0], ["off the road onto the carriage road", h.x > 12.0 and h.z > 20.0], ["through the gate", y.z > 0.0]]:
				if row[1] and not log_at.has(row[0]):
					log_at[row[0]] = "%.0f m" % far
	var inside: Vector3 = Ep2Cemetery.yard_xform().affine_inverse() * road.to_house(road._player_pos)
	print("   the player's way from the road's 270 m post: ", log_at)
	check("he can walk from the road, round the hall and across to the gate", inside.z > 5.0 and absf(inside.x) < 1.0 and log_at.size() == 3, str(inside))
	check("...the carriage road carries him past the porch, far beyond the hall", story >= AuctionRoadChamber.ARRIVE_S and far > 300.0, "%.0f m, story s %.0f" % [far, story])
	for i in 400:
		road._player_pos = road._collide(road._player_pos + road._right * 0.3)
	inside = Ep2Cemetery.yard_xform().affine_inverse() * road.to_house(road._player_pos)
	check("the fence holds him in", absf(inside.x) < Ep2Cemetery.HALF_W and inside.z > 0.0 and inside.z < Ep2Cemetery.DEPTH, str(inside))
	road._player_pos = road.from_house(Ep2Cemetery.track()[spur.size() / 2])
	for i in 400:
		road._player_pos = road._collide(road._player_pos + road._right * 0.3)
	var stray: Vector3 = road.to_house(road._player_pos) + Vector3(6.0, 0.0, 0.0)
	var held: Vector3 = Ep2Cemetery.walk(stray)
	check("off the track and the road the open country is shut to him", Ep2Cemetery.in_way(road.to_house(road._player_pos))
		and held.distance_to(stray) > 1.0, "held %.1f m from open country" % held.distance_to(stray))
	# the crypt cannot be walked into: from the walk in front of its door, heading in
	var crypt_local := Vector3(Ep2Cemetery.CRYPT.position.x + Ep2Cemetery.CRYPT.size.x * 0.5, 0.0, Ep2Cemetery.CRYPT.position.y + Ep2Cemetery.CRYPT.size.y * 0.5)
	var qa: Vector3 = Ep2Cemetery.yard_xform() * Vector3(crypt_local.x, 0.0, Ep2Cemetery.CRYPT.position.y - 1.0)
	for i in 30:
		qa = Ep2Cemetery.walk(qa + Ep2Cemetery.yard_xform().basis * Vector3(0.0, 0.0, 0.2))
	var qay: Vector3 = Ep2Cemetery.yard_xform().affine_inverse() * qa
	check("the crypt walls hold a walker out", not Ep2Cemetery.CRYPT.grow(-0.05).has_point(Vector2(qay.x, qay.z)), str(qay))
	# the men of the road
	road._player_pos = road.at(125.0)
	var clerk: Ep2TownFolk = road._clerk
	if clerk != null:
		road._camera.look_at_from_position(clerk.global_position + Vector3(0.0, 1.4, -4.0), clerk.global_position + Vector3.UP)
		road._on_player_shot()
		check("the claim clerk, shot, lies in his blood and is sent for", dead.entry("road_" + str(clerk.name)).get("stage") == "down" and _pools(road).size() == 1, "%d" % _pools(road).size())
		var e: Dictionary = dead.entry("road_" + str(clerk.name))
		check("...from where he fell", (Ep2BurialDetail.frame_of(road) * (e.at as Vector3)).distance_to(Vector3(clerk.position.x, e.at.y, clerk.position.z)) < 0.6)
		_run(func() -> bool: return dead.phase == "turn_far", 1400.0)
		check("he is buried, and the clerk at the wagon is gone", dead.count("buried") == 1 and not clerk.visible and _pools(road).size() == 1)
		var grave: Node3D = dead._frame.find_child("Grave_0", false, false)
		check("...in this cemetery", grave != null and road.to_house(road._visuals.global_transform.affine_inverse() * grave.global_position).distance_to(Ep2Cemetery.yard_xform() * Ep2Cemetery.plot(0)) < 0.05)
	_close()
