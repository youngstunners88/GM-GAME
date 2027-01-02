extends Node
## The world remembers. Hammer's wounded horse, taken on the lake trail, is the same horse (coat, blood) at Logan's Lake, on the auction
## road and in the save, and Lil Blunt says whose it was. Hammer's men he sees on the ridge from the DAY-88 RIVER sign can be shot from
## there, and are dead where they stood when he climbs up.
## Run: godot --headless res://tests/ep2_continuity_test.tscn -> "EP2_CONTINUITY: ALL PASS"
const DT := 1.0 / 60.0
var _failures: int = 0
var _checks: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_failures += 1
	print(("  [PASS] " if ok else "  [FAIL] ") + label + ("" if ok else "  (" + detail + ")"))


func _ready() -> void:
	print("EP2_CONTINUITY: one horse, one ridge")
	var session: Node = _session()
	var trail: LakeTrailChamber = session._active
	_take_horse(trail)
	var lake: LogansLakeChamber = await _ride_in(session)
	if lake != null:
		_horse_at_lake(lake)
		await _shoot_ridge(session, lake)
		_logan_mends(lake)
	_saved_horse()
	_back_out_of_town()
	_retry()
	print("EP2_CONTINUITY: %s" % ("ALL PASS" if _failures == 0 else "%d FAIL" % _failures), " (%d checks)" % _checks)
	get_tree().quit(0 if _failures == 0 else 1)


func _session() -> Node:
	var session: Node = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(session)
	session.set_process(false)
	session.armory = Ep2ArmoryState.post_hideout()
	var trail: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate()
	trail.handoff = {"horse_coat": "white"}
	session.add_child(trail)
	session._active = trail
	session._chain_id = "lake_trail"
	session._wire_chamber(trail)
	trail.armory = session.armory
	trail.chamber_cleared.connect(session._on_chamber_cleared, CONNECT_ONE_SHOT)
	trail.setup()
	trail.set_physics_process(false)
	session._mode = session.Mode.CHAMBER
	session._chamber_segment = 0
	trail.debug_invulnerable = true
	session._drive_prebuild(1.0e9)
	_check("the lake is built while he still rides Dude's white horse", session.is_prebuilt("logans_lake")
		and Ep2HorseCoat.coat_of(session._pb_node._horse) == "white", str(session._pb_id))
	return session


## Unhorse him and give him a rider's horse that has been shot once.
func _take_horse(c: LakeTrailChamber) -> void:
	_check("Dude's horse is his, in its coat", c.armory.horse_coat == "white" and c.armory.horse_from == Ep2ArmoryState.FROM_DUDE,
		c.armory.horse_coat)
	var i: int = -1
	for k in c._bandits.size():
		if bool(c._bandits[k]["rider"]):
			i = k
			break
	var b: Dictionary = c._bandits[i]
	var root: Node3D = b["root"]
	root.visible = true
	var s: float = float(b["spec"]["start"]) + 20.0
	var spot: Array = c._route_sample(s)
	root.position = spot[0]
	root.rotation.y = float(spot[1])
	var horse: Node3D = b["horse"]
	c._hit_creature({"kind": "bandit_horse", "node": horse, "t": 1.0}, horse.global_position + Vector3(2, 1, 0), Vector3.LEFT)
	c._drop_bandit(i, true)
	c._unhorse()
	_step(c, 2.0)
	var at: Vector2 = c._route_s_lat(c._to_trail(horse.global_position))
	c._route_s = at.x
	c._lane = at.y - 2.0
	c._speed = 0.0
	c._sync_route_pose(0.0)
	_check("he mounts the outlaw's horse", c.start_rig())
	_step(c, 1.2)
	_check("...and it is his: Hammer's horse, its own coat", c.is_mounted() and c.armory.horse_from == Ep2ArmoryState.FROM_HAMMER
		and c.armory.horse_coat == Ep2HorseCoat.coat_of(horse) and c.armory.horse_coat != "white", c.armory.horse_coat)
	_check("the bullet it took is still in it", c.armory.horse_wounds == 1 and c.get_horse_hp() == LakeTrailChamber.HORSE_HP_MAX - 1,
		"%d wounds, %d hp" % [c.armory.horse_wounds, c.get_horse_hp()])
	_check("Lil Blunt's words for it name Hammer", "Hammer" in str(LakeTrailChamber.LB_LINES["trail_lb_take_horse"])
		and "Hammer" in str(LakeTrailChamber.LB_LINES["trail_lb_take_horse_hurt"]))


