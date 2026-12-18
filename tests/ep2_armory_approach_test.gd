extends Node
## Walk the same world-space player input and actor routes as the Armory scene.
## Stop at the handoff into the demo: this checks movement and scheduling, not the demo itself.
const DT := 1.0 / 60.0
var fails := 0
var checks := 0

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print("[%s] %s" % ["PASS" if ok else "FAIL", label])

func _ready() -> void:
	var session := Ep2SessionRoot.new()
	add_child(session)
	session.set_process(false)
	session._chain_id = "gold_town"
	session._enter_chamber_chained(0)
	var town: GoldTownChamber = session.get_active()
	town.set_physics_process(false)
	town._advance_to(GoldTownChamber.Beat.ARMORY)
	town._hold = 0.0
	town._show_active = false
	town._show_blocks_control = false
	town._intro_asked = true
	var intro: Ep2ArmoryIntro = town.get_intro()
	check(intro != null, "town has the Armory approach controller")
	if intro == null:
		_done()
		return
	intro.begin()
	intro._begin_gatling()
	intro._on_arrived("utah", "front_mid")
	check(not intro._utah_arrived, "Utah arriving at the wrong marker does not start the demo")
	var start: Vector3 = town._utah_brain.world("porch")
	town._player_pos = start
	var toward: Vector3 = town._utah_brain.world("gatling_stand")
	var distance := 0.0
	var steps := 0
	while steps < 60 * 100 and intro.stage == Ep2ArmoryIntro.Stage.GATLING_WALK:
		var before: Vector3 = town.get_player_position()
		var d: Vector3 = toward - before
		town._look_yaw = atan2(d.x, d.z)
		var v: Vector2 = Vector2(0, 1) if d.length() > 3.0 else Vector2.ZERO
		town.set_move_input(v)
		town.step(DT)
		distance += before.distance_to(town.get_player_position())
		steps += 1
		if steps % 300 == 0:
			var b: Ep2ArmoryBrain = town._utah_brain
			print("APPROACH t=", steps * DT, " spot=", b.spot, " state=", b.state, " route=", b._route, " pos=", b.folk.position, " target=", toward)
		if steps % 75 == 0:
			await get_tree().process_frame
	check(distance > 1.0 and town.has_player_control(), "Lil Blunt keeps movement while Utah walks (%.2f m)" % distance)
	check(intro.stage == Ep2ArmoryIntro.Stage.GATLING_WAIT, "Utah reaches the real outdoor mark in %.2f s" % (steps * DT))
	check(town.armory_approach_in_progress() and not session._town_save_ok(), "the foreground scene does not share frames with a town save")
	town._player_pos = town.get_utah().position + Vector3(1, 0, 0)
	town.step(DT)
	check(intro.stage == Ep2ArmoryIntro.Stage.GATLING_DEMO, "the scene starts when Lil Blunt walks within earshot")
	intro.stage = Ep2ArmoryIntro.Stage.GATLING_WALK
	intro._utah_arrived = false
	intro._line_t = 0.0
	intro._utah_route_pos = town.get_utah().position
	intro._utah_route_still = Ep2ArmoryIntro.APPROACH_STUCK_S
	intro.step(DT, town._player_pos)
	check(intro.is_done() and not town.armory_approach_in_progress() and town.has_player_control(), "a blocked scene releases Lil Blunt instead of waiting indefinitely")
	_done()

func _done() -> void:
	print("EP2_ARMORY_APPROACH: %d checks, %d failed" % [checks, fails])
	get_tree().quit(fails)
