extends "res://tests/ep2_town_law_test.gd"
## Lil Blunt shoots the GoldMine train from the riverbank, through the real chamber, camera, rifle and HUD.
##   xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 --path . res://tools/ep2_shots/train_fine_shot.tscn -- out=<dir>


func _ready() -> void:
	var out := ".farm/trainfine"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	GameManager.token_purse = {"eth": 30, "btc": 4, "sol": 2}
	var c: GoldTownChamber = _fresh()
	c._player_pos = Vector3(9.0, 0.0, 1494.0)
	var life: Ep2TownLife = c._visuals.find_child("TownLife", true, false)
	life._wait = 0.0
	life._process(0.01)
	life._train_x = 6.0
	life._process(0.01)
	for i in 6:
		_run(c, 0.1)
		await get_tree().process_frame
	var fired: bool = _fire_at(c, life._train.to_global(Vector3(10.1, 2.4, 0.0)))
	c.step(1.0 / 60.0)
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/fine.png")
	print("TRAIN_FINE_SHOT fired=%s hits=%d purse=%s '%s'" % [fired, life._train.hits, GameManager.purse_btc_balance(), c._hud.toast_text])
	get_tree().quit()
