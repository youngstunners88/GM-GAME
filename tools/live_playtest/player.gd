extends Node
## Plays one plan in the shipped game: {"room": id, "handoff": {}, "steps": [...]}. Input goes in as key and mouse events, the way a
## player's does. A step that places him somewhere is logged as PLACED, so a report never calls it walked.
## Steps: wait s | until expr [max s] | key K [s] | walk [x,z] [run] [max s] [stop expr] | face [x,z] or [x,y,z] | click | draw s (holds the trigger, then lets go) | aim s | place [x,z] |
##        spy {from, at, [fov], [own: with what he holds]} shot name [frames] [every] (a free camera, for what his own eyes cannot frame) | perf s label [max_ms] |
##        beat NAME (skips the story ahead) | bot script [max] [stop] [film] | ride s film [every s] (holds W) | rails s film [every s] (the runner's own autopilot) | shot name | film name [frames] [every] | expect label expr | log expr. Expressions see c (room), s (session), gm (GameManager), p.

const TICK := 1.0 / 30.0
var args: Dictionary = {}
var s: Node
var passed := 0
var failed := 0
var draw_all := false
var t := 0.0


func _ready() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(args.plan)))
	seed(7)
	var gm: Node = get_node("/root/GameManager")
	print("[LIVE] build ", ProjectSettings.get_setting("application/config/version", "?"))
	if get_tree().current_scene: get_tree().current_scene.queue_free()
	s = load("res://src/episode2/session/ep2_session_root.gd").new()
	add_child(s)
	s.configure(load("res://src/episode2/data/episode2_tracks.gd").LEGS if ResourceLoader.exists("res://src/episode2/data/episode2_tracks.gd") else _tracks(), true)
	if plan.room == "runner":                                    # the episode's own start: the mine carts, nothing granted
		s.start()
	else:
		if plan.get("preset", "dude") != "": load("res://src/episode2/session/ep2_playtest.gd").grant(s.armory, str(plan.get("preset", "dude")))
		s._segment = int(plan.get("segment", 0))
		s._chain_id = str(plan.room)
		s._resume_handoff = plan.get("handoff", {})
		s._enter_chamber()
		s._resume_handoff = {}
	for i in 10: await get_tree().process_frame
	print("[LIVE] room %s beat %s at %s" % [plan.room, _beat(), _pos()])
	draw_all = bool(plan.get("draw_all", false))
	RenderingServer.render_loop_enabled = draw_all   # only the photographed frames are drawn; the game itself runs every frame
	for step: Dictionary in plan.steps:
		await _do(step)
	print("LIVE_PLAY: %d passed, %d failed, %.0f s of game time" % [passed, failed, t])
	get_tree().quit(1 if failed else 0)


func _tracks() -> Array:
	for c in ProjectSettings.get_global_class_list():
		if c["class"] == "Episode2Tracks": return load(c.path).LEGS
	return []


func _c() -> Node: return s.get_active()
func _beat() -> String: return str(_c().get_beat_name()) if _c() and _c().has_method("get_beat_name") else "-"
func _pos() -> Vector3: return _c().get_player_position() if _c() and _c().has_method("get_player_position") else Vector3.ZERO


func _tick() -> void:
	await get_tree().physics_frame
	await get_tree().process_frame
	t += TICK


func _eval(text: String) -> Variant:
	var e := Expression.new()
	if e.parse(text, ["c", "s", "gm", "p"]) != OK:
		print("[LIVE] BAD EXPRESSION ", text, " ", e.get_error_text())
		return null
	var v: Variant = e.execute([_c(), s, get_node("/root/GameManager"), _pos()], self, false)
	if e.has_execute_failed():
		print("[LIVE] EXPRESSION FAILED ", text, " ", e.get_error_text())
		return null
	return v


## A class of the shipped game by name, for its constants and static functions.
func cls(name_: String) -> Variant:
	for c in ProjectSettings.get_global_class_list():
		if c["class"] == name_: return load(c.path)
	return null


## A place inside a town building, in the room's frame.
func town(piece: String, x: float, z: float, y: float = 0.0) -> Vector3:
	return cls("Ep2GoldTown").local_to_world(piece, Vector3(x, y, z))


## A point beside his eye, in the world: metres to his right, up and back. Hands are part of some gun models, so a camera finds them by place.
func by_eye(right: float, up: float, back: float) -> Vector3:
	return get_viewport().get_camera_3d().global_transform * Vector3(right, up, back)


