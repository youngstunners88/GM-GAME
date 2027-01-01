extends RefCounted
## One man's trip from the depot to somebody in town and back: Minister Mike Dean, Rich, or Dude at the stables. He goes in when the way is
## clear, says his piece and goes home. Whenever Lil Blunt has business with that person he waits outside, or, already in the room, breaks
## off, steps aside and picks up again afterwards.

const DEAL := preload("res://src/episode2/extras/stockpile/yard_deal.gd")
const WHO := {
	"minister": {"piece": "Bldg_Certificates", "hold": Vector3(-1.9, 0.0, 4.7), "in": [Vector3(0.0, 0.0, 4.3), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.0, -1.1)],
		"stand": Vector3(1.3, 0.0, -3.55), "aside": Vector3(2.9, 0.0, -1.6), "counter": Vector3(0.6, 0.0, -3.4), "talk": [16.0, 26.0]},
	"rich": {"piece": "Bldg_Armory", "hold": Vector3(-1.9, 0.0, 5.4), "in": [Vector3(0.0, 0.0, 4.6), Vector3(0.0, 0.0, 1.6), Vector3(0.0, 0.0, -1.0)],
		"stand": Vector3(-0.8, 0.0, -4.05), "aside": Vector3(-2.75, 0.0, -4.0), "counter": Vector3(0.2, 0.0, -3.4), "talk": [14.0, 24.0]},
	"dude": {"piece": "", "hold": Vector3(-2.4, 0.0, 1225.6), "in": [Vector3(-3.0, 0.0, 1222.6), Vector3(-6.0, 0.0, 1222.2)],
		"stand": Vector3(-11.3, 0.0, 1222.6), "aside": Vector3(-5.6, 0.0, 1222.6), "counter": Vector3(-11.6, 0.0, 1222.0), "talk": [16.0, 24.0]},
}
const ROAD := [Vector2(1.6, 1400.0), Vector2(2.2, 1385.0), Vector2(3.3, 1345.0), Vector2(8.2, 1285.0), Vector2(8.4, 1240.0), Vector2(1.5, 1226.0)]
const TOWN_END := Vector2(5.0, 1457.6)       # where the depot's lane meets the street
const ANSWERS := ["explain", "refuse", "weigh", "tally", "lean_in", "steeple"]      # Mike Dean's own gestures
const PATIENCE := 70.0                      # s he waits for a man who is busy with something else
const CLEAR_FOR := 1.4                      # s Lil Blunt's business must be over before he starts again
const NEAR := 2.3                           # Lil Blunt this close to the counter spot is being served
const HUSHED := ["BAR", "SQUARE_UP", "DRAW", "WON", "LOOT", "JOB", "BULL_BACK", "BODY"]
const RICH_BUSY := ["TIP", "ARMORY", "BULL_BACK"]

var town: Node = null
var to: String = ""
var phase: String = "out"                 # out | hold | enter | talk | aside | leave | back | shelter
var resume: String = "out"               # the phase he takes up again after sheltering from a gunfight
var t: float = 0.0
var said: float = 0.0                     # s of his piece spoken
var need: float = 20.0
var gave_way: int = 0                     # times he made room for Lil Blunt
var met: bool = false
var lines: Array = []                     # what he has come to say (yard_voice ids)
var line: int = 0                         # how many of them are said
var mine: bool = false                    # he has the floor, not the man he came to see
var _turn: float = 0.0                    # s left of this turn
var _clear: float = 0.0
var _greeted: bool = false
var _host_t: float = 0.0
var _answered: String = ""
var _rng: RandomNumberGenerator = null
var deal: RefCounted = null               # what he and Dude have to settle


func open(p_town: Node, who: String, rng: RandomNumberGenerator) -> void:
	town = p_town
	to = who
	_rng = rng
	if who == "dude":
		deal = DEAL.new()
		deal.town = p_town
	need = rng.randf_range(WHO[who].talk[0], WHO[who].talk[1])


func at(p: Vector3) -> Vector3:
	return p if WHO[to].piece == "" else Ep2GoldTown.local_to_world(WHO[to].piece, p)


func host() -> Node3D:
	match to:
		"minister": return town.get("_minister")
		"rich": return town.get("_rich")
	var yard: Node = town.get("_stable_yard")
	return yard.actors[0] if yard != null and not yard.actors.is_empty() else null


static func beat(p_town: Node) -> String:
	return str(p_town.Beat.find_key(p_town._beat))


static func hushed(p_town: Node) -> bool:
	return beat(p_town) in HUSHED or (p_town._law != null and p_town._law.suspends_story())


## Lil Blunt is being served, spoken to or fought over by the man this errand is for.
func dealing() -> bool:
	var pp: Vector3 = town._player_pos
	var spot: Vector3 = at(WHO[to].counter)
	if town._show_active and pp.distance_to(spot) < 12.0:
		return true
	if hushed(town):
		return true
	match to:
		"minister":
			return pp.distance_to(spot) < NEAR or (beat(town) in ["STREET", "MINISTER2"] and pp.distance_to(at(Vector3(0.0, 0.0, 1.2))) < 3.4)
		"rich":
			return pp.distance_to(spot) < NEAR or town._shop_open or (beat(town) in RICH_BUSY and pp.distance_to(spot) < 16.0) \
				or (town._intro != null and town._intro.is_busy())
	var yard: Node = town._stable_yard
	return yard == null or yard.conversation_active() or (town._patch_shop != null and town._patch_shop.visible)


## Dude is out on his horse: whoever called waits for him, however long the ride.
func riding() -> bool:
	return to == "dude" and town._stable_yard != null and town._stable_yard._ride_state != ""


