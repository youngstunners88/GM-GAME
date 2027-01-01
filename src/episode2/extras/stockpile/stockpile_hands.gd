extends Node3D
## The Stockpile's second team, round the crew's ore line: a digger, a barrowman and a man on the pick (the stacker) on the pay dirt, a porter and a clerk who
## weigh and write down every gold bar, and a foreman. The work makes the reasons (a full page, a light bar, a slow barrow, a worn hammer)
## and the reasons make the rows, the talks and the trips into town.

const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const MAN := preload("res://src/episode2/extras/stockpile/crew_man.gd")
const SHOVEL := preload("res://src/episode2/extras/stockpile/yard_shovel.gd")
const PICK := preload("res://src/episode2/extras/stockpile/yard_pick.gd")
const BARROW := preload("res://src/episode2/extras/stockpile/yard_barrow.gd")
const TALK := preload("res://src/episode2/extras/stockpile/yard_talk.gd")
const ERRAND := preload("res://src/episode2/extras/stockpile/yard_errand.gd")
const PEOPLE := "res://src/episode2/extras/people/"
const CREW := "res://src/episode2/extras/stockpile/crew/"

## [id, body, height, local place, local yaw, tint]
const HANDS := [
	["foreman", PEOPLE + "auction_tanhat.glb", 1.80, Vector2(1.2, 6.3), PI, Color.WHITE],
	["clerk", PEOPLE + "auction_greywatch.glb", 1.74, Vector2(-0.6, -4.38), 0.0, Color.WHITE],
	["porter", PEOPLE + "townsman_bald_worker.glb", 1.82, Vector2(-3.0, -2.2), PI, Color.WHITE],
	["digger", PEOPLE + "auction_attendee.glb", 1.77, Vector2(8.3, 3.75), 1.64, Color(0.92, 0.84, 0.74)],
	["barrowman", PEOPLE + "auction_brownvest.glb", 1.79, Vector2(10.8, 4.75), -PI * 0.5, Color(0.90, 0.84, 0.76)],
	["stacker", CREW + "crew_carrier.glb", 1.75, Vector2(-7.75, 3.75), 2.15, Color(1.0, 0.86, 0.72)],
]
const NODES := {
	"post": Vector2(-0.6, -4.38), "aisle": Vector2(0.86, -4.3), "mid": Vector2(0.72, -1.3), "scale2": Vector2(-0.4, -2.18), "pile0": Vector2(-3.0, -2.2),
	"pile1": Vector2(1.9, -2.2), "bay": Vector2(3.0, -1.2), "side": Vector2(5.5, -0.25), "post_right": Vector2(5.85, 1.3), "yard": Vector2(5.6, 5.0),
	"digger": Vector2(7.1, 3.1), "lane": Vector2(4.6, 7.6), "over": Vector2(1.2, 6.3), "scale": Vector2(2.4, 4.2), "lane_mid": Vector2(-2.0, 7.7),
	"lane_left": Vector2(-7.6, 7.7), "west": Vector2(-7.7, 5.5), "breaker": Vector2(-5.9, 4.1), "stacker": Vector2(-8.0, 5.2),
	"back": Vector2(0.8, -5.4), "racks": Vector2(-1.8, -5.5), "bin": Vector2(3.1, -3.3), "gate": Vector2(0.8, 11.8),
}
const EDGES := [["post", "aisle"], ["aisle", "mid"], ["aisle", "back"], ["back", "racks"], ["mid", "scale2"], ["scale2", "pile0"], ["scale2", "pile1"],
	["mid", "pile1"], ["mid", "bay"], ["bay", "bin"], ["bay", "side"], ["side", "post_right"], ["post_right", "yard"], ["post_right", "digger"],
	["yard", "lane"], ["yard", "scale"], ["lane", "over"], ["over", "scale"], ["over", "lane_mid"], ["lane", "lane_mid"], ["lane_mid", "lane_left"],
	["lane_left", "west"], ["west", "breaker"], ["lane_mid", "breaker"], ["west", "stacker"], ["lane", "gate"], ["lane_mid", "gate"]]

const DIG_AT := Vector2(9.2, 2.75)            # where the digger's blade goes in
const TRAY_AT := Vector2(9.5, 4.75)           # the parked barrow's tray
const TIP_AT := Vector2(-9.6, 5.0)            # the tipped dirt
const PICK_SIDE := Vector2(-0.84, 0.54)       # which side of the rock the man on the pick stands
const DIRT_A_BLOW := 0.50                     # shovelfuls of the tipped dirt he works off with each blow
const ROCK_CROWN := 0.18                      # m over the rock's middle: where the point lands
const NEXT_ROCK := 9.0                        # s a clean rock lies when there is no breaker
const OUT_PATH := [Vector2(10.8, 4.75), Vector2(9.4, 4.95), Vector2(8.1, 6.0), Vector2(6.6, 7.9), Vector2(4.4, 9.0), Vector2(0.0, 9.1), Vector2(-5.6, 9.1),
	Vector2(-8.2, 9.0), Vector2(-9.45, 8.3), Vector2(-9.6, 7.2)]
const TURN_AT := Vector2(-9.6, 8.6)
const HOME_PATH := [Vector2(-9.6, 8.6), Vector2(-8.6, 9.9), Vector2(-6.0, 10.4), Vector2(4.0, 10.4), Vector2(9.0, 10.2), Vector2(11.1, 9.1), Vector2(11.9, 7.2),
	Vector2(11.95, 5.8), Vector2(11.5, 4.9), Vector2(10.8, 4.75)]
const LOADED_MPS := 1.04
const EMPTY_MPS := 1.42
const WALK_MPS := 1.18
const THINKS_AGAIN := 5.0                     # s held up before he looks for another way there
const HURRY_MPS := 1.55                       # the foreman after somebody
const TOWN_MPS := 1.35
const LEADING_MPS := 1.15                     # with a horse on a rope
const KNOT_SECONDS := 1.8
const PILE_MAX := 14.0                        # shovelfuls lying at the tip before the man on the pick is behind

const BARS := 8
const BAR := Vector3(0.34, 0.09, 0.15)
const PLATE := Vector3(0.0, 0.135, 0.18)      # a bar on the plate, in the scale's frame
const BEAM_AT := Vector3(-0.24, 1.21, -0.66)
const POISE_BARE := 0.02
const POISE_BAR := 0.24
const LIGHT_CHANCE := 0.16                    # a bar that weighs less than the book says
const SEEN := 260.0
const SPARE_AT := Vector3(6.52, 0.02, 0.36)

## What the foreman may do next: name -> weight. Whatever he did lately counts for less.
const ROUNDS := {"watch": 1.0, "racks": 0.8, "chase_digger": 1.0, "chase_stacker": 1.0, "chase_breaker": 0.8, "row_scale": 1.6, "book": 0.9, "bin": 0.6,
	"rich": 1.3, "dude": 0.9}


const STARTS := {"foreman": "watch", "clerk": "post", "porter": "rest", "digger": "dig", "barrowman": "park", "stacker": "rest"}


class Hand:
	var id: String = ""
	var m: Node3D = null
	var state: String = ""
	var t: float = 0.0
	var n: int = 0
	var node: String = ""                 # the yard spot he stands on, "" on the way or in town
	var path: Array = []                  # world points still to walk
	var talk: RefCounted = null
	var errand: RefCounted = null
	var alert_t: float = 0.0
	var danger := Vector3.ZERO
	var stuck: float = 0.0
	var waited: float = 0.0               # s he has stood for the same man
	var fuss: float = 0.0                 # how often he has stepped round somebody lately
	var slim: float = 0.0                 # s he squeezes by instead
	var round_him: bool = false           # the first point of his path is a step round somebody
	var detour: Array = []                # the points of his path that only take him round somebody
	var after: String = ""                # the job he set out for, done where he arrives


var hands: Array = []
var by_id: Dictionary = {}
var circles: Array = []
var crew: Node = null
var town: Node = null
var talks: Array = []
var barrow: RefCounted = null
var shovels: Dictionary = {}
var loaded: int = 0                          # shovelfuls in the barrow
var rest_for: float = 4.0                    # s a shoveller leans before he finds himself something to do
var want: int = 7                            # ...and how many this load takes
var tipped: float = 3.0                      # shovelfuls lying at the tip
var stacked: int = 0
var bars: Array = []                         # {node, pile, slot, light}
var source: int = 0                          # the pallet they are weighed from
var on_plate: Dictionary = {}
var weighed: bool = false
var tilt: float = 0.0
var page: int = 0                            # bars written down on this sheet
var sheets: int = 0
var happened: Array = []                     # names of what has gone on, oldest first
var trips: Dictionary = {}                   # who -> trips finished
var rng := RandomNumberGenerator.new()
var _recent: Array = []
var _tilt_v: float = 0.0
var _poise_x: float = POISE_BARE
var _beam: Node3D = null
var _poise: Node3D = null
var _spare: Node3D = null
var _spare_rest := Transform3D.IDENTITY
var _spare_held: float = 0.0
var _paper: Node3D = null
var _tip: Node3D = null
var _tip_shown: float = 0.0
var _out := Curve3D.new()
var _back := Curve3D.new()
var _held: Dictionary = {}                   # the bar in the porter's hands
var _laid: Dictionary = {}                   # ...and the one he has just put down
var _bar_from := Vector3.ZERO
var _chat_t: float = 25.0
var _errand_t: float = 35.0
var _last_trip: String = ""
var _last_light: bool = false
var _links: Dictionary = {}
var _beckoned: bool = false                  # the stacker has waved this barrow in


