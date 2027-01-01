extends Node
## The Stockpile's second team in the real town: shovelling, the dirt barrow, the bar count, the rows and the trips into town. A long
## stretch of work is stepped and watched for men in walls or in each other, for dirt and gold that appears or goes, and for a day that repeats itself;
## then each errand is run with Lil Blunt getting in the way of it.
## godot --headless --path . res://tests/ep2_stockpile_life_test.tscn [-- only=<yard|minister|rich|dude|dude_cuts|dude_shot|first|watched|duel>]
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
	var moving: Array = sp.circles.duplicate()                  # men and horses are no walls
	for row in town._stable_yard._solids:
		if row[0] is Ep2TownFolk or row[0] in town._stable_yard.horses: moving.append(row[1])
	still = town._town_col["props"].filter(func(c: Array) -> bool: return not moving.any(func(o: Array) -> bool: return is_same(o, c)))
	if only in ["", "yard"]: _yard()
	if only in ["", "minister"]: _errand("clerk", "minister")
	if only in ["", "rich"]: _errand("foreman", "rich")
	if only in ["", "dude"]: _dude()
	if only in ["", "dude_cuts"]: _dude_cuts()
	if only in ["", "dude_shot"]: _dude_shot()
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
		if stable_runs: _step_stable()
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


var stable_runs := false                                   # Dude's yard is stepped with the Stockpile
var horse_jump := 0.0
var horse_wall := 0.0
var horse_wall_at := Vector3.ZERO
var touch := INF                                           # nearest the led horse's body came to either man's middle
var touch_at := ""
var _horse_was := Vector3.INF


func _step_stable() -> void:
	var y: Ep2StableYard = town._stable_yard
	y.step(DT, town._player_pos)
	var w: Ep2WorkHorse = y.work
	var near: bool = town._player_pos.distance_to(y.STABLE_POS) < 140.0      # far off, the yard itself moves twice a second
	if w.at in ["home", "asked"] or not near and not w.away():
		_horse_was = Vector3.INF
		return
	var h: Node3D = w.body()
	if _horse_was != Vector3.INF: horse_jump = maxf(horse_jump, h.position.distance_to(_horse_was))
	_horse_was = h.position
	if w.at in ["fetch", "hitched"]: return
	for x in [-0.6, 0.0, 0.6]:
		var q: Vector3 = h.transform * Vector3(x, 0.0, 0.0)
		var gap: float = Ep2GoldTown.collide(Vector2(q.x, q.z), 0.25, town._town_col["walls"], []).distance_to(Vector2(q.x, q.z))
		if gap > horse_wall:
			horse_wall = gap
			horse_wall_at = q
	for who in [y.actors[0].position, yard.by_id.foreman.m.position]:
		var l: Vector3 = h.transform.affine_inverse() * (who as Vector3)
		var room: float = Vector2(maxf(0.0, absf(l.x) - 1.0), l.z).length()
		if room < touch:
			touch = room
			touch_at = "%s: horse %s, man %s" % [w.at, h.position, who]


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


