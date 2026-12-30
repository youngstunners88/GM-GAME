class_name Ep2DockRide
extends Node3D
## The way back from the day-88 dock: a timber ramp from the ridge's end down to the boards, and Rich's trail board, which he sells Lil
## Blunt for the fast ride to Logan's Lake. The ramp's bar lifts once the Shipment is in. The river room owns one of these, asks
## `stand` where a boot may go beyond the ridge, and `interact` on E.

const BOARD := preload("res://src/episode2/actors/ep2_trail_board.gd")
## The ramp's middle line, from the ridge's last point to the edge of the deck.
const RAMP: Array = [Vector3(-22.0, 8.0, 241.0), Vector3(-20.5, 3.2, 254.5), Vector3(-14.0, 1.2, 258.7)]
const RAMP_HALF := 1.0
const DECK_LOCAL := Rect2(-5.75, -3.35, 11.2, 6.5)            # x, z from the middle of the dock
## What stands on the deck: [local x, z, radius].
const DECK_SOLIDS: Array = [[-3.2, -2.5, 0.85], [3.5, -2.2, 0.5], [3.5, 2.2, 0.5]]
const BOARD_SPOT := Vector3(-0.6, 0.0, -1.7)
const BOARD_YAW := -2.3
const RICH_WAY: Array = [Vector3(-7.2, 0, 3.0), Vector3(-5.2, 0, 2.95), Vector3(-3.0, 0, 0.6), Vector3(-1.7, 0, -1.1)]
const REACH := 2.1
const CRUISE := 10.5
const FLAT_OUT := 15.0
const LINES := {
	"river_rich_board": "This one's for you, Lil Blunt. Wheels like a 4x4, she'll climb that ridge and have you at Logan's Lake in no time. Two BTC and she's yours.",
	"river_rich_board_short": "Two BTC, Lil Blunt. She'll be right here when you've got it.",
	"river_rich_board_sold": "She's all yours. Mind the bends.",
}
const OFFER := "Rich's trail board is for you: 2 BTC. Wheels like a 4x4, the fast way back to Logan's Lake."

var room = null                            # the RiverCoverChamber
var board: Ep2TrailBoard = null
var mounted: bool = false
var v: float = 0.0                         # m/s under the wheels

var _bar: Node3D = null
var _open: float = 0.0
var _pitched: bool = false
var _way: Array = []
var _glance: float = -1.0
var _glance_from: float = 0.0
var _glance_set: float = 0.0
var _last: Vector3 = Vector3.ZERO
var _rumble: AudioStreamPlayer = null


func build(for_room: Node3D) -> void:
	room = for_room
	name = "DockRide"
	_build_ramp()
	board = BOARD.new()
	add_child(board)
	board.build()
	reset()


func reset() -> void:
	mounted = false
	v = 0.0
	_open = 0.0
	_pitched = false
	_glance = -1.0
	_way = []
	_bar.rotation.z = 0.0
	board.transform = Transform3D(Basis(Vector3.UP, BOARD_YAW), room._on_dock(BOARD_SPOT))


func is_open() -> bool:
	return room._beat == room.Beat.DONE


# --- the ground beyond the ridge ----------------------------------------------------------------------------------------

## Where a boot wished at `p` may stand on the ramp or the deck, height included.
func stand(p: Vector3) -> Vector3:
	var best := Vector3.INF
	var best_d: float = INF
	for i in RAMP.size() - 1:
		var a: Vector3 = RAMP[i]
		var b: Vector3 = RAMP[i + 1]
		var along := Vector2(b.x - a.x, b.z - a.z)
		var t: float = clampf(Vector2(p.x - a.x, p.z - a.z).dot(along) / along.length_squared(), 0.0, 1.0)
		var mid: Vector3 = a.lerp(b, t)
		var off := Vector2(p.x - mid.x, p.z - mid.z).limit_length(RAMP_HALF)
		var d: float = Vector2(p.x - mid.x - off.x, p.z - mid.z - off.y).length()
		if d < best_d - 0.0001:
			best_d = d
			best = Vector3(mid.x + off.x, mid.y, mid.z + off.y)
	var deck: Vector3 = _on_deck(p)
	if Vector2(p.x - deck.x, p.z - deck.z).length() < best_d - 0.0001 or (deck.x == p.x and deck.z == p.z):
		best = deck
	return best


