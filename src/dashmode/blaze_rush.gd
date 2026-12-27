extends Node2D

const RUN_SPEED: float = 320.0
const GRAVITY: float = 2200.0
const JUMP_VELOCITY: float = -700.0
const GROUND_Y: float = BlazeRushLayouts.GROUND_Y
const CRASH_Y: float = 700.0
const PLAYER_SIZE: float = 28.0
const COMPLETION_GOLD: int = 5
const FLAWLESS_DIAMONDS: int = 5
const SCORE_PER_SMOKE: int = 10

const JUMP_BUFFER_TOUCH_S: float = 0.10
const JUMP_BUFFER_DESKTOP_S: float = 0.06
const COYOTE_S: float = 0.06
## Haptic ticks (ms) through TouchActions.buzz, touch devices only.
const HAPTIC_JUMP_MS: int = 8
const HAPTIC_PICKUP_MS: int = 6
const HAPTIC_CRASH_MS: int = 30

const COLOR_VOID := Color(0.04, 0.0, 0.08, 1.0)
const COLOR_HAZE := Color(0.35, 0.05, 0.55, 1.0)
const COLOR_HAZARD := Color(1.0, 0.25, 0.08, 1.0)
const COLOR_SAFE_GROUND := Color(0.45, 0.35, 0.75, 1.0)
const COLOR_SAFE_EDGE := Color(0.3, 1.0, 0.85, 1.0)
const COLOR_COLLECTIBLE := Color(1.0, 0.95, 0.75, 1.0)
## Candle silhouette (see _make_candle): dark outside, cream inside, red body.
const CANDLE_OUTLINE_COLOR := Color(0.06, 0.0, 0.12, 1.0)
const CANDLE_RIM_COLOR := Color(1.0, 0.95, 0.75, 1.0)
const CANDLE_OUTLINE_PX: int = 3
const CANDLE_RIM_PX: int = 2

var _level_index: int = 1
var _course_length: float = 3400.0
var _player: CharacterBody2D
var _player_visual: Node2D
var _board: BlazeBoard = null
var _board_zone: Dictionary = {}
var _on_board: bool = false
var _current_speed: float = RUN_SPEED
var _camera: Camera2D
var _attempts: int = 1
var _smoke_this_attempt: int = 0
var _smoke_tokens: Array[Area2D] = []
var _finished: bool = false
## Seconds a remembered tap stays valid / seconds of grace after leaving the floor.
var _jump_buffer: float = 0.0
var _coyote: float = 0.0
var _exiting: bool = false
var _armed: bool = true
## Set by _pause_run() / cleared by _resume_run(): physics frozen, buffers cleared.
var _run_paused: bool = false
## Test hook (null in the shipped game): metrics used for framing instead of the
## live ones, so a headless test can pose as a 2x phone.
var framing_metrics_override: TouchMetrics = null
## The current BlazeFraming.compute() result (zoom, cam_y, look_ahead, band_depth).
var _framing: Dictionary = {}
## Camera lead over the cube; BlazeFraming may raise it on a very narrow view.
var _look_ahead: float = BlazeFraming.BASE_LOOK_AHEAD
## Snapshot dash_return at _ready so a mid-run reset() can't clear it.
var _return_path: String = ""
var _return_pos: Vector2 = Vector2.ZERO
## Blaze-exclusive BGM. Released on EVERY exit path (finish, Q/ESC/EXIT,
## watchdog) via _release_music(), so the track can never leak into a level.
const BLAZE_MUSIC := "res://src/assets/music/blaze_rush_theme.mp3"
var _music_token: int = -1

## How long the Blaze track fades out while the level's own track fades back in.
const MUSIC_RETURN_FADE_S: float = 0.35

func _release_music(resume: bool = false) -> void:
	if _music_token == -1:
		return
	var token: int = _music_token
	_music_token = -1
	if resume:
		AudioManager.release_music_override_faded(token, MUSIC_RETURN_FADE_S)
	else:
		AudioManager.discard_music_override(token)

## Belt and braces: if this node is freed by ANY route the override is dropped.
func _exit_tree() -> void:
	_release_music()
	# Leave the touch profile group and every connection made to the touch manager / router,
	# so the level that follows is asked for the platformer controls and nothing keeps
	# calling into a freed run.
	if is_in_group(MobileLayoutManager.GROUP_WANTED):
		remove_from_group(MobileLayoutManager.GROUP_WANTED)
	_disconnect_touch_signals()


## The manager reads this from the first node in group touch_controls_wanted.
signal touch_profile_changed

## The control set Blaze asks the layout manager for (full-screen tap field + Pause).
const TOUCH_PROFILE := &"blaze"
## How long the armed start waits for SceneRouter.revealed. The watchdog path
## (change_scene_to_file) never emits it, and a run must never be stranded behind it.
const REVEAL_TIMEOUT_S: float = 1.0
## The strip (dp, in from the safe-area corner) the layout's top-right Pause button owns;
## the HUD row stays left of it.
const PAUSE_ZONE_W_DP: float = 62.0
## The HUD's authored margins (canvas units); touch adds the safe area on top.
const HUD_MARGIN_X: float = 16.0
const HUD_MARGIN_Y: float = 12.0
## Breathing room (dp) between the HUD row and the Pause button's hit area.
const HUD_PAUSE_GAP_DP: float = 4.0

var _card: BlazePause = null
var _card_open: bool = false
var _cue: BlazeTapCue = null
## SceneRouter has revealed this scene (or the safety timeout passed): the first tap may
## start the run. Always true off touch.
var _reveal_ready: bool = true
## Engine frame the run was last armed in: a second tap-ish event of the SAME tap (the
## fallback path's ScreenTouch + emulated mouse + a late action) is not a jump.
var _arm_frame: int = -1
var _tapout_button: Button = null
var _hud_margin: MarginContainer = null
var _hud_has_touch_margins: bool = false

## Profile the touch manager shows while this scene is up.
func touch_profile() -> StringName:
	return TOUCH_PROFILE

## True while the pause card is up: the layer-60 controls go inert and the card, one layer
## below them, receives the touch (MobileLayoutManager LAYERING RULE).
func touch_suspended() -> bool:
	return _card_open

## "Is this a touch player right now?" - the ONE predicate (TouchUi.keys_shown is its
## negation): a touch device that is not being driven with a keyboard.
func _touch_mode() -> bool:
	return not TouchUi.keys_shown()

## True while the touch layer's own tap field is live under the player's thumb: the blaze
## profile is up, shown and not suspended. Then the `jump` action is the only tap path.
func _tap_field_live() -> bool:
	var mgr: Node = get_node_or_null("/root/MobileLayoutManager")
	if mgr == null:
		return false
	return bool(mgr.get(&"controls_visible")) and not bool(mgr.get(&"controls_suspended")) \
			and StringName(mgr.call(&"current_profile")) == TOUCH_PROFILE

func _connect_touch_signals() -> void:
	var mgr: Node = get_node_or_null("/root/MobileLayoutManager")
	if mgr == null:
		return
	for sig_name: StringName in [&"controls_visibility_changed", &"layout_changed", &"profile_changed"]:
		if not mgr.is_connected(sig_name, _on_touch_state_changed):
			mgr.connect(sig_name, _on_touch_state_changed)

func _disconnect_touch_signals() -> void:
	var mgr: Node = get_node_or_null("/root/MobileLayoutManager")
	if mgr != null:
		for sig_name: StringName in [&"controls_visibility_changed", &"layout_changed", &"profile_changed"]:
			if mgr.is_connected(sig_name, _on_touch_state_changed):
				mgr.disconnect(sig_name, _on_touch_state_changed)
	if SceneRouter.revealed.is_connected(_on_revealed):
		SceneRouter.revealed.disconnect(_on_revealed)

## The manager flips is_touch_device lazily on the first real finger and hides the layer on
## a key press, so the HUD follows these signals instead of deciding once at build time.
func _on_touch_state_changed(_arg: Variant = null) -> void:
	_sync_touch_hud()

## Build the pause card and the tap cue. AFTER _let_taps_through(): the card's field is the
## one intentional STOP Control in the run and must stay one.
func _build_touch_extras() -> void:
	var dp: float = maxf(TouchUi.metrics().dp, 0.1)
	var cue_layer := CanvasLayer.new()
	cue_layer.name = "TapCueLayer"
	cue_layer.layer = 30
	add_child(cue_layer)
	_cue = BlazeTapCue.new()
	_cue.name = "TapCue"
	_cue.unit = dp
	cue_layer.add_child(_cue)
	_card = BlazePause.new()
	add_child(_card)
	_card.resume_pressed.connect(_on_card_play)
	_card.exit_pressed.connect(_on_card_exit)

