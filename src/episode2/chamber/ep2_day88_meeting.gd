class_name Ep2Day88Meeting
extends Node3D
## Lil Blunt comes down from the day-88 ridge to Logan, who sits fishing on the lake: the last of the ride, Logan's words when he reaches
## him, and the board sold for 2 BTC and fished aboard with the rod. Logan keeps to his skiff until it is over.
## Logan's Lake owns one and asks it `tick`, `prompt`, `interact` and `is_open`.

const STOP := Vector3(-4.6, 0.0, 28.0)     # on the bank beside the skiff: the ride ends here
const STOP_YAW := PI
const FUNNEL_Z := 44.0                     # from here down the path draws in toward the water
const TRADE_R := 4.0
const ON_FOOT_Z := 6.0                     # on foot he has reached Logan once he is this close to level with the boat
const SIT_BACK := Vector3(-0.9, 0, 0.3)    # off the board, on the path side
const STEP_OFF_S := 0.5
const LIVED := "LOGAN: Well I'll be. You lived through the battle of the Day 88 Shipment? Your horse found the lake before you did!"
const OFFER := "LIL BLUNT: Hey Logan, want this board? Two Bitcoin and she's yours."
const DEAL := "LOGAN: Two Bitcoin? Deal. Hold still, I'll reel her in!"

enum Step { OFF, COMING, GREETING, OPEN, OFFERED, AGREED, FISHING, OVER }

var room = null                            # the LogansLakeChamber
var ride: Ep2BoardRide = null
var step: int = Step.OFF
var _released: bool = false                # he has let go of the stick since he stopped
var _off_t: float = -1.0
var _off_from: Vector3 = Vector3.ZERO


func build(for_room: Node3D) -> void:
	room = for_room
	name = "Day88Meeting"
	ride = Ep2BoardRide.new()
	add_child(ride)
	ride.build(for_room)
	ride.board.visible = false


## A fresh visit. Ridden in, the ride goes straight on; loaded from a save with the board still his, it stands by the water.
func begin() -> void:
	ride.reset()
	_released = false
	_off_t = -1.0
	_take_back()
	ride.board.visible = false
	step = Step.COMING if room.after_day88 else Step.OFF
	if step == Step.OFF:
		return
	if room.handoff.get("board_ride") is Dictionary:
		ride.resume(room.handoff["board_ride"])
		ride.board.visible = true
	elif room.armory.trail_board_owned and not room.armory.trail_board_below and not room.handoff.has("lake_player"):
		ride.board.transform = Transform3D(Basis(Vector3.UP, STOP_YAW), STOP)
		ride.board.visible = true


## The board back out of the skiff into the ride's own hands.
func _take_back() -> void:
	if ride.board.get_parent() != ride:
		ride.board.get_parent().remove_child(ride.board)
		ride.add_child(ride.board)


## Logan is on the water with the skiff built: a board he already bought lies in it.
func skiff_ready() -> void:
	if step != Step.OFF and room.armory.trail_board_traded and not room._skiff.is_fetching():
		ride.board.visible = true
		room._skiff.stow(ride.board)


func riding() -> bool:
	return ride.mounted


func arrived() -> bool:
	return step > Step.COMING


func to_go(p: Vector3) -> float:
	return maxf(0.0, p.z - STOP.z) if step == Step.COMING else 0.0


## Logan stays out on the lake while this is true.
func is_open() -> bool:
	return step != Step.OFF and step != Step.OVER


## Rolling down the path, or the rod at work: no moment for a background build to stall a frame.
func is_busy() -> bool:
	return (ride.mounted and ride.v > 0.0) or step == Step.FISHING


func speed() -> float:
	return 0.0 if arrived() else maxf(ride.v, 0.6)


## The path narrows toward the water as he rolls down to the stop.
func funnel(q: Vector3) -> Vector3:
	if ride.mounted:
		q.x = maxf(q.x, lerpf(STOP.x - 0.3, -10.9, clampf((q.z - STOP.z) / (FUNNEL_Z - STOP.z), 0.0, 1.0)))
		q.z = maxf(q.z, STOP.z)
	return q


func tick(delta: float) -> void:
	if step == Step.OFF:
		return
	ride.tick(delta)
	_tick_step_off(delta)
	if room._skiff == null or not room._skiff.ready_art:
		return
	match step:
		Step.COMING:
			if _reached() and not ride.is_talking():
				step = Step.GREETING
				ride.hop_still()
				room._skiff.rest_rod(true)
				room._say(LIVED, 7.0)
			elif _reached():
				ride.hop_still()
				room._skiff.rest_rod(true)
		Step.GREETING:
			if room._talk_t <= 0.0:
				if _board_here():
					step = Step.OPEN
				else:
					_end()
		Step.OFFERED:
			if room._talk_t <= 0.0:
				step = Step.AGREED
				room._say(DEAL, 4.0)
		Step.AGREED:
			if room._talk_t <= 0.0:
				step = Step.FISHING
				room._skiff.fetch(ride.board, Ep2LakeLandform.drawn_height)
		Step.FISHING:
			if not room._skiff.is_fetching():
				_end()
	if room._move_input.is_zero_approx():
		_released = _released or arrived()
	elif ride.mounted and _released and step == Step.OPEN:
		_step_off()


func _end() -> void:
	step = Step.OVER
	room._skiff.rest_rod(false)


func _reached() -> bool:
	var p: Vector3 = room._player_pos
	if ride.mounted:
		return p.z - STOP.z <= Ep2BoardRide.STOP_R
	return absf(p.z - Ep2LoganSkiff.FISH_SPOT.z) < ON_FOOT_Z and p.x > -11.5


func _board_here() -> bool:
	return room.armory.trail_board_owned and ride.board.visible


func can_trade() -> bool:
	return step == Step.OPEN and _board_here() and Vector2(room._player_pos.x - ride.board.position.x, room._player_pos.z - ride.board.position.z).length() < TRADE_R


func prompt() -> String:
	if not can_trade():
		return ""
	return ("E - " if TouchUi.keys_shown() else "") + "TRADE BOARD FOR 2 BTC"


func interact() -> bool:
	if not can_trade() or not room.armory.trade_trail_board():
		return false
	step = Step.OFFERED
	room._sfx("coin")
	room._hud.toast("LOGAN PAID 2 BTC", 2.4)
	room._say(OFFER, 4.0)
	if ride.mounted:
		_step_off()
	return true


## Knocked off the ride: the board ends up at the stop and waits there.
func interrupt() -> void:
	if ride.mounted:
		ride.hop_off()
		ride.board.transform = Transform3D(Basis(Vector3.UP, STOP_YAW), STOP)


func _step_off() -> void:
	ride.hop_off()
	_off_t = 0.0
	_off_from = room._player_pos


func _tick_step_off(delta: float) -> void:
	if ride.mounted or _off_t < 0.0:
		return
	_off_t += delta
	var k: float = smoothstep(0.0, 1.0, _off_t / STEP_OFF_S)
	var at: Vector3 = room._collide(_off_from + SIT_BACK * k)
	room._player_pos.x = at.x
	room._player_pos.z = at.z
	room.eye_height = lerpf(room.eye_height, room.FPS_EYE_HEIGHT, k)
	if k >= 1.0:
		_off_t = -1.0
