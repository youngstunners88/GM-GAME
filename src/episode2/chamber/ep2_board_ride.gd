class_name Ep2BoardRide
extends Node3D
## Lil Blunt on Rich's trail board: pushing, rolling, its two sounds and what he shouts on the way. The ridge and Logan's Lake each
## own one and hand the ride over with `carry` and `resume`, so he never leaves the board between the ridge top and the shore.
## The room answers `floor_at(p)`, `board_to_go(p)` (metres left to Logan's shore) and `plank_steps_at(p)`.

const BOARD := preload("res://src/episode2/actors/ep2_trail_board.gd")
const CRUISE := 10.5
const FLAT_OUT := 15.0
const HILL_TOP := 19.0                     # m/s, the long drop off the top of the ridge
const HILL_GRADE := -0.11                  # steeper down than this she runs away with him
const STEEP := 0.17                        # the grade at which his feet go fastest
const GENTLE := 0.2                        # steeper up than this he lets her roll
const KICK_FLAT := 1.25                    # seconds between kicks on the flat
const KICK_HILL := 0.45                    # ... and flat out down the steepest hill
const KICK_S := 0.7
const GLIDE := 7.0                         # m/s she settles to over plank steps
const BRAKE := 5.0                         # m/s2, rolling out at the shore
const STOP_R := 0.35
const LINE_GAP := 0.3
## What he says, recorded in his own voice.
const HIS := {
	"river_lb_board_thanks": "Aww, thank you, Rich! She's a beauty, gold trim and all!",
	"river_lb_board_home": "Whoa-ho! This feels just like home on Uranus. We rode all day back there!",
	"river_lb_board_best": "Skateboarding is the best thing ever!",
	"river_lb_board_wind": "Ahh, feel that wind!",
	"river_lb_board_free": "No reins, no saddle. Just free!",
	"river_lb_board_smooth": "Man, she rolls so smooth!",
	"river_lb_board_hill": "Yeahhh! Here comes the steep one! Faster, faster! Uranus style!",
	"river_lb_board_fly": "Woo-hoo! Ha ha! I'm flying! Nothing in the whole galaxy beats this!",
	"river_lb_board_fast": "So fast! So fast! Yeehaw!",
	"river_lb_board_again": "Best ride of my life!",
}
## Where on the way each riding line comes: [metres still to go, line].
const ON_THE_WAY: Array = [[444.0, "river_lb_board_home"], [355.0, "river_lb_board_best"], [305.0, "river_lb_board_wind"],
	[260.0, "river_lb_board_free"], [222.0, "river_lb_board_smooth"], [180.0, "river_lb_board_hill"], [115.0, "river_lb_board_fly"],
	[48.0, "river_lb_board_fast"], [18.0, "river_lb_board_again"]]

var room = null
var board: Ep2TrailBoard = null
var mounted: bool = false
var v: float = 0.0                         # m/s under the wheels
var kicks: int = 0
var said: Dictionary = {}                  # the HIS lines already spoken or waiting
var kick_every: float = KICK_FLAT          # seconds between kicks at this speed on this ground

var _kick_t: float = KICK_FLAT
var _kicking: bool = false
var _kick_sound: AudioStreamPlayer = null
var _roll: AudioStreamPlayer = null
var _queue: Array = []                     # [seconds still to wait, line id]
var _quiet_in: float = 0.0                 # seconds until the line in the air is done
var _glance: float = -1.0
var _glance_from: float = 0.0
var _glance_set: float = 0.0
var _last: Vector3 = Vector3.ZERO


func build(for_room: Node3D) -> void:
	room = for_room
	name = "BoardRide"
	board = BOARD.new()
	add_child(board)
	board.build()
	_kick_sound = _player("board_kick.wav")
	_kick_sound.max_polyphony = 2
	_kick_sound.volume_db = 4.0
	_roll = _player("board_roll_loop.ogg")


func reset() -> void:
	mounted = false
	v = 0.0
	kicks = 0
	said = {}
	_queue = []
	_quiet_in = 0.0
	_kick_t = KICK_FLAT
	_kicking = false
	_glance = -1.0
	hush()


