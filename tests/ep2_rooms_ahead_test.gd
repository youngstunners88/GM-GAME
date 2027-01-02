extends Node
## The lift and the woods are built under the opening film's still picture, so nothing is left to build while he walks or rides.

var _checks := 0
var _fails := 0


func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_fails += 1
		print("FAIL ", what)


func _ready() -> void:
	var save_guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	var session := Ep2SessionRoot.new()
	add_child(session)
	session.configure(Episode2Tracks.LEGS, false)
	session.armory = Ep2ArmoryState.post_hideout()
	var room: SmeltingFacilityChamber = load("res://src/episode2/chamber/smelting_facility.tscn").instantiate()
	room.intro_film = false
	session.add_child(room)
	session._active = room
	session._wire_chamber(room)
	room.setup(0, [], 0)
	session._chamber_segment = 0
	session._mode = Ep2SessionRoot.Mode.CHAMBER
	_check(room.rooms_ahead.is_valid(), "the facility is given the rooms ahead to build")

	var last := 0.0
	var falls := 0
	var frames := 0
	while frames < 4000 and room.rooms_ahead.is_valid():
		var done: float = room.rooms_ahead.call()
		if done < last - 0.001:
			falls += 1
		last = done
		if done >= 1.0:
			break
		frames += 1
		await get_tree().process_frame
	_check(last >= 1.0 and frames > 1, "the build takes several frames and finishes (%d)" % frames)
	_check(falls == 0, "the bar never goes backwards")
	_check(session.is_prebuilt("mine_lift"), "the lift is built")
	_check(is_instance_valid(session._surface) and session._surface.is_prebuilt(), "the woods and town are built")

	var surface: Node = session._surface
	var lift: Node = session._pb_node
	room.prebuild_requested.emit("mine_lift")
	_check(session._pb_node == lift and session._surface == surface, "the lesson's request builds nothing twice")

	# Down the shaft the wood's trees cast no shadow; at the top they do again.
	var shaft := lift as MineLiftChamber
	var casting := func() -> int:
		return shaft._vista_trees.filter(func(t: Node) -> bool: return (t as MultiMeshInstance3D).cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF).size()
	shaft._cage_y = 0.0
	shaft._surface_light()
	_check(shaft._vista_trees.size() > 0 and casting.call() == 0, "no tree shadows from down the shaft")
	_check(not shaft._vista.visible, "the unseen wood is not drawn from down the shaft")
	shaft._cage_y = MineLiftChamber.WOOD_SEEN_Y
	shaft._surface_light()
	_check(shaft._vista.visible, "the wood is there before its first leaf can be seen")
	_check(shaft._surface_sun.get_parent() == shaft and shaft.get_children(true).find(shaft._sun) < shaft.get_children(true).find(shaft._surface_sun),
		"the two suns enter every world in the order the warm-up had")
	var both := false
	for cm in range(800, 1501):
		shaft._cage_y = cm / 100.0
		shaft._surface_light()
		both = both or (shaft._sun.visible and casting.call() > 0)
	_check(not both, "the trees never throw shadows under both suns at once")
	shaft._cage_y = MineLiftChamber.TOP_Y
	shaft._surface_light()
	_check(casting.call() == shaft._vista_trees.size(), "tree shadows return in daylight")

	# The doorway's view of the lift casts no tree shadows, and warming the daylight leaves the cage at the bottom.
	shaft._cage_y = 0.0
	shaft._trees_cast = true
	for tree in shaft._vista_trees:
		(tree as MultiMeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	shaft.portal_begin()
	_check(casting.call() == 0, "the doorway view casts no tree shadows")
	var states: Array = shaft._warm_states()
	(states[0] as Callable).call()
	var half := shaft.surface_light_k()
	for i in range(1, states.size()):
		(states[i] as Callable).call()
	_check(half > 0.0 and half < 1.0, "the half light is drawn ahead")
	_check(is_zero_approx(shaft._cage_y) and is_zero_approx(shaft.surface_light_k()) and casting.call() == 0, "the warm-up leaves the cage at the bottom")

	var calls := [0]
	room.rooms_ahead = func() -> float:
		calls[0] += 1
		return 1.0 if calls[0] >= 5 else 0.5
	await room._wait_for_rooms_ahead()
	_check(calls[0] == 5, "the picture is held until the rooms are ready")

	print("EP2_ROOMS_AHEAD: %d checks, %d FAIL" % [_checks, _fails])
	session.queue_free()
	await get_tree().process_frame
	save_guard.call("restore")
	get_tree().quit(0 if _fails == 0 else 1)
