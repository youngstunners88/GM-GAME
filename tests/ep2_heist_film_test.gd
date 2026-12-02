extends Node
## New Fixes C12 (founder-approved shot list 2026-12-02): the auction theft as a Seedance 2.5 film, play resuming on its last frame.
## Headless the film itself never plays (no decoder clock to wait on; Ep2HeistFilm.path() is ""), so this gate proves the HANDOFF:
##   * the film's spec, keyframes and file agree (five shots, 30 s, the last shot ending on the in-engine handoff frame, <= 6 MB);
##   * when the film is done the hall is brought to the moment Hammer's lead man is at the side door, the player stands on the last
##     frame's spot looking at it, he has control again, and the in-engine getaway (surrey, crew, loot) carries on from there.
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 HEIST FILM (C12)")
	_spec()
	await _handoff()
	print("EP2_HEIST_FILM: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _spec() -> void:
	var film: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/ep2_film/heist_film.json"))
	var shots: Array = film.get("shots", [])
	var total: int = 0
	for s in shots:
		total += int(s["duration"])
	var last: Array = shots[shots.size() - 1]["images"] if not shots.is_empty() else []
	check("the approved shot list: five shots, 30 s, the last one ending on the in-engine handoff frame",
		shots.size() == 5 and total == 30 and last.size() == 2 and str(last[1]).ends_with("kf5_handoff.png"), "%d shots, %d s" % [shots.size(), total])
	var hand: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tools/ep2_film/heist_keys/handoff.json"))
	var eye: Array = hand.get("eye_house", [])
	check("the game resumes from the pose the last frame was rendered from (heist_keys/handoff.json)", eye.size() == 3
		and Vector3(eye[0], eye[1], eye[2]).distance_to(Ep2HeistFilm.HANDOFF_EYE) < 0.01, str(eye))
	var dev: String = ProjectSettings.globalize_path("res://").path_join(Ep2HeistFilm.DEV_REL)
	var size: int = FileAccess.get_file_as_bytes(dev).size() if FileAccess.file_exists(dev) else 0
	check("the film is in the tree (film/, shipped next to the game by CI) and small enough to stream (<= 6 MB)", size > 500000 and size <= 6 * 1024 * 1024,
		"%d bytes" % size)
	check("headless gates never wait on the film (the theft runs in the engine)", Ep2HeistFilm.path() == "")


func _handoff() -> void:
	var road: Node = ROAD.instantiate()
	road.handoff = {"road_mounted": false}
	add_child(road)
	road.set_physics_process(false)
	road.bind_armory(Ep2ArmoryState.post_hideout())
	road.setup(0, [], 0)
	road.set_process(false)
	road._claim_done = true
	road._spooked = true
	road._player_pos = road.from_house(Vector3(1.5, 0, 12.0))
	var guard: int = 0
	while (road.house() == null or not road.house().built) and guard < 4000:
		road.step(1.0 / 30.0)
		guard += 1
	var house: Node = road.house()
	if house == null or house.heist == null:
		check("the hall and the heist are built (streamed extras present)", false)
		return
	for i in 60:
		road.step(1.0 / 30.0)
	house._steal(false)
	road.step(1.0 / 30.0)
	check("headless, the theft starts with no film on screen and the player keeps control", road._film == null and road.has_player_control())
	# what the film's `finished` does on the real player
	road._film_crew = house.find_children("HammerCrew*", "", false, false)
	road._on_heist_film_done()
	check("when the film ends the hall is at its last frame: Hammer's lead man at the side door", road._crew_at_door(),
		str(road._film_crew.map(func(c): return (c as Node3D).position.x)))
	var e: Vector3 = road.from_house(Ep2HeistFilm.HANDOFF_EYE)
	var t: Vector3 = road.from_house(Ep2HeistFilm.HANDOFF_AT)
	check("...he stands on the last frame's spot, looking where it looked", road._player_pos.distance_to(e) < 0.01
		and absf(angle_difference(road._look_yaw, atan2(t.x - e.x, t.z - e.z))) < 0.01)
	var held: Array = road._film_crew.map(func(c): return (c as Node3D).position)
	for i in 12:                                         # 0.4 s of the 0.8 s fade from black
		road.step(1.0 / 30.0)
	var still := true
	for i in road._film_crew.size():
		still = still and (road._film_crew[i] as Node3D).position.distance_to(held[i]) < 0.02
	check("...and the room holds while the black fades, so the picture comes back ON that moment", still)
	check("...and the getaway runs on in the engine (the crew going out to the surrey)", house.heist.phase in ["out", "ride"], house.heist.phase)
	var k: int = 0
	while house.heist.phase == "out" and k < 30 * 40:
		road.step(1.0 / 30.0)
		k += 1
	check("...to the surrey and away: the chase is his to take", house.heist.phase in ["ride", "gone"], "%s after %.1f s" % [house.heist.phase, k / 30.0])
	road.queue_free()
