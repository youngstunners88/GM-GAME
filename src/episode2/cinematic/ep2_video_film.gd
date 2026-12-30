class_name Ep2VideoFilm
extends CanvasLayer

signal finished

const GRACE := 2.5
## Hold JUMP this long to skip (a tap would be too easy to hit by accident while the cart is still on screen).
const SKIP_HOLD := 0.9
const SKIP_ACTION := "jump"
## The film's clock second from which a deliberate skip is possible (the hint fades in, the touch SKIP button appears, and a
## hold only counts once JUMP has been released after this moment).
const SKIP_SHOW_AT := 1.0

var seconds: float = 30.0
var continue_track: String = ""
var song_video_offset: float = 26.53
## The song position the last hand-off continued from (tests and the shot rig read it).
var last_song_position: float = -1.0
## The owner starts the song itself with start_song(), after whatever heavy frame follows the film (the hideout's first drawn
## frame): a song started under that frame stalls with it. False = the song starts the moment the film ends, as it always did.
var defer_song: bool = false
var _song_pending: bool = false
## The picture the film stopped on stays up, with a slow push in, until release() dissolves it into the scene the owner has
## made ready behind it. False = black from the end of the film to release().
var hold_picture: bool = false
const HOLD_PUSH_IN := 1.06
const HOLD_PUSH_SECONDS := 5.0
const WAIT_BAR_AFTER := 0.5
const WAIT_BAR_SIZE := Vector2(260.0, 6.0)
## A browser-played film that stops advancing this long (real seconds, tab in view) is given up.
const NATIVE_STALL := 10.0
var _html: JavaScriptObject = null    # set = the browser draws this film (Ep2HtmlVideo)
var _html_src: String = ""
var _moved_at_ms: int = 0
var _last_frame: TextureRect = null
var _wait_bar: ColorRect = null
var _wait_fraction := 0.0
var _waiting := false
var _wait_since_ms: int = 0
var _video: VideoStreamPlayer = null
var _t: float = 0.0
var _skip_held: float = 0.0
var _stall_at: float = -1.0       # clock time the stall banner was raised (the picture never advanced)
var _diag: Label = null
var _last_pos: float = 0.0        # last decoder position seen while playing (stream_position reads 0 once it has stopped)
var finish_reason: String = ""        # why the film ended: end / skip / decoder_early / stall / clock_guard (shown on screen after it)
var _real_start_ms: int = 0       # wall clock at start(): the stall check must not trust the (test-driven) film clock
var _skip_armed: bool = false      # JUMP must be RELEASED once (after the first second) before a hold can skip the film
var _done: bool = false
var music_fade: float = 0.0            # seconds the song before the film takes to leave (0: it stops with the first picture)
var _music_muted: bool = false
var _hint: Label = null
var _driven_externally: bool = false
var _bg: ColorRect = null
var _finishing: bool = false       # the picture is gone and black is on screen; `finished` follows two frames later
var _black_frames: int = 0
var _black_steps: int = 0


## Build the player. Returns false (and emits nothing) when the stream is missing or not decodable, so the caller
## can fall back to the in-engine film.
func prepare(path: String, length_seconds: float) -> bool:
	seconds = length_seconds
	if not ResourceLoader.exists(path):
		print("[VIDEO] Ep2 film: file missing from the build: %s (falling back to the in-engine film)" % path)
		return false
	var stream: VideoStream = ResourceLoader.load(path) as VideoStream
	if stream == null:
		print("[VIDEO] Ep2 film: not decodable as a VideoStream: %s (falling back to the in-engine film)" % path)
		return false
	return _build(stream)


## A film that is not in any pack: an Ogg Theora file on disk (the streamed heist film is fetched next to the game and written into
## the browser's file system - Ep2HeistFilm). Same player, same contract.
func prepare_file(file_path: String, length_seconds: float) -> bool:
	seconds = length_seconds
	if not FileAccess.file_exists(file_path):
		print("[VIDEO] Ep2 film: no file at %s (the scene plays in the engine)" % file_path)
		return false
	var stream := VideoStreamTheora.new()
	stream.file = file_path
	return _build(stream)


## A film the browser plays itself, over the canvas. Same contract as prepare().
func prepare_html(src: String, length_seconds: float) -> bool:
	seconds = length_seconds
	_html = Ep2HtmlVideo.api()
	if _html == null:
		return false
	_html_src = src
	_add_backdrop()
	return true


func _add_backdrop() -> void:
	layer = 40                       # above the HUD and every gameplay layer
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_bg = bg


