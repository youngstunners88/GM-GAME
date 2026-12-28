extends Node

var music_bus: int = 0
var sfx_bus: int = 0
var current_music_player: AudioStreamPlayer = null

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    music_bus = AudioServer.get_bus_index("Music")
    sfx_bus = AudioServer.get_bus_index("SFX")
    # Create buses if they don't exist
    if music_bus == -1:
        AudioServer.add_bus(-1)
        AudioServer.set_bus_name(AudioServer.bus_count - 1, "Music")
        music_bus = AudioServer.get_bus_index("Music")
    if sfx_bus == -1:
        AudioServer.add_bus(-1)
        AudioServer.set_bus_name(AudioServer.bus_count - 1, "SFX")
        sfx_bus = AudioServer.get_bus_index("SFX")
    _setup_ep2_buses()
    _setup_reverb()

const EP2_BUSES := ["Ambience", "Mechanical", "Threat", "Action", "Score", "VO", "UI"]

var ep2_buses: Dictionary = {}

func _setup_ep2_buses() -> void:
    for bus_name in EP2_BUSES:
        var idx: int = AudioServer.get_bus_index(bus_name)
        if idx == -1:
            AudioServer.add_bus(-1)
            idx = AudioServer.bus_count - 1
            AudioServer.set_bus_name(idx, bus_name)
        ep2_buses[bus_name] = idx

func ep2_bus(bus_name: String) -> int:
    if ep2_buses.has(bus_name):
        return int(ep2_buses[bus_name])
    push_warning("AudioManager: unknown Episode 2 bus %s — routing to SFX" % bus_name)
    return sfx_bus

## Duck the Score bus while the runner is loud, and restore it in the chambers.
## The brief asks for exactly this: "Runner sections may duck Score and raise
## Mechanical/Threat."
func ep2_set_score_duck(ducked: bool) -> void:
    var idx: int = ep2_bus("Score")
    if idx >= 0:
        AudioServer.set_bus_volume_db(idx, -9.0 if ducked else 0.0)

# ---- Environmental reverb -------------------------------------------------
# One Reverb effect on the SFX bus; each realm sets its own room feel.
var _reverb: AudioEffectReverb

const REVERB_PROFILES := {
    "forest": 0.2,   # light open-air reflections (Level 1)
    "cave": 0.6,     # heavy wet cavern echo (Level 2 Crystal Caverns)
    "mine": 0.35,    # timber-and-rock mine shafts (Level 3)
    "boss": 0.4,     # metallic arena presence
    "none": 0.0,
}

func _setup_reverb() -> void:
    _reverb = AudioEffectReverb.new()
    _reverb.wet = 0.0
    AudioServer.add_bus_effect(sfx_bus, _reverb)

## Set the environment reverb by realm name ("forest", "cave", "mine",
## "boss", "none"). Levels call this in _ready(); boss triggers switch to
## "boss" for the arena.
func set_reverb_profile(profile: String) -> void:
    if _reverb:
        _reverb.wet = REVERB_PROFILES.get(profile, 0.0)

## Active shuffle pool. When the current track ends, another is drawn from
## here (never the same track twice in a row while 2+ exist).
var _playlist: Array = []
var _last_track: String = ""

func launched_from_title() -> bool:
    return _last_track.is_empty() or _last_track.find("menu") != -1

## Education-room track: slow fade in on entering the stage, on repeat.
func play_room_music(path: String, fade_seconds: float = 2.5) -> void:
    play_playlist([path], true, fade_seconds)

var _crossfade_tween: Tween
var _region_tracks: Array = []
var _region_mix_seconds: float = 8.0

## Region beds overlap at the last eight seconds, alternating without replacing theme A.
func play_region_score(paths: Array, seconds: float = 8.0) -> void:
    var found: Array = paths.filter(func(p): return ResourceLoader.exists(p))
    if found.is_empty(): return
    if _region_tracks == found and not _override_active and is_instance_valid(current_music_player): return
    # Preserve the audible override as the outgoing deck, not its paused saved base.
    if _override_active and is_instance_valid(_override_player):
        _stop_music()
        current_music_player = _override_player
        _last_track = current_music_player.stream.resource_path
        _override_player = null
        _override_active = false
        _override_token += 1
        _saved_stream = null
        _saved_playlist = []
    if _last_track != str(found[0]) or not is_instance_valid(current_music_player):
        crossfade_music(str(found[0]), seconds)
    _region_tracks = found
    _region_mix_seconds = maxf(seconds, 0.5)
    _region_intro_mix = 0.0

var _clock_id: int = 0
var _clock_seconds: float = 0.0
var _clock_ms: int = 0
func _reset_music_clock(position: float = 0.0) -> void:
    _clock_id = current_music_player.get_instance_id() if is_instance_valid(current_music_player) else 0
    _clock_seconds = position
    _clock_ms = Time.get_ticks_msec()
