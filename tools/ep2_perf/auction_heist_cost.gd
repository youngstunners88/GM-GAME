extends Node
## Frame cost of the auction hall at its busiest (U7, 2026-11-29): about fifty skinned people, the band, the heist crew lifting the pot.
## The player stands on the hall floor looking at the block; the room is stepped once per real frame for FRAMES frames from the steal and
## the mean / 95th-percentile CPU time per frame is printed - with the animation LOD on and (when the build has it) off.
##   godot --headless res://tools/ep2_perf/auction_heist_cost.tscn          (CPU: scripts, animation, skeletons; no GPU in headless)
##   godot --rendering-method gl_compatibility res://tools/ep2_perf/auction_heist_cost.tscn   (with a display: adds the draw cost)
const FRAMES := 180


func _ready() -> void:
	var road: AuctionRoadChamber = (load("res://src/episode2/chamber/auction_road.tscn") as PackedScene).instantiate()
	road.handoff = {"road_mounted": true}
	add_child(road)
	road.set_physics_process(false)
	road.bind_armory(Ep2ArmoryState.post_hideout())
	road.setup(0, [], 0)
	var house: Node = road.house()
	while not house.built:
		road.step(1.0 / 30.0)
		await get_tree().process_frame
	var modes: Array = [true, false] if "anim_lod" in house else [true]
	for lod in modes:
		road.setup(0, [], 0)
		if "anim_lod" in house:
			house.anim_lod = lod
		road._player_pos = road.from_house(Vector3(0.4, 0, 9.0))
		road._look_yaw = road.ROAD_YAW
		for i in 30:
			road.step(1.0 / 30.0)
			await get_tree().process_frame
		house._steal(false)
		# the engine's own per-frame process time (scripts + AnimationPlayers + skeletons), plus the room's step measured here: wall-clock
		# frame time in headless is paced by the main loop, not by the work
		var times: Array = []
		for i in FRAMES:
			var t0: int = Time.get_ticks_usec()
			road.step(1.0 / 30.0)
			var stepped: float = float(Time.get_ticks_usec() - t0) / 1000.0
			await get_tree().process_frame
			times.append(stepped + Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		times.sort()
		var mean: float = 0.0
		for t in times:
			mean += float(t)
		mean /= float(times.size())
		print("AUCTION_HEIST_COST lod=%s mean=%.2f ms p95=%.2f ms held=%s phase=%s" % ["on" if lod else "off", mean,
			float(times[int(times.size() * 0.95)]), str(house.get("anim_lod_held")), house.phase])
	get_tree().quit()
