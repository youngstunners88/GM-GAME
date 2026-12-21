class_name Ep2HoofSound
extends Node

const DIR := "res://src/episode2/extras/audio/horse/"
## [file, centre speed m/s, low edge, high edge]: the band where this gait is heard (triangular fade between neighbours).
const GAITS: Array = [
	["horse_walk_loop.ogg", 1.6, 0.15, 3.2],
	["horse_trot_loop.ogg", 3.6, 2.2, 5.4],
	["horse_gallop_loop.ogg", 6.6, 4.6, 99.0],
]
const MAX_DB := -4.0
const FADE := 6.0                           # per second: volume follows the pace quickly but never clicks

var _players: Array = []
var _falls: Ep2HoofFalls = null
var _retry: float = 0.0
var _level: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])


func _ready() -> void:
	for g in GAITS:
		var p := AudioStreamPlayer.new()
		p.name = "Hoof_" + str(g[0]).get_basename()
		p.bus = "SFX"
		var path: String = DIR + str(g[0])
		var stream: AudioStream = load(path) as AudioStream if ResourceLoader.exists(path) else null
		if stream is AudioStreamOggVorbis:
			(stream as AudioStreamOggVorbis).loop = true
		p.stream = stream
		p.volume_db = -80.0
		add_child(p)
		_players.append(p)


## The weight (0..1) each gait should have at `speed`.
static func weights(speed: float) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0, 0.0, 0.0])
	if speed < 0.15:
		return out
	for i in GAITS.size():
		var g: Array = GAITS[i]
		var c: float = float(g[1])
		var lo: float = float(g[2])
		var hi: float = float(g[3])
		if speed <= lo or speed >= hi:
			continue
		out[i] = (speed - lo) / (c - lo) if speed < c else (1.0 if i == GAITS.size() - 1 else (hi - speed) / (hi - c))
	var total: float = 0.0
	for w in out:
		total += w
	if total > 0.0:
		for i in out.size():
			out[i] /= total
	return out


## Drive it: `speed` is the horse's ground speed in m/s (0 when he is not riding).
func step(delta: float, speed: float) -> void:
	var want: PackedFloat32Array = weights(speed)
	if Ep2HoofFalls.available():
		# single hoof falls with uneven timing; the gait levels still follow the pace for gait()
		if _falls == null:
			_falls = Ep2HoofFalls.new()
			_falls.positional = false
			_falls.set_process(false)
			add_child(_falls)
			for p in _players:
				(p as AudioStreamPlayer).stop()
		for i in _level.size():
			_level[i] = move_toward(_level[i], want[i], FADE * delta)
		_falls.step(delta, speed)
		if speed >= Ep2HoofFalls.MOVING:
			Ep2HoofFalls.rider_flat_until = Time.get_ticks_msec() + 250
		return
	for i in _players.size():
		var p: AudioStreamPlayer = _players[i]
		_level[i] = move_toward(_level[i], want[i], FADE * delta)
		if p.stream == null:
			_retry -= delta
			if _retry <= 0.0:                  # the extras pack may still be streaming in: look again now and then
				_retry = 2.0
				var path: String = DIR + str((GAITS[i] as Array)[0])
				if ResourceLoader.exists(path):
					p.stream = load(path) as AudioStream
					if p.stream is AudioStreamOggVorbis:
						(p.stream as AudioStreamOggVorbis).loop = true
			continue
		if _level[i] > 0.001:
			if not p.playing:
				p.play(randf() * 0.5)
			p.volume_db = MAX_DB + linear_to_db(_level[i])
			var c: float = float((GAITS[i] as Array)[1])
			p.pitch_scale = clampf(speed / c, 0.85, 1.15)
		elif p.playing:
			p.stop()


## The loudest gait now ("" when silent) - for tests.
func gait() -> String:
	var best: int = -1
	var lvl: float = 0.001
	for i in _level.size():
		if _level[i] > lvl:
			lvl = _level[i]
			best = i
	return "" if best < 0 else str((GAITS[best] as Array)[0]).get_basename().replace("horse_", "").replace("_loop", "")


## Silent at once: the room he rode is parked (process disabled), left, or freed. A non-positional loop would otherwise go on drumming
## under the next room (parking only stops 3D players).
func silence() -> void:
	if _falls != null:
		_falls.silence()
	for i in _players.size():
		_level[i] = 0.0
		var p: AudioStreamPlayer = _players[i]
		if p.playing:
			p.stop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_DISABLED or what == NOTIFICATION_EXIT_TREE or what == NOTIFICATION_PAUSED:
		silence()
