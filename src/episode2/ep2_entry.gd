extends Node

const SESSION_ROOT := preload("res://src/episode2/session/ep2_session_root.tscn")
const MENU_SCENE := "res://src/ui/main_menu.tscn"

const TRACK_PLAN: Array = Episode2Tracks.LEGS

var _root: Node = null
## TEST-ONLY distance probe. With ?ep2probe=1 on web, prints "[EP2] d=<m>" each
## metre so a browser harness can time inputs by track position, not wall-clock
## (software-rendered CI browsers run the sim well below real time). Off otherwise.
var _probe: bool = false
var _leg_offset: int = 0
var _probe_last: int = -1
var _probe_chamber_t: float = 0.0
## TEST-ONLY. ?ep2bot=1 on web hands the runner to RunnerAutopilot (the same
## player the solvability gate uses), so a browser capture shows clean play.
var _bot: bool = false
var _ended: bool = false
var _lake_complete: bool = false
var _chase_begun: bool = false          # the last room ended with him riding after Jack Hammer
var _hud: Label = null
var _hint: Label = null
var _banner: Label = null
const KEYS_SHOW_SECONDS := 3.0
var _keys_t: float = 0.0
var _title: Label = null
var _title_done_for: int = 0

signal touch_profile_changed
const TOUCH_GROUP := &"touch_controls_wanted"
const PROFILE_END := &"ep2_end"
const PROFILE_NONE := &"none"
const PROFILE_RUNNER := &"ep2_runner"
const PROFILE_FOOT := &"ep2_foot"
## The wordless pause card (touch). Built on first use; Escape / the card's HOME leave through the same path.
var _overlay: Ep2TouchOverlay = null
var _pause_open: bool = false
var _run_controls: RunControls
var _saved_offset: int = 0
## The dimmed last frame behind the run-over buttons (touch): the screen is never plain black.
var _scrim_layer: CanvasLayer = null

const ACCESS_SHA256 := "oNnp3gYj9AxoCW/G7jmhAtt4RK0pxyT2xg4gDl8Eajs="
const UNLOCK_FILE := "user://ep2_unlock.cfg"
const HarnessHooks := preload("res://src/debug/harness_hooks.gd")   # test-harness hooks, compiled out unless the gm_harness feature tag is set
var _gate: Control = null
var _gate_input: LineEdit = null
var _gate_msg: Label = null
var _gate_scroll: ScrollContainer
var _gate_box: VBoxContainer
var _gate_title: Label
var _gate_zoom: Button
var _gate_submit: Button
var _gate_back: Button
var _gate_accepted := false
var _gate_zoomed := false
var _entry_recovery_armed := false

func _ready() -> void:
	_build_hud()
	if OS.has_feature("web") and bool(JavaScriptBridge.eval("new URLSearchParams(window.location.search).get('ep2lakeprobe') === '1'", true)):
		_probe_lake_assets()
	Ep2Extras.mount_gate = _extras_mount_ok
	Ep2Extras.start(self)          # web: fetch ep2_extras.pck (two-storey Armory, Tripo Rich & Utah) long before the town
	Ep2HeistFilm.start_fetch(self) # web: the auction's film follows the pack, so it is in long before the hall
	# HARNESS BUILDS ONLY (HarnessHooks, compiled out of the shipped build): remember the unlock on this device exactly as a
	# correct code does. The prompt and the code path are untouched; on the live site the code is the only way in.
	if HarnessHooks.ep2_remembered_unlock_requested():
		_write_unlock()
	if _is_unlocked():
		_begin()
	else:
		_show_gate()

static func code_ok(code: String) -> bool:
	return Marshalls.raw_to_base64(code.strip_edges().sha256_buffer()) == ACCESS_SHA256

func _is_unlocked() -> bool:
	HarnessHooks.apply_ep2_gate_skip()   # harness-only access-gate skip: a web build tagged gm_harness, never the shipped one
	if GameManager.EP2_STORY_BYPASSES_CODE and GameManager.ep2_story_unlocked:
		return true
	if OS.has_feature("web"):
		var saved: Variant = JavaScriptBridge.eval(
			"(function(){try{return window.localStorage.getItem('smokerealm_ep2_unlock_v1');}catch(e){return null;}})();", true)
		if saved == ACCESS_SHA256:
			return true
	var cf := ConfigFile.new()
	return cf.load(UNLOCK_FILE) == OK and str(cf.get_value("ep2", "key", "")) == ACCESS_SHA256

## Keep the existing device record. On web, mirror the verified hash to localStorage, which writes
## synchronously even when the engine's user:// filesystem has not synced before a reload.
func _write_unlock() -> void:
	var cf := ConfigFile.new()
	cf.set_value("ep2", "key", ACCESS_SHA256)
	cf.save(UNLOCK_FILE)
	if OS.has_feature("web"):
		var window: JavaScriptObject = JavaScriptBridge.get_interface("window")
		window.__gmEp2Unlock = ACCESS_SHA256
		JavaScriptBridge.eval(
			"(function(){try{window.localStorage.setItem('smokerealm_ep2_unlock_v1',window.__gmEp2Unlock);}catch(e){}finally{delete window.__gmEp2Unlock;}})();", true)

const KEY_ROWS_ALPHA: Array[String] = ["qwertyuiop", "asdfghjkl", "zxcvbnm"]
const KEY_ROWS_SYMBOL: Array[String] = ["@#$%&*()_+", "-=!?.,:;/\\", "~^[]{}<>|'"]
var _kp_shift := false
var _kp_symbols := false
var _kp_rows: VBoxContainer = null
var _kp_key_size := Vector2(40, 44)
var _kp_font_size := 20
var _kp_show_text := true

