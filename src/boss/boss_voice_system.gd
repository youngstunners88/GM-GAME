extends Node
## Boss taunt playback (autoload). Non-repeating random line per category, with
## a per-boss cooldown; a missing file is skipped silently.

const VOICE_DIR := "res://src/assets/sounds/voice/boss/"
## Above the hero's +6 dB barks.
const PLAYER_VOLUME_DB := 9.0

## Per-boss trim on top of PLAYER_VOLUME_DB, in dB.
const BOSS_GAIN_DB := {
	"tax": 0.0,       # Auditor — not complained about, left exactly as shipped
	"crystal": -4.0,  # Distributor — the "2nd boss is too loud" fix
	"bandit": 0.0,    # Claim Jumper — not complained about
}
## Minimum gap between any two lines from the same boss.
const COOLDOWN := 2.2
## Ambient taunt cadence window (seconds).
const AMBIENT_MIN := 8.0
const AMBIENT_MAX := 12.0

## How hard the music ducks while a boss line is speaking, and how long the
## duck takes to release after the line ends. Boss VO is dialogue — it wins
## over the track, the same way AudioManager.play_voice ducks for the announcer.
const MUSIC_DUCK_DB := -14.0
const DUCK_RELEASE := 0.35

## Non-positional so distance never attenuates a boss line.
var _player: AudioStreamPlayer
var _music_bus := -1
var _music_db_normal := 0.0
var _duck_timer := 0.0
var _cooldown := 0.0
var _ambient_timer := 0.0
var _active_boss: Node2D = null
var _active_boss_id := ""
## Last line per "boss:category", so no taunt plays twice in a row.
var _last_idx: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	# "Voice" bus if the project defines one, else SFX. A dedicated bus lets the
	# mix treat dialogue separately from coin pings and axe hits.
	_player.bus = "Voice" if AudioServer.get_bus_index("Voice") != -1 else "SFX"
	_player.volume_db = PLAYER_VOLUME_DB  # was default 0 dB → bosses were inaudible
	add_child(_player)
	_music_bus = AudioServer.get_bus_index("Music")
	if _music_bus != -1:
		_music_db_normal = AudioServer.get_bus_volume_db(_music_bus)
	_player.finished.connect(_on_line_finished)

func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta
	# Ambient taunts while a boss is alive and on-screen.
	if is_instance_valid(_active_boss) and _active_boss_id != "":
		_ambient_timer -= delta
		if _ambient_timer <= 0.0:
			_ambient_timer = randf_range(AMBIENT_MIN, AMBIENT_MAX)
			say(_active_boss, _active_boss_id, "taunt")

## Register/clear the boss whose ambient taunts should fire. Call on spawn.
func set_active(boss: Node2D, boss_id: String) -> void:
	_active_boss = boss
	_active_boss_id = boss_id
	_ambient_timer = randf_range(AMBIENT_MIN, AMBIENT_MAX)

func clear_active() -> void:
	_active_boss = null
	_active_boss_id = ""

## Play a random line of `category` for `boss_id`, positioned at `source`.
## `force` bypasses the cooldown (use for intro/death/phase — story beats).
func line_paths(boss_id: String, category: String) -> Array[String]:
	var out: Array[String] = []
	for idx in int(BossVoiceData.COUNTS.get(boss_id, {}).get(category, 0)):
		out.append("%s%s_%s_%d.mp3" % [VOICE_DIR, boss_id, category, idx])
	return out

func say(source: Node2D, boss_id: String, category: String, force: bool = false) -> void:
	if not force and _cooldown > 0.0:
		return
	var count: int = BossVoiceData.COUNTS.get(boss_id, {}).get(category, 0)
	if count <= 0:
		return
	var key := "%s:%s" % [boss_id, category]
	var idx := randi() % count
	if count > 1 and idx == int(_last_idx.get(key, -1)):
		idx = (idx + 1 + (randi() % (count - 1))) % count
	_last_idx[key] = idx
	var path := "%s%s_%s_%d.mp3" % [VOICE_DIR, boss_id, category, idx]
	if not ResourceLoader.exists(path):
		return
	var stream := load(path)
	if stream == null:
		return
	_player.stream = stream
	# Apply this boss's own trim (see BOSS_GAIN_DB). Set per line rather than
	# once in _ready because a single shared player serves all three bosses.
	_player.volume_db = PLAYER_VOLUME_DB + float(BOSS_GAIN_DB.get(boss_id, 0.0))
	# `source` is unused: playback is non-positional.
	_player.play()
	_duck_music(true)
	_cooldown = COOLDOWN

## Duck the music while a boss speaks; restore the prior level after.
func _duck_music(on: bool) -> void:
	if _music_bus == -1:
		return
	if on:
		if _duck_timer <= 0.0:
			_music_db_normal = AudioServer.get_bus_volume_db(_music_bus)
		_duck_timer = 1.0
		AudioServer.set_bus_volume_db(_music_bus, _music_db_normal + MUSIC_DUCK_DB)
	else:
		_duck_timer = 0.0
		AudioServer.set_bus_volume_db(_music_bus, _music_db_normal)

func _on_line_finished() -> void:
	# Small release so back-to-back lines don't pump the music up and down.
	await get_tree().create_timer(DUCK_RELEASE).timeout
	if not _player.playing:
		_duck_music(false)
