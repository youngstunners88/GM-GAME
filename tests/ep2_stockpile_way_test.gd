extends Node
## The Stockpile at work and Lil Blunt in its way, in the real town: the ore line keeps busy and passes the work on by voice and by hand;
## a man he holds up tells him to move, tells him harder, and in the end he is moved, whoever he blocks, so the work never stops for good.
## godot --headless --path . res://tests/ep2_stockpile_way_test.tscn [-- only=<work|barrow|ground|foreman|shove|loiter|quiet>]
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const DT := 0.05
const FAR := Vector3(12.0, 0.0, 1440.0)
var failures: int = 0
var town: GoldTownChamber
var sp: Node
var yard: Node
var way: RefCounted


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	var only: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="): only = a.trim_prefix("only=")
	town = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	town.setup(0, [], 0)
	sp = town.get("_stockpile")
	sp.set_process(false)
	yard = sp.hands
	way = sp.way
	yard.rng.seed = 7
	town._player_pos = FAR
	town._beat = town.Beat.TO_BAR
	yard._errand_t = INF
	check("Lil Blunt can be told to move", town.has_player_control() and way._minds())
	if only in ["", "work"]: _work()
	if only in ["", "barrow"]: _barrow()
	if only in ["", "ground"]: _ground()
	if only in ["", "foreman"]: _foreman()
	if only in ["", "shove"]: _shove()
	if only in ["", "loiter"]: _loiter()
	if only in ["", "quiet"]: _quiet()
	town.free()
	print("STOCKPILE WAY: %s" % ("ALL PASS" if failures == 0 else "%d FAIL" % failures))
	get_tree().quit(1 if failures else 0)


func _tick(seconds: float, until: Callable = func() -> bool: return false) -> bool:
	for i in int(seconds / DT):
		if until.call(): return true
		sp.tick(DT)
	return until.call()


## Out of the way, and everyone's patience back.
func _fresh() -> void:
	town._player_pos = FAR
	_tick(60.0, func() -> bool: return yard.by_id.foreman.state != "shoo" and way._clear_t > way.FORGIVEN)
	way.told.clear()
	way.shoved = 0.0
	way.seen_off = 0
	way._said_t.clear()
	way._next_word = 0.0
	sp.voice.log.clear()


func _at(p: Vector2) -> Vector3:
	return SITE.to_world(Vector3(p.x, 0.0, p.y))


func _said(prefix: String) -> bool:
	return sp.voice.log.any(func(id: String) -> bool: return id.begins_with(prefix))


func _work() -> void:
	print("-- five minutes of work")
	var idle: Dictionary = {}
	var n := int(300.0 / DT)
	var arm: Dictionary = {}
	for i in n:
		sp.tick(DT)
		for w in sp.workers:
			if w.state in ["wait", "park"] and w.talk == null: idle[w.id] = int(idle.get(w.id, 0)) + 1
		for m in sp.calls._arm: arm[m.id] = true
	for w in sp.workers:
		var share: float = float(idle.get(w.id, 0)) / n
		if w.id == "hauler":                                      # he smokes whenever the barrow stands, and still hauls when it is full
			check("the hauler smokes a good part of the shift and hauls the rest", share > 0.20 and share < 0.65, "stands %.0f%%" % (share * 100.0))
			continue
		check("%s is at work, not waiting, most of the shift" % w.id, share < 0.50, "waits %.0f%%" % (share * 100.0))
	check("a box of ore is banked every minute or so", sp.calls.made.count("banked") >= 5, "%d boxes" % sp.calls.made.count("banked"))
	for topic in ["clean", "broke", "full", "roll", "bring", "weighed", "banked", "dirt_full", "dirt_roll", "dirt_tip", "bar"]:
		check("the work is passed on: %s" % topic, topic in sp.calls.made)
	check("...with an arm as well as a shout", arm.size() >= 3, str(arm.keys()))
	check("nobody was told to move: he was not there", way.told.is_empty())
	for sp_ in Ep2TownVoiceBank.LINES:
		var id: String = sp_
		if id.begins_with("yard_c") or id.begins_with("yard_sh") or id.begins_with("yard_lo"):
			if Ep2TownVoiceBank.stream(id) == null: check("recorded: " + id, false)