func _on_deck(p: Vector3) -> Vector3:
	var at := Vector2(p.x - room.DOCK_DECK.x, p.z - room.DOCK_DECK.z).clamp(DECK_LOCAL.position, DECK_LOCAL.end)
	var solids: Array = DECK_SOLIDS.duplicate()
	for man in [room._rich, room._utah]:
		if man != null and man.visible:
			solids.append([man.position.x - room.DOCK_DECK.x, man.position.z - room.DOCK_DECK.z, 0.7])
	for s in solids:
		var from := Vector2(float(s[0]), float(s[1]))
		if at.distance_to(from) < float(s[2]):
			at = from + ((at - from).normalized() if at.distance_to(from) > 0.01 else Vector2.RIGHT) * float(s[2])
	at = at.clamp(DECK_LOCAL.position, DECK_LOCAL.end)
	return room._on_dock(Vector3(at.x, 0.0, at.y))


# --- the sale and the ride ----------------------------------------------------------------------------------------------

func tick(delta: float) -> void:
	if not is_open():
		return
	_open = minf(1.0, _open + delta / 1.4)
	_bar.rotation.z = smoothstep(0.0, 1.0, _open) * 1.35
	_tick_rich()
	if mounted and room._in_cover:
		hop_off()
	if mounted:
		_tick_ride(delta)
	elif _rumble != null and _rumble.playing:
		_rumble.stop()


## Rich comes out to the board once he and Utah have put the Shipment down, and makes his offer when Lil Blunt is on the dock.
func _tick_rich() -> void:
	var rich: Ep2TownFolk = room._rich
	if rich != null and room._rich_state == "gone" and not room.armory.trail_board_owned:
		_way = RICH_WAY.map(func(at: Vector3) -> Vector3: return room._on_dock(at))
		room._way["rich"] = _way
		room._rich_state = "sell"
	var there: bool = rich == null or (room._rich_state == "sell" and rich.position.distance_to(room._on_dock(RICH_WAY[-1])) < 0.4)
	if there and not _pitched and not room.armory.trail_board_owned and _gap(room._on_dock(BOARD_SPOT)) < 7.0:
		_pitched = true
		_say("river_rich_board")
		if room._hud != null:
			room._hud.objective = OFFER


func _say(id: String) -> void:
	var line: String = "RICH: " + str(LINES[id])
	if room._hud != null:
		room._hud.speech(line, Ep2Speech.pace(id, line), Ep2Speech.voiced(id))
	if Ep2Speech.voiced(id):
		AudioManager.play_voice(id, Ep2TownVoiceBank.stream(id), true)
	if room._rich != null and room._rich_state in ["sell", "gone"]:
		room._rich.play_clip("Talk")


func _gap(at: Vector3) -> float:
	return Vector2(room._player_pos.x - at.x, room._player_pos.z - at.z).length()


func at_board() -> bool:
	return is_open() and not mounted and room.has_player_control() and _gap(board.position) < REACH


## The words on the E prompt ("" = nothing to do here).
func prompt() -> String:
	var key: String = " [E]" if TouchUi.keys_shown() else ""
	if mounted:
		return "HOP OFF" + key if v < 1.0 else ""
	if not at_board():
		return ""
	return ("RIDE THE BOARD" if room.armory.trail_board_owned else "BUY BOARD - 2 BTC") + key


func interact() -> bool:
	if mounted:
		hop_off()
		return true
	if not at_board():
		return false
	if not room.armory.trail_board_owned:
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
			room._hud.objective = "Ride the trail board up the ridge to Logan's Lake."
		return true
	hop_on()
	return true


func hop_on() -> void:
	mounted = true
	v = 0.0
	_last = room._player_pos
	room._player_yaw = board.rotation.y
	_glance = 0.0
	_glance_from = room._look_pitch
	_glance_set = room._look_pitch
	if room._hud != null:
		room._hud.toast("PUSH OFF - HOLD SPRINT TO LET HER RUN" if TouchUi.keys_shown() else "PUSH OFF", 2.0)


func hop_off() -> void:
	mounted = false
	v = 0.0


func _tick_ride(delta: float) -> void:
	var p: Vector3 = room._player_pos
	var gone: float = Vector2(p.x - _last.x, p.z - _last.z).length()
	_last = p
	var top: float = FLAT_OUT if room._run_input else CRUISE
	top = minf(top, lerpf(3.6, FLAT_OUT, clampf((room.ridge_s(p) - room.HOME_S) / 26.0, 0.0, 1.0)))     # she runs out by the lake
	v = move_toward(v, top if room._moving else 0.0, delta * (7.0 if room._moving else 16.0))
	var fwd := Vector3(sin(room._player_yaw), 0, cos(room._player_yaw))
	var ahead: float = room.floor_at(p + fwd * 0.4)
	var behind: float = room.floor_at(p - fwd * 0.4)
	var tilt: float = lerp_angle(board.rotation.x, -atan2(clampf(ahead - behind, -0.5, 0.5), 0.8), clampf(delta * 12.0, 0.0, 1.0))
	board.rotation = Vector3(tilt, room._player_yaw, 0.0)
	board.position = Vector3(p.x, room._ground_y, p.z) + fwd * 0.12
	board.roll(gone)
	room.eye_height = move_toward(room.eye_height, room.FPS_EYE_HEIGHT + BOARD.DECK_Y - 0.14, delta * 1.6)
	_tick_glance(delta)
	_tick_rumble(gone / maxf(delta, 0.001))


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


