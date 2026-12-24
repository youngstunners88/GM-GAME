extends RefCounted
## Men talking or arguing where they stand. One has the floor at a time, for as long as he has something to say; a hot argument has him cut
## off. Every turn picks its own gesture, never the one just used, so no two rows run the same.

const HOT := ["jab", "palms", "count", "wave", "chest", "point", "point"]
const CALM := ["none", "palms", "count", "point", "none", "chest"]
const HEARS := ["still", "hips", "still", "shake", "nod"]

var men: Array = []                      # crew_man bodies
var topic: String = ""
var about := Vector3.INF                 # the thing they keep pointing at
var hot: bool = false
var turns: int = 6
var turn: int = 0
var on: int = 0                          # whose turn it is
var over: bool = false
var paused: bool = false
var t: float = 0.0
var _left: float = 0.0
var _say: String = "none"
var _hear: Dictionary = {}
var _rng: RandomNumberGenerator = null
var lines: Array = []                    # what they say, turn by turn (yard_voice ids); empty: only their hands talk
var voice: RefCounted = null


func open(rng: RandomNumberGenerator, who: Array, what: String, thing: Vector3, angry: bool) -> void:
	_rng = rng
	men = who
	topic = what
	about = thing
	hot = angry
	turns = rng.randi_range(5, 9) if angry else rng.randi_range(3, 6)
	if voice != null:
		lines = voice.pick(what, who, rng)
	if not lines.is_empty():
		turns = lines.size()
	on = 0
	_next()


## How heated it is now: it climbs, breaks, and cools before they part.
func heat() -> float:
	return sin(clampf((turn + 0.5) / float(turns), 0.0, 1.0) * PI) if hot else 0.0


func step(delta: float) -> void:
	if over or paused:
		return
	t += delta
	_left -= delta
	if _left <= 0.0:
		turn += 1
		if turn >= turns:
			close()
			return
		on = turn % men.size() if not lines.is_empty() else (on + (1 if men.size() < 3 or _rng.randf() < 0.6 else 2)) % men.size()
		_next()


func close() -> void:
	over = true
	for m in men:
		if voice != null:
			voice.hush(m)
		m.release()
		m.look = 0.0
		m.nod = 0.0


func _next() -> void:
	var kinds: Array = HOT if hot else CALM
	var was: String = _say
	while _say == was or (_say == "point" and about == Vector3.INF):
		_say = kinds[_rng.randi() % kinds.size()]
	_left = lerpf(_rng.randf_range(2.2, 4.0), _rng.randf_range(1.0, 1.9), heat())
	if not lines.is_empty():                                         # his turn lasts as long as his line
		_left = voice.say(men[on], lines[turn])
	for i in men.size():
		_hear[i] = HEARS[_rng.randi() % HEARS.size()]


## One man's part this frame. It does nothing for a man outside the talk.
func act(m: Node3D, delta: float) -> void:
	var i: int = men.find(m)
	if i < 0 or over:
		return
	var to: Vector3 = (men[on] if i != on else men[(on + 1) % men.size()]).global_position
	m.speed = 0.0
	if m.turn_to(m.yaw_to(to), delta) > 0.35:
		m.release()
		m.stride(0.0)
		return
	if paused or i != on:
		_listen(m, str(_hear.get(i, "still")))
	else:
		_speak(m, to)


func _speak(m: Node3D, to: Vector3) -> void:
	m.play("Talk", 1.0 + 0.35 * heat())
	m.look = 0.0
	m.nod = 0.08 * sin(t * 5.0) * (0.5 + heat())
	var dir: Vector3 = ((to - m.global_position) * Vector3(1, 0, 1)).normalized()
	var beat: float = sin(t * (6.0 + 5.0 * heat()))
	match _say:
		"jab":
			m.reach("Right", m.global_position + dir * (0.52 + 0.07 * beat) + Vector3.UP * 1.30, 1.0, 0.7, Vector3.ZERO, Vector3.DOWN)
			_drop(m, "Left")
		"point":
			var from: Vector3 = m.global_transform * Vector3(-0.18, 1.36, 0.0)
			m.reach("Right", from + (about - from).normalized() * (0.55 + 0.03 * beat), 1.0, 0.7, Vector3.ZERO, Vector3.DOWN)
			_drop(m, "Left")
		"palms":
			for side in [1.0, -1.0]:
				m.reach("Left" if side > 0.0 else "Right", m.global_transform * Vector3(0.33 * side, 1.12 + 0.03 * beat, 0.36), 1.0, 0.12, Vector3.ZERO, Vector3.UP)
		"count":
			m.reach("Left", m.global_transform * Vector3(0.08, 1.06, 0.34), 1.0, 0.1, Vector3.ZERO, Vector3.UP)
			m.reach("Right", m.global_transform * Vector3(-0.02, 1.15 + 0.05 * absf(beat), 0.35), 1.0, 0.6, Vector3.ZERO, Vector3.DOWN)
		"wave":
			m.reach("Right", m.global_transform * Vector3(-0.42 - 0.12 * beat, 1.26, 0.34), 1.0, 0.1, Vector3.ZERO, Vector3.DOWN)
			_drop(m, "Left")
		"chest":
			m.reach("Right", m.global_transform * Vector3(0.02, 1.25 + 0.015 * beat, 0.19), 1.0, 0.2, Vector3.ZERO, -m.global_basis.z)
			_drop(m, "Left")
		_:
			m.release()


func _listen(m: Node3D, how: String) -> void:
	m.play("Observe")
	m.look = 0.20 * sin(t * 7.0) if how == "shake" else 0.0
	m.nod = 0.12 * maxf(0.0, sin(t * 4.0)) if how == "nod" else 0.0
	if how == "hips":
		for side in [1.0, -1.0]:
			m.reach("Left" if side > 0.0 else "Right", m.global_transform * Vector3(0.21 * side, 0.98, 0.05), 1.0, 0.35)
	else:
		m.release()


func _drop(m: Node3D, side: String) -> void:
	m.reach(side, m.hand(side), 0.0)