func _begin_play() -> void:
	if not _touch_mode():
		StateMachine.change_state(StateMachine.State.PLAYING)
		return
	_armed = false
	_reveal_ready = false
	if SceneRouter.is_revealed():
		_on_revealed()
		return
	SceneRouter.revealed.connect(_on_revealed, CONNECT_ONE_SHOT)
	get_tree().create_timer(REVEAL_TIMEOUT_S, true, false, true).timeout.connect(_on_revealed)

func _on_revealed() -> void:
	if _reveal_ready:
		return
	_reveal_ready = true
	if SceneRouter.revealed.is_connected(_on_revealed):
		SceneRouter.revealed.disconnect(_on_revealed)
	if not StateMachine.is_playing():
		StateMachine.change_state(StateMachine.State.PLAYING)
	_show_cue_if_waiting()

func _show_cue_if_waiting() -> void:
	if _cue != null and not _armed and _reveal_ready and not _card_open and not _finished and not _exiting:
		_cue.show_cue()

## The tap that STARTS the run (or continues it after the pause card). It is not a jump.
func _start_run() -> void:
	_armed = true
	_arm_frame = Engine.get_process_frames()
	_jump_buffer = 0.0
	_coyote = COYOTE_S
	if _cue != null:
		_cue.hide_cue()

var _hazard_x: Array[float] = []
var _telegraph: Node2D
var _telegraph_cap: Node2D
## The camera-attached speed-cue dust, resized to a tall (portrait) view.
var _dust: CPUParticles2D = null
const TELEGRAPH_LEAD: float = 450.0
## Width of the warning bar (was 6): 14 u = 7.6 dp on a landscape phone.
const TELEGRAPH_W: float = 14.0

@onready var _smoke_label: Label = Label.new()
@onready var _attempt_label: Label = Label.new()

func _ready() -> void:
	var build_start_us: int = Time.get_ticks_usec()
	# FIRST, before anything can move StateMachine to PLAYING: the touch manager reads its
	# profile from the first node in this group (touch_profile() -> &"blaze").
	add_to_group(MobileLayoutManager.GROUP_WANTED)
	_level_index = int(GameManager.dash_return.get("level_index", 1))
	_return_path = str(GameManager.dash_return.get("scene_path",
		"res://src/level/level_01_smoke_realm.tscn"))
	_return_pos = GameManager.dash_return.get("position", Vector2.ZERO)
	var layout := BlazeRushLayouts.get_layout(_level_index)
	_course_length = layout.get("length", 3400.0)
	# Framing FIRST: the floor band's visual depth depends on it.
	_framing = BlazeFraming.compute(get_viewport_rect().size, _framing_metrics())
	_look_ahead = float(_framing["look_ahead"])
	_build_background()
	_build_ground(layout)
	_build_obstacles(layout)
	_build_world_card()
	_build_lounge_banner()
	_build_protocol_landmarks()
	_build_finish()
	_board_zone = layout.get("board_zone", {})
	_build_player()
	_build_camera()
	_build_speed_atmosphere()
	_build_hud()
	_let_taps_through(self)
	_build_touch_extras()
	# Re-frame on a window resize / rotation (no scene reload).
	get_tree().root.size_changed.connect(_on_viewport_resized)
	_connect_touch_signals()
	_sync_touch_hud()
	_begin_play()
	AudioManager.play_sfx("powerup")
	_music_token = AudioManager.push_music_override(BLAZE_MUSIC)
	print("[Blaze] build %d ms (L%d)" % [int(float(Time.get_ticks_usec() - build_start_us) / 1000.0), _level_index])

# --- construction -----------------------------------------------------------

func _build_background() -> void:
	var layer := CanvasLayer.new()
	layer.layer = -2
	var bg := ColorRect.new()
	bg.color = COLOR_VOID
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	add_child(layer)
	_void_layer = layer

	var pbg := ParallaxBackground.new()
	pbg.layer = -1
	pbg.scroll_ignore_camera_zoom = true
	add_child(pbg)
	var haze_layer := ParallaxLayer.new()
	haze_layer.motion_scale = Vector2(0.15, 0.0)
	haze_layer.motion_mirroring = Vector2(900.0, 0.0)
	pbg.add_child(haze_layer)

	_build_stage_theme_layer(pbg)

const BLAZE_BACKDROPS := {
	1: "res://src/assets/backgrounds/bg_blaze_l1_smoke_v2.jpg",
	2: "res://src/assets/backgrounds/bg_blaze_l2_crystal_v2.jpg",
	3: "res://src/assets/backgrounds/bg_blaze_l3_gold_v2.jpg",
}

const TILE_SAFE_PAD_PX: float = BlazeFraming.PLATE_PAD_PX

## The ParallaxBackground the plate lives on, the plate texture, and the nodes
## _layout_backdrop() (re)builds on every viewport shape change.
var _backdrop_pbg: ParallaxBackground = null
var _backdrop_tex: Texture2D = null
var _backdrop_layer: ParallaxLayer = null
## Portrait only: the sky gradient (below the plate) and the seam fade (over it).
var _backdrop_sky: TextureRect = null
var _backdrop_fade: TextureRect = null
var _void_layer: CanvasLayer = null

func _build_stage_theme_layer(pbg: ParallaxBackground) -> void:
	var tex: Texture2D = _resolve_backdrop_texture()
	if tex == null:
		return
	_backdrop_pbg = pbg
	_backdrop_tex = tex
	_layout_backdrop()

func _layout_backdrop() -> void:
	if _backdrop_tex == null or _backdrop_pbg == null:
		return
	for old: Node in [_backdrop_layer, _backdrop_sky, _backdrop_fade]:
		if old != null and is_instance_valid(old):
			old.get_parent().remove_child(old)
			old.queue_free()
	_backdrop_layer = null
	_backdrop_sky = null
	_backdrop_fade = null
	var view: Vector2 = get_viewport_rect().size
	if _framing.is_empty():
		_framing = BlazeFraming.compute(view, _framing_metrics())
	var tex: Texture2D = _backdrop_tex
	var plan: Dictionary = BlazeFraming.backdrop_plan(
		view, Vector2(float(tex.get_width()), float(tex.get_height())),
		float(_framing["ground_screen_y"]))
	var fill: float = float(plan["fill"])
	var drawn_width: float = float(plan["drawn_width"])
	var horizon: bool = StringName(plan["mode"]) == &"horizon"
	var layer := ParallaxLayer.new()
	# Slower than the haze so it sits clearly further back; y locked so it can
	# never slide off and expose the void (same rule as level_base).
	layer.motion_scale = Vector2(0.08, 0.0)
	layer.motion_mirroring = Vector2(drawn_width, 0.0)
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.centered = false
	spr.scale = Vector2(fill, fill)
	if horizon:
		var region: Rect2 = plan["region"]
		spr.region_enabled = true
		spr.region_rect = region
		spr.position = Vector2(0.0, float(plan["pos_y"]))
	spr.modulate = (Color(1.0, 1.0, 1.0, 1.0) if _using_realm_plate
		else Color(0.42, 0.28, 0.55, 1.0))
	layer.add_child(spr)
	_backdrop_pbg.add_child(layer)
	_backdrop_layer = layer
	if horizon:
		_build_portrait_sky(plan, view)

func _build_portrait_sky(plan: Dictionary, view: Vector2) -> void:
	var stops: Array[Color] = BlazeFraming.sky_stops(_level_index)
	var sky_h: float = float(plan["sky_height"])
	if sky_h > 0.5 and _void_layer != null:
		var grad := Gradient.new()
		grad.set_color(0, stops[0])
		grad.set_color(1, stops[1])
		var gtex := GradientTexture2D.new()
		gtex.gradient = grad
		gtex.width = 4
		gtex.height = 256
		gtex.fill_from = Vector2(0.5, 0.0)
		gtex.fill_to = Vector2(0.5, 1.0)
		var sky := TextureRect.new()
		sky.name = "PortraitSky"
		sky.texture = gtex
		sky.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sky.stretch_mode = TextureRect.STRETCH_SCALE
		sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Overlap the band by a few units so rounding can never show a hairline.
		sky.position = Vector2.ZERO
		sky.size = Vector2(view.x, sky_h + 2.0)
		_void_layer.add_child(sky)
		_backdrop_sky = sky
	# Fade strip over the band's top edge: join colour, opaque -> transparent.
	var fade_grad := Gradient.new()
	fade_grad.set_color(0, Color(stops[1], 1.0))
	fade_grad.set_color(1, Color(stops[1], 0.0))
	var ftex := GradientTexture2D.new()
	ftex.gradient = fade_grad
	ftex.width = 4
	ftex.height = 64
	ftex.fill_from = Vector2(0.5, 0.0)
	ftex.fill_to = Vector2(0.5, 1.0)
	var fade := TextureRect.new()
	fade.name = "PortraitSkyFade"
	fade.texture = ftex
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.stretch_mode = TextureRect.STRETCH_SCALE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.position = Vector2(0.0, float(plan["fade_y"]))
	fade.size = Vector2(view.x, BlazeFraming.HORIZON_FADE_H)
	_backdrop_pbg.add_child(fade)
	_backdrop_fade = fade

