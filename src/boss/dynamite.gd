extends Area2D
## Telegraphed blast: fuse dot plus a warning ring sized to the blast radius.

@export var explosion_delay: float = 2.0
## The blast centre sits 80px above the aimed player; the radius must still
## reach the feet.
@export var explosion_radius: float = 120.0

var _elapsed: float = 0.0
var _exploded: bool = false
@onready var _fuse: Sprite2D = $Fuse

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(explosion_delay).timeout.connect(_explode)

func _process(delta: float) -> void:
	if _exploded:
		return
	_elapsed = minf(_elapsed + delta, explosion_delay)
	var t := _elapsed / explosion_delay if explosion_delay > 0.0 else 1.0
	# Pulse speeds up as detonation nears — a slow blink at the start, a fast
	# strobe in the last half-second, so "get out now" reads without a timer.
	var pulse_hz := lerpf(1.5, 9.0, t)
	var pulse := 0.5 + 0.5 * sin(_elapsed * pulse_hz * TAU)
	if _fuse:
		_fuse.modulate = Color(1.0, lerpf(0.5, 0.15, t), 0.05, 1.0).lerp(Color(1, 1, 0.3, 1), pulse * 0.4)
		_fuse.scale = Vector2.ONE * (0.7 + 0.15 * pulse)
	queue_redraw()

func _draw() -> void:
	if _exploded:
		return
	var t: float = _elapsed / explosion_delay if explosion_delay > 0.0 else 1.0
	var pulse_hz := lerpf(1.5, 9.0, t)
	var alpha := 0.15 + 0.35 * (0.5 + 0.5 * sin(_elapsed * pulse_hz * TAU))
	draw_circle(Vector2.ZERO, explosion_radius, Color(1.0, 0.3, 0.05, alpha))
	draw_arc(Vector2.ZERO, explosion_radius, 0, TAU, 48, Color(1.0, 0.6, 0.1, alpha + 0.25), 3.0)

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("player"):
		_explode()

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_explode()

func _explode() -> void:
	if _exploded or not is_inside_tree():
		return
	_exploded = true
	queue_redraw()

	# Synchronous shape query: a fresh Area2D reports no overlaps until a tick later.
	var space := get_world_2d().direct_space_state
	var circle := CircleShape2D.new()
	circle.radius = explosion_radius
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = circle
	params.transform = Transform2D(0.0, global_position)
	params.collision_mask = 2  # player layer
	params.collide_with_bodies = true
	params.collide_with_areas = false
	for hit in space.intersect_shape(params, 8):
		var body: Object = hit.get("collider")
		if body != null and body.is_in_group("player") and body.has_method("take_damage"):
			body.take_damage(1)

	EffectSpawner.burst("explosion", global_position)
	AudioManager.play_sfx("explosion")
	ScreenShake.shake(0.3, 6.0)

	if _fuse:
		_fuse.visible = false
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.1)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.1)
	await tween.finished
	queue_free()
