extends Node

## Actions are created at runtime so this needs no project.godot input-map edit
## and cannot collide with an existing binding.
const ACTION := "toggle_fullscreen"

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not InputMap.has_action(ACTION):
		InputMap.add_action(ACTION)
		for key in [KEY_F, KEY_F11]:
			var ev := InputEventKey.new()
			ev.physical_keycode = key
			InputMap.action_add_event(ACTION, ev)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(ACTION):
		toggle()
		get_viewport().set_input_as_handled()

func is_fullscreen() -> bool:
	var m := DisplayServer.window_get_mode()
	return m == DisplayServer.WINDOW_MODE_FULLSCREEN \
		or m == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN

func toggle() -> void:
	set_fullscreen(not is_fullscreen())

func set_fullscreen(on: bool) -> void:
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED)
