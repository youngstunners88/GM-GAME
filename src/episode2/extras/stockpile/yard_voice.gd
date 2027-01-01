extends RefCounted
## What the men of the yard say out loud, each from his own mouth in his own recorded voice. Rows and errands are heard close by and never
## over the story; a man who is shot is heard further off, whatever is going on.

const ERRAND := preload("res://src/episode2/extras/stockpile/yard_errand.gd")
const REACH := 15.0                      # m from Lil Blunt
const DUCK_DB := -8.0
const TALK := {"unit": 9.0, "far": 24.0, "db": 0.0}
const CRY := {"unit": 14.0, "far": 80.0, "db": 2.0}
const TAKES := {"chase_digger": 3, "chase_stacker": 3, "chase_breaker": 3, "row_scale": 3, "light_bar": 3, "book": 3, "chat_dirt": 3,
	"errand_minister": 2, "errand_rich": 2}

var town: Node = null
var quiet: bool = false                  # the town's own scene has the floor
var log: Array = []                      # ids heard, oldest first
var _mouths: Dictionary = {}             # man -> his player
var _crying: Dictionary = {}
var _last: Dictionary = {}               # topic -> the take used last


func setup(p_town: Node) -> void:
	town = p_town


## The lines of one take of `topic` in order, never the take used last. Empty when a man in it has no such lines: he has taken over
## another man's job, and only makes his point with his hands.
func pick(topic: String, men: Array, rng: RandomNumberGenerator) -> Array:
	var n: int = TAKES.get(topic, 0)
	if n == 0:
		return []
	var v: int = rng.randi() % n
	if v == _last.get(topic, -1):
		v = (v + 1 + rng.randi() % (n - 1)) % n
	_last[topic] = v
	return take(topic, v, men)


## The lines of take `v` of `topic`.
func take(topic: String, v: int, men: Array) -> Array:
	var out: Array = []
	while Ep2TownVoiceBank.LINES.has("yard_%s_%d_%d" % [topic, v, out.size()]):
		var id: String = "yard_%s_%d_%d" % [topic, v, out.size()]
		if length(men[out.size() % men.size()], id) <= 0.0:
			return []
		out.append(id)
	return out


## The name `m`'s recordings go under.
static func voice_of(m: Node3D) -> String:
	return "boss" if m.id == "foreman" else str(m.id)


## Seconds `m` takes to say `id`, 0 when it is not his to say or there is no recording.
func length(m: Node3D, id: String) -> float:
	if str(Ep2TownVoiceBank.LINES.get(id, {}).get("speaker", "")) != "yard_" + voice_of(m):
		return 0.0
	var take: AudioStream = Ep2TownVoiceBank.stream(id)
	return take.get_length() + Ep2Speech.GAP if take != null else 0.0


## He says it, aloud if Lil Blunt is close and nothing else has the floor. Returns how long it takes him either way.
func say(m: Node3D, id: String, how: Dictionary = TALK) -> float:
	var s: float = length(m, id)
	if s > 0.0 and _near(m, how.get("reach", REACH)) and not _hushed():
		_play(m, id, how)
	return s


## Somebody of the town answers a man of the yard. Returns how long it takes him, heard or not.
func answer(who: Ep2TownFolk, id: String) -> float:
	var words: AudioStream = Ep2TownVoiceBank.stream(id)
	if words == null:
		return 0.0
	if _near(who, REACH) and not _hushed():
		_play(who, id, TALK)
	return words.get_length() + Ep2Speech.GAP


## He has been shot. "" when he has no such cry.
func cry(m: Node3D, killed: bool) -> String:
	var id: String = "yard_%s_%s" % ["dying" if killed else "hurt", voice_of(m)]
	if length(m, id) <= 0.0:
		return ""
	_play(m, id, CRY)
	_crying[m] = true
	return id


func hush(m: Node3D) -> void:
	if _mouths.has(m) and not _crying.has(m):
		_mouths[m].stop()


## Once a step: whoever is talking breaks off when the story needs the air.
func step() -> void:
	for m in _mouths:
		if not _mouths[m].playing:
			_crying.erase(m)
	if _hushed():
		for m in _mouths:
			hush(m)


func _near(m: Node3D, reach: float) -> bool:
	return town == null or m.global_position.distance_to(town._player_pos) < reach


func _hushed() -> bool:
	if quiet:
		return true
	if town == null:
		return false
	var am: Node = town.get_node_or_null("/root/AudioManager")
	return ERRAND.hushed(town) or town._show_active or am != null and am.is_voice_playing()


func _play(m: Node3D, id: String, how: Dictionary) -> void:
	var p: AudioStreamPlayer3D = _mouths.get(m)
	if p == null:
		p = AudioStreamPlayer3D.new()
		p.name = "Mouth"
		p.bus = "SFX"
		p.max_db = 2.5
		m.add_child(p)
		p.position = Vector3(0.0, (m.height_m if m is Ep2TownFolk else m.height) * 0.92, 0.1)
		_mouths[m] = p
	p.unit_size = how.unit
	p.max_distance = how.far
	p.volume_db = how.db
	Ep2Speech.play_3d(p, Ep2TownVoiceBank.stream(id), m.global_position.distance_to(town._player_pos) if town != null else 0.0, how.get("reach", REACH), DUCK_DB, id)
	log.append(id)
	if log.size() > 64:
		log.pop_front()
