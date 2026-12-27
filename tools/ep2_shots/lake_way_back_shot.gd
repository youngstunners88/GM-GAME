extends Node
## The same places around the lake's end of the trail, looking back toward Dude's and ahead to the water, riding in and riding out again:
## the ground, the hills, the light and the trees must be the same both ways.
##   godot --rendering-method gl_compatibility --fixed-fps 60 --path . res://tools/ep2_shots/lake_way_back_shot.tscn -- out=<dir> case=<ride|resumed>
## The render loop is off between shots (needs --fixed-fps; this scene has no GPU particles).
var out: String = ".farm/lake_way_back"
var kind: String = "ride"
var vp: SubViewport
var s: Ep2SessionRoot


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("case="): kind = a.substr(5)
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	vp = SubViewport.new()
	vp.size = Vector2i(960, 540)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	s = Ep2SessionRoot.new()
	vp.add_child(s)
	s.configure(Episode2Tracks.LEGS, false)
	if kind == "resumed":
		await _resumed()
	else:
		await _ride()
	print("LAKE_WAY_BACK done")
	get_tree().quit()


func _ride() -> void:
	Ep2Playtest.grant(s.armory, Ep2Playtest.PRESET)
	s._segment = 0
	s._chain_id = "lake_trail"
	s._enter_chamber()
	var trail: LakeTrailChamber = s.get_active()
	for i in 6000:
		await get_tree().process_frame
		_quiet(trail)
		if s.is_prebuilt("logans_lake") and trail.lake_preview_done(): break
	for d in [320.0, 120.0, 12.0]:
		trail._place_at_distance(trail.get_route_length() - d)
		await _pair("in_%03d" % int(d), trail._travel_yaw)
	for i in 3600:
		_quiet(trail)
		trail._look_yaw = trail._travel_yaw
		trail.set_move_input(Vector2(0, 1), true)
		await get_tree().process_frame
		if s.get_active() is LogansLakeChamber: break
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	if lake == null:
		print("never reached the lake ", trail.get_route_distance())
		return
	lake.set_move_input(Vector2.ZERO, false)
	for i in 400: await get_tree().process_frame
	var at: Vector3 = lake._player_pos
	await _pair("lake", 0.1)
	lake._staged = true
	lake.after_day88 = true
	lake._advance_to(LogansLakeChamber.Beat.ROAD)
	lake._player_pos = at + Vector3(0, 0, 6)
	await _pair("lake_after", 0.1)
	_out_again(lake)
	await _way_out()


func _resumed() -> void:
	s.start_playtest(Ep2Playtest.AUCTION)
	var lake: LogansLakeChamber = s.get_active()
	for i in 240: await get_tree().process_frame
	lake._player_pos = Vector3(LogansLakeChamber.SPAWN.x, 0, LogansLakeChamber.SPAWN.z + 6.0)
	await _pair("lake_first", 0.1)
	for i in 4000:
		await get_tree().process_frame
		if s.is_prebuilt("lake_trail"): break
	for i in 300: await get_tree().process_frame
	await _pair("lake_after", 0.1)
	print("TRAIL BEHIND resumed: ", lake.has_trail_behind())
	_out_again(lake)
	await _way_out()


func _out_again(lake: LogansLakeChamber) -> void:
	lake._player_pos = Vector3(LogansLakeChamber.SPAWN.x, 0, LogansLakeChamber.SPAWN.z + 1.0)


func _way_out() -> void:
	for i in 1500:
		var room: Node = s.get_active()
		if room is LakeTrailChamber: break
		room._look_yaw = PI + 0.1
		room.set_move_input(Vector2(0, 1), true)
		await get_tree().process_frame
	var trail: LakeTrailChamber = s.get_active() as LakeTrailChamber
	if trail == null:
		print("never got back onto the trail")
		return
	trail.set_move_input(Vector2.ZERO, false)
	for d in [12.0, 120.0, 320.0]:
		trail._place_at_distance(trail.get_route_length() - d)
		await _pair("out_%03d" % int(d), trail._travel_yaw)


func _quiet(trail: LakeTrailChamber) -> void:
	trail._invuln = 5.0
	for b in trail._bandits: b["state"] = "dead"


func _pair(label: String, ahead: float) -> void:
	var room: Node = s.get_active()
	var e: Environment = vp.find_world_3d().environment
	print("LIGHT %s own=%s exposure=%.3f white=%.2f glow=%s adjust=%s ambient=%.2f fog=%.5f sky=%s x%.2f sun=%.2f %s post=%s" % [label, e == room._env_node.environment, e.tonemap_exposure,
		e.tonemap_white, e.glow_enabled, e.adjustment_enabled, e.ambient_light_energy, e.fog_density, (e.sky.sky_material as ProceduralSkyMaterial).sky_top_color,
		(e.sky.sky_material as ProceduralSkyMaterial).sky_energy_multiplier, room._sun.light_energy, room._sun.light_color, vp.use_hdr_2d])
	for side in [["dude", PI], ["lake", 0.0]]:
		for i in 12:
			room._look_yaw = ahead + float(side[1])
			room._look_pitch = 0.0
			if i == 6: RenderingServer.render_loop_enabled = true
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, label, side[0]], 0.9)
		RenderingServer.render_loop_enabled = false