func _barrow() -> void:
	print("-- in front of a loaded barrow")
	_fresh()
	var w = sp.by_id["hauler"]
	_tick(150.0, func() -> bool: return w.state == "push" and sp._s > 0.5)
	town._player_pos = w.folk.global_position + w.folk.global_basis.z * 2.5
	var spot: Vector3 = town._player_pos
	_tick(1.0)
	check("he is told straight away", ["hauler", 0] in way.told and _said("yard_clear_hauler_0"), str(way.told))
	check("...by a man who looks at him", absf(w.folk.look) > 0.0 or absf(wrapf(w.folk.yaw_to(spot) - w.folk.rotation.y, -PI, PI)) < 0.1)
	_tick(3.4)
	check("...and harder when he stays", ["hauler", 1] in way.told, str(way.told))
	check("nobody has touched him yet", town._player_pos.distance_to(spot) < 0.3, "%.2f m" % town._player_pos.distance_to(spot))
	var s: float = sp._s
	var gone: bool = _tick(12.0, func() -> bool: return sp._s > s + 1.0 or w.state != "push")
	check("then he is shouldered aside and the barrow goes on", gone and way.shoved > 0.2, "pushed %.2f m, barrow %.2f m on" % [way.shoved, sp._s - s])
	check("...never into a wall or a prop", town._collide(town._player_pos).distance_to(town._player_pos) < 0.05)


## He plants himself on every man's ground in turn, and comes back to it whenever he is moved.
func _ground() -> void:
	print("-- on each man's ground")
	for row in way.WORK:
		_fresh()
		var mid: Vector2 = (row[1] as Vector2).lerp(row[2], 0.6)
		var at := Vector3.INF
		for turn in 12:                                           # a load going past comes first: wait until it is by
			for k in 12:                                              # beside what stands there, where a man on foot can get
				var p: Vector3 = town._collide(_at(mid + Vector2.from_angle(TAU * k / 12.0) * 0.75))
				var l: Vector3 = SITE.xform().affine_inverse() * p
				if SITE.GEAR.any(func(g: Array) -> bool: return absf(l.x - g[1].x) < g[3].x and absf(l.z - g[1].z) < g[3].y): continue
				town._player_pos = p
				if at == Vector3.INF and town._collide(p).distance_to(p) < 0.01 and way._in_whose_way(p) == row[0]: at = p
			if at != Vector3.INF: break
			town._player_pos = FAR
			_tick(2.5)
		check("%s's ground can be walked onto" % row[0], at != Vector3.INF)
		if at == Vector3.INF: continue
		town._player_pos = at
		var hit: bool = _tick(3.0, func() -> bool: return not way.told.is_empty())
		check("%s's ground: he is told to move" % row[0], hit, str(way.told))
		var out: bool = _tick(45.0, func() -> bool: return way.whose == "" and way.t <= 0.0)
		check("...and is off it in the end", out, "%.1f m pushed, foreman %d, at %s" % [way.shoved, way.seen_off, SITE.xform().affine_inverse() * town._player_pos])


func _foreman() -> void:
	print("-- the foreman sees him off")
	_fresh()
	var f = yard.by_id.foreman
	_tick(120.0, func() -> bool: return f.state == "watch" and f.path.is_empty() and f.talk == null)
	var b = sp.by_id["breaker"]
	_tick(90.0, func() -> bool: return b.state == "take")
	var at: Vector3 = town._collide(_at(Vector2(-4.95, 3.0)))
	town._player_pos = at
	var swings: int = 0
	var came: bool = false
	for i in int(9.0 / DT):
		town._player_pos = at
		var leg: int = b.leg
		sp.tick(DT)
		if b.state == "swing" and leg == 0 and b.leg == 1: swings += 1
	check("no hammer comes down beside him", swings == 0, "%d" % swings)
	came = _tick(25.0, func() -> bool:
		if way.whose == "" and way.reason == "work": town._player_pos = at
		return _said("yard_shoo_"))
	check("the foreman comes over and speaks to him", came and f.state == "shoo", "%s, %.1f m off" % [f.state, f.m.global_position.distance_to(town._player_pos)])
	check("...from close by, face to face", f.m.global_position.distance_to(town._player_pos) < 3.6 and absf(wrapf(f.m.yaw_to(town._player_pos) - f.m.rotation.y, -PI, PI)) < 0.5)
	town._player_pos = FAR
	check("he leaves: the foreman goes back to his rounds", _tick(12.0, func() -> bool: return f.state != "shoo"), f.state)
	check("...and the hammer goes on", _tick(40.0, func() -> bool: return b.state == "swing" and b.n > 0))