static func gate_wants_keypad() -> bool:
	return TouchUi.is_touch()      # the one shared touch test (harness rule H6)

func _show_gate() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20
	add_child(layer)
	_gate = ColorRect.new()
	(_gate as ColorRect).color = Color(0.05, 0.03, 0.02, 0.96)
	_gate.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_gate)
	var touch := gate_wants_keypad()
	_gate_scroll = ScrollContainer.new()
	_gate_scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gate_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_gate.add_child(_gate_scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_gate_scroll.add_child(center)
	_gate_box = VBoxContainer.new()
	center.add_child(_gate_box)

	_gate_title = Label.new()
	_gate_title.text = "EPISODE 2 — GOLD MINE\nEnter the access code"
	_gate_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gate_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gate_title.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	_gate_box.add_child(_gate_title)

	var field := HBoxContainer.new()
	_gate_box.add_child(field)
	_gate_input = LineEdit.new()
	_gate_input.placeholder_text = "Access code"
	_gate_input.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gate_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gate_input.text_submitted.connect(_try_code)
	_gate_input.virtual_keyboard_enabled = not touch
	_gate_input.secret = not touch
	field.add_child(_gate_input)
	if touch:
		_gate_zoom = Button.new()
		_gate_zoom.focus_mode = Control.FOCUS_NONE
		_gate_zoom.pressed.connect(_toggle_gate_zoom)
		field.add_child(_gate_zoom)
	_gate_msg = Label.new()
	_gate_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_gate_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_gate_msg.add_theme_color_override("font_color", Color(1, 0.45, 0.35))
	_gate_box.add_child(_gate_msg)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	_gate_box.add_child(row)
	_gate_submit = Button.new()
	_gate_submit.text = "ENTER"
	_gate_submit.pressed.connect(func() -> void: _try_code(_gate_input.text))
	row.add_child(_gate_submit)
	_gate_back = Button.new()
	_gate_back.text = "BACK TO MENU"
	_gate_back.pressed.connect(_return_to_menu)
	row.add_child(_gate_back)

	if touch:
		_kp_rows = VBoxContainer.new()
		_kp_rows.add_theme_constant_override("separation", 4)
		_gate_box.add_child(_kp_rows)
	_gate_input.grab_focus()
	_gate_scroll.resized.connect(_layout_gate.bind(touch))
	_layout_gate(touch)
	print("[EP2] code prompt")

func _layout_gate(touch: bool) -> void:
	if _gate == null:
		return
	var dp: float = TouchMetrics.from_environment(get_viewport(), touch).dp if touch else 1.0
	var width: float = minf(get_viewport().get_visible_rect().size.x - 28.0 * dp,
		(540.0 if _gate_zoomed else 425.0) * dp if touch else 440.0)
	var body_font: int = roundi((22.0 if _gate_zoomed else 16.0) * dp)
	var button_height: float = 44.0 * dp if touch else 0.0
	_gate_box.custom_minimum_size.x = width
	_gate_box.add_theme_constant_override("separation", roundi(5.0 * dp) if touch else 14)
	_gate_title.add_theme_font_size_override("font_size", roundi((26.0 if _gate_zoomed else 19.0) * dp) if touch else 26)
	_gate_msg.add_theme_font_size_override("font_size", body_font)
	_gate_back.custom_minimum_size = Vector2(0, button_height)
	_gate_back.add_theme_font_size_override("font_size", body_font)
	if _gate_accepted:
		return
	_gate_input.add_theme_font_size_override("font_size", roundi((29.0 if _gate_zoomed else 20.0) * dp) if touch else 24)
	_gate_input.custom_minimum_size.y = button_height
	_gate_submit.custom_minimum_size = Vector2(0, button_height)
	_gate_submit.add_theme_font_size_override("font_size", body_font)
	if touch:
		_gate_zoom.text = "Zoom out" if _gate_zoomed else "Zoom in"
		_gate_zoom.custom_minimum_size.y = button_height
		_gate_zoom.add_theme_font_size_override("font_size", roundi(16.0 * dp))
		# The widest symbol row is ten keys plus Delete.
		_kp_key_size = Vector2((width - 40.0) / 11.5, (45.0 if _gate_zoomed else 34.0) * dp)
		_kp_font_size = body_font
		_build_keypad()

func _toggle_gate_zoom() -> void:
	_gate_zoomed = not _gate_zoomed
	_layout_gate(true)

func _return_to_menu() -> void:
	_clear_entry_recovery()
	SceneRouter.load_scene(MENU_SCENE, SceneRouter.Transition.DIAMOND)

func _show_gate_status(title: String) -> void:
	_gate_title.text = title
	_gate_msg.add_theme_color_override("font_color", Color(1, 0.93, 0.80))

func _close_gate() -> void:
	_gate.hide()
	_gate.get_parent().queue_free()
	_gate = null

## On touch, keep a visible handoff until the first playable frame can run.
func _advance_gate() -> void:
	if not _gate_accepted or not SceneRouter.is_revealed() or TransitionDirector.is_busy():
		return
	if Ep2HideoutWarm.wanted() and not Ep2HideoutWarm.done() \
			and GameManager.pending_episode2_resume.is_empty() and Ep2Playtest.preset == "":
		_gate_msg.text = "Loading Episode 2... %d%%" % mini(99, int(Ep2HideoutWarm.progress() * 100))
	else:
		_gate_accepted = false
		_close_gate()
		_begin()

## (Re)builds the keypad rows for the current page (letters / symbols) and Shift state.
func _build_keypad() -> void:
	for c in _kp_rows.get_children():
		_kp_rows.remove_child(c)
		c.queue_free()
	_kp_rows.add_child(_kp_row("1234567890"))
	var rows: Array[String] = KEY_ROWS_SYMBOL if _kp_symbols else KEY_ROWS_ALPHA
	for i in rows.size():
		var extra_l: Array = []
		var extra_r: Array = []
		if i == 2:
			if not _kp_symbols:
				extra_l.append(["SHIFT", _kp_toggle_shift])
			extra_r.append(["DEL", _kp_backspace])
		_kp_rows.add_child(_kp_row(rows[i], extra_l, extra_r))
	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.add_theme_constant_override("separation", 4)
	_kp_rows.add_child(bottom)
	var page := _kp_button("ABC" if _kp_symbols else "#+=", _kp_key_size.x * 1.6)
	page.pressed.connect(func() -> void:
		_kp_symbols = not _kp_symbols
		_build_keypad.call_deferred())
	bottom.add_child(page)
	var clear := _kp_button("CLEAR", _kp_key_size.x * 1.6)
	clear.pressed.connect(func() -> void: _gate_input.clear())
	bottom.add_child(clear)
	var eye := _kp_button("HIDE" if _kp_show_text else "SHOW", _kp_key_size.x * 1.6)
	eye.pressed.connect(func() -> void:
		_kp_show_text = not _kp_show_text
		_gate_input.secret = not _kp_show_text
		_build_keypad.call_deferred())
	bottom.add_child(eye)

func _kp_row(chars: String, left: Array = [], right: Array = []) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 4)
	for e in left:
		var b := _kp_button(str(e[0]), _kp_key_size.x * 1.5)
		b.pressed.connect(e[1])
		if str(e[0]) == "SHIFT" and _kp_shift:
			b.modulate = Color(1.0, 0.85, 0.3)
		r.add_child(b)
	for ch in chars:
		var shown: String = ch.to_upper() if (_kp_shift and not _kp_symbols) else ch
		var k := _kp_button(shown, _kp_key_size.x)
		k.pressed.connect(func() -> void: _kp_type(shown))
		r.add_child(k)
	for e in right:
		var b2 := _kp_button(str(e[0]), _kp_key_size.x * 1.5)
		b2.pressed.connect(e[1])
		r.add_child(b2)
	return r

