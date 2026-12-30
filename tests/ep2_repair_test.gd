extends Node
## Godot 4.3. Pass -- shots=/existing/directory with a rendering display for evidence.
var failed := 0
var shots := ""

func check(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		failed += 1

func snap(label: String) -> void:
	await get_tree().process_frame
	if shots != "":
		await RenderingServer.frame_post_draw
		check(get_viewport().get_texture().get_image().save_png(shots.path_join(label + ".png")) == OK, label)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("shots="):
			shots = arg.trim_prefix("shots=")
	var town: GoldTownChamber = preload("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	town.setup(0, [], 0)
	var crew: Node = town._stockpile
	crew.set_process(false)
	var vista := town._visuals.get_node(Ep2AuctionFar.NAME) as Node3D
	var hall := vista.get_node("AuctionHouse") as Node3D
	var road := AuctionRoadChamber.new()
	var expected := Ep2LakeRoad.ORIGIN + AuctionRoadChamber.to_trail(road.at(AuctionRoadChamber.PORCH_S))
	check(hall.global_position.distance_to(expected) < 0.001, "porch agrees with road %s" % expected)
	road.free()
	check(hall.find_children("*", "CollisionObject3D", true, false).is_empty(), "no distant collision")
	# Exercise actual root ownership without starting another room.
	var trail := LakeTrailChamber.new()
	add_child(trail)
	town._visuals.reparent(trail, false)
	check(not vista.visible, "trail owns the view")
	town._visuals.reparent(town, false)
	check(vista.visible, "town regains the view")
	trail.free()
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	town._hud.hide()
	for x in [48, 92, 155, 210]:
		cam.position = Vector3(x, 1.7, 1410 if x == 48 else 1200 + (x - 155))
		cam.look_at(expected + Vector3.UP * 2)
		await snap("desert%d" % x)
	var hud := Ep2FpsHud.new()
	add_child(hud)
	var state := Ep2ArmoryState.new()
	state.acquire(Ep2ArmoryState.WIN)
	hud.bind_armory(state)
	hud.set_ammo(4, 15, 4)
	for id in [Ep2ArmoryState.PICK, Ep2ArmoryState.WIN, Ep2ArmoryState.PICK]:
		state.select(id)
		if id == Ep2ArmoryState.PICK:
			var vm := Ep2Viewmodel.new()
			vm.armory = state
			check(vm.fire() and vm.pick_recovery() == 0.0, "real swing starts")
			vm._pick_swing *= 0.6
			hud.pick_recovery = vm.pick_recovery()
			vm.free()
		await snap(id)
		if shots != "":
			var pick: bool = id == Ep2ArmoryState.PICK
			check(("4" in hud.drawn_texts) != pick and (" / 15" in hud.drawn_texts) != pick, "ammo gate " + id)
			if TouchUi.keys_shown():
				check(("Pickaxe · MELEE" in hud.drawn_texts) == pick, "melee label " + id)
	var saved := Ep2ArmoryState.new()
	saved.restore(state.snapshot())
	check(saved.equipped == Ep2ArmoryState.PICK, "pick restored")
	hud.mounted_gun = true
	await snap("mounted")
	if shots != "":
		check("4" in hud.drawn_texts, "mounted readout overrides pick")
	hud.mounted_gun = false
	hud.bind_armory(Ep2ArmoryState.new())
	await snap("unarmed")
	if shots != "":
		check(not "4" in hud.drawn_texts, "unowned gun hidden")
	hud.hide()
	var voice = crew.voice
	voice.town = null # isolate the two real players from unrelated town story beats
	var turn := 0
	for role in ["weighmaster", "carrier", "weighmaster"]:
		turn += 1
		var tag: String = role + ("_repeat" if turn == 3 else "")
		var man: Node3D = crew.by_id[role].folk
		var m := Ep2Mouth.of(man)
		var other := Ep2Mouth.of(crew.by_id["carrier" if role == "weighmaster" else "weighmaster"].folk)
		var id := "yard_call_bring_0" if role == "carrier" else "yard_row_scale_0_1"
		var head: Vector3 = man.skel.to_global(man.skel.get_bone_global_pose(man.skel.find_bone("Head")).origin)
		cam.position = head + man.global_basis.z.normalized() * 1.25 + Vector3.UP * 0.08
		cam.fov = 29
		cam.look_at(head + Vector3.UP * 0.08)
		await snap(tag + "_rest")
		# AudioStreamPlayer3D starts on a physics step. Do not let a slow GPU
		# exhaust the take before the mixer has acknowledged the pause.
		RenderingServer.render_loop_enabled = false
		voice.say(man, id)
		await get_tree().physics_frame
		await get_tree().physics_frame
		check(m.line == id and not other.is_talking(), role + " alone speaks")
		# Sample a voiced frame and hold it for software renderers slower than the take.
		var p: AudioStreamPlayer3D = voice._mouths[man]
		m.tick(maxf(0.0, 0.32 - m._clock))
		check(m.opened > 0.25, role + " aperture " + str(m.opened))
		p.stream_paused = true
		RenderingServer.render_loop_enabled = true
		await snap(tag + "_talk")
		var before := m._clock
		m.tick(0.1)
		check(p.stream_paused and m.is_talking() and m._clock == before, "pause holds pose")
		p.stream_paused = false
		voice.hush(man)
		m.tick(0.35)
		await get_tree().process_frame
		check(not m.is_talking() and m.opened == 0.0, "interrupt closes mouth")
	town.queue_free()
	await get_tree().process_frame
	print("EP2_REPAIR failures=", failed)
	get_tree().quit(int(failed > 0))
