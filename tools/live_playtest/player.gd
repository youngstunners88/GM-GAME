extends Node
## Plays one plan in the shipped game: {"room": id, "handoff": {}, "steps": [...]}. Input goes in as key and mouse events, the way a
## player's does. A step that places him somewhere is logged as PLACED, so a report never calls it walked.
## Steps: wait s | until expr [max s] | key K [s] | walk [x,z] [run] [max s] | face [x,z] or [x,y,z] | click | aim s | place [x,z] |
##        shot name | film name [frames] [every] | expect label expr | log expr. Expressions see c (room), s (session), gm (GameManager), p.

const TICK := 1.0 / 30.0
var args: Dictionary = {}
var s: Node
var passed := 0
var failed := 0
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
	load("res://src/episode2/session/ep2_playtest.gd").grant(s.armory, str(plan.get("preset", "dude")))
	s._segment = 0
	s._chain_id = str(plan.room)
	s._resume_handoff = plan.get("handoff", {})
	s._enter_chamber()
	s._resume_handoff = {}
	for i in 10: await get_tree().process_frame
	print("[LIVE] room %s beat %s at %s" % [plan.room, _beat(), _pos()])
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
		while t < end and Vector2(to.x - _pos().x, to.z - _pos().z).length() > stop:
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
	elif step.has("shot"):
		await _shot(step.shot)
	elif step.has("film"):
		for i in int(step.get("frames", 8)):
			await _shot("%s_%02d" % [step.film, i])
			for k in int(step.get("every", 6)): await _tick()
	elif step.has("expect"):
		var ok: bool = bool(_eval(step.is))
		if ok: passed += 1
		else: failed += 1
		print("[LIVE] [%s] %s  (beat %s, at %s)" % ["PASS" if ok else "FAIL", step.expect, _beat(), _pos()])
	elif step.has("log"):
		print("[LIVE] %s = %s" % [step.log, _eval(step.log)])


func _shot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [args.out, name_], 0.88)
	print("[LIVE] shot ", name_, " beat ", _beat(), " at ", _pos())