func _step(c: Node, seconds: float) -> void:
	for i in int(seconds / DT):
		c.step(DT)


func _ride_in(session: Node) -> LogansLakeChamber:
	var trail: LakeTrailChamber = session._active
	trail._place_at_distance(trail._route_total - 30.0)
	for i in 60 * 40:
		if not session._active is LakeTrailChamber:
			break
		trail._look_yaw = float(trail._route_sample(trail.get_route_distance() + 6.0)[1])
		trail.set_move_input(Vector2(0, 1))
		trail.step(DT)
		await get_tree().process_frame
	var lake: LogansLakeChamber = session._active as LogansLakeChamber
	_check("he rides on into Logan's Lake", lake != null)
	if lake != null:
		lake.set_physics_process(false)
	return lake


func _horse_at_lake(lake: LogansLakeChamber) -> void:
	var a: Ep2ArmoryState = lake.armory
	_check("the horse at the lake is Hammer's, not Dude's white one", lake._horse != null and lake._horse.visible
		and Ep2HorseCoat.coat_of(lake._horse) == a.horse_coat and a.horse_from == Ep2ArmoryState.FROM_HAMMER, Ep2HorseCoat.coat_of(lake._horse))
	_check("...still bleeding, so Logan has a horse to mend", a.horse_wounds == 1 and lake._horse.get_node_or_null("HorseWound") != null)
	var road: AuctionRoadChamber = load("res://src/episode2/chamber/auction_road.tscn").instantiate()
	Ep2HorseCoat.ridden = "white"
	road.armory = a
	add_child(road)
	road.set_physics_process(false)
	road.setup()
	_check("the auction road has the same horse, whatever coat it was built with", Ep2HorseCoat.coat_of(road._horse) == a.horse_coat,
		Ep2HorseCoat.coat_of(road._horse))
	road.queue_free()


