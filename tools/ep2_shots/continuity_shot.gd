extends Node
## Two looks at the world's memory, through the real session:
##   case=ridge  from the DAY-88 RIVER sign: the view, then each of Hammer's men on the ridge close up with the pixels he shows and whether
##               the shot line reaches him, then the nearest one shot (before, falling, down);
##   case=horse  he takes Hammer's horse on the trail (Dude's was white) and stands beside it at the lake.
##   godot --rendering-method gl_compatibility --fixed-fps 60 --path . res://tools/ep2_shots/continuity_shot.tscn -- out=<dir> case=<ridge|horse>
var out: String = ".farm/continuity"
var kind: String = "ridge"
var only: String = ""                            # man=<id>: that man alone
var vp: SubViewport
var s: Ep2SessionRoot


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("man="): only = a.substr(4)
		if a.begins_with("case="): kind = a.substr(5)
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	vp = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	s = Ep2SessionRoot.new()
	vp.add_child(s)
	s.configure(Episode2Tracks.LEGS, false)
	Ep2Playtest.grant(s.armory, Ep2Playtest.PRESET)
	s._segment = 0
	if kind == "horse":
		await _horse()
	else:
		await _ridge()
	print("CONTINUITY_SHOT done")
	get_tree().quit()


## A frame first: moved cameras and hidden nodes reach the renderer on the tree's own flush.
func _grab() -> Image:
	await get_tree().process_frame
	RenderingServer.force_draw(false)
	return vp.get_texture().get_image()


func _ridge() -> void:
	s._chain_id = "logans_lake"
	s._enter_chamber()
	var lake: LogansLakeChamber = s.get_active()
	lake.prebuild_requested.emit("river_cover")
	s._drive_prebuild(1.0e9)
	var ridge: RiverCoverChamber = s.ridge_behind_lake()
	for i in 500:
		s.drive_previews()
		if lake.ridge_preview_complete(ridge): break
	lake._advance_to(LogansLakeChamber.Beat.ROAD)
	for i in 30: await get_tree().process_frame
	lake._player_pos = Vector3(-2.5, LogansLakeChamber.path_height(56.0), 58.0)
	lake.armory.select(Ep2ArmoryState.BUFF)
	lake._look_yaw = 0.0
	lake._look_pitch = 0.05
	for i in 60: await get_tree().process_frame
	(await _grab()).save_png(out + "/view.png")
	lake.set_physics_process(false)
	s.set_process(false)
	var cam: Camera3D = vp.get_camera_3d()
	print("CAM ", cam.global_position, " eye ", lake._player_pos + Vector3(0, lake.eye_height, 0), " far ", cam.far)
	var zoom := Camera3D.new()
	zoom.far = cam.far
	zoom.near = 0.5
	zoom.cull_mask = cam.cull_mask
	cam.get_parent().add_child(zoom)
	zoom.global_position = lake._player_pos + Vector3(0, lake.eye_height, 0)
	zoom.current = true
	var best: Dictionary = {}
	vp.size = Vector2i(640, 360)
	for man in ridge._gunmen():
		if only != "" and str(man["id"]) != only: continue
		var folk: Node3D = man["folk"]
		var mid: Vector3 = folk.global_position + Vector3(0, float(man["height"]) * 0.6, 0) - RiverCoverChamber.LAKE_OFFSET
		var d: float = mid.distance_to(zoom.global_position)
		zoom.fov = maxf(1.01, rad_to_deg(5.0 / d))
		zoom.look_at(mid)
		var copy: Node3D = lake._ridge_ahead.find_child(folk.name, true, false)
		if copy == null and lake.has_method("_ridge_copy_of"): copy = lake.call("_ridge_copy_of", folk)
		var a: Image = await _grab()
		if copy != null: copy.visible = false
		var b: Image = await _grab()
		if copy != null: copy.visible = true
		var n: int = 0
		for y in range(0, vp.size.y, 2):
			for x in range(0, vp.size.x, 2):
				var c: Color = a.get_pixel(x, y)
				if absf(c.get_luminance() - b.get_pixel(x, y).get_luminance()) > 0.03: n += 1
		var line: String = "-"
		if ridge.has_method("man_seen_from_lake"):
			var got: Dictionary = ridge.man_seen_from_lake(zoom.global_position + RiverCoverChamber.LAKE_OFFSET, (mid - zoom.global_position).normalized(), lake._lake_ground_there)
			line = "reached" if not got.is_empty() else "covered"
		print("MAN %s %.0f m shows %d px, %s, copy %s" % [man["id"], d, n, line, copy != null])
		a.save_png(out + "/man_%s.png" % str(man["id"]).replace(":", "_"))
		if str(man["id"]) == "ridge:9": best = {"man": man, "mid": mid, "d": d}
	vp.size = Vector2i(1280, 720)
	zoom.look_at(best["mid"])
	zoom.fov = rad_to_deg(12.0 / float(best["d"]))
	(await _grab()).save_png(out + "/shot_0.png")
	var dir: Vector3 = ((best["mid"] as Vector3) - zoom.global_position).normalized()
	lake._look_yaw = atan2(dir.x, dir.z)
	lake._look_pitch = asin(dir.y)
	lake._on_player_shot()
	for k in 3:
		if lake.has_method("_tick_ridge_men"):
			for i in 30: lake.call("_tick_ridge_men", 1.0 / 60.0)
		(await _grab()).save_png(out + "/shot_%d.png" % (k + 1))
	print("SHOT state ", best["man"]["state"])


