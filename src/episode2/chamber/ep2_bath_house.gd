extends RefCounted
## The bathhouse (Bldg_B): three tubs in curtained bays, the attendant who explains them, and Lil Blunt's bath. A bay belongs to one body at
## a time. His bath is paid once, his curtain is shut before he undresses, he sings the chorus of GoldMine, and it opens when he is dressed.
## Places are in the building's own frame (x along the front, -z inside).

const SERVICE := preload("res://src/episode2/chamber/ep2_service.gd")
const PIECE := "Bldg_B"
const RAIL := Vector3(1.62, Ep2ShopFit.FLOOR, -0.34)    # the curtain rail's corner at the street end; it runs along -z
const WALL_X := 3.82
const DRAPE_M := 2.55                                   # the CAD curtain's length when drawn
const GATHERED := 0.16                                  # the share of that length it takes up pushed open
const SHUT_S := 1.1                                     # s a curtain takes along its rail
## Each bay: its two ends along z, the tub's middle, the side he steps in from, and the end its curtain gathers at.
const BAYS: Array = [
	{"from": -0.34, "to": -3.05, "tub": -1.75, "step": -2.45, "hung": -0.34},
	{"from": -3.05, "to": -5.55, "tub": -4.25, "step": -4.95, "hung": -3.05},
	{"from": -5.55, "to": -8.70, "tub": -6.75, "step": -5.98, "hung": -8.70}]
const ORDER := [1, 0, 2]                                # the bay he is given: nearest the counter first
const ME := "lil_blunt"
const FRONT_X := 1.12
const STAND_X := 2.38
const SIT := Vector3(2.30, 0.0, 0.0)                    # his place in the tub, its back end
const SIT_EYE := 1.0
const PACE := 1.7
const COUNTER_R := 1.7

const HELLO := "town_bath_0"
const EXPLAIN := "town_bath_1"
const BYE := "town_bath_2"
## What the board says while her recordings are missing; her lines themselves wait in assets/town-audio.json (lines_pending_rerecord).
const NOTES := {HELLO: "A HOT BATH AND CLEAN TOWELS: %s", EXPLAIN: "YOUR CURTAIN STAYS SHUT WHILE YOU SOAK. NOBODY SEES IN.",
	BYE: "CLEAN AS A WHISTLE. COME BACK ANY TIME."}
const NOTE_S := 4.2

const SONG := "res://src/assets/music/goldmine.mp3"
const CHORUS_FROM := 47.55                              # s into the recording: the breath before "Goldmine, mine mine mine"
const CHORUS_TO := 67.42                                # ...and the gap after "one thing left to do - do it!"
const QUIET_SOAK_S := 9.0                               # how long he soaks when the recording is not in the build
const SETTLE_S := 1.2
const DARK_S := 0.35
const HUSH_DB := -60.0

enum Part { NONE, WALK_IN, SHUT, DARK_IN, SOAK, DARK_OUT, OPEN, WALK_OUT }

var part: int = Part.NONE
var t: float = 0.0
var bay: int = -1
var holders: Array = ["", "", ""]
var shut: Array = [0.0, 0.0, 0.0]                       # 0 pushed open .. 1 drawn
var said: Array = []
var baths: int = 0
var songs: int = 0
var song_path: String = SONG
var song_missing: bool = false
var owed: bool = false                                  # he paid and something broke the bath off: the next one is his
var prompt: bool = false
var focus: bool = false
var drapes: Array = []
var voice: AudioStreamPlayer3D = null
var song: AudioStreamPlayer = null
var keeper: Ep2TownFolk = null
var _town: GoldTownChamber = null
var _walls: Array = [null, null, null]
var _steam: Array = []
var _shade: ColorRect = null
var _way: Array = []
var _wait: float = 0.0
var _sung: float = -1.0
var _done_once: bool = false
var _out: bool = true