func _build(stream: VideoStream) -> bool:
	_add_backdrop()
	_video = VideoStreamPlayer.new()
	_video.name = "Ep2Film"
	_video.stream = stream
	_video.expand = true
	_video.loop = false
	_video.volume_db = 0.0
	_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_video.set_anchors_preset(Control.PRESET_FULL_RECT)
	_video.finished.connect(_on_player_finished)
	add_child(_video)
	_hint = Label.new()
	_hint.text = "HOLD SPACE TO SKIP"
	_hint.add_theme_font_size_override("font_size", 14)
	_hint.add_theme_color_override("font_color", Color(1, 1, 1, 0.55))
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.position = Vector2(-190.0, -34.0)
	_hint.modulate.a = 0.0
	add_child(_hint)
	return true


func _ready() -> void:
	_letterbox()
	get_viewport().size_changed.connect(_letterbox)


## 16:9 picture centred in whatever the window is (black bars, never a stretch).
func _letterbox() -> void:
	if _video == null or not is_inside_tree():
		return
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var ar: float = 16.0 / 9.0
	var w: float = minf(vp.x, vp.y * ar)
	var h: float = w / ar
	_video.set_anchors_preset(Control.PRESET_TOP_LEFT)
	_video.position = Vector2((vp.x - w) * 0.5, (vp.y - h) * 0.5)
	_video.size = Vector2(w, h)
	if _last_frame != null:
		_last_frame.position = _video.position
		_last_frame.size = _video.size
		_last_frame.pivot_offset = _last_frame.size * 0.5
	if _wait_bar != null:
		_layout_wait_bar()


func start() -> void:
	if _done or (_video == null and _html == null):
		return
	_mute_music()
	_letterbox()
	_real_start_ms = Time.get_ticks_msec()
	if _html != null:
		_moved_at_ms = _real_start_ms
		_html.open(_html_src)
		_html_volume()
		_html.play()
		return
	_video.play()


## The browser's sound is outside the engine's mixer: it follows the Master bus.
func _html_volume() -> void:
	var muted: bool = AudioServer.is_bus_mute(0)
	_html.volume(0.0 if muted else db_to_linear(AudioServer.get_bus_volume_db(0)))


func _process(delta: float) -> void:
	if _waiting:
		show_wait(0.0)
	if _finishing:
		_black_frames += 1
		_try_emit_finished()
		return
	if not _driven_externally:
		step(delta)
	if _hint and not _done:
		# "HOLD SPACE TO SKIP" names a key: a phone shows the SKIP button (touch profile ep2_film) instead, never the words
		_hint.visible = TouchUi.keys_shown()
		_hint.modulate.a = clampf(minf(_t - SKIP_SHOW_AT, 5.0 - _t), 0.0, 1.0) * 0.8


## Advance the clock; the skip hold and the stall guard both live here.
func step(delta: float) -> void:
	if _finishing:
		_black_steps += 1
		_try_emit_finished()
		return
	if _done:
		return
	_t += delta
	var held: bool = Input.is_action_pressed(SKIP_ACTION)
	if _html != null:
		held = held or bool(_html.skipHeld())
	if held:
		if _skip_armed:
			_skip_held += delta
			if _skip_held >= SKIP_HOLD:
				finish_reason = "skip_hold"
				_finish()
				return
	else:
		_skip_held = 0.0
		if _t >= SKIP_SHOW_AT:
			_skip_armed = true
	if _video and is_instance_valid(_video) and _video.is_playing():
		_last_pos = maxf(_last_pos, _video.stream_position)
	if _html != null:
		_step_html()
		return
	_check_stall()
	if _stall_at >= 0.0 and _t >= _stall_at + 2.5:
		finish_reason = "stall"
		_finish()
		return
	if _t >= seconds + GRACE:
		finish_reason = "clock_guard"
		_finish()


## The browser's clock is the film's clock: a film that is buffering is waited for, not cut off by the game's.
func _step_html() -> void:
	var now: int = Time.get_ticks_msec()
	var pos: float = float(_html.position())
	if pos > _last_pos + 0.01:
		_last_pos = pos
		_moved_at_ms = now
	_html_volume()
	var touch: bool = not TouchUi.keys_shown()
	var mode: int = Ep2HtmlVideo.SKIP_OFF
	if _t >= SKIP_SHOW_AT:
		if touch:
			mode = Ep2HtmlVideo.SKIP_BUTTON
		elif _t < 5.0:
			mode = Ep2HtmlVideo.SKIP_HINT
	_html.skip(mode)
	if bool(_html.ended()):
		_on_player_finished()
	elif bool(_html.broken()) or now - _moved_at_ms > int(NATIVE_STALL * 1000.0):
		print("[VIDEO] Ep2 film: the browser could not play it (stopped at %.1f s). Continuing." % _last_pos)
		finish_reason = "stall"
		_finish()


