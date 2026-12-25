extends "player.gd"
## Plays an Episode 1 plan (side-scroller) in the shipped game: {"scene": path, "level": n, "steps": [...]}. Real key events, like player.gd.
## c is the current scene, p his position (x, y, 0), gm GameManager, s his Player node.
## Steps besides player.gd's wait, until, key, click, shot, film, expect, log and perf:
##   go x [max s] [stop expr] (runs there, jumps gaps, walls and enemies) | at [x,y] (logged as PLACED) | press "Button text" |
##   fight s [film] (attacks the boss with J, jumps, keeps his hearts up and says so) | call expr | scene PATH

const GROUND := 1
## The web build loads scenes in one go; this desktop engine loads them on a thread, where Episode 1's scripts do not compile. Holding them
## ready makes every scene change here work as it does on itch.
const WARM := ["ui/main_menu", "level/level_01_smoke_realm", "level/level_02_crystal_caverns", "level/level_03_gold_rush", "level/secret_realm",
	"level/diamond_vault_realm", "level/fort_knox_realm", "dashmode/blaze_rush", "protocol_portals/PortalExplorer", "protocol_portals/StudyRoom",
	"protocol_portals/rooms/smoke/ReadingRing", "protocol_portals/rooms/diamonds/PressureStudy", "protocol_portals/rooms/gold/ClaimOffice",
	"episode2/ep2_entry"]
var warm: Array = []


func _ready() -> void:
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(args.plan)))
	seed(7)
	var gm: Node = get_node("/root/GameManager")
	print("[LIVE] build ", ProjectSettings.get_setting("application/config/version", "?"))
	for path in WARM: warm.append(load("res://src/%s.tscn" % path))
	if plan.has("level"):
		gm.highest_unlocked_level = maxi(gm.highest_unlocked_level, int(plan.level))
		gm.current_level = int(plan.level)
	await _open(str(plan.scene))
	draw_all = bool(plan.get("draw_all", false))
	RenderingServer.render_loop_enabled = draw_all
	for step: Dictionary in plan.steps:
		await _do(step)
	print("LIVE_PLAY: %d passed, %d failed, %.0f s of game time" % [passed, failed, t])
	get_tree().quit(1 if failed else 0)


func _open(path: String) -> void:
	var state: Node = get_node("/root/StateMachine")
	state.change_state(5)                                    # TRANSITIONING, as the router does before every change of scene
	get_tree().change_scene_to_file(path)
	for i in 20: await _tick()
	print("[LIVE] scene %s at %s" % [path, _pos()])


func _c() -> Node: return get_tree().current_scene
func _beat() -> String: return _c().scene_file_path.get_file() if _c() else "-"
func hero() -> Node2D: return get_tree().get_first_node_in_group("player") as Node2D
func _pos() -> Vector3:
	var h: Node2D = hero()
	return Vector3(h.global_position.x, h.global_position.y, 0) if h else Vector3.ZERO


func _eval(text: String) -> Variant:
	s = hero()
	return super(text)


## The first shown button whose text holds `words`.
func button(words: String) -> BaseButton:
	for b in get_tree().root.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and words.to_lower() in str(b.text).to_lower(): return b
	return null


## Every line of text on the screen, for the log.
func words() -> String:
	var out: PackedStringArray = []
	for n in get_tree().root.find_children("*", "Control", true, false):
		if (n is Label or n is Button or n is RichTextLabel) and n.is_visible_in_tree() and str(n.text).strip_edges() != "":
			out.append(str(n.text).strip_edges().replace("\n", " / "))
	return " | ".join(out)


func boss() -> Node2D:
	return get_tree().get_first_node_in_group("boss") as Node2D


