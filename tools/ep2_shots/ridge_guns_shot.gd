extends "res://tests/ep2_gun_light_test.gd"
## Every weapon he can hold, in the ridge's own light: are the gloves olive on all of them?
##   xvfb-run -a godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 960x540 --path . \
##       res://tools/ep2_shots/ridge_guns_shot.tscn -- out=<dir>
func _ready() -> void:
	var out := ".farm/ridge_guns"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	cam = Camera3D.new()
	cam.fov = Ep2Interlude.FPS_FOV
	add_child(cam)
	var room := RiverCoverChamber.new()
	_fresh("river_cover")
	room._env_node = world
	room._sun = sun
	room._light()
	for id in [Ep2ArmoryState.WIN, Ep2ArmoryState.REM, Ep2ArmoryState.BORCH, Ep2ArmoryState.SHOT, Ep2ArmoryState.TOMMY, Ep2ArmoryState.BUFF, Ep2ArmoryState.PICK]:
		var armory := Ep2ArmoryState.post_hideout()
		armory.owned[id] = true
		armory.equipped = id
		var vm := Ep2Viewmodel.new()
		add_child(vm)
		vm.bind_armory(armory)
		vm.attach(cam)
		vm.set_exposure(0.85)
		vm.set_world_shadows(false)
		vm.set_own_light(Ep2SharedFacts.VM_KEY_ENERGY, sun)
		vm.match_scene(world.environment)
		cam.rotation = Vector3(-0.05, vm._sun_toward_yaw + PI * 1.75, 0.0)
		for i in 50:
			vm.step(1.0 / 60.0, false, false, 0.0)
			if i % 5 == 0: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, id], 0.9)
		print("RIDGE_GUN ", id, " shown ", vm._active_id)
		for n in cam.get_children(): n.free()
		vm.free()
	room.free()
	get_tree().quit()