func _shoot_ridge(session: Node, lake: LogansLakeChamber) -> void:
	if session._pb_id != "river_cover":
		lake.prebuild_requested.emit("river_cover")
	session._drive_prebuild(1.0e9)
	var ridge: RiverCoverChamber = session.ridge_behind_lake() as RiverCoverChamber
	_check("the ridge stands behind the lake", ridge != null)
	if ridge == null:
		return
	for i in 400:
		session.drive_previews()
		if lake.ridge_preview_complete(ridge):
			break
	await get_tree().process_frame
	lake._player_pos = Vector3(-2.5, LogansLakeChamber.path_height(56.0), 58.0)
	var eye: Vector3 = lake._player_pos + Vector3(0, lake.eye_height, 0)
	var men: Array = ridge._gunmen()
	var clear: Array = []
	for man in men:
		var mid: Vector3 = (man["folk"] as Node3D).global_position + Vector3(0, float(man["height"]) * 0.6, 0) - RiverCoverChamber.LAKE_OFFSET
		var hit: Dictionary = ridge.man_seen_from_lake(eye + RiverCoverChamber.LAKE_OFFSET, (mid - eye).normalized(), lake._lake_ground_there)
		print("   %s %.0f m, height %.1f, %s" % [man["id"], eye.distance_to(mid), mid.y, "clear" if not hit.is_empty() else "covered"])
		if not hit.is_empty() and hit["man"] == man:
			clear.append([man, mid])
	_check("from the DAY-88 RIVER sign some of Hammer's men are in the open", clear.size() >= 2, "%d of %d" % [clear.size(), men.size()])
	if clear.is_empty():
		return
	var man: Dictionary = clear[0][0]
	var folk: Ep2TownFolk = man["folk"]
	var d: Vector3 = ((clear[0][1] as Vector3) - eye).normalized()
	lake._look_yaw = atan2(d.x, d.z)
	lake._look_pitch = asin(d.y) + 0.2
	lake._on_player_shot()
	_check("a round over his head leaves him standing", str(man["state"]) != "dead")
	lake._look_pitch = asin(d.y)
	var purse: float = GameManager.purse_btc() if GameManager.has_method("purse_btc") else 0.0
	lake._on_player_shot()
	_check("a round on him from the sign kills him", str(man["state"]) == "dead", str(man["state"]))
	for i in 150:
		lake._tick_ridge_men(DT)
	var copy: Node3D = lake._ridge_copy_of(folk)
	_check("the man he sees there goes down with him", copy != null and _lies(copy, folk), "")
	_check("the others go on in the copy too", lake._ridge_moving.is_empty())
	_check("the armory he carries remembers the body", session.armory.corpses.has(str(man["id"])) or str(session.armory.corpses).contains(str(man["id"])),
		str(session.armory.corpses))
	ridge.armory = session.armory
	_check("climbing the ridge finds him dead", str(man["state"]) == "dead" and not ridge._watcher_on_ray(eye + RiverCoverChamber.LAKE_OFFSET, d).get("id", "") == man["id"])
	lake._look_yaw = atan2(d.x, d.z) + PI
	lake._on_player_shot()
	_check("a shot the other way touches nobody", men.filter(func(m: Dictionary) -> bool: return str(m["state"]) == "dead").size() == 1)


## The copy stands as the real man does: same place, same tilt of the body.
func _lies(copy: Node3D, folk: Ep2TownFolk) -> bool:
	var body: Node3D = copy.get_node_or_null(folk.get_path_to(folk.model))
	return body != null and copy.transform.is_equal_approx(folk.transform) and body.transform.is_equal_approx(folk.model.transform) and folk.dead


## Logan mends the horse taken from Hammer's man: the same horse walks off, in its own coat, and nothing said over it names an owner,
## a he or a she, or a place it may not be going.
func _logan_mends(lake: LogansLakeChamber) -> void:
	var a: Ep2ArmoryState = lake.armory
	var coat: String = a.horse_coat
	GameManager.token_purse["btc"] = 1
	lake._horse_state = "hurt"
	lake._beat = lake.Beat.STAGE
	lake._place_horse(Vector3(-5.6, 0, 7.0), 0.0)
	lake._player_pos = Vector3(-6.6, 0, 8.6)
	for i in 60 * 70:
		if lake._can_offer_salve(): break
		lake.step(DT)
	_check("Logan takes on Hammer's horse", lake._can_offer_salve() and lake.start_rig())
	var said: Array = []
	for i in 60 * 45:
		lake.step(DT)
		if not said.has(lake._dialogue.text): said.append(lake._dialogue.text)
		if lake.get_horse_state() != "patch": break
	_check("...says his two lines over it", said.has(lake.SALVE_LINE) and said.has(lake.PATCHED_LINE), str(said))
	_check("...heals it, and it is still Hammer's, in its own coat", a.horse_is_sound() and a.horse_from == Ep2ArmoryState.FROM_HAMMER
		and a.horse_coat == coat and Ep2HorseCoat.coat_of(lake._horse) == coat, "%s %s" % [a.horse_from, a.horse_coat])
	var wound: Ep2HorseWound = lake.get_horse_patch().get_wound()
	_check("...wearing his linen where it was shot", wound.is_inside_tree() and wound.sites().all(func(at: String) -> bool: return wound.has_pad(at + "_l") or wound.has_pad(at + "_r")), str(wound.spots))
	for line: String in [lake.SALVE_LINE, lake.PATCHED_LINE, lake.SALVE_SHORT_LINE, lake.HORSE_SHOT_LINE]:
		var words: PackedStringArray = line.to_lower().replace(".", " ").replace(",", " ").replace("'", " ").split(" ", false)
		_check("fits any horse: " + line, not ["him", "his", "he", "her", "she", "girl", "boy", "auction", "hammer", "jack"].any(func(w: String) -> bool: return words.has(w))
			and not line.contains("Dude's horse"))
		var id: String = Ep2TownVoiceBank.id_for("logan", line.trim_prefix("LOGAN: "))
		_check("...and is recorded as written", Ep2TownVoiceBank.stream(id) != null, id)