## `props` is the town's collision list; `crew_node` the ore line's crew.
func build(props: Array, crew_node: Node, p_town: Node = null) -> void:
	crew = crew_node
	town = p_town
	rng.seed = 23 if p_town == null else randi()
	for row in HANDS:
		await Ep2Slice.warm(str(row[1]))
		if Ep2Slice.due(): await Ep2Slice.next()
		var m: Node3D = MAN.new()
		add_child(m)
		if not m.setup(str(row[0]), str(row[1]), float(row[2]), SITE.ground):
			m.queue_free()
			continue
		crew._light(m)
		_tint(m, row[5])
		var h := Hand.new()
		h.id = str(row[0])
		h.m = m
		m.stand_at(_w(row[3]), SITE.YAW + float(row[4]))
		m.step(0.0)
		circles.append(m.circle)
		hands.append(h)
		by_id[h.id] = h
	if by_id.size() < HANDS.size():
		return
	if Ep2Slice.due(): await Ep2Slice.next()
	for e in EDGES:
		_links.get_or_add(e[0], []).append(e[1])
		_links.get_or_add(e[1], []).append(e[0])
	_build_gear()
	circles.append(barrow.circle)
	props.append_array(circles)
	by_id.foreman.node = "over"
	by_id.clerk.node = "post"
	by_id.porter.node = "pile0"
	for start in STARTS:
		_go(by_id[start], STARTS[start])
	page = BARS - 3
	loaded = 2
	barrow.full = 0.25


func _build_gear() -> void:
	var kit: Node3D = (load(SITE.KIT) as PackedScene).instantiate() as Node3D
	var depot: Node3D = (load(SITE.STOCKPILE) as PackedScene).instantiate() as Node3D
	barrow = BARROW.new()
	barrow.setup(kit, self, by_id.barrowman.m)
	_tip = SITE.take(kit, "Heap_Dirt", self)
	_tip.name = "TippedDirt"
	SITE.wet_dirt(_tip)
	_show_tip(100.0)
	var spade = SHOVEL.new()
	spade.setup(kit, self, by_id.digger.m, _w(DIG_AT), _w(TRAY_AT))
	shovels.digger = spade
	shovels.stacker = PICK.new()
	shovels.stacker.setup(self)
	_stand_to_rock()
	shovels.digger.face = _height_at("Works_Pile_Fines1", _w(DIG_AT))
	var head := Node3D.new()
	head.name = "BarScale"
	add_child(head)
	head.transform = SITE.xform() * Transform3D(Basis.IDENTITY, SITE.SCALE2)
	_beam = SITE.take(depot, "ScaleBeam", head)
	_beam.position = BEAM_AT
	_poise = SITE.take(depot, "ScalePoise", _beam)
	_spare = SITE.take_moving(depot, "Sledge", self)
	_spare.name = "SpareHammer"
	_spare_rest = SITE.xform() * Transform3D(Basis(Vector3.BACK, -0.14), SPARE_AT)
	_spare_rest = _spare_rest * Transform3D(Basis(Vector3.BACK, PI), Vector3(0.0, 0.98, 0.0))      # head down, the butt on the post
	_spare.global_transform = _spare_rest
	var mesh: ArrayMesh = _bar_mesh()
	for i in BARS:
		var n := MeshInstance3D.new()
		n.name = "Bar%d" % i
		n.mesh = mesh
		n.material_override = SITE.gold()
		add_child(n)
		bars.append({"node": n, "pile": 0, "slot": i, "light": false})
		n.global_transform = _slot(0, i)
	_paper = MeshInstance3D.new()
	_paper.name = "TallySheet"
	var sheet := BoxMesh.new()
	sheet.size = Vector3(0.17, 0.004, 0.24)
	(_paper as MeshInstance3D).mesh = sheet
	(_paper as MeshInstance3D).material_override = SITE.depot_mat("SD_Paper")
	add_child(_paper)
	_paper.hide()
	for pair in [[_out, OUT_PATH], [_back, HOME_PATH]]:
		var pts: Array = pair[1]
		pair[0].bake_interval = 0.05
		for i in pts.size():
			var tan: Vector3 = (_w(pts[mini(i + 1, pts.size() - 1)]) - _w(pts[maxi(i - 1, 0)])) / 6.0
			pair[0].add_point(_w(pts[i]), -tan, tan)
	kit.free()
	depot.free()


## The man on the pick, whoever he is now, takes his stand where his own swing meets the rock.
func _stand_to_rock() -> void:
	var m: Node3D = by_id.stacker.m
	if m.down != "":
		return
	var p = shovels.stacker
	p.measure(m, crew.rock.home + Vector3.UP * ROCK_CROWN, crew._w_dir(Vector3(PICK_SIDE.x, 0.0, PICK_SIDE.y)))
	m.stand_at(p.stand, p.yaw)


## The second team as it stands at the start of a shift, whoever holds each job now.
func start_shift() -> void:
	for s in talks:
		s.close()
	talks.clear()
	for h: Hand in hands:
		end_errand(h)
		h.talk = null
		h.path = []
		h.node = ""
		h.after = ""
		h.n = 0
		h.alert_t = 0.0
		h.stuck = 0.0
		h.waited = 0.0
		h.fuss = 0.0
		h.slim = 0.0
		h.round_him = false
		if town != null and town._people != null:
			town._people.clear_keep_clear("yard_" + h.id)
		crew._ready_man(h.m)
		for row in HANDS:
			if row[0] == h.id:
				h.m.stand_at(_w(row[3]), SITE.YAW + float(row[4]))
		_go(h, STARTS[h.id])
	by_id.foreman.node = "over"
	by_id.clerk.node = "post"
	by_id.porter.node = "pile0"
	_errand_t = maxf(_errand_t, rng.randf_range(45.0, 100.0))
	for bar in [_held, on_plate]:                                  # what was in hand or on the plate is back on the pile
		if not bar.is_empty():
			bar.slot = _pile_bars(source).size()
			bar.pile = source
	_held = {}
	_laid = {}
	on_plate = {}
	weighed = false
	for bar in bars:
		bar.node.global_transform = _slot(bar.pile, bar.slot)
	tilt = 0.0
	_tilt_v = 0.0
	_poise_x = POISE_BARE
	if page >= BARS or _paper.visible:
		page = 0
		sheets += 1
	_paper.hide()
	_spare_held = 0.0
	_spare.global_transform = _spare_rest
	barrow.park(by_id.barrowman.m)
	_stand_to_rock()
	for id in shovels:
		shovels[id].reset()
		if by_id[id].m.down == "":
			shovels[id].keep(by_id[id].m)


## He is not going, or not coming back: whoever he was with is free of him.
func end_errand(h: Hand) -> void:
	if h.errand == null:
		return
	if (h.errand.phase in ["talk", "aside"] or h.errand.to == "dude") and h.errand.host() != null:
		h.errand.host_free()
	if crew.voice != null:
		crew.voice.hush(h.m)
	if h.errand.deal != null:
		if h.errand.leading(h.m):
			h.errand.horse().let_go(h.errand.horse_way(h.m.position))
		h.errand.deal.close(h.m)
	h.errand = null
	_errand_t = rng.randf_range(45.0, 100.0)


## The crew calls this once a step while the yard is awake.
func tick(delta: float) -> void:
	for s in talks.duplicate():
		s.step(delta)
		if s.over:
			talks.erase(s)
	for h: Hand in hands:
		_step_hand(h, delta)
	_clear_horse()
	_step_scale(delta)
	barrow.show_load(delta)
	_show_tip(delta)
	_think(delta)


## Lil Blunt is too far off to see the yard: only a man out on an errand carries on.
func tick_away(delta: float) -> void:
	_clear_horse()
	for h: Hand in hands:
		if h.errand != null or h.m.down != "" and not h.m.landed:
			_step_hand(h, delta)


func _step_hand(h: Hand, delta: float) -> void:
	if h.m.down != "":
		h.m.step_down(delta, crew.loss.watched() if crew.loss != null else Vector3.INF, _in_sight(h.m))
		if h.id == "barrowman":
			barrow.lift = move_toward(barrow.lift, 0.0, delta * 2.2)
			barrow.place(h.m, false)
		_tell_crowd(h)
		return
	h.t += delta
	if h.alert_t > 0.0:
		_alert(h, delta)
	elif h.talk != null:
		h.t -= delta
		if not h.id in shovels:
			h.talk.act(h.m, delta)
		else:
			if shovels[h.id].held <= 0.02:
				h.talk.act(h.m, delta)
			shovels[h.id].lean(h.m, delta, true)
			_talk_leaning(h)
		if h.talk.over:
			h.talk = null
			h.t = 0.0
	elif h.errand != null:
		_on_errand(h, delta)
	elif not h.path.is_empty():
		h.t = 0.0
		_follow(h, HURRY_MPS if h.state == "shoo" else WALK_MPS, delta)
	else:
		call("_" + h.id, h, h.m, delta)
	if h.id == "foreman":
		_carry_spare(h, delta)
	if h.errand != null and h.errand.deal != null:
		_carry_lead(h, delta)
	if h.id == "clerk":
		_carry_paper(h)
	if crew.calls != null:
		crew.calls.touch(h.m, h.alert_t <= 0.0 and h.talk == null and h.errand == null, delta)
	h.m.step(delta, _in_sight(h.m))
	_tell_crowd(h)