func setup(town: GoldTownChamber, attendant: Ep2TownFolk, root: Node3D) -> void:
	_town = town
	keeper = attendant
	voice = AudioStreamPlayer3D.new()
	voice.name = "Voice"
	voice.bus = "SFX"
	voice.unit_size = 6.0
	voice.max_distance = 30.0
	voice.position = Vector3(0.0, 1.5, 0.0)
	keeper.add_child(voice)
	song = AudioStreamPlayer.new()
	song.name = "BathSong"
	song.bus = "Music"
	town.add_child(song)
	var layer := CanvasLayer.new()
	layer.name = "BathShade"
	layer.layer = 90
	town.add_child(layer)
	_shade = ColorRect.new()
	_shade.color = Color.BLACK
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shade.modulate.a = 0.0
	_shade.visible = false
	layer.add_child(_shade)
	if Ep2KitProps.raw_mesh("Shp_BathBays").is_empty():
		_plain_bays(root)
	for i in BAYS.size():
		var d: Node3D = Ep2KitProps.instance("Shp_BathDrape")
		if d == null:
			d = _cloth(DRAPE_M, 0.0)
		d.name = "BathCurtain%d" % i
		root.add_child(d)
		drapes.append(d)
		var s: CPUParticles3D = Ep2ShopFit._steam(1.5)
		s.name = "BathSteam%d" % i
		s.emitting = false
		s.preprocess = 0.0
		s.position = Ep2GoldTown.local_to_world(PIECE, Vector3(2.72, 0.8, float(BAYS[i].tub)))
		root.add_child(s)
		_steam.append(s)
		_hang(i)


# --- the bays ---------------------------------------------------------------------------------------------------------------------

## The space behind a bay's curtain, floor to rail.
static func volume(i: int) -> AABB:
	var b: Dictionary = BAYS[i]
	return AABB(Vector3(RAIL.x, 0.0, b.to), Vector3(WALL_X - RAIL.x, 2.5, float(b.from) - float(b.to)))


## `who` takes bay `i` and its curtain is drawn. False when somebody else has it.
func hold(i: int, who: String) -> bool:
	if who == "" or holders[i] != "" and holders[i] != who:
		return false
	holders[i] = who
	return true


func release(i: int, who: String) -> void:
	if holders[i] == who:
		holders[i] = ""


## The first bay with nobody's name on it and nobody in it, or -1.
func free_bay() -> int:
	for i in ORDER:
		if holders[i] == "" and not _somebody_in(i):
			return i
	return -1


func _somebody_in(i: int) -> bool:
	var box: AABB = volume(i).grow(0.15)
	for f in _town._visuals.find_children("*", "Node3D", true, false):
		if f is Ep2TownFolk and f.is_visible_in_tree() and box.has_point(Ep2GoldTown.world_to_local(PIECE, f.global_position) + Vector3.UP * 0.5):
			return true
	return false


func _hang(i: int) -> void:
	var b: Dictionary = BAYS[i]
	var back: bool = float(b.hung) == float(b.to)
	var k: float = lerpf(GATHERED, 1.0, smoothstep(0.0, 1.0, float(shut[i]))) * (float(b.from) - float(b.to) - 0.07) / DRAPE_M
	var turn := Basis(Vector3.UP, PI if back else 0.0) * Basis.from_scale(Vector3(lerpf(1.7, 1.0, float(shut[i])), 1.0, k))
	drapes[i].transform = Ep2GoldTown.building_xform(Ep2GoldTown.entry(PIECE)) * Transform3D(turn, Vector3(RAIL.x, RAIL.y, float(b.hung) + (0.035 if back else -0.035)))


func _move_curtains(delta: float) -> void:
	for i in BAYS.size():
		var want: float = 1.0 if holders[i] != "" and not (i == bay and part in [Part.WALK_IN, Part.OPEN, Part.WALK_OUT]) else 0.0
		if shut[i] != want:
			shut[i] = move_toward(shut[i], want, delta / SHUT_S)
			_hang(i)
		_block(i, shut[i] > 0.5)