func _kp_button(label: String, w: float) -> Button:
	var b := Button.new()
	b.text = label
	b.focus_mode = Control.FOCUS_NONE        # tapping a key must not steal focus from the field
	b.custom_minimum_size = Vector2(w, _kp_key_size.y)
	b.add_theme_font_size_override("font_size", _kp_font_size)
	return b

func _kp_toggle_shift() -> void:
	_kp_shift = not _kp_shift
	_build_keypad.call_deferred()

func _kp_type(ch: String) -> void:
	_gate_input.text += ch
	_gate_input.caret_column = _gate_input.text.length()
	_gate_msg.text = ""
	if _kp_shift:                              # one-shot Shift, like a phone keyboard
		_kp_shift = false
		_build_keypad.call_deferred()

func _kp_backspace() -> void:
	var t: String = _gate_input.text
	if t.length() > 0:
		_gate_input.text = t.substr(0, t.length() - 1)
		_gate_input.caret_column = _gate_input.text.length()

func _try_code(code: String) -> void:
	if _gate == null or _gate_accepted:
		return
	if not code_ok(code):
		_gate_msg.text = "Wrong code."
		_gate_input.clear()
		_gate_input.grab_focus()
		return
	_write_unlock()
	if _kp_rows != null:
		if OS.has_feature("web"):
			SceneRouter.remember_episode2_entry()
			_entry_recovery_armed = true
		_gate_accepted = true
		_gate_input.clear()
		_gate_input.get_parent().hide()
		_kp_rows.hide()
		_gate_submit.hide()
		_show_gate_status("Code accepted")
		_gate_msg.text = "Loading Episode 2..."
	else:
		_close_gate()
		_begin()