## Headless tests drive the clock themselves (the real-time _process must not double-count).
func drive_externally() -> void:
	_driven_externally = true


func summary() -> String:
	var pos: float = _video.stream_position if _video and is_instance_valid(_video) else -1.0
	return "FILM %s | picture reached %.1f s of %.0f | real %.1f s | clock %.1f s" % [finish_reason if finish_reason != "" else "?", maxf(_last_pos, pos), seconds, float(Time.get_ticks_msec() - _real_start_ms) / 1000.0, _t]


func is_done() -> bool: return _done
func is_finishing() -> bool: return _finishing

## True while a deliberate skip is possible: the picture is up, the film is not ending, and SKIP_SHOW_AT seconds have run.
## The touch layer shows its one SKIP button (profile `ep2_film`, action `jump`, hold ring SKIP_HOLD long) exactly then.
func is_skippable() -> bool:
	return not _done and not _finishing and (_video != null or _html != null) and _t >= SKIP_SHOW_AT
func elapsed() -> float: return _t


func skip() -> void:
	if finish_reason == "":
		finish_reason = "skip_call"
	_finish()


func _on_player_finished() -> void:
	var real_s: float = float(Time.get_ticks_msec() - _real_start_ms) / 1000.0
	var early: bool = _last_pos < seconds - 4.0
	print("[VIDEO] Ep2 film: decoder finished | real %.1f s | last picture pos %.1f of %.0f s | game clock %.1f s | %s" % [real_s, _last_pos, seconds, _t, "EARLY" if early else "ok"])
	finish_reason = "decoder_early" if early else "end"
	_finish()


## The picture never moved although the clock did (a web decoder that did not start, a blocked audio context): show it
## on screen and carry on after a moment, never leave the player on a frozen first frame.
func _check_stall() -> void:
	if _video == null or not is_instance_valid(_video) or _stall_at >= 0.0:
		return
	var real_s: float = float(Time.get_ticks_msec() - _real_start_ms) / 1000.0
	if _real_start_ms > 0 and real_s >= 5.0 and _t >= 3.0 and _video.stream_position < 0.3:
		_stall_at = _t
		print("[VIDEO] Ep2 film: STALLED - clock %.1f s but the stream position is %.2f (playing=%s). Continuing." % [_t, _video.stream_position, str(_video.is_playing())])
		_diag = Label.new()
		_diag.text = "VIDEO COULD NOT PLAY IN THIS BROWSER - continuing"
		_diag.add_theme_font_size_override("font_size", 22)
		_diag.set_anchors_preset(Control.PRESET_CENTER)
		_diag.position = Vector2(-260.0, 0.0)
		add_child(_diag)


func _finish() -> void:
	if _done:
		return
	_done = true
	print("[VIDEO] Ep2 film: finished at clock %.1f s, stream pos %.1f s" % [_t, _video.stream_position if _video and is_instance_valid(_video) else -1.0])
	var video_t: float = film_end_position()
	if _html != null:
		_html.close()
		if hold_picture:
			_waiting = true
			_wait_since_ms = Time.get_ticks_msec()
	if _video and is_instance_valid(_video):
		if hold_picture:
			_waiting = true
			_wait_since_ms = Time.get_ticks_msec()
			# The decoder rewinds on EOS. Never bind its cleared texture as a still.
			if finish_reason in ["end", "decoder_early", "stall"]:
				_video.visible = false
			else:
				_keep_picture()
		else:
			_video.stop()
			_video.visible = false
	if _hint:
		_hint.visible = false
	_unmute_music()
	_continue_song(video_t)
	_finishing = true


## The player's own texture. A film that ran out leaves it blank, so that one holds on black.
func _keep_picture() -> void:
	var picture: Texture2D = _video.get_video_texture()
	if picture == null or picture.get_width() <= 0:
		_video.visible = false
		return
	_last_frame = TextureRect.new()
	_last_frame.name = "HeldPicture"
	_last_frame.texture = picture
	_last_frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_last_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_last_frame)
	_letterbox()
	_video.self_modulate.a = 0.0
	_wait_since_ms = Time.get_ticks_msec()
	if is_inside_tree():
		_last_frame.pivot_offset = _last_frame.size * 0.5
		create_tween().tween_property(_last_frame, "scale", Vector2.ONE * HOLD_PUSH_IN, HOLD_PUSH_SECONDS)
	_video.paused = true


func is_holding_picture() -> bool:
	return _last_frame != null


