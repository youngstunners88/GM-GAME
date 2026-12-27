extends Node
## Enters Episode 2's auction road in the shipped web build, steps through the hall's doors and reports the film once a second.
## Nothing is drawn until the film is on: software rendering of the hall takes a second a frame.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	RenderingServer.render_loop_enabled = false
	var extras: Variant = _class("Ep2Extras")
	extras.start(self)
	_class("Ep2HeistFilm").start_fetch(self)           # as Episode 2's entry does
	while extras.state() == "loading":
		await get_tree().create_timer(0.25).timeout
	if get_tree().current_scene:
		get_tree().current_scene.queue_free()
	var session: Node = load("res://src/episode2/session/ep2_session_root.gd").new()
	add_child(session)
	session.configure(_class("Episode2Tracks").LEGS, true)
	session._chain_id = "auction_road"
	session._enter_chamber()
	var road: Node = session.get_active()
	road._claim_done = true
	road._spooked = true
	road._player_pos = road.from_house(Vector3(1.5, 0, -3))
	while road.house() == null or not road.house().built:
		await get_tree().process_frame
	print("[HEIST] hall built")
	road._player_pos = road.from_house(Vector3(1.5, 0, 3))
	while not road.film_played:
		await get_tree().process_frame
	print("[HEIST] cue, film %s" % ("on" if road._film != null else "missing"))
	RenderingServer.render_loop_enabled = true
	while road._film != null:
		print("[HEIST] picture %.1f" % road._film._last_pos)
		await get_tree().create_timer(1.0).timeout


func _class(name_: String) -> Variant:
	for c in ProjectSettings.get_global_class_list():
		if c["class"] == name_:
			return load(c.path)
	return null
