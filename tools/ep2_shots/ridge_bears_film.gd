extends Node
## The ridge bears as they come at the Shipment, from a free camera on the ridge lip: the far bank wide, one swimmer from where he
## first exists to the crate, one archer through his draw and loose. Numbered frames for a contact sheet.
##   xvfb-run -a -s "-screen 0 960x540x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility \
##       --resolution 960x540 --path . res://tools/ep2_shots/ridge_bears_film.tscn -- out=.farm/ridge_bears/after [parts=wide,swim,archer]
const BOT := preload("res://tests/ep2_ridge_bot.gd")
const DT := 1.0 / 30.0
var _out := ".farm/ridge_bears/after"
var _parts: PackedStringArray = ["wide", "swim", "archer"]
var s: Ep2SessionRoot
var c: RiverCoverChamber
var cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a.begins_with("parts="): _parts = a.substr(6).split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	s = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	s.armory.restore(Ep2ArmoryState.new().snapshot())
	s.start_playtest(Ep2Playtest.RIDGE)
	c = s.get_active() as RiverCoverChamber
	get_viewport().disable_3d = true
	var bot = BOT.new()
	var t := 0.0
	while t < 120.0 and not c.is_launched():
		bot.step(c, DT)
		await _step()
		t += DT
	c.set_move_input(Vector2.ZERO)
	cam = Camera3D.new()
	cam.far = 600.0
	add_child(cam)
	var eye: Vector3 = RiverCoverChamber.OVERLOOKS[0] + Vector3(1.2, 1.7, 0)
	if "wide" in _parts:
		for i in 3:
			for k in 45: await _step()
			var at: Vector3 = c.river_point(c.crate_s() + 26.0)
			await _shot("wide_%02d" % i, eye, at + Vector3(4, 1, 0), 52.0)
	if "gates" in _parts:
		# the river from each overlook, up and down it: the wood never hides the channel; and what the wood costs
		for g in 3:
			var o: Vector3 = RiverCoverChamber.OVERLOOKS[g] + Vector3(1.6, 1.7, 0)
			var s0: float = c.river_s_of(Vector2(o.x + 25.0, o.z))
			for k in 2:
				await _shot("gate%d_%d" % [g, k], o, c.river_point(s0 + (-18.0 if k == 0 else 32.0)), 62.0)
				print("  gate %d view %d: %d draws, %d primitives" % [g, k, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
		var us: int = Time.get_ticks_usec()
		for i in 20: c._wood.hide_spot(60.0 + 8.0 * float(i), -1.0, eye)
		print("  hide_spot %.2f ms" % (float(Time.get_ticks_usec() - us) / 20000.0))
	if "stir" in _parts:
		# the player's own view of the wood while someone is in it and nobody can be seen: two frames apart, to difference
		var l: Dictionary = await _find(func(x: Dictionary) -> bool: return str(x.get("go", "")) == "lurk" and float(x["side"]) < 0.0)
		for k in 45: await _step()
		var at2: Vector3 = (l["actor"] as Node3D).global_position + Vector3(0, 4, 0)
		for i in 6:
			await _shot("stir_%02d" % i, eye, at2, 45.0)
			for k in 3: await _step()
	if "swim" in _parts:
		var b: Dictionary = await _find(func(x: Dictionary) -> bool: return str(x["state"]) != "archer" and not bool(x["ridge"]))
		for i in 26:
			if b.is_empty() or not is_instance_valid(b["actor"]): break
			var p: Vector3 = (b["actor"] as Node3D).global_position
			await _shot("swim_%02d" % i, eye, p + Vector3(0, 1.0, 0), 13.0)
			print("  swim %02d %s pos %s" % [i, b["state"], p])
			for k in 18: await _step()
	if "archer" in _parts:
		var b2: Dictionary = await _find(func(x: Dictionary) -> bool: return str(x["state"]) == "archer" and float(x["draw"]) >= 0.0)
		for i in 14:
			if b2.is_empty() or not is_instance_valid(b2["actor"]): break
			var p2: Vector3 = (b2["actor"] as Node3D).global_position + Vector3(0, 1.2, 0)
			await _shot("archer_%02d" % i, p2 + (eye - p2).normalized().rotated(Vector3.UP, 0.75) * 7.0, p2, 32.0)
			for k in 5: await _step()
	print("RIDGE_BEARS_FILM done ", _out)
	get_tree().quit()


func _find(ok: Callable) -> Dictionary:
	for i in 30 * 90:
		for b in c.get_bears():
			if str(b["state"]) != "dead" and ok.call(b): return b
		await _step()
	return {}


func _shot(label: String, from: Vector3, at: Vector3, fov: float) -> void:
	cam.global_position = from
	cam.look_at(at)
	cam.fov = fov
	cam.current = true
	get_viewport().disable_3d = false
	await get_tree().process_frame
	cam.current = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, label], 0.88)
	get_viewport().disable_3d = true


func _step() -> void:
	c.set_physics_process(false)
	c._health = 3
	s.step(DT)
	s.world_routes.tick(s, DT)
	await get_tree().process_frame
