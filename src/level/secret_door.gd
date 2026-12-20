extends Area2D

const REALM := "res://src/level/secret_realm.tscn"
var _used := false

@onready var sprite: Sprite2D = $Sprite

func _ready() -> void:
	add_to_group("secret_door")
	if GameManager.is_side_entrance_used("secret", GameManager.current_level):
		queue_free()
		return
	body_entered.connect(_on_body_entered)
	# Gentle pulse — a "there's something here" cue without spelling it out.
	if sprite:
		var tw := create_tween().set_loops()
		tw.tween_property(sprite, "modulate", Color(1.2, 1.1, 1.4, 1.0), 1.2)
		tw.tween_property(sprite, "modulate", Color(0.7, 0.7, 0.9, 1.0), 1.2)

func _on_body_entered(body: Node2D) -> void:
	if _used or not body.is_in_group("player"):
		return
	_used = true
	GameManager.mark_side_entrance_used("secret", GameManager.current_level)
	GameManager.secret_return = {
		"scene_path": get_tree().current_scene.scene_file_path,
		"position": global_position,
	}
	AudioManager.play_voice("secret_enter")
	AudioManager.play_sfx("powerup")
	ScreenShake.shake(0.2, 4.0)
	SceneRouter.load_scene(REALM, SceneRouter.Transition.SMOKE)