func _in_sight(m: Node3D) -> bool:
	return town == null or m.global_position.distance_to(town._player_pos) < SEEN


## The townspeople walk round a man of the yard who is in their street.
func _tell_crowd(h: Hand) -> void:
	if town == null or town._people == null:
		return
	if (h.errand != null or h.m.down != "" and not h.m.gone) and h.m.position.x < 18.0:
		town._people.set_keep_clear("yard_" + h.id, h.m.position, Ep2TownPeople.KEEP_BODY)
	elif town._people.keep_clear.has("yard_" + h.id):
		town._people.clear_keep_clear("yard_" + h.id)


## ...and round the horse one of them has out.
func _clear_horse() -> void:
	if town == null or town._people == null or town._stable_yard == null:
		return
	var w: Ep2WorkHorse = town._stable_yard.work
	if w != null and w.away():
		town._people.set_keep_clear("work_horse", w.body().global_position, 1.05)
	elif town._people.keep_clear.has("work_horse"):
		town._people.clear_keep_clear("work_horse")


## One man of the yard tells another his turn has come.
func _pass_on(from: String, topic: String, sign_: String, to: String) -> void:
	if crew.calls != null:
		var next: Node3D = by_id[to].m if by_id.has(to) else crew.by_id[to].folk
		crew.calls.pass_on(by_id[from].m, topic, sign_, func() -> Vector3: return next.global_position)


func _go(h: Hand, state: String) -> void:
	h.state = state
	h.t = 0.0


func _note(what: String) -> void:
	happened.append(what)


# ---------------------------------------------------------------- what happens next
func _think(delta: float) -> void:
	_chat_t -= delta
	_errand_t -= delta
	if _chat_t > 0.0:
		return
	_chat_t = rng.randf_range(28.0, 60.0)
	var d: Hand = by_id.digger
	var b: Hand = by_id.barrowman
	if d.m.down == "" and b.m.down == "" and d.talk == null and b.talk == null and d.state == "rest" and b.state == "park" and d.alert_t <= 0.0:
		_open_talk([d.m, b.m], "chat_dirt", _w(DIG_AT) + Vector3.UP * 0.5, rng.randf() < 0.3)
		d.talk = talks[-1]
		b.talk = talks[-1]


func _open_talk(men: Array, topic: String, about: Vector3, hot: bool) -> void:
	var s = TALK.new()
	s.voice = crew.voice
	s.open(rng, men, topic, about, hot)
	talks.append(s)
	_note(topic)


## The foreman's next round: weighed by what is going on in the yard, and never one of his last three.
func _pick() -> String:
	var w: Dictionary = {}
	for k in ROUNDS:
		if k in _recent or GOES[k] == by_id.porter.node:
			continue
		var v: float = ROUNDS[k]
		if GOES_TO.has(k) and _down(GOES_TO[k]):
			continue
		match k:
			"chase_digger": v *= 1.8 if by_id.digger.state == "rest" else 0.5
			"chase_stacker": v *= 2.0 if by_id.stacker.state == "rest" else 0.6
			"chase_breaker": v *= 1.5 if crew.by_id["breaker"].state == "wait" else 0.4
			"row_scale": v *= 1.3 if crew.by_id["weighmaster"].state == "wait" else 0.6
			"rich", "dude": v = v / (1.0 + 2.0 * float(trips.get(k, 0))) if _may_go(k) and k != _last_trip else 0.0
		w[k] = v
	var total: float = 0.0
	for k in w:
		total += w[k]
	var r: float = rng.randf() * total
	for k in w:
		r -= w[k]
		if r <= 0.0 and w[k] > 0.0:
			return k
	return "watch"


func _may_go(who: String) -> bool:
	if town == null or _errand_t > 0.0 or town._people == null or ERRAND.hushed(town):
		return false
	for h: Hand in hands:
		if h.errand != null:
			return false
	var e = ERRAND.new()
	e.open(town, who, rng)
	var man: Node3D = e.host()
	return man != null and man.visible and not bool(man.get("dead")) and not e.dealing()


func send(h: Hand, who: String) -> void:
	h.errand = ERRAND.new()
	h.errand.open(town, who, rng)
	if crew.voice != null and who != "dude":
		h.errand.lines = crew.voice.pick("errand_" + who, [h.m], rng)
	h.path = _route(h.node, "gate") + h.errand.street(Vector3(ERRAND.TOWN_END.x, 0.0, ERRAND.TOWN_END.y), h.errand.at(ERRAND.WHO[who].hold))
	var lent: Ep2WorkHorse = h.errand.horse()
	if lent != null and lent.at == "hitched":                          # the horse Dude lent goes back with him
		h.path = _route(h.node, "gate") + [Ep2WorkHorse.RAIL_STAND]
		_errand_phase(h.errand, "untie")
	h.node = ""
	_note("errand_" + who)


# ---------------------------------------------------------------- the foreman
const GOES := {"watch": "over", "racks": "racks", "chase_digger": "digger", "chase_stacker": "stacker", "chase_breaker": "breaker", "row_scale": "scale",
	"book": "mid", "bin": "bin", "rich": "post_right", "dude": "gate"}


const GOES_TO := {"chase_digger": "digger", "chase_stacker": "stacker", "chase_breaker": "breaker", "row_scale": "weighmaster", "book": "clerk"}


## Nobody is doing this job: its man is shot.
func _down(job: String) -> bool:
	return by_id[job].m.down != "" if by_id.has(job) else crew.by_id[job].folk.down != ""


func _foreman(h: Hand, m, delta: float) -> void:
	if GOES_TO.has(h.state) and _down(GOES_TO[h.state]):
		m.release()
		_go(h, "done")
	match h.state:
		"see_to":                                                     # over a man who is down, until something else needs him
			if m.turn_to(m.yaw_to(h.danger), delta) > 0.2:
				m.stride(0.0)
			else:
				m.play("Inspect")
				m.nod = 0.35
			if h.t > 30.0:
				m.nod = 0.0
				_next_round(h)
		"shoo":                                                       # Lil Blunt is in the way: he is seen off, then back to the rounds
			if not crew.way.boss(h, m, delta):
				m.release()
				h.path = [_w(NODES[h.node])]
				_go(h, "done")
		"watch", "racks", "bin":
			var see: Vector3 = {"watch": _w([Vector2(-4.0, 2.4), Vector2(2.6, 2.0), Vector2(8.6, 3.6)][h.n % 3]), "racks": _w(Vector2(-2.6 + 1.6 * (h.n % 3), -6.6)),
				"bin": _w(Vector2(4.6, -4.6))}[h.state]
			if m.turn_to(m.yaw_to(see), delta) > 0.2:
				m.stride(0.0)
			else:
				m.play("Inspect" if h.state != "watch" else "Observe")
				m.nod = 0.10 if h.state == "racks" else 0.0
			if h.state == "watch" and h.t > 1.0 and h.t < 3.4 and h.n == 1:              # he waves the barrow on
				m.reach("Right", m.global_transform * Vector3(-0.38 + 0.14 * sin(h.t * 7.0), 1.45, 0.38), 1.0, 0.15, Vector3.ZERO, m.global_basis.z)
			else:
				m.release()
			if h.t > 3.0 + h.n * 0.6:
				h.n += 1
				h.t = 0.0
				if h.n >= 3:
					m.nod = 0.0
					_next_round(h)
		"chase_digger", "chase_stacker":
			var who: Hand = by_id["digger" if h.state == "chase_digger" else "stacker"]
			if h.talk == null and who.state in ["rest", "dig", "pick", "trim"] and who.talk == null and (who.state == "rest" or shovels[who.id].t < 0.1):
				_open_talk([m, who.m], h.state, _w(TRAY_AT if who.id == "digger" else crew.HEAP_PICK) + Vector3.UP * 0.4, true)
				h.talk = talks[-1]
				who.talk = talks[-1]
				_go(h, "done")
			else:
				_wait_on(h, m, who.m.global_position, delta)
		"chase_breaker", "row_scale":
			var w = crew.by_id["breaker" if h.state == "chase_breaker" else "weighmaster"]
			if w.state == "wait" and w.talk == null and w.alert_t <= 0.0:
				_open_talk([m, w.folk], h.state, crew.poise.global_position if h.state == "row_scale" else crew._heap_pick(), true)
				h.talk = talks[-1]
				w.talk = talks[-1]
				_go(h, "row_settled" if h.state == "row_scale" else "done")
			else:
				_wait_on(h, m, w.folk.global_position, delta)
		"row_settled":                                                # the weighmaster proves his scale: the poise is off, and he levels it again
			crew._poise_x += 0.055
			_go(h, "done")
		"book":
			var c: Hand = by_id.clerk
			if c.state == "post" and c.errand == null and c.talk == null and c.t > 0.5 and on_plate.is_empty():
				_open_talk([m, c.m], "book", _w(Vector2(SITE.LECTERN2.x, SITE.LECTERN2.z)) + Vector3.UP * 1.1, rng.randf() < 0.45)
				h.talk = talks[-1]
				c.talk = talks[-1]
				_go(h, "done")
			else:
				_wait_on(h, m, c.m.global_position, delta)
		"rich":                                                       # the worn hammer off the post and onto his shoulder
			if m.turn_to(m.yaw_to(_spare_rest.origin), delta) < 0.05 and h.t > 0.8:
				_spare_held = minf(1.0, _spare_held + delta * 0.7)
				if _spare_held >= 1.0:
					if _may_go("rich"):
						send(h, "rich")
					else:
						_go(h, "put_back")
			else:
				m.play("Observe")
		"dude":
			if _may_go("dude"):
				send(h, "dude")
			else:
				_next_round(h)
		"put_back":
			m.play("Observe")
			if m.turn_to(m.yaw_to(_spare_rest.origin), delta) < 0.05:
				_spare_held = maxf(0.0, _spare_held - delta * 0.7)
				if _spare_held <= 0.0:
					m.release()
					_go(h, "done")
		_:
			m.play("Observe")
			if h.t > 1.2:
				_next_round(h)