func _update_music_clock() -> void:
    if not is_instance_valid(current_music_player): return
    var now: int = Time.get_ticks_msec()
    if _clock_id != current_music_player.get_instance_id():
        _reset_music_clock(maxf(current_music_player.get_playback_position(),0.0))
    elif current_music_player.playing and not current_music_player.stream_paused:
        _clock_seconds += maxf(0.0,float(now-_clock_ms)/1000.0)
        _clock_seconds = maxf(_clock_seconds,current_music_player.get_playback_position())
    _clock_ms = now
func get_music_position() -> float:
    _update_music_clock()
    return _clock_seconds
func _process(delta: float) -> void:
    _update_music_clock()
    _smooth_duck(delta)
    if _region_tracks.is_empty() or _override_active or not is_instance_valid(current_music_player): return
    var deck: AudioStreamPlayer = current_music_player
    if not deck.playing or deck.stream_paused or deck.stream == null: return
    var length: float = deck.stream.get_length()
    var tail: float = _region_tail_seconds()
    if length > tail * 2.0 and length - _clock_seconds <= tail:
        advance_region_score()

## Plays `intro` once, then goes straight into the `paths` rotation (an `intro_mix`-second blend at the intro's tail).
func play_region_intro(intro: String, paths: Array, intro_mix: float = 1.5, seconds: float = 8.0, mix_in: float = 2.0) -> void:
    var found: Array = paths.filter(func(p): return ResourceLoader.exists(p))
    if not ResourceLoader.exists(intro):
        play_region_score(found, seconds)
        return
    if _override_active and is_instance_valid(_override_player):
        _stop_music()
        current_music_player = _override_player
        _last_track = current_music_player.stream.resource_path
        _override_player = null
        _override_active = false
        _override_token += 1
        _saved_stream = null
        _saved_playlist = []
    crossfade_music(intro, mix_in)
    _region_tracks = found
    _region_mix_seconds = maxf(seconds, 0.5)
    _region_intro_mix = maxf(intro_mix, 0.3)

var _region_intro_mix: float = 0.0

func _region_tail_seconds() -> float:
    if _region_intro_mix > 0.0 and not _region_tracks.has(_last_track):
        return _region_intro_mix
    return _region_mix_seconds

func advance_region_score() -> void:
    if _region_tracks.is_empty() or _override_active: return
    var tracks: Array = _region_tracks.duplicate()
    var next: String = str(tracks[(tracks.find(_last_track) + 1) % tracks.size()])
    var seconds: float = _region_tail_seconds()
    _region_intro_mix = 0.0
    crossfade_music(next, seconds)
    _region_tracks = tracks

func crossfade_music(path: String, seconds: float = 4.0) -> void:
    _region_tracks = []
    if not ResourceLoader.exists(path):
        return
    var stream: AudioStream = load(path)
    if stream == null:
        return
    _drop_override_for_new_music()
    _stop_ambient()
    _kill_music_level_tween()
    if _crossfade_tween != null and _crossfade_tween.is_valid(): _crossfade_tween.kill()
    # An interrupted DJ mix has two audible sources. Preserve both, bounded
    # to two outgoing decks; ordinary transitions still have only one.
    var decks: Array[AudioStreamPlayer] = []
    for deck in _retiring:
        if is_instance_valid(deck): decks.append(deck)
    if is_instance_valid(current_music_player) and not decks.has(current_music_player): decks.append(current_music_player)
    for deck in decks:
        if deck.has_meta("music_fade"):
            var fade: Tween = deck.get_meta("music_fade")
            if fade != null and fade.is_valid(): fade.kill()
            deck.remove_meta("music_fade")
    decks.sort_custom(func(a: AudioStreamPlayer,b: AudioStreamPlayer): return a.volume_db > b.volume_db)
    while decks.size() > 2:
        var quiet: AudioStreamPlayer = decks.pop_back()
        quiet.stop()
        quiet.queue_free()
    _retiring = decks.duplicate()
    var refs: Array = []
    var amplitudes: Array[float] = []
    # Each outgoing deck's level with the speech duck taken OUT (its share of an un-ducked mix), so the blend can put the
    # duck back in as one smooth gain on every deck. A deck that starts the blend ducked comes back up with the line's end
    # instead of staying 12 dB down to the last second.
    var duck_at_start: float = maxf(db_to_linear(_duck_smooth_db), 0.00001)
    for deck in decks:
        if deck.finished.is_connected(_on_music_track_finished): deck.finished.disconnect(_on_music_track_finished)
        refs.append(weakref(deck))
        var amplitude: float = db_to_linear(deck.volume_db)
        amplitudes.append(minf(amplitude / duck_at_start, 4.0))
    _playlist = [path]
    _last_track = path
    var fresh := AudioStreamPlayer.new()
    fresh.bus = "Music"
    fresh.stream = stream
    fresh.volume_db = -80.0
    add_child(fresh)
    fresh.play()
    fresh.finished.connect(_on_music_track_finished)
    current_music_player = fresh
    _crossfade_deck_id = fresh.get_instance_id()
    _reset_music_clock()
    var fresh_ref: WeakRef = weakref(fresh)
    var step := func(t: float) -> void:
        var incoming: AudioStreamPlayer = fresh_ref.get_ref()
        if incoming == null or current_music_player != incoming: return
        var duck: float = db_to_linear(_duck_smooth_db)
        incoming.volume_db = linear_to_db(maxf(duck * sin(t * PI * 0.5), 0.00001))
        for i in refs.size():
            var outgoing: AudioStreamPlayer = refs[i].get_ref()
            if outgoing != null:
                outgoing.volume_db = linear_to_db(maxf(minf(amplitudes[i] * duck, 1.0) * cos(t * PI * 0.5),0.00001))
    _crossfade_tween = fresh.create_tween()
    _crossfade_tween.tween_method(step, 0.0, 1.0, maxf(seconds, 0.5))
    _crossfade_tween.finished.connect(func() -> void:
        # the blend owned the level until now: settle on the duck's real target (a line may have ended mid-ramp)
        if fresh_ref.get_ref() != null and current_music_player == fresh_ref.get_ref():
            _crossfade_deck_id = 0
            _tween_music_to(_music_rest_db(), maxf(0.3, absf(_music_rest_db() - _duck_smooth_db) / _duck_rate(_music_rest_db() < _duck_smooth_db)))
        for reference in refs:
            var outgoing: AudioStreamPlayer = reference.get_ref()
            if outgoing != null and _retiring.has(outgoing):
                _retiring.erase(outgoing)
                outgoing.queue_free())

