extends Node
## Writes the hotel women's clips (Ep2LadyMoves.build) to src/episode2/extras/people/clips/lady_moves_<way>.res. Run after any change to
## Ep2LadyMoves, Ep2StrideWalk or one of their models: godot --headless --path . res://tools/ep2_shots/bake_ladies.tscn


func _ready() -> void:
	for asset in Ep2GrandHotel.ladies():
		var f := Ep2TownFolk.new()
		add_child(f)
		f.setup(Ep2GrandHotel.PEOPLE + str(asset) + ".glb", 1.7)
		var way: String = Ep2GrandHotel.way_of(asset)
		var t: int = Time.get_ticks_msec()
		assert(Ep2LadyMoves.build(f, way, Ep2GrandHotel.LADY_PACE))
		t = Time.get_ticks_msec() - t
		var lib := AnimationLibrary.new()
		for clip in Ep2LadyMoves.LONG.keys() + ["GroundedWalk"]:
			lib.add_animation(clip, f.anim_player().get_animation(clip).duplicate())
		var err: int = ResourceSaver.save(lib, Ep2LadyMoves.BAKED % way, ResourceSaver.FLAG_COMPRESS)
		print("BAKED %s in %d ms, error %d" % [way, t, err])
		f.queue_free()
	get_tree().quit()
