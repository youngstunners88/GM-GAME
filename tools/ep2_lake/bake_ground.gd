extends Node
## Saves the lake's computed ground mesh where Ep2LakeLandscape loads it from.
## godot --headless --path . res://tools/ep2_lake/bake_ground.tscn
func _ready() -> void:
	var land := Ep2LakeLandscape.new()
	land._compute_ground()
	var err: int = ResourceSaver.save(land._ground, Ep2LakeLandscape.GROUND, ResourceSaver.FLAG_COMPRESS)
	print("BAKE_GROUND %s" % ("OK" if err == OK else "FAILED %d" % err))
	get_tree().quit(err)