## True when the backdrop came from BLAZE_BACKDROPS rather than the fallback.
var _using_realm_plate: bool = false

## The realm's own forest plate, or the source level's plate as a fallback.
func _resolve_backdrop_texture() -> Texture2D:
	var realm_path: String = BLAZE_BACKDROPS.get(_level_index, "")
	if realm_path != "" and ResourceLoader.exists(realm_path):
		var realm_tex: Texture2D = load(realm_path)
		if realm_tex != null:
			_using_realm_plate = true
			return realm_tex
	_using_realm_plate = false
	var data_path := "res://src/resources/level_%02d_data.tres" % _level_index
	if not ResourceLoader.exists(data_path):
		return null
	var data: Resource = load(data_path)
	if data == null or not ("background_path" in data):
		return null
	var art_path: String = str(data.background_path)
	if art_path == "" or not ResourceLoader.exists(art_path):
		return null
	return load(art_path)

const BAND_ART_Y: float = 122.0
const BAND_ART_SIZE: float = 190.0

const FOUNDER_ART_DIR := "res://src/assets/logos/founder/"
const WORLD_CARD_ART := FOUNDER_ART_DIR + "enter_the_blaze_rush.png"
const LOUNGE_BANNER_ART := FOUNDER_ART_DIR + "now_look_smoke_lounge.png"
const LEGACY_LOUNGE_ART := "res://src/assets/art/br_smoke_lounge_car.png"

const BR_ART_ORDER := [
	{"path": "res://src/assets/art/badge_lilblunt.png", "wide": false},
	{"path": "res://src/assets/art/badge_diamonds.png", "wide": false},
	# B3: the slot GoldMine vacated.
	{"path": "res://src/assets/art/br_robinhood.png", "wide": true},
	{"path": "res://src/assets/art/badge_smokering.png", "wide": false},
	{"path": "res://src/assets/art/badge_hood.png", "wide": false},
	{"path": "res://src/assets/art/br_diamond_certificate.png", "wide": true},
	{"path": "res://src/assets/logos/founder/blaze_diamond_correct.png", "wide": false},
	{"path": "res://src/assets/art/badge_goldmine.png", "wide": false},
	{"path": "res://src/assets/art/badge_h420.png", "wide": false},
	{"path": "res://src/assets/art/br_smoke_lounge_car.png", "wide": true},
]

var _gap_spans: Array[Vector2] = []

var _band_reservations: Array[Vector2] = []

## Minimum clear air between two pieces of band art, so neighbours read as
## separate objects instead of a collage.
const BAND_ART_PAD: float = 26.0

## True when [x-half_w, x+half_w] touches nothing already claimed.
func _band_span_free(x: float, half_w: float) -> bool:
	var lo: float = x - half_w - BAND_ART_PAD
	var hi: float = x + half_w + BAND_ART_PAD
	for r: Vector2 in _band_reservations:
		if lo < r.y and hi > r.x:
			return false
	return true

## Claim a span so nothing placed later can overlap it.
func _reserve_band_span(x: float, half_w: float) -> void:
	_band_reservations.append(Vector2(x - half_w, x + half_w))

func _x_over_gap(x: float, half_width: float = BAND_ART_SIZE * 0.5) -> bool:
	for g: Vector2 in _gap_spans:
		if x > g.x - half_width and x < g.y + half_width:
			return true
	return false

## Where the evenly-spaced lattice of landmark slots starts and how much runway
## is left clear at the far end (the finish gate and its approach live there).
const LANDMARK_START_X: float = 700.0
const LANDMARK_END_MARGIN: float = 300.0

const TARGET_BAND_PITCH: float = 430.0
## Hard ceiling on how many times the list may repeat, so a hypothetical very
## long course can't turn the band into wallpaper.
const MAX_BAND_CYCLES: int = 3

func _landmark_ideal_x(i: int, count: int) -> float:
	var span: float = maxf(_course_length - LANDMARK_END_MARGIN - LANDMARK_START_X, 1.0)
	return LANDMARK_START_X + (span / float(count)) * (float(i) + 0.5)

func _landmark_slot_x(i: int, count: int, half_w: float, placed_x: Array[float]) -> float:
	var span: float = maxf(_course_length - LANDMARK_END_MARGIN - LANDMARK_START_X, 1.0)
	var pitch: float = span / float(count)
	var ideal: float = _landmark_ideal_x(i, count)
	# Never let two artworks crowd: at minimum a full badge width of air, and
	# never less than 60% of the even pitch.
	var min_sep: float = maxf(BAND_ART_SIZE * 1.15, pitch * 0.6)
	var step: float = pitch * 0.25
	# offset 0 first, then -1, +1, -2, +2 ... so the nearest valid cell wins.
	for k in range(0, 9):
		for dir in ([0] if k == 0 else [-1, 1]):
			var cand: float = ideal + float(dir) * float(k) * step
			if cand < LANDMARK_START_X * 0.5 or cand > _course_length - 120.0:
				continue
			if _x_over_gap(cand, half_w):
				continue
			# Never overlap the title or the lounge banner, which claimed their
			# spans before this ran (see _band_reservations).
			if not _band_span_free(cand, half_w):
				continue
			var crowded := false
			for p: float in placed_x:
				if absf(cand - p) < min_sep:
					crowded = true
					break
			if not crowded:
				return cand
	return INF


const WORLD_CARD_H: float = 220.0
## Width comes from the mock-up's aspect, not from the badge lattice.
const WORLD_CARD_W: float = 783.0
const WORLD_CARD_X: float = 400.0

func _build_world_card() -> void:
	if not ResourceLoader.exists(WORLD_CARD_ART):
		return
	var tex: Texture2D = load(WORLD_CARD_ART)
	if tex == null:
		return
	var half_w: float = WORLD_CARD_W * 0.5
	var bx: float = _find_band_slot(WORLD_CARD_X, half_w)
	if is_inf(bx):
		return

	_reserve_band_span(bx, half_w)

	var art := Sprite2D.new()
	art.name = "WorldCard"
	art.texture = tex

	var tw: float = maxf(float(tex.get_width()), 1.0)
	var th: float = maxf(float(tex.get_height()), 1.0)
	var slot_ar: float = WORLD_CARD_W / WORLD_CARD_H
	var rh: float = minf(th, tw / slot_ar)
	var rw: float = minf(tw, rh * slot_ar)
	art.region_enabled = true
	art.region_rect = Rect2((tw - rw) * 0.5, (th - rh) * 0.5, rw, rh)
	art.scale = Vector2(WORLD_CARD_W / rw, WORLD_CARD_H / rh)

	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Centred on the band's own midline, NOT BAND_ART_Y: this piece is as tall
	# as the band itself, so the badge convention of seating art low inside the
	# band would hang half the wordmark below the floor.
	art.position = Vector2(bx, GROUND_Y + WORLD_CARD_H * 0.5)
	art.z_index = 1
	add_child(art)

const LOUNGE_BANNER_W: float = 300.0
const LOUNGE_BANNER_H: float = 104.0
const LOUNGE_BANNER_ART_H: float = 161.0
## Where _build_finish() puts the finish trigger, relative to _course_length.
## Kept as a named constant because the lounge banner's placement depends on it
## — the two silently disagreeing is what pushed the banner off the end stretch.
const FINISH_TRIGGER_OFFSET: float = 120.0
## Clear air between the banner's right edge and the finish ring, so it reads as
## "the last thing you see before the end" rather than crammed against it.
const FINISH_CLEARANCE: float = 90.0

