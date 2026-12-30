extends Node
## Gate for the film -> target-practice transition (founder 2026-10-04: "a long period of blank screen that
## delays for no reason. Fix it, I want smooth transitions"). The hideout must be BUILT WHILE THE FILM PLAYS
## (hidden behind the full-screen film), so the cut is instant - never built on black after the film ends.
## Run: godot --headless res://tests/ep2_transition_prebuild_test.tscn

const SMELT := preload("res://src/episode2/chamber/smelting_facility.tscn")
var _fail: int = 0

func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok: print("  [PASS] %s" % label)
	else:
		_fail += 1
		print("  [FAIL] %s %s" % [label, detail])


## The technical film lines a player could read right now: every visible text in the tree that carries the film's report.
func _film_lines_on_screen() -> Array[String]:
	var found: Array[String] = []
	for n in get_tree().root.find_children("*", "", true, false):
		var shown: bool = (n is CanvasItem and (n as CanvasItem).is_visible_in_tree()) or (n is Node3D and (n as Node3D).is_visible_in_tree())
		if not shown or not ("text" in n):
			continue
		var text: String = str(n.get("text"))
		if text.begins_with("FILM ") or text.contains("picture reached") or text.contains("[VIDEO]"):
			found.append(text)
	return found


## The hideout as it is when the video file is missing: the film is played in the engine instead.
func _check_fallback_is_clean() -> void:
	var c: SmeltingFacilityChamber = SMELT.instantiate()
	var no_video := GDScript.new()
	no_video.source_code = "extends SmeltingFacilityChamber\nfunc _start_video_film() -> bool:\n\treturn false\n"
	no_video.reload()
	c.set_script(no_video)
	c.intro_film = true
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	await get_tree().process_frame
	_check("without the video file the film plays in the engine", c.get_video_film() == null and c.get_beat_name() == "CINEMATIC", c.get_beat_name())
	var lines: Array[String] = _film_lines_on_screen()
	_check("...and 0 technical film lines are on the screen there either", lines.is_empty(), "%d: %s" % [lines.size(), lines])
	c.queue_free()
	await get_tree().process_frame


