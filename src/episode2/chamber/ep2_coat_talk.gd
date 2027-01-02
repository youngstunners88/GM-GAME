class_name Ep2CoatTalk
extends RefCounted
## What the gold coat gets said about it on the ride: Lil Blunt when it takes its first bullet, Jack Hammer when he sees it come up to his train.

const HELD_LINE := "LIL BLUNT: It held! Renegade, I owe you one."
const JACK_LINE := "JACK HAMMER: That's Renegade's coat! Gold won't save you forever, little man!"
const LINE_S := 4.0
const AFTER_HIT := 0.6                       # seconds from the blow to his words
const JACK_FROM := 58.0                      # metres short of the ride's end: time for the whole line at a gallop
const JACK_TO := 18.0                        # closer than this the ride is over before he is done

var said: Dictionary = {}                    # gate-readable: line -> metres left to the ride's end
var _room: AuctionRoadChamber = null
var _since_hit: float = -1.0
var _busy: float = 0.0


func tick(house: Node3D, delta: float, p: Vector3) -> void:
	if _room == null:
		_room = _room_of(house)
	var room: AuctionRoadChamber = _room
	if room == null or room._chase_t < 0.0 or not room.armory.gold_coat:
		return
	_busy = maxf(0.0, _busy - delta)
	var left: float = Vector2(p.x - Ep2HeistGetaway.STATION.x, p.z - Ep2HeistGetaway.STATION.z).length() - Ep2HeistGetaway.AT_TRAIN
	if room.chase_hits > 0:
		_since_hit = maxf(0.0, _since_hit) + delta
	if _busy > 0.0 or AudioManager.is_voice_playing():
		return
	if left < JACK_FROM:
		var jack: Ep2TownFolk = house.get("jack")
		if left > JACK_TO and not said.has(JACK_LINE) and jack != null and not jack.dead:
			_say(house, JACK_LINE, left)
	elif _since_hit > AFTER_HIT and not said.has(HELD_LINE):
		_say(house, HELD_LINE, left)


static func _room_of(house: Node) -> AuctionRoadChamber:
	var n: Node = house.get_parent()
	while n != null and not n is AuctionRoadChamber:
		n = n.get_parent()
	return n as AuctionRoadChamber


func _say(house: Node3D, line: String, left: float) -> void:
	said[line] = left
	_busy = LINE_S
	house.call("_say", line, LINE_S)