func _begin() -> void:
	if OS.has_feature("web"):
		var q: Variant = JavaScriptBridge.eval(
			"new URLSearchParams(window.location.search).get('ep2probe') || ''", true)
		_probe = str(q) == "1"
		var lq: Variant = JavaScriptBridge.eval(
			"new URLSearchParams(window.location.search).get('ep2leg') || '0'", true)
		_leg_offset = clampi(int(str(lq)), 0, TRACK_PLAN.size() - 1)
		var bq: Variant = JavaScriptBridge.eval(
			"new URLSearchParams(window.location.search).get('ep2bot') || ''", true)
		_bot = str(bq) == "1"
		# TEST-ONLY render bisection: ?ep2off=boulders,shadows,... switches named
		# view features off (see RunnerView.debug_off). Empty in normal play.
		var oq: Variant = JavaScriptBridge.eval(
			"new URLSearchParams(window.location.search).get('ep2off') || ''", true)
		for f in str(oq).split(",", false):
			RunnerView.debug_off[f.strip_edges()] = true

	_enter_playing()
	_root = SESSION_ROOT.instantiate()
	add_child(_root)
	_root.mode_changed.connect(_on_mode_changed)
	_root.chamber_committed.connect(_on_chamber_committed)
	_root.session_complete.connect(_on_session_complete)
	_root.session_failed.connect(_on_session_failed)
	_run_controls = RunControls.new()
	_run_controls.save_action = _save_checkpoint
	_run_controls.available = func() -> bool: return _can_pause() or _pause_open
	_run_controls.checkpoint_name = func() -> String: return str(_root.section_checkpoint.get("label", "Episode 2 section start"))
	add_child(_run_controls)
	var chart := preload("res://src/episode2/ui/region_map.gd").new()
	chart.name = "RegionMap"
	chart.allowed = _can_pause
	chart.context = func() -> Vector2:
		var room: Node = _root.get_active()
		if room is LakeTrailChamber:
			if room._in_departure_area:
				return Vector2(.23,.42).lerp(Vector2(.23,.76),clampf(room._player_pos.z/265.0,0,1))
			var stops: Array[Vector2] = [Vector2(370,420),Vector2(590,345),Vector2(810,290),Vector2(1030,355),Vector2(1190,382)]
			var progress: float = clampf(room._route_s / maxf(1.0,room._route_total),0,.9999)*4.0
			var index: int = int(progress)
			return stops[index].lerp(stops[index+1],progress-index)/Vector2(1600,1000)
		if room is RiverCoverChamber:
			# down the high ridge from the lake's south shore, the river on his left, to the Day-88 dock
			var ridge: Array[Vector2] = [Vector2(1130,488),Vector2(1130,540),Vector2(1175,600),Vector2(1155,665),Vector2(1225,735),Vector2(1240,825)]
			var along: float = clampf(room.ridge_progress(),0,.9999)*(ridge.size()-1)
			var at: int = int(along)
			return ridge[at].lerp(ridge[at+1],along-at)/Vector2(1600,1000)
		if room is GoldTownChamber:
			var pos: Vector3 = room.get_player_position()
			if pos.z < 1300: return Vector2(.23,.42)
			return Vector2(clampf(.23+pos.x/220,.1,.39),clampf(.68+(pos.z-1420)/400,.51,.8))
		return Vector2(.74,.38)
	add_child(chart)
	var record: Dictionary = GameManager.take_episode2_resume()
	var playtest: String = Ep2Playtest.take()
	if playtest != "":
		_saved_offset = 0
		_root.configure(TRACK_PLAN, true)
		# Dude and his stable hand stream in ep2_extras.pck, and the yard only casts them if it is mounted when the town is built
		# (normal play reaches the town long after it is). Ep2Extras gives up by itself after 5 minutes.
		if Ep2Extras.state() == "loading": print("[PLAYTEST] waiting for the streamed extras (Dude, Logan, the auction hall)")
		while Ep2Extras.state() == "loading":
			await get_tree().create_timer(0.5).timeout
			if not is_inside_tree():
				return                          # he left for the menu while the pack was still streaming
		Ep2HideoutWarm.release()            # no hideout on this path
		if _root.begin_playtest_build(playtest): _wait_for_room(_root.start_playtest.bind(playtest))
		else: _root.start_playtest(playtest)
	elif not record.is_empty():
		_resume_session(record)
	else:
		_start_session()


func _resume_session(record: Dictionary) -> void:
	_saved_offset = clampi(SaveSafe.to_int(record.get("offset"), 0), 0, TRACK_PLAN.size()-1)
	_root.configure(TRACK_PLAN.slice(_saved_offset), true)
	var section := SaveSafe.to_dict(record.get("section", {}))
	var opening: bool = section.get("mode") == Ep2SessionRoot.Mode.RUNNER or section.get("room") == "smelting_facility"
	if Ep2HideoutWarm.wanted() and _saved_offset == 0 and section.get("segment") == 0 and opening:
		_hold_opening(record)
		return
	Ep2HideoutWarm.release()
	var enter := func() -> void:
		if not _root.restore_section(record): _start_session()
	if _root.begin_section_build(record): _wait_for_room(enter)
	else: enter.call()


const SECTION_BUILD_MS := 40.0
var _enter_room := Callable()             # enters the room being built behind the bar, once it is ready

func _wait_for_room(enter: Callable) -> void:
	_enter_room = enter
	_banner.text = _bar(0.0)

func _tick_room_wait() -> void:
	if not _enter_room.is_valid():
		return
	var done: float = _root.advance_section_build(SECTION_BUILD_MS)
	_banner.text = _bar(done)
	if done < 1.0:
		return
	var enter := _enter_room
	_enter_room = Callable()
	_banner.text = ""
	enter.call()


func _save_checkpoint() -> bool:
	if _root == null or _root.section_checkpoint.is_empty(): return false
	var record: Dictionary = _root.section_checkpoint.duplicate(true)
	record["offset"] = _saved_offset
	return GameManager.save_manual_checkpoint(record)

func _can_pause() -> bool:
	if _ended or _gate != null or _root == null: return false
	return _root.touch_profile() in [PROFILE_RUNNER, PROFILE_FOOT] and StateMachine.is_playing() and not get_tree().paused

## A scripted chamber beat has no touch profile, so `_can_pause()` is false and the foot
## layout's PAUSE button is gone. This is the narrower permission for the overlay's one
## mini PAUSE pad: only the `pause` action uses it, so Esc still leaves a scripted beat.
func _can_pause_scripted() -> bool:
	if _ended or _gate != null or _root == null: return false
	return _root.is_scripted_beat() and StateMachine.is_playing() and not get_tree().paused

func _enter_playing() -> void:
	if not StateMachine.is_state(StateMachine.State.TRANSITIONING):
		return
	if TransitionDirector.state != TransitionDirector.S.IDLE:
		return
	StateMachine.change_state(StateMachine.State.PLAYING)

## (Re)start a run from segment 0. Used by _ready() and by the retry path.
## Signals are connected ONCE in _ready(); reconnecting here would multiply
## every commit callback per retry.
func _start_session() -> void:
	_saved_offset = _leg_offset
	_set_ended(false)
	_banner.text = ""
	if _leg_offset == 0:
		var gm: Node = get_node_or_null("/root/GameManager")
		if gm != null:
			gm.personal_armory = {}
	_root.configure(_plan().slice(_leg_offset), true)   # commit_to_economy: real GOLD in play
	if _leg_offset == 0 and Ep2HideoutWarm.wanted():
		_hold_opening({})
	else:
		_root.start()


