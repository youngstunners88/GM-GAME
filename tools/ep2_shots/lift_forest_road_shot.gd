extends Node
## Captures for the 2026-11-29 lift -> forest -> road pass (docs/episode2-quality/lift-forest-road-20261129):
##   lift_up_<y>.png      inside the rising cage, looking up the shaft toward the surface (item 1: nothing floats; item 2: the light)
##   lift_mouth_<y>.png   the same climb looking out at the mouth (item 2: one continuous change of light)
##   woods_log.png        the solid snag nearest the quad road, from Lil Blunt's eye (item 3)
##   woods_road.png       the logging road from the quad's seat height (item 3: no log across it)
##   mount_t0 / t1.png    Dude's horse from the side the moment the ride starts, and half a second later (item 6: no turn)
##   godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/lift_forest_road_shot.tscn -- out=<dir>
var _out := ".farm/lift_forest_road"
var _vp: SubViewport
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	_vp = SubViewport.new()
	_vp.size = Vector2i(1280, 720)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	_vp.world_3d = get_viewport().world_3d
	_cam = Camera3D.new()
	_cam.fov = 75.0
	_vp.add_child(_cam)
	_cam.current = true
	await _lift()
	await _woods()
	await _mount()
	print("LIFT_FOREST_ROAD_SHOTS_DONE ", _out)
	get_tree().quit()


func _snap(name: String) -> void:
	for j in 5:
		await RenderingServer.frame_post_draw
	_vp.get_texture().get_image().save_png("%s/%s.png" % [_out, name])


func _lift() -> void:
	var lift: MineLiftChamber = load("res://src/episode2/chamber/mine_lift.tscn").instantiate()
	add_child(lift)
	lift.setup()
	await get_tree().process_frame
	lift.set_process(false)
	lift.set_physics_process(false)
	for y in [6.0, 9.0, 11.5, 13.0, 14.3, 15.0]:
		lift._cage_y = y
		if lift._cage != null: lift._cage.position.y = y
		lift._surface_light()
		_cam.global_position = Vector3(0.6, y + 1.55, -0.6)
		_cam.look_at(Vector3(0.0, MineLiftChamber.TOP_Y + 6.0, 1.5), Vector3.UP)
		await _snap("lift_up_%04.1f" % y)
		_cam.global_position = Vector3(0.0, y + 1.55, -1.0)
		_cam.look_at(Vector3(0.0, y + 1.2, 6.0), Vector3.UP)
		await _snap("lift_mouth_%04.1f" % y)
	lift.queue_free()
	await get_tree().process_frame


func _woods() -> void:
	var wood: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(wood)
	wood.setup()
	await get_tree().process_frame
	wood.set_process(false)
	wood.set_physics_process(false)
	# the snag closest to the road: show it beside the road, solid
	var best: Array = []
	var best_d: float = 1e9
	var obstacles: Variant = wood.get("_obstacles")         # absent on a pre-2026-11-29 build (the baseline run skips these two)
	for cell in (obstacles._cells.values() if obstacles != null else []):
		for o in cell:
			if (o[0] as Vector2) == (o[1] as Vector2):
				continue
			var c: Vector2 = ((o[0] as Vector2) + (o[1] as Vector2)) * 0.5
			for p in wood._ride_pts:
				var d: float = Vector2(p.x, p.z).distance_to(c)
				if d < best_d:
					best_d = d
					best = [o, p]
	if not best.is_empty():
		var o: Array = best[0]
		var c2: Vector2 = ((o[0] as Vector2) + (o[1] as Vector2)) * 0.5
		var road: Vector3 = best[1]
		_cam.global_position = Vector3(road.x, 1.55, road.z)
		_cam.look_at(Vector3(c2.x, 0.4, c2.y), Vector3.UP)
		await _snap("woods_log")
		_cam.global_position = Vector3(road.x, 2.0, road.z) - Vector3(c2.x - road.x, 0.0, c2.y - road.z).normalized().rotated(Vector3.UP, PI * 0.5) * 12.0
		_cam.look_at(Vector3(road.x, 0.5, road.z), Vector3.UP)
		await _snap("woods_road")
	wood.queue_free()
	await get_tree().process_frame


func _mount() -> void:
	var trail: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate()
	add_child(trail)
	trail.handoff = {"yaw": 0.4, "pitch": -0.05, "horse": true, "horse_index": Ep2StableYard.RAIL}
	trail.setup(0, [], 0)
	await get_tree().process_frame
	trail.set_process(false)
	trail.set_physics_process(false)
	trail._update_horse(0.0)
	var h: Vector3 = trail.get_horse_node().global_position
	_cam.global_position = h + Vector3(5.5, 2.6, 5.5)
	_cam.look_at(h + Vector3(0.0, 1.0, 0.0), Vector3.UP)
	await _snap("mount_t0")
	for i in 30:
		trail.step(1.0 / 60.0)
	trail._update_horse(0.0)
	await _snap("mount_t1")
	trail.queue_free()