## Fade the current music out over `seconds` and stop (leaving a stage).
func fade_out_music(seconds: float = 1.6) -> void:
    _region_tracks = []
    _playlist = []
    _duck_out_music(seconds)

func play_track_from(path: String, position: float = 0.0, fade_in_seconds: float = 0.15) -> void:
    _region_tracks = []
    if not ResourceLoader.exists(path):
        return
    _drop_override_for_new_music()
    _stop_ambient()
    _stop_music()
    var stream: AudioStream = load(path)
    if stream == null:
        return
    _playlist = [path]
    _last_track = path
    current_music_player = AudioStreamPlayer.new()
    current_music_player.bus = "Music"
    current_music_player.stream = stream
    add_child(current_music_player)
    var start_at: float = clampf(position, 0.0, maxf(stream.get_length() - 0.5, 0.0))
    current_music_player.volume_db = -30.0 if fade_in_seconds > 0.0 else _music_rest_db()
    if fade_in_seconds > 0.0:
        _tween_music_to(_music_rest_db(), fade_in_seconds)
    current_music_player.play(start_at)
    _reset_music_clock(start_at)
    current_music_player.finished.connect(_on_music_track_finished)

## Play a single track on repeat (routed through the shuffle system).
func play_music(path: String) -> void:
    play_playlist([path])

func play_playlist(paths: Array, force_first: bool = false, fade_seconds: float = 1.0) -> void:
    _region_tracks = []
    var found: Array = []
    for p in paths:
        # Tracks may be absent in dev builds — degrade silently instead of
        # logging "No loader found" errors for files not in the pck yet.
        if ResourceLoader.exists(p):
            found.append(p)
    # A new base-music request (level/boss/menu) supersedes any Blaze override
    # or ambient loop (Smoke Lounge) still playing.
    _drop_override_for_new_music()
    _stop_ambient()
    _duck_out_music()
    _playlist = found
    if _playlist.is_empty():
        return
    _play_next_in_playlist(true, force_first, fade_seconds)

var _retiring: Array[AudioStreamPlayer] = []

## Hard-stop anything still fading from an earlier switch. Called before
## starting a new fade so at most ONE outgoing track can ever be audible.
func _purge_retiring() -> void:
    for pl: AudioStreamPlayer in _retiring:
        if is_instance_valid(pl):
            pl.stop()
            pl.queue_free()
    _retiring.clear()

func _duck_out_music(seconds: float = 0.45) -> void:
    _purge_retiring()
    _kill_music_level_tween()       # a duck/restore still running on the outgoing player must not fight its fade-out
    if current_music_player and is_instance_valid(current_music_player):
        var old := current_music_player
        _retiring.append(old)
        var tween := old.create_tween()
        old.set_meta("music_fade",tween)
        # 0.45s, not 0.8s: shorter overlap with the incoming track's fade-in,
        # so a switch reads as a transition rather than two songs playing.
        tween.tween_property(old, "volume_db", -32.0 if seconds <= 0.45 else -60.0, seconds)
        tween.finished.connect(func() -> void:
            _retiring.erase(old)
            if is_instance_valid(old):
                old.queue_free())
    current_music_player = null

func _stop_music() -> void:
    _purge_retiring()
    _kill_music_level_tween()
    if current_music_player and is_instance_valid(current_music_player):
        current_music_player.stop()
        current_music_player.queue_free()
    current_music_player = null