func _wait_on(h: Hand, m, at: Vector3, delta: float) -> void:
	m.release()
	if m.turn_to(m.yaw_to(at), delta) > 0.2:
		m.stride(0.0)
	else:
		m.play("Observe")
	if h.t > 25.0:
		_next_round(h)


func _next_round(h: Hand) -> void:
	var what: String = _pick()
	_recent.append(what)
	if _recent.size() > 3:
		_recent.pop_front()
	h.n = 0
	_note("round_" + what)
	h.path = _route(h.node, GOES[what])
	h.node = GOES[what]
	_go(h, what)


## The spare hammer between the post, his hands and his shoulder.
func _carry_spare(h: Hand, _delta: float) -> void:
	if _spare_held <= 0.0:
		_spare.global_transform = _spare_rest
		return
	var up := Vector3(-0.05, 0.62, -0.78).normalized()
	var held: Transform3D = h.m.global_transform * crew._upright(Vector3(-0.19, 1.10, 0.27), up, Vector3.RIGHT)
	_spare.global_transform = _spare_rest.interpolate_with(held, smoothstep(0.25, 1.0, _spare_held))
	var shaft: Vector3 = _spare.global_basis.y
	var low: bool = h.talk == null
	h.m.reach("Right", _spare.global_position + shaft * 0.12, 1.0, 0.86, shaft if low else Vector3.ZERO)


# ---------------------------------------------------------------- the digger and the man on the pick
func _digger(h: Hand, m, delta: float) -> void:
	var s = shovels.digger
	match h.state:
		"dig":
			if s.t <= 0.0:
				if loaded >= want or not _barrow_parked():
					_go(h, "rest")
					return
				s.aim(m, _w(DIG_AT), _w(TRAY_AT), 0.0)
			var what: String = s.stroke(m, delta)
			if what == "full":
				crew._puff(crew._grit, _w(DIG_AT) + Vector3.UP * 0.3)
			elif what == "toss":
				loaded += 1
				barrow.full = float(loaded) / float(want)
				_fling(barrow.tray(), m)
			elif what == "done":
				s.pace = rng.randf_range(1.05, 1.32)
				if loaded >= want:
					_pass_on("digger", "dirt_full", "", "barrowman")
		"rest":
			s.lean(m, delta)
			_wipe(h, m)
			if h.t > 0.9 and _barrow_parked() and loaded < want:
				_go(h, "dig")
			elif h.t > rest_for and (not _barrow_parked() or _down("barrowman")):
				_trim(h, _w(DIG_AT), _w(Vector2(9.6, 1.6)))
		"trim":
			_trimming(h, m, delta, _w(Vector2(9.5, 1.9)) + Vector3.UP * 0.8)


## The man on the pick: he knocks the dirt off the rock at the foot of the heap until only the gold and its stone are left for the hammer.
func _stacker(h: Hand, m, delta: float) -> void:
	var p = shovels.stacker
	var rock = crew.rock
	var squared: bool = m.turn_to(p.yaw, delta) < 0.05
	match h.state:
		"pick":
			if p.t <= 0.0 and rock.crust.is_empty():
				if rock.clean():
					_pass_on("stacker", "clean", "come", "breaker")
				_go(h, "rest")
				return
			match p.stroke(m, delta, not rock.here() or not squared or crew.way != null and crew.way.too_near(crew._heap_pick(), 1.15)):
				"hit":
					var at: Vector3 = rock.chip(m.global_position)
					tipped = maxf(0.0, tipped - DIRT_A_BLOW)
					stacked += 1
					var chips: CPUParticles3D = crew._chips
					chips.color = Color(0.62, 0.48, 0.34)
					crew._puff(chips, at)
					if stacked % 2 == 0:
						crew._puff(crew._dust, at)
					crew._sound("strike", at)
				"done":
					p.pace = rng.randf_range(1.05, 1.35)
		"rest":
			p.lean(m, delta)
			_wipe(h, m)
			if not _beckoned and by_id.barrowman.state == "push" and barrow.s > _out.get_baked_length() * 0.72:
				_beckoned = true
				_pass_on("stacker", "dirt_tip", "", "barrowman")
			if h.t > 1.0 and rock.here() and not rock.crust.is_empty():
				_go(h, "pick")
			elif h.t > NEXT_ROCK and rock.clean() and _down("breaker"):        # nobody comes for it: he turns the next one out
				rock.roll_in(crew._heap_pick() + crew._w_dir(crew.ROLLS_FROM), true)
				h.t = 0.0


## Between loads: a few shovelfuls of what has rolled down the pile, thrown back up it.
func _trim(h: Hand, foot: Vector3, top: Vector3) -> void:
	h.n = rng.randi_range(2, 5)
	rest_for = rng.randf_range(1.6, 3.4)
	shovels[h.id].aim(h.m, foot, top, 0.15)
	_go(h, "trim")


func _trimming(h: Hand, m, delta: float, top: Vector3) -> void:
	match shovels[h.id].stroke(m, delta):
		"toss":
			_fling(top, m)
		"done":
			h.n -= 1
			if h.n <= 0:
				_go(h, "rest")


## A hand off the handle and across the brow, once in a long rest.
func _wipe(h: Hand, m) -> void:
	if h.t > 3.0 and h.t < 5.0:
		m.reach("Right", m.global_transform * Vector3(-0.06 + 0.05 * sin(h.t * 6.0), 1.62, 0.17), 1.0, 0.1, Vector3.ZERO, -m.global_basis.z)
		m.nod = 0.1
	else:
		m.nod = 0.0


## Talking with one hand on the shovel: the left keeps the handle, the right is free to make his point.
func _talk_leaning(h: Hand) -> void:
	var s = shovels[h.id]
	if s.held > 0.02:
		return
	h.m.reach("Right", h.m.hand("Right"), 0.0)
	if h.talk.men[h.talk.on] == h.m and not h.talk.over:
		h.m.reach("Right", h.m.global_transform * Vector3(-0.30, 1.16 + 0.06 * sin(h.talk.t * 7.0), 0.40), 1.0, 0.15, Vector3.ZERO, Vector3.UP)


func _fling(to: Vector3, m) -> void:
	var p: CPUParticles3D = crew._chips
	p.color = Color(0.80, 0.68, 0.52)
	crew._puff(p, to)
	if rng.randf() < 0.5:
		crew._sound("drop", m.global_position)


func _barrow_parked() -> bool:
	return not _down("barrowman") and by_id.barrowman.state == "park" and barrow.lift < 0.02


func _tipping() -> bool:
	return not _down("barrowman") and by_id.barrowman.state in ["tip", "back"]


