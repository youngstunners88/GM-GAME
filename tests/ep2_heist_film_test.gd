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
	if not OS.get_cmdline_user_args().has("capture"):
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
	var mp4: PackedByteArray = FileAccess.get_file_as_bytes(dev.get_basename() + ".mp4")
	check("the browser's copy is in the tree, under 40 MB, with its index in front so it can stream",
		mp4.size() > 20000000 and mp4.size() <= 40 * 1024 * 1024 and _box_order(mp4) == "moov", "%d bytes" % mp4.size())
	check("headless gates never wait on the film", Ep2HeistFilm.path() == "")
	check("a failed download is tried again, with longer and longer pauses that never end in giving up",
		Ep2HeistFilm.retry_delay(1) >= 1.0 and Ep2HeistFilm.retry_delay(3) > Ep2HeistFilm.retry_delay(1) and Ep2HeistFilm.retry_delay(500) <= 15.0)
	check("the download begins with Episode 2, not at the auction",
		FileAccess.get_file_as_string("res://src/episode2/ep2_entry.gd").contains("Ep2HeistFilm.start_fetch(self)"))
	check("Hammer's Men, the film's song, is in the pack", ResourceLoader.exists(AuctionRoadChamber.HEIST_SONG))
	var vf := Ep2VideoFilm.new()
	vf.song_video_offset = Ep2HeistFilm.SONG_AT
	check("...and carries on from where the film's last frame leaves it (53.96 s into the song)",
		absf(vf.song_position_for(Ep2HeistFilm.SECONDS) - 53.97) < 0.1, "%.2f s" % vf.song_position_for(Ep2HeistFilm.SECONDS))
	vf.free()


## Which comes first in an MP4, the index ("moov") or the pictures ("mdat").
func _box_order(b: PackedByteArray) -> String:
	var at: int = 0
	while at + 8 <= b.size():
		var size: int = (b[at] << 24) | (b[at + 1] << 16) | (b[at + 2] << 8) | b[at + 3]
		var kind: String = b.slice(at + 4, at + 8).get_string_from_ascii()
		if kind == "moov" or kind == "mdat":
			return kind
		if size < 8:
			break
		at += size
	return ""


## With the film at hand it plays on his way in whatever he did first: walked in, fired at the grounds, or came back for a second go.
func _always_plays(road: Node, house: Node) -> void:
	Ep2HeistFilm.force_path = ProjectSettings.globalize_path("res://").path_join(Ep2HeistFilm.DEV_REL)
	for case in ["a plain walk in", "shots fired at the grounds first", "a second go at the road"]:
		road._on_setup()                               # what a retry runs: the film must be owed again
		road._claim_done = true
		road._spooked = true
		road._player_pos = road.from_house(Vector3(1.5, 0, -2.0))
		road.step(DT)
		if case.begins_with("shots"):
			house.pressure()
			var ren: Node3D = house.renegade
			house.shot(ren.position + Vector3(0, 6.0, 0), Vector3(0, -1, 0))
			check("a shot at the grounds leaves the robbery and Renegade to the film", house.phase == "" and not house.renegade.dead, house.phase)
		var z: float = -2.0
		while z < 6.0 and road._film == null:
			z += 3.4 * DT
			road._player_pos = road.from_house(Vector3(1.5, 0, z))
			road.step(DT)
		if case.begins_with("a plain"):
			_staged_in_slices(road, house)
		check("the film takes the screen after %s" % case, road._film != null and road._film.is_inside_tree() and house.phase == "robbed",
			"z %.2f, phase '%s'" % [z, house.phase])
	Ep2HeistFilm.force_path = ""
	road._on_setup()
	road._claim_done = true
	road._spooked = true
	check("leaving the film for a fresh start draws the world again", road._film == null and not get_viewport().disable_3d and house.phase == "")
	await get_tree().process_frame
	road._player_pos = road.from_house(Vector3(1.5, 0, -2.0))
	for i in 30:                                       # the doorman's greeting turns his view: let it finish
		road.step(DT)