## The ride as it stands, for the next room; positions are moved by `offset` into that room's ground.
func carry(offset: Vector3) -> Dictionary:
	return {"mounted": mounted, "speed": v, "at": board.position - offset, "yaw": board.rotation.y, "kick_t": _kick_t, "kicks": kicks,
		"said": said.duplicate(), "queue": _queue.duplicate(true), "quiet_in": _quiet_in, "eye": room.eye_height}


func resume(ride: Dictionary) -> void:
	reset()
	mounted = bool(ride.get("mounted", false))
	v = float(ride.get("speed", 0.0))
	board.position = ride.get("at", Vector3.ZERO)
	board.rotation = Vector3(0.0, float(ride.get("yaw", 0.0)), 0.0)
	_kick_t = float(ride.get("kick_t", KICK_FLAT))
	kicks = int(ride.get("kicks", 0))
	said = (ride.get("said", {}) as Dictionary).duplicate()
	_queue = (ride.get("queue", []) as Array).duplicate(true)
	_quiet_in = float(ride.get("quiet_in", 0.0))
	_last = room._player_pos
	if mounted:
		room._player_yaw = board.rotation.y
		room.eye_height = float(ride.get("eye", room.eye_height))


func hop_on() -> void:
	mounted = true
	v = 0.0
	_kick_t = KICK_FLAT
	_last = room._player_pos
	room._player_yaw = board.rotation.y
	_glance = 0.0
	_glance_from = room._look_pitch
	_glance_set = room._look_pitch


func hop_off() -> void:
	mounted = false
	v = 0.0
	_kicking = false
	hush()


## Stopped where he is, still standing on the board.
func hop_still() -> void:
	v = 0.0
	_kicking = false
	hush()


func hush() -> void:
	if _roll != null:
		_roll.stop()


func rolling() -> bool:
	return _roll != null and _roll.playing


func tick(delta: float) -> void:
	_tick_lines(delta)
	if mounted:
		_tick_ride(delta)
	else:
		hush()


# --- riding -------------------------------------------------------------------------------------------------------------

func _tick_ride(delta: float) -> void:
	var p: Vector3 = room._player_pos
	var gone: float = Vector2(p.x - _last.x, p.z - _last.z).length()
	_last = p
	var fwd := Vector3(sin(room._player_yaw), 0, cos(room._player_yaw))
	var grade: float = (room.floor_at(p + fwd * 2.0) - room.floor_at(p - fwd * 2.0)) / 4.0
	var to_go: float = room.board_to_go(p)
	var downhill: bool = grade < HILL_GRADE
	var top: float = HILL_TOP if downhill else (FLAT_OUT if room._run_input else CRUISE)
	top = minf(top, sqrt(2.0 * BRAKE * maxf(0.0, to_go - STOP_R * 0.5)))
	var planks: bool = room.plank_steps_at(p)
	var may_kick: bool = room._moving and top > 5.0 and grade < GENTLE and not planks
	_tick_kick(delta, may_kick, grade, p + fwd * maxf(v, 4.0) * KICK_S)
	var long: float = minf(KICK_S, kick_every * 0.8)
	var k: float = clampf(_kick_t / long, 0.0, 1.0)
	var shoving: bool = _kicking and k > 0.2 and k < 0.8
	if not room._moving:
		v = move_toward(v, 0.0, delta * 16.0)
	elif v > top:
		v = move_toward(v, top, delta * 14.0)
	elif planks or grade >= GENTLE:
		v = move_toward(v, minf(top, GLIDE), delta * (1.5 if v > GLIDE else 4.0))
	elif downhill:
		v = move_toward(v, top, delta * 7.0)
	elif shoving:
		v = move_toward(v, top, delta * 12.0)
	else:
		v = move_toward(v, top * 0.82, delta * (2.0 if v > top * 0.82 else 4.0))      # coasting between kicks
	var pitch: float = -atan2(clampf(room.floor_at(p + fwd * 0.4) - room.floor_at(p - fwd * 0.4), -0.5, 0.5), 0.8)
	board.rotation = Vector3(lerp_angle(board.rotation.x, pitch, clampf(delta * 12.0, 0.0, 1.0)), room._player_yaw, 0.0)
	board.position = Vector3(p.x, room._ground_y, p.z) + fwd * 0.12
	board.roll(gone)
	var dip: float = 0.06 * sin(PI * k) if _kicking else 0.0
	room.eye_height = move_toward(room.eye_height, room.FPS_EYE_HEIGHT + BOARD.DECK_Y - 0.14 - dip, delta * 1.6)
	for row in ON_THE_WAY:
		if to_go <= float(row[0]) and v > 3.0:
			speak(str(row[1]))
	_tick_glance(delta)
	_tick_roll(gone / maxf(delta, 0.001))


