extends Node
## While the Sheriff, Mike Dean, Dude, Rich or the giant is speaking to him, Lil Blunt cannot walk off: he may look round,
## and once the man is done he is free. He is really walked, at his run, for the nearest door.
## godot --headless --path . res://tests/ep2_kept_in_talk_test.tscn   -> EP2_KEPT_IN_TALK: N checks, 0 FAIL
const DT := 1.0 / 30.0
var checks := 0
var fails := 0
var town: GoldTownChamber


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	fails += 0 if ok else 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	town = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(town)
	town.setup(0, [], 0)
	town.set_process(false)
	town.set_physics_process(false)
	town._advance_to(town.Beat.STABLES)
	town._show_active = false
	await get_tree().process_frame
	await _man("the Sheriff", "Bldg_Certificates", town._sheriff, func() -> void: town._speak("vo_sheriff_1"))
	await _man("Mike Dean", "Bldg_Certificates", town._minister, func() -> void: town._caption_line("MIKE DEAN", GoldTownChamber.MINISTER2_LINES[2][1]))
	await _man("Rich", "Bldg_Armory", town._rich, func() -> void: town._speak("town_trade_00"))
	await _dude()
	await _giant()
	# Finish the previous fixture before testing Inferno in isolation.
	town._listen_until = 0.0
	town._bull_task = "to_bar"
	town._keeps("inferno", 2.0)
	check("Inferno on the way to the bar leaves him free", town._elapsed >= town._listen_until)
	town._bull_task = "at_bar"
	town._keeps("inferno", 2.0)
	check("Inferno at the bar holds his feet", town._elapsed < town._listen_until and not town.jump())
	_strangers()
	print("EP2_KEPT_IN_TALK: %d checks, %d FAIL" % [checks, fails])
	get_tree().quit(1 if fails else 0)


func _gap(at: Vector3) -> float:
	var p: Vector3 = town.get_player_position()
	return Vector2(p.x - at.x, p.z - at.z).length()


## Runs him at `goal` for `seconds`; the furthest he was from `who` on the way.
func _run(goal: Vector3, seconds: float, who: Callable, held: Callable = Callable()) -> float:
	var far := 0.0
	for i in int(seconds / DT):
		if held.is_valid() and not held.call(): break
		var d: Vector3 = goal - town.get_player_position()
		town._look_yaw = atan2(d.x, d.z)
		town.set_move_input(Vector2(0.0, 1.0) if Vector2(d.x, d.z).length() > 0.4 else Vector2.ZERO, true)
		town.step(DT)
		far = maxf(far, _gap(who.call()))
		if i % 20 == 0: await get_tree().process_frame
	town.set_move_input(Vector2.ZERO)
	return far


func _man(name_: String, room: String, folk: Node3D, speak: Callable) -> void:
	var at: Callable = func() -> Vector3: return folk.global_position
	var out: Vector3 = Ep2GoldTown.door_world(room, 7.0)
	var mark: Vector3 = Ep2GoldTown.door_world(room, -0.6)
	var toward: Vector3 = (mark - folk.global_position) * Vector3(1, 0, 1)
	town._player_pos = folk.global_position + toward.normalized() * 2.4
	town._player_pos.y = 0.0
	var spot := town.get_player_position()
	speak.call()
	check("%s prevents jumping" % name_, not town.jump())
	var far: float = await _run(out, 1.0, at)
	check("%s keeps him on his spot" % name_, town.get_player_position().is_equal_approx(spot))
	check("%s speaks: running for the door does not take him away" % name_, far <= Ep2Interlude.KEEP_R + 0.05, "%.2f m" % far)
	var yaw: float = town._look_yaw
	town._look_yaw += 1.0
	town.step(DT)
	check("...he can look round", absf(angle_difference(yaw + 1.0, town._look_yaw)) < 0.05)
	await _wait_done()
	far = await _run(out, 4.0, at)
	check("...and is free when it is said", far > Ep2Interlude.KEEP_R + 1.0, "%.2f m" % far)


func _wait_done() -> void:
	var n := 0
	while town._kept_by() != Vector3.INF and n < 1800:
		town.step(DT)
		n += 1
		if n % 30 == 0: await get_tree().process_frame


func _dude() -> void:
	var yard: Ep2StableYard = town._stable_yard
	var at: Callable = yard.dude_position
	town._player_pos = yard.dude_position() + Vector3(1.8, 0.0, 0.0)
	town._player_pos.y = 0.0
	check("Dude's talk starts", town.start_rig() and yard.conversation_active())
	var start: float = _gap(yard.dude_position())
	var far := 0.0
	for goal in [Vector3(30, 0, 0), Vector3(-30, 0, 0), Vector3(0, 0, 30), Vector3(0, 0, -30)]:
		far = maxf(far, await _run(yard.dude_position() + goal, 1.5, at, yard.conversation_active))
	check("Dude talks: he cannot leave him, whichever way he runs", far <= maxf(Ep2Interlude.KEEP_R, start) + 0.05, "%.2f m" % far)


func _giant() -> void:
	var a: Ep2AssayOffice = town._assay
	if AudioManager.is_voice_playing(): AudioManager._voice_player.stop()
	town._stable_yard._conv_active = false
	town._player_pos = Ep2GoldTown.local_to_world("Bldg_C", Vector3(0.0, 0.0, -2.6))
	for i in 60:
		if a.speaking(): break
		town.step(DT)
	check("the giant speaks to him", a.speaking())
	var at: Callable = func() -> Vector3: return a.folk.global_position
	var start: float = _gap(at.call())
	var far: float = await _run(Ep2GoldTown.door_world("Bldg_C", 7.0), 3.0, at)
	check("the giant speaks: running for the door does not take him away", far <= maxf(Ep2Interlude.KEEP_R, start) + 0.05, "%.2f m from %.2f" % [far, start])


## A line from anybody else holds nobody, and a man heard from across the street does not either.
func _strangers() -> void:
	town._player_pos = Ep2GoldTown.door_world("Bldg_Saloon", 4.0)
	town._assay._line = ""
	town._keep_until = 0.0
	town._keeps("mickey", 9.0)
	check("a townsman's line holds nobody", town._kept_by() == Vector3.INF)
	town._keeps("sheriff", 9.0)
	var from: Vector3 = town._sheriff.global_position + Vector3(Ep2Interlude.PRESENCE_R + 2.0, 0.0, 0.0)
	check("a man out of talking distance does not hold him", town._kept_near(from, from + Vector3(0.2, 0.0, 0.0)) == from + Vector3(0.2, 0.0, 0.0))