func _tick_rumble(speed: float) -> void:
	if _rumble == null:
		_rumble = AudioStreamPlayer.new()
		_rumble.bus = "SFX"
		var path: String = "res://src/assets/sounds/ep2_film_cart_rumble.mp3"
		if ResourceLoader.exists(path):
			var stream: AudioStreamMP3 = (load(path) as AudioStreamMP3).duplicate()
			stream.loop = true
			_rumble.stream = stream
		add_child(_rumble)
	if _rumble.stream == null:
		return
	if not _rumble.playing and is_inside_tree():
		_rumble.play()
	_rumble.volume_db = lerpf(-40.0, -11.0, clampf(sqrt(speed / FLAT_OUT), 0.0, 1.0))
	_rumble.pitch_scale = lerpf(0.9, 1.35, clampf(speed / FLAT_OUT, 0.0, 1.0))


# --- the ramp -----------------------------------------------------------------------------------------------------------

func _build_ramp() -> void:
	var boards: Array = [room._pbr("planks_weathered", Color(0.47, 0.38, 0.28), 1.6), room._pbr("planks_weathered", Color(0.41, 0.33, 0.24), 1.4)]
	var timber: Material = room._pbr("wood_dark", Color(0.34, 0.25, 0.17), 1.0)
	var root := Node3D.new()
	root.name = "DockRamp"
	add_child(root)
	var n: int = 0
	for i in RAMP.size() - 1:
		var a: Vector3 = RAMP[i]
		var b: Vector3 = RAMP[i + 1]
		var dir: Vector3 = (b - a).normalized()
		var across: Vector3 = Vector3.UP.cross(dir).normalized()
		var basis_up := Basis(across, dir.cross(across), dir)
		var long: float = a.distance_to(b)
		var at: float = 0.0
		while at < long:
			var plank: MeshInstance3D = room._box(Vector3(RAMP_HALF * 2.0 + 0.5 + 0.05 * float(n % 3), 0.07, 0.235), Vector3.ZERO, boards[(n * 5) % 2], root)
			plank.transform = Transform3D(basis_up, a + dir * (at + 0.12) - basis_up.y * 0.035)
			at += 0.25
			n += 1
		for side in [-1.0, 1.0]:
			for beam in [[RAMP_HALF - 0.1, -0.18, Vector3(0.14, 0.22, long)], [RAMP_HALF + 0.17, 0.05, Vector3(0.12, 0.10, long)]]:
				var stringer: MeshInstance3D = room._box(beam[2], Vector3.ZERO, timber, root)
				stringer.transform = Transform3D(basis_up, a.lerp(b, 0.5) + across * side * float(beam[0]) + basis_up.y * float(beam[1]))
		var posts: int = int(long / 3.2) + 1
		for k in range(1, posts + 1):
			var foot: Vector3 = a.lerp(b, float(k) / float(posts))
			var drop: float = foot.y + 0.9                               # into the bank or the river bed
			for side in [-1.0, 1.0]:
				room._cyl(0.10, 0.12, drop, foot + across * side * (RAMP_HALF - 0.1) - Vector3(0, drop * 0.5 + 0.1, 0), timber, root, 8)
	# the bar across the top, hinged on its left post
	var hinge: Vector3 = (RAMP[0] as Vector3) + Vector3(RAMP_HALF + 0.35, 0.0, 0.5)
	room._cyl(0.08, 0.09, 1.7, hinge + Vector3(0, 0.55, 0), timber, root, 8)
	room._cyl(0.08, 0.09, 1.5, hinge + Vector3(-2.7, 0.45, 0), timber, root, 8)
	_bar = Node3D.new()
	_bar.name = "RampBar"
	_bar.position = hinge + Vector3(0, 0.95, 0.12)
	root.add_child(_bar)
	var pole: MeshInstance3D = room._cyl(0.045, 0.05, 2.9, Vector3(-1.3, 0, 0), timber, _bar, 8)
	pole.rotation.z = PI * 0.5