# ---------------------------------------------------------------- the dirt barrow
func _barrowman(h: Hand, m, delta: float) -> void:
	match h.state:
		"park":
			m.release()
			m.turn_to(SITE.YAW - PI * 0.5, delta)
			m.play("Rest" if h.t > 1.0 and h.t < 12.0 else "Observe")
			barrow.place(m, false)
			if loaded >= want and h.t > 1.5 and by_id.digger.state == "rest" and (tipped < PILE_MAX or _down("stacker")) and not crew.loss.lies_ahead(m, 3.4, 0.8):
				_go(h, "grip")
		"grip":
			barrow.lift = barrow.lift_for(m) * smoothstep(0.9, 2.0, h.t)
			barrow.place(m, false)
			barrow.grip(m, smoothstep(0.25, 0.7, h.t))
			m.scrub("Stoop", 0.66 * smoothstep(0.0, 0.7, h.t) * (1.0 - smoothstep(1.3, 2.2, h.t)))
			if h.t > 2.3:
				barrow.s = 0.0
				_beckoned = false
				_pass_on("barrowman", "dirt_roll", "", "stacker")
				_go(h, "push")
		"push":
			barrow.grip(m)
			if barrow.s < 0.05 and crew.loss.lies_ahead(m, 3.4, 0.8):     # not over a man on the ground: down on its legs again
				_go(h, "lower")
				return
			if barrow.roll(m, _out, LOADED_MPS * (0.78 + 0.22 * sin(barrow.s * 5.0)), delta, "Strain", _way_shut(h)):
				_go(h, "tip")
		"tip":
			var k: float = smoothstep(0.1, 1.0, h.t) - smoothstep(1.9, 2.8, h.t)
			barrow.lift = barrow.lift_for(m) + 0.42 * k
			barrow.place(m, false)
			barrow.grip(m)
			m.scrub("Stoop", 0.16 * (1.0 - k))
			if loaded > 0 and h.t > 0.9:
				tipped = tipped + loaded if not _down("stacker") else minf(tipped + loaded, PILE_MAX)
				loaded = 0
				barrow.full = 0.0
				crew._puff(crew._grit, _w(TIP_AT) + Vector3.UP * 0.3)
				crew._sound("tip", _w(TIP_AT))
				_note("tipped")
			if h.t > 2.9:
				_go(h, "back")
		"back":
			barrow.grip(m)
			if crew._shuffle(m, _w(TURN_AT), m.rotation.y, -0.45, delta):
				barrow.s = 0.0
				_go(h, "round")
			barrow.place(m, true)
		"round":
			barrow.grip(m)
			m.stride(0.0)
			if not _way_shut(h) and m.turn_to(m.yaw_to(_back.sample_baked(BARROW.LEAD)), delta, 1.1) < 0.05:
				_go(h, "home")
			barrow.place(m, true)
		"home":
			barrow.grip(m)
			if barrow.roll(m, _back, EMPTY_MPS, delta, "Walk", _way_shut(h)):
				_go(h, "lower")
		"lower":
			barrow.grip(m, 1.0 if h.t < 1.2 else 0.0)
			m.turn_to(SITE.YAW - PI * 0.5, delta)
			m.scrub("Stoop", 0.66 * (smoothstep(0.2, 1.0, h.t) - smoothstep(1.2, 1.9, h.t)))
			barrow.place(m, true)
			barrow.lift = barrow.lift_for(m) * (1.0 - smoothstep(0.3, 1.1, h.t))
			if h.t > 1.9:
				if loaded == 0:
					want = rng.randi_range(6, 9)
				_go(h, "park")


## Somebody in front of the wheel, no further off than it still has to go.
func _way_shut(h: Hand) -> bool:
	var far: float = minf(3.3, 2.15 + maxf(0.0, _out.get_baked_length() - barrow.s)) if h.state == "push" else 3.3
	var fwd: Vector3 = h.m.global_basis.z.normalized()
	for b in _bodies(h):
		var d: Vector3 = (b as Vector3) - h.m.global_position
		var along: float = d.dot(fwd)
		if along > 0.4 and along < far and absf(d.dot(h.m.global_basis.x.normalized())) < 0.75:
			return true
	return false


# ---------------------------------------------------------------- the bars: a porter, a clerk, a scale and a book
func _slot(pile: int, i: int) -> Transform3D:
	var at: Vector3 = SITE.PALLETS[pile]
	var layer: int = i / 4
	var p := Vector3(-0.21 + 0.42 * (i % 2), SITE.PALLET_H + BAR.y * (layer + 0.5) + 0.002 * layer, 0.21 - 0.18 * ((i / 2) % 2))
	return SITE.xform() * Transform3D(Basis.IDENTITY, at + p)


func _pile_bars(pile: int) -> Array:
	return bars.filter(func(b: Dictionary) -> bool: return b.pile == pile)


func _porter(h: Hand, m, delta: float) -> void:
	var face_in: float = SITE.YAW + PI
	match h.state:
		"rest":                                                       # nothing to lift until the clerk is at his book
			m.release()
			var away: bool = h.node in ["racks", "bin"]
			if m.turn_to(face_in + (0.0 if h.t < 2.0 or away else PI), delta) > 0.1:
				m.stride(0.0)
			else:
				m.play("Inspect" if away else ("Rest" if h.t > 3.0 else "Observe"))
			if h.t > 6.0 and not _clerk_ready():                      # no clerk: he looks over the racks and the bin meanwhile
				var spots: Array = ["racks", "bin", "pile0", "pile1"].filter(func(s: String) -> bool: return s != h.node and s != by_id.foreman.node)
				_step_to(h, spots[rng.randi() % spots.size()], "rest")
				return
			if h.t > 1.2 and _clerk_ready() and page < BARS:
				_step_to(h, "pile%d" % source, "pick")
		"pick":
			if not _square(h, m, face_in, delta):
				return
			var top: Dictionary = _pile_bars(source).back() if _held.is_empty() else _held
			var k: float = crew._dip(h.t, 1.0, 0.3, 1.2)
			m.scrub("Stoop", k * 0.92)
			if h.t < 1.15:
				_grip_bar(m, top.node.global_transform, smoothstep(0.2, 0.8, k))
			else:
				if _held.is_empty():
					_held = top
					top.pile = -1
					top.light = not _last_light and rng.randf() < LIGHT_CHANCE
					_last_light = top.light
					_bar_from = top.node.global_position
				_hold_bar(m, k, _bar_from)
			if h.t > 2.55:
				_step_to(h, "scale2", "set")
		"set":
			_hold_bar(m, 0.0, Vector3.ZERO)
			if not _square(h, m, face_in, delta):
				return
			var plate: Transform3D = _plate()
			var k: float = crew._dip(h.t, 1.1, 0.3, 1.1)
			m.scrub("Stoop", k * 0.86)
			if h.t < 1.2:
				_hold_bar(m, k, plate.origin)
			else:
				if on_plate.is_empty():
					on_plate = _held
					_held = {}
					weighed = false
				_ease_bar(on_plate, plate)
				_grip_bar(m, plate, 1.0 - smoothstep(1.2, 1.5, h.t))
			if h.t > 2.6:
				m.release()
				_go(h, "await")
		"await":
			m.release()
			m.turn_to(face_in, delta)
			m.play("Observe")
			if weighed and h.t > 0.6:
				_go(h, "take")
		"take":
			var plate: Transform3D = _plate()
			var k: float = crew._dip(h.t, 1.1, 0.3, 1.1)
			m.scrub("Stoop", k * 0.86)
			if h.t < 1.25:
				_grip_bar(m, plate, smoothstep(0.2, 0.8, k))
			else:
				if _held.is_empty():
					_held = on_plate
					on_plate = {}
					_bar_from = plate.origin
				_hold_bar(m, k, _bar_from)
			if h.t > 2.55:
				_step_to(h, "pile%d" % (1 - source), "lay")
		"lay":
			_hold_bar(m, 0.0, Vector3.ZERO)
			if not _square(h, m, face_in, delta):
				return
			var goal: Transform3D = _slot(1 - source, _pile_bars(1 - source).size() - (1 if _held.is_empty() else 0))
			var k: float = crew._dip(h.t, 1.0, 0.3, 1.2)
			m.scrub("Stoop", k * 0.92)
			if h.t < 1.1:
				_hold_bar(m, k, goal.origin)
			elif not _held.is_empty():
				_held.slot = _pile_bars(1 - source).size()
				_held.pile = 1 - source
				_laid = _held
				_held = {}
				crew._sound("drop", goal.origin)
			else:
				_grip_bar(m, goal, 1.0 - smoothstep(1.1, 1.4, h.t))
			if _held.is_empty():
				_ease_bar(_laid, goal)
			if h.t > 2.55:
				m.release()
				if _pile_bars(source).is_empty():                      # every bar is over: the check count goes the other way
					source = 1 - source
				_go(h, "rest")


## He carries the bar at his belt along the way, so it is held on every step of `_follow` too.
func _step_to(h: Hand, spot: String, then: String) -> void:
	h.path = _route(h.node, spot)
	h.node = spot
	_go(h, then)


## Squared up to the job; its clock starts when he is.
func _square(h: Hand, m, yaw: float, delta: float) -> bool:
	if h.n == 0 and m.turn_to(yaw, delta) > 0.04:
		m.stride(0.0)
		h.t = 0.0
		return false
	h.n = 1 if h.t < 2.5 else 0
	return true


func _hold_bar(m, k: float, down: Vector3) -> void:
	if _held.is_empty():
		return
	var belt: Vector3 = m.global_transform * Vector3(0.0, 0.97, 0.30)
	var at: Vector3 = m.within_reach(belt.lerp(down, smoothstep(0.0, 1.0, k)) if k > 0.0 else belt, BAR.x * 0.5)
	var held := Transform3D(m.global_basis.orthonormalized() * Basis(Vector3.UP, PI), at)
	_ease_bar(_held, held)
	_grip_bar(m, _held.node.global_transform, 1.0)


## A bar is drawn the last stretch to where it is wanted, never snatched there.
func _ease_bar(bar: Dictionary, to: Transform3D) -> void:
	var n: Node3D = bar.node
	n.global_transform = Transform3D(Basis(n.global_basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), 0.35)),
		n.global_position.move_toward(to.origin, 0.09))


func _grip_bar(m, bar: Transform3D, w: float) -> void:
	for s in [1.0, -1.0]:
		var out: Vector3 = m.global_basis.x.normalized() * s
		m.reach("Left" if s > 0.0 else "Right", bar.origin + out * BAR.x * 0.46 - Vector3.UP * 0.02, w, 0.4, Vector3.ZERO, -out + Vector3.UP * 0.5)


func _plate() -> Transform3D:
	return SITE.xform() * Transform3D(Basis.IDENTITY, SITE.SCALE2 + PLATE + Vector3(0.0, BAR.y * 0.5, 0.0))


