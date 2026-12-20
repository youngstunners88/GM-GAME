class_name TimedDoor
extends StaticBody2D

@export var door_width: float = 60.0
@export var door_height: float = 120.0
@export var open_duration: float = 3.0

var _is_open: bool = false
var _visual: ColorRect
var _collision: CollisionShape2D

func _ready() -> void:
	_setup_visual()

const BLOCK_TEX := preload("res://src/assets/sprites/tile_block-chain.png")

func _setup_visual() -> void:
	_visual = get_node_or_null("ColorRect") as ColorRect
	if _visual == null:
		_visual = ColorRect.new()
		add_child(_visual)
	_visual.color = Color(0.18, 0.09, 0.04, 1.0)   # L3 platform_body_color
	# The .tscn lays the rect out with offsets; clear the anchors so the
	# explicit size/position below are what actually applies.
	_visual.anchor_left = 0.0
	_visual.anchor_top = 0.0
	_visual.anchor_right = 0.0
	_visual.anchor_bottom = 0.0
	_visual.size = Vector2(door_width, door_height)
	_visual.position = Vector2(-door_width / 2, -door_height / 2)

	var blocks := Sprite2D.new()
	blocks.texture = BLOCK_TEX
	blocks.centered = false
	blocks.region_enabled = true
	blocks.region_rect = Rect2(0, 0, door_width, door_height)
	blocks.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	blocks.position = Vector2(-door_width / 2, -door_height / 2)
	blocks.modulate = Color(1.0, 0.8, 0.55, 0.9)
	_visual.add_child(blocks)

	# Gold cap + foot so the gate reads as a machined object with a top and
	# a bottom, not a slab.
	for edge_y in [0.0, door_height - 5.0]:
		var band := ColorRect.new()
		band.color = Color(0.95, 0.75, 0.2, 1.0)   # L3 platform_lip_color
		band.size = Vector2(door_width, 5)
		band.position = Vector2(0, edge_y)
		_visual.add_child(band)

	# Same rule as the ColorRect above: adopt the scene's collider, never add a
	# second one beside it. A shape resource is built fresh so door_width /
	# door_height stay authoritative even when a level overrides them.
	_collision = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if _collision == null:
		_collision = CollisionShape2D.new()
		add_child(_collision)
	var shape := RectangleShape2D.new()
	shape.size = Vector2(door_width, door_height)
	_collision.shape = shape
	_collision.position = Vector2(0, 0)
	_collision.disabled = false

func open() -> void:
	if _is_open:
		return
	_is_open = true
	_collision.set_deferred("disabled", true)
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector2(1.0, 0.0), 0.5)
	tween.parallel().tween_property(_visual, "modulate:a", 0.0, 0.5)
	await tween.finished
	if not is_instance_valid(self) or not is_inside_tree():
		return
	await get_tree().create_timer(open_duration).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	close()

func close() -> void:
	if not _is_open:
		return
	_is_open = false
	var tween := create_tween()
	tween.tween_property(_visual, "scale", Vector2.ONE, 0.5)
	tween.parallel().tween_property(_visual, "modulate:a", 1.0, 0.5)
	await tween.finished
	if not is_instance_valid(self) or not is_inside_tree():
		return
	# Restored only once the gate is VISIBLY back, so the collider never leads
	# the art (a solid-but-invisible pillar is its own kind of bug report).
	_collision.set_deferred("disabled", false)
