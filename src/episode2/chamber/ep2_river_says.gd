class_name Ep2RiverSays
extends RefCounted
## What Lil Blunt says on the day-88 ridge, by what is happening there. Each subject is its own shuffled bag: every line of it is heard
## before one comes again, and never the same line twice running. Only recorded lines are ever picked; a subject without one stays quiet
## and a kill falls back to his lines from the woods. One voice at a time: he never talks over a line, and waits for Rich and Utah.
const POOLS := {
	"approach": ["river_lb_dock_there", "river_lb_dock_home", "river_lb_dock_fellas"],
	"pain": ["river_lb_hurt_hot", "river_lb_hurt_easy", "river_lb_hurt_standing", "river_lb_hurt_ridge", "river_lb_hurt_that", "river_lb_hurt_close",
		"ep2_vo_hit_2", "ep2_vo_hit_3", "ep2_vo_hit_4", "ep2_vo_hit_8", "ep2_vo_hit_11"],
	"bear": ["river_lb_bear_current", "river_lb_bear_moving", "river_lb_bear_water", "river_lb_bear_crate", "river_lb_bear_almost"],
	"man": ["river_lb_man_letup", "river_lb_man_crew", "river_lb_man_heating", "river_lb_man_way"],
	"crowd": ["river_lb_crowd_think", "river_lb_crowd_forest", "river_lb_crowd_gunsmiths", "river_lb_crowd_through", "ep2_vo_shovel_alert_1", "ep2_vo_shovel_alert_2"],
	"received": ["river_lb_got_it", "river_lb_got_fellas", "river_lb_got_day", "ep2_vo_chamber_reached_6", "ep2_vo_hop_success_5"],
	"heave": ["river_lb_heave_start", "ep2_vo_zip_catch_4"],
	"heave_more": ["river_lb_heave_more", "ep2_vo_zip_catch_3", "ep2_vo_hop_success_15"],
	"heave_up": ["river_lb_heave_up", "ep2_vo_cart_spawn_1"],
}
const GAP := {"pain": 9.0, "crowd": 26.0}    # seconds before the same subject may come up again
const MOST := {"crowd": 3, "approach": 1, "received": 1, "heave": 1, "heave_more": 1, "heave_up": 1}      # times in one attempt
const AFTER_GRUNT := 0.75                    # his cry first, then the words
const STALE_S := 1.6                         # a line that could not be said by then is dropped
const CROWD := 7                             # this many after him or the Shipment is a crowd

static var _bags: Dictionary = {}
static var _last: String = ""

var room: RiverCoverChamber = null
var heard: Array = []                        # [subject, id], in order
var _wait: Dictionary = {}                   # {cat, in, for}
var _since: Dictionary = {}
var _count: Dictionary = {}
var _clock: float = 0.0
var _kill_turn: int = 0


static func voiced(id: String) -> bool:
	return Ep2TownVoiceBank.stream(id) != null or ResourceLoader.exists("res://src/assets/sounds/voice/%s.mp3" % id)


## The next recorded line of a subject, "" when it has none.
static func pick(cat: String) -> String:
	var bag: Array = _bags.get(cat, [])
	if bag.is_empty():
		bag = (POOLS[cat] as Array).filter(voiced)
		if bag.is_empty():
			return ""
		bag.shuffle()
		if bag.size() > 1 and bag[-1] == _last:
			bag.push_front(bag.pop_back())
	var id: String = bag.pop_back()
	_bags[cat] = bag
	_last = id
	return id


func reset_attempt() -> void:
	_wait = {}
	for cat in ["crowd", "approach"]:
		_count.erase(cat)


## Rich or Utah has the word, or is about to: the dock's story lines and the sale of the board.
func story_talking() -> bool:
	if room._beat == RiverCoverChamber.Beat.DOCK or room._elapsed < room._listen_until:
		return true
	return room._ride != null and room._ride.ride != null and room._ride.ride.is_talking()


func _somebody_talks() -> bool:
	if room._hold > 0.0 or story_talking():
		return true
	var am: Node = room.get_node_or_null("/root/AudioManager")
	return am != null and am.has_method("is_voice_playing") and am.is_voice_playing()


## Asks for a line on `cat` in `after` seconds. One wish at a time: a later one of no more weight is dropped.
func want(cat: String, after: float = 0.0, stale: float = STALE_S) -> void:
	if int(_count.get(cat, 0)) >= int(MOST.get(cat, 999999)) or _clock - float(_since.get(cat, -1000.0)) < float(GAP.get(cat, 0.0)):
		return
	if not _wait.is_empty() and cat != "pain":
		return
	_wait = {"cat": cat, "in": after, "for": stale}


func tick(delta: float) -> void:
	_clock += delta
	if room._beat == RiverCoverChamber.Beat.RUN and room._gate == 2 and not room._gate_cleared and room.live_threats() >= CROWD:
		want("crowd")
	if _wait.is_empty():
		return
	_wait["in"] = float(_wait["in"]) - delta
	if float(_wait["in"]) > 0.0:
		return
	if _somebody_talks():
		_wait["for"] = float(_wait["for"]) - delta
		if float(_wait["for"]) <= 0.0:
			_wait = {}
		return
	var cat: String = _wait["cat"]
	_wait = {}
	var id: String = pick(cat)
	if id == "":
		return
	_since[cat] = _clock
	_count[cat] = int(_count.get(cat, 0)) + 1
	heard.append([cat, id])
	room._begin_carry_line(id)


# --- what happens on the ridge ------------------------------------------------------------------------------------------

func gate_began(g: int) -> void:
	if g == 2:
		want("approach", 1.5, 4.0)


## A wound, never a near miss.
func hurt() -> void:
	if room._beat == RiverCoverChamber.Beat.RUN:
		want("pain", AFTER_GRUNT)


func shipment_in() -> void:
	want("received", 0.4, 6.0)


## His words over a kill of his own: the river's, turn about with the ones he knows from the woods.
func kill_line(bear: bool) -> String:
	var id: String = ""
	_kill_turn += 1
	if room._beat == RiverCoverChamber.Beat.RUN and _kill_turn % 2 == 1:
		id = pick("bear" if bear else "man")
	if id == "":
		return Ep2Interlude.next_kill_line(bear)
	heard.append(["bear" if bear else "man", id])
	return id