## The hall behind the film is staged a little a frame: the cut frame does next to nothing, no slice holds the picture up, and the
## wheels are cut before the film ends.
func _staged_in_slices(road: Node, house: Node) -> void:
	check("the cut into the film stages nothing yet: the picture comes first", not house.aftermath.staged and house._staging != null)
	var slices: int = 0
	var costs: Array = []
	while slices < 4000:
		slices += 1
		var t: int = Time.get_ticks_usec()
		var done: bool = house.stage_more(AuctionRoadChamber.FILM_STAGE_MS)
		costs.append(float(Time.get_ticks_usec() - t) / 1000.0)
		if done:
			break
	costs.sort()
	check("the hall is staged over many frames, long before the film is over", house._staging == null and slices > 15
		and float(slices) / 20.0 < Ep2HeistFilm.SECONDS * 0.5, "%d slices" % slices)
	check("...no slice long enough to hold a picture up", costs[-1] < 90.0, "worst %.0f ms, then %.0f, %.0f" % [costs[-1], costs[-2], costs[-3]])
	var getaway: Ep2HeistGetaway = house.aftermath.getaway
	check("...with the carriages' wheels ready for the drive", getaway._split_done and getaway.carriages.all(func(c): return not c.wheels.is_empty()))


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
	await _always_plays(road, house)
	road._player_pos = road.from_house(Vector3(1.5, 0, Ep2AuctionHouse.Z0 + Ep2HeistFilm.STEP_IN + 0.1))
	road.step(DT)
	check("his first step through the doors is the film's cue", road.film_played)
	var men: Array = road.hammer_men()
	check("Hammer's men stand guard outside (they join the getaway)", men.size() >= 2, str(men.size()))
	var playing: bool = road._film != null
	if playing:
		while house._staging != null:
			road.step(DT)
			await get_tree().process_frame
	check("the film world is staged when it starts", (house.aftermath.staged if playing else house.film_heist(men)) and house.phase == "robbed", house.phase)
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
	road.draw_world(false)
	check("the world behind the full-screen film is not drawn", get_viewport().disable_3d)
	if playing:
		var film = road._film
		while road._film != null:
			road.step(DT)
			await get_tree().process_frame
		check("decoder reached the end", film.finish_reason == "end", film.finish_reason)
	else:
		road._on_heist_film_done()
	check("...and is drawn again the moment it ends", not get_viewport().disable_3d)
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
	var station: Vector3 = Ep2HeistGetaway.STATION
	check("the train stands at the platform with steam up", getaway.train != null and getaway.train.visible
		and getaway.train.find_child("Steam", true, false) != null)
	var parked := true
	for c in getaway.carriages:
		parked = parked and (c.rig as Node3D).visible and (c.rig as Node3D).position.distance_to(station) < 45.0
	check("the carriages pull up at the train (never vanish)", parked)
	check("the front doors do not end the room while the gang runs", house.phase != "left", house.phase)
	check("the chase is open: the ground along their track", road.chase_open()
		and getaway.in_chase_lane(getaway.carriages[0].path.sample_baked(150.0)) and not getaway.in_chase_lane(Vector3(-150, 0, 150)))
	var extras: Array = []
	for n in house.get_children():
		if "extras" in n:
			extras = n.get("extras")
	var meshy: int = extras.filter(func(e): return e.meshy).size()
	check("the hall's five standing extras are the new Meshy guests", meshy == 5, "%d of %d" % [meshy, extras.size()])
	road._hitched = true
	road._horse.position = road._player_pos + Vector3(1.0, 0, 0)
	road._player_pos = road.from_house(Vector3(-6.5, 0, -14.0))
	road._horse.position = road._player_pos + Vector3(1.0, 0, 0)
	for i in 1800:
		if road._can_remount():
			break
		road.step(DT)
	check("outside, he can mount up at the rail", road._can_remount())
	road.start_rig()
	var squad = road._elite
	var deck = AudioManager.current_music_player
	road._remount()
	check("one pursuit and one quad deck on repeat mount", squad == road._elite and deck == AudioManager.current_music_player and AudioManager.current_bed_path() == WoodsQuadChamber.MUSIC)
	check("three separate seated rigs", squad.riders.size() == 3, str(squad.riders.size()))
	var seen := {}
	var bed := true
	var frame := 0
	var capture := OS.get_cmdline_user_args().has("capture")
	var samples := {}
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.farm"))
		for r in squad.riders:
			r.seat.modification_processed.connect(_measure_seat.bind(r, samples))
	check("...and rides after them at a gallop", road.is_mounted() and not road.is_hitched() and road.walk_speed >= 10.0, str(road.walk_speed))
	var ended: Array = [false]
	road.chamber_cleared.connect(func(r: Dictionary) -> void: ended[0] = bool(r.get("end_session", false)) and bool(r.get("chase_begun", false)), CONNECT_ONE_SHOT)
	road.step(DT)
	check("...he is seen in the saddle first, not cut off on the key press", not ended[0])
	var ride_t := 0.0
	var in_saddle := true
	var set_off: Vector3 = road._player_pos
	var slowest := INF
	var near_cemetery: float = INF
	var gate_house: Vector3 = Ep2Cemetery.GATE
	while not ended[0] and ride_t < 75.0:
		var was: Vector3 = road._player_pos
		road.step(DT)
		if ride_t > 1.0 and road.to_house(was).distance_to(Ep2HeistGetaway.STATION) > AuctionRoadChamber.PULL_UP.x + 1.0:
			slowest = minf(slowest, Vector2(road._player_pos.x - was.x, road._player_pos.z - was.z).length() / DT)
		ride_t += DT
		frame += 1
		bed = bed and AudioManager.current_bed_path() == WoodsQuadChamber.MUSIC
		for r in squad.riders:
			if r.pair.visible and r.speed > 5 and road._camera.is_position_in_frustum(r.pair.global_position + Vector3.UP * 1.9):
				seen[r.pair.name] = r.gun.name
		if capture and frame % 6 == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(".farm/ride%04d.jpg" % frame, 0.94)
		var hp: Vector3 = road.to_house(road._player_pos)
		near_cemetery = minf(near_cemetery, Vector2(hp.x - gate_house.x, hp.z - gate_house.z).length())
		in_saddle = in_saddle and not road.is_hitched() and road.walk_speed >= 10.0 and road.eye_height >= AuctionRoadChamber.MOUNTED_EYE - 0.3
	if capture:
		for r in squad.riders:
			var data: Dictionary = samples.get(r.i, {})
			check("saddle contact through the gallop for " + str(r.pair.name),
				data.get("frames", 0) > 15 and data.get("miss", INF) < 0.08, str(data))
	check("quad bed stays through arrival", bed)
	check("both Tommies and Borchardt gallop through player view", seen.size() == 3 and seen.values().count(&"tommy") == 2 and seen.values().has(&"borchardt"), str(seen))
	check("...and he stays in the saddle, the horse under him", in_saddle and Vector2(road._horse.position.x - road._player_pos.x, road._horse.position.z - road._player_pos.z).length() < 1.5)
	check("he rides after them all the way to the rail stop, where the episode ends", ended[0] and ride_t > 8.0 and ride_t < 72.0, "%.1f s" % ride_t)
	var rode: float = Vector2(road._player_pos.x - set_off.x, road._player_pos.z - set_off.z).length()
	var end_l: Vector3 = road.to_house(road._player_pos) * Vector3(1, 0, 1)
	check("...a long ride with no key held, right up to the train", rode > 150.0 and getaway.at_train(end_l), "%.1f m, at %s" % [rode, str(end_l)])
	check("...past the hall and never blocked: a fast ride", slowest > 5.0 and not house.inside(end_l), "slowest %.1f m/s" % slowest)
	check("...by the cemetery, 70 m short of the platform", near_cemetery < 30.0 and near_cemetery > 10.0, "%.0f m from its gate" % near_cemetery)
	check("...and the station is standing there: depot, water tower, platform and the gold train", getaway.train != null
		and getaway.train.find_child("GoldMineStation", true, false) != null
		and getaway.train.find_child("Depot", true, false) != null and getaway.train.find_child("WaterTower", true, false) != null
		and getaway.train.find_child("PlatformDeck", true, false) != null)
	house.reset()
	check("a reset clears Renegade's wounds", ren != null and Ep2BulletWounds.count(ren) == 0)
	check("...the hall's bullet holes", house.find_child("BulletHoles", true, false) == null)
	check("...and the cowering: the people are back where they were", not house._folk.any(func(f): return is_instance_valid(f) and f.has_meta("cowering")))
	check("...and the royal carriages are parked out front again", getaway.carriages.all(func(c): return (c.rig as Node3D).visible and not c.moving))
	road.armory.partners_joined = false
	road._on_setup()
	check("retry removes the pursuit", road._elite == null and not is_instance_valid(squad) and AudioManager.current_bed_path() != WoodsQuadChamber.MUSIC)
	road.queue_free()


func _measure_seat(r: Dictionary, samples: Dictionary) -> void:
	if not r.pair.visible or r.speed < 5.0:
		return
	var back: Vector3 = r.seat.on_back() * r.seat.SEAT
	var miss: float = r.seat.rig.at("Hips").distance_to(back)
	var data: Dictionary = samples.get(r.i, {"frames": 0, "miss": 0.0})
	data.frames += 1
	data.miss = maxf(data.miss, miss)
	samples[r.i] = data
