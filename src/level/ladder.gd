extends Area2D

@export var height: float = 128.0
@export var top_exit_offset: Vector2 = Vector2(0, -20)

@export var destructible: bool = true

## Optional identity tint applied to the whole rung group (white = the default
## Smoke-Realm green). The protocol vaults set this so the exit ladder reads as
## crystal (Diamond Vault) or brass (Fort Knox) rather than jungle vine.
@export var rung_color: Color = Color(1, 1, 1, 1)

@onready var shape: CollisionShape2D = $CollisionShape2D
@onready var rungs: Node2D = $Rungs

func _ready() -> void:
	add_to_group("ladder")
	collision_layer = 128
	collision_mask = 2  # player layer
	var rect := RectangleShape2D.new()
	rect.size = Vector2(44, height)
	shape.shape = rect
	shape.position = Vector2(0, height / 2.0)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_draw_rungs()
	rungs.modulate = rung_color
	# Only wire the big-axe shear on ladders that can safely lose it. A vault's
	# sole exit ladder stays indestructible (see `destructible`'s note).
	if destructible:
		_setup_destructible()

# ---- Structural damage (big axe) -------------------------------------------

var _destructible: Node2D

func _setup_destructible() -> void:
	_destructible = load("res://src/level/destructible.gd").new()
	_destructible.configure(Vector2(28.0, height), 3)
	_destructible.position = Vector2(-14.0, 0.0)
	_destructible.wrecked.connect(_on_wrecked)
	add_child(_destructible)

func take_structural_damage(amount: int = 1) -> bool:
	if _destructible == null:
		return false
	return _destructible.take_structural_damage(amount)

func _on_wrecked() -> void:
	for body in get_overlapping_bodies():
		if body.is_in_group("player") and body.has_method("exit_ladder_zone"):
			body.exit_ladder_zone(self)
	# Stop detecting immediately so nothing can re-enter during the fade.
	set_deferred("monitoring", false)
	AudioManager.play_sfx_at("hit", global_position)
	var t := create_tween()
	t.tween_property(self, "rotation", deg_to_rad(18.0), 0.35)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.35)
	t.finished.connect(queue_free)

## World Y of the ladder top (origin) and bottom, for the climb/top-out logic.
func top_y() -> float:
	return global_position.y

func bottom_y() -> float:
	return global_position.y + height

## Collision-valid standing position when topping out. Never a raw teleport
## into geometry: the player does a short move_and_collide nudge from here.
func top_exit_position() -> Vector2:
	return global_position + top_exit_offset

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("enter_ladder_zone"):
		body.enter_ladder_zone(self)

func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("exit_ladder_zone"):
		body.exit_ladder_zone(self)

## Procedural rungs (vine-wrapped pole look, Smoke Realm palette) — keeps the
## ladder readable without a dedicated sprite sheet yet.
func _draw_rungs() -> void:
	var rail_l := ColorRect.new()
	rail_l.size = Vector2(4, height)
	rail_l.position = Vector2(-12, 0)
	rail_l.color = Color(0.35, 0.5, 0.32, 0.95)
	rungs.add_child(rail_l)
	var rail_r := rail_l.duplicate()
	rail_r.position = Vector2(8, 0)
	rungs.add_child(rail_r)
	var count: int = int(height / 20.0)
	for i in range(count):
		var rung := ColorRect.new()
		rung.size = Vector2(24, 3)
		rung.position = Vector2(-12, 8 + i * 20.0)
		rung.color = Color(0.55, 0.68, 0.45, 0.95)
		rungs.add_child(rung)
