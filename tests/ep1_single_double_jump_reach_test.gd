extends Node
## Every deck, ladder, door and boss gate of Levels 1-3 (and the Fort Knox stair) reached by the real player in the real level with at most
## one ground jump, one air jump and one air dash per attempt. Enemies, power-ups and triggers are taken out, so nothing helps or hurts.
## Run: godot --headless --fixed-fps 60 res://tests/ep1_single_double_jump_reach_test.tscn [-- level=1]

const BOX := 32.0
const LEVELS := {
	1: {"scene": "res://src/level/level_01_smoke_realm.tscn", "gate": 2800.0,
		"doors": {"Blaze portal": Rect2(1422, 214, 56, 72), "Smoke Lounge door": Rect2(2330, 222, 40, 56), "protocol portal": Rect2(2080, 610, 40, 40)}},
	2: {"scene": "res://src/level/level_02_crystal_caverns.tscn", "gate": 3700.0,
		"doors": {"Blaze portal": Rect2(2072, 244, 56, 72), "Diamond Vault door": Rect2(2402, 540, 96, 110), "protocol portal": Rect2(3280, 610, 40, 40)}},
	3: {"scene": "res://src/level/level_03_gold_rush.tscn", "gate": 3700.0,
		"doors": {"Blaze portal": Rect2(2572, 264, 56, 72), "Fort Knox door": Rect2(2642, 540, 96, 110), "protocol portal": Rect2(3080, 610, 40, 40)}},
	4: {"scene": "res://src/level/fort_knox_realm.tscn", "gate": 0.0, "doors": {}},
}

var p: Player
var level: Node
var failed: int = 0
var checks: int = 0
var tries: int = 0

func _ready() -> void:
	var only: int = 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("level="): only = int(a.trim_prefix("level="))
	print("EP1 SINGLE DOUBLE JUMP REACH:")
	for n: int in LEVELS:
		if only == 0 or only == n: await _level(n)
	print("EP1_SINGLE_DOUBLE_JUMP_REACH: %s (%d checks, %d attempts)" % ["ALL PASS" if failed == 0 else "%d FAILED" % failed, checks, tries])
	get_tree().quit(1 if failed else 0)

func _check(what: String, ok: bool, seen: String) -> void:
	checks += 1
	if not ok: failed += 1
	print("  [%s] %s: %s" % ["PASS" if ok else "FAIL", what, seen])

func _quiet(n: Node) -> void:
	for g in ["enemy", "enemies", "hazard", "powerup", "collectible"]:
		if n.is_in_group(g):
			n.queue_free()
			return
	if n is Area2D and not n.is_in_group("ladder"): n.set_deferred("monitoring", false)
	for c in n.get_children(): _quiet(c)

## A solid thing he can stand on: {shape, name}. Tops are read live, because clouds and carts move.
func _decks(n: Node, out: Array) -> void:
	if n is CollisionShape2D and n.shape is RectangleShape2D and not n.disabled:
		var b: Node = n.get_parent()
		if (b is StaticBody2D or b is AnimatableBody2D) and b.collision_layer & 1:
			var r: Rect2 = _rect(n)
			if r.size.x >= 20.0 and r.position.y > 40.0 and r.size.y < 200.0:
				out.append({"shape": n, "name": "%s (%d,%d)" % [b.get_script().resource_path.get_file().get_basename() if b.get_script() else "deck", r.position.x, r.position.y]})
	for c in n.get_children(): _decks(c, out)

func _rect(s: CollisionShape2D) -> Rect2:
	var size: Vector2 = (s.shape as RectangleShape2D).size
	return Rect2(s.global_position - size / 2.0, size)

## Another deck lies so close above all of it that he does not fit in between.
func _roofed(d: Dictionary, decks: Array) -> bool:
	var r: Rect2 = _rect(d.shape)
	for o in decks:
		var a: Rect2 = _rect(o.shape)
		if a.end.y <= r.position.y and r.position.y - a.end.y < BOX and a.position.x <= r.position.x and a.end.x >= r.end.x: return true
	return false

