class_name Ep2DockRide
extends Node3D
## The way back from the day-88 dock: Rich sells his trail board by calling up to the ridge top and ties it on the rope, Lil Blunt heaves it
## up himself, one pull for each press, and the ride home starts from there. Nothing leads down from the ridge to the dock.
## The river room owns one and sends it `interact` on E.

const BOARD := preload("res://src/episode2/actors/ep2_trail_board.gd")
const BOARD_SPOT := Vector3(-0.6, 0.0, -1.7)
const BOARD_YAW := -2.3
## Where the hauled board lands on the ridge, nose down the road to the lake, and the pulley it comes up to.
const TOP_SPOT := Vector3(-22.7, 8.0, 238.6)
const TOP_YAW := -2.99
const PULLEY := Vector3(-21.4, 10.7, 240.6)
const HEAVES := 9                          # pulls from the dock to the ridge top
const TIE_SPOT := Vector3(-1.37, 0, -1.63)   # where Rich bends to the board's nose
const TIE_S := 2.2
const TIE_AT := 1.45                       # into it, the knot holds
const TIE_MOST := 12.0                     # the rope is on by now whatever became of Rich
const TIE_DROP := 0.44                     # m he goes down to the nose
const HOOK := Vector3(0, 0.345, 0.55)      # on the board: its nose ring
const ROPE_R := 5.0                        # m from the landing spot he can keep the rope in his hands
const LEAD := Vector3(-21.75, 8.62, 240.35)    # the low block on its post by the edge: the rope comes off the pulley through it to his hands,
                                           # and is made fast here while he lets it be
const LANDED_S := 0.6                      # she stands this long before he can step on
const RICH_WAY: Array = [Vector3(-7.2, 0, 3.0), Vector3(-5.2, 0, 2.95), Vector3(-3.0, 0, 0.6), Vector3(-1.7, 0, -1.1)]
const REACH := 2.1
const TOP_REACH := 9.0                     # m from the landing spot: near enough to talk down to Rich and buy
const LINES := {
	"river_rich_board": "This one's for you, Lil Blunt. Wheels like a 4x4, she'll climb that ridge and have you at Logan's Lake in no time. Two BTC and she's yours.",
	"river_rich_board_short": "Two BTC, Lil Blunt. She'll be right here when you've got it.",
	"river_rich_board_sold": "She's all yours. Mind the bends.",
}
const OFFER := "Rich's trail board is for you: 2 BTC. Wheels like a 4x4, the fast way back to Logan's Lake."

var room = null                            # the RiverCoverChamber
var ride: Ep2BoardRide = null
var haul: float = 0.0                      # 0 on the dock .. 1 landed on the ridge
var tied: bool = false
var heaves: int = 0

var _rope: Array[MeshInstance3D] = []      # pulley to the board, pulley to the low block, block to his hands, his hands to the ground
var _tie_t: float = 0.0                    # into the knot
var _tie_wait: float = 0.0                 # since it was paid for
var _in_hand: bool = false
var _pull_asked: bool = false              # the press that took the rope up is a pull too
var _left: float = 0.0                     # of the haul, still to come out of the pull in his hands
var _landed_t: float = 0.0
var _pitched: bool = false
var _way: Array = []
var board: Ep2TrailBoard:
	get: return ride.board


func build(for_room: Node3D) -> void:
	room = for_room
	name = "DockRide"
	_build_rig()
	ride = Ep2BoardRide.new()
	add_child(ride)
	ride.build(for_room)
	reset()


func reset() -> void:
	_pitched = false
	_way = []
	ride.reset()
	for r in _rope:
		r.visible = false
	tied = false
	heaves = 0
	_tie_t = 0.0
	_tie_wait = 0.0
	_in_hand = false
	_pull_asked = false
	_left = 0.0
	_landed_t = LANDED_S
	haul = 1.0 if room.armory.trail_board_owned and not room.armory.trail_board_below else 0.0
	board.visible = not room.armory.trail_board_traded
	board.transform = Transform3D(Basis(Vector3.UP, TOP_YAW), TOP_SPOT) if haul >= 1.0 else Transform3D(Basis(Vector3.UP, BOARD_YAW), room._on_dock(BOARD_SPOT))


func riding() -> bool:
	return ride.mounted


## She has gone on into the next room with him: nothing of her stays here.
func leave() -> void:
	ride.hop_off()
	board.visible = false


func is_open() -> bool:
	return room._beat == room.Beat.DONE


# --- the sale and the ride ----------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	if not is_open() or not board.visible:
		return
	_tick_rich()
	_tick_tie(delta)
	_tick_haul(delta)
	ride.tick(delta)


