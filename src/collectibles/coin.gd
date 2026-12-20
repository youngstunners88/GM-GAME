extends Area2D

const STAGE_TOKENS := {
    1: "res://src/assets/sprites/sprite_token_l1.png",
    2: "res://src/assets/sprites/sprite_token_l2.png",
    3: "res://src/assets/sprites/sprite_token_l3.png",
}
const TOKEN_SCALE := Vector2(0.625, 0.625)

## Which system a stage-branded pickup credits. Empty string on stages with no
## token art (L4+) falls back to the plain coin path — see collect().
const STAGE_CREDIT := {
    1: "titanx",
    2: "diamonds",
    3: "gold",
}

## Set by _apply_stage_token() the moment the sprite is decided, so collect()
## never has to re-derive "is this branded" from GameManager.current_level a
## second time and risk answering it differently.
var _credit_target: String = ""

func _ready() -> void:
    add_to_group("collectible")
    body_entered.connect(_on_body_entered)
    var base := _apply_stage_token()
    var tween := create_tween().set_loops()
    tween.tween_property($Sprite, "scale:x", base.x * 0.1, 0.3)
    tween.tween_property($Sprite, "scale:x", base.x, 0.3)

## Swaps in the current stage's logo token and returns the sprite's base scale
## (unchanged if this stage has no token art, so L4+ still works).
func _apply_stage_token() -> Vector2:
    var path: String = STAGE_TOKENS.get(GameManager.current_level, "")
    if path == "" or not ResourceLoader.exists(path):
        return $Sprite.scale
    $Sprite.texture = load(path)
    $Sprite.scale = TOKEN_SCALE
    # Brand art is photographic, not pixel art: nearest-neighbour downscaling
    # aliases the fine linework into noise at this size.
    $Sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
    _credit_target = STAGE_CREDIT.get(GameManager.current_level, "")
    return TOKEN_SCALE

func _on_body_entered(body: Node2D) -> void:
    if body.is_in_group("player"):
        collect()

func collect() -> void:
    if _credit_target == "":
        GameManager.note_pickup(self)    # a plain coin comes back on a checkpoint respawn; branded tokens are holdings
    match _credit_target:
        "titanx":
            GameManager.add_titanx()
        "diamonds":
            GoldMineSystem.collect_diamonds(1)
        "gold":
            GoldMineSystem.mine_gold(1)
        _:
            GameManager.add_coin()
    ComboSystem.add_score(10)
    AudioManager.play_sfx_at("coin", global_position)
    EffectSpawner.burst("coin_sparkle", global_position)
    ScreenShake.light()
    set_deferred("monitoring", false)
    var tween := create_tween()
    tween.tween_property(self, "scale", Vector2(1.5, 1.5), 0.1)
    tween.tween_property(self, "position:y", position.y - 20, 0.2)
    tween.parallel().tween_property(self, "modulate:a", 0.0, 0.2)
    tween.finished.connect(queue_free)
