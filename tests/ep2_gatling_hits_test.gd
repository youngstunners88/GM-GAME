extends Node
## Founder 2026-10-27: "When I use the gatlin gun it doesnt hit any of the targets". This is the PLAYER'S shot, not Utah's
## bore-laid demonstration: build the real town, take the crank, centre each plate with the mounted mouse-look path, read the
## actual camera ray, then fire through shoot(). Run: godot --headless res://tests/ep2_gatling_hits_test.tscn
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _run(c: GoldTownChamber, seconds: float) -> void:
	for i in int(seconds * 60.0):
		c.step(1.0 / 60.0)


func _plate_centre(g: Ep2GatlingPost, index: int) -> Vector3:
	var t: Dictionary = g.targets[index]
	var swing: Node3D = t["swing"]
	if swing != null:
		return swing.global_transform * Ep2GatlingPost.PLATE_CENTRE
	return (t["node"] as Node3D).global_position + Vector3(0.0, 1.2, 0.0)


func _inside_arc(g: Ep2GatlingPost, centre: Vector3) -> bool:
	var d: Vector3 = centre - g.eye_position()
	var wanted_yaw: float = atan2(d.x, d.z)
	return absf(wrapf(wanted_yaw - g.heading, -PI, PI)) <= Ep2GatlingPost.ARC_YAW + 0.001


## Move the mouse exactly as the mounted chamber receives it. The error is measured from the camera's current ray, so this
## also compensates any residual view kick just as a player would; aim_toward() and set_aim() are deliberately not used.
func _mouse_centre(c: GoldTownChamber, centre: Vector3) -> void:
	for i in 10:
		var camera: Camera3D = c.get_camera()
		var eye: Vector3 = camera.global_position
		var ray: Vector3 = -camera.global_transform.basis.z
		var wanted: Vector3 = centre - eye
		var wanted_yaw: float = atan2(wanted.x, wanted.z)
		var wanted_pitch: float = atan2(wanted.y, Vector2(wanted.x, wanted.z).length())
		var ray_yaw: float = atan2(ray.x, ray.z)
		var ray_pitch: float = asin(clampf(ray.y, -1.0, 1.0))
		var dy: float = wrapf(wanted_yaw - ray_yaw, -PI, PI)
		var dp: float = wanted_pitch - ray_pitch
		if absf(dy) < 0.00002 and absf(dp) < 0.00002:
			break
		c.look(Vector2(-dy / Ep2GatlingPost.AIM_SENS, -dp / Ep2GatlingPost.AIM_SENS))
		c.step(1.0 / 60.0)


func _capture(c: GoldTownChamber, label: String) -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("capture="):
			var out: String = arg.trim_prefix("capture=")
			DirAccess.make_dir_recursive_absolute(out)
			for frame in 3: await RenderingServer.frame_post_draw
			c.get_camera().get_viewport().get_texture().get_image().save_png(out.path_join(label + ".png"))


