extends Node
## The walk up to Dude's stable: how much tree shadow lies on the same ground spots from far off and from close by.
## For every station it draws the view with and without the sun's shadows, and prints the darkness of each fixed ground spot by distance.
##   xvfb-run -a -s "-screen 0 1280x720x24" <godot> --rendering-method gl_compatibility --fixed-fps 30 --resolution 960x540 --path . \
##       res://tools/ep2_shots/shadow_walk_probe.tscn -- out=.farm/shadow/before [steps=8] [set=directional_shadow_max_distance:160]
## room=<chain id> at=<z or route metre>,... draws another outdoor room instead, once as it is and once with `set`, with the draw cost of each.
const DT := 1.0 / 30.0
var _out := ".farm/shadow/walk"
var _set := {}
var _from := Vector2(-6.0, 1345.0)
var _to := Vector2(-10.0, 1262.0)
var _steps := 12
var _room := ""
var _no_crowns := false      # crowns=0: the forest's crowns throw no shadow in the `set` picture
var _at: Array = []
var _s: Ep2SessionRoot


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a == "crowns=0": _no_crowns = true
		elif a.begins_with("room="): _room = a.substr(5)
		elif a.begins_with("at="): _at = Array(a.substr(3).split(",", false)).map(func(v): return float(v))
		elif a.begins_with("steps="): _steps = int(a.substr(6))
		elif a.begins_with("set="):
			for kv in a.substr(4).split(",", false): _set[kv.get_slice(":", 0)] = str_to_var(kv.get_slice(":", 1))
	DirAccess.make_dir_recursive_absolute(_out)
	_s = Ep2SessionRoot.new()
	add_child(_s)
	_s.set_process(false)
	_s.configure(Episode2Tracks.LEGS, true)
	_s.armory.restore(Ep2ArmoryState.new().snapshot())
	if _room == "":
		_s.start_playtest(Ep2Playtest.PRESET)
	else:
		Ep2Playtest.grant(_s.armory)
		_s._segment = 0
		_s._chain_id = _room
		_s._enter_chamber()
	await _frames(60)
	var room := _s.get_active()
	var sun: DirectionalLight3D = room.get("_sun")
	if _room == "":
		for k in _set: sun.set(k, _set[k])
	print("SUN max %.0f mode %d splits %.3f %.3f %.3f blend %s bias %.3f normal %.2f fade %.2f atlas %s" % [sun.directional_shadow_max_distance, sun.directional_shadow_mode,
		sun.directional_shadow_split_1, sun.directional_shadow_split_2, sun.directional_shadow_split_3, sun.directional_shadow_blend_splits, sun.shadow_bias, sun.shadow_normal_bias,
		sun.directional_shadow_fade_start, ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size")])
	for c in get_viewport().find_children("*", "CanvasLayer", true, false): (c as CanvasLayer).visible = false
	_s.process_mode = Node.PROCESS_MODE_DISABLED
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 900.0
	add_child(cam)
	cam.current = true
	if _room != "":
		await _compare(room, sun, cam)
		return
	var rows := []
	for i in _steps:
		var k := float(i) / float(maxi(_steps - 1, 1))
		var p := _from.lerp(_to, k)
		cam.global_position = Vector3(p.x, 1.6, p.y)
		cam.look_at(Vector3(-13.0, 0.5, 1222.0))
		var lit := await _grab()
		print("COST %02d draws %d prims %d" % [i, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		lit.save_png("%s/%02d.png" % [_out, i])
		sun.shadow_opacity = 0.0                # still the shadowed light pass, so the brightness compares
		var bare := await _grab()
		sun.shadow_opacity = 1.0
		for gx in range(-28, 13, 2):
			for gz in range(1252, 1322, 2):
				var g := Vector3(gx, 0.0, gz)
				if cam.is_position_behind(g): continue
				var uv := cam.unproject_position(g) * Vector2(lit.get_size()) / get_viewport().get_visible_rect().size
				if uv.x < 2.0 or uv.y < 2.0 or uv.x > lit.get_width() - 3.0 or uv.y > lit.get_height() - 3.0: continue
				var b := _lum(bare, uv)
				if b > 0.02: rows.append("%d,%d,%d,%.2f,%.3f" % [i, gx, gz, cam.global_position.distance_to(g), 1.0 - _lum(lit, uv) / b])
	var f := FileAccess.open(_out + "/spots.csv", FileAccess.WRITE)
	f.store_string("\n".join(rows))
	f.close()
	print("SHADOW_WALK_DONE ", rows.size())
	get_tree().quit(0)


## Every stop in the room from the player's height, both ways along the route: as the game sets the sun, and with `set` laid over it.
func _compare(room: Node, sun: DirectionalLight3D, cam: Camera3D) -> void:
	var was := {}
	for k in _set: was[k] = sun.get(k)
	for a in _at:
		var eye: Vector3 = room.get("_player_pos") + Vector3(0.0, 1.6, 0.0)
		var yaw: float = room.get("_look_yaw")
		if room.has_method("_route_sample"):
			var at: Array = room.call("_route_sample", a)
			eye = (at[0] as Vector3) + Vector3(0.0, 2.3, 0.0)
			yaw = float(at[1])
		elif room.get("_ride_pts") != null:
			var near := Vector3(0.0, 0.0, INF)
			for q in room.get("_ride_pts"):
				if absf(q.z - a) < absf(near.z - a): near = q
			eye = near + Vector3(0.0, 1.6, 0.0)
			yaw = PI
		else:
			yaw += deg_to_rad(a)
		for back in [0, 1]:
			cam.global_position = eye
			cam.rotation = Vector3(-0.06, yaw + PI * back, 0.0)
			for mode in ["was", "set"]:
				for k in _set: sun.set(k, _set[k] if mode == "set" else was[k])
				if _no_crowns:
					for c in room.find_children("ForestCrowns*", "MultiMeshInstance3D", true, false):
						(c as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if mode == "set" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				var im := await _grab()
				im.save_png("%s/%s_%d_%d_%s.png" % [_out, _room, int(a), back, mode])
				print("COST %s %d back %d %s draws %d prims %d" % [_room, int(a), back, mode, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	print("SHADOW_WALK_DONE")
	get_tree().quit(0)


func _lum(im: Image, at: Vector2) -> float:
	var t := 0.0
	for dx in [-1, 0, 1]: t += im.get_pixel(int(at.x) + dx, int(at.y)).srgb_to_linear().get_luminance()
	return t / 3.0


func _grab() -> Image:
	RenderingServer.render_loop_enabled = true
	for j in 2: await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _frames(n: int) -> void:
	for i in n:
		RenderingServer.render_loop_enabled = i >= n - 2
		_s.get_active().set_physics_process(false)
		_s.step(DT)
		_s.world_routes.tick(_s, DT)
		await get_tree().process_frame
