extends Node
## FIX THE SHIT 4 J2 (founder 2026-12-14: "Inferno is standing in the fire pot when he is about to hop over"): the hideout's EXIT beat
## played for real (the same set-up as tests/ep2_door_stride_test), Inferno's ground position every frame until he lands across the lava,
## against every brazier. Prints the closest he comes to each, and the props / blockers near his marks.
##   godot --headless --path . res://tools/ep2_shots/fire_bowl_probe.tscn
func _ready() -> void:
	await get_tree().process_frame
	var root: Ep2SessionRoot = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(root)
	root.set_process(false)
	root.configure([{"chamber": "smelting_facility", "chamber_z": 5.0}], false)
	root.armory = Ep2ArmoryState.post_hideout()
	var hf: SmeltingFacilityChamber = load("res://src/episode2/chamber/smelting_facility.tscn").instantiate()
	hf.intro_film = false
	root.add_child(hf)
	root._active = hf
	root._wire_chamber(hf)
	hf.setup(0, [], 0)
	hf.set_physics_process(false)
	await get_tree().process_frame
	hf._on_video_film_finished()
	hf._enter_fps()
	hf._player_pos = Vector3(0.0, 0.0, SmeltingFacilityChamber.CHANNEL_Z - 2.5)
	hf._bull.position = SmeltingFacilityChamber.BULL_REST
	hf._beat = SmeltingFacilityChamber.Beat.EXIT
	hf._on_beat_entered(SmeltingFacilityChamber.Beat.EXIT)
	var braziers: Array = (HideoutDressing as Script).get_script_constant_map().get("BRAZIERS", [Vector3(3.6, 0.0, 8.6), Vector3(-2.2, 0.0, 8.4), Vector3(-5.6, 0.0, 1.8)])
	var closest: Array = []
	for b in braziers: closest.append(999.0)
	var hop_from := Vector3.INF
	for i in 60 * 30:
		hf.step(1.0 / 60.0)
		if i % 120 == 0:
			print("  t %.1f bull %s hopping %s show %s" % [i / 60.0, hf._bull.position, hf._bull.is_hopping(), hf._show_active])
		var p: Vector3 = hf._bull.position
		if hf._bull.is_hopping() and hop_from == Vector3.INF:
			hop_from = p
		for k in braziers.size():
			closest[k] = minf(closest[k], Vector2(p.x - braziers[k].x, p.z - braziers[k].z).length())
		if p.z > SmeltingFacilityChamber.CHANNEL_Z + SmeltingFacilityChamber.LAVA_HALF and not hf._bull.is_hopping():
			print("landed at ", p)
			break
	print("hop from ", hop_from)
	for k in braziers.size():
		print("FIRE_BOWL brazier %s closest %.2f m" % [braziers[k], closest[k]])
	# a hop line: the same x on both banks, every prop footprint (meshes under 3 m across, below 2 m) at least CLEAR away from his body
	# on both marks, and the walk from his rest mark to the near bank clear of every brazier
	var boxes: Array = []
	for mi in hf.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if not m.is_visible_in_tree() or m.mesh == null or m.get_parent() is Ep2Actor or "Inferno" in str(m.get_path()): continue
		var bb: AABB = m.global_transform * m.get_aabb()
		if bb.size.x > 3.0 or bb.size.z > 3.0 or bb.position.y > 2.0 or bb.end.y < 0.05: continue
		boxes.append(bb)
	var near_z: float = SmeltingFacilityChamber.CHANNEL_Z - SmeltingFacilityChamber.LAVA_HALF - 1.2
	var far_z: float = SmeltingFacilityChamber.CHANNEL_Z + SmeltingFacilityChamber.LAVA_HALF + 1.2
	var x := -1.2
	while x <= 3.2:
		var worst := 99.0
		for zz in [near_z, far_z]:
			for bb in boxes:
				var cx: float = clampf(x, bb.position.x, bb.end.x)
				var cz: float = clampf(zz, bb.position.z, bb.end.z)
				worst = minf(worst, Vector2(x - cx, zz - cz).length())
		var path_clear := 99.0
		var a := Vector2(SmeltingFacilityChamber.BULL_REST.x, SmeltingFacilityChamber.BULL_REST.z)
		var b := Vector2(x, near_z)
		for br in braziers:
			path_clear = minf(path_clear, Geometry2D.get_closest_point_to_segment(Vector2(br.x, br.z), a, b).distance_to(Vector2(br.x, br.z)))
		print("LINE x %.1f prop_clear %.2f brazier_path_clear %.2f" % [x, worst, path_clear])
		x += 0.2
	get_tree().quit()
