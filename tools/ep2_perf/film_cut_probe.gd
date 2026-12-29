extends Node
## Frame-by-frame record of a cut into a film, with a real renderer: how long each frame took, and what the picture showed.
##   xvfb-run -a <godot> --rendering-method gl_compatibility res://tools/ep2_perf/film_cut_probe.tscn -- cut=cart|heist [secs=12] [skip=<s>] [out=<csv>]
## skip=N ends the film N seconds in and records the cut back into the game too. Prints the longest wait round the cut, dark frames before the first film picture, and the longest film picture freezes.
var web_start := false       # the web probe adds this node to a running game: its own scene goes first, the warm-ups run as at the start
var _cut := "cart"
var _secs := 12.0
var _out := ""
var _skip := -1.0
var _skipped_at := INF
var _rows: Array = []
var _note: Callable = func() -> String: return ""     # what the game was doing behind the picture on that frame


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=", true, 1)
		if kv.size() == 2:
			match kv[0]:
				"cut": _cut = kv[1]
				"secs": _secs = float(kv[1])
				"skip": _skip = float(kv[1])
				"out": _out = kv[1]
	if web_start:
		await _web_ready()
	if _cut == "cart":
		await _cart()
	else:
		await _heist()
	get_tree().quit()


## What Episode 2's entry does before play: the streamed pack, the film's download and the hideout's files.
func _web_ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Ep2Extras.start(self)
	Ep2HeistFilm.start_fetch(self)
	while Ep2Extras.state() == "loading" or (_cut == "heist" and Ep2HeistFilm.pending()):
		await get_tree().create_timer(0.25).timeout
	if get_tree().current_scene != null:
		get_tree().current_scene.queue_free()
	RenderingServer.render_loop_enabled = false          # software drawing of the set-up takes a second a frame
	if _cut == "cart":
		while not Ep2HideoutWarm.done():
			Ep2HideoutWarm.step(50.0)
			await get_tree().process_frame
	print("[CUT] ready")


func _cart() -> void:
	var s: Ep2SessionRoot = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(s)
	s.configure(Episode2Tracks.LEGS, true)
	s.start()
	while not bool(s._plan[s._segment].get("ends_at_cliff", false)):
		s._segment += 1
	s._enter_runner()
	var r: Node = s.get_active()
	for i in 20:
		await get_tree().process_frame
	r._obstacles = []
	r._distance = r._chamber_z - 170.0
	_note = func() -> String:
		var c := s.get_active() as SmeltingFacilityChamber
		if c == null:
			return "ride"
		return "looks %s" % (str(c._film_looks.waiting()) if c._film_looks != null else "-") if c._room_ready else ("build %d" % c._visuals.get_child_count() if c._room_built or c._build_slice else "film")
	await _record(func() -> Ep2VideoFilm:
		var c: Node = s.get_active()
		return c.get_video_film() if c is SmeltingFacilityChamber else null)


func _heist() -> void:
	var road: AuctionRoadChamber = load("res://src/episode2/chamber/auction_road.tscn").instantiate()
	road.handoff = {"road_mounted": false}
	add_child(road)
	road.set_physics_process(false)
	road.bind_armory(Ep2ArmoryState.post_hideout())
	road.setup(0, [], 0)
	road._claim_done = true
	road._spooked = true
	road._player_pos = road.from_house(Vector3(1.5, 0, -2.0))
	while road.house() == null or not road.house().built:
		road.step(1.0 / 30.0)
	for i in 40:
		road.step(1.0 / 30.0)
		await get_tree().process_frame
	var z := [-2.0]
	road.set_physics_process(true)
	await _record(func() -> Ep2VideoFilm:
		if road._film == null and not road.film_played:
			z[0] += 3.4 * get_process_delta_time()
			road._player_pos = road.from_house(Vector3(1.5, 0, z[0]))
		return road._film)


## Runs until the film's picture has played `_secs` seconds of wall time.
func _record(film: Callable) -> void:
	RenderingServer.render_loop_enabled = true
	var last: int = Time.get_ticks_usec()
	var began: int = -1
	var limit: int = Time.get_ticks_msec() + 150000
	while Time.get_ticks_msec() < limit:
		var f: Ep2VideoFilm = film.call()
		if _skip > 0.0 and began >= 0 and f != null and float(last - began) / 1.0e6 > _skip:
			f.skip()
			_skip = -1.0
			_skipped_at = float(last - began) / 1000.0
		await RenderingServer.frame_post_draw
		var now: int = Time.get_ticks_usec()
		if f == null and film.call() != null:
			began = last                                 # the film came in on this frame: it is the cut itself
		var pos: float = f._video.stream_position if f != null and is_instance_valid(f) else -1.0
		var light: float = -1.0
		if began < 0 or now - began < 3000000:
			var img: Image = get_viewport().get_texture().get_image()
			img.resize(16, 9, Image.INTERPOLATE_BILINEAR)
			light = 0.0
			for i in 144:
				light += img.get_pixel(i % 16, i / 16).get_luminance() / 144.0
			now = Time.get_ticks_usec()
		_rows.append([float(last - began) / 1000.0 if began >= 0 else -1.0, float(now - last) / 1000.0, pos, light, _note.call()])
		last = now
		if began >= 0 and float(now - began) / 1.0e6 > _secs:
			break
	_report()


func _report() -> void:
	var worst_cut := 0.0
	var dark := 0.0
	var pictured := false
	var freeze := 0.0
	var freezes: Array = []
	var pos := -1.0
	var first := -1.0
	for r in _rows:
		if r[0] < 0.0:
			continue
		if r[0] < 1500.0:
			worst_cut = maxf(worst_cut, r[1])
		if not pictured and r[3] >= 0.0 and r[3] < 0.004:
			dark += r[1]
		if r[2] > 0.0 and not pictured:
			pictured = true
			first = r[0] + r[1]
		if r[2] == pos:
			freeze += r[1]
		else:
			if freeze > 120.0:
				freezes.append([roundi(r[0] - freeze), roundi(freeze)])
			freeze = r[1]
			pos = r[2]
	var ends: Array = _rows.filter(func(r: Array) -> bool: return r[0] >= _skipped_at).map(func(r: Array) -> int: return roundi(r[1]))
	ends.sort()
	freezes.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	if web_start:
		for r in _rows:
			print("CUTROW %.1f,%.1f,%.3f,%.4f,%s" % r)
	if _out != "":
		var f := FileAccess.open(_out, FileAccess.WRITE)
		f.store_line("at_ms,frame_ms,film_s,light,note")
		for r in _rows:
			f.store_line("%.1f,%.1f,%.3f,%.4f,%s" % r)
	print("FILMCUT %s | longest frame in the first 1.5 s: %.0f ms | black before the picture: %.0f ms | first picture after %.0f ms | freezes over 120 ms: %d, longest [at ms, ms] %s" % [
		_cut, worst_cut, dark, first, freezes.size(), str(freezes.slice(0, 6))]
		+ (" | longest frames after the film: %s ms" % str(ends.slice(-6)) if not ends.is_empty() else ""))
