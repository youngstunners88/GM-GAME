class_name Ep2Stride
extends Node
## Lil Blunt's own feet and breath in the walkable rooms: one footfall per step at the pace he is really moving (a run is quicker, heavier and
## louder than a walk, on leaf, dirt, wood or stone), panting that builds the longer he runs and eases as he recovers, a tired
## remark on a very long run and a sigh when he stops. The room calls `step()` once a tick and speaks the line it returns.

const DIR := "res://src/episode2/extras/audio/stride/"
const TAKES := 6                            # recordings per surface and gait, and per breath
const RUN_FROM := 4.0                       # m/s with Shift held: below this (aiming, limping) it is not a run
const CREEP_BELOW := 1.8                    # m/s: an aimed creep lands softly
const TELEPORT := 14.0                      # m/s: a placement, not a stride
const AIR_M := 0.3
const WALK_DB := -3.0
const RUN_DB := -4.0

const LIGHT_AT := 12.0                      # seconds of running before he is heard breathing
const HEAVY_AT := 24.0                      # ...before he is properly panting
const TIRED_AT := 36.0                      # ...before he says something about it
const SPENT := 50.0                         # the most tired he gets
const EASED := 4.0                          # panting fades out once he has recovered to here
const RECOVER_WALK := 1.2                   # seconds of running shed per second of walking
const RECOVER_STAND := 2.4
const REMARK_GAP := 50.0                    # seconds between two spoken lines about the running
const STOPPED_FOR := 0.7                    # standing this long is stopping, not a change of direction

const TIRED := ["tired_1", "tired_2", "tired_3", "tired_4", "tired_5", "tired_6"]
const REST := ["rest_1", "rest_2", "rest_3", "rest_4"]
const SIGH := ["sigh_1", "sigh_2"]

## Shared by every room, so a doorway neither rests him nor restarts the lines.
static var effort: float = 0.0
static var _remark_cd: float = 0.0
static var _pick := RunnerVoice.Pick.new()
static var _stamp_ms: int = -1

## Counts for tests.
var steps: int = 0
var run_steps: int = 0
var breaths: int = 0
var landings: int = 0
var last_step: String = ""
var last_breath: String = ""
var running: bool = false
var panting: bool = false

var _rng := RandomNumberGenerator.new()
var _feet: Array[AudioStreamPlayer] = []
var _lungs: Array[AudioStreamPlayer] = []
var _next_foot: int = 0
var _next_lung: int = 0
var _prev: Vector3 = Vector3.INF
var _to_fall: float = 0.4                  # part of a step still to go before the next foot lands
var _airborne: bool = false
var _breath_in: float = 0.0
var _still: float = 0.0
var _peak: float = 0.0                      # the most tired he got since he last stopped
var _own_line: float = 0.0
var _last_take: Dictionary = {}


## Fresh legs and lungs (a new attempt after a fall).
static func rest_fully() -> void:
	effort = 0.0


static func stream(id: String) -> AudioStream:
	var path: String = DIR + id + ".wav"
	return load(path) as AudioStream if ResourceLoader.exists(path) else null


## Seconds between two footfalls at `speed`: about 0.6 at a sneak, 0.5 at a walk, 0.33 at a run.
static func step_seconds(speed: float) -> float:
	return clampf(0.68 - 0.085 * (speed - 1.5), 0.28, 0.75)


func _ready() -> void:
	_rng.randomize()
	for i in 3:
		_feet.append(_player("Foot%d" % i))
	for i in 2:
		_lungs.append(_player("Lung%d" % i))


