class_name Ep2HotelNight
extends CanvasLayer
## Company behind a shut door at the Grand Hotel (a moment in the parlour, a night in Room 2). The dark has a cause and every sound has its own turn: whoever is speaking finishes, the door
## swings shut, the lamps go out, and only then is it black; he whoops; when he is done the bed springs squeak; quiet; the light comes back.
## It runs on the town's own step and always ends by itself.

enum Part { NONE, WAIT, DOOR, LAMPS, BLACK, YELL, SPRINGS, HUSH, DAWN }

const WAIT_MOST := 8.0                      # s: a line that never reports its end cannot hold the night up
const BREATH := 0.35                        # s of quiet after the last word before the door moves
const DOOR_S := 1.0                         # s the leaf takes: the thud in hotel_door_shut.wav falls here
const LATCHED := 0.45                       # s with the door shut before a lamp goes out
const LAMP_S := 0.45                        # s a lamp takes to die
const BLACK_S := 0.6
const YELL_AFTER := 0.6                     # s of dark before he makes a sound
const SPRINGS_AFTER := 0.4
const SPRINGS_S := 3.6
const HUSH_S := 0.9
const DAWN_S := 1.4
const NO_TAKE_S := 1.0                      # stands in for a sound that is not in the pack
const YELL := "hotel_lb_yahoo"
const SOUNDS := "res://src/episode2/extras/audio/town/"
const DB := {"Door": -4.0, "Lamp": -6.0, "Yell": 0.0, "Springs": -5.0}
const DIM_ROOM := 0.45                      # how dark the picture is with the lamps out and the eye not yet lost

var part: int = Part.NONE
var t: float = 0.0                          # s into this part
var nights: int = 0
var clock: float = 0.0                      # s since the night began
var heard: Array = []                       # [sound, from, to] on `clock`
var _shade: ColorRect = null
var _yell: AudioStreamPlayer = null
var _springs: AudioStreamPlayer = null
var _room: Dictionary = {}
var _in_dark: Callable
var _morning: Callable
var _still: float = 0.0
var _yell_s: float = NO_TAKE_S


func _init() -> void:
	layer = 90
	_shade = ColorRect.new()
	_shade.color = Color.BLACK
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.modulate.a = 0.0
	add_child(_shade)
	for n in DB:
		var p := AudioStreamPlayer.new()
		p.name = n
		p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		p.volume_db = DB[n]
		add_child(p)
	_yell = get_node("Yell")
	_springs = get_node("Springs")
	visible = false


func busy() -> bool:
	return part != Part.NONE


func shade() -> float:
	return _shade.modulate.a if visible else 0.0


## True from the moment the door starts to move until it is black: his eye is on it.
func watching_door() -> bool:
	return part >= Part.WAIT and part <= Part.BLACK


## `room`: {"quiet": () -> bool nobody is speaking, "door": (k) 0 open .. 1 shut, "lamps": (k) 1 lit .. 0 out}. `in_dark` runs once when
## nothing can be seen (heal, save, who stands where), `morning` when the light is back.
func start(room: Dictionary, in_dark: Callable, morning: Callable) -> bool:
	if busy():
		return false
	_room = room
	_in_dark = in_dark
	_morning = morning
	nights += 1
	clock = 0.0
	heard.clear()
	_still = 0.0
	visible = true
	_to(Part.WAIT)
	return true


func step(delta: float) -> void:
	if not busy():
		return
	t += delta
	clock += delta
	match part:
		Part.WAIT:
			_still = _still + delta if _room.quiet.call() else 0.0
			if _still >= BREATH or t >= WAIT_MOST:
				_to(Part.DOOR)
				_sound("Door", _file("hotel_door_shut"))
		Part.DOOR:
			_room.door.call(clampf(t / DOOR_S, 0.0, 1.0))
			if t >= DOOR_S + LATCHED:
				_to(Part.LAMPS)
				_sound("Lamp", _file("hotel_lamp_out"))
		Part.LAMPS:
			var k: float = clampf(t / LAMP_S, 0.0, 1.0)
			_room.lamps.call(1.0 - k)
			_shade.modulate.a = DIM_ROOM * k
			if t >= LAMP_S + 0.15:
				_to(Part.BLACK)
		Part.BLACK:
			_shade.modulate.a = lerpf(DIM_ROOM, 1.0, smoothstep(0.0, BLACK_S, t))
			if t >= BLACK_S + YELL_AFTER:
				if _in_dark.is_valid(): _in_dark.call()
				_yell_s = _sound("Yell", Ep2TownVoiceBank.stream(YELL))
				AudioManager.duck_for_speech(_yell_s, AudioManager.VOICE_DUCK_DB)
				_to(Part.YELL)
		Part.YELL:
			if t >= _yell_s + SPRINGS_AFTER:
				_sound("Springs", _file("hotel_bed_springs"), SPRINGS_S)
				_to(Part.SPRINGS)
		Part.SPRINGS:
			_springs.volume_db = float(DB.Springs) - 40.0 * smoothstep(SPRINGS_S - 0.5, SPRINGS_S, t)
			if t >= SPRINGS_S:
				_springs.stop()
				_to(Part.HUSH)
		Part.HUSH:
			if t >= HUSH_S:
				_room.lamps.call(1.0)
				_to(Part.DAWN)
		Part.DAWN:
			_shade.modulate.a = 1.0 - smoothstep(0.0, DAWN_S, t)
			if t >= DAWN_S:
				part = Part.NONE
				visible = false
				if _morning.is_valid(): _morning.call()


func _to(next: int) -> void:
	part = next
	t = 0.0


func _file(id: String) -> AudioStream:
	return load(SOUNDS + id + ".wav") if ResourceLoader.exists(SOUNDS + id + ".wav") else null


## Plays it and returns how long it is heard.
func _sound(who: String, take: AudioStream, most: float = INF) -> float:
	var long: float = NO_TAKE_S
	if take != null:
		var p: AudioStreamPlayer = get_node(who)
		p.volume_db = DB[who]
		p.stream = take
		p.play()
		long = minf(take.get_length(), most)
	heard.append([who, clock, clock + long])
	return long
