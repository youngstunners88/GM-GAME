class_name TouchActions
extends RefCounted

## What the FINGERS hold right now (action -> strength), whether or not it is being
## injected. Static: touch state is global.
static var _wanted: Dictionary = {}
## What is actually pressed on `Input` (action -> strength).
static var _held: Dictionary = {}
## While suspended (the hero is dead or the game is paused) fingers keep being
## tracked but nothing is injected; see set_suspended().
static var _suspended: bool = false
## Look-drag accumulator (canvas units x gain): filled by VirtualLookPad, drained by
## the first-person room once a frame via take_look(). Not an InputMap action because
## a look delta is a vector, not a press. Cleared by release_all() and set_suspended().
static var _look: Vector2 = Vector2.ZERO
## Actions with a pulse() release still pending (action -> true).
static var _pulsing: Dictionary = {}

## Actions whose HELD state is restored when a suspension ends: direction and run.
## Edge-triggered ones (jump, attack, dash, interact) are NOT, so a button held down
## through a death does not fire the moment the hero respawns (a held key would not).
const RESUME_ACTIONS: Array[StringName] = [&"move_left", &"move_right", &"move_up", &"move_down", &"sprint"]

## Hold `action` at `strength` (0..1). Cheap to call every frame.
static func press(action: StringName, strength: float = 1.0) -> void:
	if not InputMap.has_action(action):
		return
	strength = clampf(strength, 0.0, 1.0)
	_wanted[action] = strength
	if not _suspended:
		_commit_press(action, strength)

## Release `action` if touch is holding it. No-op otherwise, so it can never
## cancel a held keyboard key it did not press.
static func release(action: StringName) -> void:
	_wanted.erase(action)
	_commit_release(action)

static func ensure_action(action: StringName) -> void:
	if action == &"" or InputMap.has_action(action):
		return
	InputMap.add_action(action)

static func pulse(action: StringName, strength: float = 1.0) -> void:
	if _suspended or not InputMap.has_action(action):
		return
	if _held.has(action):
		_commit_release(action)
	press(action, strength)
	if _pulsing.has(action):
		return
	var loop: MainLoop = Engine.get_main_loop()
	if not (loop is SceneTree):
		release(action)
		return
	_pulsing[action] = true
	(loop as SceneTree).physics_frame.connect(_pulse_after_physics.bind(action), CONNECT_ONE_SHOT)

static func _pulse_after_physics(action: StringName) -> void:
	if not _pulsing.has(action):
		return
	var loop: MainLoop = Engine.get_main_loop()
	if loop is SceneTree:
		(loop as SceneTree).process_frame.connect(_pulse_end.bind(action), CONNECT_ONE_SHOT)
	else:
		_pulse_end(action)

static func _pulse_end(action: StringName) -> void:
	if _pulsing.erase(action):
		release(action)

static func tap(action: StringName, strength: float = 1.0) -> void:
	if not InputMap.has_action(action):
		return
	if _held.has(action):
		_commit_release(action)
	press(action, strength)

## Add a look delta (canvas units x the pad's gain). Ignored while suspended, so a pad
## never banks a camera jump during a pause.
static func add_look(delta: Vector2) -> void:
	if _suspended:
		return
	_look += delta

## Drain the look accumulator (the camera consumes it once per frame).
static func take_look() -> Vector2:
	var out: Vector2 = _look
	_look = Vector2.ZERO
	return out

## Peek at the accumulator without draining it (debug overlay, tests).
static func look_pending() -> Vector2:
	return _look

## Drive a bipolar axis from one signed value: the matching side is pressed at
## |value| (0 releases both). Used for the joystick's left/right and up/down.
static func set_axis(negative: StringName, positive: StringName, value: float) -> void:
	if value > 0.0:
		release(negative)
		press(positive, value)
	elif value < 0.0:
		release(positive)
		press(negative, -value)
	else:
		release(negative)
		release(positive)

## Let go of everything touch is holding AND forget what the fingers wanted. Called
## on hide / transition / focus loss / layout swap so a finger that vanished can
## never leave the hero running forever.
static func release_all() -> void:
	_look = Vector2.ZERO
	_pulsing.clear()
	var actions: Array = _held.keys()
	for action: StringName in _wanted.keys():
		if not actions.has(action):
			actions.append(action)
	for action: StringName in actions:
		release(action)

static func set_suspended(on: bool) -> void:
	if on == _suspended:
		return
	_suspended = on
	if on:
		_look = Vector2.ZERO
		_pulsing.clear()
		for action: StringName in _held.keys():
			_commit_release(action)
	else:
		for action: StringName in _wanted.keys().duplicate():
			if RESUME_ACTIONS.has(action):
				_commit_press(action, float(_wanted[action]))
			else:
				_wanted.erase(action)

static func is_suspended() -> bool:
	return _suspended

## True while touch has `action` PRESSED on Input (false while suspended).
static func is_held(action: StringName) -> bool:
	return _held.has(action)

static func held_strength(action: StringName) -> float:
	return float(_held.get(action, 0.0))

static func held_count() -> int:
	return _held.size()

static func _commit_press(action: StringName, strength: float) -> void:
	var was_held: bool = _held.has(action)
	_held[action] = strength
	Input.action_press(action, strength)
	if not was_held:
		_push_event(action, true, strength)

static func _commit_release(action: StringName) -> void:
	if not _held.has(action):
		return
	_held.erase(action)
	Input.action_release(action)
	_push_event(action, false, 0.0)

## Player preference (MobileLayoutManager.set_haptics).
static var haptics_enabled: bool = true

## Short haptic tick where the platform has one (Android browsers and native
## builds; silently nothing on iOS Safari and desktop).
static func buzz(duration_ms: int = 12) -> void:
	if haptics_enabled:
		Input.vibrate_handheld(duration_ms)

static func _push_event(action: StringName, pressed: bool, strength: float) -> void:
	var loop := Engine.get_main_loop()
	if not (loop is SceneTree):
		return
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = pressed
	ev.strength = strength
	(loop as SceneTree).root.push_input(ev, false)
