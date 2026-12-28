class_name Ep2Wingbeats
extends Node3D
## Single vulture wingbeats and calls, each placed at its bird with its own level and pitch, from a small pool of 3D voices.

const DIR := "res://src/episode2/extras/audio/trail/vulture/"
const FLAPS := ["vulture_flap_1", "vulture_flap_2", "vulture_flap_3", "vulture_flap_4", "vulture_flap_5"]
const CALLS := ["vulture_call_1", "vulture_call_2", "vulture_call_3"]
const VOICES := 4

var beats: int = 0
var calls: int = 0
var _rng := RandomNumberGenerator.new()
var _voices: Array[AudioStreamPlayer3D] = []
var _next: int = 0
static var _cache: Dictionary = {}


func _ready() -> void:
	_rng.randomize()
	for i in VOICES:
		var p := AudioStreamPlayer3D.new()
		p.name = "Wingbeat%d" % i
		p.bus = "SFX"
		p.unit_size = 40.0
		p.attenuation_filter_db = 0.0
		add_child(p)
		_voices.append(p)


static func _stream(id: String) -> AudioStream:
	if _cache.has(id):
		return _cache[id]
	var path: String = DIR + id + ".wav"
	if not ResourceLoader.exists(path):
		return null
	_cache[id] = load(path)
	return _cache[id]


static func available() -> bool:
	return ResourceLoader.exists(DIR + FLAPS[0] + ".wav")


## One downstroke heard at `at` (world). `strength` 0..1 scales its level; some strokes are only felt, not heard.
func beat(at: Vector3, strength: float) -> void:
	if _rng.randf() < 0.14:
		return
	if _play(FLAPS, at, lerpf(-14.0, -5.0, clampf(strength, 0.0, 1.0)) + _rng.randf_range(-3.0, 2.0), _rng.randf_range(0.84, 1.14)):
		beats += 1


## A hiss or grunt from the bird at `at`.
func call_out(at: Vector3) -> bool:
	if _play(CALLS, at, _rng.randf_range(-3.0, 0.0), _rng.randf_range(0.88, 1.1)):
		calls += 1
		return true
	return false


func _play(pool: Array, at: Vector3, db: float, pitch: float) -> bool:
	var s: AudioStream = _stream(str(pool[_rng.randi_range(0, pool.size() - 1)]))
	if s == null or _voices.is_empty() or not is_inside_tree():
		return false
	var p: AudioStreamPlayer3D = _voices[_next]
	_next = (_next + 1) % _voices.size()
	p.stream = s
	p.global_position = at
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()
	return true


func silence() -> void:
	for p in _voices:
		p.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED or what == NOTIFICATION_EXIT_TREE:
		silence()
