extends Node2D

@export var damage: int = 1
## Subtle "don't touch me" breathing — big enough to notice, small enough
## not to read as an animated character.
const PULSE_SCALE: float = 1.06
const PULSE_SEC: float = 1.4

@onready var visual: Sprite2D = $Visual
@onready var hitbox: Area2D = $Hitbox

func _ready() -> void:
    add_to_group("hazard")
    hitbox.body_entered.connect(_on_hitbox_body_entered)
    var tween := create_tween().set_loops()
    tween.tween_property(visual, "scale", visual.scale * PULSE_SCALE, PULSE_SEC).set_trans(Tween.TRANS_SINE)
    tween.tween_property(visual, "scale", visual.scale, PULSE_SEC).set_trans(Tween.TRANS_SINE)

func _on_hitbox_body_entered(body: Node2D) -> void:
    if body.is_in_group("player") and body.has_method("take_damage"):
        GameManager.last_damage_source = "trap"
        body.take_damage(damage)
