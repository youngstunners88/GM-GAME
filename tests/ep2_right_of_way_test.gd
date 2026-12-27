extends Node
## Nobody in the town walks through anybody: Rich and Utah at work, the whole town over a stretch of its day, two people head on.
## Prints EP2_RIGHT_OF_WAY: N checks, M FAIL.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const TOUCH := 0.40                              # m between two middles: closer and one body is inside the other
const FAR := Vector3(0, 0, 1300)
var _checks := 0
var _fails := 0
var c: GoldTownChamber = null


func check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	GameManager.personal_armory = {}
	c = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	_head_on()
	_player_in_the_way()
	_shopmen(12.0)
	await _whole_town(4.0)
	_auction()
	print("EP2_RIGHT_OF_WAY: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails else 0)


static func _apart(a: Ep2TownFolk, b: Ep2TownFolk) -> float:
	return Vector2(a.position.x - b.position.x, a.position.z - b.position.z).length() if absf(a.floor_y() - b.floor_y()) < 1.0 else INF


## Everybody of the story minds the others, and two of them sent through one another on the open street go round.
func _head_on() -> void:
	for row in [["Rich", c._rich], ["Utah", c._utah], ["the Sheriff", c._sheriff], ["Mike Dean", c._minister]]:
		check("%s knows who is in his way" % row[0], (row[1] as Ep2TownFolk).bodies_fn.is_valid())
	for minds in [true, false]:
		var a: Ep2TownFolk = c._rich
		var b: Ep2TownFolk = c._utah
		var fns: Array = [a.bodies_fn, a.way_fn, b.bodies_fn, b.way_fn]
		var from := Vector3(0.0, 0.0, 1330.0)
		a.use_height = false
		b.use_height = false
		a.place(from)
		b.place(from + Vector3(0.0, 0.0, 6.0))
		for f in [a, b]:
			f.way_fn = Callable()
			if not minds:
				f.bodies_fn = Callable()
		a.walk_to(from + Vector3(0.0, 0.0, 6.0), 1.3)
		b.walk_to(from, 1.3)
		var least := INF
		for i in 60 * 12:
			a.step(1.0 / 60.0)
			b.step(1.0 / 60.0)
			least = minf(least, _apart(a, b))
		if minds:
			check("head on, they pass each other with room", least > TOUCH and not a.is_walking() and not b.is_walking(), "%.2f m" % least)
		else:
			check("the measure sees two who do walk through each other", least < 0.1, "%.2f m" % least)
		a.bodies_fn = fns[0]
		a.way_fn = fns[1]
		b.bodies_fn = fns[2]
		b.way_fn = fns[3]
	for man in [[c._rich, c._rich_brain], [c._utah, c._utah_brain]]:
		man[0].stop()
		man[0].place(man[1].world(man[1].spot))


## Lil Blunt stands in the only way through: nobody goes through him, and he is eased aside, not stood against for ever.
func _player_in_the_way() -> void:
	var m: Ep2TownFolk = c._sheriff
	var was: Vector3 = m.position
	var pw: Vector3 = c._player_pos
	m.place(Vector3(0.0, 0.0, 1330.0))
	m.way_fn = func(_p: Vector3) -> bool: return false
	c._player_pos = Vector3(0.0, 0.0, 1332.0)
	m.walk_to(Vector3(0.0, 0.0, 1334.0), 1.3)
	var least := INF
	for i in 60 * 14:
		m.step(1.0 / 60.0)
		c._give_way(1.0 / 60.0)
		least = minf(least, Vector2(m.position.x - c._player_pos.x, m.position.z - c._player_pos.z).length())
	check("he never walks through Lil Blunt", least > TOUCH, "%.2f m" % least)
	check("and he still gets where he was going", not m.is_walking(), "%s, Lil Blunt %s, held %.1f" % [m.position, c._player_pos, m.held_s])
	m.way_fn = c._open_to_walkers
	m.stop()
	m.place(was)
	c._player_pos = pw


## `minutes` of Rich and Utah at their work, upstairs and down.
func _shopmen(minutes: float) -> void:
	var r: Ep2ArmoryBrain = c._rich_brain
	var u: Ep2ArmoryBrain = c._utah_brain
	var least := INF
	var places: Dictionary = {}
	var still := 0.0
	var longest := 0.0
	for i in int(60 * 60 * minutes):
		r.step(1.0 / 60.0, FAR)
		u.step(1.0 / 60.0, FAR)
		least = minf(least, _apart(r.folk, u.folk))
		places["r" + r.spot] = true
		places["u" + u.spot] = true
		still = still + 1.0 / 60.0 if r.folk.held_s > 0.0 and u.folk.held_s > 0.0 else 0.0
		longest = maxf(longest, still)
	check("Rich and Utah never walk through each other", least > TOUCH, "nearest %.2f m in %.0f min" % [least, minutes])
	check("they never stand blocking each other", longest < 3.0, "%.1f s" % longest)
	check("they still work all over the shop", places.size() >= 12 and r.visits_upstairs + u.visits_upstairs > 0, "%d places" % places.size())


## Every pair of people in the town over `minutes`, the story men included.
func _whole_town(minutes: float) -> void:
	c.skip_armory_intro()
	var worst: Dictionary = {}
	for i in int(minutes * 60.0 * 30.0):
		c.step(1.0 / 30.0)
		if i % 60 == 0:
			await get_tree().process_frame
		if i % 3 != 0:
			continue
		var folk: Array = []
		for f in [c._rich, c._utah, c._sheriff, c._minister]:
			folk.append([str(f.name), f])
		for p in c._people.people:
			folk.append([p.id, p.folk])
		_pairs(folk, i / 30, worst)
	check("nobody in the town walks through anybody", worst.is_empty(), str(worst))


## The nearest that any two of `folk` ([name, body]) come while one of them walks, kept in `worst` when they touch.
func _pairs(folk: Array, at_s: int, worst: Dictionary) -> void:
	for a in folk.size():
		var fa: Ep2TownFolk = folk[a][1]
		if not fa.visible or fa.dead:
			continue
		for b in range(a + 1, folk.size()):
			var fb: Ep2TownFolk = folk[b][1]
			if not fb.visible or fb.dead or not (fa.is_walking() or fb.is_walking()):
				continue
			var d: float = _apart(fa, fb)
			var key: String = "%s/%s" % [folk[a][0], folk[b][0]]
			if d < TOUCH and d < float(worst.get(key, [INF])[0]):
				worst[key] = [snappedf(d, 0.01), fa.position.snapped(Vector3.ONE * 0.1), at_s]


## The robbery at the auction: Jack Hammer and his crew out of the hall and into the surrey.
func _auction() -> void:
	var house := Ep2AuctionHouse.new()
	add_child(house)
	for i in 400:
		if not house.built:
			house.build_next()
	var folk: Array = []
	for f in house.find_children("*", "Ep2TownFolk", true, false):
		folk.append([str(f.name), f])
	var worst: Dictionary = {}
	for i in 30 * 75:
		house.tick(1.0 / 30.0, Vector3(0, 0, 10), Vector3.FORWARD)
		if i % 3 == 0:
			_pairs(folk, i / 30, worst)
	check("nobody at the auction walks through anybody, the robbers included", folk.size() > 20 and worst.is_empty(), "%d people %s" % [folk.size(), worst])
	house.queue_free()
