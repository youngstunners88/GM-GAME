extends Node
## The Stockpile's second team in the real town: shovelling, the dirt barrow, the bar count, the rows and the trips into town. A long
## stretch of work is stepped and watched for men in walls or in each other, for dirt and gold that appears or goes, and for a day that repeats itself;
## then each errand is run with Lil Blunt getting in the way of it.
## godot --headless --path . res://tests/ep2_stockpile_life_test.tscn [-- only=<yard|minister|rich|dude|first|watched|duel>]
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const DT := 0.05
const FAR := Vector3(12.0, 0.0, 1440.0)
var failures: int = 0
var town: GoldTownChamber
var sp: Node
var yard: Node
var still: Array = []


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	var only: String = ""
	var day: int = 7
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
		elif a.begins_with("day="):
			day = int(a.trim_prefix("day="))
	town = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	town.setup(0, [], 0)
	sp = town.get("_stockpile")
	sp.set_process(false)
	yard = sp.hands
	yard.rng.seed = day
	town._player_pos = FAR
	still = town._town_col["props"].filter(func(c: Array) -> bool: return not c in sp.circles)
	if only in ["", "yard"]: _yard()
	if only in ["", "minister"]: _errand("clerk", "minister")
	if only in ["", "rich"]: _errand("foreman", "rich")
	if only in ["", "dude"]: _errand("foreman", "dude")
	if only in ["", "first"]: _player_first()
	if only in ["", "watched"]: _watched()
	if only in ["", "duel"]: _duel()
	town.free()
	print("STOCKPILE LIFE: %s" % ("ALL PASS" if failures == 0 else "%d FAIL" % failures))
	get_tree().quit(1 if failures else 0)


func _wall_gap(q: Vector2) -> float:
	return Ep2GoldTown.collide(q, 0.24, town._town_col["walls"], still).distance_to(q)