func _build_lounge_banner() -> void:
	var art_tex: Texture2D = null
	if ResourceLoader.exists(LOUNGE_BANNER_ART):
		art_tex = load(LOUNGE_BANNER_ART)

	var fit: float = 1.0
	var half_w: float = LOUNGE_BANNER_W * 0.5
	if art_tex != null:
		fit = LOUNGE_BANNER_ART_H / maxf(float(art_tex.get_height()), 1.0)
		half_w = float(art_tex.get_width()) * fit * 0.5

	var finish_x: float = _course_length + FINISH_TRIGGER_OFFSET
	var max_x: float = finish_x - FINISH_CLEARANCE
	var bx: float = _find_band_slot(max_x, half_w, max_x)
	if is_inf(bx):
		return

	_reserve_band_span(bx, half_w)

	var banner := Node2D.new()
	banner.name = "SmokeLoungeBanner"
	banner.position = Vector2(bx, GROUND_Y + BAND_ART_Y)
	banner.z_index = 1
	add_child(banner)

	if art_tex != null:
		var art := Sprite2D.new()
		art.texture = art_tex
		art.scale = Vector2(fit, fit)
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		banner.add_child(art)
		var breath := banner.create_tween().set_loops()
		breath.tween_property(banner, "scale", Vector2(1.03, 1.03), 1.1).set_trans(Tween.TRANS_SINE)
		breath.tween_property(banner, "scale", Vector2.ONE, 1.1).set_trans(Tween.TRANS_SINE)
		return

	var plate := ColorRect.new()
	plate.color = Color(0.07, 0.03, 0.13, 1.0)
	plate.size = Vector2(LOUNGE_BANNER_W, LOUNGE_BANNER_H)
	plate.position = Vector2(-half_w, -LOUNGE_BANNER_H * 0.5)
	banner.add_child(plate)

	# Mint trim, the Smoke Lounge's own accent (COLOR_LIP_ACCENT's family in
	# secret_realm.gd), so the callout is colour-linked to the place it advertises.
	for edge: Vector2 in [Vector2(0, -1), Vector2(0, 1)]:
		var trim := ColorRect.new()
		trim.color = Color(0.42, 0.95, 0.78, 1.0)
		trim.size = Vector2(LOUNGE_BANNER_W, 5)
		trim.position = Vector2(-half_w, edge.y * (LOUNGE_BANNER_H * 0.5) - (5 if edge.y > 0 else 0))
		banner.add_child(trim)

	var head := Label.new()
	head.text = "SMOKE LOUNGE"
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.position = Vector2(-half_w, -LOUNGE_BANNER_H * 0.5 + 12)
	head.custom_minimum_size = Vector2(LOUNGE_BANNER_W, 0)
	head.add_theme_font_size_override("font_size", 30)
	head.add_theme_color_override("font_color", Color(0.55, 1.0, 0.85))
	head.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	head.add_theme_constant_override("outline_size", 5)
	banner.add_child(head)

	var sub := Label.new()
	sub.text = "▸  CHILL OUT AHEAD  ◂"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(-half_w, -LOUNGE_BANNER_H * 0.5 + 52)
	sub.custom_minimum_size = Vector2(LOUNGE_BANNER_W, 0)
	sub.add_theme_font_size_override("font_size", 17)
	sub.add_theme_color_override("font_color", Color(1.0, 0.86, 0.55))
	sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	sub.add_theme_constant_override("outline_size", 4)
	banner.add_child(sub)

	# Slow breath so it reads as lit signage rather than a flat decal. Anchored
	# to Vector2.ONE, not an absolute — the flaming-diamond lesson.
	var pulse := banner.create_tween().set_loops()
	pulse.tween_property(banner, "scale", Vector2(1.03, 1.03), 1.1).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(banner, "scale", Vector2.ONE, 1.1).set_trans(Tween.TRANS_SINE)

func _find_band_slot(from_x: float, half_w: float, max_x: float = -1.0) -> float:
	var lo: float = 400.0 + half_w
	var hi: float = (_course_length - 120.0 if max_x < 0.0 else max_x) - half_w
	if hi < lo:
		# Course too short to seat art this wide anywhere; centre it and let the
		# caller decide, rather than silently returning a position that overhangs.
		return INF
	var x: float = clampf(from_x, lo, hi)
	var step: float = 90.0
	for i in range(64):
		var fwd: float = x + step * float(i)
		if fwd <= hi and not _x_over_gap(fwd, half_w) and _band_span_free(fwd, half_w):
			return fwd
		var back: float = x - step * float(i)
		if back >= lo and not _x_over_gap(back, half_w) and _band_span_free(back, half_w):
			return back
	return INF

func _build_protocol_landmarks() -> void:
	# (path, is_wide) — square badges fit BAND_ART_SIZE both dimensions;
	# wide artworks are scaled by HEIGHT ONLY so they keep their native aspect
	# ratio instead of being squashed into a square.
	var available: Array[Array] = []
	for entry: Dictionary in BR_ART_ORDER:
		var path: String = str(entry["path"])
		if not ResourceLoader.exists(path):
			continue
		if path == LEGACY_LOUNGE_ART and ResourceLoader.exists(LOUNGE_BANNER_ART):
			continue
		available.append([path, bool(entry["wide"])])
	if available.is_empty():
		return
	var unique_count: int = available.size()
	var span: float = maxf(_course_length - LANDMARK_END_MARGIN - LANDMARK_START_X, 1.0)
	var wanted: int = int(round(span / TARGET_BAND_PITCH))
	var count: int = clampi(wanted, unique_count, unique_count * MAX_BAND_CYCLES)
	var placed_x: Array[float] = []
	for i in range(count):
		var entry: Array = available[i % unique_count]
		var tex: Texture2D = load(entry[0])
		if tex == null:
			continue
		var is_wide: bool = entry[1]
		var art := Sprite2D.new()
		art.texture = tex
		# Normalise wildly different source sizes to a consistent on-screen
		# scale rather than trusting each PNG's native dimensions.
		var target: float = BAND_ART_SIZE
		if is_wide:
			var s: float = target / float(tex.get_height())
			art.scale = Vector2(s, s)  # uniform scale preserves aspect ratio
		else:
			art.scale = Vector2(target / float(tex.get_width()), target / float(tex.get_height()))
		var half_w: float = art.scale.x * float(tex.get_width()) / 2.0
		var ax: float = _landmark_slot_x(i, count, half_w, placed_x)
		if is_inf(ax):
			ax = _find_band_slot(_landmark_ideal_x(i, count), half_w)
			if is_inf(ax):
				# Only ever warn for a piece's FIRST appearance. A dropped
				# repeat is a course that is simply full, which is fine.
				if i < unique_count:
					push_warning("Blaze Rush: no band space for %s" % entry[0])
				continue
		placed_x.append(ax)
		_reserve_band_span(ax, half_w)
		art.position = Vector2(ax, GROUND_Y + BAND_ART_Y)
		art.modulate = Color(1.0, 1.0, 1.0, 1.0)
		# Smooth downscale for photographic brand art (see note above).
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.z_index = 1
		add_child(art)

func _build_speed_atmosphere() -> void:
	var dust := CPUParticles2D.new()
	dust.texture = load("res://src/assets/sprites/fx_dot.png")
	dust.amount = 20
	dust.lifetime = 0.8
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(200.0, 260.0)
	dust.position = Vector2(0.0, 0.0)
	dust.direction = Vector2(-1, 0)
	dust.spread = 15.0
	dust.initial_velocity_min = 120.0
	dust.initial_velocity_max = 220.0
	dust.scale_amount_min = 0.2
	dust.scale_amount_max = 0.5
	dust.color = Color(COLOR_COLLECTIBLE.r, COLOR_COLLECTIBLE.g, COLOR_COLLECTIBLE.b, 0.2)
	_camera.add_child(dust)
	_dust = dust
	_fit_dust()

	_telegraph = Node2D.new()
	_telegraph.name = "Telegraph"
	_telegraph.z_index = 5
	var tg_outline := ColorRect.new()
	tg_outline.color = CANDLE_OUTLINE_COLOR
	tg_outline.size = Vector2(TELEGRAPH_W + 4.0, 260.0)
	tg_outline.position = Vector2(-(TELEGRAPH_W + 4.0) * 0.5, GROUND_Y - 260.0)
	_telegraph.add_child(tg_outline)
	var tg_bar := ColorRect.new()
	tg_bar.color = Color(COLOR_HAZARD.r, COLOR_HAZARD.g, COLOR_HAZARD.b, 1.0)
	tg_bar.size = Vector2(TELEGRAPH_W, 260.0)
	tg_bar.position = Vector2(-TELEGRAPH_W * 0.5, GROUND_Y - 260.0)
	_telegraph.add_child(tg_bar)
	_telegraph_cap = Node2D.new()
	_telegraph_cap.name = "TelegraphCap"
	_telegraph_cap.position = Vector2(0.0, GROUND_Y - 262.0)
	var cap_dark := Polygon2D.new()
	cap_dark.color = CANDLE_OUTLINE_COLOR
	cap_dark.polygon = PackedVector2Array([Vector2(-21, -22), Vector2(21, -22), Vector2(0, 8)])
	_telegraph_cap.add_child(cap_dark)
	var cap_lit := Polygon2D.new()
	cap_lit.color = CANDLE_RIM_COLOR
	cap_lit.polygon = PackedVector2Array([Vector2(-17, -18), Vector2(17, -18), Vector2(0, 3)])
	_telegraph_cap.add_child(cap_lit)
	_telegraph.add_child(_telegraph_cap)
	_telegraph.modulate.a = 0.0
	var cap_pulse := _telegraph_cap.create_tween().set_loops()
	cap_pulse.tween_property(_telegraph_cap, "scale", Vector2(1.18, 1.18), 0.28).set_trans(Tween.TRANS_SINE)
	cap_pulse.tween_property(_telegraph_cap, "scale", Vector2.ONE, 0.28).set_trans(Tween.TRANS_SINE)
	add_child(_telegraph)

