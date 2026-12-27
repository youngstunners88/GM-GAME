extends Node

func _ready() -> void:
	var guard = preload("res://tests/ep2_save_guard.gd").new()
	GameManager.ep2_story_unlocked = true
	Ep2HideoutWarm.force = true
	Ep2LookWarm.forced = true
	var normal := await _run(false)
	var stalled := await _run(true)
	guard.restore()
	var entry_script: GDScript = load("res://src/episode2/ep2_entry.gd")
	# A new lift is always tried; one on pace is waited for; one that would miss the limit is not.
	var lift: bool = (entry_script.lift_fits(500, 900, 0.0) and entry_script.lift_fits(500, 1200, 0.5)
		and not entry_script.lift_fits(500, 1200, 0.1) and not entry_script.lift_fits(3500, 1200, 0.5))
	print("EP2 opening: normal=", normal, " stalled=", stalled, " lift=", lift)
	get_tree().quit(0 if normal and stalled and lift else 1)


func _run(stall: bool) -> bool:
	var entry: Variant = load(GameManager.EPISODE2_SCENE).instantiate()
	add_child(entry)
	var simulated := false
	var loading := false
	var moved := false
	for frame in 600:
		await get_tree().process_frame
		if entry._root == null or entry._hud.text == "idle":
			break
		if entry._root.get_mode() == Ep2SessionRoot.Mode.RUNNER:
			var cart: Node = entry._root.get_active()
			var start: float = cart.get_distance()
			for tick in 60:
				await get_tree().physics_frame
			print("cart reached frame ", frame, " distance ", cart.get_distance())
			moved = cart.get_distance() > start
			break
		loading = loading or entry._hud.text.begins_with("Loading Episode 2")
		if stall and entry._root._pb_node != null:
			# Stop preparation and simulate the deadline without sleeping.
			entry._root.set_process(false)
			entry._warm_hold_ms -= entry.OPENING_LIMIT_MS
			simulated = true
	entry.queue_free()
	await get_tree().process_frame
	return moved and loading and simulated == stall