## A drawn curtain stops a walker like a wall.
func _block(i: int, on: bool) -> void:
	if on == (_walls[i] != null):
		return
	var walls: Array = _town._town_col.get("walls", [])
	if on:
		var a: Vector3 = Ep2GoldTown.local_to_world(PIECE, Vector3(RAIL.x, 0.0, BAYS[i].from))
		var b: Vector3 = Ep2GoldTown.local_to_world(PIECE, Vector3(RAIL.x, 0.0, BAYS[i].to))
		_walls[i] = [Vector2(a.x, a.z), Vector2(b.x, b.z)]
		walls.append(_walls[i])
	else:
		walls.erase(_walls[i])
		_walls[i] = null


# --- the sale ---------------------------------------------------------------------------------------------------------------------

func busy() -> bool:
	return part != Part.NONE


static func price() -> String:
	return "1/88 BTC (~%s BTC)" % GameManager.coin_text(SERVICE.BATH_PRICE)


func at_counter() -> bool:
	if not _town._in_room(PIECE, -0.4):
		return false
	var p: Vector3 = Ep2GoldTown.world_to_local(PIECE, _town._player_pos) - (Ep2GoldTown.WALKIN_SHOPS[PIECE][1] as Vector3)
	return p.z > 0.25 and Vector2(p.x, p.z - 0.95).length() < COUNTER_R


func offer() -> bool:
	return focus and not busy() and at_counter() and _town._free_to_act() and _town._player_pos.y <= _town._ground_y + 0.01 and _town._vel_y == 0.0


## [E] / INTERACT at her counter. True when the press was the bathhouse's (bought, refused or already bathing).
func try_buy() -> bool:
	if busy():
		return true
	if not prompt or not offer():
		return false
	var i: int = free_bay()
	if i < 0 or not hold(i, ME):
		_town._hud.toast("EVERY TUB IS TAKEN - COME BACK IN A WHILE", 2.0)
		return true
	if not owed and GameManager.purse_btc_balance() < SERVICE.BATH_PRICE:
		release(i, ME)
		_town._hud.toast("Not enough BTC for a bath - " + price(), 2.0)
		return true
	bay = i
	part = Part.WALK_IN                              # busy before the purse speaks: a second press in its signal buys nothing
	if not owed and not SERVICE.new().charge(GameManager, SERVICE.BATH_PRICE, true):
		_leave()
		_town._hud.toast("Could not save purchase - no BTC spent", 2.0)
		return true
	owed = false
	_begin()
	return true


func _begin() -> void:
	_hush_keeper()
	_town.set_aim(false)
	_town.set_move_input(Vector2.ZERO)
	_town._hud.toast("A hot bath - " + price(), 2.0)
	_town._hud.show_crosshair = false
	_done_once = false
	_way = [Vector2(FRONT_X, BAYS[bay].step), Vector2(STAND_X, BAYS[bay].step)]
	if bay == 2:
		_way.push_front(Vector2(0.55, -4.55))        # round the corner of her counter
	_to(Part.WALK_IN)


func _to(next: int) -> void:
	part = next
	t = 0.0


## Everything back as it was: his place, his eyes, his hands, the curtain and the music.
func _leave() -> void:
	release(bay, ME)
	if bay >= 0:
		_steam[bay].emitting = false
	_stop_song()
	_shade.visible = false
	_shade.modulate.a = 0.0
	_town.eye_height = GoldTownChamber.FPS_EYE_HEIGHT
	_town._hud.show_crosshair = true
	_town.release_look()
	bay = -1
	_way.clear()
	_to(Part.NONE)


## The story or the law needs him: out of the bay at once. A bath he did not get stays paid for.
func cancel() -> void:
	if not busy():
		return
	owed = not _done_once
	if volume(bay).grow(0.2).has_point(Ep2GoldTown.world_to_local(PIECE, _town._player_pos) + Vector3.UP * 0.5):
		_place(Vector2(FRONT_X, BAYS[bay].step))
	_leave()


# --- each frame -------------------------------------------------------------------------------------------------------------------