## Radial-falloff dot, generated once and cached — the same "no art dependency
## for a one-off cosmetic effect" technique used throughout this codebase
## (lil_blunt_visual.gd, boss_health_bar.gd, secret_realm.gd).
var _glow_tex: ImageTexture
func _make_glow_texture() -> ImageTexture:
	if _glow_tex:
		return _glow_tex
	var size := 32
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var center := Vector2(size / 2.0, size / 2.0)
	for x in range(size):
		for y in range(size):
			var d := Vector2(x, y).distance_to(center) / (size / 2.0)
			var a := clampf(1.0 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a * a))
	_glow_tex = ImageTexture.create_from_image(img)
	return _glow_tex

func _build_ground(layout: Dictionary) -> void:
	# Walkable floor split around "gap" obstacles.
	var gaps: Array = []
	for ob in layout.get("obstacles", []):
		if ob.get("type", "") == "gap":
			gaps.append(Vector2(ob.x, ob.x + ob.get("w", 140.0)))
	gaps.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	# Kept for _build_protocol_landmarks(): logos only over real band.
	_gap_spans.clear()
	for g: Vector2 in gaps:
		_gap_spans.append(g)

	_make_left_apron()
	var cursor: float = FLOOR_START_X
	for gap in gaps:
		_make_floor_segment(cursor, gap.x)
		cursor = gap.y
	_make_floor_segment(cursor, _course_length + 600.0)

## Where the first floor segment starts (the cube spawns at x = 0).
const FLOOR_START_X: float = -200.0
## How far left the decorative apron reaches, and how wide it is.
const APRON_LEFT_X: float = -1400.0

func _make_left_apron() -> void:
	var apron := Node2D.new()
	apron.name = "LeftApron"
	apron.position = Vector2(APRON_LEFT_X, GROUND_Y)
	_add_band_visuals(apron, FLOOR_START_X - APRON_LEFT_X)
	apron.visible = float(_framing.get("zoom", 1.0)) > 1.001
	add_child(apron)
	_left_apron = apron

## The floor band's look, shared by every segment and the apron: a lit top, a
## darker body (as deep as the FRAMING asks — visual only), faint seams, a mint
## top edge. Collision is built separately and never changes.
func _add_band_visuals(parent: Node2D, w: float) -> void:
	var visual := ColorRect.new()
	visual.color = COLOR_SAFE_GROUND.lightened(0.14)
	visual.size = Vector2(w, 60.0)
	parent.add_child(visual)
	var visual_body := ColorRect.new()
	visual_body.position = Vector2(0.0, 60.0)
	visual_body.color = COLOR_SAFE_GROUND.darkened(0.22)
	# Body = depth - 60 (160 at the authored 220). BlazeFraming extends the depth
	# on a TALL view so there is no strip of plate under the band; collision
	# stays 220 (see _make_floor_segment).
	visual_body.size = Vector2(w, _band_depth() - 60.0)
	parent.add_child(visual_body)
	_band_bodies.append(visual_body)
	for seam_y in [110.0, 165.0]:
		var seam := ColorRect.new()
		seam.position = Vector2(0.0, seam_y)
		seam.color = Color(0, 0, 0, 0.12)
		seam.size = Vector2(w, 2.0)
		parent.add_child(seam)
	var edge := ColorRect.new()
	edge.color = COLOR_SAFE_EDGE
	edge.size = Vector2(w, 4.0)
	parent.add_child(edge)

## Visual body ColorRects of every floor segment (+ apron), so a rotation can
## re-deepen them without rebuilding the course.
var _band_bodies: Array[ColorRect] = []
var _left_apron: Node2D = null

func _band_depth() -> float:
	return float(_framing.get("band_depth", BlazeFraming.BAND_DEPTH))

func _make_floor_segment(from_x: float, to_x: float) -> void:
	var w := to_x - from_x
	if w <= 0.0:
		return
	var body := StaticBody2D.new()
	body.position = Vector2(from_x, GROUND_Y)
	_add_band_visuals(body, w)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	# COLLISION IS ALWAYS 220 u, whatever the visual depth: the fairness windows
	# (tests/blaze_rush_window_test.gd) were measured against this shape.
	shape.size = Vector2(w, 220.0)
	col.shape = shape
	col.position = Vector2(w / 2.0, 110.0)
	body.add_child(col)
	add_child(body)

func _build_obstacles(layout: Dictionary) -> void:
	for ob in layout.get("obstacles", []):
		match ob.get("type", ""):
			"candle":
				_make_candle(ob.x)
				_hazard_x.append(ob.x)
			"fud_wall":
				_make_fud_wall(ob.x)
			"smoke":
				_make_smoke_token(ob.x, ob.get("y", 60.0))
			"gap":
				_hazard_x.append(ob.x)  # lethal if mistimed; telegraph it too
	_hazard_x.sort()

func _make_candle(x: float) -> void:
	# Red market-dip candle: thin wick + body, kills on touch.
	var area := Area2D.new()
	area.position = Vector2(x, GROUND_Y)
	area.collision_mask = 2  # player runs on layer 2
	area.set_meta("hazard", true)
	var outline := ColorRect.new()
	outline.name = "CandleOutline"
	outline.color = CANDLE_OUTLINE_COLOR
	outline.size = Vector2(18 + 2 * (CANDLE_RIM_PX + CANDLE_OUTLINE_PX), 34 + CANDLE_RIM_PX + CANDLE_OUTLINE_PX)
	outline.position = Vector2(-9 - CANDLE_RIM_PX - CANDLE_OUTLINE_PX, -34 - CANDLE_RIM_PX - CANDLE_OUTLINE_PX)
	area.add_child(outline)
	var rim := ColorRect.new()
	rim.name = "CandleRim"
	rim.color = CANDLE_RIM_COLOR
	rim.size = Vector2(18 + 2 * CANDLE_RIM_PX, 34 + CANDLE_RIM_PX)
	rim.position = Vector2(-9 - CANDLE_RIM_PX, -34 - CANDLE_RIM_PX)
	area.add_child(rim)
	var body := ColorRect.new()
	body.color = COLOR_HAZARD
	body.size = Vector2(18, 34)
	body.position = Vector2(-9, -34)
	area.add_child(body)
	var wick_outline := ColorRect.new()
	wick_outline.color = CANDLE_OUTLINE_COLOR
	wick_outline.size = Vector2(4 + 2 * CANDLE_OUTLINE_PX, 14 + CANDLE_OUTLINE_PX)
	wick_outline.position = Vector2(-2 - CANDLE_OUTLINE_PX, -48 - CANDLE_OUTLINE_PX)
	area.add_child(wick_outline)
	var wick := ColorRect.new()
	wick.color = Color(1.0, 0.55, 0.15, 0.9)
	wick.size = Vector2(4, 14)
	wick.position = Vector2(-2, -48)
	area.add_child(wick)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(14, 30)
	col.shape = shape
	col.position = Vector2(0, -17)
	area.add_child(col)
	area.body_entered.connect(func(b: Node2D) -> void:
		if b == _player:
			_crash()
	)
	var ember := CPUParticles2D.new()
	ember.texture = load("res://src/assets/sprites/fx_dot.png")
	ember.amount = 3
	ember.lifetime = 0.6
	ember.position = Vector2(0, -50)
	ember.direction = Vector2(0, -1)
	ember.spread = 15.0
	ember.initial_velocity_min = 15.0
	ember.initial_velocity_max = 30.0
	ember.scale_amount_min = 0.1
	ember.scale_amount_max = 0.2
	ember.color = Color(1.0, 0.6, 0.2, 0.7)
	area.add_child(ember)
	var notifier := VisibleOnScreenNotifier2D.new()
	ember.emitting = false
	notifier.screen_entered.connect(func() -> void: ember.emitting = true)
	notifier.screen_exited.connect(func() -> void: ember.emitting = false)
	area.add_child(notifier)
	add_child(area)