func _player(called: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.name = called
	p.bus = "SFX"
	add_child(p)
	return p


## One tick. `feet` is where he stands, `height` how far they are above the ground, `on_foot` whether his own legs carry him,
## `awake` whether he is heard at all (false while he is down), `may_talk` whether nobody else has the floor, `calm` whether he can
## afford to stop and sigh. Returns the id of a line to speak now, or "".
func step(delta: float, feet: Vector3, height: float, on_foot: bool, run_held: bool, surface: String, awake: bool = true,
		may_talk: bool = true, calm: bool = true) -> String:
	_catch_up()
	var speed: float = 0.0
	if _prev != Vector3.INF and delta > 0.0:
		speed = Vector2(feet.x - _prev.x, feet.z - _prev.z).length() / delta
		if speed > TELEPORT:
			speed = 0.0
	_prev = feet
	if not on_foot:
		speed = 0.0
	running = run_held and speed >= RUN_FROM
	_tick_feet(delta, speed, height, on_foot, surface)
	_tick_effort(delta, speed)
	_own_line = maxf(0.0, _own_line - delta)
	_remark_cd = maxf(0.0, _remark_cd - delta)
	if not awake:
		panting = false
		return ""
	_tick_breath(delta)
	return _remark(delta, speed, on_foot, may_talk, calm)


## Time spent where no room ticks (a film, a menu) rests him too.
func _catch_up() -> void:
	var now: int = Time.get_ticks_msec()
	if _stamp_ms >= 0:
		var away: float = float(now - _stamp_ms) / 1000.0 - 1.0
		if away > 0.0:
			effort = maxf(0.0, effort - away * RECOVER_STAND)
	_stamp_ms = now


func _tick_feet(delta: float, speed: float, height: float, on_foot: bool, surface: String) -> void:
	if not on_foot:
		_airborne = false
		return
	if height > AIR_M:
		_airborne = true
		return
	if _airborne:
		if height > 0.06:
			return
		_airborne = false
		landings += 1
		_to_fall = 0.6
		_fall(surface, true, RUN_DB + 2.0)
		return
	if speed < 0.4:
		_to_fall = 0.35      # the first foot comes down soon after he sets off
		return
	_to_fall -= delta / step_seconds(speed)
	if _to_fall > 0.0:
		return
	_to_fall += _rng.randf_range(0.94, 1.06)
	steps += 1
	if running:
		run_steps += 1
	_fall(surface, running, RUN_DB if running else (WALK_DB - 7.0 if speed < CREEP_BELOW else WALK_DB))


func _fall(surface: String, heavy: bool, db: float) -> void:
	last_step = _take("step_%s_%s" % [surface, "run" if heavy else "walk"])
	_play(_feet[_next_foot], last_step, db + _rng.randf_range(-1.5, 1.0) - (5.0 if _voice_playing() else 0.0), _rng.randf_range(0.94, 1.06))
	_next_foot = (_next_foot + 1) % _feet.size()


func _tick_effort(delta: float, speed: float) -> void:
	if running:
		effort = minf(SPENT, effort + delta)
		_peak = maxf(_peak, effort)
	else:
		effort = maxf(0.0, effort - delta * (RECOVER_WALK if speed > 0.4 else RECOVER_STAND))


func _tick_breath(delta: float) -> void:
	if effort >= LIGHT_AT:
		panting = true
	elif effort <= EASED:
		panting = false
	_breath_in -= delta
	if not panting or _own_line > 0.0 or _breath_in > 0.0:
		return
	var k: float = clampf(inverse_lerp(EASED, TIRED_AT, effort), 0.0, 1.0)
	_breath_in = lerpf(1.25, 0.56, k) * _rng.randf_range(0.92, 1.1)
	last_breath = _take("pant_heavy" if effort >= HEAVY_AT else "pant_light")
	breaths += 1
	_play(_lungs[_next_lung], last_breath, lerpf(-13.0, -2.0, k) + _rng.randf_range(-1.5, 0.5) - (9.0 if _voice_playing() else 0.0),
		_rng.randf_range(0.96, 1.04))
	_next_lung = (_next_lung + 1) % _lungs.size()


func _remark(delta: float, speed: float, on_foot: bool, may_talk: bool, calm: bool) -> String:
	_still = _still + delta if speed < 0.4 else 0.0
	if not on_foot:
		_peak = 0.0
		return ""
	may_talk = may_talk and _own_line <= 0.0 and not _voice_playing()
	if running:
		if effort >= TIRED_AT and _remark_cd <= 0.0 and may_talk:
			_remark_cd = REMARK_GAP
			return _line(TIRED)
		return ""
	if _still >= STOPPED_FOR and _peak >= HEAVY_AT and may_talk and calm:
		var words: bool = _peak >= TIRED_AT and _remark_cd <= 0.0
		_peak = 0.0
		if words:
			_remark_cd = REMARK_GAP
		return _line(REST if words else SIGH)
	if effort <= EASED:
		_peak = 0.0
	return ""


func _line(pool: Array) -> String:
	var id: String = _pick.next(str(pool[0]).get_slice("_", 0), pool)
	var s: AudioStream = stream(id)
	if s == null:
		return ""
	_own_line = s.get_length() + 0.2
	for p in _lungs:
		p.stop()
	return id


## A recording of `kind`, never the one just heard.
func _take(kind: String) -> String:
	var last: int = int(_last_take.get(kind, 0))
	var i: int = _rng.randi_range(1, TAKES - 1)
	if i >= last and last > 0:
		i += 1
	_last_take[kind] = i
	return "%s_%d" % [kind, i]


func _voice_playing() -> bool:
	var am: Node = get_node_or_null("/root/AudioManager")
	return am != null and am.is_voice_playing()


func _play(p: AudioStreamPlayer, id: String, db: float, pitch: float) -> void:
	var s: AudioStream = stream(id)
	if s == null:
		return
	p.stream = s
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()


## Quiet at once: the room is parked, paused or left.
func silence() -> void:
	for p in _feet + _lungs:
		p.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED or what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_PAUSED:
		silence()
