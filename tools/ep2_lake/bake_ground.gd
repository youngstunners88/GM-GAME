extends Node
## Saves the lake's computed ground mesh where Ep2LakeLandscape loads it from.
## godot --headless --path . res://tools/ep2_lake/bake_ground.tscn
func _ready() -> void:
	var err: int = ResourceSaver.save(Ep2LakeLandscape.new()._compute_ground(), Ep2LakeLandscape.GROUND, ResourceSaver.FLAG_COMPRESS)
	print("BAKE_GROUND %s" % ("OK" if err == OK else "FAILED %d" % err))
	get_tree().quit(err)
