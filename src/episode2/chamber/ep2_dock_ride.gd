class_name Ep2DockRide
extends Node3D
## The way back from the day-88 dock: timber steps up to the ridge and Rich's trail board, sold, hauled up on a rope and ridden to
## Logan's Lake. The river room owns one, asks `stand` where a boot may go beyond the ridge, and `interact` on E.

const BOARD := preload("res://src/episode2/actors/ep2_trail_board.gd")
const LEG := preload("res://src/episode2/actors/ep2_board_leg.gd")
## The steps' middle line, from the ridge's last point to the edge of the deck.
const RAMP: Array = [Vector3(-22.0, 8.0, 241.0), Vector3(-20.5, 3.2, 254.5), Vector3(-14.0, 1.2, 258.7)]
const RAMP_HALF := 1.0
const DECK_LOCAL := Rect2(-5.75, -3.35, 11.2, 6.5)            # x, z from the middle of the dock
## What stands on the deck: [local x, z, radius].
const DECK_SOLIDS: Array = [[-3.2, -2.5, 0.85], [3.5, -2.2, 0.5], [3.5, 2.2, 0.5]]
const BOARD_SPOT := Vector3(-0.6, 0.0, -1.7)
const BOARD_YAW := -2.3
const STEP_RISE := 0.2
## Where the hauled board lands on the ridge, nose down the road to the lake, and the pulley it comes up to.
const TOP_SPOT := Vector3(-22.7, 8.0, 238.6)
const TOP_YAW := -2.99
const PULLEY := Vector3(-21.4, 10.7, 240.6)
const HAUL_S := 6.0
const RICH_WAY: Array = [Vector3(-7.2, 0, 3.0), Vector3(-5.2, 0, 2.95), Vector3(-3.0, 0, 0.6), Vector3(-1.7, 0, -1.1)]
const REACH := 2.1
const CRUISE := 10.5
const FLAT_OUT := 15.0
const HILL_TOP := 19.0                     # the long drop off the top of the ridge
const HILL_GRADE := -0.11
const KICK_EVERY := 1.25
const KICK_S := 0.7
const LINES := {
	"river_rich_board": "This one's for you, Lil Blunt. Wheels like a 4x4, she'll climb that ridge and have you at Logan's Lake in no time. Two BTC and she's yours.",
	"river_rich_board_short": "Two BTC, Lil Blunt. She'll be right here when you've got it.",
	"river_rich_board_sold": "She's all yours. Mind the bends.",
}
## What Lil Blunt says about it.
const HIS := {
	"river_lb_board_thanks": "Aww, thank you, Rich! She's a beauty, gold trim and all!",
	"river_lb_board_home": "Whoa-ho! This feels just like home on Uranus. We rode all day back there!",
	"river_lb_board_hill": "Yeahhh! Here comes the steep one! Faster, faster! Uranus style!",
	"river_lb_board_fly": "Woo-hoo! Ha ha! I'm flying! Nothing in the whole galaxy beats this!",
}
const OFFER := "Rich's trail board is for you: 2 BTC. Wheels like a 4x4, the fast way back to Logan's Lake."

var room = null                            # the RiverCoverChamber
var board: Ep2TrailBoard = null
var mounted: bool = false
var v: float = 0.0                         # m/s under the wheels
var haul: float = 0.0                      # 0 on the dock .. 1 landed on the ridge
var said: Dictionary = {}                  # the HIS lines already spoken or waiting
var kicks: int = 0

var _leg: Node3D = null
var _kick_t: float = KICK_EVERY
var _kick_sound: AudioStreamPlayer = null
var _queue: Array = []                     # [seconds still to wait, line id]
var _quiet_in: float = 0.0                 # seconds until the line in the air is done
var _rope: Array[MeshInstance3D] = []      # pulley to the board, pulley to Rich's hands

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
	_build_steps()
	_build_rig()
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
	said = {}
	_queue = []
	_quiet_in = 0.0
	_kick_t = KICK_EVERY
	for r in _rope:
		r.visible = false
	if _leg != null:
		_leg.pose(0.0)
	haul = 1.0 if room.armory.trail_board_owned else 0.0
	board.transform = Transform3D(Basis(Vector3.UP, TOP_YAW), TOP_SPOT) if haul >= 1.0 else Transform3D(Basis(Vector3.UP, BOARD_YAW), room._on_dock(BOARD_SPOT))


func is_open() -> bool:
	return room._beat == room.Beat.DONE


# --- the ground beyond the ridge ----------------------------------------------------------------------------------------

