extends Node
## What each part of the lift's view costs and whether it is seen: the room stands still at chosen heights and is drawn with and without the
## wood outside, per look direction. Prints draw calls, triangles, frame ms and how far the two pictures differ (0 = the wood is unseen).
##   xvfb-run -a godot --rendering-method gl_compatibility --resolution 320x180 --path . res://tools/ep2_shots/lift_cost_shot.tscn -- [ys=0,4,7.9,8.5] [out=DIR]
var _lift: MineLiftChamber


func _ready() -> void:
	var ys: Array = [0.0, 4.0, 7.9]
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("ys="): ys = Array(a.substr(3).split_floats(","))
		elif a.begins_with("out="): out = a.substr(4)
	_lift = load("res://src/episode2/chamber/mine_lift.tscn").instantiate()
	_lift.bind_armory(Ep2ArmoryState.post_hideout())
	add_child(_lift)
	_lift.setup(0, [], 0)
	_lift.set_physics_process(false)
	if _lift._vm != null: _lift._vm.set_shown(false)
	var wood: Node3D = _lift._visuals.get_node("SurfaceWoods")
	for y in ys:
		for pair in _looks():
			_lift._warm_at(y, pair[0])
			_lift._apply_warm_view({"eye": Vector3(-signf(pair[0]) * 1.4, y + 2.0, 1.4), "yaw": pair[0], "pitch": pair[1]})
			wood.visible = true
			var a: Array = await _draw()
			var without: Array = a
			wood.visible = false
			without = await _draw()
			var off := 0
			var worst := 0.0
			for py in 180:
				for px in 320:
					var c: Color = (a[0] as Image).get_pixel(px, py)
					var d: Color = (without[0] as Image).get_pixel(px, py)
					var e: float = maxf(absf(c.r - d.r), maxf(absf(c.g - d.g), absf(c.b - d.b)))
					worst = maxf(worst, e)
					if e > 0.01: off += 1
			print("COST y %.1f yaw %.1f pitch %.1f: with wood %d draws %d tris %.0f ms | without %d draws %d tris %.0f ms | %d pixels differ, worst %.3f" % [
				y, pair[0], pair[1], a[1], a[2], a[3], without[1], without[2], without[3], off, worst])
			if out != "":
				(a[0] as Image).save_png("%s/lift_y%.1f_%.1f_%.1f.png" % [out, y, pair[0], pair[1]])
			wood.visible = true
	get_tree().quit()


## Straight at the mouth and up from the three places in the cage that see furthest out, and to the sides.
func _looks() -> Array:
	return [[0.0, 0.0], [0.0, 0.5], [0.0, 1.0], [0.5, 0.5], [-0.5, 0.5]]


func _draw() -> Array:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var t := Time.get_ticks_usec()
	await RenderingServer.frame_post_draw
	return [get_viewport().get_texture().get_image(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), (Time.get_ticks_usec() - t) / 1000.0]