func _make_fud_wall(x: float) -> void:
	# Solid block: landing on top is safe, slamming the side is a crash
	# (checked via collision normal in _physics_process).
	var body := StaticBody2D.new()
	body.position = Vector2(x, GROUND_Y - 52.0)
	body.set_meta("fud_wall", true)
	var visual := ColorRect.new()
	visual.color = Color(0.3, 0.2, 0.55, 1.0)
	visual.size = Vector2(46, 52)
	visual.position = Vector2(-23, 0)
	body.add_child(visual)
	var tag := Label.new()
	tag.text = "FUD"
	tag.position = Vector2(-17, 15)
	tag.add_theme_font_size_override("font_size", 16)
	tag.add_theme_color_override("font_color", Color(1, 0.9, 0.6))
	tag.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	tag.add_theme_constant_override("outline_size", 4)
	body.add_child(tag)
	var top_lip := ColorRect.new()
	top_lip.color = COLOR_SAFE_EDGE  # thick cyan-mint top lip: the glance-test "landable" signal
	top_lip.size = Vector2(46, 4)
	top_lip.position = Vector2(-23, 0)
	body.add_child(top_lip)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(46, 52)
	col.shape = shape
	col.position = Vector2(0, 26)
	body.add_child(col)
	add_child(body)

## Peak of a ground jump: v^2 / 2g. Anything above this is unreachable.
const JUMP_PEAK: float = (JUMP_VELOCITY * JUMP_VELOCITY) / (2.0 * GRAVITY)
## Ceiling for a HOVER/jump token: the jump peak plus most of a FUD wall's
## 52px, minus a margin so it is comfortably grabbable, not a pixel-perfect
## apex.
const TOKEN_MAX_HEIGHT: float = JUMP_PEAK + 34.0
const GROUND_TOKEN_CUTOFF: float = 70.0
const WALK_CLAIM_HEIGHT: float = 18.0
const TOKEN_SCALE := Vector2(0.26, 0.26)
const STALE_PICKUP_SLACK: float = 60.0

func _make_smoke_token(x: float, height: float) -> void:
	var actual_height: float = height
	if height <= GROUND_TOKEN_CUTOFF:
		actual_height = WALK_CLAIM_HEIGHT
	else:
		actual_height = minf(height, TOKEN_MAX_HEIGHT)
	var area := Area2D.new()
	area.position = Vector2(x, GROUND_Y - actual_height)
	area.collision_mask = 2
	var puff := Sprite2D.new()
	puff.texture = preload("res://src/assets/sprites/fx_flame_diamond_blue.png")
	puff.scale = TOKEN_SCALE
	area.add_child(puff)
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 26.0   # forgiving grab at 320px/s (was 14)
	col.shape = shape
	area.add_child(col)
	# How far the player may legitimately be from this token's centre for a
	# `body_entered` on it to be trusted. See the STALE PICKUP note below —
	# this is the token's own real collision radius, not a hand-tuned guess.
	var claim_radius: float = shape.radius + STALE_PICKUP_SLACK
	var pulse := puff.create_tween().set_loops()
	var tok_base: Vector2 = puff.scale
	pulse.tween_property(puff, "scale", tok_base * 1.12, 0.5).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(puff, "scale", tok_base, 0.5).set_trans(Tween.TRANS_SINE)
	area.body_entered.connect(func(b: Node2D) -> void:
		if b == _player and area.visible and not _crash_pending \
				and _player.global_position.distance_to(area.global_position) <= claim_radius:
			area.visible = false
			area.set_deferred("monitoring", false)
			_smoke_this_attempt += 1
			_update_hud()
			AudioManager.play_sfx("coin")
			_buzz(HAPTIC_PICKUP_MS)
			_spawn_pickup_burst(area.global_position)
	)
	add_child(area)
	_smoke_tokens.append(area)

## One-shot cream burst on pickup — proximity feedback, not a continuous effect.
func _spawn_pickup_burst(pos: Vector2) -> void:
	var burst := CPUParticles2D.new()
	burst.texture = load("res://src/assets/sprites/fx_dot.png")
	burst.amount = 10
	burst.lifetime = 0.3
	burst.one_shot = true
	burst.emitting = true
	burst.spread = 180.0
	burst.initial_velocity_min = 40.0
	burst.initial_velocity_max = 90.0
	burst.scale_amount_min = 0.2
	burst.scale_amount_max = 0.4
	burst.color = COLOR_COLLECTIBLE
	burst.global_position = pos
	add_child(burst)
	get_tree().create_timer(0.5).timeout.connect(func() -> void:
		if is_instance_valid(burst):
			burst.queue_free())

func _build_finish() -> void:
	var area := Area2D.new()
	area.position = Vector2(_course_length + FINISH_TRIGGER_OFFSET, GROUND_Y - 60.0)
	area.collision_mask = 2
	var ring := ColorRect.new()
	ring.color = Color(1.0, 0.85, 0.2, 1.0)
	ring.size = Vector2(20, 120)
	ring.position = Vector2(-10, -60)
	area.add_child(ring)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(20, 300)
	col.shape = shape
	area.add_child(col)
	area.body_entered.connect(func(b: Node2D) -> void:
		if b == _player:
			_finish_run()
	)
	add_child(area)

func _build_player() -> void:
	_player = CharacterBody2D.new()
	_player.collision_layer = 2
	_player.collision_mask = 1
	_player_visual = Node2D.new()
	var cube := ColorRect.new()
	cube.color = Color(0.3, 1.0, 0.35, 1.0)  # brighter/more saturated neon green
	cube.size = Vector2(PLAYER_SIZE, PLAYER_SIZE)
	cube.position = Vector2(-PLAYER_SIZE / 2.0, -PLAYER_SIZE / 2.0)
	_player_visual.add_child(cube)
	for eye_x in [-6.0, 4.0]:
		var eye := ColorRect.new()
		eye.color = Color(0.05, 0.05, 0.1, 1.0)
		eye.size = Vector2(4, 7)
		eye.position = Vector2(eye_x, -6)
		_player_visual.add_child(eye)
	_player.add_child(_player_visual)
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(PLAYER_SIZE - 4.0, PLAYER_SIZE - 4.0)
	col.shape = shape
	_player.add_child(col)
	_board = BlazeBoard.new()
	add_child(_board)                                      # before him: he stands in front of the deck
	add_child(_player)
	_board.setup(_board_zone, GROUND_Y, _make_glow_texture())

	var trail := CPUParticles2D.new()
	trail.texture = load("res://src/assets/sprites/fx_dot.png")
	trail.amount = 25
	trail.lifetime = 0.35
	trail.direction = Vector2(-1, 0)
	trail.spread = 8.0
	trail.initial_velocity_min = 40.0
	trail.initial_velocity_max = 90.0
	trail.scale_amount_min = 0.25
	trail.scale_amount_max = 0.45
	trail.color = Color(COLOR_COLLECTIBLE.r, COLOR_COLLECTIBLE.g, COLOR_COLLECTIBLE.b, 0.55)
	_player.add_child(trail)

	_reset_player()

func _build_camera() -> void:
	_camera = Camera2D.new()
	_camera.position = Vector2(0, float(_framing.get("cam_y", BlazeFraming.BASE_CAM_Y)))
	_camera.zoom = Vector2.ONE * float(_framing.get("zoom", 1.0))
	add_child(_camera)
	_camera.make_current()
	# Cube and track agree from the first frame (the camera is built after the
	# player, so _reset_player could not place it).
	_camera.position.x = _player.position.x + _look_ahead
	_maybe_show_rotate_cue()

func _let_taps_through(node: Node) -> void:
	if node is Control and not (node is BaseButton):
		var ctrl: Control = node as Control
		if ctrl.mouse_filter == Control.MOUSE_FILTER_STOP:
			ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child in node.get_children():
		_let_taps_through(child)

## Metrics the framing is computed against: the test override, else the live ones
## (MobileLayoutManager's, kept current on resize) or a fresh read.
func _framing_metrics() -> TouchMetrics:
	if framing_metrics_override != null:
		return framing_metrics_override
	return TouchUi.metrics()

## Re-frame after a window resize or phone rotation. The course itself is never
## rebuilt: camera zoom / y, the floor band's visual depth, the left apron, the
## backdrop plate and the portrait cue all follow the new shape in place.
func _on_viewport_resized() -> void:
	if _camera == null:
		return
	_framing = BlazeFraming.compute(get_viewport_rect().size, _framing_metrics())
	_look_ahead = float(_framing["look_ahead"])
	_apply_framing()
	_sync_touch_hud()

func _apply_framing() -> void:
	_camera.zoom = Vector2.ONE * float(_framing["zoom"])
	_camera.position.y = float(_framing["cam_y"])
	if _player != null:
		_camera.position.x = _player.position.x + _look_ahead
	var body_h: float = _band_depth() - 60.0
	for body: ColorRect in _band_bodies:
		if is_instance_valid(body):
			body.size.y = body_h
	if _left_apron != null and is_instance_valid(_left_apron):
		_left_apron.visible = float(_framing["zoom"]) > 1.001
	_fit_dust()
	_layout_backdrop()
	_maybe_show_rotate_cue()

