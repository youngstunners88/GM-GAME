class_name Ep2DockRide
extends Node3D
## The way back from the day-88 dock: Rich stands by his trail board down there and sells it by calling up to Lil Blunt on the ridge top,
## heaves it up to him on the rope and pulley, and the ride home starts from the top. Nothing leads down from the ridge to the dock.
## The river room owns one and sends it `interact` on E.

const BOARD := preload("res://src/episode2/actors/ep2_trail_board.gd")
const BOARD_SPOT := Vector3(-0.6, 0.0, -1.7)
const BOARD_YAW := -2.3
## Where the hauled board lands on the ridge, nose down the road to the lake, and the pulley it comes up to.
const TOP_SPOT := Vector3(-22.7, 8.0, 238.6)
const TOP_YAW := -2.99
const PULLEY := Vector3(-21.4, 10.7, 240.6)
const HAUL_S := 6.0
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

var _rope: Array[MeshInstance3D] = []      # pulley to the board, pulley to Rich's hands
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
	haul = 1.0 if room.armory.trail_board_owned else 0.0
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
	_tick_haul(delta)
	ride.tick(delta)


## Rich comes out to the board once he and Utah have put the Shipment down, and calls his offer up when Lil Blunt is on the ridge top.
func _tick_rich() -> void:
	var rich: Ep2TownFolk = room._rich
	if rich != null and room._rich_state == "gone" and not room.armory.trail_board_owned:
		_way = RICH_WAY.map(func(at: Vector3) -> Vector3: return room._on_dock(at))
		room._way["rich"] = _way
		room._rich_state = "sell"
	var there: bool = rich == null or (room._rich_state == "sell" and rich.position.distance_to(room._on_dock(RICH_WAY[-1])) < 0.4)
	if there and not _pitched and not room.armory.trail_board_owned and at_top():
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


# --- the haul ------------------------------------------------------------------------------------------------------------

## Rich heaves the sold board up to the ridge hand over hand, then comes back to being himself.
func _tick_haul(delta: float) -> void:
	if not room.armory.trail_board_owned or haul >= 1.0:
		return
	var rich: Ep2TownFolk = room._rich
	var at_rope: bool = rich == null or not rich.visible or rich.position.distance_to(room._on_dock(RICH_WAY[-1])) < 0.4
	if rich != null and rich.visible:
		room._rich_state = "haul" if at_rope else "sell"
	if not at_rope:
		return
	haul = minf(1.0, haul + delta / HAUL_S)
	var from: Vector3 = room._on_dock(BOARD_SPOT) + Vector3(0, 0.05, 0)
	var under: Vector3 = PULLEY - Vector3(0, 0.9, 0)
	var sway: float = sin(haul * 31.0) * 0.07 * (1.0 - haul)
	var up: float = smoothstep(0.0, 0.84, haul)
	var lift: float = smoothstep(0.0, 0.08, haul) * (1.0 - smoothstep(0.84, 1.0, haul))      # hanging nose-up off the rope
	var hung := Basis(Vector3.UP, TOP_YAW) * Basis(Vector3.BACK, sway) * Basis(Vector3.RIGHT, -1.35 * lift)
	var pos: Vector3 = from.lerp(under, up) if haul < 0.84 else under.lerp(TOP_SPOT, smoothstep(0.84, 1.0, haul))
	board.transform = Transform3D(hung, pos)
	_string(_rope[0], PULLEY, board.to_global(Vector3(0, BOARD.DECK_Y + 0.06, 0.55)))
	_haul_hands(rich, delta)
	if haul >= 1.0:
		for r in _rope:
			r.visible = false
		if rich != null and rich.visible:
			room._rich_state = "sell"
		if room._hud != null:
			room._hud.toast("SHE'S UP ON THE RIDGE - RIDE FROM THE TOP", 2.6)


func _haul_hands(rich: Ep2TownFolk, delta: float) -> void:
	if rich == null or not rich.visible:
		_rope[1].visible = false
		return
	rich.face_point(Vector3(PULLEY.x, rich.position.y, PULLEY.z))
	var chest: Vector3 = rich.global_position + Vector3(0, 1.15, 0)
	chest += Vector3(PULLEY.x - chest.x, 0, PULLEY.z - chest.z).normalized() * 0.34
	var u: Vector3 = (PULLEY - chest).normalized()
	var beat: float = 0.0
	for hand in ["Right", "Left"]:
		var ik: Ep2ArmIK = room._carry_ik(rich, "rich" + hand, hand)
		if ik == null:
			continue
		var t: float = fposmod(haul * HAUL_S * 0.95 + beat, 1.0)
		ik.palm_local = room._palm_of(rich, "rich", hand)
		room._ease_reach(ik, 1.0 if haul < 0.93 else 0.0, delta)
		ik.influence = 1.0 if ik.reaching else 0.0
		# the pulling hand draws the rope down to him; it reaches back up quickly for the next heave
		ik.target_world = chest + u * (0.30 - 0.36 * (t / 0.75 if t < 0.75 else (1.0 - t) / 0.25))
		ik.pole_out = 0.3
		ik.pole_down = 0.8
		beat += 0.5
	_string(_rope[1], PULLEY, chest - u * 0.25)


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
	var rope_mat: Material = room._pbr("leather_brown", Color(0.55, 0.43, 0.25), 0.2)
	var mast := Vector3(-18.6, 0.0, 240.6)
	room._cyl(0.14, 0.2, 10.6, mast + Vector3(0, 5.6, 0), timber, self, 10)
	var reach: float = mast.x - PULLEY.x
	var arm: MeshInstance3D = room._cyl(0.09, 0.11, reach + 0.3, Vector3(PULLEY.x + reach * 0.5, PULLEY.y + 0.14, PULLEY.z), timber, self, 8)
	arm.rotation.z = PI * 0.5
	var wheel: MeshInstance3D = room._cyl(0.13, 0.13, 0.07, PULLEY, room._pbr("iron_painted", Color(0.18, 0.17, 0.17), 0.4), self, 14)
	wheel.rotation.z = PI * 0.5
	for i in 2:
		var line: MeshInstance3D = room._cyl(0.018, 0.018, 1.0, PULLEY, rope_mat, self, 6)
		line.name = "HaulRope%d" % i
		line.visible = false
		_rope.append(line)


func _gap(at: Vector3) -> float:
	return Vector2(room._player_pos.x - at.x, room._player_pos.z - at.z).length()


## On the ridge top, in talking distance of Rich below.
func at_top() -> bool:
	return is_open() and board.visible and not ride.mounted and _gap(TOP_SPOT) < TOP_REACH


func at_board() -> bool:
	return at_top() and haul >= 1.0 and room.has_player_control() and _gap(board.position) < REACH


## The words on the E prompt ("" = nothing to do here).
func prompt() -> String:
	var key: String = " [E]" if TouchUi.keys_shown() else ""
	if at_board():
		return "RIDE THE BOARD" + key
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
		room._hud.objective = "Rich is heaving the board up to you by rope. Ride it from the top to Logan's Lake."
	ride.speak("river_lb_board_thanks")
	return true