func _play_next_in_playlist(fade_in: bool = false, force_first: bool = false, fade_seconds: float = 1.0) -> void:
    var path: String
    if force_first and not _playlist.is_empty():
        path = _playlist[0]
    else:
        var candidates: Array = _playlist
        if _playlist.size() > 1:
            candidates = _playlist.filter(func(p): return p != _last_track)
        path = candidates[randi() % candidates.size()]
    var stream := load(path)
    if not stream:
        return
    _last_track = path
    current_music_player = AudioStreamPlayer.new()
    current_music_player.bus = "Music"
    current_music_player.stream = stream
    add_child(current_music_player)
    if fade_in:
        current_music_player.volume_db = -12.0 if fade_seconds <= 1.0 else -50.0
        _tween_music_to(_music_rest_db(), fade_seconds)     # fades in only as far as a speech in progress allows
    else:
        current_music_player.volume_db = _music_rest_db()   # a track that loops mid-speech stays under the voice
    current_music_player.play()
    _reset_music_clock()
    current_music_player.finished.connect(_on_music_track_finished)

func _on_music_track_finished() -> void:
    if current_music_player and is_instance_valid(current_music_player):
        current_music_player.queue_free()
    current_music_player = null
    # Don't auto-advance the base playlist while a music override (Blaze) owns
    # the music — the override has its own player. It resumes on release.
    if _override_active:
        return
    if not _region_tracks.is_empty():
        advance_region_score()
        return
    if not _playlist.is_empty():
        _play_next_in_playlist()


var _override_active: bool = false
var _override_token: int = 0
var _override_player: AudioStreamPlayer = null
# Saved base-music context to restore on release.
var _saved_playlist: Array = []
var _saved_last_track: String = ""
var _saved_stream: AudioStream = null
var _saved_position: float = 0.0

func push_music_override(path: String) -> int:
    _override_token += 1
    var my_token := _override_token
    var resolved := path
    if not ResourceLoader.exists(resolved):
        resolved = _resolve_audio(path.get_basename())
    if resolved == "" or not ResourceLoader.exists(resolved):
        # No Blaze track available — leave base music alone, but still claim
        # the override slot so the game's paired release is well-defined.
        _override_active = true
        return my_token
    var stream := load(resolved)
    if stream == null:
        _override_active = true
        return my_token
    # Save + PAUSE the base track (position preserved for resume).
    if current_music_player and is_instance_valid(current_music_player):
        _saved_stream = current_music_player.stream
        _saved_position = get_music_position() if not _region_tracks.is_empty() else current_music_player.get_playback_position()
        _saved_playlist = _playlist.duplicate()
        _saved_last_track = _last_track
        current_music_player.stream_paused = true
    else:
        _saved_stream = null
        _saved_playlist = _playlist.duplicate()
        _saved_last_track = _last_track
    _override_active = true
    _clear_override_player()
    _override_player = AudioStreamPlayer.new()
    _override_player.bus = "Music"
    _override_player.stream = stream
    if stream is AudioStreamOggVorbis:
        (stream as AudioStreamOggVorbis).loop = true
    elif stream is AudioStreamMP3:
        (stream as AudioStreamMP3).loop = true
    add_child(_override_player)
    _override_player.volume_db = -8.0
    var tw := _override_player.create_tween()
    tw.tween_property(_override_player, "volume_db", _music_rest_db(), 0.4)
    _override_player.play()
    return my_token

func release_music_override(token: int) -> void:
    if token != _override_token or not _override_active:
        return
    _override_active = false
    _clear_override_player()
    # Resume the base track from where it paused, if it still exists.
    if current_music_player and is_instance_valid(current_music_player):
        current_music_player.stream_paused = false
        return
    # Base player was freed (scene change, etc.) — rebuild from saved context.
    _playlist = _saved_playlist
    _last_track = _saved_last_track
    if _saved_stream != null:
        current_music_player = AudioStreamPlayer.new()
        current_music_player.bus = "Music"
        current_music_player.stream = _saved_stream
        add_child(current_music_player)
        current_music_player.play(_saved_position)
        _reset_music_clock(_saved_position)
        current_music_player.finished.connect(_on_music_track_finished)
    elif not _playlist.is_empty():
        _play_next_in_playlist(true)
    _saved_stream = null

func discard_music_override(token: int) -> void:
    if token != _override_token or not _override_active:
        return
    _override_active = false
    _clear_override_player()
    _purge_retiring()
    if current_music_player and is_instance_valid(current_music_player):
        current_music_player.stop()
        current_music_player.queue_free()
    current_music_player = null
    _saved_stream = null
    _saved_playlist = []

