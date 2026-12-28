extends Node
var failures := 0
## Energy of the held gun's key light on whatever is near his eye (the web renderer lights every layer with it).
func key_on_hands(c: LogansLakeChamber) -> float:
	var key := c.get_camera().get_node_or_null("ViewmodelKey") as OmniLight3D
	return key.light_energy if key != null and key.visible else 0.0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", label, "" if detail == "" else " (" + detail + ")"])
	if not ok: failures += 1
func advance(c: LogansLakeChamber, seconds: float) -> void:
	for i in int(seconds * 60): c.step(1.0 / 60.0)
func walk(c: LogansLakeChamber, target: Vector3) -> bool:
	for i in 3600:
		var d: Vector3 = target - c.get_player_position()
		if Vector2(d.x, d.z).length() < 0.35:
			c.set_move_input(Vector2.ZERO)
			return true
		c._look_yaw = atan2(d.x, d.z)
		c.set_move_input(Vector2(0, 1))
		c.step(1.0 / 60.0)
	return false
## Any mesh of the held weapon that would be drawn right now.
func gun_drawn(c: LogansLakeChamber) -> bool:
	return c._vm.rifle.find_children("*", "MeshInstance3D", true, false).any(func(m: MeshInstance3D) -> bool: return m.is_visible_in_tree())


## Look every way with both hands on the crate: the directions (yaw, pitch) in which the gun is drawn.
func gun_seen_looking_round(c: LogansLakeChamber) -> Array:
	var seen: Array = []
	for yaw in [-1.2, -0.45, 0.0, 0.45, 1.2, PI]:
		for pitch in [-1.3, -0.8, -0.35, 0.0, 0.6]:
			c._look_yaw = PI * 0.5 + yaw
			c._look_pitch = pitch
			c.step(1.0 / 60.0)
			if c.push_state() != c.Push.HANDS_ON or gun_drawn(c): seen.append(Vector2(yaw, pitch))
	c._look_yaw = PI * 0.5
	c._look_pitch = 0.0
	return seen


func take_hold(c: LogansLakeChamber) -> bool:
	c._look_yaw = PI * 0.5
	var took: bool = c.start_rig()
	for i in 180:
		if c.push_state() == c.Push.HANDS_ON: break
		c.step(1.0 / 60.0)
	return took and c.push_state() == c.Push.HANDS_ON


func step_back(c: LogansLakeChamber) -> void:
	c.set_move_input(Vector2(0, -1))
	advance(c, 0.3)
	c.set_move_input(Vector2.ZERO)
	advance(c, 0.8)


## The push with each gun he can own, and the pickaxe, in his hand: none of it is drawn while both hands are on the crate, and it comes back as they come off.
func _push_with_guns() -> void:
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	for id in Ep2ArmoryState.IDS: st.acquire(id)
	var c: LogansLakeChamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	c._beat = LogansLakeChamber.Beat.STAGE
	c._player_pos = c._collide(LogansLakeChamber.STAGING_MARK)
	advance(c, 0.5)
	for id in Ep2ArmoryState.IDS + [Ep2ArmoryState.PICK]:
		if c.armory.equipped != id: c.select_weapon(id)
		advance(c, 0.8)
		check("%s: it is in his hand at the crate" % id, c.armory.equipped == id and gun_drawn(c))
		check("%s: both hands take hold" % id, take_hold(c))
		var seen: Array = gun_seen_looking_round(c)
		check("%s: none of it is drawn while both hands are on the crate, wherever he looks" % id, seen.is_empty(), "drawn in %d of 30 looks" % seen.size())
		check("%s: its own light is off his bare hands on the crate" % id, key_on_hands(c) == 0.0, "energy %.2f" % key_on_hands(c))
		step_back(c)
		check("%s: the same gun is back up in his hand when he lets go" % id, not c.pushing() and c.armory.equipped == id and gun_drawn(c) and c._vm._vm_low <= 0.0)
	var win: String = Ep2ArmoryState.WIN
	c.select_weapon(win)
	advance(c, 0.8)
	take_hold(c)
	c.select_weapon(Ep2ArmoryState.PICK)
	advance(c, 0.8)
	step_back(c)
	check("what he picks with his hands on the crate is in his hand when he lets go", c.armory.equipped == Ep2ArmoryState.PICK and gun_drawn(c))
	c.select_weapon(win)
	advance(c, 0.8)
	take_hold(c)
	c.set_move_input(Vector2(0, 1))
	var drawn: int = 0
	for i in 240:
		c.step(1.0 / 60.0)
		if not c.pushing(): break
		if gun_drawn(c): drawn += 1
	c.set_move_input(Vector2.ZERO)
	check("none of it is drawn all the way down the push", drawn == 0 and c.push_state() == c.Push.SHOVED, "%d frames" % drawn)
	advance(c, 0.8)
	check("the same gun is back up once the crate has left him", c.armory.equipped == win and gun_drawn(c) and c._vm._vm_low <= 0.0)
	c.free()


