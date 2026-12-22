extends Node
## EP2 RIDE SONG / HORSE SPRINT / HOOF FALLS / CELEBRATION.
## - Whistling for the horse at the lake on the way to the auction plays the ride theme once, then goes straight into the two town songs
##   (main town theme, GMTown) alternating; the road's own song stays off while that runs.
## - Shift on horseback gallops the horse (faster than its walk), never the on-foot run speed.
## - Hoof falls come one at a time with uneven gaps (no loop), silent standing still; vulture wingbeats come one at a time.
## - After the draw the street celebrates with each person on their own clock: they react, move, cheer and leave at different times.
## Run: godot --headless res://tests/ep2_ride_song_sprint_celebration_test.tscn
const LAKE := preload("res://src/episode2/chamber/logans_lake.tscn")
const DT := 1.0 / 30.0
var failures := 0
var checks := 0


func check(label: String, ok: bool, detail: Variant = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, str(detail)])
	if not ok:
		failures += 1


func _ready() -> void:
	print("EP2_RIDE_SONG_SPRINT_CELEBRATION")
	await _test_ride_song()
	await _test_horse_sprint()
	_test_hoof_falls()
	await _test_wingbeats()
	await _test_celebration()
	print("EP2_RIDE_SONG_SPRINT_CELEBRATION: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _lake(after: bool) -> LogansLakeChamber:
	var c: LogansLakeChamber = LAKE.instantiate() as LogansLakeChamber
	c.handoff = {"after_day88": after}
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(Ep2ArmoryState.post_hideout())
	c.setup(0, [], 0)
	return c


func _test_ride_song() -> void:
	print("-- the ride theme, then the town rotation")
	var am: Node = get_node("/root/AudioManager")
	var town_a: String = WoodsQuadChamber.TOWN_MUSIC
	var town_b: String = Ep2DrawMusic.TOWN_TRACK
	check("the ride theme ships in the streamed extras", ResourceLoader.exists(Ep2DrawMusic.RIDE_THEME))
	var c := _lake(true)
	await get_tree().process_frame
	check("before the whistle the lake's own score plays", not Ep2DrawMusic.auction_ride)
	c._mount()
	check("whistling for the horse on the way to the auction starts the ride theme", am._last_track == Ep2DrawMusic.RIDE_THEME and Ep2DrawMusic.auction_ride, am._last_track)
	check("...with the two town songs queued after it", am._region_tracks == [town_a, town_b], am._region_tracks)
	var theme: AudioStreamPlayer = am.current_music_player
	theme.seek(theme.stream.get_length() - 1.0)
	am._reset_music_clock(theme.stream.get_length() - 1.0)
	am._process(0.0)
	check("at the theme's end it goes straight into the main town theme", am._last_track == town_a, am._last_track)
	am._on_music_track_finished()
	check("...then GMTown", am._last_track == town_b, am._last_track)
	am._on_music_track_finished()
	check("...then back to the main town theme (the theme is not repeated)", am._last_track == town_a, am._last_track)
	check("the auction road's own song stays off while the ride score runs",
		"if Ep2DrawMusic.auction_ride:" in FileAccess.get_file_as_string("res://src/episode2/chamber/auction_road.gd"))
	c.queue_free()
	await get_tree().process_frame
	var plain := _lake(false)
	await get_tree().process_frame
	check("a lake visit before day 88 does not start the ride theme", not Ep2DrawMusic.auction_ride)
	plain._mount()
	check("...not even when he whistles for the horse there", not Ep2DrawMusic.auction_ride and am._last_track != Ep2DrawMusic.RIDE_THEME, am._last_track)
	plain.queue_free()
	await get_tree().process_frame


func _test_horse_sprint() -> void:
	print("-- Shift gallops the horse")
	var c := _lake(false)
	await get_tree().process_frame
	c._riding = true
	c.walk_speed = LogansLakeChamber.MOUNTED_SPEED
	c.set_move_input(Vector2(0, 1), false)
	var walk: float = c._current_speed()
	c.set_move_input(Vector2(0, 1), true)
	var gallop: float = c._current_speed()
	check("mounted at its pace: %.1f m/s" % walk, is_equal_approx(walk, LogansLakeChamber.MOUNTED_SPEED))
	check("mounted with Shift: %.1f m/s, faster than its walk and the on-foot run" % gallop, gallop > walk * 1.5 and gallop > Ep2Interlude.RUN_SPEED)
	c.walk_speed = 0.0
	check("a halted horse stays halted with Shift held", is_zero_approx(c._current_speed()))
	c._riding = false
	c.walk_speed = 2.0
	check("on foot Shift is still his own run", is_equal_approx(c._current_speed(), Ep2Interlude.RUN_SPEED))
	check("the trail ride gallops with Shift too", "_ride_top_speed() if _mounted" in FileAccess.get_file_as_string("res://src/episode2/chamber/lake_trail.gd"))
	c.queue_free()
	await get_tree().process_frame


## Seconds between successive hoof falls at `speed` over `seconds`.
func _gaps(speed: float, seconds: float) -> Array:
	var h := Ep2HoofFalls.new()
	h.positional = false
	h.set_process(false)
	add_child(h)
	var out: Array = []
	var last_t: float = -1.0
	var last_falls: int = 0
	var t: float = 0.0
	while t < seconds:
		h.step(DT, speed)
		t += DT
		if h.falls != last_falls:
			if last_t >= 0.0:
				out.append(t - last_t)
			last_t = t
			last_falls = h.falls
	h.free()
	return out


func _test_hoof_falls() -> void:
	print("-- hoof falls one at a time, unevenly")
	check("the single-fall recordings ship", Ep2HoofFalls.available())
	var standing: Array = _gaps(0.0, 10.0)
	check("standing still: no hoof falls", standing.is_empty(), standing.size())
	var walk: Array = _gaps(1.6, 30.0)
	var mean: float = 0.0
	for g in walk:
		mean += g
	mean /= maxf(walk.size(), 1)
	var var_sum: float = 0.0
	for g in walk:
		var_sum += pow(g - mean, 2)
	var cv: float = sqrt(var_sum / maxf(walk.size(), 1)) / maxf(mean, 0.001)
	check("walking: about four falls a stride (%d in 30 s)" % walk.size(), walk.size() >= 60 and walk.size() <= 160)
	check("...with uneven gaps, not a metronome (variation %.2f)" % cv, cv > 0.15)
	var g := Ep2HoofFalls.new()
	g.positional = false
	g.set_process(false)
	add_child(g)
	for i in 10 * 30:
		g.step(DT, 9.0)
	check("galloping: falls come faster than walking (%d in 10 s against %d)" % [g.falls, walk.size() / 3], g.falls > walk.size() / 3.0 * 1.3)
	g.free()
	var h := Ep2HoofFalls.new()
	add_child(h)
	h.step(DT, 9.0)
	check("the gait at a gallop reads gallop", h.gait_now == "gallop", h.gait_now)
	h.free()


func _test_wingbeats() -> void:
	print("-- vulture wingbeats")
	check("the single wingbeat recordings ship", Ep2Wingbeats.available())
	var flock := Ep2TrailVultures.new()
	add_child(flock)
	await get_tree().process_frame
	for i in 20 * 30:
		flock.listener = flock.global_position + Vector3(0.0, 0.0, 25.0)
		flock._process(DT)
	var beats: int = flock._beats.beats if flock._beats != null else 0
	check("a circling flock is heard beat by beat (%d strokes in 20 s)" % beats, beats >= 8)
	flock.free()


func _test_celebration() -> void:
	print("-- the street celebrates, each on their own clock")
	var chamber: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(chamber)
	chamber.setup()
	chamber.set_physics_process(false)
	await get_tree().process_frame
	var people: Ep2TownPeople = chamber.get_people()
	if people == null or people.people.size() < 4:
		check("the town cast builds", false)
		chamber.queue_free()
		return
	var centre: Vector3 = people.people[0].folk.position
	var most: int = 0
	for q in people.people:
		var near: int = 0
		for r in people.people:
			if q.folk.position.distance_to(r.folk.position) < Ep2TownPeople.CEL_REACH:
				near += 1
		if near > most:
			most = near
			centre = q.folk.position
	chamber._player_pos = Vector3(80.0, 0.0, 1300.0)
	var n: int = people.celebrate(centre, centre + Vector3(6, 0, 0))
	check("people join in (%d)" % n, n >= 4)
	var moved_at: Dictionary = {}
	var ended_at: Dictionary = {}
	var start_pos: Dictionary = {}
	var joined: Dictionary = {}
	for p in people.people:
		start_pos[p.id] = p.folk.position
		if p.state in Ep2TownPeople.CEL_STATES:
			joined[p.id] = true
	var same_clip_moments: int = 0
	var samples: int = 0
	var t: float = 0.0
	var max_cheer: int = 0
	var max_pairs: int = 0
	while t < 60.0:
		people.step(DT, Vector3(centre.x + 2.0, 0.0, centre.z))
		t += DT
		var phases: Dictionary = {}
		var cheering: int = 0
		var dancing: int = 0
		for p in people.people:
			if not joined.has(p.id):
				continue
			if not moved_at.has(p.id) and p.folk.position.distance_to(start_pos[p.id]) > 0.3:
				moved_at[p.id] = t
			if p.state in Ep2TownPeople.CEL_STATES:
				ended_at.erase(p.id)
			elif not ended_at.has(p.id) and moved_at.has(p.id):
				ended_at[p.id] = t
			if p.state == "cel_cheer" and p.folk.current_clip() in ["cheer", "clap"]:
				cheering += 1
				var anim: AnimationPlayer = p.folk.anim_player()
				if anim != null:
					phases["%s:%d" % [p.folk.current_clip(), int(anim.current_animation_position * 10.0)]] = true
			if p.state == "cel_dance":
				dancing += 1
		max_cheer = maxi(max_cheer, cheering)
		max_pairs = maxi(max_pairs, dancing / 2)
		if cheering >= 3:
			samples += 1
			if phases.size() < cheering:
				same_clip_moments += 1
	var moves: Array = moved_at.values()
	moves.sort()
	var ends: Array = ended_at.values()
	ends.sort()
	check("they set off at different moments (first %.1f s, last %.1f s)" % [moves[0] if moves.size() > 0 else -1.0, moves[-1] if moves.size() > 0 else -1.0],
		moves.size() >= 3 and float(moves[-1]) - float(moves[0]) > 0.8)
	check("several cheer or clap at once (%d of %d)" % [max_cheer, n], max_cheer >= mini(4, n / 2))
	check("couples dance (%d pairs at once)" % max_pairs, max_pairs >= 1)
	check("no two cheering people move in step (%d of %d moments had a pair in sync)" % [same_clip_moments, samples], samples > 0 and same_clip_moments * 4 < samples)
	check("they go back to their day one by one (first %.1f s, last %.1f s)" % [ends[0] if ends.size() > 0 else -1.0, ends[-1] if ends.size() > 0 else -1.0],
		ends.size() >= 3 and float(ends[-1]) - float(ends[0]) > 4.0)
	chamber.queue_free()
	await get_tree().process_frame