## Rich comes out to the board once he and Utah have put the Shipment down, and calls his offer up when Lil Blunt is on the ridge top.
func _tick_rich() -> void:
	var rich: Ep2TownFolk = room._rich
	if rich != null and room._rich_state == "gone" and haul < 1.0:
		_way = RICH_WAY.map(func(at: Vector3) -> Vector3: return room._on_dock(at))
		room._way["rich"] = _way
		room._rich_state = "sell"
	var there: bool = rich == null or (room._rich_state == "sell" and rich.position.distance_to(room._on_dock(RICH_WAY[-1])) < 0.4)
	if there and not _pitched and not room.armory.trail_board_owned and at_top() and room._hold <= 0.0:
		_pitched = true
		_say("river_rich_board")
		if room._hud != null:
			room._hud.objective = OFFER


func _say(id: String) -> void:
	var line: String = "RICH: " + str(LINES[id])
	if room._hud != null:
		room._hud.speech(line, Ep2Speech.pace(id, line), Ep2Speech.voiced(id))
	if Ep2Speech.voiced(id):
		room._speak(id)
	if room._rich != null and room._rich_state in ["sell", "gone"]:
		room._rich.play_clip("Talk")
	ride.hold_lines(Ep2TownVoiceBank.seconds(id, Ep2Speech.pace(id, line)))


# --- the knot ------------------------------------------------------------------------------------------------------------

func _hook_at() -> Vector3:
	return board.to_global(HOOK)


## Rich walks to the nose, bends down to it and ties the rope on; then he stands back. A board nobody is there to tie is ready by itself.
func _tick_tie(delta: float) -> void:
	if not room.armory.trail_board_below or (tied and _tie_t >= TIE_S):
		return
	_tie_wait += delta
	var rich: Ep2TownFolk = room._rich
	var here: bool = rich != null and rich.visible and room._rich_state in ["sell", "tie"]
	if here and room._rich_state == "sell":
		if rich.position.distance_to(room._on_dock(TIE_SPOT)) < 0.2:
			room._rich_state = "tie"
		elif (room._way["rich"] as Array).is_empty():
			room._way["rich"] = [room._on_dock(TIE_SPOT)]
	if room._rich_state == "tie" and here:
		rich.face_point(_hook_at())
		if _tie_t > 0.0 or room._facing_off(rich, _hook_at()) < 14.0:
			_tie_t = minf(TIE_S, _tie_t + delta)
		_tie_hands(rich, delta)
		if _tie_t >= TIE_S and not _hands_busy():
			room._rich_state = "sell"
			room._way["rich"] = [room._on_dock(RICH_WAY[-1])]
	elif rich == null or not rich.visible or _tie_wait > TIE_MOST:
		_tie_t = minf(TIE_S, _tie_t + delta)
	if not tied and (_tie_t >= TIE_AT or _tie_wait > TIE_MOST):
		tied = true
		if room._hud != null:
			room._hud.objective = "She's tied on. Heave your board up to the ridge by the rope."
			room._hud.toast("TIED ON · HEAVE HER UP", 2.2)
	if _tie_t > 0.0:
		_ropes()


func _tie_hands(rich: Ep2TownFolk, delta: float) -> void:
	var down: float = smoothstep(0.0, 0.6, _tie_t) * (1.0 - smoothstep(TIE_AT, TIE_S, _tie_t))
	var bend: Ep2LoadStoop = room._stoop_of(rich, "rich")
	if bend != null:
		bend.drop = TIE_DROP * down
		bend.forward = rich.global_basis.z
		bend.grip = 0.75 * down
	var side: Vector3 = rich.global_basis.x
	for hand in ["Right", "Left"]:
		var ik: Ep2ArmIK = room._carry_ik(rich, "rich" + hand, hand)
		if ik == null:
			continue
		ik.palm_local = room._palm_of(rich, "rich", hand)
		room._ease_reach(ik, 1.0 if _tie_t > 0.0 and _tie_t < TIE_AT else 0.0, delta * 2.0)
		ik.influence = 1.0 if ik.reaching else 0.0
		var work: float = sin(_tie_t * 9.0 + (0.0 if hand == "Right" else 2.2))
		ik.target_world = _hook_at() + side * (-0.05 if hand == "Right" else 0.05) + Vector3(0, 0.05 + 0.03 * work, 0)
		ik.pole_out = 0.5
		ik.pole_down = 0.6


