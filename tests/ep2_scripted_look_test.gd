extends Node
## A scripted glance never holds the player's view while he has the controls. In the real session (mouse path and touch path), for every
## story beat that turns his eye while somebody speaks: his look input lands in full and is not dragged back; with no input the eye still
## turns to the speaker once and lets go. A show that blocks the controls keeps the view until it releases it.
## Prints EP2_SCRIPTED_LOOK: N checks, M FAIL.
const FEED := 400.0
const FEED_FRAMES := 15
var _checks := 0
var _fails := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ready() -> void:
	GameManager.personal_armory = {}
	var s: Ep2SessionRoot = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(s)
	s.configure([{"chamber": "gold_town"}, {"chamber": "miner_shaft"}], false)
	s._enter_chamber()
	var town: GoldTownChamber = s.get_active() as GoldTownChamber
	await _frames(30)
	var said: Array = []
	town.line_spoken.connect(func(id: String) -> void: said.append(id))
	var B := GoldTownChamber.Beat
	var counter: Vector3 = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	var office: Vector3 = Ep2GoldTown.local_to_world("Bldg_Certificates", GoldTownChamber.OFFICE_SPOT)
	var beats: Array = [["Rich's welcome", B.ARMORY, counter], ["the Sheriff's greeting", B.OFFICE, office],
		["the way to the jail", B.JAIL_TIP, Vector3(0.0, 0.0, 1420.0)], ["the way to the Armory", B.TIP, Vector3(0.0, 0.0, 1420.0)]]
	for touch in [false, true]:
		for row in beats:
			town._player_pos = row[2]
			await _arrive(town, row[1], said)
			var had: bool = town.has_player_control() and town.look_goal_on()
			var from: float = town._look_yaw
			for i in FEED_FRAMES:
				var d := Vector2(FEED / FEED_FRAMES, 0.0)
				if touch:
					TouchActions.add_look(d)
				else:
					var ev := InputEventMouseMotion.new()
					ev.relative = d
					s._route_free_roam(ev)
				await get_tree().process_frame
			await _frames(30)
			var got: float = angle_difference(from, town._look_yaw)
			var want: float = -FEED * Ep2Interlude.LOOK_SENSITIVITY
			check("%s (%s): he looks away and stays there" % [row[0], "touch" if touch else "mouse"], had and absf(got - want) < 0.12,
				"turned %.2f of %.2f rad, control and glance on %s" % [got, want, had])
	for row in beats:
		town._player_pos = row[2]
		await _arrive(town, row[1], said)
		var goal: Vector3 = town._look_goal - (town._player_pos + Vector3.UP * town.eye_height)
		await _frames(60)
		var off: float = absf(angle_difference(town._look_yaw, atan2(goal.x, goal.z)))
		check("%s: with no input the eye turns to it once and lets go" % row[0], off < deg_to_rad(8.0) and not town.look_goal_on(), "%.1f deg off, held %s" % [rad_to_deg(off), town.look_goal_on()])
	town._player_pos = Ep2GoldTown.local_to_world("Bldg_Saloon", GoldTownChamber.BAR_SPOT)
	await _arrive(town, B.BAR, said)
	var before: Vector3 = town._look_goal
	for i in 60:
		town.look(Vector2(20.0, 0.0))
		await get_tree().process_frame
	check("the saloon scene, which holds the controls, keeps the view", not town.has_player_control() and town.look_goal_on() and town._look_goal == before)
	s.queue_free()
	await get_tree().process_frame
	print("EP2_SCRIPTED_LOOK: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


## Enter the beat looking a quarter turn past the speaker, and wait 0.2 s into the glance.
func _arrive(town: GoldTownChamber, beat: int, _said: Array) -> void:
	town.release_look()
	town._advance_to(beat)
	var d: Vector3 = town._look_goal - town._player_pos
	town._look_yaw = atan2(d.x, d.z) + PI * 0.5
	await _frames(6)
