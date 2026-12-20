extends Area2D

@export var score_value: int = 25

@export var protocol_credit: String = ""
@export var protocol_amount: int = 1
@export var purse_token: String = ""

func _credit_protocol() -> void:
	match protocol_credit:
		"diamonds":
			# collect_diamonds applies the whitepaper's 20% burn internally.
			GoldMineSystem.collect_diamonds(protocol_amount)
		"gold":
			GoldMineSystem.mine_gold(protocol_amount)

func _ready() -> void:
	add_to_group("collectible")
	body_entered.connect(_on_body_entered)
	# Coin spin (same juice as the base coin).
	var tween := create_tween().set_loops()
	tween.tween_property($Sprite, "scale:x", 0.15, 0.35)
	tween.tween_property($Sprite, "scale:x", 1.0, 0.35)

func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		collect()

var _collected: bool = false

func collect() -> void:
	if _collected:
		return
	_collected = true
	if protocol_credit == "":
		GameManager.note_pickup(self)    # a respawn at the checkpoint puts it back; protocol tokens are holdings (checkpoint-rollback)
	GameManager.add_coin()
	ComboSystem.add_score(score_value)
	_credit_protocol()
	if purse_token != "":
		GameManager.purse_add(purse_token, 1)
	AudioManager.play_sfx_at("coin", global_position)
	EffectSpawner.burst("coin_sparkle", global_position)
	ScreenShake.light()
	set_deferred("monitoring", false)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.1)
	tween.tween_property(self, "position:y", position.y - 20, 0.2)
	tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
	tween.finished.connect(queue_free)
