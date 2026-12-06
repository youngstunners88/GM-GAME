extends "res://tools/ep2_shots/pick_grip_shot.gd"
## The four-cut pick combo from his eye (2026-12-06: overhead, diagonal, flat sweep, backhand), every cut frame by frame.
##   xvfb-run -a godot --rendering-driver opengl3 --path . res://tools/ep2_shots/pick_combo_shot.tscn -- out=<dir>
func _ready() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(640, 360)
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	_c = TOWN.instantiate()
	_vp.add_child(_c)
	_c.setup(0, [], 0)
	await get_tree().process_frame
	_c.set_process(false)
	_c.set_physics_process(false)
	_c.skip_armory_intro()
	_c._player_pos = Ep2GoldTown.local_to_world("Bldg_Armory", Vector3(4.0, 0.0, 9.0))
	_c._look_yaw = PI
	_c._look_pitch = -0.04
	_c.select_weapon(Ep2ArmoryState.PICK)
	_step(0.8)
	await _grab("hold")
	var vm = _c.get_viewmodel()
	for cut in 4:
		_c.shoot()
		for i in 8:
			for f in 4:
				_c.step(1.0 / 60.0)
			await _grab("c%d_%s_%02d" % [cut, vm.PICK_SWINGS[vm.pick_combo]["name"], i])
		while vm._pick_swing > 0.0:
			_c.step(1.0 / 60.0)
	print("PICK_COMBO_SHOT done ", _out)
	get_tree().quit()