func _solid(from: Vector2, to: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(from, to, GROUND)
	var h: Node2D = hero()
	if h is CollisionObject2D: q.exclude = [h.get_rid()]
	return not h.get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _enemy_ahead(way: float) -> bool:
	for g in ["enemy", "enemies", "hazard"]:
		for e in get_tree().get_nodes_in_group(g):
			if not (e is Node2D) or not hero(): continue
			var d: Vector2 = e.global_position - hero().global_position
			if d.x * way > 0.0 and absf(d.x) < 110.0 and absf(d.y) < 70.0: return true
	return false


func _go(step: Dictionary) -> void:
	var end: float = t + float(step.get("max", 40))
	var room: Node = _c()
	var from: Vector3 = _pos()
	var held: String = ""
	var jump_left: int = 0
	var last: float = _pos().x
	var stuck: int = 0
	var falls: int = 0
	var spare: bool = true                                   # one jump in the air, as the game promises
	while t < end and _c() == room and hero() and not (step.has("stop") and _eval(step.stop) == true):
		var x: float = _pos().x
		if absf(float(step.go) - x) < float(step.get("within", 14)): break
		if absf(x - last) > 220.0:
			falls += 1
			print("[LIVE] sent back from x %.0f to %.0f" % [last, x])
		var way: float = signf(float(step.go) - x)
		var want: String = "D" if way > 0 else "A"
		if want != held:
			if held != "": _key(held, false)
			_key(want, true)
			held = want
		stuck = stuck + 1 if absf(x - last) < 0.5 else 0
		last = x
		var at: Vector2 = hero().global_position
		var floor_ok: bool = hero().is_on_floor() if hero().has_method("is_on_floor") else true
		var gap: bool = not _solid(at + Vector2(way * 44, 0), at + Vector2(way * 44, 170))
		if floor_ok: spare = true
		if jump_left > 0:
			jump_left -= 1
			if jump_left == 0: _key("Space", false)
		elif (floor_ok and (gap or stuck > 6 or _enemy_ahead(way))) or (spare and not floor_ok and hero().velocity.y > 60 and not _solid(at, at + Vector2(way * 60, 220))):
			_key("Space", true)
			spare = floor_ok
			jump_left = 9
		await _tick()
	if held != "": _key(held, false)
	_key("Space", false)
	await _tick()
	print("[LIVE] ran %s -> %s, sent back %d times" % [from, _pos(), falls])


func _fight(step: Dictionary) -> void:
	var end: float = t + float(step.fight)
	var gm: Node = get_node("/root/GameManager")
	var held: String = ""
	var helped: int = 0
	var n: int = 0
	var next: float = t
	var i: int = 0
	var flee: int = 0
	var room: Node = _c()
	while t < end and _c() == room and hero():
		var b: Node2D = boss()
		if step.has("film") and t >= next:
			await _shot("%s_%02d" % [step.film, n])
			n += 1
			next = t + float(step.get("every", 5))
		if b == null: break
		if int(gm.player_health) < 2:
			gm.heal(3)
			helped += 1
		var body: Vector2 = b.global_position + (Vector2(112, 105) if "HURTBOX_CENTER" in b else Vector2.ZERO)
		var dx: float = body.x - hero().global_position.x
		var toward: String = "D" if dx > 0 else "A"
		var away: String = "A" if dx > 0 else "D"
		var faces: bool = signf(dx) == (1.0 if hero().input_handler.facing_right else -1.0)
		var near: float = float(step.get("near", 240))
		if flee > 0: flee -= 1
		elif absf(dx) < near: flee = 16                       # his touch ends the attempt: run, then turn and throw
		var want: String = away if flee > 0 else (toward if absf(dx) > near + 140 or not faces else "")
		if want != held:
			if held != "": _key(held, false)
			if want != "": _key(want, true)
			held = want
		if i % 14 == 0: _key("J", true)
		if i % 14 == 4: _key("J", false)
		if i % 40 == 10: _key("Space", true)
		if i % 40 == 22: _key("Space", false)
		i += 1
		await _tick()
	for k in [held, "J", "Space"]:
		if k != "": _key(k, false)
	print("[LIVE] fight over after %.0f s, boss %s, HELPED with hearts %d times" % [t - (end - float(step.fight)), "gone" if boss() == null else "health %s" % boss().get("health"), helped])


func _do(step: Dictionary) -> void:
	if step.has("go"):
		await _go(step)
	elif step.has("at"):
		hero().global_position = Vector2(step.at[0], step.at[1])
		print("[LIVE] PLACED at ", step.at)
		for i in 10: await _tick()
	elif step.has("press"):
		var b: BaseButton = button(step.press)
		print("[LIVE] press %s -> %s" % [step.press, b])
		if b: b.pressed.emit()
		for i in 5: await _tick()
	elif step.has("fight"):
		await _fight(step)
	elif step.has("call"):
		print("[LIVE] CALLED %s -> %s" % [step.call, _eval(step.call)])
	elif step.has("scene"):
		await _open(step.scene)
	else:
		await super(step)
