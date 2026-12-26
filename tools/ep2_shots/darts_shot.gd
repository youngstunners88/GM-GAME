extends Node
## The saloon's BONDS dart board in the real town chamber: from the room, the purchase, the line, a throw and the pull, wide and portrait.
##   godot --rendering-driver opengl3 --path . res://tools/ep2_shots/darts_shot.tscn -- out=<dir>
var c: GoldTownChamber
var vp: SubViewport
var out := ".farm/darts"
const DT := 1.0 / 60.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	vp = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	GameManager.reset_session()
	GameManager.purse_add("btc", 1)
	c = load("res://src/episode2/chamber/gold_town.tscn").instantiate() as GoldTownChamber
	vp.add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	await get_tree().process_frame
	_stand(Vector3(-0.5, 0, -3.2), Vector3(5.8, 1.5, -5.0))
	await _shot("room")
	_stand(GoldTownChamber.BAR_SPOT, GoldTownChamber.DARTS_BAR_AT + Vector3(0, 0.1, -0.2))
	await _shot("bar_offer")
	c.start_rig()
	for i in 6:
		_run(0.55)
		await _shot("bar_%d" % i)
	_run(5.0)
	var d: Ep2SaloonDarts = c.get_darts()
	_stand(Vector3(3.2, 0, -5.0), Vector3(5.8, 1.6, -5.0))
	await _shot("line_offer")
	c.start_rig()
	_run(1.2)
	await _shot("aim")
	vp.size = Vector2i(540, 960)
	_run(0.05)
	await _shot("aim_portrait")
	vp.size = Vector2i(1280, 720)
	d._aim = Vector2(0.02, 0.09)
	c.shoot()
	_run(0.42)
	await _shot("draw_short")
	_run(0.42)
	await _shot("draw_true")
	c.release_trigger()
	_run(0.25)
	await _shot("fly")
	_run(0.7)
	await _shot("hit_1")
	d._aim = Vector2(-0.06, -0.04)
	c.shoot()
	_run(1.15)
	await _shot("draw_far")
	c.release_trigger()
	_run(1.2)
	d._aim = Vector2.ZERO
	c.shoot()
	_run(0.85)
	c.release_trigger()
	_run(1.3)
	await _shot("three")
	_run(2.4)
	await _shot("pull")
	print("DARTS_SHOT_DONE")
	get_tree().quit()


func _run(s: float) -> void:
	for i in int(s / DT):
		c.step(DT)


func _stand(ground: Vector3, focus: Vector3) -> void:
	var g: Vector3 = Ep2GoldTown.local_to_world("Bldg_Saloon", ground)
	var f: Vector3 = Ep2GoldTown.local_to_world("Bldg_Saloon", focus)
	c._player_pos = Vector3(g.x, c._player_pos.y, g.z)
	var v: Vector3 = f - (c._player_pos + Vector3(0, c.eye_height, 0))
	c._look_yaw = atan2(v.x, v.z)
	c._look_pitch = atan2(v.y, Vector2(v.x, v.z).length())
	_run(0.5)


func _shot(label: String) -> void:
	for f in 3:
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, label], 0.88)