func _clerk_ready() -> bool:
	var c: Hand = by_id.clerk
	return c.m.down == "" and c.errand == null and c.state == "post" and c.path.is_empty() and c.talk == null


func _balance() -> float:
	return POISE_BARE + (0.0 if on_plate.is_empty() else POISE_BAR * (0.82 if on_plate.light else 1.0))


func _step_scale(delta: float) -> void:
	var goal: float = clampf((_balance() - _poise_x) * 1.5, -0.15, 0.15)
	_tilt_v += ((goal - tilt) * 46.0 - _tilt_v * 3.4) * delta
	tilt = clampf(tilt + _tilt_v * delta, -0.17, 0.17)
	_beam.rotation.z = tilt
	_poise.position.x = _poise_x


func _clerk(h: Hand, m, delta: float) -> void:
	var book: Vector3 = _w(Vector2(SITE.LECTERN2.x, SITE.LECTERN2.z))
	var stand := Transform3D(Basis(Vector3.UP, SITE.YAW + SITE.LECTERN_YAW), book)
	match h.state:
		"post":
			m.release()
			m.play("Observe")
			m.turn_to(SITE.YAW, delta)
			if not on_plate.is_empty() and not weighed and by_id.porter.state == "await" and not _down("porter"):
				_go(h, "weigh")
			elif page >= BARS and h.t > 2.0:
				_go(h, "sign")
		"weigh", "again":                                             # the poise out along the beam until it floats
			m.turn_to(SITE.YAW, delta)
			m.play("Observe")
			m.reach("Right", _poise.global_position + Vector3.UP * 0.05, 1.0, 0.62, Vector3.ZERO, Vector3.DOWN)
			m.reach("Left", _beam.global_transform * Vector3(0.54, 0.0, 0.0), 1.0, 0.7, Vector3.ZERO, Vector3.DOWN)
			var goal: float = POISE_BARE if h.state == "again" and h.t < 2.6 else _balance()      # weighed again: back to nothing first
			if h.t > 0.9:
				_poise_x = move_toward(_poise_x, goal, delta * 0.15 * (0.55 + 0.45 * sin(h.t * 5.0)))
			if h.t > 3.0 and absf(_poise_x - _balance()) < 0.001 and absf(tilt) < 0.012 and absf(_tilt_v) < 0.05:
				if on_plate.light and h.state == "weigh" and not _down("porter"):
					_open_talk([m, by_id.porter.m], "light_bar", on_plate.node.global_position, true)
					h.talk = talks[-1]
					by_id.porter.talk = talks[-1]
					_go(h, "again")
				else:
					_go(h, "write")
		"write", "sign":
			if h.n == 0 and m.turn_to(m.yaw_to(book), delta) > 0.05:
				m.release()
				m.stride(0.0)
				h.t = 0.0
				return
			h.n = 1
			m.play("Observe")
			m.nod = 0.16
			var pen: float = (h.t - 0.6) * 5.5
			m.reach("Right", stand * Vector3(0.10 - 0.05 * absf(sin(pen * 0.35)) + 0.012 * sin(pen * 3.0), 1.10 + 0.006 * sin(pen * 4.0), 0.06), 1.0, 0.66, Vector3.ZERO, Vector3.DOWN)
			m.reach("Left", stand * Vector3(-0.14, 1.03, 0.17), 1.0, 0.08, Vector3.ZERO, Vector3.DOWN)
			if h.t > (3.4 if h.state == "write" else 5.0):
				h.n = 0
				m.nod = 0.0
				m.release()
				if h.state == "write":
					weighed = true
					page += 1
					_pass_on("clerk", "bar", "go", "porter")
					_go(h, "post")
				else:
					_go(h, "sheet")
		"sheet":                                                      # a full sheet wants the Minister's stamp; if he is taken, the clerk starts the next
			m.release()
			m.play("Observe")
			if _may_go("minister"):
				_paper.show()
				send(h, "minister")
			elif h.t > 25.0 or town == null:
				page = 0
				sheets += 1
				_go(h, "post")


func _carry_paper(h: Hand) -> void:
	if not _paper.visible:
		return
	var show: bool = h.errand != null and h.errand.phase == "talk"
	var at := Vector3(-0.16, 1.20, 0.40) if show else Vector3(-0.20, 1.02, 0.30)
	var tilt_up: float = 0.5 if show else 0.9
	_paper.global_transform = h.m.global_transform * Transform3D(Basis(Vector3.RIGHT, tilt_up), at)
	h.m.reach("Right", _paper.global_transform * Vector3(-0.05, -0.01, -0.08), 1.0, 0.7, Vector3.ZERO, Vector3.UP)


# ---------------------------------------------------------------- a trip into town
func _on_errand(h: Hand, delta: float) -> void:
	var e = h.errand
	var m = h.m
	e.t += delta
	var quiet: float = e.clear_for(delta) if town != null else 99.0
	if not h.path.is_empty():
		if e.phase == "enter" and quiet <= 0.0:                        # Lil Blunt got there first: out of the way, whichever side of the door he is
			_give_way(h)
		if e.phase in ["out", "back"] and ERRAND.hushed(town):
			if _in_street(m.position):
				_clear_street(h)
			elif _in_street(h.path[0]):                                # not out into it now
				_stand(m, h.path[0], delta)
				return
		if e.phase == "enter" and e.to == "dude":
			town._stable_yard.caller = m.global_position              # Dude sees him coming and stays off his horse
			if h.path.size() == 1 and _flat_gap(h.path[0], town._player_pos) < 0.7 and _flat_gap(h.path[0], m.global_position) < 1.7:
				h.path = []                                             # Lil Blunt is on his spot: he speaks from here
				return
		if e.leading(m):
			if e.horse().lagging(m.position):
				_stand(m, e.horse().body().global_position, delta)
			else:
				_follow(h, LEADING_MPS, delta)
			return
		_follow(h, TOWN_MPS if m.position.x < 20.0 else WALK_MPS, delta)
		return
	match e.phase:
		"untie", "tie":                                                # at the rail, the rope off it or round it
			_stand(m, Ep2WorkHorse.KNOT, delta)
			m.reach("Right", Ep2WorkHorse.KNOT, 1.0, 0.8)
			if e.phase == "tie" and e.leading(m):
				e.horse().hitch()
			if e.t > KNOT_SECONDS:
				if e.phase == "untie":
					e.horse().unhitch(m)
					h.path = e.street(m.global_position, e.at(ERRAND.WHO.dude.hold))
					_errand_phase(e, "out")
				else:
					h.path = _home_from_gate(h)
					_errand_phase(e, "back")
		"out":
			_errand_phase(e, "hold")
		"shelter":
			_stand(m, Vector3(0.0, 0.0, 1425.0), delta)
			if quiet > ERRAND.CLEAR_FOR:
				if e.resume == "out":
					h.path = e.street(m.global_position, e.at(ERRAND.WHO[e.to].hold))
				else:
					_head_home(h)
				_errand_phase(e, e.resume)
		"hold":
			if e.riding():
				e.t = 0.0
			_stand(m, e.host().global_position if e.to == "dude" and e.host() != null else e.at(ERRAND.WHO[e.to].counter), delta)
			if quiet > ERRAND.CLEAR_FOR and e.in_place():
				h.path = e.way_in()
				_errand_phase(e, "enter")
			elif e.t > ERRAND.PATIENCE and not e.dealing():
				_go_home(h)
		"enter":
			_errand_phase(e, "talk")
		"talk":
			if quiet <= 0.0:
				e.host_free()
				_give_way(h)
			elif not e.in_place():
				_stand(m, e.at(ERRAND.WHO[e.to].counter), delta)
				if e.t > ERRAND.PATIENCE:
					_leave(h)
			else:
				e.met = true
				e.t = 0.0
				e.said += delta
				e.take_turns(m, crew.voice, delta)
				e.host_hears(m, delta, e.mine)
				_say_piece(h, e, delta)
				if e.finished():
					e.host_free()
					_leave(h)
		"aside":
			_stand(m, town._player_pos if m.global_position.distance_to(town._player_pos) < 5.0 else e.host().global_position, delta)
			if quiet > ERRAND.CLEAR_FOR:
				h.path = [e.at(ERRAND.WHO[e.to].stand)]
				_errand_phase(e, "talk")
		"leave":
			_head_home(h)
			_errand_phase(e, "back")
		"back":
			if e.leading(m):
				_errand_phase(e, "tie")
			else:
				_home_again(h)


func _head_home(h: Hand) -> void:
	h.path = h.errand.street(h.m.global_position, Vector3(ERRAND.TOWN_END.x, 0.0, ERRAND.TOWN_END.y))
	if h.errand.leading(h.m):
		h.path.append(Ep2WorkHorse.RAIL_STAND)
	else:
		h.path.append_array(_home_from_gate(h))


func _home_from_gate(h: Hand) -> Array:
	return [_w(NODES.gate)] + _route("gate", "post" if h.id == "clerk" else "post_right")


## The rope in his right hand, and the horse on the end of it.
func _carry_lead(h: Hand, delta: float) -> void:
	var e = h.errand
	if e.deal.hand_at != Vector3.INF:
		h.m.reach("Right", e.deal.hand_at, 1.0, 0.8)
	elif e.leading(h.m):
		h.m.reach("Right", h.m.global_transform * Vector3(-0.27, 1.02, 0.18), 1.0, 0.9, h.m.global_basis.z)
	if e.leading(h.m):
		e.horse().trail(delta, h.m.position)