var _opening_resume: Dictionary = {}
var _lift_began_ms: int = 0


func _hold_opening(record: Dictionary) -> void:
	_opening_resume = record
	_warm_hold = true
	_warm_hold_ms = Time.get_ticks_msec()
	_lift_began_ms = 0
	_banner.text = _bar(0.0)


func _plan() -> Array:
	var warp: bool = false
	var lake_probe: bool = false
	if OS.has_feature("web"):
		var q = JavaScriptBridge.eval(
			"new URLSearchParams(window.location.search).get('ep2chamber') || ''", true)
		warp = str(q) == "1"
		lake_probe = str(q) == "lake"
		warp = warp or lake_probe
	if not warp:
		return TRACK_PLAN
	var short_plan: Array = TRACK_PLAN.duplicate(true)
	short_plan[0]["chamber_z"] = 8.0
	short_plan[0]["obstacles"] = []
	short_plan[0]["zip_segments"] = []
	# Same existing test-warp convention, only reached after the access gate.
	# No weapons/currency/access are granted here. ep2leg retains its own contract.
	if lake_probe:
		for segment in short_plan:
			segment["chamber"] = "logans_lake"
			segment["chamber_z"] = 8.0
			segment["obstacles"] = []
			segment["zip_segments"] = []
			segment["archers"] = []
	return short_plan

func _restart() -> void:
	_start_session()

func _physics_process(_delta: float) -> void:
	# Runs before the runner's own _physics_process (parents tick first).
	if _bot and _root and _root.get_mode() == Ep2SessionRoot.Mode.RUNNER:
		var a: Node = _root.get_active()
		if a and a.has_method("get_carts_alive") and a.is_running():
			RunnerAutopilot.tick(a)

## The hideout's models and textures are read here, before the cart starts, so the cart-exit film does not have to share its one
## thread with that reading (Ep2HideoutWarm). While the access-code screen is up: one resource a frame, the keypad stays live. Once
## the code is in and a fresh run is waiting on it: a fuller frame's worth, with a bar, and the cart starts the frame it is done.
const WARM_GATE_MS := 4.0
const WARM_WAIT_MS := 24.0
const OPENING_LIMIT_MS := 5000
## After this long, an opening lift that would miss the limit at its pace so far is left for the lesson to build.
const LIFT_TRIAL_MS := 1000
var _warm_hold: bool = false           # a fresh run is configured and waits for the warm-up before the cart starts
var _warm_hold_ms: int = 0             # when that wait began (one console line says how long it was)

## The streamed extras may be written and mounted now: a static screen is up or he is on foot. Never while the cart runs or a film
## plays (Ep2Extras.mount_gate); the hideout mounts a pack that arrived under its film in the black after it.
func _extras_mount_ok() -> bool:
	if _gate != null or _warm_hold or _root == null:
		return true
	if _root.get_mode() == Ep2SessionRoot.Mode.RUNNER:
		return false
	var room: Node = _root.get_active()
	return not (room != null and room.has_method("get_beat_name") and str(room.call("get_beat_name")) == "CINEMATIC")


var _extras_seen: String = ""

## Compile the visible mine materials in small groups before the cart moves.
func opening_view() -> Node:
	if _root == null or _root.get_mode() != Ep2SessionRoot.Mode.RUNNER:
		return null
	return _root.get_active().get_node_or_null("View")


## Advance the lift while the scene tree is paused.
func prepare_under_cover() -> float:
	if _warm_hold:
		_tick_hideout_warm()
	if not _warm_hold:
		return 1.0
	if not Ep2HideoutWarm.done():
		return 0.5 * Ep2HideoutWarm.progress()
	# The next warm tick starts the runner after the lift finishes.
	return minf(0.99, 0.5 + 0.5 * _root.advance_opening_lift())


## An unfinished lift is thrown away at the limit, so waiting for one that cannot make it only holds the picture still.
func _lift_in_time() -> bool:
	var now: int = Time.get_ticks_msec()
	if _lift_began_ms == 0:
		_lift_began_ms = now
	return lift_fits(_lift_began_ms - _warm_hold_ms, now - _lift_began_ms, _root.opening_lift_progress())


static func lift_fits(before_ms: int, spent_ms: int, progress: float) -> bool:
	return spent_ms < LIFT_TRIAL_MS or before_ms + spent_ms / maxf(progress, 0.01) <= OPENING_LIMIT_MS


func _tick_hideout_warm() -> void:
	var extras: String = Ep2Extras.state()
	if extras != _extras_seen:
		_extras_seen = extras
		if extras == "ready":
			Ep2HideoutWarm.extras_arrived()
	# The lift is optional here. The facility requests it again during training.
	var expired := _warm_hold and Time.get_ticks_msec() - _warm_hold_ms >= OPENING_LIMIT_MS
	if expired or not Ep2HideoutWarm.wanted() or Ep2HideoutWarm.done():
		if _warm_hold:
			# A story cut already has the cart assets. The lift belongs to
			# the training session and must never hold the last video frame.
			if not TransitionDirector.handoff_holding() and not expired and not _root.opening_lift_ready() and _lift_in_time():
				_banner.text = _bar(0.95)
				return
			_warm_hold = false
			_banner.text = ""
			print("[EP2] hideout warm: %d resources held, the cart waited %d ms" % [Ep2HideoutWarm.held_count(), Time.get_ticks_msec() - _warm_hold_ms])
			var record := _opening_resume
			_opening_resume = {}
			if record.is_empty():
				_root.start()
			elif not _root.restore_section(record):
				_start_session()
		return
	if _warm_hold:
		Ep2HideoutWarm.step(WARM_WAIT_MS)
		_banner.text = _bar(0.95 * Ep2HideoutWarm.progress())      # a bar, no words (touch rule)
	elif _gate != null and GameManager.pending_episode2_resume.is_empty() and Ep2Playtest.preset == "":
		Ep2HideoutWarm.step(WARM_WAIT_MS if _gate_accepted else WARM_GATE_MS)


