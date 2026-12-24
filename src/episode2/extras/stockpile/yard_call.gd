extends RefCounted
## The shouts that pass the work from one man to the next, and the arm and the look that go with them. A signal only borrows a right hand
## that has nothing in it.

const CARRY := {"unit": 12.0, "far": 36.0, "db": 1.0, "reach": 24.0}
const GAP := 2.6                         # s between two shouts in the yard
const LOOK_RATE := 3.2
const LOOK_MAX := 1.0

var voice: RefCounted = null
var hands: Node = null
var made: Array = []                     # topics signalled, oldest first
var _quiet_t: float = 0.0
var _on: Dictionary = {}                 # man -> {t, sign, at: Callable}
var _look: Dictionary = {}               # man -> the look we have given him
var _arm: Dictionary = {}                # man -> the point we have put his right hand on
var _last: Dictionary = {}


func setup(p_voice: RefCounted, p_hands: Node) -> void:
	voice = p_voice
	hands = p_hands


func clear() -> void:
	for m in _look:
		m.look = 0.0
	_on.clear()
	_look.clear()
	_arm.clear()


func step(delta: float) -> void:
	_quiet_t = maxf(0.0, _quiet_t - delta)


## `m` tells the next man his turn has come. `at` gives the point he looks and waves at.
func pass_on(m: Node3D, topic: String, sign_: String, at: Callable) -> void:
	made.append(topic)
	if made.size() > 200:
		made.pop_front()
	signal_to(m, sign_, at, 2.0)
	if _quiet_t > 0.0 or hands.talks.any(func(s) -> bool: return not s.over and not s.lines.is_empty()):
		return
	var takes: int = 0
	while Ep2TownVoiceBank.LINES.has("yard_call_%s_%d" % [topic, takes]):
		takes += 1
	if takes == 0:
		return
	var v: int = (int(_last.get(topic, -1)) + 1) % takes
	_last[topic] = v
	_quiet_t = voice.say(m, "yard_call_%s_%d" % [topic, v], CARRY) + GAP


## He speaks to Lil Blunt: the work's own shouts wait. Returns how long the line takes, 0 when he has no such line.
func tell(m: Node3D, id: String) -> float:
	voice.hush(m)
	var s: float = voice.say(m, id, CARRY)
	_quiet_t = maxf(_quiet_t, s + 0.8)
	return s


func signal_to(m: Node3D, sign_: String, at: Callable, seconds: float) -> void:
	_on[m] = {"t": seconds, "sign": sign_, "at": at, "beat": 0.0}


## Called after a man's own work has posed him and before the pose is drawn. `free` false: he is talking or on his guard.
func touch(m: Node3D, free: bool, delta: float) -> void:
	var s: Dictionary = _on.get(m, {})
	if not s.is_empty():
		s.t -= delta
		s.beat += delta
		if s.t <= 0.0 or not free:
			_on.erase(m)
			s = {}
	if not free:
		_look.erase(m)
		_arm.erase(m)
		return
	if s.is_empty():
		_settle(m, delta)
		return
	var to: Vector3 = s.at.call()
	_look[m] = move_toward(float(_look.get(m, m.look)), clampf(wrapf(m.yaw_to(to) - m.rotation.y, -PI, PI), -LOOK_MAX, LOOK_MAX), delta * LOOK_RATE)
	m.look = _look[m]
	if s.sign == "" or not _hand_free(m):
		return
	var p: Vector3 = m.global_transform * _hand_at(s.sign, s.beat)
	_arm[m] = p
	m.reach("Right", p, 1.0, 0.1, Vector3.ZERO, Vector3.UP if s.sign == "come" else m.global_basis.z)


## Head and arm go back to his work.
func _settle(m: Node3D, delta: float) -> void:
	if _arm.has(m):
		if _hand_free(m):
			m.reach("Right", _arm[m], 0.0)
		_arm.erase(m)
	if _look.has(m):
		_look[m] = move_toward(float(_look[m]), 0.0, delta * LOOK_RATE)
		m.look = _look[m]
		if absf(m.look) < 0.01:
			m.look = 0.0
			_look.erase(m)


func _hand_free(m: Node3D) -> bool:
	return m.wants("Right") <= 0.0 or _arm.has(m) and m.wanted_at("Right").is_equal_approx(_arm[m])


## In his own frame: "come" draws them in, "go" sends them off, "stop" is a flat palm.
static func _hand_at(sign_: String, t: float) -> Vector3:
	match sign_:
		"come": return Vector3(-0.32, 1.38 + 0.06 * sin(t * 7.0), 0.40 + 0.11 * sin(t * 7.0))
		"go": return Vector3(-0.42 - 0.17 * sin(t * 6.0), 1.34, 0.34)
	return Vector3(-0.24, 1.42, 0.50 + 0.03 * sin(t * 5.0))