## The foreman asks Dude for a horse, Dude answers him and brings one, and it works at the Stockpile until the next trip takes it back.
func _dude() -> void:
	print("-- the foreman asks Dude for a horse")
	stable_runs = true
	var y: Ep2StableYard = town._stable_yard
	var purse: Dictionary = GameManager.token_purse.duplicate(true)
	var credit: int = GameManager.dude_credit_btc
	var h = _start("foreman", "dude")
	var e = h.errand
	var w: Ep2WorkHorse = y.work
	check("no horse is out to begin with", w.at == "home" and GameManager.ep2_work_horse == -1)
	_run(420.0, func() -> bool: return e.phase == "talk")
	town._player_pos = Vector3(-14.5, 0.0, 1216.0)             # near enough to hear them, in nobody's way
	sp.voice.log.clear()
	var dude: Ep2TownFolk = y.actors[0]
	var nodded := false
	var asked := ""
	for k in 30:
		_run(1.0, func() -> bool: return false)
		nodded = nodded or w.head == "nod" and e.mine
		if asked == "" and w.at != "home": asked = w.at
		if e.deal.i >= 2: break
	check("Dude listens while he is spoken to", nodded)
	check("...and answers out loud", "yard_errand_dude_0_0" in sp.voice.log and sp.voice.log.find("dude_ranch_02") > sp.voice.log.find("yard_errand_dude_0_0"), str(sp.voice.log))
	check("...face to face", absf(wrapf(atan2(h.m.position.x - dude.position.x, h.m.position.z - dude.position.z) - dude.rotation.y, -PI, PI)) < 0.35)
	check("a horse is put by for him, not Lil Blunt's nor Dude's own", asked == "asked" and w.horse in w.LENDS and w.horse != y._chosen_horse, "horse %d %s" % [w.horse, w.at])
	var i: int = w.horse
	var lent: Node3D = y.horses[i]
	check("...and nobody else can take it", y.nearest_horse(lent.global_position) != i and y.mount_candidate(lent.global_position) != i and not y.hand.can_brush(i))
	check("Dude goes and gets it", _run(60.0, func() -> bool: return w.at == "bring"), w.at)
	check("...with the rope in his hand", w.holding and w.rope().size() == 2)
	check("he leads it to the foreman and holds the rope out", _run(40.0, func() -> bool: return w.at == "offer" and w.offered >= 1.0), w.at)
	check("...at arm's length from him", dude.position.distance_to(h.m.position) < 1.6 and dude.position.distance_to(h.m.position) > 0.8, "%.2f m" % dude.position.distance_to(h.m.position))
	check("the foreman takes it", _run(5.0, func() -> bool: return w.led_by(h.m)), w.at)
	check("...and the rope goes from its bit to his hand", (w.rope()[1] as Vector3).distance_to(h.m.hand("Right")) < 0.01 and w.rope()[0].distance_to(w.rope()[1]) < 2.2)
	check("he walks off with it", _run(20.0, func() -> bool: return e.phase == "back"), e.phase)
	check("Dude had the last word", "dude_ranch_11" in sp.voice.log, str(sp.voice.log))
	_run(25.0, func() -> bool: return false)
	check("...out of the yard, the horse behind him", h.m.position.distance_to(lent.position) < 3.3 and lent.position.x > -4.0, "%.1f m, %s" % [h.m.position.distance_to(lent.position), lent.position])
	check("Dude goes back to his own day", y.caller == Vector3.INF and not w.hands_full())
	town._player_pos = FAR
	check("it is tied at the Stockpile and he goes back to work", _run(420.0, func() -> bool: return h.errand == null) and w.at == "hitched", "%s %s" % [e.phase, w.at])
	_run(6.0, func() -> bool: return false)
	check("...at the rail", lent.position.distance_to(w.HITCH_AT) < 0.1, str(lent.position))
	check("Lil Blunt cannot ride it away from there", y.nearest_horse(lent.global_position) == -1)
	check("neither walked through a wall or jumped", _worst < 0.10 and _jump < 0.12 and horse_jump < 0.13 and horse_wall < 0.12,
		"man %.2f m in, %.2f a step; horse %.2f m in at %s, %.2f a step" % [_worst, _jump, horse_wall, horse_wall_at, horse_jump])
	check("the horse walked over nobody", touch > 0.32, "%.2f m, %s" % [touch, touch_at])
	check("Lil Blunt's purse and credit are untouched", GameManager.token_purse == purse and GameManager.dude_credit_btc == credit and not y._horse_deal_done)
	check("the yard still has eight horses", y.horses.size() == 8 and get_tree().get_nodes_in_group(Ep2CreatureHealth.HORSE_GROUP).filter(func(n: Node) -> bool: return y.is_ancestor_of(n)).size() == 8)
	_reloaded(i)

	print("-- the foreman takes it back")
	h = _start("foreman", "dude")
	e = h.errand
	check("he unties it and it comes with him", _run(60.0, func() -> bool: return w.led_by(h.m)), w.at)
	_run(300.0, func() -> bool: return e.phase == "hold")
	town._player_pos = Vector3(-14.5, 0.0, 1216.0)
	check("they get to Dude", _run(420.0, func() -> bool: return e.phase == "talk"), e.phase)
	check("Dude takes the rope off him", _run(40.0, func() -> bool: return w.at == "keep" and w.holding), w.at)
	check("...out of his hand, not across the yard", dude.position.distance_to(h.m.position) < 1.6, "%.2f m" % dude.position.distance_to(h.m.position))
	check("...and it is no longer out", GameManager.ep2_work_horse == -1)
	check("they have their talk and he goes home without it", _run(90.0, func() -> bool: return e.phase == "back") and not e.leading(h.m), e.phase)
	check("Dude leads it to its place and lets it go", _run(60.0, func() -> bool: return w.at == "home"), w.at)
	check("...where it stood", lent.position.distance_to(y.HORSES[i][0]) < 0.05 and w.available(FAR) == i, str(lent.position))
	_run(420.0, func() -> bool: return h.errand == null)
	check("neither walked through a wall or jumped", _worst < 0.10 and horse_jump < 0.13 and horse_wall < 0.12, "horse %.2f m in at %s, %.2f a step" % [horse_wall, horse_wall_at, horse_jump])
	check("...and the horse walked over nobody", touch > 0.32, "%.2f m, %s" % [touch, touch_at])
	stable_runs = false


