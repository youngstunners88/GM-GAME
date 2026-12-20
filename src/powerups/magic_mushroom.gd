extends PowerUpBase
## Magic Mushroom — grow bigger and stronger, break certain blocks.

func _ready() -> void:
    super._ready()
    power_up_type = "big"
    duration = 10.0