func _release() -> void:
	for a in ["jump", "dash", "sprint", "move_left", "move_right", "move_up"]: Input.action_release(a)

func _level(n: int) -> void:
	_release()
	if StateMachine.is_playing(): StateMachine.change_state(StateMachine.State.TRANSITIONING)
	GameManager.current_level = mini(n, 3)
	level = load(LEVELS[n].scene).instantiate()
	add_child(level)
	await _frames(3)
	if not StateMachine.is_playing():
		StateMachine.change_state(StateMachine.State.TRANSITIONING)
		StateMachine.change_state(StateMachine.State.PLAYING)
	_quiet(level)
	await _frames(3)
	p = get_tree().get_first_node_in_group("player")
	var decks: Array = []
	_decks(level, decks)
	decks = decks.filter(func(d: Dictionary) -> bool: return not _roofed(d, decks))
	var ground: Array = decks.filter(func(d: Dictionary) -> bool: return _rect(d.shape).position.y >= 600.0)
	var start: Dictionary = ground[0]
	for d in ground:
		if _rect(d.shape).position.x < _rect(start.shape).position.x: start = d
	start.how = "start"
	var reached: Array = [start]
	var left: Array = decks.filter(func(d: Dictionary) -> bool: return d != start)
	var ladders: Array = get_tree().get_nodes_in_group("ladder")
	var moved: bool = true
	while moved and not left.is_empty():
		moved = false
		for l in ladders.duplicate():
			if await _climb(l):
				ladders.erase(l)
				moved = true
				print("  [PASS] %d climbs the ladder %s, stands at %s" % [n, l.global_position, p.global_position])
				for d in left.duplicate():
					if _on(d):
						d.how = "up the ladder"
						reached.append(d)
						left.erase(d)
		for d in left.duplicate():
			var how: String = await _reach(d, reached)
			if how == "" and d.shape.get_parent() is AnimatableBody2D:       # clouds and carts: go again when they have moved on
				for again in 3:
					await _frames(77)
					if how == "": how = await _reach(d, reached)
			if how != "":
				d.how = how
				reached.append(d)
				left.erase(d)
				moved = true
	print(" level %d" % n)
	for d in decks: _check("%d stands on %s" % [n, d.name], d.has("how"), d.get("how", "NOT REACHED"))
	for l in ladders:
		_check("%d climbs the ladder %s" % [n, l.global_position], false, "NOT CLIMBED, ends at %s" % p.global_position)
	for door: String in LEVELS[n].doors:
		var how: String = await _reach({"area": LEVELS[n].doors[door], "name": door}, reached)
		_check("%d touches the %s" % [n, door], how != "", how if how != "" else "NOT REACHED")
	if LEVELS[n].gate > 0.0:
		var far: float = 0.0
		for d in reached:
			if _rect(d.shape).position.y >= 600.0: far = maxf(far, _rect(d.shape).end.x)
		_check("%d reaches the boss gate" % n, far > LEVELS[n].gate + 100.0, "ground reached to x %.0f, gate at %.0f" % [far, LEVELS[n].gate])
	level.queue_free()
	await _frames(3)

func _frames(n: int) -> void:
	for i in n: await get_tree().physics_frame

func _goal(d: Dictionary) -> Rect2:
	return d.area if d.has("area") else _rect(d.shape)

func _reach(d: Dictionary, reached: Array) -> String:
	var to: Rect2 = _goal(d)
	var near: Array = []
	for r in reached:
		var a: Rect2 = _rect(r.shape)
		var gap: float = maxf(0.0, maxf(to.position.x - a.end.x, a.position.x - to.end.x))
		var low: float = to.end.y if d.has("area") else to.position.y
		if a.position.y - low < 230.0 and gap < 460.0: near.append([gap + absf(a.position.y - low), r])
	near.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for dash in [false, true]:
		for n: Array in near:
			for side in [-1.0, 1.0]:
				for sprint in [true, false]:
					for fall in [-20.0, 160.0, 320.0]:
						if await _attempt(n[1], d, side, sprint, fall, dash):
							return "from %s%s%s" % [n[1].name, ", sprinting" if sprint else "", ", with a dash" if dash else ""]
	return ""

