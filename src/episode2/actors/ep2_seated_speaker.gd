class_name Ep2SeatedSpeaker
extends RefCounted
## A man who sits on his chair, stands up the moment he speaks, and sits down again once he has said all he has to say.
## His voice never waits for his body. Ep2SeatPose makes the clips; the chamber calls tick() every step and speak() with every line of his.

enum Seat { SEATED, RISING, STANDING, LOWERING, AWAY }

const QUIET_S := 0.8                              # this long after his last word he sits
const WATCH_R := 7.0                              # seated, his head follows Lil Blunt this near

var folk: Ep2TownFolk = null
var state: int = Seat.SEATED
var gesture: Ep2NpcGesture = null
var square: Vector3 = Vector3.ZERO                # a point straight ahead of his chair
var rises: int = 0                                # test evidence: one of each per run of lines
var sits: int = 0
var _t: float = 0.0
var _talk: float = 0.0                            # seconds of speech left, plus QUIET_S
var _then: Callable = Callable()


## False when his rig cannot sit (the fallback statue): he stays standing and none of this runs.
func setup(who: Ep2TownFolk, ahead: Vector3) -> bool:
	if who == null or not who.has_clips() or not Ep2SeatPose.install(who):
		return false
	folk = who
	square = ahead
	folk.face_point(square)
	folk.rotation.y = folk.facing
	_hold("SitIdle", 0.0)
	folk.anim_player().advance(0.001)                # seated from the first frame anyone sees
	return true


func speak(seconds: float) -> void:
	_talk = maxf(_talk, seconds + QUIET_S)
	if state == Seat.SEATED:
		_rise(0.0)
	elif state == Seat.LOWERING:
		_rise(_way_down())


## Get up (if he is down) and then do `then`: run, walk, kneel. The seat lets go of him until arrive().
func leave(then: Callable) -> void:
	if state == Seat.STANDING or state == Seat.AWAY:
		_go(then)
		return
	_then = then
	if state == Seat.SEATED:
		_rise(0.0)
	elif state == Seat.LOWERING:
		_rise(_way_down())


## Back at his mark in front of the chair.
func arrive() -> void:
	state = Seat.STANDING
	_talk = 0.0
	folk.face_point(square)


func is_away() -> bool:
	return state == Seat.AWAY


func tick(delta: float, look_at: Vector3) -> void:
	if state == Seat.AWAY:
		return
	_t += delta
	_talk = maxf(0.0, _talk - delta)
	if gesture != null:
		gesture.watch = look_at if state != Seat.STANDING and look_at.distance_to(folk.global_position) < WATCH_R else Vector3.INF
	match state:
		Seat.RISING:
			if _t >= Ep2SeatPose.MOVE_S:
				state = Seat.STANDING
				_hold("Idle", 0.25)
				if _then.is_valid():
					_go(_then)
		Seat.STANDING:
			if _talk > 0.0:
				folk.face_point(look_at)
			elif gesture == null or gesture.drawn() == "":
				folk.face_point(square)
				if absf(wrapf(folk.rotation.y - folk.facing, -PI, PI)) < 0.05:
					state = Seat.LOWERING
					_t = 0.0
					sits += 1
					_hold("SitDown", 0.2)
		Seat.LOWERING:
			if _t >= Ep2SeatPose.MOVE_S:
				state = Seat.SEATED
				_hold("SitIdle", 0.25)


## Where in StandUp a man part way down is: the motion is the same, played the other way.
func _way_down() -> float:
	return clampf(Ep2SeatPose.MOVE_S - folk.anim_player().current_animation_position, 0.0, Ep2SeatPose.MOVE_S)


func _go(then: Callable) -> void:
	_then = Callable()
	state = Seat.AWAY
	if gesture != null:
		gesture.watch = Vector3.INF
	then.call()


## Up from `from` seconds into the motion (a man still on his way down turns round where he is).
func _rise(from: float) -> void:
	var down: bool = state == Seat.LOWERING
	state = Seat.RISING
	_t = from
	if not down:
		rises += 1
	_hold("StandUp", 0.0 if down else 0.12)
	folk.anim_player().seek(from, true)


func _hold(clip: String, blend: float) -> void:
	var keep: float = folk.clip_blend
	folk.clip_blend = blend
	folk.hold_clip(clip)
	folk.clip_blend = keep