## The man himself is where he can be spoken to.
func in_place() -> bool:
	var h: Node3D = host()
	if h == null or not h.visible or bool(h.get("dead")):
		return false
	match to:
		"minister": return town._minister_task in ["", "at_desk"] and not h.is_walking() and (town._minister_seat == null or not town._minister_seat.is_away())
		"rich":
			var b = town._rich_brain
			return b == null or (not b.directed and b.state in ["work", "react"] and b.spot in ["counter_rich", "counter_till", "case_revolvers"])
	return town._stable_yard._ride_state == "" and not town._stable_yard.is_dude_riding()


## He has one of Dude's horses on a rope.
func leading(m: Node3D) -> bool:
	return deal != null and town._stable_yard != null and deal.leading(m)


func horse() -> Ep2WorkHorse:
	return deal.horse() if deal != null else null


## How a horse let go of at `from` finds its way back to Dude's yard.
func horse_way(from: Vector3) -> Array:
	var gate: Array = WHO.dude["in"].map(at)
	if from.x < -4.4 and from.z < 1245.0:
		return []
	if from.z > ROAD[0].y:
		return street(from, gate[0]) + [gate[1]]
	return ROAD.filter(func(p: Vector2) -> bool: return p.y < from.z - 1.0).map(func(p: Vector2) -> Vector3: return Vector3(p.x, 0.0, p.y)) + gate


func way_in() -> Array:
	return WHO[to]["in"].map(at) + [at(WHO[to].stand)]


func way_out() -> Array:
	var w: Array = WHO[to]["in"].map(at)
	w.reverse()
	return w


## World points from `from` (the depot's lane end, or the hold spot) along the street and, for the stables, the road.
func street(from: Vector3, goal: Vector3) -> Array:
	var a := Vector2(from.x, from.z)
	var b := Vector2(goal.x, goal.z)
	var out: Array = []
	if to != "dude":
		out.append_array(_walk(a, b))
	elif a.y > b.y:
		out.append_array(_walk(a, ROAD[0]))
		out.append_array(ROAD)
	else:
		var back: Array = ROAD.duplicate()
		back.reverse()
		out.append_array(back)
		out.append_array(_walk(ROAD[0], b))
	out = out.map(func(p: Vector2) -> Vector3: return Vector3(p.x, 0.0, p.y))
	out.append(goal)
	return out


func _walk(a: Vector2, b: Vector2) -> Array:
	var nav = town._people.navigation
	return [nav.closest(a)] + Array(nav.path(nav.closest(a), nav.closest(b)))


## Seconds without Lil Blunt's business in the way.
func clear_for(delta: float) -> float:
	_clear = 0.0 if dealing() else _clear + delta
	return _clear


## Turn and turn about across the counter. `voice` says his line for him; without lines he talks for as long as it takes to make a point.
func take_turns(m: Node3D, voice: RefCounted, delta: float) -> void:
	if deal != null:
		deal.step(m, at(WHO[to].stand), voice, delta)
		mine = deal.his_turn()
		return
	_turn -= delta
	if _turn > 0.0:
		return
	mine = not mine
	if not mine:
		_turn = _rng.randf_range(3.0, 4.4)
	elif line < lines.size():
		_turn = voice.say(m, lines[line])
		line += 1
	else:
		_turn = _rng.randf_range(3.8, 4.8)


## He has said it all and had his answer.
func finished() -> bool:
	if deal != null:
		return deal.over()
	return said > need if lines.is_empty() else line >= lines.size() and not mine and _turn < 0.3


## Broken off: he will begin that line again.
func break_off() -> void:
	if deal != null:
		deal.break_off()
		mine = false
		return
	if mine and line > 0 and line <= lines.size() and _turn > 0.4:
		line -= 1
	mine = false
	_turn = 0.0


## The man he came to see hears him out: turns to him, greets him once, and answers with a hand now and then.
func host_hears(m: Node3D, delta: float, talking: bool) -> void:
	var h: Node3D = host()
	if to == "dude":
		town._stable_yard.caller = m.global_position
		return
	if to == "minister" and town._minister_seat != null:
		town.minister_caller = m.global_position
		if not talking:                                           # on his feet to answer, and down again when he has
			town._minister_seat.speak(0.4)
			_host_t -= delta
			var hands_of_his = town._gestures.get("minister")
			if hands_of_his != null and _host_t <= 0.0 and town._minister_seat.state == Ep2SeatedSpeaker.Seat.STANDING:
				_host_t = _rng.randf_range(3.0, 5.0)
				var kinds: Array = ANSWERS.filter(func(k: String) -> bool: return k != _answered)
				_answered = kinds[_rng.randi() % kinds.size()]
				hands_of_his.play_gesture(_answered)
		return
	h.face_point(m.global_position)
	if to == "rich" and town._rich_brain != null and town._rich_brain.state != "work":
		return
	_host_t -= delta
	if not _greeted:
		_greeted = true
		h.gesture("Greet")
	elif not talking and _host_t <= 0.0:                          # his hands speak on his own turn
		_host_t = _rng.randf_range(5.0, 9.0)
		h.gesture("Point" if to == "minister" else "Talk")


## He hands the man back to Lil Blunt.
func host_free() -> void:
	if to == "dude":
		if town._stable_yard != null:
			town._stable_yard.caller = Vector3.INF
	elif to == "minister" and town._minister_seat != null:
		if town.minister_caller != Vector3.INF and not town._show_active and town._gestures.get("minister") != null:
			town._gestures.minister.cancel()
		town.minister_caller = Vector3.INF
	elif to == "minister" and not town._show_active and town._minister_task in ["", "at_desk"]:
		host().face_point(at(Vector3(0.6, 0.0, -3.4)))