## 0..1 of what the owner is making ready behind the held picture. A thin bar shows it once the wait is long enough to notice.
func show_wait(fraction: float, draw_now: bool = false) -> void:
	if not _waiting:
		return
	_wait_fraction = maxf(_wait_fraction, clampf(fraction, 0.0, 1.0))
	if not draw_now and Time.get_ticks_msec() - _wait_since_ms < int(WAIT_BAR_AFTER * 1000.0):
		return
	if _wait_bar == null:
		var back := ColorRect.new()
		back.color = Color(0.18, 0.12, 0.08)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_wait_bar = ColorRect.new()
		_wait_bar.color = Color(1.0, 0.72, 0.25)
		_wait_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.add_child(_wait_bar)
		add_child(back)
		_layout_wait_bar()
	var width: float = _wait_bar.get_parent().size.x
	_wait_bar.size = Vector2(width * _wait_fraction, WAIT_BAR_SIZE.y)


func _layout_wait_bar() -> void:
	var back := _wait_bar.get_parent() as ColorRect
	var view := get_viewport().get_visible_rect().size
	back.size = Vector2(minf(WAIT_BAR_SIZE.x, view.x * 0.8), WAIT_BAR_SIZE.y)
	back.position = Vector2((view.x - back.size.x) * 0.5, maxf(0.0, view.y - 42.0))
	_wait_bar.size.x = _wait_fraction * back.size.x


## Where the film's picture/sound is right now, in film seconds. Uses the decoder's own clock while it is still
## running; when the decoder reports nothing useful (already rewound, web decoder not started, headless run) it
## falls back to the wall clock `_t`, capped at the film length. Never returns 0 for a film that played to the end.
func film_end_position() -> float:
	var pos: float = 0.0
	if _video and is_instance_valid(_video):
		pos = maxf(_video.stream_position, 0.0)
	if pos < 0.25:
		# Theora resets to zero before emitting finished. Physics time can
		# lag behind the last decoded frame on a busy machine.
		pos = _last_pos if _last_pos >= 0.25 else minf(_t, seconds)
	return pos


## The song position the game continues from when the film ends at `video_t` film seconds.
func song_position_for(video_t: float) -> float:
	return maxf(video_t - song_video_offset, 0.0)


## Start the stage theme where the film's own copy of it is (or would be) right now, so it never restarts or jumps.
func _continue_song(video_t: float) -> void:
	last_song_position = song_position_for(video_t)
	if continue_track == "":
		return
	if defer_song:
		_song_pending = true
		return
	_play_song()


## The deferred hand-off (defer_song): bring the stage theme in now, from where the film left it. A no-op otherwise.
func start_song() -> void:
	if _song_pending:
		_song_pending = false
		_play_song()


func _play_song() -> void:
	var am: Node = get_node_or_null("/root/AudioManager")
	if am and am.has_method("play_track_from"):
		am.play_track_from(continue_track, last_song_position, 0.12)


func _try_emit_finished() -> void:
	if _black_frames >= 2 or _black_steps >= 3:
		_finishing = false
		finished.emit()


## After the owner has built its scene behind the film: dissolve the black (or the held picture) and free the film.
func release(seconds: float = 0.8) -> void:
	_waiting = false
	if _bg == null or not is_inside_tree():
		queue_free()
		return
	var tw := create_tween()
	tw.tween_property(_bg, "color:a", 0.0, seconds)
	if _wait_bar != null:
		_wait_bar.get_parent().queue_free()
		_wait_bar = null
	if _last_frame != null:
		tw.parallel().tween_property(_last_frame, "modulate:a", 0.0, seconds)
	tw.finished.connect(queue_free)


func _mute_music() -> void:
	if music_fade > 0.0 and is_inside_tree():
		AudioManager.fade_out_music(music_fade)
		var later: Tween = create_tween()
		later.tween_interval(music_fade)
		later.tween_callback(_mute_bus)
		return
	_mute_bus()


func _mute_bus() -> void:
	if _done or _finishing:
		return
	var bus: int = AudioServer.get_bus_index("Music")
	if bus >= 0 and not AudioServer.is_bus_mute(bus):
		AudioServer.set_bus_mute(bus, true)
		_music_muted = true


func _unmute_music() -> void:
	if not _music_muted:
		return
	var bus: int = AudioServer.get_bus_index("Music")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, false)
	_music_muted = false


func _exit_tree() -> void:
	# Never leave the Music bus muted if we are torn down off the normal path.
	if _html != null and not _done:
		_html.close()
	_unmute_music()
	start_song()        # ...nor the room silent: a deferred theme nobody started still comes in