func _fit_dust() -> void:
	if _dust == null or not is_instance_valid(_dust):
		return
	var vis: Vector2 = _framing.get("vis", Vector2(1280.0, 720.0))
	var k: float = maxf(1.0, vis.y / 720.0)
	_dust.emission_rect_extents = Vector2(200.0, 260.0 * k)
	var wanted: int = int(round(20.0 * k))
	if _dust.amount != wanted:
		_dust.amount = wanted

## One-time wordless "turn the phone" cue, portrait on a touch device only.
func _maybe_show_rotate_cue() -> void:
	if _framing.is_empty() or not bool(_framing.get("portrait", false)):
		return
	if BlazeRotateCue.was_shown() or not TouchUi.is_touch():
		return
	BlazeRotateCue.show_on(self, _framing_metrics().dp)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_TOP_WIDE)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	layer.add_child(margin)
	_hud_margin = margin

	var row := HBoxContainer.new()
	margin.add_child(row)

	_smoke_label.add_theme_font_size_override("font_size", 52)
	row.add_child(_smoke_label)

	var spacer := Control.new()
	spacer.name = "HudSpacer"
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(spacer)

	_attempt_label.add_theme_font_size_override("font_size", 52)
	row.add_child(_attempt_label)

	var tapout_face := TextureRect.new()
	tapout_face.name = "TapOutFace"
	tapout_face.texture = preload("res://src/assets/sprites/sprite_lil-blunt_tapout.png")
	tapout_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tapout_face.custom_minimum_size = Vector2(58, 58)
	tapout_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tapout_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	row.add_child(tapout_face)

	var tapout_btn := Button.new()
	tapout_btn.name = "TapOutButton"
	tapout_btn.text = "  TAP OUT (Q)  "
	tapout_btn.focus_mode = Control.FOCUS_NONE
	tapout_btn.custom_minimum_size = Vector2(210, 58)
	tapout_btn.add_theme_font_size_override("font_size", 26)
	tapout_btn.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	tapout_btn.add_theme_constant_override("outline_size", 4)
	var exit_plate := StyleBoxFlat.new()
	exit_plate.bg_color = Color(0.55, 0.09, 0.14, 0.94)
	exit_plate.set_corner_radius_all(8)
	exit_plate.content_margin_left = 14
	exit_plate.content_margin_right = 14
	tapout_btn.add_theme_stylebox_override("normal", exit_plate)
	var exit_hover := exit_plate.duplicate()
	exit_hover.bg_color = Color(0.78, 0.16, 0.20, 0.98)
	tapout_btn.add_theme_stylebox_override("hover", exit_hover)
	tapout_btn.add_theme_stylebox_override("pressed", exit_hover)
	tapout_btn.pressed.connect(_exit_to_level)
	row.add_child(tapout_btn)
	_tapout_button = tapout_btn


	_update_hud()

## Canvas units from the viewport's right edge that the layout's Pause button actually
## occupies (plus a gap), or 0 when no blaze layout is up yet. Read from the live layout so a
## tablet's x1.2 tier and the player's button-size preference are honoured.
func _pause_button_clearance(m: TouchMetrics) -> float:
	var mgr: Node = get_node_or_null("/root/MobileLayoutManager")
	if mgr == null:
		return 0.0
	var lay: Variant = mgr.call(&"layout")
	if not (lay is TouchLayout):
		return 0.0
	var btn: VirtualButton = (lay as TouchLayout).find_button(&"pause")
	if btn == null or btn.size.x <= 1.0:
		return 0.0
	return m.viewport_size.x - btn.position.x + HUD_PAUSE_GAP_DP * m.dp

func _sync_touch_hud() -> void:
	var touch: bool = _touch_mode()
	if _tapout_button != null and is_instance_valid(_tapout_button):
		_tapout_button.visible = not touch
	if _hud_margin == null or not is_instance_valid(_hud_margin):
		return
	var left: float = HUD_MARGIN_X
	var top: float = HUD_MARGIN_Y
	var right: float = HUD_MARGIN_X
	if touch:
		var m: TouchMetrics = _framing_metrics()
		left = maxf(HUD_MARGIN_X, m.safe_rect.position.x)
		top = maxf(HUD_MARGIN_Y, m.safe_rect.position.y)
		right = maxf(HUD_MARGIN_X, m.viewport_size.x - m.safe_rect.end.x) + (PAUSE_ZONE_W_DP + HUD_PAUSE_GAP_DP) * m.dp
		# The real button is bigger than the nominal zone on a tablet (tier 1.2) and with the
		# player's own button-size preference (up to x1.5): clear whatever is actually there.
		right = maxf(right, _pause_button_clearance(m))
	_hud_has_touch_margins = touch
	_hud_margin.add_theme_constant_override("margin_left", int(round(left)))
	_hud_margin.add_theme_constant_override("margin_top", int(round(top)))
	_hud_margin.add_theme_constant_override("margin_right", int(round(right)))

# --- run loop ----------------------------------------------------------------

const EXIT_KEYS := [KEY_ESCAPE, KEY_Q, KEY_BACKSPACE]

func _input(event: InputEvent) -> void:
	var wants_exit := event.is_action_pressed("ui_cancel")
	if not wants_exit and event is InputEventKey:
		var k := event as InputEventKey
		wants_exit = k.pressed and not k.echo and k.keycode in EXIT_KEYS
	if wants_exit:
		get_viewport().set_input_as_handled()
		_exit_to_level()
		return
	# The layout's Pause button (and a gamepad's Start) press the `pause` action: open the
	# wordless card. Resuming from it is the card's own job (BlazePause._input / PLAY).
	if event.is_action_pressed(&"pause") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_open_pause_card()

func _unhandled_input(event: InputEvent) -> void:
	if _run_paused:
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		if not _tap_field_live():
			_on_tap()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed \
			and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		# LEFT button only (a touch tap's emulated mouse press is the left button): the
		# wheel and the other buttons also arrive as pressed MouseButton events, and now
		# that a click anywhere reaches here they must not make the cube jump.
		if not _tap_field_live():
			_on_tap()
	elif event.is_action_pressed("jump"):
		_on_tap()

func _on_tap() -> void:
	if not _armed:
		if _reveal_ready and not _card_open:
			_start_run()
		return
	if Engine.get_process_frames() == _arm_frame:
		return
	_queue_jump()

## Remember a tap for the buffer window (0.10 s on touch, 0.06 s on desktop).
func _queue_jump() -> void:
	_jump_buffer = JUMP_BUFFER_TOUCH_S if TouchUi.is_touch() else JUMP_BUFFER_DESKTOP_S

## Forget every remembered tap and the coyote grace. Called on pause and resume so
## a tap registered at the pause edge cannot fire a jump the moment the run
## resumes (the buffers only decay inside _physics_process).
func _clear_input_buffers() -> void:
	_jump_buffer = 0.0
	_coyote = 0.0

## Freeze the run (focus lost, the wordless pause card). This is the single seam the card
## calls; the buffers are cleared so a tap queued at the pause edge cannot fire on resume.
func _pause_run() -> void:
	if _run_paused:
		return
	_run_paused = true
	_clear_input_buffers()
	set_physics_process(false)

func _resume_run() -> void:
	if not _run_paused:
		return
	_run_paused = false
	_clear_input_buffers()
	set_physics_process(true)

func is_run_paused() -> bool:
	return _run_paused


## True while the pause card is up.
func is_pause_card_open() -> bool:
	return _card_open

func _open_pause_card() -> void:
	if _card == null or _card_open or _finished or _exiting:
		return
	_pause_run()
	_card_open = true
	if _cue != null:
		_cue.hide_cue()   # the hand would sit under the dim
	_card.open()
	touch_profile_changed.emit()

func _close_pause_card() -> void:
	if not _card_open:
		return
	_card_open = false
	_card.close()
	touch_profile_changed.emit()

func _on_card_play() -> void:
	if not _card_open:
		return
	_close_pause_card()
	_resume_run()
	if _touch_mode():
		_armed = false
		_show_cue_if_waiting()

## EXIT: the very same path as Esc / Q / the finish line.
func _on_card_exit() -> void:
	if not _card_open:
		return
	_exit_to_level()

## A phone call, the notification shade, an app switch: the tab loses focus without a
## release event for anything. A TOUCH player gets the card (and the controls are released
## by the manager's own focus handler); desktop keeps its old behaviour of carrying on.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if _player != null and _touch_mode():
			_open_pause_card()

func _update_jump(delta: float) -> void:
	if _player.is_on_floor():
		_coyote = COYOTE_S
	else:
		_coyote = maxf(_coyote - delta, 0.0)
	if _jump_buffer > 0.0 and _coyote > 0.0:
		_player.velocity.y = JUMP_VELOCITY
		_jump_buffer = 0.0
		_coyote = 0.0
		_spin_cube()
		# ONE haptic per tap: while the touch layer's tap field is live it already buzzed on
		# the finger-down (VirtualTapField.buzz_ms), so the takeoff stays silent; the
		# takeoff buzz covers the fallback path, where nothing else vibrates.
		if not _tap_field_live():
			_buzz(HAPTIC_JUMP_MS)
	else:
		_jump_buffer = maxf(_jump_buffer - delta, 0.0)

