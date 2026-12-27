extends SceneTree
## Plays Episode 2 from the main pack alone, as a browser does while ep2_extras.pck is still downloading. A file that is asked for
## before it has arrived stops the browser engine, so one "No loader found" in the output fails the build.
##   godot --headless --main-pack <index.pck> --script <this file> -- [room ...]
## Read the result with early_start_check.sh, which counts the engine's own errors.
const EARLY := ["runner", "smelting_facility", "mine_lift"]
const FRAMES := 240


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var mounted: bool = ResourceLoader.exists("res://src/episode2/extras/armory/armory2.glb")
	print("[FAIL] the streamed pack is present: this run proves nothing" if mounted else "[PASS] only the main pack is present")
	var machine: Node = root.get_node("StateMachine")
	machine.change_state(machine.State.TRANSITIONING)
	machine.change_state(machine.State.PLAYING)
	var rooms: Array = OS.get_cmdline_user_args()
	if rooms.is_empty(): rooms = EARLY
	for id: String in rooms:
		print("EARLY_ROOM: ", id)
		var session: Node = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
		root.add_child(session)
		session.configure(load("res://src/episode2/runner/tracks/episode2_tracks.gd").LEGS, false)
		if id == "runner":
			session.start()
		else:
			session._segment = 0
			session._chain_id = id
			session._enter_chamber()
		for i in FRAMES: await process_frame
		var active: Node = session.get_active()
		print("[PASS] %s runs" % id if active != null else "[FAIL] %s did not open" % id)
		session.queue_free()
		paused = false
		for i in 3: await process_frame
	print("EARLY_START: DONE")
	quit(0)
