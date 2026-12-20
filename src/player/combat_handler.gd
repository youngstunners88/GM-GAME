class_name CombatHandler
extends Node

const AXE_SCENE := preload("res://src/combat/axe.tscn")
const SMOKE_BOMB_SCENE := preload("res://src/combat/smoke_bomb.tscn")
const REVOLVER_BULLET_SCENE := preload("res://src/combat/revolver_bullet.tscn")
const FIRE_BREATH_SCENE := preload("res://src/combat/fire_breath.tscn")
const FLAME_SCENE := preload("res://src/combat/flame_projectile.tscn")

const AXE_COOLDOWN := 0.4
const FAN_COOLDOWN := 0.5
const FIRE_COOLDOWN := 1.4
const TORCH_COOLDOWN := 0.5
## Fan spread as a vertical velocity fraction of axe speed (outer axes drift).
const FAN_SPREAD := 0.28
## How long the button must be held (purple only) before the flask ignites.
const HOLD_THRESHOLD := 0.28

var _axe_cd := 0.0
var _fire_cd := 0.0
var _held := 0.0
var _mobile_press := false      ## one-shot: set by touch, consumed next frame
var _mobile_down := false       ## true between mobile press and release
var player: Player

func _ready() -> void:
	player = get_parent()
	if MobileInputHandler and MobileInputHandler.has_signal("touch_attack"):
		MobileInputHandler.touch_attack.connect(_on_mobile_attack_pressed)
		MobileInputHandler.touch_attack_released.connect(_on_mobile_attack_released)

func _physics_process(delta: float) -> void:
	if _axe_cd > 0.0:
		_axe_cd -= delta
	if _fire_cd > 0.0:
		_fire_cd -= delta
	if not StateMachine.is_playing():
		_mobile_press = false
		return

	var pressed := Input.is_action_just_pressed("attack") or _mobile_press
	var holding := Input.is_action_pressed("attack") or _mobile_down
	_mobile_press = false
	var purple := GameManager.has_power_up("purple")
	var torch := GameManager.has_power_up("torch")

	if pressed:
		_held = 0.0
		if torch:
			_throw_flame()
		elif purple:
			_throw_fan()
		else:
			_throw_axe()

	# Purple + sustained hold → ETH-flask fire breath, on its own cooldown.
	if holding and purple:
		_held += delta
		if _held >= HOLD_THRESHOLD and _fire_cd <= 0.0:
			_breathe_fire()
	else:
		_held = 0.0

func _facing() -> float:
	return 1.0 if player.input_handler.facing_right else -1.0

func _stage_index() -> int:
	var scene: Node = player.get_tree().current_scene
	if scene != null and "level_data" in scene and scene.level_data != null:
		var idx: int = int(scene.level_data.level_index)
		if idx >= 1:
			return idx
	if GameManager.current_level >= 1:
		return GameManager.current_level
	return 1  # unknown -> Stage 1 -> smoke bomb, never the axe

func _uses_smoke_bombs() -> bool:
	return _stage_index() == 1

func _uses_revolver() -> bool:
	if GameManager.has_power_up("bigaxe") or GameManager.has_power_up("pickaxe"):
		return false
	return _stage_index() == 3

func _throw_axe() -> void:
	if _axe_cd > 0.0:
		return
	_axe_cd = AXE_COOLDOWN
	_spawn_projectile(0.0)
	AudioManager.play_sfx("throw")

func _throw_fan() -> void:
	if _axe_cd > 0.0:
		return
	_axe_cd = FAN_COOLDOWN
	_spawn_projectile(-FAN_SPREAD)
	_spawn_projectile(0.0)
	_spawn_projectile(FAN_SPREAD)
	AudioManager.play_sfx("throw")

## Torch's tap attack — a shallow-arc thrown flame, replacing the axe throw
## for the duration of the torch power-up. Shares _axe_cd rather than its own timer.
func _throw_flame() -> void:
	if _axe_cd > 0.0:
		return
	_axe_cd = TORCH_COOLDOWN
	var flame := FLAME_SCENE.instantiate()
	flame.direction = _facing()
	flame.global_position = player.smoke_spawn.global_position
	player.get_tree().current_scene.add_child(flame)
	AudioManager.play_sfx("torch_throw")

func _spawn_projectile(spread: float) -> void:
	if _uses_smoke_bombs():
		_spawn_smoke_bomb(spread)
	elif _uses_revolver():
		_spawn_revolver_bullet(spread)
	else:
		_spawn_axe(spread)


func _spawn_smoke_bomb(spread: float) -> void:
	var bomb := SMOKE_BOMB_SCENE.instantiate()
	bomb.direction = _facing()
	bomb.vertical = spread * bomb.speed
	bomb.global_position = player.smoke_spawn.global_position
	player.get_tree().current_scene.add_child(bomb)


func _spawn_axe(spread: float) -> void:
	var axe := AXE_SCENE.instantiate()
	axe.direction = _facing()
	axe.vertical = spread * axe.speed
	# Big-axe power-up: set BEFORE add_child so axe._ready() sees it (same
	# pre-add_child prop contract EntitySpawner uses for MineCart.cart_type).
	axe.big = GameManager.has_power_up("bigaxe")
	axe.heavy = GameManager.has_power_up("pickaxe") and not axe.big
	axe.global_position = player.smoke_spawn.global_position
	player.get_tree().current_scene.add_child(axe)

func _spawn_revolver_bullet(spread: float) -> void:
	var bullet := REVOLVER_BULLET_SCENE.instantiate()
	bullet.direction = _facing()
	bullet.vertical = spread * bullet.speed
	# Same pre-add_child prop contract as _spawn_axe: big wins over heavy,
	# exactly mirroring axe.gd's tier resolution.
	bullet.big = GameManager.has_power_up("bigaxe")
	bullet.heavy = GameManager.has_power_up("pickaxe") and not bullet.big
	bullet.global_position = player.smoke_spawn.global_position
	player.get_tree().current_scene.add_child(bullet)

func _breathe_fire() -> void:
	_fire_cd = FIRE_COOLDOWN
	_held = 0.0
	var fb := FIRE_BREATH_SCENE.instantiate()
	fb.direction = _facing()
	# Local offset in front of the body; direction sign puts it on the correct side.
	fb.position = Vector2(16.0 * _facing(), 8.0)
	player.add_child(fb)
	AudioManager.play_sfx("fire")

func _on_mobile_attack_pressed() -> void:
	_mobile_press = true
	_mobile_down = true

func _on_mobile_attack_released() -> void:
	_mobile_down = false