## The same save opened again while horse `i` is out.
func _reloaded(i: int) -> void:
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameManager.session_data()))
	GameManager.ep2_work_horse = -1
	GameManager.ep2_work_horse = clampi(SaveSafe.to_int(saved.get("ep2_work_horse", -1), -1), -1, 7)
	var root := Node3D.new()
	add_child(root)
	var again: Ep2StableYard = Ep2StableYard.build(root, [], [])
	check("after a reload it is at the rail, once", again.work.at == "hitched" and again.work.horse == i and again.horses.size() == 8
		and again.horses[i].position.distance_to(Ep2WorkHorse.HITCH_AT) < 0.1, "%s %d" % [again.work.at, again.work.horse])
	var twin: Ep2StableYard = Ep2StableYard.build(root, [], [])
	twin.restore(again.snapshot())
	check("...and a hand-over between rooms leaves it there", twin.work.at == "hitched" and twin.horses[i].position.distance_to(Ep2WorkHorse.HITCH_AT) < 0.1)
	root.free()


## Lil Blunt walks up and buys his own horse while Dude has the foreman's on a rope.
func _dude_cuts() -> void:
	print("-- Lil Blunt buys a horse in the middle of it")
	stable_runs = true
	var y: Ep2StableYard = town._stable_yard
	var w: Ep2WorkHorse = y.work
	var h = _start("foreman", "dude")
	var e = h.errand
	_run(460.0, func() -> bool: return e.phase == "talk" and e.deal.i == 2)
	var dude: Ep2TownFolk = y.actors[0]
	town._player_pos = dude.position + Vector3(1.6, 0.0, -1.2)
	y._greeted = true
	y.try_talk(town._player_pos)
	check("Lil Blunt speaks to Dude: the foreman stops and steps aside", _run(8.0, func() -> bool: return e.phase == "aside" and h.path.is_empty()), e.phase)
	check("...out of his way", h.m.position.distance_to(town._player_pos) > 1.4)
	check("...while the horse is still promised to him", w.promised(h.m))
	town._player_pos = Vector3(-14.5, 0.0, 1216.0)
	_run(40.0, func() -> bool: return not y.conversation_active())
	check("he takes it up again, and Dude fetches the horse", _run(90.0, func() -> bool: return w.at == "bring" and w.holding), "%s %s" % [e.phase, w.at])
	_run(2.0, func() -> bool: return false)
	y.set_referred(true)
	town._player_pos = dude.position + Vector3(1.9, 0.0, -1.4)
	check("Lil Blunt asks for his horse", y.try_talk(town._player_pos))
	check("...and gets it, saddle and all", _run(90.0, func() -> bool: return y._horse_deal_done and y.sale.in_his_hands() and not y.conversation_active()), y.sale.owner_now)
	var owed: int = GameManager.dude_credit_btc + y._deal_paid
	check("his horse is not the foreman's", y.chosen_index() != w.horse and y.chosen_index() == y.RAIL)
	town._player_pos = Vector3(-14.5, 0.0, 1216.0)
	check("then Dude finishes with the foreman", _run(150.0, func() -> bool: return w.led_by(h.m)), "%s %s deal %d" % [e.phase, w.at, e.deal.i])
	check("...who leaves with one horse", _run(30.0, func() -> bool: return e.phase == "back") and e.leading(h.m))
	check("Lil Blunt can still mount his", y.mount_candidate(y.horses[y.RAIL].global_position + Vector3(0.0, 0.0, 1.0)) == y.RAIL)
	check("...and paid once", GameManager.dude_credit_btc + y._deal_paid == owed and owed == y.HORSE_PRICE, str(owed))

	print("-- a shot on the road, then the foreman is out of it")
	_run(40.0, func() -> bool: return false)
	sp.notify_danger(h.m.position + Vector3(4.0, 0.0, 0.0))
	_run(20.0, func() -> bool: return false)
	check("a shot does not part them for good", e.leading(h.m) and h.alert_t <= 0.0 and h.m.position.distance_to(w.body().position) < 3.3)
	var at: Vector3 = w.body().position
	yard.end_errand(h)
	check("he lets go: the horse is loose where it stood", w.at == "loose" and w.body().position.distance_to(at) < 0.01)
	check("...and walks home by itself", _run(260.0, func() -> bool: return w.at == "home"), "%s %s" % [w.at, str(w.way)])
	check("...to its own place, without a jump", horse_jump < 0.13 and y.horses[3].position.distance_to(y.HORSES[3][0]) < 0.05, "%.2f m" % horse_jump)
	check("nothing says it is still out", GameManager.ep2_work_horse == -1)
	h.path = []
	h.m.stand_at(yard._w(yard.NODES.over), 0.0)
	h.node = "over"
	yard._go(h, "watch")
	stable_runs = false


