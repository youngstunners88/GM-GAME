extends PowerUpBase
## Weed Leaf / Blunt Bud — triggers Blaze Mode.

func _ready() -> void:
    super._ready()
    power_up_type = "blaze"
    duration = 12.0