func _process(delta: float) -> void:
	_tick_hideout_warm()
	_tick_room_wait()
	_advance_gate()
	if _entry_recovery_armed and _root != null and is_instance_valid(_root.get_active()):
		# Leave the marker through the first rendered frames, when a mobile browser can recreate its canvas.
		_entry_recovery_armed = false
		get_tree().create_timer(2.0).timeout.connect(_clear_entry_recovery)
	_keys_t = maxf(0.0, _keys_t - delta)
	_refresh_hud()
	if GameManager.has_region_map: _hud.position.x = 158.0
	_update_title_card()
	if _probe and _root:
		var chamber: Node = _root.get_active()
		if chamber and chamber.has_method("get_beat_name") and chamber.has_method("is_fps"):
			_probe_chamber_t += delta
			if _probe_chamber_t >= 1.0:
				_probe_chamber_t = 0.0
				print("[EP2] chamber beat=%s fps=%s control=%s pos=%s yaw=%.3f extras=%s" % [chamber.get_beat_name(), chamber.is_fps(), chamber.has_player_control(), chamber.get_player_position(), chamber.get_look_yaw(), Ep2Extras.state()])
	if _probe and _root and _root.get_mode() == Ep2SessionRoot.Mode.RUNNER:
		var a: Node = _root.get_active()
		if a and a.has_method("get_distance"):
			var d: int = int(a.get_distance())
			if d != _probe_last:
				_probe_last = d
				var extra: String = ""
				if a.has_method("get_carts_alive"):
					extra = " lane=%d carts=%s gold=%d v=%d" % [a.get_lane(), str(a.get_carts_alive()), a.get_gold(), int(a.get_speed())]
				print("[EP2] d=%d hp=%d%s" % [d, a.get_health(), extra])
	_sync_mini_pause()

func _unhandled_input(event: InputEvent) -> void:
	if _gate != null:
		if event.is_action_pressed("ui_cancel"):
			_return_to_menu()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_K:
		_keys_t = KEYS_SHOW_SECONDS          # shows the control list; changes no binding
	if (event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel")) and not event.is_echo():
		if _ended: _go_home()
		elif _pause_open: _close_pause()
		elif _can_pause() or (event.is_action_pressed("pause") and _can_pause_scripted()): _open_pause()
		elif event.is_action_pressed("ui_cancel"): _go_home() # retain the existing exit during films/scripted contexts
		get_viewport().set_input_as_handled()
		return
	if _ended and (event.is_action_pressed("jump") or event.is_action_pressed("ui_accept")
			or (event is InputEventKey and event.pressed and event.keycode == KEY_R)):
		_restart()

# --- HUD ----------------------------------------------------------------------

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	_hud = Label.new()
	# Leave the offline banner clear; RunnerView's BTC/speed row sits below
	# this two-line progress/health block instead of drawing over its title.
	_hud.position = Vector2(24, 44)
	_hud.add_theme_font_size_override("font_size", 20)
	_hud.add_theme_color_override("font_color", Color(1, 0.93, 0.7))
	_hud.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_hud.add_theme_constant_override("outline_size", 6)
	layer.add_child(_hud)

	_hint = Label.new()
	_hint.position = Vector2(24, 150)
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Color(0.75, 0.85, 0.95))
	_hint.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_hint.add_theme_constant_override("outline_size", 5)
	layer.add_child(_hint)

	_title = Label.new()
	_title.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_title.add_theme_font_size_override("font_size", 54)
	_title.add_theme_color_override("font_color", Color(1.0, 0.86, 0.5))
	_title.add_theme_color_override("font_outline_color", Color(0.12, 0.04, 0.0))
	_title.add_theme_constant_override("outline_size", 12)
	_title.modulate.a = 0.0
	_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_title)

	_banner = Label.new()
	_banner.position = Vector2(24, 250)
	_banner.add_theme_font_size_override("font_size", 26)
	_banner.add_theme_color_override("font_color", Color(1, 0.85, 0.3))
	_banner.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	_banner.add_theme_constant_override("outline_size", 7)
	_banner.text = ""
	layer.add_child(_banner)

