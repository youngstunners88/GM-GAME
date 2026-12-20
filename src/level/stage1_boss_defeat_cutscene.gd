class_name Stage1BossDefeatCutscene
extends CanvasLayer

signal finished

const VIDEO := "res://src/assets/video/cutscenes/stage1_boss_defeat.ogv"

var _video_player: VideoStreamPlayer = null
var _done := false
var _music_muted := false

func play() -> void:
	layer = 5  # above HUD/gameplay, below the level-transition wipe (layer 10)
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not ResourceLoader.exists(VIDEO):
		print("[VIDEO] %s: file missing from the build: %s (skipping the film)" % [name, VIDEO])
		_finish()
		return
	var stream: VideoStream = load(VIDEO) as VideoStream
	if stream == null:
		print("[VIDEO] %s: not decodable as a VideoStream: %s (skipping the film)" % [name, VIDEO])
		_finish()
		return

	var vp: Vector2 = get_viewport().get_visible_rect().size
	var src := Vector2(1280.0, 720.0)
	var ar: float = src.x / maxf(1.0, src.y)
	var h: float = vp.y
	var w: float = h * ar
	if w < vp.x:
		w = vp.x
		h = w / ar

	var vid := VideoStreamPlayer.new()
	vid.name = "BossDefeatVideo"
	vid.stream = stream
	vid.expand = true
	vid.loop = false
	vid.volume_db = 0.0  # NOT muted — the video's own dialogue is the point.
	vid.position = Vector2((vp.x - w) * 0.5, (vp.y - h) * 0.5)
	vid.size = Vector2(w, h)
	vid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vid)
	_video_player = vid
	vid.finished.connect(_finish)
	_mute_stage_music()
	vid.play()

	# Hard-deadline fallback: if playback stalls (decode error, a browser
	# that silently refuses autoplay-with-sound) the boss-death sequence
	# must still complete instead of hanging forever waiting on `finished`.
	get_tree().create_timer(20.0, true, false, true).timeout.connect(_finish)

func _exit_tree() -> void:
	if is_instance_valid(_video_player):
		_video_player.stop()
	# Safety: never leave the Music bus muted if we're torn down off the
	# normal _finish() path.
	_restore_stage_music()

func _mute_stage_music() -> void:
	var bus := AudioServer.get_bus_index("Music")
	if bus < 0:
		return
	AudioServer.set_bus_mute(bus, true)
	_music_muted = true

func _restore_stage_music() -> void:
	if not _music_muted:
		return
	var bus := AudioServer.get_bus_index("Music")
	if bus >= 0:
		AudioServer.set_bus_mute(bus, false)
	_music_muted = false

func _finish() -> void:
	if _done:
		return
	_done = true
	_restore_stage_music()
	finished.emit()
	queue_free()