func _hands_busy() -> bool:
	for hand in ["Right", "Left"]:
		var ik: Ep2ArmIK = room._carry_ik(room._rich, "rich" + hand, hand)
		if ik != null and ik.reaching:
			return true
	return false


# --- the haul: his own hands on the rope ------------------------------------------------------------------------------------

func hauling() -> bool:
	return _in_hand


## One press: takes the rope up, and every one after that is one pull on it.
func heave() -> bool:
	if not tied or haul >= 1.0 or not room.has_player_control() or _gap(TOP_SPOT) > ROPE_R:
		return false
	var hands: Ep2RopeHands = room._rope_hands
	if not _in_hand:
		room._set_cover(false)
		room.set_aim(false)
		_in_hand = true
		_pull_asked = true
		hands.hold()
		room._says.want("heave", 0.3, 2.0)
		return true
	if not hands.is_up() or not hands.can_pull() or haul + _left >= 0.999:
		return false
	_pull(hands)
	return true


func _pull(hands: Ep2RopeHands) -> void:
	_pull_asked = false
	hands.pull()
	heaves += 1
	_left += 1.0 / float(HEAVES)
	room._sfx("ep2_bow_creak")
	if heaves == HEAVES / 2 + 1:
		room._says.want("heave_more", 0.1, 1.2)


## The rope is made fast at the block and she hangs where she is.
func let_go(why: String = "MADE FAST · SHE HANGS WHERE SHE IS") -> void:
	if not _in_hand:
		return
	_in_hand = false
	_pull_asked = false
	room._rope_hands.let_go()
	if why != "" and room._hud != null:
		room._hud.toast(why, 1.8)


func _tick_haul(delta: float) -> void:
	_landed_t += delta
	var hands: Ep2RopeHands = room._rope_hands
	if hands != null:
		if _in_hand and (not room.has_player_control() or _gap(TOP_SPOT) > ROPE_R):
			let_go()
		hands.step(delta, room._player_pos + Vector3(0, room.eye_height, 0), room._look_yaw, room._look_pitch, LEAD)
		if _pull_asked and _in_hand and hands.is_up() and hands.can_pull():
			_pull(hands)
	if haul >= 1.0 or not tied:
		return
	var came: float = minf(_left, delta / float(HEAVES) / (Ep2RopeHands.STROKE_S * Ep2RopeHands.PULL_SHARE))
	_left -= came
	haul += came
	if heaves >= HEAVES and _left <= 0.0001:
		haul = 1.0
	_hang(haul)
	if haul >= 1.0:
		_land()
	else:
		_ropes()


func _land() -> void:
	for r in _rope:
		r.visible = false
	_landed_t = 0.0
	let_go("")
	room.armory.land_trail_board()
	room._says.want("heave_up", 0.2, 3.0)
	if room._hud != null:
		room._hud.objective = "She's up. Ride the board to Logan's Lake, or walk back along the ridge."
		room._hud.toast("SHE'S UP ON THE RIDGE", 2.2)


## Where the board is, `h` of the way up: nose-up off the rope, swaying a little, then over the edge and down on her wheels.
func _hang(h: float) -> void:
	var from: Vector3 = room._on_dock(BOARD_SPOT) + Vector3(0, 0.05 * smoothstep(0.0, 0.02, h), 0)
	var under: Vector3 = PULLEY - Vector3(0, 0.9, 0)
	var up: float = smoothstep(0.0, 0.84, h)
	var lift: float = smoothstep(0.0, 0.08, h) * (1.0 - smoothstep(0.84, 1.0, h))
	var sway: float = sin(h * 31.0) * 0.07 * (1.0 - h) * lift
	var yaw: float = lerp_angle(BOARD_YAW, TOP_YAW, smoothstep(0.0, 0.3, h))
	board.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, sway) * Basis(Vector3.RIGHT, -1.35 * lift),
		from.lerp(under, up) if h < 0.84 else under.lerp(TOP_SPOT, smoothstep(0.84, 1.0, h)))


## The line as it runs now: from her nose (or Rich's hands at the knot) over the pulley and through the low block to Lil Blunt's fists.
func _ropes() -> void:
	var nose: Vector3 = _hook_at()
	if not tied:
		nose = nose.lerp(Vector3(nose.x, PULLEY.y, nose.z).lerp(PULLEY, 0.5), 1.0 - smoothstep(0.0, 0.6, _tie_t))
	_string(_rope[0], PULLEY, nose)
	var hands: Ep2RopeHands = room._rope_hands
	var held: bool = _in_hand and hands != null and hands.is_up()
	_string(_rope[1], PULLEY, LEAD)
	_rope[2].visible = held
	_rope[3].visible = held
	if held:
		var p: Vector3 = room._player_pos
		var fist: Vector3 = hands.back_fist()
		_string(_rope[2], LEAD, fist)
		_string(_rope[3], fist, Vector3(lerpf(fist.x, p.x, 0.35), p.y + 0.02, lerpf(fist.z, p.z, 0.35)))