func release_music_override_faded(token: int, seconds: float = 0.35) -> void:
    if token != _override_token or not _override_active:
        return
    _override_active = false
    seconds = maxf(seconds, 0.01)
    # 1. The override track fades out and frees itself. It is detached from the
    #    single _override_player slot first and parked in _retiring, so a later
    #    push / purge can still hard-stop it and nothing leaks.
    var outgoing: AudioStreamPlayer = _override_player
    _override_player = null
    if outgoing and is_instance_valid(outgoing):
        _retiring.append(outgoing)
        var out_tw := outgoing.create_tween()
        outgoing.set_meta("music_fade",out_tw)
        out_tw.tween_property(outgoing, "volume_db", -40.0, seconds)
        out_tw.finished.connect(func() -> void:
            _retiring.erase(outgoing)
            if is_instance_valid(outgoing):
                outgoing.stop()
                outgoing.queue_free())
    # 2. The base track resumes, fading in. A speaking announcer keeps it ducked.
    if current_music_player and is_instance_valid(current_music_player):
        current_music_player.volume_db = -30.0
        current_music_player.stream_paused = false
        _tween_music_to(_music_rest_db(), seconds)
        _saved_stream = null
        _saved_playlist = []
        return
    # The base player was freed (scene change, etc.): rebuild from the saved context.
    _playlist = _saved_playlist
    _last_track = _saved_last_track
    if _saved_stream != null:
        current_music_player = AudioStreamPlayer.new()
        current_music_player.bus = "Music"
        current_music_player.stream = _saved_stream
        add_child(current_music_player)
        current_music_player.volume_db = -30.0
        _tween_music_to(_music_rest_db(), seconds)
        current_music_player.play(_saved_position)
        _reset_music_clock(_saved_position)
        current_music_player.finished.connect(_on_music_track_finished)
    elif not _playlist.is_empty():
        _play_next_in_playlist(true)
    _saved_stream = null
    _saved_playlist = []

func current_bed_path() -> String:
    if _override_active or not (current_music_player and is_instance_valid(current_music_player)):
        return ""
    if current_music_player.stream_paused or _playlist.is_empty():
        return ""
    return str(_playlist[0])

func is_playing_playlist(paths: Array) -> bool:
    var found: Array = []
    for p in paths:
        if ResourceLoader.exists(p):
            found.append(p)
    if found.is_empty() or _override_active:
        return false
    if not (current_music_player and is_instance_valid(current_music_player)):
        return false
    if current_music_player.stream_paused:
        return false
    return _playlist == found

func _clear_override_player() -> void:
    if _override_player and is_instance_valid(_override_player):
        _override_player.stop()
        _override_player.queue_free()
    _override_player = null

## A new base-music call (level load, boss arena) supersedes any override —
## the override is dropped and the token bumped so its release no-ops.
func _drop_override_for_new_music() -> void:
    if _override_active:
        _override_active = false
        _override_token += 1
        _clear_override_player()
        _saved_stream = null
        _saved_playlist = []

## Resolve an SFX/VO id to a file: legacy .ogg first, then generated .mp3
## (the game-audio-forge pipeline outputs mp3 — Godot 4.3 plays it natively).
func _resolve_audio(base: String) -> String:
    for ext: String in [".wav", ".ogg", ".mp3"]:
        var path: String = base + ext
        if ResourceLoader.exists(path):
            return path
    return ""

## The recorded line's file, or "" when it is not in this build.
func voice_path(name: String) -> String:
    return _resolve_audio("res://src/assets/sounds/voice/" + name)

func play_sfx(name: String) -> void:
    var path := _resolve_audio("res://src/assets/sounds/" + name)
    if path == "":
        return
    var stream := load(path)
    if not stream:
        return
    var player := AudioStreamPlayer.new()
    player.bus = "SFX"
    player.stream = stream
    add_child(player)
    player.play()
    player.finished.connect(player.queue_free)

## A recorded line has begun on this player; Episode 2 speakers move their mouths to it.
signal voice_started(player: Node)

## Announcer voiceover (game-audio-forge pipeline). Ducks music −8dB while
## the line plays so the words always read, then restores. One line at a
## time: a new call replaces the current one.
var _voice_player: AudioStreamPlayer
const VOICE_DUCK_DB := -16.0
const VOICE_RESTORE_GRACE := 0.7
const GREETING_DUCK_DB := -12.0
## The recorded town takes are mastered ~-20 LUFS against -16 LUFS for the town theme; +2.5 dB lifts them level with the legacy
## announcer lines while every take stays under -0.3 dBTP (loudest measured take peaks at -2.8 dBTP).
const TOWN_TAKE_GAIN_DB := 2.5
const TOWN_TAKE_PEAK_DBTP := -2.8
var _voice_gen: int = 0
var _voice_ducking: bool = false
## Where the music sits while nobody is speaking (0) or under the current speech (the duck). EVERY music fade aims here.
var _duck_target_db: float = 0.0
## The ONE tween that owns current_music_player.volume_db. Starting a fade-in, a duck or a restore kills the previous one, so a
## track fading in (the forest -> town crossfade) can never pull the music back up over a line that started during its fade.
var _music_level_tween: Tween = null


func _music_rest_db() -> float:
    return _duck_target_db if _voice_ducking else 0.0


## The speech duck as a RAMP (dB), for anything that follows it frame by frame (a crossfade). Down in ~0.2 s, back up in
## ~0.5 s: the same times the plain duck / restore tweens use on a single deck.
const DUCK_DOWN_DB_PER_S := 80.0
const DUCK_UP_DB_PER_S := 32.0
## A line said on the move (the ride) settles the song instead of dropping it: a shallower duck, slow down and slower back up.
const SOFT_DUCK_DB := -11.0
const SOFT_DUCK_IN_S := 0.7
const SOFT_DUCK_OUT_S := 2.2
var _soft_duck: bool = false
var _duck_smooth_db: float = 0.0
var _crossfade_deck_id: int = 0

