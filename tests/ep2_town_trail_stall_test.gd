extends Node

# Both story exits warm the same trail. Exercise the session receiver with a
# one-callable budget so even fast machines detect whole waves built at once.
func _ready() -> void:
	await get_tree().process_frame
	var failed := false
	for beat in [GoldTownChamber.Beat.STABLES, GoldTownChamber.Beat.GEARED]:
		var session := Ep2SessionRoot.new()
		add_child(session)
		session.set_process(false)
		session.set_physics_process(false)
		var town: GoldTownChamber = Ep2SessionRoot.CHAMBER_SCENES["gold_town"].instantiate()
		session.add_child(town)
		session._active = town
		session._wire_chamber(town)
		town.setup()
		town.set_physics_process(false)
		town._advance_to(beat)
		var trail: LakeTrailChamber = session._pb_node
		var origin := town.get_player_position()
		town.set_move_input(Vector2(0, 1))
		var peak := 0
		var batch := 0
		var slowest := ""
		while trail.is_prebuilding():
			await get_tree().process_frame
			town.step(1.0 / 60.0)
			var count := trail._bandits.size()
			var i := trail._pb_i
			var label := str(trail._pb_steps[i].get_method()) if i < trail._pb_steps.size() else "warm"
			var start := Time.get_ticks_usec()
			session._drive_prebuild(0.0)
			var elapsed := Time.get_ticks_usec() - start
			if elapsed > peak:
				peak = elapsed
				slowest = label
			batch = maxi(batch, trail._bandits.size() - count)
		if not town.has_player_control() or town.get_player_position().distance_to(origin) < 0.05:
			print("Lost control during trail build")
			failed = true
		var copy := trail._visuals.get_node_or_null("DepartureTown")
		print("Town exit ", beat, " peak us ", peak, " ", slowest, " largest batch ", batch, " duplicate town ", copy != null)
		if copy != null or batch != 1 or trail._bandits.size() != trail.BANDIT_SPECS.size() + trail.RIDER_SPECS.size():
			failed = true
		session.drive_previews()
		trail.adopt_departure(town)
		if trail._departure_yard != town._stable_yard or trail._return_crowd != town._people or town._visuals.get_parent() != trail._visuals:
			failed = true
		session.free()
		await get_tree().process_frame
	print("Town trail stall regression ", "FAIL" if failed else "PASS")
	get_tree().quit(int(failed))