func _steer(want: float) -> void:
	var dx: float = want - p.global_position.x
	Input.action_release("move_left")
	Input.action_release("move_right")
	if absf(dx) > 5.0: Input.action_press("move_right" if dx > 0.0 else "move_left")

## One go: run up, jump at the edge, jump once more when falling at `fall` px/s, and land on (or touch) the goal.
func _attempt(from: Dictionary, d: Dictionary, side: float, sprint: bool, fall: float, dash: bool) -> bool:
	tries += 1
	_release()
	var a: Rect2 = _rect(from.shape)
	var to: Rect2 = _goal(d)
	var beside: float = to.position.x - BOX - 6.0 if side < 0.0 else to.end.x + 6.0
	var edge: float = clampf(beside, a.position.x - 14.0, a.end.x - 18.0)
	var back: float = clampf(edge + side * 90.0, a.position.x, a.end.x - BOX)
	p.global_position = Vector2(back, a.position.y - BOX - 1.0)
	p.velocity = Vector2.ZERO
	GameManager.player_health = GameManager.max_health
	await _frames(3)
	if not p.is_on_floor(): return false
	if sprint: Input.action_press("sprint")
	var jumps: int = 0
	var since: int = 0
	var dashed: bool = false
	var way: float = signf(edge - back)
	for i in 230:
		to = _goal(d)
		var feet: float = p.global_position.y + BOX
		if jumps == 0:
			_steer(edge + way * 20.0)
			if way == 0.0 or (edge - p.global_position.x) * way < 8.0:
				if not p.is_on_floor(): return false
				Input.action_press("jump")
				jumps = 1
		else:
			since += 1
			beside = to.position.x - BOX - 6.0 if side < 0.0 else to.end.x + 6.0
			var solid: bool = not d.has("area") and not (d.shape as CollisionShape2D).one_way_collision
			_steer(beside if solid and feet > to.position.y + 1.0 else to.get_center().x - BOX / 2.0)
			if since > 3 and jumps == 1 and p.velocity.y >= 0.0 and Input.is_action_pressed("jump"):
				Input.action_release("jump")
			elif since > 3 and jumps == 1 and p.velocity.y >= fall and not p.is_on_floor():
				Input.action_press("jump")
				jumps = 2
			elif jumps == 2 and dash and not dashed and p.velocity.y > 0.0:
				Input.action_press("dash")
				dashed = true
		await get_tree().physics_frame
		if d.has("area"):
			if (d.area as Rect2).intersects(Rect2(p.global_position, Vector2(BOX, BOX))):
				_release()
				return true
		elif since > 3 and p.is_on_floor():
			if _on(d):
				_release()
				return true
		if since > 3 and p.is_on_floor(): break
		if p.global_position.y > 690.0 or p.global_position.y > to.end.y + 330.0: break
	_release()
	return false

func _on(d: Dictionary) -> bool:
	var r: Rect2 = _rect(d.shape)
	return p.is_on_floor() and absf(p.global_position.y + BOX - r.position.y) < 4.0 and p.global_position.x + BOX > r.position.x and p.global_position.x < r.end.x

## Up the ladder from its foot, holding only "up", from its middle and from either side; every time he must come off the top standing.
func _climb(ladder: Node2D) -> bool:
	for off in [-28.0, -22.0, -10.0, -4.0, -16.0]:
		_release()
		p.global_position = Vector2(ladder.global_position.x - 90.0, 560.0)       # out of the ladder first
		await _frames(4)
		p.global_position = Vector2(ladder.global_position.x + off, 616.0)
		p.velocity = Vector2.ZERO
		await _frames(4)
		Input.action_press("move_up")
		for i in 300:
			await get_tree().physics_frame
			if i > 5 and not p._climbing: break
		_release()
		await _frames(30)
		if not p.is_on_floor() or absf(p.global_position.y - ladder.top_y()) > 60.0 or p.global_position.y > 540.0:
			print("  from %.0f px off its middle he ends at %s" % [off + 16.0, p.global_position])
			return false
	return true
