extends Node
## FIX THE SHIT 4 J2 capture: the hideout's EXIT beat played for real until Inferno stands on his near mark, seen from the
## near bank the way the founder saw it (images/j02_inferno_in_fire_pot.png): the lava in front, the exit door left, Inferno and
## the bank brazier ahead. Two frames: on his mark (the warning), and mid-hop.
##   xvfb-run -a ... --rendering-method gl_compatibility --path . res://tools/ep2_shots/fire_bowl_shot.tscn -- out=<dir>
func _ready() -> void:
	var out := ".farm/fire_bowl"
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=", true, 1)
		if kv.size() == 2 and kv[0] == "out": out = kv[1]
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().process_frame
	var root: Ep2SessionRoot = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(root)
	root.set_process(false)
	root.configure([{"chamber": "smelting_facility", "chamber_z": 5.0}], false)
	root.armory = Ep2ArmoryState.post_hideout()
	var hf: SmeltingFacilityChamber = load("res://src/episode2/chamber/smelting_facility.tscn").instantiate()
	hf.intro_film = false
	root.add_child(hf)
	root._active = hf
	root._wire_chamber(hf)
	hf.setup(0, [], 0)
	hf.set_physics_process(false)
	await get_tree().process_frame
	hf._on_video_film_finished()
	hf._enter_fps()
	var eye := Vector3(1.4, 0.0, 5.2)
	hf._player_pos = eye
	hf._bull.position = SmeltingFacilityChamber.BULL_REST
	hf._beat = SmeltingFacilityChamber.Beat.EXIT
	hf._on_beat_entered(SmeltingFacilityChamber.Beat.EXIT)
	var shot_mark := false
	for i in 60 * 30:
		hf.step(1.0 / 60.0)
		hf._player_pos = eye
		var d: Vector3 = hf._bull.position - eye
		hf._look_yaw = atan2(d.x, d.z)
		hf._look_pitch = -0.08
		var p: Vector3 = hf._bull.position
		var at_mark: bool = p.z > SmeltingFacilityChamber.CHANNEL_Z - SmeltingFacilityChamber.LAVA_HALF - 1.4 and not hf._bull.is_hopping()
		if (at_mark and not shot_mark and i > 30) or (hf._bull.is_hopping() and shot_mark):
			for _k in 3:
				hf.step(1.0 / 60.0)
				hf._player_pos = eye
				await get_tree().process_frame
			var name := "mark" if not shot_mark else "hop"
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])
			print("SHOT %s/%s.png bull %s" % [out, name, hf._bull.position])
			if shot_mark: break
			shot_mark = true
		if i % 4 == 0: await get_tree().process_frame
	get_tree().quit()