func _refresh_hud() -> void:
	if _root == null or _hud == null:
		return
	var a: Node = _root.get_active()
	var lines := ""
	match _root.get_mode():
		Ep2SessionRoot.Mode.RUNNER:
			if a:
				var leg: Dictionary = TRACK_PLAN[clampi(_root.get_segment() + _leg_offset, 0, TRACK_PLAN.size() - 1)]
				lines += "%s   %.0f / %.0f m\n" % [str(leg.get("name", "Minecart Run")).to_upper(),
					a.get_distance(), a.get_chamber_z()]
				lines += "health %d/%d%s%s" % [
					a.get_health(), RunnerGraybox.START_HEALTH,
					("   bears %d" % a.archers_alive()) if a.can_shoot() else "",
					"   ON THE ZIPLINE" if a.is_ziplining() else ("   DUCKING" if a.is_ducking() else ""),
				]
			_hint.text = ("MOUSE aim   LMB fire   R reload   X / RMB axe\n"
				+ "A / D hop carts   SPACE jump / grab zipline   S duck   "
				+ "P  pause")
		Ep2SessionRoot.Mode.CHAMBER:
			if a and a.has_method("get_film") and a.get_beat_name() == "CINEMATIC":
				# The cliff-jump film owns the screen (it draws its own skip hint).
				_hud.text = ""
				_hint.text = ""
				return
			if a and a.has_method("get_beat_name"):
				lines += (str(a.get_title_card()) if a.has_method("get_title_card") else "THE SMELTING FACILITY") + "\n"
				lines += "Inferno Bull   ·   %s\n" % a.get_beat_name().capitalize()
				if a.has_winchester():
					lines += "WINCHESTER 1886 acquired"
					if a.get_molds_left() > 0:
						lines += "   ·   %d molds left" % a.get_molds_left()
				else:
					lines += "walk to the Bull (arrows / WASD, mouse to look)" if TouchUi.keys_shown() else "walk to the Bull"
				var mode: int = a.get_episode_mode() if a.has_method("get_episode_mode") else Episode2Mode.Mode.HIDEOUT
				if Episode2Mode.is_first_person(mode):
					lines += "\nFIRST-PERSON SHOOTER   ·   Inferno Bull rides with you   ·   BTC paid: %d" % a.get_btc_paid()
				_hint.text = ("ARROWS / WASD  move      SPACE  jump      MOUSE  look (click to lock)      SHIFT  run\n"
					+ "E  talk / take      LMB  fire      RMB (hold)  aim down the sights      R  reload      P  pause")
			elif a:
				lines += "MINER SHAFT\n"
				lines += "health %d   ammo %d   bears %d\n" % [a.get_health(), a.get_ammo(), a.get_live_bear_count()]
				if a.is_rig_started():
					lines += "vest %s %d%%%s" % [_bar(a.get_vest()), int(a.get_vest() * 100.0),
						"   IN COVER" if a.is_in_cover() else ""]
				else:
					lines += "rig idle — press E to start a Miner" if TouchUi.keys_shown() else "rig idle"
				_hint.text = "E  start Miner (hold SHIFT to pay ETH+Diamonds)\nJ / ENTER  shoot     S  cover (hold)\nSHIFT+X / dash  EARLY CLAIM (take partial GOLD now)\nP  pause"
		Ep2SessionRoot.Mode.TRANSITION:
			lines += "loading..."
		_:
			if not _ended:
				lines = "Loading Episode 2" + ".".repeat(1 + int(Time.get_ticks_msec() / 350) % 3)
	_hud.text = lines
	# Facility: no beat/inventory text at all (the room tells the story). Elsewhere the run stats stay.
	if _root.get_mode() == Ep2SessionRoot.Mode.CHAMBER and a and a.has_method("get_beat_name"):
		_hud.text = ""
	if _keys_t <= 0.0 or not TouchUi.keys_shown():
		_hint.text = ""          # (the control strips name keys: a phone never shows them)

func _bar(f: float) -> String:
	var filled := int(clampf(f, 0.0, 1.0) * 20.0)
	return "[" + "=".repeat(filled) + " ".repeat(20 - filled) + "]"


func _on_mode_changed(mode: int) -> void:
	_banner.text = ""
	# Console marker so browser playtest harnesses can time inputs to the run
	# instead of guessing boot time (scripts / live-build-proof).
	if mode == Ep2SessionRoot.Mode.RUNNER:
		print("[EP2] leg start %d" % (_root.get_segment() + _leg_offset))

func _on_chamber_committed(_index: int, result: Dictionary) -> void:
	_lake_complete = bool(result.get("lake_complete", false))
	_chase_begun = bool(result.get("chase_begun", false))
	if bool(result.get("story", false)) and int(result.get("gold_awarded", 0)) == 0 and int(result.get("gold_forfeited", 0)) == 0:
		_banner.text = ""      # a story chamber moves nothing: no "CLAIMED 0 GOLD" banner over the next scene
		return
	_banner.text = "CLAIMED  %d GOLD   (forfeited %d to the auction pool)" % [
		int(result.get("gold_awarded", 0)), int(result.get("gold_forfeited", 0)),
	]

func _on_session_complete() -> void:
	_set_ended(true)
	if not TouchUi.keys_shown():
		_banner.text = ""          # wordless: the retry / home buttons (profile ep2_end) are the whole screen
		_show_scrim()
		return
	if _lake_complete:
		_banner.text = "LOGAN'S LAKE COMPLETE\nThe depth is staged. The day-88 river run lies ahead.\nSPACE / R  play again        ESC  menu"
		return
	if _chase_begun:
		_show_scrim()
		_banner.text = "TO BE CONTINUED...\nLil Blunt rides after Jack Hammer.\nSPACE / R  play it again        ESC  menu"
		return
	_banner.text = "TO BE CONTINUED...\nInferno rides, Lil Blunt shoots: the bear hunt is next.\nSPACE / R  play it again        ESC  menu"

func _on_session_failed() -> void:
	_set_ended(true)
	if not TouchUi.keys_shown():
		_banner.text = ""          # wordless: the retry / home buttons (profile ep2_end) are the whole screen
		_show_scrim()
		return
	_banner.text = "RUN FAILED\nSPACE / R  try again        ESC  menu"