func _errand_phase(e, p: String) -> void:
	e.phase = p
	e.t = 0.0


## Outside he steps back to where he waited; past the door he stands to the side of the room.
func _give_way(h: Hand) -> void:
	var e = h.errand
	e.gave_way += 1
	e.break_off()
	if e.to == "dude":
		e.host_free()
	if crew.voice != null:
		crew.voice.hush(h.m)
	_note("gave_way_" + e.to)
	var door: float = 0.3
	var inside: bool = e.to == "dude" and h.m.position.x < -4.4
	if e.to != "dude":
		inside = (Ep2GoldTown.building_xform(Ep2GoldTown.entry(ERRAND.WHO[e.to].piece)).affine_inverse() * h.m.global_position).z < door
	h.path = [e.at(ERRAND.WHO[e.to].aside if inside else ERRAND.WHO[e.to].hold)]
	_errand_phase(e, "aside" if inside else "hold")


func _leave(h: Hand) -> void:
	h.m.release()
	if h.errand.deal != null:
		h.errand.deal.close(h.m)
	h.path = h.errand.way_out()
	_errand_phase(h.errand, "leave")


func _go_home(h: Hand) -> void:
	if h.errand.deal != null:
		h.errand.deal.close(h.m)
	h.path = []
	_errand_phase(h.errand, "leave")


func _home_again(h: Hand) -> void:
	var e = h.errand
	_last_trip = e.to
	if e.met:
		trips[e.to] = int(trips.get(e.to, 0)) + 1
	h.errand = null
	_errand_t = rng.randf_range(45.0, 100.0)
	_note("back_" + e.to)
	if h.id == "clerk":
		_paper.hide()
		h.node = "post"
		page = 0
		sheets += 1
		_go(h, "post")
	else:
		h.node = "post_right"
		_go(h, "put_back" if _spare_held > 0.0 else "done")


func _stand(m, see: Vector3, delta: float) -> void:
	m.speed = 0.0
	m.release()
	if m.turn_to(m.yaw_to(see), delta) > 0.2:
		m.stride(0.0)
	else:
		m.play("Rest")


## He makes his case, and listens to the answer.
func _say_piece(h: Hand, e, delta: float) -> void:
	var m = h.m
	m.speed = 0.0
	if m.turn_to(m.yaw_to(e.host().global_position), delta) > 0.2:
		m.stride(0.0)
		return
	var mine: bool = e.mine
	m.play("Talk" if mine else "Observe")
	m.nod = 0.0 if mine else 0.10 * maxf(0.0, sin(e.said * 4.0))
	if mine:
		m.reach("Left", m.global_transform * Vector3(0.30, 1.14 + 0.05 * sin(e.said * 5.0), 0.38), 1.0, 0.12, Vector3.ZERO, Vector3.UP)
	else:
		m.reach("Left", m.hand("Left"), 0.0)


func _in_street(p: Vector3) -> bool:
	return absf(p.x) < 6.0 and p.z > 1403.0 and p.z < 1448.0


## A gunfight is coming: off the street by the nearer end, and he waits there until it is over.
func _clear_street(h: Hand) -> void:
	var e = h.errand
	var here := Vector2(h.m.position.x, h.m.position.z)
	var end: Vector2 = town._people.navigation.closest(Vector2(3.2, 1450.0) if here.y > 1426.0 else Vector2(-3.2, 1401.0))
	e.resume = e.phase
	h.path = e._walk(here, end).map(func(p: Vector2) -> Vector3: return Vector3(p.x, 0.0, p.y))
	_errand_phase(e, "shelter")
	_note("shelter")


# ---------------------------------------------------------------- walking
## Straight on along the path, through the corners without breaking step; he stops for whoever is in front of him and then goes round.
func _follow(h: Hand, mps: float, delta: float) -> void:
	var m = h.m
	var goal: Vector3 = h.path[0]
	var d := Vector2(goal.x - m.position.x, goal.z - m.position.z)
	if h.path.size() > 1 and d.length() < (0.15 if h.fuss > 0.5 else 0.42):
		h.path.pop_front()
		h.round_him = false
		return
	if h.id == "porter":
		_hold_bar(m, 0.0, Vector3.ZERO)
	elif h.errand == null or h.errand.phase != "talk":
		m.look = 0.0
		m.nod = 0.0
	if _held.is_empty() or h.id != "porter":
		m.release()
	var ahead: Vector3 = _ahead_of(h, d)
	if ahead != Vector3.INF:
		m.speed = move_toward(m.speed, 0.0, delta * 3.0)
		m.play("Observe")
		h.stuck += delta
		h.waited += delta
		if h.waited > THINKS_AGAIN:
			h.waited = 0.0
			_other_way(h)
		elif h.stuck > 1.3:
			h.stuck = 0.0
			_step_round(h, ahead)
		return
	h.stuck = maxf(0.0, h.stuck - delta)
	h.waited = maxf(0.0, h.waited - delta * 0.5)
	h.fuss = maxf(0.0, h.fuss - delta * 0.1)
	h.slim = maxf(0.0, h.slim - delta)
	if m.walk_to(goal, mps, delta):
		h.path.pop_front()
		h.round_him = false


## The nearest body in his next metre, INF when his way is clear.
func _ahead_of(h: Hand, d: Vector2) -> Vector3:
	var reach: float = minf(0.75 if h.round_him else 1.15, d.length() + (0.0 if h.path.size() == 1 else 0.5))
	var fwd := Vector3(d.x, 0.0, d.y).normalized()
	var best := Vector3.INF
	var wide: float = 0.46 if h.round_him or h.slim > 0.0 else 0.58
	for b in _bodies(h):
		var o: Vector3 = ((b as Vector3) - h.m.global_position) * Vector3(1, 0, 1)
		var along: float = o.dot(fwd)
		if along > 0.02 and along < reach and (o - fwd * along).length() < wide:
			reach = along
			best = b
	return best


## Round him on the right, else the left, else back out of the gap to let him by. When two of the yard's men meet, one makes room and the
## other gives him time to.
func _step_round(h: Hand, who: Vector3) -> void:
	var other: Hand = null
	for o: Hand in hands:
		if o != h and o.m.global_position.distance_to(who) < 0.05 and not o.path.is_empty():
			other = o
	if other != null and h.waited < 6.0 and _goes_first(h, other):
		return
	if h.round_him:
		h.path.pop_front()
		h.round_him = false
	var here: Vector3 = h.m.global_position
	_forget_detour(h, here)
	var fwd: Vector3 = ((who - here) * Vector3(1, 0, 1)).normalized()
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var solid: Array = _solid_near(here, h)
	for by: Vector3 in [who + right - fwd * 0.25, who - right - fwd * 0.25]:
		if _open_way(here, by, solid) and _open_way(by, by + (h.path[0] - by).limit_length(3.0), solid):
			_go_round(h, [by])
			return
	for by: Vector3 in [here + right * 0.9 - fwd * 0.5, here - right * 0.9 - fwd * 0.5, here + right - fwd * 1.4, here - right - fwd * 1.4, here - fwd * 1.8]:
		if _open_way(here, by, solid):
			_go_round(h, [by, here])
			return


func _go_round(h: Hand, by: Array) -> void:
	h.fuss += 1.0
	if h.fuss >= 3.0:
		h.fuss = 0.0
		h.slim = 4.0
		return
	var steps: Array = by.map(func(p: Vector3) -> Vector3: return Vector3(p.x, 0.0, p.z))
	h.path = steps + h.path
	h.detour = h.detour.filter(func(p: Vector3) -> bool: return p in h.path) + steps
	h.round_him = true


## The steps of an earlier way round are dropped once he can walk straight on from `here`: somebody may be standing on them by now.
func _forget_detour(h: Hand, here: Vector3) -> void:
	var real: int = 0
	while real < h.path.size() and h.path[real] in h.detour:
		real += 1
	if real == 0 or real >= h.path.size():
		return
	var next: Vector3 = h.path[real]
	if _open_way(here, Vector3(next.x, here.y, next.z), [_solid_near(here, h)[0], []]):
		h.path = h.path.slice(real)
		h.detour.clear()


## A man on an errand before one who is not, a man with his arms full before one with them free.
func _goes_first(a: Hand, b: Hand) -> bool:
	var rank := func(h: Hand) -> int: return (100 if h.errand != null else 0) + (50 if h.id == "porter" and not _held.is_empty() else 0) + hands.find(h)
	return rank.call(a) > rank.call(b)


## [walls, props] within a few steps of `at`.
func _solid_near(at: Vector3, h: Hand) -> Array:
	if town == null:
		return [[], []]
	var q := Vector2(at.x, at.z)
	return [town._town_col["walls"].filter(func(w: Array) -> bool: return Geometry2D.get_closest_point_to_segment(q, w[0], w[1]).distance_to(q) < 5.0),
		town._town_col["props"].filter(func(c: Array) -> bool: return not c.is_empty() and c != h.m.circle and q.distance_to(c[0]) < 5.0)]


