extends Node
## FIX THE SHIT F8 proof: the road from Logan's mark up the overlook and along the ridge to the last overlook, HUD hidden. Stills at
## image4's exact view (the overlook top), the trail head, the climb and three ridge points; with `fly=1` also a frame every metre / two
## (lake room, then the ridge room) for an MP4:
##   xvfb-run -a godot --rendering-driver opengl3 --rendering-method gl_compatibility --path . res://tools/ep2_shots/ridge_road_flythrough.tscn -- out=<dir> fly=1
##   ffmpeg -framerate 24 -i <dir>/fly_%04d.jpg -c:v libx264 -pix_fmt yuv420p <dir>/ridge_road.mp4
var out := ""
var vp: SubViewport
var fly := false
var frame := 0
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a == "fly=1": fly = true
	DirAccess.make_dir_recursive_absolute(out)
	vp = SubViewport.new(); vp.size = Vector2i(1280, 720); vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var lake = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
	vp.add_child(lake)
	lake.setup(0, [], 0)
	lake.set_physics_process(false)
	lake.set_process(false)
	for i in 20: await get_tree().process_frame
	for v in [[Vector3(-8.0, 6.0, 60.0), 0.0, -0.02, "lake_image4_view"], [Vector3(-7.6, 0.0, 6.0), 0.0, -0.08, "lake_trailhead"], [Vector3(-7.8, 0.0, 35.0), 0.0, -0.1, "lake_climb"]]:
		lake._player_pos = v[0]
		if (v[0] as Vector3).y == 0.0: lake._player_pos.y = Ep2LakeLandform.path_height((v[0] as Vector3).z)
		lake._look_yaw = v[1]; lake._look_pitch = v[2]
		lake._update_camera(0); lake._sync_visuals()
		if lake.get("_hud"): lake._hud.visible = false
		for i in 8: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_jpg(out.path_join("%s.jpg" % v[3]), 0.85)
		print("SHOT ", v[3])
	if fly:
		var z: float = Ep2LakeShorePath.Z_FROM
		while z < LogansLakeChamber.WALK_ON_Z:
			lake._player_pos = Vector3(Ep2LakeShorePath.center_x(z), Ep2LakeShorePath.ground_y(z), z)
			var ah: float = minf(z + 6.0, 70.0)
			lake._look_yaw = atan2(Ep2LakeShorePath.center_x(ah) - Ep2LakeShorePath.center_x(z), ah - z)
			lake._look_pitch = -0.06
			lake._update_camera(0); lake._sync_visuals()
			if lake.get("_hud"): lake._hud.visible = false
			await _frame()
			z += 0.8
	lake.queue_free()
	var r = load("res://src/episode2/chamber/river_cover.tscn").instantiate()
	vp.add_child(r)
	r.setup(0, [], 0)
	r.set_physics_process(false)
	r.set_process(false)
	if r._hud: r._hud.visible = false
	for i in 30: await get_tree().process_frame
	var secs: Array = r._ridge_sections
	print("SECTIONS ", secs.size(), " last s ", secs[-1][2])
	for s_m in [0.0, 6.0, 20.0, 45.0, 90.0, 150.0, 240.0, 330.0]:
		var best = secs[0]
		for sec in secs:
			if absf(float(sec[2]) - s_m) < absf(float(best[2]) - s_m): best = sec
		var c: Vector3 = best[0]
		var ahead = secs[mini(secs.find(best) + 4, secs.size() - 1)][0]
		r._player_pos = c
		r._ground_y = c.y
		var d: Vector3 = ahead - c
		r._look_yaw = atan2(d.x, d.z); r._look_pitch = -0.12
		r._update_camera(0); r._sync_visuals()
		if r._hud: r._hud.visible = false
		for i in 8: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_jpg(out.path_join("ridge_s%03d.jpg" % int(s_m)), 0.85)
		print("SHOT s=", s_m, " at ", c)
	if fly:
		var secs2: Array = r._ridge_sections
		for i in secs2.size() - 4:
			var c2: Vector3 = secs2[i][0]
			var a2: Vector3 = secs2[i + 3][0]
			r._player_pos = c2; r._ground_y = c2.y
			r._look_yaw = atan2(a2.x - c2.x, a2.z - c2.z); r._look_pitch = -0.08
			r._update_camera(0); r._sync_visuals()
			if r._hud: r._hud.visible = false
			await _frame()
	get_tree().quit()


func _frame() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	img.resize(960, 540)
	img.save_jpg(out.path_join("fly_%04d.jpg" % frame), 0.8)
	frame += 1