func _yard() -> void:
	print("-- a morning in the yard")
	check("eleven men work the Stockpile", sp.workers.size() + yard.hands.size() == 11)
	var bad: Array = []
	for e in yard.EDGES:
		for i in 9:
			var p: Vector3 = yard._w((yard.NODES[e[0]] as Vector2).lerp(yard.NODES[e[1]], i / 8.0))
			if _wall_gap(Vector2(p.x, p.z)) > 0.001 and not e in bad: bad.append(e)
	check("every way through the yard is clear of walls, posts and piles", bad.is_empty(), str(bad))
	for path in [yard._out, yard._back]:
		for i in 60:
			var p: Vector3 = path.sample_baked(path.get_baked_length() * i / 59.0)
			if _wall_gap(Vector2(p.x, p.z)) > 0.001: bad.append(p)
	check("...and so is the dirt barrow's", bad.is_empty(), str(bad))
	var closest := INF
	var close_at := ""
	var wall := 0.0
	var wall_at := ""
	var step := 0.0
	var step_at := ""
	var idle: Dictionary = {}
	var longest_idle: Dictionary = {}
	var last: Dictionary = {}
	var trips := 0
	var was := ""
	var barrow_jump := 0.0
	var bar_jump := 0.0
	var written := 0
	var page: int = yard.page
	var stacked0: int = yard.stacked
	var topics: Dictionary = {}
	var states: Dictionary = {}
	var spent := 0
	var lean := 0.0
	var held: Dictionary = {"hauler": 0.0, "barrowman": 0.0}
	var longest_held := 0.0
	var walking: Dictionary = {}
	var lost := 0.0
	var lost_at := ""
	var held_at := ""
	for i in int(600.0 / DT):
		var from: int = Time.get_ticks_usec()
		sp.tick(DT)
		spent += Time.get_ticks_usec() - from
		var men: Array = sp.workers.map(func(w) -> Array: return [w.id, w.folk]) + yard.hands.map(func(h) -> Array: return [h.id, h.m])
		for k in men.size():
			var id: String = men[k][0]
			var p: Vector3 = men[k][1].position
			var q := Vector2(p.x, p.z)
			if last.has(id) and q.distance_to(last[id]) > step:
				step = q.distance_to(last[id])
				step_at = id
			last[id] = q
			for j in range(k + 1, men.size()):
				var o: Vector3 = men[j][1].position
				var d: float = q.distance_to(Vector2(o.x, o.z))
				if d < closest:
					closest = d
					close_at = "%s, %s at %.0f s" % [id, men[j][0], i * DT]
		if i % 4 == 0:
			for h in yard.hands:
				if h.m.clip in ["Observe", "Talk"] and absf(h.m.twist) < 0.01 and h.t > 0.6:
					lean = maxf(lean, absf(_pitch(h.m)))
				var g: float = _wall_gap(Vector2(h.m.position.x, h.m.position.z))
				if g > wall:
					wall = g
					wall_at = "%s (%s) %s" % [h.id, h.state, SITE.xform().affine_inverse() * h.m.position]
		for row in [["hauler", sp.by_id["hauler"].folk, sp.by_id["hauler"].state], ["barrowman", yard.by_id.barrowman.m, yard.by_id.barrowman.state]]:
			held[row[0]] = held[row[0]] + DT if row[2] in ["push", "home", "round"] and row[1].speed < 0.02 else 0.0
			if held[row[0]] > longest_held:
				longest_held = held[row[0]]
				held_at = "%s %s at %.0f s" % [row[0], row[2], i * DT]
		for h in yard.hands:
			states[h.id + ":" + h.state] = true
			walking[h.id] = 0.0 if h.path.is_empty() or h.m.speed > 0.1 else float(walking.get(h.id, 0.0)) + DT
			if walking[h.id] > lost:
				lost = walking[h.id]
				lost_at = "%s at %.0f s" % [h.id, i * DT]
			var busy: bool = h.state not in ["rest", "park", "post", "await", "done", "sheet"] or h.talk != null or not h.path.is_empty()
			idle[h.id] = 0.0 if busy else float(idle.get(h.id, 0.0)) + DT
			longest_idle[h.id] = maxf(float(longest_idle.get(h.id, 0.0)), idle[h.id])
		for b in yard.bars + [{"node": yard.barrow.node}]:
			var n: Node3D = b.node
			if last.has(n):
				var d: float = n.global_position.distance_to(last[n])
				if b.has("slot"): bar_jump = maxf(bar_jump, d)
				else: barrow_jump = maxf(barrow_jump, d)
			last[n] = n.global_position
		var now: String = yard.by_id.barrowman.state
		if now == "lower" and was != "lower": trips += 1
		was = now
		if yard.page != page:
			written += maxi(0, yard.page - page)
			page = yard.page
		for s in yard.talks: topics[s.topic] = true
	print("    %.2f ms a step for the whole yard" % (spent / 1000.0 / (600.0 / DT)))
	check("no two men walk through each other in ten minutes", closest > 0.5, "closest %.2f m: %s" % [closest, close_at])
	check("nobody stands in a wall, a post or a pile", wall < 0.03, "%.3f m, %s" % [wall, wall_at])
	check("nobody on his way is stuck behind somebody", lost < 12.0, "%.1f s, %s" % [lost, lost_at])
	check("no barrow is held up for long", longest_held < 12.0, "%.1f s, %s" % [longest_held, held_at])
	check("a man standing or talking stands up straight", lean < 40.0, "%.0f deg at worst" % lean)
	check("nobody jumps", step < 0.11, "%.3f m a step, %s" % [step, step_at])
	check("the shovel and the pick are at it", yard.stacked - stacked0 > 20 and states.has("digger:dig"), "%d blows of the pick" % (yard.stacked - stacked0))
	check("the dirt barrow makes its trips", trips >= 4, "%d" % trips)
	check("gold bars are weighed and written down", written >= 8, "%d" % written)
	check("every bar is somewhere", yard.bars.size() == yard.BARS and yard._pile_bars(0).size() + yard._pile_bars(1).size()
		+ int(not yard.on_plate.is_empty()) + int(not yard._held.is_empty()) == yard.BARS)
	check("bars and the barrow never jump", bar_jump < 0.32 and barrow_jump < 0.25, "%.2f m, %.2f m" % [bar_jump, barrow_jump])
	check("men argue and talk about more than one thing", topics.size() >= 2, str(topics.keys()))
	for id in longest_idle:
		check("%s is never left standing for long" % id, longest_idle[id] < 60.0, "%.0f s" % longest_idle[id])
	var rounds: Array = yard.happened.filter(func(s: String) -> bool: return s.begins_with("round_"))
	var repeats := false
	for p in range(1, 7):
		var same := rounds.size() >= p * 2 + 2
		for i in range(p, rounds.size()):
			same = same and rounds[i] == rounds[i - p]
		repeats = repeats or same
	check("the foreman's rounds do not come round in a loop", rounds.size() >= 4 and not repeats, "%d: %s" % [rounds.size(), rounds.map(func(s: String) -> String: return s.trim_prefix("round_"))])
	var first: Array = yard.happened.duplicate()
	sp.notify_danger(yard._w(Vector2(0.0, 12.0)))
	for i in 40: sp.tick(DT)
	check("a shot stops the second team too", yard.hands.all(func(h) -> bool: return h.errand != null or (h.alert_t > 0.0 and h.m.speed < 0.01)))
	for i in 400: sp.tick(DT)
	check("...and they go back to work", yard.hands.all(func(h) -> bool: return h.alert_t <= 0.0))
	print("    ", first)