func _smooth_duck(delta: float) -> void:
    var target: float = _music_rest_db()
    _duck_smooth_db = move_toward(_duck_smooth_db, target, _duck_rate(target < _duck_smooth_db) * delta)


func _duck_rate(down: bool) -> float:
    if _soft_duck:
        return -SOFT_DUCK_DB / (SOFT_DUCK_IN_S if down else SOFT_DUCK_OUT_S)
    return DUCK_DOWN_DB_PER_S if down else DUCK_UP_DB_PER_S


## Is a crossfade still bringing the CURRENT deck in?
func _crossfading() -> bool:
    return _crossfade_tween != null and _crossfade_tween.is_valid() and _crossfade_tween.is_running() \
        and is_instance_valid(current_music_player) and current_music_player.get_instance_id() == _crossfade_deck_id


func _kill_music_level_tween() -> void:
    if _music_level_tween != null and _music_level_tween.is_valid():
        _music_level_tween.kill()
    _music_level_tween = null


func _tween_music_to(db: float, seconds: float, eased: bool = false) -> void:
    _kill_music_level_tween()
    if current_music_player == null or not is_instance_valid(current_music_player):
        return
    if _crossfading():
        return      # the blend sets this deck's level every frame and follows the duck itself: a second writer only fights it
    _music_level_tween = current_music_player.create_tween()
    var tw := _music_level_tween.tween_property(current_music_player, "volume_db", db, maxf(seconds, 0.01))
    if eased:       # a town talk's duck: the music settles down and comes back up on a sine, no corner at either end (F3)
        tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Is the music down for speech right now (a line, or a townsperson's greeting, plus its grace)? Ambient beds (the train) dip too.
func is_speech_ducking() -> bool:
    return _voice_ducking


## Is a speech line (announcer slot) playing right now?
func is_voice_playing() -> bool:
    return _voice_player != null and is_instance_valid(_voice_player) and _voice_player.playing


## Duck the music under a spoken line that does not use the announcer slot (a townsperson's 3D greeting) for `seconds`, then
## restore it the same way a speech does (only if no newer line started and nothing is still speaking).
const TALK_DUCK_IN_S := 0.3     # town talk duck: eased in over this, and back out over TALK_DUCK_OUT_S after the last line + grace
const TALK_DUCK_OUT_S := 0.7
var _talk_duck_eased: bool = false
func duck_for_speech(seconds: float, db: float = GREETING_DUCK_DB, soft: bool = false) -> void:
    _voice_gen += 1
    _soft_duck = soft
    _voice_ducking = true
    _duck_target_db = minf(_duck_target_db, db) if _duck_target_db < 0.0 else db
    _talk_duck_eased = true
    _tween_music_to(_duck_target_db, SOFT_DUCK_IN_S if soft else TALK_DUCK_IN_S, true)   # eased in (F3): the music subsides, it does not drop
    if _override_player and is_instance_valid(_override_player):
        _override_player.create_tween().tween_property(_override_player, "volume_db", _duck_target_db, TALK_DUCK_IN_S)
    var gen: int = _voice_gen
    var t := get_tree().create_timer(maxf(seconds, 0.1) + VOICE_RESTORE_GRACE)
    t.timeout.connect(func() -> void: _restore_after_voice(gen))

func play_voice(name: String, recorded_stream: AudioStream = null, soft: bool = false) -> void:
    # Streamed town recordings use the same single speech slot and music duck.
    # Existing callers retain their original root-file lookup.
    var stream: AudioStream = recorded_stream
    if stream == null:
        var path := _resolve_audio("res://src/assets/sounds/voice/" + name)
        if path == "":
            return
        stream = load(path) as AudioStream
    if not stream:
        return
    if _voice_player and is_instance_valid(_voice_player):
        _voice_player.queue_free()
    _voice_player = AudioStreamPlayer.new()
    _voice_player.bus = "SFX"
    _voice_player.volume_db = TOWN_TAKE_GAIN_DB if recorded_stream != null else 6.0
    _voice_player.stream = stream
    add_child(_voice_player)
    _voice_gen += 1
    _voice_ducking = true
    _soft_duck = soft
    _duck_target_db = SOFT_DUCK_DB if soft else VOICE_DUCK_DB
    _talk_duck_eased = _talk_duck_eased or soft
    _duck_music_for_voice(_duck_target_db, SOFT_DUCK_IN_S if soft else 0.15)
    _voice_player.play()
    _voice_player.finished.connect(_on_voice_finished)
    voice_started.emit(_voice_player)

## Set the current music player's volume for the voice duck (tweened). Also remembered so a music track that LOOPS
## mid-speech (new player) starts already ducked instead of blasting back to full.
func _duck_music_for_voice(db: float, seconds: float) -> void:
    if _override_player and is_instance_valid(_override_player):
        var duck := _override_player.create_tween()
        duck.tween_property(_override_player,"volume_db",db,seconds)
    _tween_music_to(db, seconds, _soft_duck)

func _on_voice_finished() -> void:
    if _voice_player and is_instance_valid(_voice_player):
        _voice_player.queue_free()
    _voice_player = null
    var gen: int = _voice_gen
    var t := get_tree().create_timer(VOICE_RESTORE_GRACE)
    t.timeout.connect(func() -> void: _restore_after_voice(gen))


## Lift the duck after a speech - only if no newer line started (`gen`) and nothing is still speaking.
func _restore_after_voice(gen: int) -> void:
    if gen != _voice_gen:
        return
    if is_voice_playing():
        return
    _voice_ducking = false
    _duck_target_db = 0.0
    _tween_music_to(0.0, SOFT_DUCK_OUT_S if _soft_duck else (TALK_DUCK_OUT_S if _talk_duck_eased else 0.5), _talk_duck_eased)
    _talk_duck_eased = false
    if _override_player and is_instance_valid(_override_player):
        var restore := _override_player.create_tween()
        restore.tween_property(_override_player,"volume_db",0.0,0.5)

var _bark_player: AudioStreamPlayer = null

## Last-fired timestamp (msec) per bark id. Per-id so a rapid hurt bark can't
## starve an attack bark, and vice versa.
var _bark_last_played: Dictionary = {}

const BARK_MAX_VARIANTS := 6
## Resolved variant paths per base id (built once). Empty array = no VO shipped.
var _bark_variants: Dictionary = {}
## Last variant index played per base id, so a reaction does not repeat the same
## line back-to-back and waste the new variety.
var _bark_last_variant: Dictionary = {}

## All existing clips for a bark id: the base plus <id>_2..<id>_N. _resolve_audio
## is remap-aware (works in the exported pck, not just the editor) and tries
## .ogg then .mp3, so a mixed set resolves correctly. Cached after first build.
func _bark_paths(name: String) -> Array:
    if _bark_variants.has(name):
        return _bark_variants[name]
    var paths: Array = []
    var base := _resolve_audio("res://src/assets/sounds/voice/" + name)
    if base != "":
        paths.append(base)
    for i in range(2, BARK_MAX_VARIANTS + 1):
        var v := _resolve_audio("res://src/assets/sounds/voice/%s_%d" % [name, i])
        if v != "":
            paths.append(v)
    _bark_variants[name] = paths
    return paths

func play_bark(name: String, cooldown: float) -> void:
    var now := Time.get_ticks_msec()
    if _bark_last_played.has(name):
        var last: int = _bark_last_played[name]
        if now - last < int(cooldown * 1000.0):
            return
    var paths: Array = _bark_paths(name)
    if paths.is_empty():
        return
    # Random variant, avoiding an immediate repeat when more than one exists.
    var idx: int = 0
    if paths.size() > 1:
        idx = randi() % paths.size()
        if int(_bark_last_variant.get(name, -1)) == idx:
            idx = (idx + 1) % paths.size()
    var stream := load(paths[idx])
    if not stream:
        return
    # Stamp only after a successful load, so a build missing this file doesn't
    # burn the cooldown for nothing.
    _bark_last_variant[name] = idx
    _bark_last_played[name] = now
    if _bark_player and is_instance_valid(_bark_player):
        _bark_player.queue_free()
    _bark_player = AudioStreamPlayer.new()
    _bark_player.bus = "SFX"
    _bark_player.volume_db = 6.0
    _bark_player.stream = stream
    add_child(_bark_player)
    _bark_player.play()
    _bark_player.finished.connect(_bark_player.queue_free)

## Positional SFX: plays at a world position so pickups/impacts pan and
## attenuate with distance from the player instead of sounding global.
func play_sfx_at(name: String, pos: Vector2) -> void:
    var path := _resolve_audio("res://src/assets/sounds/" + name)
    if path == "":
        return
    var root := get_tree().current_scene
    if root == null:
        play_sfx(name)
        return
    var player := AudioStreamPlayer2D.new()
    player.bus = "SFX"
    player.stream = load(path)
    player.max_distance = 900.0
    player.global_position = pos
    root.add_child(player)
    player.play()
    player.finished.connect(player.queue_free)

var _ambient_player: AudioStreamPlayer = null
var _ambient_base_db: float = 0.0
const AMBIENT_DUCK_LINEAR := 0.3

func play_ambient_loop(path: String, target_volume_linear: float = 0.7, fade_seconds: float = 2.0) -> void:
    if not ResourceLoader.exists(path):
        return
    var stream := load(path)
    if stream == null:
        return
    _drop_override_for_new_music()
    if current_music_player and is_instance_valid(current_music_player):
        var old := current_music_player
        var out_tween := old.create_tween()
        out_tween.tween_property(old, "volume_db", -80.0, fade_seconds)
        out_tween.finished.connect(old.queue_free)
    current_music_player = null
    _stop_ambient()
    if stream is AudioStreamOggVorbis:
        (stream as AudioStreamOggVorbis).loop = true
    elif stream is AudioStreamMP3:
        (stream as AudioStreamMP3).loop = true
    _ambient_base_db = linear_to_db(clampf(target_volume_linear, 0.001, 1.0))
    _ambient_player = AudioStreamPlayer.new()
    _ambient_player.bus = "Music"
    _ambient_player.stream = stream
    _ambient_player.volume_db = -80.0
    add_child(_ambient_player)
    _ambient_player.play()
    var in_tween := _ambient_player.create_tween()
    in_tween.tween_property(_ambient_player, "volume_db", _ambient_base_db, fade_seconds)
    # Connected lazily (not in _ready()): AudioManager loads before StateMachine
    # in project.godot's autoload order, so StateMachine wouldn't exist yet if
    # this connected at AudioManager._ready() time.
    if not StateMachine.state_changed.is_connected(_on_state_changed_for_ambient):
        StateMachine.state_changed.connect(_on_state_changed_for_ambient)

func _on_state_changed_for_ambient(_from: String, to: String) -> void:
    if _ambient_player == null or not is_instance_valid(_ambient_player):
        return
    if to != "PLAYING" and to != "PAUSED":
        return
    var target := _ambient_base_db if to == "PLAYING" else linear_to_db(AMBIENT_DUCK_LINEAR)
    var tw := _ambient_player.create_tween()
    tw.tween_property(_ambient_player, "volume_db", target, 0.3)

func _stop_ambient() -> void:
    if _ambient_player and is_instance_valid(_ambient_player):
        _ambient_player.stop()
        _ambient_player.queue_free()
    _ambient_player = null

func set_music_volume(vol_db: float) -> void:
    AudioServer.set_bus_volume_db(music_bus, vol_db)

func set_sfx_volume(vol_db: float) -> void:
    AudioServer.set_bus_volume_db(sfx_bus, vol_db)

const SFX_BANK_DIR := "res://src/assets/sounds/sfx_p3/"
const SFX_TOWN_DIR := "res://src/episode2/extras/audio/town/"
const SFX_BANK: Array[StringName] = [&"glass_break_a", &"glass_break_b", &"glass_break_c", &"glass_crack", &"ammo_pickup",
        &"gun_pickup", &"cover_enter", &"cover_exit", &"rifle_reload_close"]
const SFX_POOL_VOICES := 10
var _sfx_streams: Dictionary = {}
var _sfx_pools: Dictionary = {}
## Every id sfx_at played, newest last (tests and the P3-E audio log read it; capped).
var sfx_log: Array = []

## The file an id plays from, or "" when it has none (the streamed town audio may not be mounted yet).
func sfx_path(id: StringName) -> String:
    var path: String = _resolve_audio(SFX_BANK_DIR + String(id))     # main pack first: the Earshot bank + the crowd's voices
    return path if path != "" else _resolve_audio(SFX_TOWN_DIR + String(id))

func sfx_stream(id: StringName) -> AudioStream:
    if _sfx_streams.has(id):
        return _sfx_streams[id] as AudioStream
    var path: String = sfx_path(id)
    var stream: AudioStream = load(path) as AudioStream if path != "" else null
    if stream != null:
        _sfx_streams[id] = stream
    return stream

## Play `id` once at `pos` (world space of `near`'s viewport; the root viewport when null). Returns the voice, or null when the id
## has no file. `delay` > 0 starts it later (the crowd's staggered screams) without a timer node per call.
func sfx_at(id: StringName, pos: Vector3, near: Node = null, volume_db: float = 0.0, delay: float = 0.0) -> AudioStreamPlayer3D:
    var stream: AudioStream = sfx_stream(id)
    if stream == null:
        return null
    var vp: Viewport = near.get_viewport() if near != null and near.is_inside_tree() else get_tree().root
    var holder: Node3D = _sfx_pools.get(vp.get_instance_id()) as Node3D
    if holder == null or not is_instance_valid(holder):
        holder = Node3D.new()
        holder.name = "Ep2SfxPool"
        vp.add_child(holder)
        _sfx_pools[vp.get_instance_id()] = holder
    var voice: AudioStreamPlayer3D = null
    for v in holder.get_children():
        if not (v as AudioStreamPlayer3D).playing and not v.has_meta("pending"):
            voice = v
            break
    if voice == null:
        if holder.get_child_count() < SFX_POOL_VOICES:
            voice = AudioStreamPlayer3D.new()
            voice.bus = "SFX"
            voice.unit_size = 8.0
            voice.max_distance = 90.0
            voice.attenuation_filter_cutoff_hz = 9000.0
            holder.add_child(voice)
        else:
            voice = holder.get_child(0) as AudioStreamPlayer3D
            holder.move_child(voice, -1)
    voice.stop()
    voice.stream = stream
    voice.volume_db = volume_db
    voice.position = pos
    sfx_log.append(id)
    if sfx_log.size() > 64:
        sfx_log.pop_front()
    if delay > 0.0 and voice.is_inside_tree():
        voice.set_meta("pending", true)
        get_tree().create_timer(delay, false).timeout.connect(func() -> void:
            if is_instance_valid(voice):
                voice.remove_meta("pending")
                voice.play())
    elif voice.is_inside_tree():
        voice.play()
    else:
        voice.autoplay = true
    return voice
