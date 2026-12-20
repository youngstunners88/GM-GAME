extends Node
## The auction heist film and the world it leaves behind.
## Headless the film never plays (Ep2HeistFilm.path() is ""), so this gate stages what the film's start and end do on the real player:
##   * the film is in the tree, ~65 s, small enough to stream, and starts on his first step through the hall's doors;
##   * the hall matches the film's last frame: the pot gone, Renegade wounded where the film shot him, the crowd cowering, the hall
##     shot up, the band silent, Hammer's men out front;
##   * after the film the gang leaves in the two royal carriages: wheels turn with the ground, the team leads, nobody is run through;
##   * once they are gone the hall goes to its aftermath, and a reset puts everything back.
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const DT := 1.0 / 30.0
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 HEIST FILM")
	_file()
	await _flow()
	print("EP2_HEIST_FILM: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _file() -> void:
	var dev: String = ProjectSettings.globalize_path("res://").path_join(Ep2HeistFilm.DEV_REL)
	var size: int = FileAccess.get_file_as_bytes(dev).size() if FileAccess.file_exists(dev) else 0
	check("the film is in the tree (film/, shipped next to the game by CI) and small enough to stream (<= 12 MB)",
		size > 2000000 and size <= 12 * 1024 * 1024, "%d bytes" % size)
	check("the film runs its full length (~65 s)", absf(Ep2HeistFilm.SECONDS - 65.1) < 0.5, str(Ep2HeistFilm.SECONDS))
	check("headless gates never wait on the film", Ep2HeistFilm.path() == "")


func _flow() -> void:
	var road: Node = ROAD.instantiate()
	road.handoff = {"road_mounted": false}
	add_child(road)
	road.set_physics_process(false)
	road.bind_armory(Ep2ArmoryState.post_hideout())
	road.setup(0, [], 0)
	road.set_process(false)
	road._claim_done = true
	road._spooked = true
	road._player_pos = road.from_house(Vector3(1.5, 0, -2.0))
	var guard: int = 0
	while (road.house() == null or not road.house().built) and guard < 4000:
		road.step(DT)
		guard += 1
	var house: Node = road.house()
	if house == null or house.heist == null:
		check("the hall and the heist are built (streamed extras present)", false)
		return
	for i in 30:
		road.step(DT)
	check("outside the doors nothing has started", house.phase == "" and not road.film_played, house.phase)
	road._player_pos = road.from_house(Vector3(1.5, 0, Ep2AuctionHouse.Z0 + Ep2HeistFilm.STEP_IN + 0.1))
	road.step(DT)
	check("his first step through the doors is the film's cue", road.film_played)
	var men: Array = road.hammer_men()
	check("Hammer's men stand guard outside (they join the getaway)", men.size() >= 2, str(men.size()))
	check("the film's world is staged when it starts", house.film_heist(men) and house.phase == "robbed", house.phase)
	var after: Ep2HeistAftermath = house.aftermath
	var facts: Dictionary = after.facts()
	for k in Ep2HeistAftermath.FILM_FACTS:
		check("film continuity: %s" % k, bool(facts.get(k, false)), Ep2HeistAftermath.FILM_FACTS[k])
	var ren: Node = house.find_child("Renegade", true, false)
	check("Renegade carries the film's five bullet wounds", ren != null and Ep2BulletWounds.count(ren) == 5,
		str(Ep2BulletWounds.count(ren)) if ren != null else "no Renegade")
	var cowering: int = 0
	var people: int = 0
	for f in house._folk:
		if f == ren or f.has_meta("aboard") or not is_instance_valid(f):
			continue
		people += 1
		if f.has_meta("cowering"):
			cowering += 1
	check("the hall's people are still frightened: down and covering", people > 0 and cowering >= people * 0.9, "%d/%d" % [cowering, people])
	road._on_heist_film_done()
	check("when the film ends he stands in front of the block with control back", road.has_player_control()
		and road.to_house(road._player_pos).distance_to(Ep2HeistAftermath.RESUME_EYE * Vector3(1, 0, 1)) < 0.05)
	var getaway: Ep2HeistGetaway = after.getaway
	check("both royal carriages are the gang's getaway", getaway.carriages.size() == 2, str(getaway.carriages.size()))
	var starts: Array = getaway.carriages.map(func(c): return (c.rig as Node3D).global_position)
	var cower_held := true
	var t: float = 0.0
	while not getaway.gone and t < 120.0:
		road.step(DT)
		t += DT
		if t < 20.0:
			for f in house._folk:
				if is_instance_valid(f) and f.has_meta("cowering") and not f.has_meta("aboard") and f.current_clip() != "hallcower":
					cower_held = false
	check("the carriages drive off and are gone", getaway.gone, "%.1f s" % t)
	var moved := true
	for i in getaway.carriages.size():
		moved = moved and (getaway.carriages[i].rig as Node3D).global_position.distance_to(starts[i]) > 40.0 or not (getaway.carriages[i].rig as Node3D).visible
	check("...a long way down the road, out of sight", moved)
	check("...wheels roll with the ground (no skating)", getaway.max_slip_deg < 15.0, "%.1f deg" % getaway.max_slip_deg)
	check("...never through a standing person or him", getaway.min_clearance >= 0.6, "%.2f m" % getaway.min_clearance)
	check("the crowd keeps cowering while the gang leaves", cower_held)
	for i in 10:
		road.step(DT)
	check("then the hall goes to its aftermath", house.phase in ["after", "left"], house.phase)
	house.reset()
	check("a reset clears Renegade's wounds", ren != null and Ep2BulletWounds.count(ren) == 0)
	check("...the hall's bullet holes", house.find_child("BulletHoles", true, false) == null)
	check("...and the cowering: the people are back where they were", not house._folk.any(func(f): return is_instance_valid(f) and f.has_meta("cowering")))
	check("...and the royal carriages are parked out front again", getaway.carriages.all(func(c): return (c.rig as Node3D).visible and not c.moving))
	road.queue_free()