## Every firearm in his hands holes the billboard through the player's own shoot(), from the Gatling's stand.
func _hand_guns(c: GoldTownChamber, g: Ep2GatlingPost, board_index: int) -> void:
	var target: Dictionary = g.targets[board_index]
	var board: Node3D = target["node"]
	var spread_state: int = g._rng.state           # the plate checks below run on the same scatter with or without this section
	var held: String = c.armory.equipped           # the crank's view kick comes from the gun he carries
	c._dismount()
	c._player_pos = g.stand_position() + Vector3(0.0, 0.0, 1.5)
	for hole in target["holes"]: hole.visible = false      # a clean board, so the picture shows these rounds only
	target["hits"] = 0
	target["wear"] = 0
	(target["material"] as ShaderMaterial).set_shader_parameter("damage", 0.0)
	for id in [Ep2ArmoryState.WIN, Ep2ArmoryState.REM, Ep2ArmoryState.BUFF, Ep2ArmoryState.SHOT, Ep2ArmoryState.TOMMY, Ep2ArmoryState.BORCH]:
		c.armory.acquire(id)
		check("%s is in his hands" % id, c.armory.equipped == id or c.select_weapon(id))
		_run(c, 2.0)
		var before: int = int(target["hits"])
		var d: Vector3 = board.global_position + Vector3(0.6, 0.6, 0.0) - c.get_camera().global_position
		c._look_yaw = atan2(d.x, d.z)
		c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
		c.step(1.0 / 60.0)
		var fired: bool = c.shoot()
		c.step(1.0 / 60.0)
		check("%s holes the billboard" % id, fired and int(target["hits"]) == before + 1, "fired %s, hits %d -> %d" % [fired, before, target["hits"]])
		if id == Ep2ArmoryState.WIN:
			_run(c, 2.0)                                     # the dust clears off the hole
			c._look_yaw += 0.16                              # turn the crosshair off the hole for the picture
			c.step(1.0 / 60.0)
			await _capture(c, "rifle_holes")
	var eye: Vector3 = c.get_camera().global_position
	for i in 12:                                           # a few magazines' worth, spread over the paper
		g.gunshot(eye, (board.to_global(Vector3(-1.5 + (i % 4), -1.0 + (i / 4), 0.0)) - eye).normalized(), INF)
	check("hand guns alone shred the billboard", target["damage_state"] == "shredded", str(target["damage_state"]))
	await _capture(c, "rifle_shredded")
	var rung_kinds: Array[String] = []
	for i in g.targets.size():
		var kind: String = str(g.targets[i]["kind"])
		if kind == "billboard": continue
		var centre: Vector3 = _plate_centre(g, i) if kind == "plate" else (g.targets[i]["node"] as Node3D).global_transform * Ep2GatlingPost.BALE_TARGET
		if int(g._trace(eye, (centre - eye).normalized()).get("index", -1)) != i: continue      # another target stands in front
		c.select_weapon(Ep2ArmoryState.WIN)
		c.get_gun().rounds = c.get_gun().capacity         # fixture reset
		_run(c, 2.0)
		var d: Vector3 = centre - c.get_camera().global_position
		c._look_yaw = atan2(d.x, d.z)
		c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
		c.step(1.0 / 60.0)
		var had: int = int(g.targets[i]["hits"])
		var fired: bool = c.shoot()
		c.step(1.0 / 60.0)
		check("rifle round through shoot() takes %s %d" % [kind, i], fired and int(g.targets[i]["hits"]) == had + 1, "fired %s" % fired)
		if kind == "plate":
			check("plate %d swings from the rifle" % i, absf(float(g.targets[i]["ang"])) > 0.0)
		rung_kinds.append(kind)
	check("rifle reached plates and a bale", rung_kinds.count("plate") >= 4 and rung_kinds.has("bale"), str(rung_kinds))
	_run(c, 3.0)                                            # the plates settle before the crank's own checks
	var to: Vector3 = (board.global_position - eye).normalized()
	check("a nearer wall or body stops a hand-gun round", not g.gunshot(eye, to, 5.0))
	c.select_weapon(held)
	_run(c, 2.0)
	c._player_pos = g.stand_position()             # back on the crank for the plates
	c._mount()
	c.step(1.0 / 60.0)
	g._rng.state = spread_state


func _finish() -> void:
	if failures == 0:
		print("EP2_GATLING_HITS: ALL PASS")
	else:
		print("EP2_GATLING_HITS: %d FAILURE(S)" % failures)
	get_tree().quit(failures)


