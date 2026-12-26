extends Node
## Close-ups of everyone who drinks in the saloon: glass at rest, on the way and at the lips, from their right front.
##   xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 --path . res://tools/ep2_shots/drinkers_shot.tscn -- out=<dir> [who=lady,clerk]
var chamber: GoldTownChamber
var vp: SubViewport
var cam: Camera3D
var out := ".farm/drinkers"
var who := ["lady", "clerk", "bald_worker", "grandmother", "grandfather", "oldtimer"]


func _ready() -> void:
	var close := false
	for a in OS.get_cmdline_user_args():
		close = close or a == "close=1"
		if a.begins_with("out="):
			out = a.substr(4)
		if a.begins_with("who="):
			who = Array(a.substr(4).split(","))
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false            # only the photographed frames are drawn (needs --fixed-fps)
	vp = SubViewport.new()
	vp.size = Vector2i(640, 640)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	chamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate() as GoldTownChamber
	vp.add_child(chamber)
	chamber.setup(0, [], 0)
	chamber.set_physics_process(false)
	await get_tree().process_frame
	var crowd: Ep2TownPeople = chamber.get_people()
	for pair in [["lady", 2], ["clerk", 3]]:
		crowd.seat_drinker(crowd.person(pair[0]), int(pair[1]))
	chamber._vm.set_shown(false)
	chamber._hud_layer.hide()
	cam = Camera3D.new()
	cam.fov = 34.0
	vp.add_child(cam)
	for id in who:
		var p: Ep2TownPeople.Person = crowd.person(id)
		var player: AnimationPlayer = p.folk.anim_player()
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var skel: Skeleton3D = p.folk.model.find_children("*", "Skeleton3D", true, false)[0]
		var names: Array = []
		for i in skel.get_bone_count():
			names.append(skel.get_bone_name(i))
		print("DRINKER ", id, " clip=", player.current_animation, " bones=", names)
		player.advance(p.folk.clip_blend + 0.05)
		var clip: Animation = player.get_animation(player.current_animation)
		var mouth: float = float((clip.get_meta("mouth_times", [clip.length * 0.5]) as Array)[0])
		for beat in [["rest", 0.3], ["lift", mouth - 0.3], ["mouth", mouth + 0.25]]:
			player.seek(float(beat[1]), true)
			await get_tree().process_frame
			await get_tree().process_frame
			var g: Transform3D = p.folk.global_transform
			var head: Vector3 = skel.global_transform * skel.get_bone_global_pose(Ep2DrinkPose._find(skel, "Head")).origin
			cam.current = true
			cam.look_at_from_position(head + g.basis.z * 1.25 - g.basis.x * 0.95 + Vector3.UP * 0.12, head + g.basis.z * 0.12 - Vector3.UP * 0.18)
			if close:                                        # the hand round the glass
				var at: Vector3 = (skel.get_node("GlassHold") as Ep2GlassHold).glass.global_position + Vector3.UP * 0.05
				cam.look_at_from_position(at + (g.basis.z * 0.75 + (-g.basis.x if beat[0] != "lift" else g.basis.x) * 0.45 + Vector3.UP * 0.25) * 0.75, at)
			RenderingServer.render_loop_enabled = true
			for f in 4:
				await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, id, beat[0]], 0.9)
			RenderingServer.render_loop_enabled = false
	print("DRINKERS_SHOT_DONE")
	get_tree().quit()