func _ready() -> void:
	# Chamber handoffs save the armory. Keep this fixture's completed shipment out of later CI tests.
	var prior_session: Dictionary = GameManager.session_data().duplicate(true)
	GameManager.personal_armory = {}
	var session: Ep2SessionRoot = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(session)
	session.configure([{"chamber": "gold_town"}, {"chamber": "miner_shaft"}], false)
	session._enter_chamber()
	var town: Node = session.get_active()
	check("town contains both jail investigation beats", town.Beat.has("JAIL_TIP") and town.Beat.has("JAIL"))
	town._horse_bought = true                      # Dude sold him the horse (the town's Beat.STABLES)
	town._advance_to(town.Beat.DONE)
	# fix pack 2026-10-27 (the locked order): the town hands on to the ride on Dude's horse; the trail's shore hands on to the lake
	var trail: LakeTrailChamber = session.get_active() as LakeTrailChamber
	check("real town DONE dispatch rides the lake trail first (Dude's horse, the bandits)", trail != null and session.get_mode() == Ep2SessionRoot.Mode.CHAMBER)
	if trail != null:
		trail._resolve({"next_chamber": "logans_lake", "arrived_mounted": true, "trail_seconds": 60.0, "bandits_down": 0, "companion": ""})
	var c: LogansLakeChamber = session.get_active() as LogansLakeChamber
	check("real town DONE dispatch loads Logan lake in same session", c != null and session.get_mode() == Ep2SessionRoot.Mode.CHAMBER)
	if c == null:
		get_tree().quit(1)
		return
	var completions: Array = []
	session.session_complete.connect(func() -> void: completions.append(true))
	var results: Array = []
	c.chamber_cleared.connect(func(result: Dictionary) -> void: results.append(result))
	check("live asset probe verifies supplied 65-bone skin and four clips", LogansLakeChamber.probe_assets())
	c.set_physics_process(false)
	check("registered on the Episode 2 surface chain", Ep2SessionRoot.CHAMBER_SCENES.has("logans_lake"))
	check("first person, firearm and 3-heart contract", c.is_fps() and c.get_viewmodel() != null and c.get_health() == 3)
	check("founder's supplied Logan has a real skin and clips", c._logan.has_clips() and c._logan.model.find_children("*", "Skeleton3D", true, false).size() == 1)
	check("no remote interaction from the arrival trail", not c.start_rig())
	check("walk to Logan through ordinary movement", walk(c, Vector3(-5.5, 0, 8)))
	advance(c, 0.1)                                # he sees Lil Blunt on the shore: the talk starts by itself (founder 2026-11-15, no [E])
	check("meeting starts investigation", c.get_beat() == LogansLakeChamber.Beat.INVESTIGATE)
	check("cannot skip dialogue by spamming interact", not c.start_rig())
	# Lil Blunt speaks first. Exercise movement on Logan’s reply.
	advance(c, c._talk_t + 0.1)
	check("Logan answers the greeting", c._line == 1)
	var listening_at := c.get_player_position()
	var listening_yaw := c._look_yaw
	c.look(Vector2(80, 0))
	check("can look around while Logan speaks", c._look_yaw != listening_yaw)
	c.set_move_input(Vector2(0, 1))
	advance(c, 0.25)
	c.walk_stop()
	check("cannot walk or jump while Logan speaks", c.get_player_position().is_equal_approx(listening_at) and not c.jump())
	# Exercise the live scene clock, not deterministic manual stepping, while paused.
	c.set_physics_process(true)
	c.toggle_armory()
	var talk_before: float = c._talk_t
	await get_tree().create_timer(0.15, true).timeout
	check("armory freezes the conversation and world", get_tree().paused and c._talk_t == talk_before)
	c.toggle_armory()
	c.set_physics_process(false)
	check("closing armory resumes the scene", not get_tree().paused)
	# The three lines are Logan's own takes since 2026-11-22 (P1-0): the talk lasts as long as the takes, never cut short, then one staging action.
	var talk_budget: float = 0.0
	for line in LogansLakeChamber.LINES:
		var take: AudioStream = Ep2TownVoiceBank.stream(Ep2TownVoiceBank.id_for("logan", str(line).split(": ", true, 1)[1]))
		talk_budget += (take.get_length() + Ep2Speech.GAP) if take != null else 6.5
	var talked: float = 0.0
	while talked < talk_budget + 1.0 and c.get_beat() != LogansLakeChamber.Beat.STAGE:
		advance(c, 0.25)
		talked += 0.25
	print("  logan talk %.1f s of a %.1f s take budget" % [talked, talk_budget])
	check("short dialogue leads to one staging action", c.get_beat() == LogansLakeChamber.Beat.STAGE and talked <= talk_budget + 1.0)
	check("staging cannot be activated beside Logan", not c.start_rig())
	check("walk to the staging crate", walk(c, Vector3(-6, 0, 17)))
	check("without the Armory purchase, cargo interaction can’t launch a crate", not c.start_rig() and c._cargo == null)
	GameManager.purse_add("btc", 2)
	check("purchase records the shipment in the same Armory used at the lake", town.buy("river_gear", 2, "btc") and c.armory.river_gear)
	var initial: Dictionary = c.armory.snapshot()
	var balance: int = GameManager.purse_balance("btc")
	advance(c, 0.05)
	var shipment: Node3D = c._cargo
	var start: Vector3 = c.CARGO_LOAD
	check("owned shipment is at the accessible loading end before interacting", shipment != null
		and shipment.position.is_equal_approx(start) and c._visuals.has_node("ShipmentSlipway"))
	# H11 + H6 (FIX THE SHIT 3): the push is his own - his eye, his legs, his two arms on the crate's rope; it never takes the controls
	c._look_yaw = PI * 0.5                                       # facing the crate and the water
	c._hud.search_requested.emit()
	check("[E] puts his hands on the crate and locks out a second grab", c._cargo == shipment and not c.start_rig() and c.staging_count() == 1)
	var lost: int = 0
	check("stepping up to the crate is a short walk, not a slide", c._step_time <= 1.4, "%.2f s" % c._step_time)
	advance(c, c._step_time + 0.1)
	var arms: Ep2PushArms = c._cargo_hands as Ep2PushArms
	var eye_at: Vector3 = c.get_player_position() + Vector3(0, c.eye_height, 0)
	check("he stepped up behind the crate and both hands are on its rope", c.pushing() and arms != null and arms.visible
		and absf(c.get_player_position().x - (c._cargo_face_x() - c.PUSH_STAND_GAP)) < 0.05)
	check("it is his own eye: no camera shot, control kept", not c._cam_goal_active and c.get_camera().position.distance_to(eye_at) < 0.1 and c.has_player_control())
	check("the gun goes down for the push (the same gun, no swap)", c._vm.lowered and not c.shoot())
	for side in ["left", "right"]:
		var seg: Dictionary = arms.segments(side)
		var fore: float = (seg["forearm"][1] as Vector3).distance_to(seg["forearm"][0]) if not seg.is_empty() else INF
		var up: float = (seg["upper"][1] as Vector3).distance_to(seg["upper"][0]) if not seg.is_empty() else INF
		check("%s arm: his bare forearm, an elbow, an upper arm to his shoulder (no pole)" % side, fore < 0.32 and up < 0.62
			and arms.elbow_deg(side) > 60.0 and arms.elbow_deg(side) < 172.0, "forearm %.2f upper %.2f elbow %.0f" % [fore, up, arms.elbow_deg(side)])
	var cloth: Array = []
	for mi in arms.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		for k in (mm.mesh.get_surface_count() if mm.mesh != null else 0):
			var mat: Material = mm.mesh.surface_get_material(k)
			if mat != null and str(mat.resource_name) in ["ForearmCloth", "ForearmCuff", "SleeveCloth"]:
				cloth.append(str(mm.name))
	check("J16: no sleeve on his arms on the crate, only his gloves and his bare forearm skin %s" % str(cloth), cloth.is_empty()
		and arms.find_children("ForearmSkin", "MeshInstance3D", true, false).size() == 2)
	advance(c, 1.0)
	check("the crate waits for him: no lean, no push", shipment.position.is_equal_approx(start))
	check("while his gloves rest on the rope the gun's key light adds nothing to them", key_on_hands(c) < 0.01,
		"energy %.2f" % key_on_hands(c))
	c.set_move_input(Vector2(0, -1))
	advance(c, 0.3)
	c.set_move_input(Vector2.ZERO)
	advance(c, 0.6)
	check("stepping back lets go: the crate stays on the cradle, hands gone, gun back up", c.push_state() == c.Push.NONE
		and shipment.position.is_equal_approx(start) and c._cargo_hands == null and not c._vm.lowered)
	check("the gun he brings back up has its own light again", key_on_hands(c) > 0.09, "energy %.2f" % key_on_hands(c))
	check("[E] again takes hold again", c.start_rig() and c.staging_count() == 2)
	advance(c, 0.6)
	c.set_move_input(Vector2(0, 1))
	var leaned: float = 0.0
	var brightest: float = 0.0
	while c.pushing() and leaned < 4.0:
		advance(c, 0.05)
		leaned += 0.05
		if c.pushing(): brightest = maxf(brightest, key_on_hands(c))
		if not c.has_player_control(): lost += 1
	c.set_move_input(Vector2.ZERO)
	check("and none of it reaches them all the way down the push", brightest < 0.01, "energy %.2f" % brightest)
	check("leaning in walks the crate along the cradle until his arms are straight, then the shove sends it on", c.push_state() == c.Push.SHOVED
		and shipment.position.x > start.x + 0.25 and c.get_player_position().x <= c.PUSH_STAND_MAX_X + 0.001, "%.1f s" % leaned)
	var splashed: bool = false
	var t: float = 0.0
	while not c.staging_complete() and t < 6.0:
		advance(c, 0.05)
		t += 0.05
		splashed = splashed or c._cargo_splash != null
		if not c.has_player_control(): lost += 1
	check("it rolls over the slipway into the water and splashes, then Logan's line and the trail open", splashed and c.staging_complete()
		and c.get_beat() == LogansLakeChamber.Beat.HANDOFF and shipment.position.x >= c.CARGO_SPLASH_X and c.armory.day88_outflow_started)
	advance(c, 2.0)
	check("the same crate then heads for the outflow with a wake, in the world", c.push_state() == c.Push.DRIFT and c._cargo == shipment
		and c._cargo_wake != null and shipment.position.z > 20.0)
	t = 0.0
	while c.push_state() == c.Push.DRIFT and t < LogansLakeChamber.CARGO_DRIFT_SECONDS + 1.0:
		advance(c, 0.1)
		t += 0.1
		if not c.has_player_control(): lost += 1
	check("the crate reaches the outflow's end", is_equal_approx(shipment.position.z, LogansLakeChamber.CARGO_END_Z) and c._cargo_wake == null)
	check("he never lost control from [E] to the outflow", lost == 0, "%d steps" % lost)
	initial["day88_outflow_started"] = true
	check("staging is saved once without spending or modifying any inventory", c.armory.snapshot() == initial
		and GameManager.purse_balance("btc") == balance and session.section_checkpoint.state.personal_armory == initial)
	var saved_state := Ep2ArmoryState.new()
	saved_state.restore(session.section_checkpoint.state.personal_armory)
	check("the outflow checkpoint retains the owned and staged shipment", saved_state.river_gear and saved_state.day88_outflow_started)
	check("walk up the shore to the river overlook", walk(c, LogansLakeChamber.OVERLOOK))
	advance(c, 0.2)
	check("lake hands off to visible day-88 outflow", c.river_ready() and c._visuals.get_node_or_null("Day88Outflow") != null)
	check("overlook stands above the water", c.get_player_position().y > 5.5)
	check("water remains outside walkable bounds", c._collide(Vector3(25, 0, 20)).x <= -4)
	check("arrival/overview cannot walk off the world", c._collide(Vector3(-200, 0, 500)).z <= 64)
	# founder 2026-11-07 ("no pause climbing the hill from the cargo check"): finishing never waits for the overlook line to end
	check("the ridge is being built behind the lake since Logan's first line", session._pb_id == "river_cover")
	# F2 (2026-12-07): the overlook's unvoiced narration box is gone (no subtitles; the objective says it), so nothing can hold him here
	check("nothing holds him at the overlook: he may walk on at once (" + c._hud.objective + ")", c.has_player_control() and c._hud.objective.contains("ridge"))
	session._drive_prebuild(1.0e9)                 # the test is the frame clock: the background build, done
	# audit 2026-11-17: the ridge needs the Sharps and has no way back, so the lake holds him here until he owns it
	c._player_pos = Vector3(-8.0, 6.0, LogansLakeChamber.WALK_ON_Z)
	advance(c, 0.1)
	check("without the Sharps the overlook turns him round instead of ending the run on the ridge", results.is_empty() and c.has_player_control() and "sharps" in c._hud.objective.to_lower())
	c.armory.sniper_owned = true
	c._player_pos = Vector3(-8.0, 6.0, LogansLakeChamber.WALK_ON_Z)   # walking on IS finishing (founder 2026-11-15: no [E] arrivals)
	advance(c, 0.1)
	advance(c, 0.1)
	check("finish touch action resolves the lake exactly once (the session carries on to the ridge)", completions.is_empty() and results.size() == 1)
	# founder lock 2026-11-04: the lake hands on to the day-88 ridge (never a vault, never the runner)
	check("lake result hands on to the day-88 ridge, no vault", results.size() == 1 and not results[0].get("end_session", false) and results[0].get("lake_complete", false) and str(results[0].get("next_chamber", "")) == "river_cover")
	var ridge := session.get_active() as RiverCoverChamber
	check("the ridge adopts the same shipment node launched at the lake", ridge != null and ridge.get_crate() == shipment
		and ridge.armory.river_gear and ridge.armory.day88_outflow_started and ridge.blocked_reason() == "")
	check("finish input cannot duplicate the hand-off", not c.start_rig() and results.size() == 1)
	session.free()
	_push_with_guns()
	GameManager.restore_session_data(prior_session)
	check("fixture restores the prior save for later gameplay tests", GameManager.save_session())
	print("LOGANS_LAKE: %s" % ("ALL PASS" if failures == 0 else "%d FAIL" % failures))
	get_tree().quit(1 if failures else 0)
