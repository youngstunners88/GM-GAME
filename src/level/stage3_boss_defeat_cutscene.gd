class_name Stage3BossDefeatCutscene
extends CanvasLayer

signal finished

const VIDEO_OLD := "res://src/assets/video/cutscenes/stage3_boss_defeat.ogv"
const VIDEO_EP2 := "res://src/assets/video/cutscenes/stage3_boss_defeat_to_ep2.ogv"
## The film's last picture (Lil Blunt in the cart, from behind).
const LAST_FRAME := "res://src/assets/video/cutscenes/stage3_boss_defeat_last.jpg"
## Hold JUMP this long to skip; a hard deadline well past the film's length covers a stalled decode.
const SKIP_HOLD := 1.0
const DEADLINE_SEC := 120.0
var VIDEO: String = VIDEO_EP2 if ResourceLoader.exists(VIDEO_EP2) else VIDEO_OLD
var _skip_held := 0.0
var _skip_armed := false
## When true the node is NOT freed at the end: the boss takes `make_cover()` (the film's last frame) and hands it to
## TransitionDirector.go() so the cut into Episode 2 never shows black (skill ep2-seamless-transition).
var keep_cover := false
var _cover_rect: Rect2 = Rect2()

var _video_player: VideoStreamPlayer = null
var _done := false
const MUSIC_FADE_SECONDS := 0.8

func play() -> void:
	layer = 5  # above HUD/gameplay, below the level-transition wipe (layer 10)
	# The film is skipped by HOLDING jump; ask for the on-screen controls so a touch
	# player can do it too (MobileLayoutManager keeps them through LEVEL_COMPLETE for
	# opted-in scenes only). Removed again in _finish().
	add_to_group("touch_controls_wanted")
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not ResourceLoader.exists(VIDEO):
		print("[VIDEO] %s: file missing from the build: %s (skipping the film)" % [name, VIDEO])
		_finish.call_deferred()  # The boss awaits finished immediately after play returns.
		return
	var stream: VideoStream = load(VIDEO) as VideoStream
	if stream == null:
		print("[VIDEO] %s: not decodable as a VideoStream: %s (skipping the film)" % [name, VIDEO])
		_finish.call_deferred()  # The boss awaits finished immediately after play returns.
		return

	var vid := VideoStreamPlayer.new()
	vid.name = "BossDefeatVideo"
	vid.stream = stream
	vid.expand = true
	vid.loop = false
	vid.volume_db = 0.0  # NOT muted — the video's own dialogue is the point.
	vid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vid)
	_video_player = vid
	_layout_video()
	# A phone rotated during the 15 s film must not leave the picture at its old pixel rect.
	get_viewport().size_changed.connect(_layout_video)
	vid.finished.connect(_finish)
	# Stage/boss music leaves with a fade so it does not play over the cutscene's own baked-in VO. (The bosses already
	# fade it at the top of die(); this makes the film correct on its own and is a harmless repeat after them.)
	AudioManager.fade_out_music(MUSIC_FADE_SECONDS)
	print("[VIDEO] boss film starts")
	vid.play()

	get_tree().create_timer(DEADLINE_SEC, true, false, true).timeout.connect(_finish)

func touch_profile() -> StringName:
	return &"ep2_film"

## Fit the 16:9 film to the CURRENT viewport, filling and cropping (never letterboxed), and remember that rect for the
## cover. Runs at play() and on every viewport resize (rotation, a resized browser tab).
func _layout_video() -> void:
	if not is_instance_valid(_video_player):
		return
	_cover_rect = _fill_rect(get_viewport().get_visible_rect().size)
	_video_player.position = _cover_rect.position
	_video_player.size = _cover_rect.size

## The film's 1280x720 frame scaled to cover `vp` completely (cropping the overflow), centred.
static func _fill_rect(vp: Vector2) -> Rect2:
	var src := Vector2(1280.0, 720.0)
	var ar: float = src.x / maxf(1.0, src.y)
	var h: float = vp.y
	var w: float = h * ar
	if w < vp.x:
		w = vp.x
		h = w / ar
	return Rect2(Vector2((vp.x - w) * 0.5, (vp.y - h) * 0.5), Vector2(w, h))

func _process(delta: float) -> void:
	if _done:
		return
	if Input.is_action_pressed("jump"):
		if _skip_armed:
			_skip_held += delta
			if _skip_held >= SKIP_HOLD:
				_finish()
	else:
		_skip_held = 0.0
		_skip_armed = true

func _exit_tree() -> void:
	if is_instance_valid(_video_player):
		_video_player.stop()

## The film's last frame as a full-screen Control (a still image of the final video frame on black), for the
## seamless hand-off. Null if the video never produced a frame.
func make_cover() -> Control:
	# The rect comes from the viewport AS IT IS NOW (the part of this node that outlives the film: a phone rotated
	# during the film must not hand over a stale one).
	_cover_rect = _fill_rect(get_viewport().get_visible_rect().size)
	# The decoder blanks its texture when the film runs out, so the end has its own still; a skipped film shows its live picture.
	var frame: Texture2D = null
	if is_instance_valid(_video_player):
		frame = _video_player.get_video_texture() if _video_player.is_playing() else load(LAST_FRAME) as Texture2D
	return build_cover(frame) if frame != null and frame.get_width() > 0 else null

static func build_cover(frame: Texture2D) -> Control:
	var root := Control.new()
	root.name = "Stage3Cover"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	if frame != null:
		var tr := TextureRect.new()
		tr.name = "LastFrame"
		tr.texture = frame
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(tr)
	return root

func _finish() -> void:
	if _done:
		return
	_done = true
	remove_from_group("touch_controls_wanted")
	if get_viewport().size_changed.is_connected(_layout_video):
		get_viewport().size_changed.disconnect(_layout_video)
	finished.emit()
	if not keep_cover:
		queue_free()