## He rides Hammer's horse, mended, out of town again through Dude's yard: it does not become one of Dude's.
func _back_out_of_town() -> void:
	var a := Ep2ArmoryState.post_hideout()
	a.take_horse("black", Ep2ArmoryState.FROM_HAMMER, 1)
	a.patch_horse()
	var c: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate()
	c.handoff = {"horse_coat": "white", "horse": true}
	add_child(c)
	c.set_physics_process(false)
	c.armory = a
	c.setup(0, [], 0)
	_check("out of town again it is still Hammer's black horse", a.horse_from == Ep2ArmoryState.FROM_HAMMER and a.horse_coat == "black"
		and Ep2HorseCoat.coat_of(c.get_horse_node()) == "black", "%s %s %s" % [a.horse_from, a.horse_coat, Ep2HorseCoat.coat_of(c.get_horse_node())])
	_check("...still in Logan's linen", a.horse_dressed == 1 and Ep2HorseWound.of(c.get_horse_node()).has_pad("neck_l"))
	_check("...and nobody calls it Dude's", not Ep2WorldFacts.allows("trail_lb_start", Ep2WorldFacts.now(a, true)))
	c.queue_free()


func _saved_horse() -> void:
	_check("both lines about Hammer's horse are heard, in the words written", ["trail_lb_take_horse", "trail_lb_take_horse_hurt"].all(func(id: String) -> bool:
		return Ep2TownVoiceBank.stream(id) != null and str(Ep2TownVoiceBank.LINES[id]["text"]) == str(LakeTrailChamber.LB_LINES[id])))
	var a := Ep2ArmoryState.new()
	a.take_horse("black", Ep2ArmoryState.FROM_HAMMER, 2)
	var b := Ep2ArmoryState.new()
	b.restore(JSON.parse_string(JSON.stringify(a.snapshot())))
	_check("the save keeps whose horse it is, its coat and its wounds", b.horse_coat == "black" and b.horse_from == Ep2ArmoryState.FROM_HAMMER
		and b.horse_wounds == 2, "%s %s %d" % [b.horse_coat, b.horse_from, b.horse_wounds])
	var old: Dictionary = a.snapshot()
	old.erase("horse_coat")
	old.erase("horse_from")
	b.restore(old)
	_check("an older save without it means Dude's brown horse", b.horse_coat == "brown" and b.horse_from == Ep2ArmoryState.FROM_DUDE)


## A failed ride that began on Dude's horse starts again on Dude's horse.
func _retry() -> void:
	var c: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate()
	c.handoff = {"horse_coat": "white"}
	add_child(c)
	c.set_physics_process(false)
	c.setup(0, [], 0)
	c.debug_invulnerable = true
	_take_horse(c)
	c._retry_trail()
	_check("a retry gives him back the horse he set out on", c.armory.horse_from == Ep2ArmoryState.FROM_DUDE
		and Ep2HorseCoat.coat_of(c.get_horse_node()) == "white" and c.armory.horse_wounds == 0, Ep2HorseCoat.coat_of(c.get_horse_node()))