## The horse put by is shot before he has it, and there is no other.
func _dude_shot() -> void:
	print("-- the horse is shot before he gets it")
	stable_runs = true
	var y: Ep2StableYard = town._stable_yard
	var w: Ep2WorkHorse = y.work
	var dead: Array = GameManager.ep2_dead_horses.duplicate()
	var h = _start("foreman", "dude")
	var e = h.errand
	check("Dude is on his way with it", _run(480.0, func() -> bool: return w.at == "bring"), "%s %s" % [e.phase, w.at])
	var i: int = w.horse
	Ep2CreatureHealth.of(y.horses[i]).take_hit(Ep2ArmoryState.HORSE_WOUNDS_MAX)
	_run(1.0, func() -> bool: return false)
	check("the horse is dead and nobody leads it", w.at == "home" and not w.holding and e.deal.kind == "refused", "%s %s" % [w.at, e.deal.kind])
	check("Dude shakes his head", w.head == "shake")
	check("the foreman goes home without one", _run(40.0, func() -> bool: return e.phase == "back") and not e.leading(h.m), e.phase)
	_run(460.0, func() -> bool: return h.errand == null)
	for k in w.LENDS:
		if y._horse_alive(k): Ep2CreatureHealth.of(y.horses[k]).take_hit(Ep2ArmoryState.HORSE_WOUNDS_MAX)
	h = _start("foreman", "dude")
	e = h.errand
	_run(460.0, func() -> bool: return e.phase == "talk" and e.deal.kind != "")
	check("with none to spare he is told no", e.deal.kind == "mule" and w.at == "home", e.deal.kind)
	check("...and goes home", _run(60.0, func() -> bool: return e.phase == "back") and GameManager.ep2_work_horse == -1, e.phase)
	GameManager.ep2_dead_horses = dead
	stable_runs = false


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
