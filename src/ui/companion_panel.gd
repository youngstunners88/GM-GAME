extends CanvasLayer

const OFFLINE_LINES := {
	"boss_death": "Oof. That boss caught us slippin'. We got next — no sweat.",
	"low_lives": "Last life, huh. Slow is smooth — I'm right here with you.",
	"blaze_rush": "Blaze Rush is live... floaty and fast. Don't overthink it.",
	"powered_up": "We're buffed up right now. Go make a mess.",
	"boss_active": "Big fella's up. Watch the wind-up, then punish it.",
	"early": "Just gettin' started. Take the scenic route if you want, no rush.",
	"default": "Signal's hazy so I'm keepin' it short — but I'm here. Keep goin'.",
}

const OFFLINE_VARIANTS := {
	"low_lives": [
		"One left. Breathe with me — we still got this.",
		"Final life. Easy does it. I'm riding shotgun.",
		"Down to the wire. Stay loose. Right beside you.",
	],
	"boss_death": [
		"Auditor clipped us. Shake it off — rematch time.",
		"He got the jump. Next round's ours, real talk.",
		"Tough hit. Dust off. We learn, we go again.",
	],
}

## Round-robin index per state key, so consecutive hits of the same state
## cycle instead of repeating. Deliberately not random: random repeats itself
## visibly often at these small pool sizes.
var _variant_turn: Dictionary = {}

var _cache: Dictionary = {}

@onready var _panel: Control = $Panel
@onready var _question_edit: LineEdit = $Panel/VBox/Input
@onready var _answer: Label = $Panel/VBox/Answer
@onready var _ask_btn: Button = $Panel/VBox/Row/AskBtn
@onready var _close_btn: Button = $Panel/VBox/Row/CloseBtn

func _ready() -> void:
	preload("res://src/ui/panel_close.gd").install(self, close)
	layer = 20
	visible = false
	_ask_btn.pressed.connect(_on_ask)
	_close_btn.pressed.connect(close)
	_question_edit.text_submitted.connect(func(_t: String) -> void: _on_ask())

func open() -> void:
	visible = true
	get_tree().paused = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	_answer.text = "Yo. What's good?"
	_question_edit.text = ""
	_question_edit.grab_focus()
	Web3Bridge.track("companion_opened")

func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		close()

func close() -> void:
	visible = false
	get_tree().paused = StateMachine.is_paused()
	queue_free()

func _build_state() -> Dictionary:
	var level_names := {
		1: "The Smoke Realm", 2: "Crystal Caverns", 3: "GoldMine Rush",
	}
	var boss_id: String = ""
	if BossVoiceSystem and "_active_boss_id" in BossVoiceSystem:
		boss_id = str(BossVoiceSystem._active_boss_id)
	var powers: Array = []
	if GameManager.current_power_up != "":
		powers.append(GameManager.current_power_up)
	# "In Blaze Rush" is inferred from the running scene rather than a global
	# flag, because Blaze Rush is a separate scene with its own lifecycle.
	var in_rush := false
	var scn := get_tree().current_scene
	if scn != null:
		in_rush = String(scn.scene_file_path).contains("blaze_rush")
	return {
		"level": GameManager.current_level,
		"level_name": level_names.get(GameManager.current_level, "the Realm"),
		"lives": GameManager.lives,
		"health": GameManager.player_health,
		"score": GameManager.total_score,
		"in_blaze_rush": in_rush,
		"boss_active": boss_id,
		"power_ups": powers,
		"last_death": GameManager.last_damage_source,
		"first_run": GameManager.total_score == 0 and GameManager.current_level == 1,
	}

func _line_for(key: String) -> String:
	if OFFLINE_VARIANTS.has(key):
		var pool: Array = OFFLINE_VARIANTS[key]
		var turn: int = int(_variant_turn.get(key, 0))
		_variant_turn[key] = turn + 1
		# Turn 0 uses the original OFFLINE_LINES entry so the established
		# first-impression wording is still what a player hears first.
		if turn == 0:
			return OFFLINE_LINES[key]
		return str(pool[(turn - 1) % pool.size()])
	return OFFLINE_LINES[key]

func _offline_line(state: Dictionary) -> String:
	if str(state.get("last_death", "")) != "" and int(state.get("lives", 3)) < 3:
		return _line_for("boss_death")
	if int(state.get("lives", 3)) <= 1:
		return _line_for("low_lives")
	if bool(state.get("in_blaze_rush", false)):
		return _line_for("blaze_rush")
	if str(state.get("boss_active", "")) != "":
		return _line_for("boss_active")
	if not (state.get("power_ups", []) as Array).is_empty():
		return _line_for("powered_up")
	if bool(state.get("first_run", false)):
		return _line_for("early")
	return _line_for("default")

func _on_ask() -> void:
	var q := _question_edit.text.strip_edges()
	if q == "":
		return
	if _cache.has(q):
		_answer.text = _cache[q]
		return
	var state := _build_state()
	if not Web3Bridge.has_backend():
		_answer.text = _offline_line(state)
		return
	if GameManager.offline_mode:
		_answer.text = _offline_line(state)
		return
	_answer.text = "*thinking...*"
	Web3Bridge.ask_companion(q, state, func(res: Dictionary) -> void:
		var a: String = res.get("answer", "")
		if a == "":
			a = _offline_line(state)
		_cache[q] = a
		_answer.text = a)
