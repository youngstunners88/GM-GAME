extends Node
## K8 (FIX THE SHIT 5): the pause at Logan. Times every piece of the Day-88 ridge's prebuild (instantiate, prebuild_begin, each build step,
## the finish, each GPU warm view) so the one that blows the frame budget is named. headless: godot --headless res://tools/ep2_shots/fix5_ridge_prebuild_timing.tscn
func _ms(t0: int) -> float:
	return float(Time.get_ticks_usec() - t0) / 1000.0

func _ready() -> void:
	await get_tree().process_frame
	for run in 2:
		print("RUN ", run)
		await _one()
	get_tree().quit()

func _one() -> void:
	var t0 := Time.get_ticks_usec()
	var scene: PackedScene = load("res://src/episode2/chamber/river_cover.tscn")
	print("load %.1f ms" % _ms(t0))
	t0 = Time.get_ticks_usec()
	var n = scene.instantiate()
	print("instantiate %.1f ms" % _ms(t0))
	n.bind_armory(Ep2ArmoryState.post_hideout())
	var vp := SubViewport.new()
	vp.own_world_3d = true
	add_child(vp)
	t0 = Time.get_ticks_usec()
	vp.add_child(n)
	print("add_child %.1f ms" % _ms(t0))
	t0 = Time.get_ticks_usec()
	n.prebuild_begin()
	print("prebuild_begin %.1f ms" % _ms(t0))
	var i := 0
	for st in n._pb_steps:
		t0 = Time.get_ticks_usec()
		(st as Callable).call()
		var ms := _ms(t0)
		if ms > 8.0:
			print("  step %d %s %.1f ms" % [i, (st as Callable).get_method(), ms])
		i += 1
	n._pb_i = n._pb_steps.size()
	n._pb_steps = []
	t0 = Time.get_ticks_usec()
	n._finish_build()
	print("finish %.1f ms" % _ms(t0))
	var views: Array = n._warm_views()
	for v in views.size():
		t0 = Time.get_ticks_usec()
		n._apply_warm_view(views[v])
		await get_tree().process_frame
		print("  warm %d %.1f ms" % [v, _ms(t0)])
