extends Node

# (no class_name: this script IS the MobileInputHandler autoload; a class_name
# matching an autoload name is a parse error in Godot 4.)

# Declared for backward-compatible .connect() calls; not emitted anymore.
signal touch_move(direction: float)
signal touch_jump
signal touch_sprint
signal touch_sprint_released
signal touch_dash
signal touch_interact
signal touch_attack
signal touch_attack_released

# Native mobile OR any touchscreen device — the Web export reports
# OS.get_name() as "Web" even in a phone browser, so is_touchscreen_available()
# is the only reliable signal.
var is_mobile: bool = OS.get_name() in ["Android", "iOS"] or DisplayServer.is_touchscreen_available()

## Movement axis, read from the InputMap so keyboard and the touch overlay
## (which presses move_left/move_right) resolve through one path. Analog-safe:
## get_axis returns 0 when both or neither are held.
func get_movement_input() -> float:
	return Input.get_axis("move_left", "move_right")

## Sprint is now the plain `sprint` action (the touch RUN button presses it).
func is_sprint_active() -> bool:
	return Input.is_action_pressed("sprint")