## "THE SMELTING FACILITY": plays once when the room appears after the cliff film, fades off like a film title.
func _update_title_card() -> void:
	if _root == null or _title == null or _root.get_mode() != Ep2SessionRoot.Mode.CHAMBER:
		return
	var a: Node = _root.get_active()
	if a == null or not a.has_method("get_beat_name") or a.get_beat_name() == "CINEMATIC":
		return
	if _title_done_for == a.get_instance_id():
		return
	_title_done_for = a.get_instance_id()
	if "handoff_seamless" in a and bool(a.get("handoff_seamless")):
		return          # a seamless hand-over (lift, woods) carries on in the same motion: no title card, no "checkpoint" feel
	_title.text = str(a.get_title_card()) if a.has_method("get_title_card") else "THE SMELTING FACILITY"
	var tw := create_tween()
	tw.tween_property(_title, "modulate:a", 1.0, 0.6)
	tw.tween_interval(1.8)
	tw.tween_property(_title, "modulate:a", 0.0, 1.2)

# --- Touch: run-over buttons, the wordless pause card ------------------------------------------------

## The profile the manager reads while this node is in the group (only while the run is over): retry + home.
func touch_profile() -> StringName:
	return PROFILE_END if _ended else PROFILE_NONE

## Enter / leave the run-over state. The retry button presses `jump` and the home button `ui_cancel`: both already mean
## "play again" and "back to the menu" in _unhandled_input, so the buttons need no handler of their own.
func _set_ended(on: bool) -> void:
	_ended = on
	if on:
		if not is_in_group(TOUCH_GROUP):
			add_to_group(TOUCH_GROUP)
	else:
		if is_in_group(TOUCH_GROUP):
			remove_from_group(TOUCH_GROUP)
		_clear_scrim()
	touch_profile_changed.emit()

## True while the run is over (tests).
func is_ended() -> bool:
	return _ended

func _show_scrim() -> void:
	_clear_scrim()
	_scrim_layer = CanvasLayer.new()
	_scrim_layer.layer = 8          # under the HUD (10) and the touch layer (18 / 60)
	add_child(_scrim_layer)
	var img: Image = null
	if DisplayServer.get_name() != "headless":
		var tex: Texture2D = get_viewport().get_texture()
		if tex != null:
			img = tex.get_image()
	if img != null and not img.is_empty():
		var frame := TextureRect.new()
		frame.name = "LastFrame"
		frame.texture = ImageTexture.create_from_image(img)
		frame.set_anchors_preset(Control.PRESET_FULL_RECT)
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.modulate = Color(0.34, 0.31, 0.3)
		_scrim_layer.add_child(frame)
	else:
		var plate := ColorRect.new()
		plate.name = "LastFrame"
		plate.color = Color(0.1, 0.065, 0.045)
		plate.set_anchors_preset(Control.PRESET_FULL_RECT)
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_scrim_layer.add_child(plate)

func _clear_scrim() -> void:
	if _scrim_layer != null and is_instance_valid(_scrim_layer):
		_scrim_layer.queue_free()
	_scrim_layer = null

func has_scrim() -> bool:
	return _scrim_layer != null and is_instance_valid(_scrim_layer)

func _ensure_overlay() -> Ep2TouchOverlay:
	if _overlay == null:
		_overlay = Ep2TouchOverlay.new()
		add_child(_overlay)
		_overlay.resume_pressed.connect(_close_pause)
		_overlay.home_pressed.connect(_go_home)
	return _overlay

func get_overlay() -> Ep2TouchOverlay:
	return _overlay

func is_pause_open() -> bool:
	return _pause_open

func _open_pause() -> void:
	if _pause_open or not (_can_pause() or _can_pause_scripted()): return
	if not StateMachine.change_state(StateMachine.State.PAUSED):
		return
	_pause_open = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_ensure_overlay().show_pause()

## PLAY: the card goes, the sim runs again. Only resumes a pause THIS card took.
func _close_pause() -> void:
	if not _pause_open:
		return
	_pause_open = false
	if _overlay != null:
		_overlay.close()
	if StateMachine.is_paused():
		StateMachine.change_state(StateMachine.State.PLAYING)
	if _root != null: _root._sync_mouse_mode()

## The card's HOME leaves the episode; nonpausable contexts retain their existing Escape exit.
func _go_home() -> void:
	_close_pause()
	get_tree().paused = false
	_return_to_menu()

func _clear_entry_recovery() -> void:
	if OS.has_feature("web"):
		SceneRouter.clear_episode2_entry()
	_entry_recovery_armed = false

func _sync_mini_pause() -> void:
	if _root == null or not is_instance_valid(_root):
		if _overlay != null: _overlay.hide_mini_pause()
		return
	var want: bool = _root.is_scripted_beat() and not _ended and _gate == null \
		and not _pause_open and not get_tree().paused \
		and TouchUi.is_touch() and not TouchUi.is_keyboard_mode()
	if want:
		_ensure_overlay().show_mini_pause()
	elif _overlay != null:
		_overlay.hide_mini_pause()

func _exit_tree() -> void:
	Ep2Extras.mount_gate = Callable()
	Ep2HideoutWarm.release()      # leaving Episode 2: nothing is held for a hideout that will not be built
	# the card pauses the StateMachine: never leave it paused behind a scene that is going away
	if _pause_open:
		_pause_open = false
		if StateMachine.is_paused():
			StateMachine.change_state(StateMachine.State.PLAYING)

## Opt-in asset proof works behind the normal access prompt without unlocking play.
func _probe_lake_assets() -> void:
	for attempt in 610:
		await get_tree().create_timer(0.5).timeout
		if Ep2Extras.state() == "ready":
			if not LogansLakeChamber.probe_assets(): print("[EP2] Logan lake assets failed")
			return
		if Ep2Extras.state() == "failed":
			print("[EP2] Logan lake assets failed (extras unavailable)")
			return
	print("[EP2] Logan lake assets failed (timeout)")
