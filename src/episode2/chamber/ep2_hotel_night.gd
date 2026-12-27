class_name Ep2HotelNight
extends CanvasLayer
## A night with company at the Grand Hotel: the screen goes black, Lil Blunt whoops, the bed springs squeak, and the morning fades in.
## Everything happens in the dark and in sound. It runs on the town's own step and always ends by itself.

const TO_BLACK := 0.55
const DARK := 5.6
const TO_LIGHT := 1.0
const YELL := "hotel_lb_yahoo"
const YELL_AT := 0.35                       # s into the dark
const SPRINGS := "res://src/episode2/extras/audio/town/hotel_bed_springs.wav"
const SPRINGS_DB := -5.0

var t: float = -1.0                         # s into the night, -1 when there is none
var nights: int = 0
var _shade: ColorRect = null
var _yell: AudioStreamPlayer = null
var _springs: AudioStreamPlayer = null
var _in_dark: Callable
var _morning: Callable


func _init() -> void:
	layer = 90
	_shade = ColorRect.new()
	_shade.color = Color.BLACK
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.modulate.a = 0.0
	add_child(_shade)
	for n in ["Yell", "Springs"]:
		var p := AudioStreamPlayer.new()
		p.name = n
		p.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		add_child(p)
	_yell = get_node("Yell")
	_springs = get_node("Springs")
	_springs.volume_db = SPRINGS_DB
	visible = false


func busy() -> bool:
	return t >= 0.0


func shade() -> float:
	return _shade.modulate.a if visible else 0.0


## `in_dark` runs once when nothing can be seen (heal, save, who stands where), `morning` when the light is back.
func start(in_dark: Callable, morning: Callable) -> bool:
	if busy():
		return false
	t = 0.0
	nights += 1
	_in_dark = in_dark
	_morning = morning
	visible = true
	return true


func step(delta: float) -> void:
	if not busy():
		return
	var was: float = t
	t += delta
	if was < TO_BLACK and t >= TO_BLACK:
		if _in_dark.is_valid(): _in_dark.call()
		if ResourceLoader.exists(SPRINGS):
			_springs.stream = load(SPRINGS)
			_springs.play()
	if was < TO_BLACK + YELL_AT and t >= TO_BLACK + YELL_AT:
		var take: AudioStream = Ep2TownVoiceBank.stream(YELL)
		if take != null:
			_yell.stream = take
			_yell.play()
			AudioManager.duck_for_speech(DARK, AudioManager.VOICE_DUCK_DB)
	var dawn: float = TO_BLACK + DARK
	_shade.modulate.a = smoothstep(0.0, TO_BLACK, t) * (1.0 - smoothstep(dawn, dawn + TO_LIGHT, t))
	if t >= dawn + TO_LIGHT:
		t = -1.0
		visible = false
		_springs.stop()
		if _morning.is_valid(): _morning.call()
