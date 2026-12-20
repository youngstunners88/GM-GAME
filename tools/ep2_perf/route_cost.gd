extends Node

var failed := false

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func _ready() -> void:
	var guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	var lake := Ep2LakeLandscape.new()
	var first := lake._ground_mesh()
	var repeat_start := Time.get_ticks_usec()
	check(first == Ep2LakeLandscape.new()._ground_mesh(), "Return rebuilt the lake terrain")
	report("return terrain", repeat_start)
	for id in ["river_cover", "auction_road"]:
		var room: Node = Ep2SessionRoot.CHAMBER_SCENES[id].instantiate()
		var st := Ep2ArmoryState.post_hideout()
		st.purchase_river_gear("btc")
		st.mark_day88_outflow_started()
		st.purchase_sniper("btc")
		room.bind_armory(st)
		add_child(room)
		room.set_physics_process(false)
		room.prebuild_begin()
		while not room.prebuild_step(0.0):
			await get_tree().process_frame
		var start := Time.get_ticks_usec()
		room.setup(0, [], 0)
		report(id + " setup", start)
		if id == "river_cover":
			var prepared: Ep2Actor = room._ready_archer
			check(is_instance_valid(prepared) and not prepared.visible, "Missing reserve archer")
			for g in 3:
				start = Time.get_ticks_usec()
				room._begin_gate(g)
				report("gate %d" % g, start)
				if g == 0:
					check(room._bears[0].actor == prepared and prepared.visible, "Gate did not use reserve")
				await get_tree().process_frame
		else:
			check(room.guards.size() == 3 and room._clerk != null and room._claimant != null, "Road cast missing before first tick")
			start = Time.get_ticks_usec()
			room._build_people()
			report("road people", start)
			var trail := LakeTrailChamber.new()
			trail._visuals = Node3D.new()
			trail.add_child(trail._visuals)
			add_child(trail)
			var shell_found := false
			for i in room._visuals.get_child_count():
				start = Time.get_ticks_usec()
				trail.preview_road(room)
				var last: Node = trail._road_ahead.get_child(-1)
				if last.name == "AuctionHouse":
					report("hall preview", start)
					shell_found = last.get_node_or_null("Auc_Building") != null and last.find_children("*", "Skeleton3D", true, false).is_empty()
					print("PREVIEW descendants ", last.find_children("*", "", true, false).size())
					break
			check(shell_found, "Expected hall exterior without crowd rigs")
			trail.queue_free()
		room.queue_free()
		await get_tree().process_frame
	get_tree().quit(1 if failed else 0)

func report(label: String, start: int) -> void:
	print("ROUTE ", label, " ", (Time.get_ticks_usec() - start) / 1000.0, " ms")