## He will not go: the foreman puts both hands on him, and harder the next time; Lil Blunt has something to say about it.
func _shove() -> void:
	print("-- he will not listen to the foreman")
	_fresh()
	way.shoves = 0
	var f = yard.by_id.foreman
	_tick(120.0, func() -> bool: return f.state == "watch" and f.path.is_empty() and f.talk == null)
	var at: Vector3 = town._collide(_at(Vector2(-4.95, 3.0)))
	var gone: Array = []
	var words: Array = []
	for k in 2:
		town._player_pos = at
		var before: int = way.shoves
		var waited: float = 0.0
		while way.shoves == before and waited < 60.0:
			if way._flung == Vector3.ZERO and way._shove_t < 0.0: town._player_pos = at
			sp.tick(DT)
			waited += DT
		var from: Vector3 = town._player_pos
		if k == 0: words = sp.voice.log.filter(func(id: String) -> bool: return id.begins_with("yard_shoo_"))
		_tick(1.2)
		gone.append(Vector2(town._player_pos.x - from.x, town._player_pos.z - from.z).length())
		check("shove %d comes when he stays" % (k + 1), way.shoves == before + 1, "after %.1f s" % waited)
		check("...and he ends on open ground", town._collide(town._player_pos).distance_to(town._player_pos) < 0.05)
	check("he was told in words first", words.size() >= 2, str(words))
	check("he is sent off his feet, not nudged", gone.min() > 0.7, str(gone))
	check("the foreman says what he thinks while he does it", _said("yard_boss_shove_"), str(sp.voice.log))
	check("Lil Blunt answers", Ep2LbSays.said(town).any(func(id: String) -> bool: return id.begins_with("yard_lb_shove_")), str(Ep2LbSays.said(town)))
	check("it costs him no health", GameManager.player_health == GameManager.max_health)
	town._player_pos = FAR
	check("he leaves: the foreman lets it be", _tick(12.0, func() -> bool: return f.state != "shoo"), f.state)


func _loiter() -> void:
	print("-- standing about on the working floor")
	_fresh()
	var f = yard.by_id.foreman
	town._player_pos = _at(Vector2(0.6, 7.9))
	_tick(20.0)
	check("a look round is nobody's business", not _said("yard_loiter"))
	check("then the foreman wants to know what he is there for", _tick(60.0, func() -> bool:
		if way.whose != "": town._player_pos = _at(Vector2(0.6, 7.9))
		return _said("yard_loiter")), str(way.reason))
	var pushed: float = way.shoved
	_tick(14.0)
	check("...once, and nobody lays a hand on him", sp.voice.log.count("yard_loiter_0") + sp.voice.log.count("yard_loiter_1") + sp.voice.log.count("yard_loiter_2") == 1
		and way.shoved - pushed < 1.5 and f.state != "shoo", "%s %s" % [sp.voice.log, f.state])


func _quiet() -> void:
	print("-- a story scene or a shot comes first")
	_fresh()
	town._player_pos = town._collide(_at(Vector2(-4.95, 3.0)))
	sp.voice.quiet = true
	_tick(8.0)
	check("nobody bothers him in the middle of a scene", way.told.is_empty() and way.shoved == 0.0)
	sp.voice.quiet = false
	sp.notify_danger(town._player_pos)
	_tick(4.0)
	check("...or while they are looking for the gunman", way.told.is_empty() and way.shoved == 0.0)