## Where a boot wished at `p` may stand on the ramp or the deck, height included.
func stand(p: Vector3) -> Vector3:
	if mounted:
		return Vector3.INF                 # the board keeps to the ridge road: he climbs the steps on foot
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
	_tick_lines(delta)
	_tick_haul(delta)
	if mounted and room._in_cover:
		hop_off()
	if mounted:
		_tick_ride(delta)
	else:
		if _rumble != null and _rumble.playing:
			_rumble.stop()
		if _leg != null:
			_leg.pose(0.0)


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
		room._speak(id)
	if room._rich != null and room._rich_state in ["sell", "gone"]:
		room._rich.play_clip("Talk")
	_quiet_in = _length(id, line)


func _length(id: String, line: String) -> float:
	var take: AudioStream = Ep2TownVoiceBank.stream(id)
	return take.get_length() + 0.2 if take != null else Ep2Speech.pace(id, line)


## Lil Blunt's own lines, one at a time and each only once, `after` seconds from now at the earliest.
func _blunt(id: String, after: float = 0.0) -> void:
	if not said.has(id):
		said[id] = true
		_queue.append([after, id])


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
	_quiet_in = _length(id, line)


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
			room._hud.toast("SHE'S UP ON THE RIDGE - CLIMB THE STEPS", 2.6)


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


func at_board() -> bool:
	return is_open() and not mounted and room.has_player_control() and _gap(board.position) < REACH


## The words on the E prompt ("" = nothing to do here).
func prompt() -> String:
	var key: String = " [E]" if TouchUi.keys_shown() else ""
	if mounted:
		return "HOP OFF" + key if v < 1.0 else ""
	if not at_board() or (room.armory.trail_board_owned and haul < 1.0):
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
			room._hud.objective = "Rich is heaving her up. Climb the steps and ride from the top to Logan's Lake."
		_blunt("river_lb_board_thanks")
		return true
	if haul < 1.0:
		return true
	hop_on()
	return true


func hop_on() -> void:
	mounted = true
	v = 0.0
	_kick_t = KICK_EVERY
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
	var fwd := Vector3(sin(room._player_yaw), 0, cos(room._player_yaw))
	var grade: float = (room.floor_at(p + fwd * 2.0) - room.floor_at(p - fwd * 2.0)) / 4.0
	var downhill: bool = grade < HILL_GRADE
	var top: float = FLAT_OUT if room._run_input else CRUISE
	if downhill:
		top = HILL_TOP
	top = minf(top, lerpf(3.6, HILL_TOP, clampf((room.ridge_s(p) - room.HOME_S) / 32.0, 0.0, 1.0)))     # she runs out by the lake
	# on the flat and uphill he kicks along; down the drop she runs by herself
	var kicking: bool = room._moving and not downhill and top > 5.0
	_kick_t = _kick_t + delta if kicking else maxf(_kick_t + delta, KICK_S)
	if kicking and _kick_t >= KICK_EVERY:
		_kick_t = 0.0
		kicks += 1
		_play_kick()
	var k: float = _kick_t / KICK_S
	var shoving: bool = kicking and k > 0.2 and k < 0.8
	if not room._moving:
		v = move_toward(v, 0.0, delta * 16.0)
	elif v > top:
		v = move_toward(v, top, delta * 14.0)
	elif downhill:
		v = move_toward(v, top, delta * 7.0)
	elif shoving:
		v = move_toward(v, top, delta * 12.0)
	else:
		v = move_toward(v, top * 0.82, delta * (2.0 if v > top * 0.82 else 4.0))      # coasting between kicks
	_leg_pose(k if kicking else 1.0)
	var tilt: float = lerp_angle(board.rotation.x, -atan2(clampf(room.floor_at(p + fwd * 0.4) - room.floor_at(p - fwd * 0.4), -0.5, 0.5), 0.8), clampf(delta * 12.0, 0.0, 1.0))
	board.rotation = Vector3(tilt, room._player_yaw, 0.0)
	board.position = Vector3(p.x, room._ground_y, p.z) + fwd * 0.12
	board.roll(gone)
	var dip: float = 0.07 * sin(PI * clampf(k, 0.0, 1.0)) if kicking else 0.0                 # the standing knee bends into each kick
	room.eye_height = move_toward(room.eye_height, room.FPS_EYE_HEIGHT + BOARD.DECK_Y - 0.14 - dip, delta * 1.6)
	if v > 6.0:
		_blunt("river_lb_board_home")
	if downhill and v > 6.0:
		_blunt("river_lb_board_hill")
		if v > 15.0:
			_blunt("river_lb_board_fly", 1.0)
	_tick_glance(delta)
	_tick_rumble(gone / maxf(delta, 0.001))


func _leg_pose(k: float) -> void:
	if _leg == null:
		if room._camera == null:
			return
		_leg = LEG.new()
		room._camera.add_child(_leg)
		_leg.build()
	_leg.pose(k)


func _play_kick() -> void:
	if _kick_sound == null:
		_kick_sound = _player("board_kick", false)
	if _kick_sound.stream != null and is_inside_tree():
		_kick_sound.play()