func _ready() -> void:
	print("EP2 TRANSITION PREBUILD:")
	var c: SmeltingFacilityChamber = SMELT.instantiate()
	c.intro_film = true
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	await get_tree().process_frame
	if c.get_video_film() == null:
		# No video in this build -> the in-engine film path; nothing to gate here.
		_check("the founder's film is in the build (else skip)", false, "video missing")
		print("EP2_TRANSITION_PREBUILD: %s" % ("ALL PASS" if _fail == 0 else "FAIL (%d)" % _fail))
		c.queue_free()
		get_tree().quit(_fail)
		return
	# a JUMP key still held from the runner must NOT skip the film (founder: "the video isn't playing")
	Input.action_press("jump")
	for i in 150:                                  # 2.5 s of held jump
		c.step(1.0 / 60.0)
	_check("a JUMP held from the runner does not skip the film", c.get_beat_name() == "CINEMATIC" and c.get_video_film() != null and not c.get_video_film().is_done())
	Input.action_release("jump")
	var vf0 = c.get_video_film()
	for i in 90:
		c.step(1.0 / 60.0)
	Input.action_press("jump")
	for i in 70:                                   # a deliberate NEW hold (> 0.9 s) after releasing does skip
		c.step(1.0 / 60.0)
	Input.action_release("jump")
	_check("...but releasing and holding JUMP again (the hint) still skips it", vf0.is_done() or vf0.is_finishing() or c.get_beat_name() != "CINEMATIC")
	c.queue_free()
	await get_tree().process_frame
	c = SMELT.instantiate()
	c.intro_film = true
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	await get_tree().process_frame
	_check("while the film plays, the room is NOT built yet (first second)", not c._room_built)
	# drive the film a few seconds (its own clock) - the room must build behind it
	var worst_ms: float = 0.0
	var t_prev: int = Time.get_ticks_msec()
	for i in int(c.PREBUILD_AT * 60.0) + 40:
		c.step(1.0 / 60.0)
		if i % 4 == 0:                  # let real frames pass so the SLICED build can run, and time each one
			await get_tree().process_frame
			var now: int = Time.get_ticks_msec()
			worst_ms = maxf(worst_ms, float(now - t_prev))
			t_prev = now
	var guard: int = 0
	while not c._room_ready and guard < 600:
		guard += 1
		var t0: int = Time.get_ticks_msec()
		await get_tree().process_frame
		worst_ms = maxf(worst_ms, float(Time.get_ticks_msec() - t0))
	_check("the hideout is built DURING the film, before it ends (no blank-screen build at the cut)", c._room_built and c._room_ready)
	print("PREBUILD worst frame while building behind the film: %.0f ms" % worst_ms)
	_check("...and no single frame while building stalled the film for more than 450 ms (was ~900 ms in one block)", worst_ms < 450.0, "%.0f ms" % worst_ms)
	_check("...and the film is still playing over it (still CINEMATIC)", c.get_beat_name() == "CINEMATIC")
	_check("while the film covers the screen the 3D pass is OFF (it starved the decoder on weak GPUs)", c.get_viewport().disable_3d)
	_check("the five-target range exists behind the film", c._mold_nodes.size() == 5)
	# Shader work holds a frame up, so it happens only where the film is silent and nearly still.
	Ep2LookWarm.forced = true
	var film_s: float = c.FILM_QUIET[0].x - 1.0
	for frame in 30:
		c._warm_looks_behind_film(0.016, film_s)
	_check("no shader work runs while the film moves", c._film_looks == null)
	var slow := SmeltingFacilityChamber.new()
	slow._room_ready = true
	for i in 30:
		slow._warm_looks_behind_film(0.085, film_s)
	slow._warm_looks_behind_film(0.016, c.FILM_QUIET[1].x)
	_check("slow playback reserves the renderer for the film and the real room", slow._film_direct_draw and slow._film_looks == null)
	slow.free()
	var long_quiet: Vector2 = c.FILM_QUIET[1]
	film_s = long_quiet.x + 0.05
	c._warm_looks_behind_film(0.016, film_s)
	_check("in a quiet moment the first view he lands on is prepared first", c._film_looks != null and c._film_looks_landing and c._film_looks.waiting() > 0)
	var remaining: int = c._film_looks.waiting()
	c._warm_looks_behind_film(0.016, film_s)
	_check("...one look a frame", c._film_looks.waiting() == remaining - 1)
	film_s = long_quiet.y - 0.1
	remaining = c._film_looks.waiting()
	c._warm_looks_behind_film(0.3, film_s)
	_check("...and none starts that would outlast the quiet", c._film_looks.waiting() == remaining)
	c._film_look_left = 0.1
	c._warm_looks_behind_film(0.5, long_quiet.x)
	c._warm_looks_behind_film(0.016, long_quiet.x)
	_check("one look that outlasted the quiet is the film's last", c._film_looks.waiting() == remaining)
	_check("a costly hidden draw prevents another warm-up at the cut", c._film_direct_draw)
	var speech := true
	for q in c.FILM_QUIET:
		speech = speech and c.quiet_left(q.x - 0.01) == 0.0 and c.quiet_left(q.y) == 0.0 and q.y - q.x < 1.5
	_check("the quiet moments are short and end on time", speech)
	c._film_looks.finish()
	c._drop_film_looks_view()
	Ep2LookWarm.forced = false
	# finish the film: the cut must be immediate (room already there), landing in the lesson
	var vf = c.get_video_film()
	vf.skip()
	_check("a skip keeps the film's picture on the screen, never black", vf.is_holding_picture() and vf._last_frame.visible and vf._last_frame.texture != null)
	_check("...stopped where he skipped, so it cannot run into a dark shot", vf._video.paused)
	vf.show_wait(0.4)
	_check("a short wait shows no bar", vf._wait_bar == null)
	vf._wait_since_ms -= 1000
	vf.show_wait(0.4)
	_check("...a longer one does", vf._wait_bar != null and is_equal_approx(vf._wait_bar.size.x, 0.4 * vf.WAIT_BAR_SIZE.x))
	vf.show_wait(0.1)
	vf._letterbox()
	_check("layout and late callbacks preserve progress", is_equal_approx(vf._wait_bar.size.x, 0.4 * vf.WAIT_BAR_SIZE.x))
	var held: TextureRect = vf._last_frame
	for i in 8:
		c.step(1.0 / 60.0)
		await get_tree().process_frame
	_check("the picture dissolves into the room (%.2f)" % (held.modulate.a if is_instance_valid(held) else 0.0), not is_instance_valid(held) or held.modulate.a < 1.0)
	_check("...and the 3D pass is back on once the film is over", not c.get_viewport().disable_3d)
	_check("the film ends straight into the range lesson (VERB_TEACH / LEAD)",
		c.get_beat_name() == "VERB_TEACH", c.get_beat_name())
	var lines: Array[String] = _film_lines_on_screen()
	_check("after the film 0 technical film lines are on the hideout screen", lines.is_empty(), "%d: %s" % [lines.size(), lines])
	c.queue_free()
	await get_tree().process_frame
	await _check_fallback_is_clean()
	var end := Ep2VideoFilm.new()
	end.hold_picture = true
	end.prepare(SmeltingFacilityChamber.FILM_VIDEO, SmeltingFacilityChamber.FILM_SECONDS)
	add_child(end)
	end._last_pos = end.seconds
	end._on_player_finished()
	_check("the decoder rewind keeps the last film audio position", is_equal_approx(end.last_song_position, end.seconds - end.song_video_offset))
	end.show_wait(0.6, true)
	_check("progress is visible before the first cold draw", end._wait_bar != null)
	end._process(0.016)
	_check("natural end keeps progress without displaying a rewound decoder", not end._video.visible and not end.is_holding_picture() and end._wait_bar != null and is_equal_approx(end._wait_bar.size.x, 0.6 * end.WAIT_BAR_SIZE.x))
	end.release()
	end._process(0.016)
	_check("the loader cannot reappear during the dissolve", end._wait_bar == null)
	var session := Ep2SessionRoot.new()
	add_child(session)
	session.set_process(false)
	session._prepare_surface()
	session._prepare_surface()
	var woods := session._surface
	var viewport := session._surface_view
	var lift := MineLiftChamber.new()
	session.add_child(lift)
	session._active = lift
	session._on_prebuild_requested("woods_quad")
	_check("boarding adopts the same partially built forest and viewport", session._pb_node == woods and session._pb_vp == viewport and session._surface == null and session._surface_view == null)
	session.queue_free()
	await get_tree().process_frame
	print("EP2_TRANSITION_PREBUILD: %s" % ("ALL PASS" if _fail == 0 else "FAIL (%d)" % _fail))
	get_tree().quit(_fail)