## How far his chest is tipped forward or back, degrees.
func _pitch(m) -> float:
	var b: int = m.skel.find_bone("Spine")
	var q: Basis = m.skel.get_bone_global_pose(b).basis.orthonormalized() * m.skel.get_bone_global_rest(b).basis.orthonormalized().inverse()
	return rad_to_deg(asin(clampf((q * Vector3.UP).z, -1.0, 1.0)))


func _run(seconds: float, until: Callable) -> bool:
	for i in int(seconds / DT):
		if until.call(): return true
		sp.tick(DT)
		town._tick_minister(DT)
		for h in yard.hands:
			if h.errand != null and h == _who:
				var q := Vector2(h.m.position.x, h.m.position.z)
				var g: float = _wall_gap(q)
				if g > _worst:
					_worst = g
					_worst_at = "%s %s" % [h.errand.phase, h.m.position]
				if _last != Vector2.INF: _jump = maxf(_jump, q.distance_to(_last))
				_last = q
	return until.call()


var _worst := 0.0
var _worst_at := ""
var _last := Vector2.INF
var _jump := 0.0
var _who = null                                            # the man being followed


func _at_home(h) -> bool:
	return h.errand == null


func _start(who: String, to: String) -> Object:
	var h = yard.by_id[who]
	town._player_pos = FAR
	town._beat = town.Beat.TO_BAR
	yard._errand_t = INF                                    # nobody else sets out meanwhile
	_run(700.0, func() -> bool: return yard.hands.all(_at_home) and h.talk == null and h.path.is_empty() and (who != "clerk" or h.state == "post"))
	_who = h
	_worst = 0.0
	_last = Vector2.INF
	_jump = 0.0
	if to == "minister": yard._paper.show()
	if to == "rich": yard._spare_held = 1.0
	yard.send(h, to)
	return h