func _key(name_: String, down: bool) -> void:
	var k := InputEventKey.new()
	k.physical_keycode = OS.find_keycode_from_string(name_)
	k.keycode = k.physical_keycode
	k.pressed = down
	Input.parse_input_event(k)


func _mouse(button: int, down: bool) -> void:
	var m := InputEventMouseButton.new()
	m.button_index = button
	m.pressed = down
	m.position = Vector2(get_window().size) * 0.5
	Input.parse_input_event(m)


func _turn(to: Vector3, pitch: bool) -> void:
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam == null: return
	for i in 14:
		var d: Vector3 = to - cam.global_position
		var f: Vector3 = -cam.global_basis.z
		var yaw: float = wrapf(atan2(d.x, d.z) - atan2(f.x, f.z), -PI, PI)
		var up: float = (atan2(d.y, Vector2(d.x, d.z).length()) - asin(clampf(f.y, -1, 1))) if pitch else 0.0
		if absf(yaw) < 0.015 and absf(up) < 0.02: return
		var m := InputEventMouseMotion.new()
		m.relative = Vector2(-yaw, -up) * 220.0
		Input.parse_input_event(m)
		await _tick()


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2]) if a.size() == 3 else Vector3(a[0], _pos().y + 1.5, a[1])


func _target(v: Variant) -> Vector3:
	if v is String:
		var got: Variant = _eval(v)
		return got if got is Vector3 else _pos()
	return _v(v)


func _do(step: Dictionary) -> void:
	if step.has("wait"):
		for i in int(float(step.wait) / TICK): await _tick()
	elif step.has("until"):
		var end: float = t + float(step.get("max", 20))
		while t < end and not _eval(step.until): await _tick()
		print("[LIVE] until %s -> %s" % [step.until, _eval(step.until)])
	elif step.has("key"):
		_key(step.key, true)
		for i in maxi(2, int(float(step.get("for", 0.1)) / TICK)): await _tick()
		_key(step.key, false)
		await _tick()
	elif step.has("walk"):
		var to: Vector3 = _target(step.walk)
		var stop: float = float(step.get("within", 1.2))
		var end: float = t + float(step.get("max", 40))
		var from: Vector3 = _pos()
		_key("W", true)
		if step.get("run", false): _key("Shift", true)
		while t < end and not (step.has("stop") and _eval(step.stop) == true) and Vector2(to.x - _pos().x, to.z - _pos().z).length() > stop:
			await _turn(Vector3(to.x, 0, to.z), false)
			await _tick()
		_key("W", false)
		_key("Shift", false)
		await _tick()
		var left: float = Vector2(to.x - _pos().x, to.z - _pos().z).length()
		print("[LIVE] walked %s -> %s, %.1f m from the target" % [from, _pos(), left])
	elif step.has("face"):
		await _turn(_target(step.face), true)
	elif step.has("click"):
		_mouse(MOUSE_BUTTON_LEFT, true)
		await _tick(); await _tick()
		_mouse(MOUSE_BUTTON_LEFT, false)
		await _tick()
	elif step.has("draw"):                                     # hold the trigger so many seconds, then let go
		_mouse(MOUSE_BUTTON_LEFT, true)
		for i in int(float(step.draw) / TICK): await _tick()
		_mouse(MOUSE_BUTTON_LEFT, false)
		await _tick()
	elif step.has("aim"):
		_mouse(MOUSE_BUTTON_RIGHT, true)
		for i in int(float(step.aim) / TICK): await _tick()
	elif step.has("unaim"):
		_mouse(MOUSE_BUTTON_RIGHT, false)
		await _tick()
	elif step.has("place"):
		var at: Vector3 = _target(step.place)
		_c()._player_pos = Vector3(at.x, _c()._player_pos.y, at.z)
		if "_prev_player" in _c(): _c()._prev_player = _c()._player_pos
		print("[LIVE] PLACED at ", _c()._player_pos)
		for i in 10: await _tick()
	elif step.has("beat"):
		_c()._advance_to(int(_c().Beat[step.beat]))
		print("[LIVE] SKIPPED to beat ", step.beat)
		for i in 5: await _tick()
	elif step.has("bot"):
		await _bot(step)
	elif step.has("rails"):
		await _rails(step)
	elif step.has("ride"):
		var until: float = t + float(step.ride)
		var n: int = 0
		_key("W", true)
		while t < until:
			await _shot("%s_%02d" % [step.film, n])
			n += 1
			for k in int(float(step.get("every", 1.5)) / TICK): await _tick()
		_key("W", false)
	elif step.has("spy"):
		for i in int(step.get("frames", 1)):
			await _spy(step.spy, step.shot if not step.has("frames") else "%s_%02d" % [step.shot, i])
			for k in int(step.get("every", 6)) if step.has("frames") else 0: await _tick()
	elif step.has("perf"):
		await _perf(step)
	elif step.has("shot"):
		await _shot(step.shot)
	elif step.has("film"):
		for i in int(step.get("frames", 8)):
			await _shot("%s_%02d" % [step.film, i])
			for k in int(step.get("every", 6)): await _tick()
	elif step.has("expect"):
		var ok: bool = _eval(step.is) == true
		if ok: passed += 1
		else: failed += 1
		print("[LIVE] [%s] %s  (beat %s, at %s)" % ["PASS" if ok else "FAIL", step.expect, _beat(), _pos()])
	elif step.has("log"):
		print("[LIVE] %s = %s" % [step.log, _eval(step.log)])


