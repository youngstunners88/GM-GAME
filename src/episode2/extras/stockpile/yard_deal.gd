extends RefCounted
## What a man of the yard and Dude say and do to each other at the stables, beat by beat. He asks for a horse: Dude answers, brings one of
## his own on a rope and puts the rope in his hand. With none to spare Dude shakes his head; a horse that comes back is taken off him first.

const ASKS := [["caller", 0], ["host", "dude_ranch_02"], ["caller", 1], ["host", "that_one"], ["caller", 2], ["host", "dude_ranch_10"],
	["act", "take"], ["host", "dude_ranch_11"]]
const MULE := [["caller", 0], ["host", "dude_ranch_02"], ["caller", 1], ["host", "shake"], ["caller", 2], ["host", "nod"]]
const BRINGS := [["act", "give"], ["caller", 0], ["host", "dude_ranch_02"], ["caller", 1], ["host", "shake"], ["caller", 2], ["host", "nod"]]
const REFUSED := [["host", "shake"], ["caller", 2], ["host", "nod"]]
const SILENT := {"that_one": 2.6, "shake": 2.2, "nod": 1.4}      # s of an answer without words
const UNVOICED := 3.6                     # s for a line its speaker has no recording of
const WAITS := 75.0                       # s either of them gives the rope to change hands
const HANDS_MEET := 0.55                  # s his hand takes to the rope

var town: Node = null
var kind: String = ""                     # "" before they meet, then asks | mule | brings | refused
var beats: Array = []
var i: int = 0
var lines: Array = []
var hand_at := Vector3.INF                # where his own right hand is wanted, world
var _left: float = 0.0
var _fresh: bool = true
var _met_t: float = 0.0
var _waited: float = 0.0
var _voice: RefCounted = null


func yard() -> Ep2StableYard:
	return town._stable_yard


func horse() -> Ep2WorkHorse:
	return yard().work if yard() != null else null


func dude() -> Ep2TownFolk:
	return yard().actors[0]


## `m` has the rope of the horse.
func leading(m: Node3D) -> bool:
	return horse() != null and horse().led_by(m)


func over() -> bool:
	return kind != "" and i >= beats.size()


## It is his turn, not Dude's.
func his_turn() -> bool:
	return kind != "" and i < beats.size() and beats[i][0] == "caller"


func _open(m: Node3D, stand: Vector3, voice: RefCounted) -> void:
	var w: Ep2WorkHorse = horse()
	if leading(m): _take_up("brings", BRINGS, 1, m, voice)
	elif w != null and w.reserve(m, stand, town._player_pos): _take_up("asks", ASKS, 0, m, voice)
	else: _take_up("mule", MULE, 1, m, voice)


func _take_up(what: String, script: Array, take: int, m: Node3D, voice: RefCounted) -> void:
	kind = what
	beats = script
	i = 0
	_fresh = true
	_waited = 0.0
	hand_at = Vector3.INF
	lines = voice.take("errand_dude", take, [m]) if voice != null else []


func step(m: Node3D, stand: Vector3, voice: RefCounted, delta: float) -> void:
	_voice = voice
	if kind == "": _open(m, stand, voice)
	if over() or yard()._quiet:
		return
	if kind == "asks" and i <= 6 and not horse().promised(m):      # shot, or gone: he must be told so
		horse().release()
		_take_up("refused", REFUSED, 1, m, voice)
	var b: Array = beats[i]
	if _fresh:
		_fresh = false
		_left = _begin(b, m, stand, voice)
	if b[0] == "act":
		_rope(b[1], m, delta, voice)
		return
	_left -= delta
	if _left <= 0.0: _next()


func _next() -> void:
	i += 1
	_fresh = true
	if horse() != null: horse().head = ""


func _begin(b: Array, m: Node3D, stand: Vector3, voice: RefCounted) -> float:
	var w: Ep2WorkHorse = horse()
	match b[0]:
		"caller":
			if w != null: w.head = "nod"
			var s: float = voice.say(m, lines[b[1]]) if b[1] < lines.size() else 0.0
			return s if s > 0.0 else UNVOICED
		"act":
			_met_t = 0.0
			_waited = 0.0
			if b[1] == "take": w.bring()
			else: w.receive(stand)
			return 0.0
	var said: String = b[1]
	if SILENT.has(said):
		if said == "that_one": _points_elsewhere()
		elif w != null: w.head = said
		return SILENT[said]
	_gesture(said)
	var s: float = voice.answer(dude(), said) if voice != null else 0.0
	return s if s > 0.0 else UNVOICED


## His hands go with his words; the horse he speaks of is the one put by.
func _gesture(id: String) -> void:
	var g: Ep2NpcGesture = yard()._dude_gesture
	if g == null: return
	var rail: Variant = g.aims.get("RailHorse")
	if kind == "asks" and horse().body() != null:
		g.aims["RailHorse"] = horse().body().global_position + Vector3.UP * 1.3
	g.play_line(id)
	g.aims["RailHorse"] = rail


## He offers another one first, and is told no.
func _points_elsewhere() -> void:
	var g: Ep2NpcGesture = yard()._dude_gesture
	if g == null: return
	for k in yard().horses.size():
		if k != horse().horse and k > 0 and yard()._horse_alive(k) and yard().horses[k].visible and yard().horses[k].global_position.distance_to(dude().global_position) > 4.0:
			g.play_gesture("point", yard().horses[k].global_position + Vector3.UP * 1.2, 1.5)
			return


## The rope changes hands: Dude holds his out, the man's comes to it.
func _rope(what: String, m: Node3D, delta: float, voice: RefCounted) -> void:
	var w: Ep2WorkHorse = horse()
	_waited += delta
	var ready: bool = w.offered >= 1.0 and w.at == ("offer" if what == "take" else "receive")
	_met_t = maxf(0.0, _met_t + (delta if ready else -delta))
	hand_at = w.rope_hand() if _met_t > 0.0 else Vector3.INF
	if _met_t >= HANDS_MEET:
		if what == "take": w.pass_to()
		else: w.take_back()
		hand_at = Vector3.INF
		_next()
	elif _waited > WAITS:
		hand_at = Vector3.INF
		if what == "take":
			w.release()
			_take_up("refused", REFUSED, 1, m, voice)
		else:
			i = beats.size()                                     # he takes it back with him


## Lil Blunt needs Dude: that beat will begin again.
func break_off() -> void:
	_fresh = true
	hand_at = Vector3.INF
	if horse() != null: horse().head = ""
	var g: Ep2NpcGesture = yard()._dude_gesture if yard() != null else null
	if g != null: g.cancel()
	if _voice != null: _voice.hush(dude())


## They part. A horse still promised goes back to its place, and so does one that was handed in; one he has the rope of goes with him.
func close(m: Node3D) -> void:
	if yard() == null: return
	var w: Ep2WorkHorse = horse()
	hand_at = Vector3.INF
	if w == null: return
	w.head = ""
	if w.man == m and not w.led_by(m):
		if w.at == "receive": w.at = "out"
		else: w.release()