## `in_room`: he is in the bathhouse; `free`: nobody else has the floor; `story_calls`: a scene, a fight or an arrest needs him now.
func tick(delta: float, in_room: bool, free: bool, story_calls: bool = false) -> void:
	focus = in_room and free
	if busy() and (story_calls or not in_room):
		cancel()
	if not focus and _wait > 0.0:
		_hush_keeper()
		said.pop_back()
	_wait = maxf(0.0, _wait - delta)
	if _wait == 0.0 and keeper.current_clip() == "greet":
		keeper.hold_clip("Idle")
	if not in_room:
		_out = true
	elif _out:
		_out = false
		said.erase(BYE)
	_step_bath(delta)
	_move_curtains(delta)
	if focus and not busy() and _wait == 0.0:
		_talk()


func _step_bath(delta: float) -> void:
	if not busy():
		return
	t += delta
	var b: Dictionary = BAYS[bay]
	match part:
		Part.WALK_IN:
			_look(Vector3(2.9, 1.1, b.step))
			if _walk(delta):
				_to(Part.SHUT)
		Part.SHUT:
			_look(Vector3(RAIL.x, 1.35, lerpf(b.step, b.tub, 0.4)))
			if shut[bay] >= 1.0 and t > 0.4:
				_to(Part.DARK_IN)
				_town._town_sfx("water_trough")
		Part.DARK_IN:
			_dark(t / DARK_S)
			if t >= DARK_S + 0.25:
				_place(Vector2(SIT.x, b.tub))
				_town.eye_height = SIT_EYE
				_face(Vector3(WALL_X, 0.85, b.tub))
				_steam[bay].emitting = true
				_sung = -1.0
				_to(Part.SOAK)
		Part.SOAK:
			_dark(1.0 - t / DARK_S)
			_place(Vector2(SIT.x, b.tub))
			var side: float = sin(maxf(0.0, t - 2.0) * 0.42)
			_look(Vector3(WALL_X, 0.86 + 0.25 * absf(side), float(b.tub) + 1.3 * side), 1.2)
			if t >= SETTLE_S and _sing(delta):
				_done_once = true
				_to(Part.DARK_OUT)
		Part.DARK_OUT:
			_dark(t / DARK_S)
			if t >= DARK_S + 0.25:
				_place(Vector2(STAND_X, b.step))
				_town.eye_height = GoldTownChamber.FPS_EYE_HEIGHT
				_face(Vector3(RAIL.x, 1.35, b.step))
				_steam[bay].emitting = false
				_to(Part.OPEN)
		Part.OPEN:
			_dark(1.0 - t / DARK_S)
			if shut[bay] <= 0.0 and t > DARK_S:
				_way = [Vector2(FRONT_X, b.step)]
				_to(Part.WALK_OUT)
		Part.WALK_OUT:
			_look(Vector3(-1.4, 1.4, -6.2))
			if _walk(delta):
				baths += 1
				said.erase(BYE)
				_leave()


## One step of the chorus. True when it is over (or, without a recording, when he has soaked long enough).
func _sing(delta: float) -> bool:
	if _sung < 0.0:
		if (AudioManager.is_voice_playing() or Ep2LbSays.busy(_town)) and t < SETTLE_S + 6.0:
			return false
		_sung = 0.0
		var take: AudioStream = load(song_path) as AudioStream if ResourceLoader.exists(song_path) else null
		song_missing = take == null
		if take != null:
			song.stream = take
			song.volume_db = 0.0
			song.play(CHORUS_FROM)
			songs += 1
			AudioManager.duck_for_speech(CHORUS_TO - CHORUS_FROM, HUSH_DB)
		return false
	_sung += delta
	if song_missing:
		return _sung >= QUIET_SOAK_S
	# A browser reports a frozen position, so his own clock counts; a position that runs ahead of it (a slow frame) ends the chorus on time.
	if maxf(_sung, song.get_playback_position() - CHORUS_FROM if song.playing else 0.0) < CHORUS_TO - CHORUS_FROM:
		return false
	_stop_song()
	return true


func _stop_song() -> void:
	if song.playing:
		song.stop()
		AudioManager.duck_for_speech(0.1, HUSH_DB)   # the town's music comes back after the usual breath


# --- his body ---------------------------------------------------------------------------------------------------------------------

