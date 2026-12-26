class_name Ep2HoofFalls
extends Node3D
## A horse's own sounds, one hoof at a time: walk (four beats), trot (diagonal pairs), gallop (three beats and a gap), each fall with
## its own timing, sample, pitch and level, plus snorts, nickers and tack creaks at uneven intervals. Attach to a horse model: it reads
## the model's ground speed from its own motion, or `ridden_speed` when the room sets it.

const DIR := "res://src/episode2/extras/audio/horse/falls/"
const DIRT := ["hoof_dirt_1", "hoof_dirt_2", "hoof_dirt_3", "hoof_dirt_4", "hoof_dirt_5", "hoof_dirt_6", "hoof_dirt_7", "hoof_dirt_8"]
const SOFT := ["hoof_soft_1", "hoof_soft_2", "hoof_soft_3", "hoof_soft_4"]
const SCUFF := ["hoof_scuff_1", "hoof_scuff_2", "hoof_scuff_3"]
const SNORT := ["horse_snort_1", "horse_snort_2", "horse_snort_3", "horse_snort_4"]
const NICKER := ["horse_nicker_1", "horse_nicker_2"]
const TACK := ["horse_tack_1", "horse_tack_2", "horse_tack_4"]
const NODE_NAME := "HoofFalls"
const MOVING := 0.18                        # m/s: below this the horse stands
const TROT_FROM := 2.4
const GALLOP_FROM := 5.0
const VOICES := 5

## Set >= 0 by a room that moves the ridden horse itself (its model may sit under the camera); -1 reads the model's own motion.
var ridden_speed: float = -1.0
## Positional (3D) or flat under the rider.
var positional: bool = true
var level_db: float = 0.0
## Counts for tests: hoof falls and vocal sounds played.
var falls: int = 0
var calls: int = 0
var gait_now: String = ""

static var _cache: Dictionary = {}
## Until this tick (ms) a flat rider's set (Ep2HoofSound) is playing: the positional set on the horse under the camera stays quiet.
static var rider_flat_until: int = 0
static var _watched: Dictionary = {}
const HORSE_GLB := "res://src/episode2/assets/town/horse.glb"

var _rng := RandomNumberGenerator.new()
var _voices: Array = []
var _next_voice: int = 0
var _prev: Vector3 = Vector3.INF
var _speed: float = 0.0
var _beat_t: float = 0.0
var _beat_i: int = 0
var _queue: Array = []                     # [seconds left, sample list, db, pitch]
var _snort_t: float = 0.0
var _tack_t: float = 0.0
var _hesitate_in: int = 0


## Adds (once) a hoof-fall node under `horse` and returns it.
static func attach(horse: Node3D, flat: bool = false) -> Ep2HoofFalls:
	if horse == null:
		return null
	var have: Node = horse.get_node_or_null(NODE_NAME)
	if have is Ep2HoofFalls:
		return have
	var h := Ep2HoofFalls.new()
	h.name = NODE_NAME
	h.positional = not flat
	horse.add_child(h)
	return h


## Gives every horse.glb that enters `root`'s tree its own hoof falls (rooms build horses at different times).
static func watch(root: Node) -> void:
	if root == null or not root.is_inside_tree():
		return
	var tree: SceneTree = root.get_tree()
	if _watched.has(tree.get_instance_id()):
		return
	_watched[tree.get_instance_id()] = true
	var hook := func(n: Node) -> void:
		if n is Node3D and n.scene_file_path == HORSE_GLB:
			Ep2HoofFalls.attach.call_deferred(n)
	tree.node_added.connect(hook)
	for n in root.get_tree().root.find_children("*", "Node3D", true, false):
		if n.scene_file_path == HORSE_GLB:
			attach(n)


static func stream(id: String) -> AudioStream:
	if _cache.has(id):
		return _cache[id]
	var path: String = DIR + id + ".wav"
	if not ResourceLoader.exists(path):
		return null
	var s: AudioStream = load(path) as AudioStream
	_cache[id] = s
	return s


## True once the one-shot recordings are loadable (they ship in the streamed extras).
static func available() -> bool:
	return ResourceLoader.exists(DIR + DIRT[0] + ".wav")


func _ready() -> void:
	_rng.randomize()
	_snort_t = _rng.randf_range(3.0, 14.0)
	_tack_t = _rng.randf_range(1.5, 5.0)
	_hesitate_in = _rng.randi_range(6, 14)
	position = Vector3(0, 0.3, 0)
	for i in VOICES:
		var p: Node
		if positional:
			var p3 := AudioStreamPlayer3D.new()
			p3.unit_size = 5.0
			p3.max_distance = 48.0
			p3.attenuation_filter_cutoff_hz = 9000.0
			p = p3
		else:
			p = AudioStreamPlayer.new()
		p.name = "Fall%d" % i
		p.set("bus", "SFX")
		add_child(p)
		_voices.append(p)