func _ready() -> void:
	print("-- THE COLT GATLING: the player's crosshair must hit")
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var g: Ep2GatlingPost = c.get_gatling()
	check("the real Armory yard has the streamed Gatling and all of its plates", g != null and g.plate_count() == Ep2GoldTown.GATLING_PLATES.size())
	if g == null:
		c.queue_free()
		await get_tree().process_frame
		_finish()
		return
	c._advance_to(GoldTownChamber.Beat.ARMORY)
	c._player_pos = g.stand_position()
	c._mount()
	c.step(1.0 / 60.0)
	check("Lil Blunt is at the crank in the real mounted mode", c.is_mounted())
	if not c.is_mounted():
		c.queue_free()
		await get_tree().process_frame
		_finish()
		return
	# The large official billboard is tested first; reset ammunition only in this test so every old plate is proved afterwards.
	var board_index: int = -1
	for i in g.targets.size():
		if str(g.targets[i]["kind"]) == "billboard": board_index = i
	check("official billboard exists in the real yard", board_index >= 0)
	if board_index >= 0:
		var target: Dictionary = g.targets[board_index]
		var board: Node3D = target["node"]
		var size: Vector2 = target["size"]
		var texture: Texture2D = target["material"].get_shader_parameter("poster")
		check("billboard reuses the one official texture", texture.resource_path.ends_with("poster_jack_hammer.png"))
		var aim_points: Array[Vector3] = [board.global_position]
		for x in [-size.x * 0.5, size.x * 0.5]:
			for y in [-size.y * 0.5, size.y * 0.5]: aim_points.append(board.to_global(Vector3(x, y, 0)))
		for point in aim_points:
			var d: Vector3 = point - g.eye_position()
			var pitch: float = atan2(d.y, Vector2(d.x, d.z).length())
			check("billboard centre/corner is inside yaw and pitch arc " + str(point), _inside_arc(g, point) and pitch >= g.PITCH_MIN and pitch <= g.PITCH_MAX)
		_mouse_centre(c, board.global_position)
		var camera: Camera3D = c.get_camera()
		var trace: Dictionary = g._trace(camera.global_position, -camera.global_transform.basis.z)
		check("billboard centre clears the plates and bore-axis bale", int(trace.get("index", -1)) == board_index)
		var edge: Vector3 = board.to_global(Vector3(1.8, 1.8, 0))
		check("rectangle accepts hits far outside the old plate disc", int(g._trace(camera.global_position, (edge - camera.global_position).normalized()).get("index", -1)) == board_index)
		var miss: Vector3 = board.to_global(Vector3(2.2, 0, 0))
		check("rectangle rejects rounds beyond its edge", int(g._trace(camera.global_position, (miss - camera.global_position).normalized()).get("index", -1)) != board_index)
		var axf: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Armory"))
		check("billboard is behind every plate and bale, with bottom above lane", Ep2GoldTown.GATLING_BILLBOARD.x > 36.0 and board.global_position.y - size.y * 0.5 >= 1.4)
		var posts_clear: bool = true
		for x in [-2.0, 2.0]:
			var foot: Vector3 = board.to_global(Vector3(x, -board.global_position.y, -0.08))
			if (axf.affine_inverse() * foot).x < 36.0: posts_clear = false
		check("new support collision stays beyond stand-to-plates corridor", posts_clear)
		var nodes_before: int = board.get_child_count()
		await _capture(c, "gatling_clean")
		var signalled: Array[int] = [0]
		g.billboard_hit.connect(func(_index: int) -> void: signalled[0] += 1)
		g.rounds = g.DRUM
		for frame in 1200:
			if frame % 18 == 0 and g.rounds > 0:
				_mouse_centre(c, board.global_position)
				c.shoot()
			c.step(1.0 / 60.0)
			if frame == 300: await _capture(c, "gatling_burst")
		_run(c, 1.5)
		check("mounted player empties a finite drum into the official billboard", g.rounds == 0 and g.billboard_hits >= 90)
		var holes: int = 0
		for hole in target["holes"]:
			if hole.visible: holes += 1
		check("hits leave pooled visible holes and emit feedback", holes > 0 and signalled[0] == g.billboard_hits)
		check("canvas advances to shredded after enough actual rounds", target["damage_state"] == "shredded" and float(target["material"].get_shader_parameter("damage")) > 0.0)
		check("full drum allocates no new billboard nodes", board.get_child_count() == nodes_before and target["holes"].size() == 200)
		await _capture(c, "gatling_shredded")
		g.rounds = g.DRUM  # fixture reset, never a gameplay refill
		await _hand_guns(c, g, board_index)
	var in_arc: int = 0
	var rung: int = 0
	for i in g.targets.size():
		var t: Dictionary = g.targets[i]
		if str(t["kind"]) != "plate":
			continue
		var centre: Vector3 = _plate_centre(g, i)
		if not _inside_arc(g, centre):
			print("  [SKIP] plate ", i, " is outside the gun's clamped arc")
			continue
		in_arc += 1
		_mouse_centre(c, centre)
		var camera: Camera3D = c.get_camera()
		var sight_hit: Dictionary = g._trace(camera.global_position, -camera.global_transform.basis.z)
		check("plate %d is under the PLAYER'S camera crosshair before the burst" % i, int(sight_hit.get("index", -1)) == i,
			str(sight_hit))
		var shots0: int = g.shots_fired
		var accepted: bool = false
		# Hold the trigger through several ordinary clicks: about fifteen rounds, then let the burst and the crank finish.
		for frame in 150:
			if frame < 90 and frame % 18 == 0:
				accepted = c.shoot() or accepted
			c.step(1.0 / 60.0)
		_run(c, 1.0)
		check("plate %d received a real burst through shoot()" % i, accepted and g.shots_fired > shots0,
			"%d rounds" % (g.shots_fired - shots0))
		var hits: int = int((g.targets[i] as Dictionary)["hits"])
		check("plate %d inside the arc rings from the mounted player's rounds" % i, hits > 0, "%d hits" % hits)
		if hits > 0:
			rung += 1
	check("every plate inside the gun's arc was hit", in_arc > 0 and rung == in_arc, "%d / %d plates" % [rung, in_arc])
	c.look(Vector2(-10000.0, 0.0))
	check("mounted mouse look still cannot traverse outside the gun's arc", absf(g.aim_yaw - g.heading) <= Ep2GatlingPost.ARC_YAW + 1e-4)
	c.queue_free()
	await get_tree().process_frame
	_finish()