## Haptic tick, touch devices only (TouchActions.buzz is Input.vibrate_handheld:
## Android browsers and native; silently nothing on iOS Safari and desktop).
func _buzz(duration_ms: int) -> void:
	if TouchUi.is_touch():
		_haptic_sent += 1
		TouchActions.buzz(duration_ms)

## How many haptic ticks were actually forwarded to TouchActions (a counter the
## tests read: it must stay 0 on a mouse-and-keyboard machine).
var _haptic_sent: int = 0

func _physics_process(delta: float) -> void:
	if _finished or _player == null:
		return
	# HOLDING for the player's tap (touch armed start / after the pause card): nothing moves.
	if not _armed:
		return

	_update_board()
	if _on_board:
		_player.velocity = _board.ride(_player.position, _player.velocity, _current_speed, Input.get_axis("move_left", "move_right"),
			_jump_buffer > 0.0, GRAVITY, delta)
		_jump_buffer = 0.0
	else:
		_player.velocity.x = _current_speed
		_player.velocity.y += GRAVITY * delta
		_update_jump(delta)

	_player.move_and_slide()
	_board.follow(_player.position, _player.velocity, delta)

	# Side-slamming a FUD wall is a crash; landing on top is safe.
	for i in range(_player.get_slide_collision_count()):
		var collision := _player.get_slide_collision(i)
		var collider := collision.get_collider()
		if collider and collider.has_meta("fud_wall") and absf(collision.get_normal().x) > 0.5:
			_crash()
			return

	if _player.position.y > CRASH_Y:
		_crash()
		return

	_camera.position.x = _player.position.x + _look_ahead
	_update_telegraph()

## He steps onto the board as he reaches it and off it where its stretch ends.
func _update_board() -> void:
	var there: bool = _board.covers(_player.position.x)
	if there == _on_board:
		return
	_on_board = there
	if there:
		_board.mount()
		if _turn != null: _turn.kill()
		_turn = create_tween()
		_turn.tween_property(_player_visual, "rotation", roundf(_player_visual.rotation / TAU) * TAU, 0.18)
		AudioManager.play_sfx("powerup")
		_buzz(HAPTIC_PICKUP_MS)
	else:
		_board.leave()

## Find the next lethal hazard ahead of the player and fade the warning bar
## in as it enters TELEGRAPH_LEAD range; fully transparent otherwise.
func _update_telegraph() -> void:
	if _telegraph == null:
		return
	var px := _player.position.x
	var next_x := -1.0
	for hx in _hazard_x:
		if hx > px and not _board.covers(hx):              # the board carries him over what lies in its stretch
			next_x = hx
			break
	if next_x < 0.0:
		_telegraph.modulate.a = 0.0
		return
	var dist := next_x - px
	if dist > TELEGRAPH_LEAD:
		_telegraph.modulate.a = 0.0
		return
	_telegraph.position.x = next_x  # the 14 u bar and its cap are centred on the hazard
	_telegraph.modulate.a = clampf(1.0 - dist / TELEGRAPH_LEAD, 0.0, 1.0) * 0.85

var _turn: Tween = null

func _spin_cube() -> void:
	_turn = create_tween()
	_turn.tween_property(_player_visual, "rotation", _player_visual.rotation + PI, 0.35)

## True from the moment a crash is registered until the tokens have actually
## been restored. Set for exactly one frame; read by the pickup handler.
var _crash_pending: bool = false

func _crash() -> void:
	if _finished:
		return
	_attempts += 1
	_smoke_this_attempt = 0
	AudioManager.play_sfx("hit")
	_buzz(HAPTIC_CRASH_MS)
	_reset_player()
	_crash_pending = true
	_restore_tokens.call_deferred()
	_update_hud()

## Put every diamond back and reopen it for collection. Deferred out of
## _crash() so a pickup in the same frame cannot re-collect one.
func _restore_tokens() -> void:
	for token in _smoke_tokens:
		if not is_instance_valid(token):
			continue
		token.visible = true
		token.monitoring = true
	_crash_pending = false

const RESPAWN_Y: float = GROUND_Y - 12.0

func _reset_player() -> void:
	_player.position = Vector2(0.0, RESPAWN_Y)
	_player.velocity = Vector2.ZERO
	_player_visual.rotation = 0.0
	_on_board = false
	if _board != null: _board.park()
	# A tap during the respawn is not lost: is_on_floor() still reports the stale
	# pre-teleport slide until the next move_and_slide, so grant the coyote grace
	# explicitly (the buffer is deliberately NOT cleared by a crash).
	_coyote = COYOTE_S
	if _camera != null:
		_camera.position.x = _player.position.x + _look_ahead
		_update_telegraph()

func _update_hud() -> void:
	_smoke_label.text = "BLAZE DIAMONDS %d" % _smoke_this_attempt
	_attempt_label.text = "ATTEMPT %d " % _attempts

# --- finish / exit -----------------------------------------------------------

func _finish_run() -> void:
	if _finished:
		return
	_finished = true

	# Bank the run: SMOKE persists, score pays out (no combo interference).
	GameManager.add_smoke(_smoke_this_attempt)
	ComboSystem.add_score_no_combo(_smoke_this_attempt * SCORE_PER_SMOKE)
	GoldMineSystem.add_blaze_diamonds(_smoke_this_attempt)

	var first_clear: bool = not GameManager.blaze_rush_completed.get(_level_index, false)
	# Same rename as the HUD label above — the exit toast is the last thing a
	# player sees this value called, so leaving it "SMOKE" here would have
	# reintroduced the inconsistency in a different spot.
	var toast_lines: Array[String] = ["BLAZE RUSH CLEAR!", "+%d BLAZE DIAMONDS" % _smoke_this_attempt]
	if first_clear:
		GoldMineSystem.mine_gold(COMPLETION_GOLD)
		toast_lines.append("+%d GOLD" % COMPLETION_GOLD)
		if _attempts == 1:
			var kept := GoldMineSystem.collect_diamonds(FLAWLESS_DIAMONDS)
			toast_lines.append("FLAWLESS! +%d DIAMONDS (1 burned)" % kept)
		GameManager.blaze_rush_completed[_level_index] = true

	AudioManager.play_sfx("powerup")
	_show_toast("\n".join(toast_lines))
	await get_tree().create_timer(1.2, true, false, true).timeout
	_exit_to_level()

func _show_toast(text: String) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.set_anchors_preset(Control.PRESET_CENTER)
	label.add_theme_font_size_override("font_size", 52)
	label.modulate = Color(1.0, 0.85, 0.3, 1.0)
	layer.add_child(label)

func _exit_to_level() -> void:
	if _exiting:
		return
	_exiting = true
	# Use snapshots taken at _ready() — dash_return may have been cleared
	# mid-run by a reset_session() or a double-exit call.
	var return_path: String = _return_path
	var portal_pos: Vector2 = _return_pos
	if portal_pos != Vector2.ZERO:
		GameManager.save_checkpoint(_level_index, 990 + _level_index, portal_pos)
	GameManager.dash_return = {}
	# Tell the level it is a RETURN from Blaze (LevelBase._start_stage_audio reads
	# and clears this): its song carries on instead of restarting, and the
	# stage-intro voice line is not replayed.
	GameManager.side_return = {"kind": "blaze", "level": _level_index}
	_release_music(true)
	# Same realm-matched wipe as the entry (blaze_portal.gd) — the exit must
	# not un-match what the entry just established.
	SceneRouter.load_scene(return_path, SceneRouter.blaze_transition_for_level(_level_index),
		SceneRouter.blaze_wipe_seconds())
	_arm_exit_watchdog(return_path)

func _arm_exit_watchdog(return_path: String) -> void:
	# ignore_time_scale so a stuck Engine.time_scale cannot disarm the net.
	await get_tree().create_timer(2.5, true, false, true).timeout
	if not is_inside_tree():
		return
	var cur := get_tree().current_scene
	if is_instance_valid(cur) and cur.scene_file_path == return_path:
		return  # SceneRouter did its job.
	push_warning("BlazeRush: SceneRouter did not land %s in 2.5s — forcing." % return_path)
	# Lift any wipe/fade overlay the stalled router left on screen, or the
	# forced scene change lands behind an opaque rectangle.
	SceneTransition.fade_in()
	StateMachine.change_state(StateMachine.State.TRANSITIONING)
	var err := get_tree().change_scene_to_file(return_path)
	if err != OK:
		push_error("BlazeRush: forced exit to %s failed (err %d)" % [return_path, err])