func _horse() -> void:
	s._chain_id = "lake_trail"
	s._enter_chamber()
	var c: LakeTrailChamber = s.get_active()
	Ep2HorseCoat.ridden = "white"
	if "horse_coat" in c.armory: c.armory.call("take_horse", "white", "dude")
	Ep2HorseCoat.apply(c._horse, "white")
	c.debug_invulnerable = true
	c.prebuild_requested.emit("logans_lake")
	s._drive_prebuild(1.0e9)
	var i: int = 0
	while not bool(c._bandits[i]["rider"]): i += 1
	var b: Dictionary = c._bandits[i]
	var root: Node3D = b["root"]
	root.visible = true
	var spot: Array = c._route_sample(float(b["spec"]["start"]) + 20.0)
	root.position = spot[0]
	root.rotation.y = float(spot[1])
	var horse: Node3D = b["horse"]
	c._hit_creature({"kind": "bandit_horse", "node": horse, "t": 1.0}, horse.global_position + Vector3(2, 1, 0), Vector3.LEFT)
	c._drop_bandit(i, true)
	c._unhorse()
	for k in 120: c.step(1.0 / 60.0)
	var at: Vector2 = c._route_s_lat(c._to_trail(horse.global_position))
	c._route_s = at.x
	c._lane = at.y - 2.6
	c._sync_route_pose(0.0)
	var to: Vector3 = horse.global_position - c.to_global(c._player_pos)
	c._look_yaw = atan2(to.x, to.z)
	c._look_pitch = -0.15
	for k in 10: await get_tree().process_frame
	(await _grab()).save_png(out + "/trail_hammers_horse.png")
	print("MOUNT ", c.start_rig())
	for k in 80: c.step(1.0 / 60.0)
	c._place_at_distance(c._route_total - 25.0)
	for k in 1800:
		if s.get_active() != c: break
		c._look_yaw = c._travel_yaw
		c.set_move_input(Vector2(0, 1), true)
		await get_tree().process_frame
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	if lake == null:
		print("never reached the lake")
		return
	for k in 240:
		lake.set_move_input(Vector2.ZERO, false)
		await get_tree().process_frame
	var h: Vector3 = lake._horse.global_position
	lake._player_pos = h + lake._horse.global_transform.basis.x.normalized() * 3.4
	lake._player_pos.y = lake.terrain_height(lake._player_pos.x, lake._player_pos.z)
	lake._look_yaw = atan2(h.x - lake._player_pos.x, h.z - lake._player_pos.z)
	lake._look_pitch = -0.12
	for k in 4: await get_tree().process_frame
	(await _grab()).save_png(out + "/lake_horse.png")
	print("LAKE horse ", Ep2HorseCoat.coat_of(lake._horse), " wounds ", lake.armory.horse_wounds)
