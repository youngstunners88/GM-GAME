extends Node3D
## Inferno sets his glass down on the saloon bar: his neck and collar from the right and from behind, at fixed moments of the scene.
##   xvfb-run godot --fixed-fps 60 --rendering-method gl_compatibility --path . res://tools/ep2_shots/inferno_bar_shot.tscn -- out=<dir>
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const VIEWS := {"right": [Vector3(3.2, 2.3, -8.3), Vector3(1.25, 1.9, -8.4)], "behind": [Vector3(3.0, 2.6, -6.6), Vector3(1.25, 1.8, -8.2)]}
const AT := [["mouth", "SWALLOW", 0.5], ["down1", "DOWN", 0.35], ["down2", "DOWN", 0.6], ["down3", "DOWN", 0.8], ["letgo", "LETTING_GO", 0.1]]


func _ready() -> void:
	var out := ".farm/bar"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	GameManager.personal_armory = {}
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	c.skip_armory_intro()
	c._minister_task = ""
	c.get_opponent().position = Ep2GoldTown.DROP_POINT
	c.get_opponent().visible = false
	var bull: Ep2Actor = c.get_bull()
	bull.visible = true
	c._player_pos = _saloon(GoldTownChamber.BAR_SPOT)
	c._advance_to(GoldTownChamber.Beat.DRINKS)
	bull.position = _saloon(Vector3(0.9, 0.0, -6.6))
	c._bull_route([_saloon(Vector3(1.3, 0.0, -7.8))], 1.4)
	var hero: Ep2BullHero = bull.get_node("BullHero")
	var tap: Ep2SpatialTap = Ep2SpatialFit.attach_tap(bull.model)
	var cam := Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	var shot := 0
	var t := 0.0
	while t < 70.0 and shot < AT.size():
		c.step(1.0 / 60.0)
		await get_tree().process_frame
		t += 1.0 / 60.0
		var bar: Ep2BullBar = hero.bar
		if bar == null or Ep2BullBar.Glass.keys()[bar.glass_state] != AT[shot][1] or bar._t < AT[shot][2]:
			continue
		for v in VIEWS:
			cam.global_position = _saloon(VIEWS[v][0])
			cam.look_at(_saloon(VIEWS[v][1]))
			cam.make_current()
			RenderingServer.render_loop_enabled = true
			for f in 3: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, v, AT[shot][0]])
			RenderingServer.render_loop_enabled = false
		_dump(bull.skeleton, tap, "%s/pose_%s.json" % [out, AT[shot][0]])
		print("shot %s lean %.2f" % [AT[shot][0], bar.lean])
		shot += 1
	get_tree().quit(0 if shot == AT.size() else 1)


func _dump(sk: Skeleton3D, tap: Ep2SpatialTap, path: String) -> void:
	var d := {}
	for v in VIEWS:
		var eye := Transform3D(Basis(), _saloon(VIEWS[v][0])).looking_at(_saloon(VIEWS[v][1]))
		d["cam_" + v] = _row(eye)
	for i in sk.get_bone_count():
		d[sk.get_bone_name(i)] = _row(tap.world(i))
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(d))


func _row(x: Transform3D) -> Array:
	return [x.basis.x.x, x.basis.y.x, x.basis.z.x, x.origin.x, x.basis.x.y, x.basis.y.y, x.basis.z.y, x.origin.y, x.basis.x.z, x.basis.y.z, x.basis.z.z, x.origin.z]


func _saloon(p: Vector3) -> Vector3:
	return Ep2GoldTown.local_to_world("Bldg_Saloon", p)