## Out, in, interrupted by Lil Blunt, resumed, home.
func _errand(who: String, to: String) -> void:
	print("-- %s goes to %s" % [who, to])
	var h = _start(who, to)
	var e = h.errand
	var got: bool = _run(420.0, func() -> bool: return e.phase == "talk" and e.said > 4.0)
	var man: Node3D = e.host()
	if to == "minister":
		check("Mike Dean gets up off his chair to answer him", _run(9.0, func() -> bool: return town._minister_seat.state == Ep2SeatedSpeaker.Seat.STANDING))
	check("he walks there and speaks to him", got, "%s at %s" % [e.phase, h.m.position])
	check("...standing face to face", h.m.position.distance_to(e.at(e.WHO[to].stand)) < 0.4 and absf(wrapf(h.m.yaw_to(man.global_position) - h.m.rotation.y, -PI, PI)) < 0.35,
		"%.1f m apart" % h.m.position.distance_to(man.position))
	var spot: Vector3 = e.at(e.WHO[to].counter)
	town._player_pos = spot if to != "dude" else man.position + Vector3(1.8, 0.0, -0.8)
	if to == "dude": town._stable_yard._conv_active = true          # business is talking to him, not standing near
	var spoken: float = e.said
	check("Lil Blunt comes to do business: he breaks off and steps aside", _run(8.0, func() -> bool: return e.phase == "aside" and h.path.is_empty()), e.phase)
	check("...out of Lil Blunt's way", h.m.position.distance_to(town._player_pos) > 1.4, "%.1f m" % h.m.position.distance_to(town._player_pos))
	_run(20.0, func() -> bool: return false)
	check("...and keeps quiet for as long as it takes", e.phase == "aside" and e.said - spoken < 0.2)
	if to == "minister": check("...and Mike Dean has no eyes for him meanwhile", town.minister_caller == Vector3.INF)
	town._player_pos = FAR
	if to == "dude": town._stable_yard._conv_active = false
	check("Lil Blunt leaves: he goes back and finishes", _run(90.0, func() -> bool: return e.phase == "leave"), "said %.0f of %.0f s" % [e.said, e.need])
	check("he walks home to his work", _run(420.0, func() -> bool: return h.errand == null), "%s %s" % [e.phase, h.m.position])
	check("...never through a wall or a jump", _worst < 0.10 and _jump < 0.12, "%.2f m in at %s, %.2f m a step" % [_worst, _worst_at, _jump])
	_run(12.0, func() -> bool: return false)
	if to == "rich": check("the hammer is back on its post", yard._spare_held <= 0.0)
	if to == "minister": check("the sheet is handed in and a new one begun", not yard._paper.visible and yard.page < yard.BARS)


## Lil Blunt is at Mike Dean's counter before the clerk gets there.
func _player_first() -> void:
	print("-- Lil Blunt is there first")
	var h = _start("clerk", "minister")
	var e = h.errand
	town._player_pos = e.at(e.WHO.minister.counter)
	_run(200.0, func() -> bool: return e.phase == "hold")
	_run(30.0, func() -> bool: return false)
	check("the clerk waits outside", e.phase == "hold" and h.m.position.distance_to(e.at(e.WHO.minister.hold)) < 0.5, "%s %s" % [e.phase, h.m.position])
	town._player_pos = FAR
	check("...and goes in when Lil Blunt is done", _run(30.0, func() -> bool: return e.phase == "talk"))
	_run(300.0, func() -> bool: return h.errand == null)


## Lil Blunt stands by Dude looking on, the patch shop long since shut and Dude out riding: the foreman waits and then has his say.
func _watched() -> void:
	print("-- Lil Blunt looks on")
	town._open_patch()
	town._close_patch()
	var h = _start("foreman", "dude")
	var e = h.errand
	_run(600.0, func() -> bool: return e.phase == "hold")
	town._stable_yard._ride_state = "ride"
	_run(e.PATIENCE + 20.0, func() -> bool: return false)
	check("the foreman waits out Dude's ride", h.errand == e and e.phase == "hold", e.phase)
	town._stable_yard._ride_state = ""
	town._player_pos = e.host().global_position + Vector3(1.8, 0.0, -0.8)
	check("...and speaks to him with Lil Blunt beside them", _run(90.0, func() -> bool: return e.phase == "talk" and e.said > 4.0), "%s said %.0f" % [e.phase, e.said])
	print("     foreman to Dude: %.1f m" % h.m.global_position.distance_to(e.host().global_position))
	_run(400.0, func() -> bool: return h.errand == null)
	town._player_pos = FAR


func _duel() -> void:
	print("-- the draw comes while a man is in the street")
	var h = _start("clerk", "minister")
	_run(200.0, func() -> bool: return absf(h.m.position.x) < 5.0 and h.m.position.z < 1436.0)
	town._beat = town.Beat.SQUARE_UP
	_run(30.0, func() -> bool: return false)
	check("he is off the street before the draw", not yard._in_street(h.m.position), str(h.m.position))
	_run(20.0, func() -> bool: return false)
	check("...and stays off it", not yard._in_street(h.m.position), str(h.m.position))
	town._beat = town.Beat.TO_BAR
	check("...and carries on afterwards", _run(200.0, func() -> bool: return h.errand != null and h.errand.phase == "talk"))
