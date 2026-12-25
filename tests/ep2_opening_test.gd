extends Node

func _ready() -> void:
	var guard = preload("res://tests/ep2_save_guard.gd").new()
	GameManager.ep2_story_unlocked = true
	Ep2HideoutWarm.force = true
	Ep2LookWarm.forced = true
	var normal := await _run(false)
	var stalled := await _run(true)
	guard.restore()
	print("EP2 opening: normal=", normal, " stalled=", stalled)
	get_tree().quit(0 if normal and stalled else 1)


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