func _string(rope: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d: Vector3 = b - a
	if d.length() < 0.05:
		rope.visible = false
		return
	rope.visible = true
	var up: Vector3 = d.normalized()
	var side: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	rope.global_transform = Transform3D(Basis(side, up * d.length(), side.cross(up)), (a + b) * 0.5)


func _build_rig() -> void:
	var timber: Material = room._pbr("wood_dark", Color(0.34, 0.25, 0.17), 1.0)
	var rope_mat: Material = room._pbr("rope", Color(0.70, 0.58, 0.38), 0.2)
	var mast := Vector3(-23.9, 0.0, 240.6)                     # on the far side of the pulley: it never stands between the overlook and the dock
	room._cyl(0.14, 0.2, 10.6, mast + Vector3(0, 5.6, 0), timber, self, 10).name = "HaulMast"
	var reach: float = PULLEY.x - mast.x
	var arm: MeshInstance3D = room._cyl(0.09, 0.11, reach + 0.3, Vector3(PULLEY.x - reach * 0.5, PULLEY.y + 0.14, PULLEY.z), timber, self, 8)
	arm.rotation.z = PI * 0.5
	var wheel: MeshInstance3D = room._cyl(0.13, 0.13, 0.07, PULLEY, room._pbr("iron_painted", Color(0.18, 0.17, 0.17), 0.4), self, 14)
	wheel.rotation.z = PI * 0.5
	room._cyl(0.07, 0.09, 1.0, Vector3(LEAD.x, LEAD.y - 0.42, LEAD.z + 0.09), timber, self, 8)
	var low: MeshInstance3D = room._cyl(0.085, 0.085, 0.06, LEAD, room._pbr("iron_painted", Color(0.18, 0.17, 0.17), 0.4), self, 12)
	low.rotation.z = PI * 0.5
	for i in 4:
		var line: MeshInstance3D = room._cyl(0.02, 0.02, 1.0, PULLEY, rope_mat, self, 6)
		line.name = "HaulRope%d" % i
		line.visible = false
		_rope.append(line)


func _gap(at: Vector3) -> float:
	return Vector2(room._player_pos.x - at.x, room._player_pos.z - at.z).length()


## On the ridge top, in talking distance of Rich below.
func at_top() -> bool:
	return is_open() and board.visible and not ride.mounted and _gap(TOP_SPOT) < TOP_REACH


func at_board() -> bool:
	return at_top() and haul >= 1.0 and _landed_t >= LANDED_S and not room.holding_rope() and room.has_player_control() and _gap(board.position) < REACH


## The words on the E prompt ("" = nothing to do here).
func prompt() -> String:
	var key: String = " [E]" if TouchUi.keys_shown() else ""
	if at_board():
		return "RIDE THE BOARD" + key
	if tied and haul < 1.0 and is_open() and room.has_player_control() and _gap(TOP_SPOT) <= ROPE_R:
		return "HEAVE BOARD" + key
	if at_top() and room.has_player_control() and not room.armory.trail_board_owned:
		return "BUY BOARD - 2 BTC" + key
	return ""


func interact() -> bool:
	if ride.mounted:
		return true                        # she carries him all the way to Logan
	if at_board():
		ride.hop_on()
		if room._hud != null:
			room._hud.toast("PUSH OFF - HOLD SPRINT TO LET HER RUN" if TouchUi.keys_shown() else "PUSH OFF", 2.0)
		return true
	if room.armory.trail_board_below:
		return heave()
	if not at_top() or not room.has_player_control() or room.armory.trail_board_owned:
		return false
	_pitched = true
	if not room.armory.purchase_trail_board():
		_say("river_rich_board_short")
		if room._hud != null:
			room._hud.toast("NOT ENOUGH BTC - THE TRAIL BOARD IS 2 BTC", 2.4)
		return true
	_say("river_rich_board_sold")
	room._sfx("coin")
	if room._hud != null:
		room._hud.toast("TRAIL BOARD - PAID 2 BTC", 2.4)
		room._hud.objective = "Rich is tying your board to the rope. Then heave her up to the ridge yourself."
	ride.speak("river_lb_board_thanks")
	return true