## He kicks along on flat and gentle ground and quicker the faster she runs downhill; never on plank steps, nor just before them.
func _tick_kick(delta: float, may_kick: bool, grade: float, ahead: Vector3) -> void:
	_kick_t += delta
	kick_every = lerpf(KICK_FLAT, KICK_HILL, clampf(-grade / STEEP, 0.0, 1.0) * clampf(v / HILL_TOP, 0.0, 1.0))
	if not may_kick:
		_kicking = false
	elif _kick_t >= kick_every and not room.plank_steps_at(ahead):
		_kick_t = 0.0
		_kicking = true
		kicks += 1
		if _kick_sound.stream != null and is_inside_tree():
			_kick_sound.play()


func _player(file: String) -> AudioStreamPlayer:
	var out := AudioStreamPlayer.new()
	out.bus = "SFX"
	var path: String = "res://src/episode2/extras/audio/town/" + file
	if ResourceLoader.exists(path):
		var stream: AudioStream = (load(path) as AudioStream).duplicate()
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		out.stream = stream
	add_child(out)
	return out


## The wheels: louder and higher the faster she rolls.
func _tick_roll(speed: float) -> void:
	if _roll.stream == null:
		return
	if speed < 0.3:
		_roll.stop()
		return
	if not _roll.playing and is_inside_tree():
		_roll.play()
	var k: float = clampf(speed / HILL_TOP, 0.0, 1.0)
	_roll.volume_db = lerpf(-8.0, 5.0, sqrt(k))
	_roll.pitch_scale = lerpf(0.8, 1.6, k)


## Stepping on, he looks down at the board and up again; any look of the player's own ends it.
func _tick_glance(delta: float) -> void:
	if _glance < 0.0:
		return
	if absf(room._look_pitch - _glance_set) > 0.002 or _glance >= 1.5:
		_glance = -1.0
		return
	_glance += delta
	var k: float = smoothstep(0.0, 0.45, _glance) - smoothstep(0.85, 1.5, _glance)
	_glance_set = lerpf(_glance_from, -1.05, k)
	room._look_pitch = _glance_set


# --- his lines ----------------------------------------------------------------------------------------------------------

## One of his lines, once, when the air is free and not before `after` seconds from now.
func speak(id: String, after: float = 0.0) -> void:
	if not said.has(id):
		said[id] = true
		_queue.append([after, id])


## Somebody else is talking for `seconds`: his next line waits.
func hold_lines(seconds: float) -> void:
	_quiet_in = maxf(_quiet_in, seconds)


func is_talking() -> bool:
	return _quiet_in > 0.0 or not _queue.is_empty()


func _tick_lines(delta: float) -> void:
	_quiet_in = maxf(0.0, _quiet_in - delta)
	for row in _queue:
		row[0] = float(row[0]) - delta
	if _quiet_in > 0.0 or _queue.is_empty() or float(_queue[0][0]) > 0.0:
		return
	var id: String = _queue.pop_front()[1]
	var line: String = "LIL BLUNT: " + str(HIS[id])
	if room._hud != null:
		room._hud.speech(line, Ep2Speech.pace(id, line), Ep2Speech.voiced(id))
	if Ep2Speech.voiced(id):
		room._speak(id)
	_quiet_in = Ep2TownVoiceBank.seconds(id, Ep2Speech.pace(id, line)) + LINE_GAP