## The straight line a -> b is free. A man who already stands inside something's ring may walk out of it, never deeper in.
func _open_way(a: Vector3, b: Vector3, solid: Array) -> bool:
	var n: int = maxi(1, ceili(a.distance_to(b) / 0.25))
	var inside: float = _inside(a, solid)
	for i in range(1, n + 1):
		var now: float = _inside(a.lerp(b, float(i) / n), solid)
		if now > maxf(0.02, inside):
			return false
		inside = now
	return true


func _inside(p: Vector3, solid: Array) -> float:
	var q := Vector2(p.x, p.z)
	return Ep2GoldTown.collide(q, 0.28, solid[0], solid[1]).distance_to(q)


## Everyone a man of the yard must not walk into.
func _bodies(h: Hand) -> Array:
	var out: Array = []
	for o: Hand in hands:
		if o != h:
			out.append_array(o.m.body_points())
	if h.id != "barrowman":
		out.append(barrow.tray())
	for w in crew.workers:
		out.append_array(w.folk.body_points())
	if crew.barrow != null:
		out.append(crew.barrow.global_position - crew.barrow.global_basis.z * 0.45)
	if town != null:
		out.append(town._player_pos)
		if h.errand != null and h.m.position.x < 22.0:
			out.append_array(town._town_bodies(null, false))
			if h.errand.deal != null:
				var w: Ep2WorkHorse = h.errand.horse()
				if w != null and w.at != "home" and not w.led_by(h.m):      # the horse Dude has in hand
					for x in [-0.8, 0.0, 0.8]:
						out.append(w.body().to_global(Vector3(x, 0.0, 0.05)))
	return out


## Bodies out in the town, for the town's own people to mind.
func out_and_about() -> Array:
	var out: Array = []
	for h: Hand in hands:
		if (h.errand != null or h.m.down != "") and h.m.position.x < 18.0:
			out.append_array(h.m.body_points())
	return out


## He has got nowhere: back to a spot he can walk straight to, and on from there by ways nobody stands in. With nothing to do where he was
## going, he stays at that spot when there is no such way.
func _other_way(h: Hand) -> void:
	if h.errand != null or h.node == "":
		return
	var here: Vector3 = h.m.global_position
	var bodies: Array = _bodies(h)
	var solid: Array = _solid_near(here, h)
	var shut: Array = NODES.keys().filter(func(n: String) -> bool: return bodies.any(func(b: Vector3) -> bool: return _flat_gap(b, _w(NODES[n])) < 0.55))
	var from: String = _nearest_node(here, solid, shut)
	if from == "":
		return
	var on: Array = _route(from, h.node, shut)
	if on.is_empty() and from != h.node:
		if h.id != "porter" or h.state != "rest":
			return
		h.node = from
	h.path = [_w(NODES[from])] + on
	h.detour.clear()
	h.round_him = false


## The closest spot he can walk straight to, "" when there is none.
func _nearest_node(here: Vector3, solid: Array, shut: Array = []) -> String:
	var best: String = ""
	for n: String in NODES:
		var at: Vector3 = _w(NODES[n])
		if n in shut or _flat_gap(here, at) > 5.0 or best != "" and _flat_gap(here, at) >= _flat_gap(here, _w(NODES[best])):
			continue
		if _open_way(here, Vector3(at.x, here.y, at.z), solid):
			best = n
	return best


## He drops whatever walk he is on and goes to `spot` from where he stands.
func call_over(h: Hand, spot: String) -> void:
	var here: Vector3 = h.m.global_position
	var from: String = h.node
	if not h.path.is_empty():
		from = _nearest_node(here, _solid_near(here, h))
		if from == "":
			h.path = h.path + _route(h.node, spot)
			h.node = spot
			return
		h.path = [_w(NODES[from])]
	h.detour.clear()
	h.round_him = false
	h.path = h.path + _route(from, spot)
	h.node = spot


static func _flat_gap(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## World points along the yard's own ways, `from` left out, through none of the spots in `shut`; empty when there is no way.
func _route(from: String, to: String, shut: Array = []) -> Array:
	if from == to:
		return []
	var cost: Dictionary = {from: 0.0}
	var prev: Dictionary = {}
	var open: Array = [from]
	while not open.is_empty():
		open.sort_custom(func(a: String, b: String) -> bool: return cost[a] < cost[b])
		var c: String = open.pop_front()
		if c == to:
			break
		for n in _links[c]:
			if n in shut:
				continue
			var v: float = cost[c] + (NODES[c] as Vector2).distance_to(NODES[n])
			if v < float(cost.get(n, INF)):
				cost[n] = v
				prev[n] = c
				open.append(n)
	if not prev.has(to):
		return []
	var out: Array = []
	var at: String = to
	while at != from:
		out.push_front(_w(NODES[at]))
		at = prev[at]
	return out


# ---------------------------------------------------------------- a shot
func notify_danger(where: Vector3, radius: float = 40.0) -> void:
	for h: Hand in hands:
		if h.m.down == "" and h.alert_t <= 0.0 and h.m.global_position.distance_to(where) < radius and crew.shots.stops(h.m, where):
			h.alert_t = crew.SHOTS.ALARM
			h.m.start(crew.SHOTS.ALARM)
			h.danger = where
			if h.talk != null:
				h.talk.close()
				h.talk = null


## Whoever has something in his hands keeps it and looks round; the others turn to the noise.
func _alert(h: Hand, delta: float) -> void:
	var m = h.m
	h.t -= delta
	if crew.fright.has(m):
		if h.id == "barrowman":
			barrow.lift = move_toward(barrow.lift, 0.0, delta * 2.2)
			barrow.place(m, false)
		crew.fright.step(h, m, h.id in shovels or h.id == "porter" and not _held.is_empty(), delta)
		if h.id in shovels:
			shovels[h.id].keep(m)
		elif h.id == "porter":
			_hold_bar(m, 0.0, Vector3.ZERO)
		return
	h.alert_t -= delta
	m.speed = 0.0
	var off: float = wrapf(m.yaw_to(h.danger) - m.rotation.y, -PI, PI)
	var busy: bool = h.id in shovels or h.id == "barrowman" or not _held.is_empty() and h.id == "porter"
	if not busy:
		if m.turn_to(m.yaw_to(h.danger), delta, 3.4) > 0.1:
			m.stride(0.0)
		else:
			m.play("Alert")
		off = 0.0
	m.look = move_toward(m.look, clampf(off, -1.1, 1.1) if h.alert_t > 0.6 else 0.0, delta * 4.0)
	if h.id in shovels:
		if h.id == "stacker":
			shovels.stacker.lean(m, delta)
		else:
			shovels[h.id].keep(m)
		m.look = clampf(off, -1.0, 1.0) * smoothstep(0.0, 0.4, h.alert_t)
	elif h.id == "barrowman":
		m.play("Observe")
		if h.state != "park":
			barrow.grip(m)
	elif h.id == "porter":
		_hold_bar(m, 0.0, Vector3.ZERO)


# ---------------------------------------------------------------- pieces
func _show_tip(delta: float) -> void:
	_tip_shown = move_toward(_tip_shown, clampf(tipped / PILE_MAX, 0.0, 1.0), delta * 0.5)
	_tip.visible = _tip_shown > 0.02
	var r: float = 0.35 + 0.75 * sqrt(_tip_shown)
	_tip.global_transform = SITE.xform() * Transform3D(Basis.from_scale(Vector3(r, 0.25 + 1.35 * _tip_shown, r)), Vector3(TIP_AT.x, -0.04, TIP_AT.y))


## The top of a yard pile straight under `at` (0 when there is no pile there).
func _height_at(piece: String, at: Vector3) -> float:
	var root: Node = town if town != null else get_parent()
	var n: Node = root.find_child(piece, true, false) if root != null else null
	if n == null and is_inside_tree():
		n = get_tree().root.find_child(piece, true, false)
	if n == null:
		return 0.15
	var top: float = 0.0
	for mi in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var inv: Transform3D = mi.global_transform.affine_inverse()
		var from: Vector3 = inv * (at + Vector3.UP * 4.0)
		var f: PackedVector3Array = mi.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var v: Variant = Geometry3D.ray_intersects_triangle(from, inv.basis * Vector3.DOWN, f[i], f[i + 1], f[i + 2])
			if v != null:
				top = maxf(top, (mi.global_transform * (v as Vector3)).y)
	return top if top > 0.0 else 0.15


func _tint(m: Node3D, c: Color) -> void:
	if c == Color.WHITE:
		return
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_surface_override_material(i) as StandardMaterial3D
			if mat != null:
				mat.albedo_color = mat.albedo_color * c


## A poured bar: wider at the foot than at the top.
static func _bar_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lo := Vector3(BAR.x * 0.5, -BAR.y * 0.5, BAR.z * 0.5)
	var hi := Vector3(BAR.x * 0.44, BAR.y * 0.5, BAR.z * 0.36)
	var p: Array = []
	for c in [lo, hi]:
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			p.append(Vector3(c.x * q.x, c.y, c.z * q.y))
	for f in [[4, 5, 6, 7], [3, 2, 1, 0], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		var nrm: Vector3 = ((p[f[2]] as Vector3) - p[f[0]]).cross((p[f[1]] as Vector3) - p[f[0]]).normalized()
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nrm)
			st.add_vertex(p[f[i]])
	return st.commit()


static func _w(p: Vector2) -> Vector3:
	return SITE.xform() * Vector3(p.x, 0.0, p.y)