## A scripted player's hands from the repo (`step(room, delta)`), until its time or its stop condition.
func _bot(step: Dictionary) -> void:
	var bot: RefCounted = (load("%s/%s" % [args.repo, step.bot]) as GDScript).new()
	if step.get("idle", false): bot.set("idle", true)
	var room: Node = _c()
	var end: float = t + float(step.get("max", 60))
	var next: float = t
	var n: int = 0
	while t < end and _c() == room and not (step.has("stop") and _eval(step.stop)):
		bot.step(room, TICK)
		if step.has("film") and t >= next:
			await _shot("%s_%02d" % [step.film, n])
			n += 1
			next = t + float(step.get("every", 8))
		await _tick()
	if _c() == room: room.set_move_input(Vector2.ZERO)


## The mine carts, driven by the game's own RunnerAutopilot (the player its solvability gate uses), until the run ends.
func _rails(step: Dictionary) -> void:
	var pilot: Variant = cls("RunnerAutopilot")
	var run: Node = _c()
	var end: float = t + float(step.rails)
	var next: float = t
	var n: int = 0
	while t < end and _c() == run and is_instance_valid(run) and run.has_method("get_distance"):
		pilot.tick(run)
		if t >= next and step.has("film"):
			await _shot("%s_%02d" % [step.film, n])
			print("[LIVE] rails %.0f m, hearts %d, coins %d, carts %s" % [run.get_distance(), run.get_health(), run.get_gold(), run.get_carts_alive()])
			n += 1
			next = t + float(step.get("every", 8))
		await _tick()
	print("[LIVE] rails over: room %s" % [str(_c().scene_file_path) if _c() else "none"])


func _shot(name_: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [args.out, name_], 0.88)
	RenderingServer.render_loop_enabled = draw_all
	print("[LIVE] shot ", name_, " beat ", _beat(), " at ", _pos())


## A picture from a camera of the test player's own, never the player's view.
func _spy(at: Dictionary, name_: String) -> void:
	var own: Camera3D = get_viewport().get_camera_3d()
	var cam := Camera3D.new()
	cam.near = 0.05
	cam.far = own.far if own else 600.0
	cam.fov = float(at.get("fov", 50))
	if own: cam.environment = own.environment
	add_child(cam)
	var held: Dictionary = {}                         # what he holds hangs on his own camera: this camera does not draw that layer
	for n in (own.find_children("*", "VisualInstance3D", true, false) if own else []):
		if at.get("own", false): break                 # "own": true photographs what he holds, from beside it
		held[n] = n.layers
		n.layers = 1 << 19
	cam.cull_mask &= ~(1 << 19)
	cam.look_at_from_position(_target(at.from), _target(at.at))
	RenderingServer.render_loop_enabled = true
	for i in 2:
		cam.make_current()
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [args.out, name_], 0.88)
	RenderingServer.render_loop_enabled = draw_all
	for n in held:
		if is_instance_valid(n): n.layers = held[n]
	if own and is_instance_valid(own): own.make_current()
	cam.queue_free()
	print("[LIVE] SPY shot ", name_, " beat ", _beat(), " at ", _pos())


## The longest single frame over a stretch of play, nothing drawn: a freeze shows here, the phone's frame rate does not.
func _perf(step: Dictionary) -> void:
	var end: int = Time.get_ticks_msec() + int(float(step.perf) * 1000.0)
	var last: int = Time.get_ticks_usec()
	var worst: float = 0.0
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	var ok: bool = worst <= float(step.get("max_ms", 350))
	if ok: passed += 1
	else: failed += 1
	print("[LIVE] [%s] %s: longest frame %.0f ms (room %s, beat %s)" % ["PASS" if ok else "FAIL", step.label, worst, s._chain_id, _beat()])
