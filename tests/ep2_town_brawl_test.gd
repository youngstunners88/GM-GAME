extends Node
## When two townsmen fall out in the real town: words stay between the two of them; a fist fight draws the people who can see it, once,
## each to a place of their own; gunfire, the draw, a death and a story scene end it; everyone goes back to what they were doing.
## godot --headless res://tests/ep2_town_brawl_test.tscn
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const DT := 0.05
const FAR := Vector3(80.0, 0.0, 1300.0)
const MID := Vector2(0.0, 1428.0)
var checks: int = 0
var failures: int = 0
var town: GoldTownChamber
var crowd: Ep2TownPeople
var overlaps: int = 0
var in_walls: int = 0


func check(label: String, ok: bool, detail: Variant = "") -> void:
	checks += 1
	if not ok:
		failures += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok else "  (%s)" % str(detail))


func _ready() -> void:
	town = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	town.setup(0, [], 0)
	await get_tree().process_frame
	crowd = town.get_people()
	check("the whole cast is in town", crowd.people.size() == 13, crowd.people.size())
	_words()
	_fight()
	_nobody_to_part_them()
	_again_and_again()
	_gunfire()
	_draw()
	_death()
	_story_body()
	_saved()
	_on_its_own()
	_town_drives_it()
	_yard_row()
	town.free()
	print("EP2_TOWN_BRAWL: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _at(p: Ep2TownPeople.Person) -> Vector2:
	return Vector2(p.folk.position.x, p.folk.position.z)


## Everyone standing about near the middle of the street, free, with nothing booked.
func _stage() -> void:
	crowd.brawl.forget()
	crowd.quarrels = false
	crowd.set_context("normal")
	crowd.reservations.clear()
	crowd._startle_left.clear()
	crowd.keep_clear.clear()
	var spots: Dictionary = {"rancher": Vector2(0.4, 0.0), "clerk": Vector2(-1.9, -2.2), "youth": Vector2(1.9, -5.4), "lady": Vector2(-1.8, 4.6),
		"dressmaker": Vector2(1.6, 6.0), "grandma": Vector2(-1.9, -6.4), "boy": Vector2(1.8, 3.4), "braided_girl": Vector2(-0.4, 8.0),
		"bob_girl": Vector2(0.8, -8.0), "grandmother": Vector2(-0.6, 11.0), "bald_worker": Vector2(0.3, -11.0)}
	for p in crowd.people:
		if not spots.has(p.id):
			continue
		var q: Vector2 = crowd.navigation.closest(MID + spots[p.id])
		p.folk.revive()
		p.folk.use_height = false
		p.folk.place(Vector3(q.x, 0.0, q.y))
		p.state = "pause"
		p.timer = 90.0
		p.fear = 0.0
		p.parcel_t = 0.0
		p.social_cd = 90.0
		p.destination = ""
		p.shop = ""
		p.seat = -1
		p.slot = -1
		p.partner = ""
		p.waypoints.clear()
		crowd._leave_bench(p)
		crowd._let_go(p)
		p.folk.hold_clip("Observe")


func _watch(seconds: float, until: Callable = Callable()) -> bool:
	for i in int(seconds / DT):
		crowd.step(DT, FAR)
		for a in crowd.people.size():
			var p: Ep2TownPeople.Person = crowd.people[a]
			if p.state in crowd.BRAWL.STATES and not crowd.navigation.is_standing_clear(_at(p)):
				in_walls += 1
			for b in range(a + 1, crowd.people.size()):
				var o: Ep2TownPeople.Person = crowd.people[b]
				if absf(p.folk.position.y - o.folk.position.y) < 1.0 and _at(p).distance_to(_at(o)) < 0.60:
					overlaps += 1
		if until.is_valid() and until.call():
			return true
	return false


func _phase_is(what: String) -> Callable:
	return func() -> bool: return crowd.brawl.phase == what


func _busy() -> Array:
	return crowd.people.filter(func(p: Ep2TownPeople.Person) -> bool: return p.state in crowd.BRAWL.STATES).map(func(p: Ep2TownPeople.Person) -> String: return p.id)


func _why() -> String:
	return str(crowd.brawl.log[-1].why)


func _roles() -> Dictionary:
	var out: Dictionary = {}
	for id: String in crowd.brawl.roles:
		out[id] = crowd.brawl.role_of(id)
	return out


func _words() -> void:
	print("-- an argument")
	_stage()
	check("one man can have it out with another", crowd.brawl.start(crowd, "clerk", "rancher", false))
	check("...and not with two at once", not crowd.brawl.start(crowd, "youth", "rancher", true))
	check("they come face to face and argue", _watch(15.0, _phase_is("argue")))
	var gap: float = _at(crowd.person("clerk")).distance_to(_at(crowd.person("rancher")))
	check("...within arm's reach, not in each other", gap > 0.62 and gap < 1.0, gap)
	var drawn: Array = []
	_watch(20.0, func() -> bool:
		if _busy().size() > 2: drawn.append(_busy())
		return crowd.brawl.phase == "")
	check("nobody else is drawn into words", drawn.is_empty() and crowd.brawl.called == 0, drawn)
	check("it is talked out and both are free", crowd.brawl.log.any(func(e: Dictionary) -> bool: return e.why == "talked out") and _busy().is_empty())


func _fight() -> void:
	print("-- a fist fight on a full street")
	_stage()
	# the dressmaker stands behind a building; when the first fist goes up the lady is passing on her way to the water
	var hid: Ep2TownPeople.Person = crowd.person("dressmaker")
	var behind: Vector2 = _out_of_sight()
	hid.folk.place(Vector3(behind.x, 0.0, behind.y))
	check("there is ground close by that walls hide from it", behind != Vector2.INF and behind.distance_to(MID) < 15.9, behind)
	check("it can be staged", crowd.brawl.start(crowd, "clerk", "rancher", true))
	_watch(15.0, _phase_is("argue"))
	var lady: Ep2TownPeople.Person = crowd.person("lady")
	lady.destination = "water"
	crowd.reservations["water"] = "lady"
	lady.waypoints = crowd.navigation.path(_at(lady), crowd.navigation.closest(Ep2TownPeople.PLACES["water"]))
	lady.state = "walk"
	crowd.brawl._ends = 0.0
	check("it comes to blows", _watch(5.0, _phase_is("fight")))
	check("the passer-by on an errand stops for it", crowd.brawl.has("lady"))
	var roles: Dictionary = _roles()
	print("    ", roles)
	var kinds: Array = roles.values()
	check("one goes in to part them", kinds.count("part") == 1, roles)
	check("others root and others watch", kinds.has("root") and kinds.has("watch"), roles)
	check("no more than five are called", roles.size() - 2 <= 5 and roles.size() - 2 >= 2, roles.size())
	check("nobody is called from behind a wall", not roles.has("dressmaker"), roles)
	check("the one on an errand keeps his place booked", crowd.reservations.get("water", "") == "lady")
	var waits: Array = []
	for id: String in roles:
		if roles[id] != "fighter": waits.append(snappedf(crowd.brawl.roles[id].wait, 0.01))
	var uneven: Dictionary = {}
	for w: float in waits: uneven[w] = true
	check("they do not all move at once", uneven.size() == waits.size(), waits)
	_watch(30.0, _phase_is("part"))
	var spread: bool = true
	for id: String in roles:
		var d: float = _at(crowd.person(id)).distance_to(crowd.brawl.centre)
		if roles[id] in ["root", "watch"] and d < 1.9:
			spread = false
	check("the onlookers stand clear of the fists", spread)
	check("...and their fists are open again", town.find_children("Fists", "", true, false).size() == 2
		and town.find_children("Fists", "", true, false).all(func(f: SkeletonModifier3D) -> bool: return not f.active))
	check("blows land", crowd.brawl.blows > 0, crowd.brawl.blows)
	check("he parts them", crowd.brawl.phase == "part" and _why() == "parted", _why())
	check("witnesses were looked for once", crowd.brawl.called == 1, crowd.brawl.called)
	_watch(8.0, _phase_is(""))
	check("everyone is let go", _busy().is_empty() and crowd.brawl.roles.is_empty(), _busy())
	check("she walks on to the same errand", lady.destination == "water" and lady.state in ["walk", "pause"], [lady.state, lady.destination])
	_watch(25.0, func() -> bool: return int(lady.visits.get("water", 0)) > 0)
	check("...and gets there", int(lady.visits.get("water", 0)) > 0)


## Standing ground near the fight that no straight line reaches without a wall.
func _out_of_sight() -> Vector2:
	for ring in [10.0, 12.0, 14.0]:
		for k in 48:
			var q: Vector2 = crowd.navigation.closest(MID + Vector2.from_angle(TAU * k / 48.0) * ring)
			if q.distance_to(MID) > 8.0 and q.distance_to(MID) < 15.5 and not crowd.brawl._sees(crowd, q, MID) \
					and not crowd.brawl._sees(crowd, q, MID + Vector2(0.8, 0.0)) and not crowd.brawl._sees(crowd, q, MID - Vector2(0.8, 0.0)):
				return q
	return Vector2.INF


func _nobody_to_part_them() -> void:
	print("-- with only children and the old to see it")
	_stage()
	for id: String in ["youth", "lady", "dressmaker", "bald_worker"]:
		crowd.person(id).external_owner = "test"
	crowd.brawl.start(crowd, "clerk", "rancher", true)
	_watch(30.0, _phase_is("fight"))
	check("nobody unfit steps between two men", not _roles().values().has("part"), _roles())
	check("children never cheer it on", ["boy", "braided_girl", "bob_girl"].all(func(id: String) -> bool: return crowd.brawl.role_of(id) in ["", "watch"]), _roles())
	_watch(40.0, _phase_is(""))
	check("it blows out by itself", crowd.brawl.log[-1].why == "spent" and _busy().is_empty(), crowd.brawl.log[-1])
	for id: String in ["youth", "lady", "dressmaker", "bald_worker"]:
		crowd.person(id).external_owner = ""


func _again_and_again() -> void:
	print("-- six in a row")
	var ended: int = 0
	var most: int = 0
	var nodes: Array = []
	for i in 6:
		_stage()
		var pair: Array = [["clerk", "rancher"], ["youth", "rancher"], ["rancher", "clerk"]][i % 3]
		if not crowd.brawl.start(crowd, pair[0], pair[1], true):
			print("    could not start ", pair)
			continue
		if _watch(60.0, func() -> bool:
				most = maxi(most, crowd.brawl.roles.size())
				return crowd.brawl.phase == ""):
			ended += 1
		nodes.append(town.find_children("Struck*", "", true, false).size() + town.find_children("CelVoice", "", true, false).size())
	check("every one of them ends", ended == 6 and _busy().is_empty(), ended)
	check("never more than seven people in it", most <= 7, most)
	check("one voice and two thuds a person at most, however often", nodes[-1] <= 13 + 3 * 2, nodes)
	check("nobody walked into anybody", overlaps == 0, overlaps)
	check("nobody in it stood in a wall", in_walls == 0, in_walls)
	# the rest of the day goes on while the next quarrel is a long way off
	for p in crowd.people:
		p.timer = minf(p.timer, 1.0)
	crowd.quarrels = true
	var shop: Array = [0]
	var fights: int = crowd.brawl.log.size()
	_watch(150.0, func() -> bool:
		for p in crowd.people:
			if p.state == "shop_in": shop[0] += 1
		return false)
	check("people go shopping as before in the meantime", shop[0] > 0)
	check("...and nobody starts again straight away", crowd.brawl.log.size() == fights and crowd.brawl.phase == "", crowd.brawl.phase)
	crowd.quarrels = false


func _gunfire() -> void:
	print("-- a shot while they are at it")
	_stage()
	crowd.brawl.start(crowd, "clerk", "rancher", true)
	_watch(30.0, _phase_is("fight"))
	_watch(3.0)
	var was: Array = _busy()
	var voices: int = crowd.voice_log.size()
	crowd.notify_danger(Vector3(MID.x, 0.0, MID.y + 4.0), 32.0)
	check("the fight is over at once", crowd.brawl.phase == "" and _why() == "danger" and _busy().is_empty(), crowd.brawl.phase)
	check("all who stood there run for cover", was.size() >= 4 and was.all(func(id: String) -> bool: return crowd.person(id).state in ["flee", "shelter"]),
		was.map(func(id: String) -> String: return crowd.person(id).state))
	check("one shot is one alarm", crowd.voice_log.size() - voices <= Ep2TownPeople.MAX_VOICES, crowd.voice_log.size() - voices)
	var lines: int = crowd.brawl.log.size()
	_watch(2.0)
	crowd.notify_danger(Vector3(MID.x, 0.0, MID.y + 4.0), 32.0)
	_watch(60.0)
	check("a second shot sets nothing going again", crowd.brawl.log.size() == lines)
	check("afterwards they all calm down", crowd.people.all(func(p: Ep2TownPeople.Person) -> bool: return p.state not in ["flee", "shelter"]))


func _draw() -> void:
	print("-- the draw")
	_stage()
	crowd.brawl.start(crowd, "clerk", "rancher", true)
	_watch(30.0, _phase_is("fight"))
	_watch(2.0)
	crowd.set_context("duel")
	check("the street is given to the draw", crowd.brawl.phase == "" and _why() == "duel" and _busy().is_empty())
	check("nobody can start one during it", not crowd.brawl.start(crowd, "youth", "clerk", true))
	_watch(60.0)
	check("the duelling lane is clear", crowd.duel_lane_clear())
	crowd.set_context("normal")


func _death() -> void:
	print("-- one of them is shot")
	_stage()
	crowd.brawl.start(crowd, "clerk", "rancher", true)
	_watch(30.0, _phase_is("fight"))
	var folk: Ep2TownFolk = crowd.person("rancher").folk
	town.get("_law")._kill_person({"folk": folk, "point": folk.global_position + Vector3.UP}, Vector3.FORWARD)
	check("the law is after Lil Blunt as ever", town.get("_law").is_arrest_active() and GameManager.town_standing == "cold")
	_watch(1.0)
	check("nobody fights a dead man", crowd.brawl.phase == "" and _busy().is_empty() and folk.dead, crowd.brawl.phase)
	GameManager.set_town_standing("neutral")


func _story_body() -> void:
	print("-- the Sheriff needs the ground")
	_stage()
	crowd.brawl.start(crowd, "clerk", "rancher", true)
	_watch(30.0, _phase_is("fight"))
	crowd.set_keep_clear("sheriff", Vector3(crowd.brawl.centre.x, 0.0, crowd.brawl.centre.y))
	_watch(6.0, _phase_is(""))
	check("they break it up for him", crowd.brawl.phase == "" and _why() == "room", [crowd.brawl.phase, _why()])
	crowd.clear_keep_clear("sheriff")


func _saved() -> void:
	print("-- saved in the middle of it")
	_stage()
	var lady: Ep2TownPeople.Person = crowd.person("lady")
	lady.destination = "notice"
	crowd.reservations["notice"] = "lady"
	crowd.brawl.start(crowd, "clerk", "rancher", true)
	_watch(30.0, _phase_is("fight"))
	_watch(4.0)
	var data: Variant = JSON.parse_string(JSON.stringify(crowd.snapshot()))
	check("the save holds people standing about, no quarrel", (data.people as Array).all(func(r: Dictionary) -> bool: return not str(r.state).begins_with("brawl")))
	check("it loads", crowd.restore(data))
	check("...with nobody in a quarrel", crowd.brawl.phase == "" and _busy().is_empty())
	_watch(20.0)
	check("...and it does not start over", crowd.brawl.phase == "")


func _on_its_own() -> void:
	print("-- by themselves")
	_stage()
	crowd.quarrels = true
	var lb := Vector3(MID.x + 2.0, 0.0, MID.y + 12.0)
	var began: float = -1.0
	for i in int(400.0 / DT):
		crowd.step(DT, lb)
		if crowd.brawl.phase != "":
			began = i * DT
			break
	check("two of them fall out within a few minutes", began > 30.0, began)
	crowd.brawl.stop(crowd, "test")
	_stage()
	crowd.quarrels = true
	var log_size: int = crowd.brawl.log.size()
	_watch(200.0)
	check("...never where Lil Blunt cannot see it", crowd.brawl.log.size() == log_size)
	crowd.quarrels = false


func _town_drives_it() -> void:
	print("-- the town's own tick")
	town.get("_law").law_state = "idle"
	town._sheriff_says_t = 1.0
	town._player_pos = Vector3(2.0, 0.0, 1440.0)
	town._mounted = true
	town._tick(DT)
	check("nobody starts one while he rides in", not crowd.quarrels)
	town._mounted = false
	town._tick(DT)
	check("...nor while the Sheriff speaks", not crowd.quarrels and not crowd.brawl.aloud)
	town._sheriff_says_t = 0.0
	town._tick(DT)
	check("the street may quarrel while he is free to walk it", crowd.quarrels and crowd.brawl.aloud, [town._beat, town._sheriff_says_t])
	town._shop_open = true
	town._tick(DT)
	check("...not while somebody is serving him", not crowd.quarrels and not crowd.brawl.aloud)
	town._shop_open = false
	town._tick(DT)
	check("...and again once he is done", crowd.quarrels)


func _yard_row() -> void:
	print("-- a row in the yard")
	_stage()
	var yard: Node = town.get("_stockpile").hands
	yard._open_talk([yard.by_id.digger.m, yard.by_id.barrowman.m], "chat_dirt", Vector3.ZERO, true)
	var row: RefCounted = yard.talks[-1]
	check("it is hot", row.hot and row.heat() > 0.0)
	for i in int(60.0 / DT):
		row.step(DT)
	check("it ends as words, and the street takes no part", row.over and _busy().is_empty() and crowd.brawl.phase == "")