func _process(delta: float) -> void:
	if delta <= 0.0:
		return
	var here: Vector3 = global_position
	var measured: float = 0.0
	if _prev != Vector3.INF:
		measured = Vector2(here.x - _prev.x, here.z - _prev.z).length() / delta
		if measured > 25.0:
			measured = 0.0                 # a placement, not a stride
	_prev = here
	var target: float = ridden_speed if ridden_speed >= 0.0 else measured
	_speed = lerpf(_speed, target, clampf(delta * 6.0, 0.0, 1.0))
	var seen: bool = is_visible_in_tree()
	if positional and Time.get_ticks_msec() < rider_flat_until:
		var cam: Camera3D = get_viewport().get_camera_3d() if get_viewport() != null else null
		if cam != null and cam.global_position.distance_to(here) < 3.5:
			seen = false
	step(delta, _speed if seen else 0.0)


## One tick of the scheduler at ground speed `speed` (m/s).
func step(delta: float, speed: float) -> void:
	_tick_queue(delta)
	_tick_voice(delta, speed)
	if speed < MOVING:
		gait_now = ""
		_beat_t = minf(_beat_t, 0.05)
		return
	gait_now = "walk" if speed < TROT_FROM else ("trot" if speed < GALLOP_FROM else "gallop")
	_beat_t -= delta
	if _beat_t > 0.0:
		return
	match gait_now:
		"walk":
			# four separate falls a stride; a slower horse takes longer, and no two gaps are the same
			var stride: float = clampf(1.35 - 0.2 * (speed - 1.2), 0.85, 1.6)
			_beat_t = stride * 0.25 * _rng.randf_range(0.74, 1.28)
			if _beat_i % 2 == 1:
				_beat_t *= _rng.randf_range(0.82, 1.0)          # the near pair lands a touch closer than the far pair
			_hesitate_in -= 1
			if _hesitate_in <= 0:
				_hesitate_in = _rng.randi_range(5, 15)
				_beat_t += _rng.randf_range(0.12, 0.42)          # it checks its step, looks at something, picks a foot up late
			var pool: Array = SCUFF if _rng.randf() < 0.07 else (SOFT if _rng.randf() < 0.3 else DIRT)
			_fall(pool, -9.0, 0.0)
			if _rng.randf() < 0.05:
				_fall(DIRT, -17.0, _rng.randf_range(0.05, 0.09))  # a toe catches and lands again
		"trot":
			var period: float = clampf(0.78 - 0.05 * (speed - TROT_FROM), 0.55, 0.8)
			_beat_t = period * 0.5 * _rng.randf_range(0.86, 1.15)
			_fall(DIRT, -6.0, 0.0)
			_fall(DIRT if _rng.randf() < 0.75 else SOFT, -8.0, _rng.randf_range(0.012, 0.045))
		"gallop":
			var period2: float = clampf(0.62 - 0.02 * (speed - GALLOP_FROM), 0.42, 0.62)
			_beat_t = period2 * _rng.randf_range(0.9, 1.1)
			var gap: float = 0.0
			for k in 3:
				_fall(DIRT, -3.5 - float(k) * 1.2, gap)
				gap += _rng.randf_range(0.06, 0.115)
	_beat_i += 1


func _fall(pool: Array, db: float, after: float) -> void:
	var id: String = str(pool[_rng.randi_range(0, pool.size() - 1)])
	_queue.append([after, id, db + _rng.randf_range(-3.5, 2.5), _rng.randf_range(0.87, 1.13)])
	falls += 1


func _tick_queue(delta: float) -> void:
	var i: int = 0
	while i < _queue.size():
		var q: Array = _queue[i]
		q[0] = float(q[0]) - delta
		if float(q[0]) <= 0.0:
			_play(str(q[1]), float(q[2]), float(q[3]))
			_queue.remove_at(i)
		else:
			i += 1


func _tick_voice(delta: float, speed: float) -> void:
	_snort_t -= delta
	if _snort_t <= 0.0:
		_snort_t = _rng.randf_range(6.0, 22.0) * (0.7 if speed > GALLOP_FROM else 1.0)
		var nicker: bool = speed < TROT_FROM and _rng.randf() < 0.18
		_play(str((NICKER if nicker else SNORT)[_rng.randi_range(0, (NICKER if nicker else SNORT).size() - 1)]),
			_rng.randf_range(-13.0, -7.0), _rng.randf_range(0.9, 1.08))
		calls += 1
	if speed >= MOVING:
		_tack_t -= delta
		if _tack_t <= 0.0:
			_tack_t = _rng.randf_range(1.8, 6.5)
			_play(str(TACK[_rng.randi_range(0, TACK.size() - 1)]), _rng.randf_range(-19.0, -13.0), _rng.randf_range(0.92, 1.08))


func _play(id: String, db: float, pitch: float) -> void:
	var s: AudioStream = stream(id)
	if s == null or _voices.is_empty():
		return
	var p: Node = _voices[_next_voice]
	_next_voice = (_next_voice + 1) % _voices.size()
	p.set("stream", s)
	p.set("volume_db", db + level_db)
	p.set("pitch_scale", pitch)
	p.call("play")


## Silent at once (the room is parked or left).
func silence() -> void:
	_queue.clear()
	for p in _voices:
		if p.call("is_playing"):
			p.call("stop")


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED or what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_PAUSED:
		silence()