func _place(at: Vector2) -> void:
	var w: Vector3 = Ep2GoldTown.local_to_world(PIECE, Vector3(at.x, 0.0, at.y))
	_town._player_pos.x = w.x
	_town._player_pos.z = w.z


func _walk(delta: float) -> bool:
	if _way.is_empty():
		return true
	var l: Vector3 = Ep2GoldTown.world_to_local(PIECE, _town._player_pos)
	var at: Vector2 = Vector2(l.x, l.z).move_toward(_way[0], PACE * delta)
	_place(at)
	_town._moving = true
	_town._walk_phase += delta * 9.5
	if at.is_equal_approx(_way[0]):
		_way.pop_front()
	return _way.is_empty()


func _look(at: Vector3, rate: float = 5.0) -> void:
	_town.look_toward(_town.to_local(Ep2GoldTown.local_to_world(PIECE, at)), rate)


func _face(at: Vector3) -> void:
	_town.release_look()
	var d: Vector3 = _town.to_local(Ep2GoldTown.local_to_world(PIECE, at)) - (_town._player_pos + Vector3.UP * _town.eye_height)
	_town._look_yaw = atan2(d.x, d.z)
	_town._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())


func _dark(k: float) -> void:
	_shade.modulate.a = clampf(k, 0.0, 1.0)
	_shade.visible = _shade.modulate.a > 0.0


# --- the attendant ----------------------------------------------------------------------------------------------------------------

func _talk() -> void:
	var id: String = ""
	if baths > 0 and _done_once and not said.has(BYE):
		id = BYE
		_done_once = false
	elif not said.has(HELLO):
		id = HELLO
	elif not said.has(EXPLAIN) and at_counter():
		id = EXPLAIN
	if id == "":
		return
	said.append(id)
	_town._give_dialogue_the_floor()
	var take: AudioStream = Ep2TownVoiceBank.stream(id)
	var text: String = str(Ep2TownVoiceBank.LINES.get(id, {}).get("text", ""))
	if take != null:
		_wait = Ep2Speech.pace(id, text)
		Ep2Speech.play_3d(voice, take, keeper.position.distance_to(_town._player_pos), Ep2Speech.HEARD_M, Ep2Speech.TOWN_TALK_DUCK_DB, id)
		_town._hud.speech("Bath attendant: " + text, _wait, Ep2Speech.hide_caption(id))
	else:
		_wait = NOTE_S
		voice.stream = _silence(NOTE_S)               # the mouth follows a player: this one carries the length of the line and no sound
		voice.play()
		var mouth: Ep2Mouth = Ep2Mouth.of(keeper)
		if mouth != null:
			mouth._begin(id, voice, voice.stream)
		_town._hud.toast(str(NOTES[id]).replace("%s", price()), NOTE_S)
	if id == HELLO:
		keeper.hold_clip("Greet")


func _hush_keeper() -> void:
	if voice.playing:
		voice.stop()
	_wait = 0.0


static func _silence(seconds: float) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_8_BITS
	s.mix_rate = 8000
	var data := PackedByteArray()
	data.resize(int(seconds * 8000.0))
	s.data = data
	return s


# --- the plain curtains, for a pack whose kit has no CAD ones ---------------------------------------------------------------------------

static func _cloth(run: float, yaw: float) -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.03, 2.28, run)
	m.mesh = box
	m.position = Basis(Vector3.UP, yaw) * Vector3(0.0, 1.25, -run * 0.5)
	m.rotation.y = yaw
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.50, 0.06, 0.05)
	mat.roughness = 0.9
	m.material_override = mat
	n.add_child(m)
	return n


static func _plain_bays(root: Node3D) -> void:
	for z in [BAYS[0].from, BAYS[1].from, BAYS[2].from, BAYS[2].to]:
		var n: Node3D = _cloth(WALL_X - RAIL.x, -PI * 0.5)
		n.name = "BathPlainSide"
		n.transform = Ep2GoldTown.building_xform(Ep2GoldTown.entry(PIECE)) * Transform3D(Basis.IDENTITY, Vector3(RAIL.x, RAIL.y, z))
		root.add_child(n, true)
