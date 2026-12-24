extends Node
## Lil Blunt's whiskey at the bar from his own eye, through the whole drink: low, on the way up, at his lips, tipped, coming down.
##   godot --rendering-driver opengl3 --path . res://tools/ep2_shots/glass_hand_shot.tscn -- out=<dir>
func _ready() -> void:
	var out := ".farm/glass"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	GameManager.reset_session()
	var c := load("res://src/episode2/chamber/gold_town.tscn").instantiate() as GoldTownChamber
	vp.add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	await get_tree().process_frame
	c.skip_armory_intro()
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Saloon", GoldTownChamber.BAR_SPOT)
	var to: Vector3 = Ep2GoldTown.local_to_world("Bldg_Saloon", GoldTownChamber.DARTS_BAR_AT) - c._player_pos
	c._look_yaw = atan2(to.x, to.z)
	c._look_pitch = -0.12
	for i in 20:
		c.step(1.0 / 60.0)
	c.get_viewmodel().set_shown(false)
	c._build_fp_glass()
	for k in [0.0, 0.12, 0.3, 0.6, 0.85]:
		c._fp_drink_t = GoldTownChamber.FP_DRINK_S * k
		c._tick_drink(0.0001)
		for i in 3:
			await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/glass_%03d.png" % [out, int(k * 100)])
	print("GLASS_SHOT done")
	get_tree().quit()