func _player(id: String, loop: bool) -> AudioStreamPlayer:
	var out := AudioStreamPlayer.new()
	out.bus = "SFX"
	var path: String = "res://src/episode2/extras/audio/town/%s.ogg" % id
	if ResourceLoader.exists(path):
		var stream: AudioStreamOggVorbis = (load(path) as AudioStreamOggVorbis).duplicate()
		stream.loop = loop
		out.stream = stream
	add_child(out)
	return out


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
		_rumble = _player("board_roll", true)
	if _rumble.stream == null:
		return
	if speed < 0.3:
		_rumble.stop()
		return
	if not _rumble.playing and is_inside_tree():
		_rumble.play()
	_rumble.volume_db = lerpf(-16.0, 1.0, clampf(sqrt(speed / HILL_TOP), 0.0, 1.0))
	_rumble.pitch_scale = lerpf(0.85, 1.3, clampf(speed / HILL_TOP, 0.0, 1.0))


# --- the steps ----------------------------------------------------------------------------------------------------------

func _build_steps() -> void:
	var boards: Array = [room._pbr("planks_weathered", Color(0.47, 0.38, 0.28), 1.6), room._pbr("planks_weathered", Color(0.41, 0.33, 0.24), 1.4)]
	var timber: Material = room._pbr("wood_dark", Color(0.34, 0.25, 0.17), 1.0)
	var root := Node3D.new()
	root.name = "DockSteps"
	add_child(root)
	var n: int = 0
	for i in RAMP.size() - 1:
		var a: Vector3 = RAMP[i]
		var b: Vector3 = RAMP[i + 1]
		var dir: Vector3 = (b - a).normalized()
		var across: Vector3 = Vector3.UP.cross(dir).normalized()
		var basis_up := Basis(across, dir.cross(across), dir)
		var long: float = a.distance_to(b)
		var flat := Vector3(b.x - a.x, 0, b.z - a.z)
		var yaw := Basis(Vector3.UP, atan2(flat.x, flat.z))
		var steps: int = int(ceil((a.y - b.y) / STEP_RISE))
		var going: float = flat.length() / float(steps)
		var rise: float = (a.y - b.y) / float(steps)
		for k in steps:
			var mid: Vector3 = a.lerp(b, (float(k) + 0.5) / float(steps))
			var tread: MeshInstance3D = room._box(Vector3(RAMP_HALF * 2.0 + 0.3 + 0.04 * float(n % 3), 0.07, going + 0.05), Vector3.ZERO, boards[(n * 5) % 2], root)
			tread.transform = Transform3D(yaw, mid - Vector3(0, 0.035, 0))
			var riser: MeshInstance3D = room._box(Vector3(RAMP_HALF * 2.0 + 0.2, rise, 0.04), Vector3.ZERO, timber, root)
			riser.transform = Transform3D(yaw, mid + flat.normalized() * going * 0.5 - Vector3(0, rise * 0.5 + 0.06, 0))
			n += 1
		for side in [-1.0, 1.0]:
			var stringer: MeshInstance3D = room._box(Vector3(0.14, 0.3, long), Vector3.ZERO, timber, root)
			stringer.transform = Transform3D(basis_up, a.lerp(b, 0.5) + across * side * (RAMP_HALF - 0.1) - basis_up.y * 0.3)
			var rail: MeshInstance3D = room._box(Vector3(0.09, 0.09, long), Vector3.ZERO, timber, root)
			rail.transform = Transform3D(basis_up, a.lerp(b, 0.5) + across * side * (RAMP_HALF + 0.24) + Vector3(0, 0.95, 0))
			var posts: int = int(long / 2.4) + 1
			for k in posts + 1:
				var foot: Vector3 = a.lerp(b, float(k) / float(posts))
				var drop: float = foot.y + 0.9                               # into the bank or the river bed
				room._cyl(0.06, 0.07, drop + 0.95, foot + across * side * (RAMP_HALF + 0.24) + Vector3(0, (0.95 - drop) * 0.5, 0), timber, root, 8)
	# the bar across the top, hinged on its left post
	var hinge: Vector3 = (RAMP[0] as Vector3) + Vector3(RAMP_HALF + 0.35, 0.0, 0.5)
	room._cyl(0.08, 0.09, 1.7, hinge + Vector3(0, 0.55, 0), timber, root, 8)
	room._cyl(0.08, 0.09, 1.5, hinge + Vector3(-2.7, 0.45, 0), timber, root, 8)
	_bar = Node3D.new()
	_bar.name = "StepsBar"
	_bar.position = hinge + Vector3(0, 0.95, 0.12)
	root.add_child(_bar)
	var pole: MeshInstance3D = room._cyl(0.045, 0.05, 2.9, Vector3(-1.3, 0, 0), timber, _bar, 8)
	pole.rotation.z = PI * 0.5
