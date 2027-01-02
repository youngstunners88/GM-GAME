extends Node
## Gate: a shot horse is walked to Logan by Lil Blunt, Logan is paid half a Bitcoin (BTC or WBTC) and mends it with his own hands, and only
## then does it walk to the water and drink. Out on the lake he is called in: rod down, row, step ashore, walk - never a pop.
const LAKE := preload("res://src/episode2/chamber/logans_lake.tscn")
const DT := 1.0 / 30.0
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failures += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _lake(shot: bool, handoff: Dictionary) -> LogansLakeChamber:
	var c: LogansLakeChamber = LAKE.instantiate() as LogansLakeChamber
	c.handoff = handoff
	add_child(c)
	c.set_physics_process(false)
	var st := Ep2ArmoryState.post_hideout()
	if shot: st.wound_horse()
	c.bind_armory(st)
	c.setup(0, [], 0)
	return c


func _purse(btc: int, wbtc: int) -> void:
	GameManager.token_purse["btc"] = btc
	GoldMineSystem.wbtc_balance = wbtc


## Walks him with his own legs; returns the longest one-frame move of the horse on the way.
func _walk_to(c: LogansLakeChamber, goal: Vector3, seconds: float) -> float:
	var worst := 0.0
	for i in int(seconds / DT):
		var to: Vector3 = goal - c._player_pos
		if Vector2(to.x, to.z).length() < .25: break
		c._look_yaw = atan2(to.x, to.z)
		c.set_move_input(Vector2(0, 1), true)
		var was: Vector3 = c._horse.position
		c.step(DT)
		worst = maxf(worst, c._horse.position.distance_to(was))
	c.set_move_input(Vector2.ZERO)
	return worst


func _ready() -> void:
	await get_tree().process_frame
	await test_horse_patch_shot_horse_is_walked_to_logan_and_mended_by_hand()
	await test_horse_patch_logan_afloat_rows_in_for_the_horse()
	await test_horse_patch_after_the_ridge_and_paid_in_wbtc()
	await test_horse_patch_sound_horse_changes_nothing()
	await test_horse_patch_gun_is_away_while_he_leads()
	await test_horse_patch_broken_off_work_is_not_paid_twice()
	await test_horse_patch_linen_survives_a_reload()
	_purse(0, 0)
	print("EP2_HORSE_PATCH: ", "ALL PASS" if failures == 0 else "%d FAIL" % failures, " (", checks, " checks)")
	get_tree().quit(0 if failures == 0 else 1)


func test_horse_patch_shot_horse_is_walked_to_logan_and_mended_by_hand() -> void:
	# Arrange: he rides in on a horse that was shot on the trail, no coin yet
	_purse(0, 0)
	var c := _lake(true, {"arrived_mounted": true})
	await get_tree().process_frame
	var p: Ep2HorsePatch = c.get_horse_patch()
	if c._skiff == null or not c._skiff.ready_art or p == null:
		check("Logan, his boat and the horse are built", false); c.queue_free(); return
	c.step(DT)
	check("he is off the shot horse with its reins in his hand", c.get_horse_state() == "led" and not c.is_riding_horse() and c.get_rein_hand() != null and c.get_rein_hand().led and c.get_rein_hand().holding())
	check("the wound shows on its flank", p.is_wound_open() and not p.is_dressed())
	check("away from Logan nobody can patch it", not c._can_offer_salve())
	# Act: he walks it to Logan, holding the run key
	var from: Vector3 = c._horse.position
	var worst: float = _walk_to(c, Vector3(-5.2, 0, 8.6), 30.0)
	for i in 45: c.step(DT)
	check("the horse walked with him all the way", c._horse.position.distance_to(from) > 15.0 and c._flat_gap(c._horse.position, c._player_pos) < 3.2,
		"%.1f m, gap %.1f" % [c._horse.position.distance_to(from), c._flat_gap(c._horse.position, c._player_pos)])
	check("at a shot horse's pace, run key or not", worst < .1, "%.3f m/frame" % worst)
	check("Logan speaks about the horse first", c._horse_line_said and c._beat == c.Beat.ARRIVE)
	check("it does not drink while it is shot", c.get_horse_state() == "led" and not c.armory.horse_is_sound())
	check("the work is offered beside Logan", c._can_offer_salve())
	check("short of coin nothing is taken and nothing is mended", not c._buy_salve() and c.get_horse_state() == "led" and not c.armory.horse_is_sound())
	_purse(1, 0)
	# Act: E pays him
	check("[E] pays Logan", c.start_rig() and c.salve_running() and c.get_horse_state() == "patch")
	check("half a Bitcoin: one coin spent, the other half kept as change", GameManager.purse_balance("btc") == 0 and c.armory.btc_half_change)
	var hips: Vector3 = c._skiff._pose_world("Hips").origin
	var step := 0.0
	var through := INF
	var gaps := {"Left": INF, "Right": INF}
	var rubbed := 0.0
	var check_led := true
	var pressed := [0.0, 0.0]
	var early := false
	var bag := INF
	var conjured := 0.0
	var had := 0
	var worst_hand := 0.0
	var hand: Vector3 = Vector3.INF
	var order: Array = []
	var healed_at := -1.0
	var t := 0.0
	while p.phase != p.Phase.BACK and t < 40.0:
		c.step(DT); t += DT
		c._horse_anim.advance(DT)                  # no frames pass in this loop: the horse breathes here
		var now: Vector3 = c._skiff._pose_world("Hips").origin
		step = maxf(step, now.distance_to(hips)); hips = now
		var local: Vector3 = c._horse.to_local(Vector3(now.x, c._horse.global_position.y, now.z))
		if absf(local.z) < 1.1: through = minf(through, absf(local.x))
		if p.phase == p.Phase.WORK:
			for side in gaps: gaps[side] = minf(gaps[side], p.palm_gap(side))
			if p._t > p.GREET + p.DRESS_ON and p._t < p.GREET + p.DRESS_ON + .15: pressed[0] = maxf(pressed[0], p.palm_gap(p.BAG_HAND))
			if p._t > p.FLANK_FROM + p.DRESS_ON and p._t < p.FLANK_FROM + p.DRESS_ON + .15: pressed[1] = maxf(pressed[1], p.palm_gap(p.BAG_HAND))
			if p.palm_gap(p.BAG_HAND) < .14: rubbed += DT
			var out: int = p.props_out().size()
			if out > had: conjured = maxf(conjured, p.bag_gap())          # something came into his hand: it came out of the satchel
			had = out
			bag = minf(bag, p.bag_gap())
			var palm: Vector3 = p._knuckles(p.BAG_HAND)
			if hand != Vector3.INF and p._t > .2: worst_hand = maxf(worst_hand, palm.distance_to(hand))
			hand = palm
			for key in ["neck_l", "flank_l"]:
				if p.get_wound().has_pad(key) and not order.has(key): order.append(key)
			if healed_at < 0.0 and c.armory.horse_is_sound(): healed_at = p._t
			if c.armory.horse_is_sound() and p._t < p.HEALED_AT: early = true
			check_led = check_led and c.get_rein_hand().holding() and c._vm.is_down() and not c.shoot()
		if c.get_horse_state() == "patch" and c.get_horse_clip() != "horse_stand" and p.phase != p.Phase.TURN: early = true
	# Assert
	check("Logan walks to it, never slides or jumps", step < .08, "%.3f m/frame" % step)
	check("and never through the horse", through > .35, "%.2f m from its middle" % through)
	check("both his palms are on the horse", gaps["Left"] < .04 and gaps["Right"] < .04, str(gaps))
	check("he presses each pad on its own hole", pressed[0] > 0.0 and pressed[0] < .05 and pressed[1] > 0.0 and pressed[1] < .05, str(pressed))
	check("he works on the wound for seconds", rubbed > 3.0, "%.1f s" % rubbed)
	check("the dressing goes on under his hands and the wound is covered", p.is_dressed() and not p.is_wound_open() and not early)
	check("the horse is sound", c.armory.horse_is_sound())
	check("healed all at once as the last bandage is tied, while he still stands there", healed_at >= p.HEALED_AT and healed_at < p.HEALED_AT + .1, "%.2f s" % healed_at)
	check("his hand goes into the satchel and every supply comes out of it", bag < .03 and conjured < .05, "%.3f m, %.3f m" % [bag, conjured])
	check("his hand never jumps", worst_hand < .10, "%.3f m/frame" % worst_hand)
	check("the neck is dressed, then the flank", order == ["neck_l", "flank_l"], str(order))
	check("one wound: the side of the neck that never bled gets no pad", p.get_wound().has_pad("flank_r") and not p.get_wound().has_pad("neck_r"))
	check("a bandage goes all the way round the neck and round the barrel", p.get_wound().bandaged("neck") > .99 and p.get_wound().bandaged("flank") > .99)
	check("Lil Blunt holds the lead all the while, his gun away", check_led)
	var drank := -1.0
	for i in int(40.0 / DT):
		c.step(DT)
		if c.get_horse_state() == "drink" and c.get_horse_neck().weight > .9:
			drank = i * DT; break
	check("patched, it walks to the water and drinks", drank > 0.0, "%.1f s" % drank)
	check("with the dressing still on", p.is_dressed() and p.get_wound().has_pad("neck_l") and p.get_wound().has_pad("flank_l"))
	check("the lead is out of his hand and the gun is back in both", not c.get_rein_hand().holding() and not c._vm.one_handed and not c._vm.is_down() and c.shoot())
	for i in int(12.0 / DT): c.step(DT)
	check("Logan is back at his mark and the talk begins", c._beat == c.Beat.INVESTIGATE and c._logan.position.distance_to(c.LOGAN_MARK) < .2, c.get_beat_name())
	c.queue_free()
	await get_tree().process_frame


func test_horse_patch_logan_afloat_rows_in_for_the_horse() -> void:
	# Arrange: Logan is out fishing when the horse is shot at the lake
	_purse(1, 0)
	var c := _lake(false, {})
	await get_tree().process_frame
	var b: Ep2LoganSkiff = c._skiff
	c._advance_to(c.Beat.STAGE)
	c._staged = true
	c._player_pos = Vector3(-6.0, 0, 14.0)
	for i in int(75.0 / DT):
		c.step(DT)
		if b.is_fishing_settled(): break
	check("Logan is out on the water", b.is_fishing_settled())
	c._place_horse(Vector3(-6.0, 0, 9.0), 0.0)
	c._wound_lake_horse()
	c._player_pos = Vector3(-6.0, 0, 11.0)
	c.step(DT)
	var pain: Node = c.PAIN.of(c._horse)
	var ran_from: Vector3 = c._horse.position
	check("just shot, it runs off and nobody can take its reins", pain != null and pain.is_fleeing() and not c._can_take_reins())
	pain.set_process(false)
	for i in int(25.0 / DT):
		pain.step(DT)
		if not pain.is_fleeing(): break
	check("it stops lame on the bank, within a walk", not pain.is_fleeing() and ran_from.distance_to(c._horse.position) > 5.0 and c._horse.position.x < -4.0 and c._horse.position.x > -11.0,
		"%.1f m, at %s" % [ran_from.distance_to(c._horse.position), c._horse.position])
	c._player_pos = Vector3(c._horse.position.x, 0, c._horse.position.z + 2.0 * (1.0 if c._horse.position.z < 5.0 else -1.0))
	c.step(DT)
	check("beside the shot horse he can take its reins, but not pay an empty shore", c._can_take_reins() and not c._can_offer_salve())
	check("[E] takes the reins", c.start_rig() and c.get_horse_state() == "led")
	# Act
	var boat: Vector3 = b.boat.position
	var hips: Vector3 = b._pose_world("Hips").origin
	var step := 0.0
	var sail := 0.0
	var t := 0.0
	while not b.is_ashore() and t < 70.0:
		c.step(DT); t += DT
		sail = maxf(sail, b.boat.position.distance_to(boat)); boat = b.boat.position
		var now: Vector3 = b._pose_world("Hips").origin
		step = maxf(step, now.distance_to(hips)); hips = now
	# Assert
	check("he comes in within a minute", b.is_ashore() and t < 60.0, "%.1f s" % t)
	check("rowing and stepping ashore, no jumps", sail < .06 and step < .09, "boat %.3f, body %.3f m/frame" % [sail, step])
	check("the boat is moored where it lives", b.boat.position.distance_to(b.MOOR) < .05 and b._rope.visible)
	_walk_to(c, Vector3(-5.2, 0, 8.4), 40.0)                   # he leads it back up the bank to Logan
	for i in 30: c.step(DT)
	check("now he can be paid", c._can_offer_salve() and c.start_rig())
	for i in int(35.0 / DT): c.step(DT)
	check("the horse is mended and drinking or on its way", c.armory.horse_is_sound() and c.get_horse_state() in ["lead", "drink"], c.get_horse_state())
	check("and Logan goes back to his boat", b.state != b.State.MOORED)
	c.queue_free()
	await get_tree().process_frame


func test_horse_patch_after_the_ridge_and_paid_in_wbtc() -> void:
	_purse(0, 1)
	var c := _lake(true, {"after_day88": true})
	await get_tree().process_frame
	check("the shot horse waits on the shore path, Logan is out on the water", not c._skiff.is_ashore() and c.get_horse_state() == "hurt")
	c._player_pos = c._collide(c._horse.position + Vector3(-1.2, 0, -1.6))
	c.step(DT)
	var t := 0.0
	while not c._skiff.is_ashore() and t < 80.0:
		c.step(DT); t += DT
	check("once he has had his say Logan rows in for it", c._skiff.is_ashore() and not c._meeting.is_open(), "%.0f s" % t)
	check("the reins are there to take", c._can_take_reins() and c.start_rig())
	_walk_to(c, Vector3(-5.2, 0, 8.4), 25.0)
	for i in 45: c.step(DT)
	check("one WBTC pays for it too", c._can_offer_salve() and c.start_rig() and GoldMineSystem.wbtc_balance == 0 and c.armory.half_paid_in == "wbtc")
	check("with half a coin kept as change", c.armory.btc_half_change)
	for i in int(45.0 / DT): c.step(DT)
	check("mended, it drinks", c.armory.horse_is_sound() and c.get_horse_state() == "drink", c.get_horse_state())
	c.queue_free()
	await get_tree().process_frame


func test_horse_patch_sound_horse_changes_nothing() -> void:
	var c := _lake(false, {"arrived_mounted": true})
	await get_tree().process_frame
	c.step(DT)
	check("a sound horse walks itself to the water as before", c.get_horse_state() == "lead" and not c.get_horse_patch().is_wound_open())
	check("nothing to pay for", not c._can_offer_salve() and not c._can_take_reins())
	c.queue_free()
	await get_tree().process_frame


func test_horse_patch_gun_is_away_while_he_leads() -> void:
	# Arrange: every kind of gun in his hands beside a shot horse
	for id in [Ep2ArmoryState.WIN, Ep2ArmoryState.BORCH, Ep2ArmoryState.BOW]:
		var c := _lake(true, {"arrived_mounted": true})
		await get_tree().process_frame
		c.armory.acquire(id)
		c.select_weapon(id)
		for i in 20: c.step(DT)
		var rounds: int = c._vm.gun.rounds
		# Act
		_walk_to(c, c._player_pos + Vector3(0, 0, 4.0), 6.0)
		c.set_aim(true)
		var fired: bool = c.shoot()
		for i in 10: c.step(DT)
		# Assert
		check("%s: leading, no gun is drawn in his hands" % id, c.get_horse_state() == "led" and c._vm.is_down() and not c._vm.rifle.visible)
		check("%s: it neither fires nor aims nor reloads" % id, not fired and not c.reload() and c._vm.gun.rounds == rounds and c._vm.gun.ads < .01)
		var tack: Ep2HorseTack = Ep2HorseTack.of(c._horse)
		c.get_rein_hand().lay()
		var grip: Vector3 = c.get_rein_hand().get_meta("grip")
		check("%s: the lead ends in his fist" % id, c.get_rein_hand().holding() and tack.held > .99 and (c._horse.get_parent_node_3d().global_transform * tack.frame.horse.get_parent_node_3d().transform * tack.frame.horse.transform * tack.fist).distance_to(grip) < .02)
		check("%s: [E] lets go, and the same gun comes back up" % id, c.start_rig() and c.get_horse_state() == "hurt")
		for i in 30: c.step(DT)
		check("%s: in both hands" % id, c.armory.equipped == id and c._vm.rifle.visible and not c._vm.is_down() and not c._vm.one_handed)
		check("%s: and he can take the lead again" % id, c.start_rig() and c.get_horse_state() == "led")
		c.queue_free()
		await get_tree().process_frame


func test_horse_patch_broken_off_work_is_not_paid_twice() -> void:
	# Arrange: paid, and Logan is half way through a horse with two wounds
	_purse(1, 0)
	var c := _lake(true, {"arrived_mounted": true})
	await get_tree().process_frame
	c.armory.wound_horse()
	_walk_to(c, Vector3(-5.2, 0, 8.6), 30.0)
	for i in 45: c.step(DT)
	var p: Ep2HorsePatch = c.get_horse_patch()
	check("two wounds: paid and started", c._can_offer_salve() and c.start_rig() and c.armory.horse_care_paid)
	for i in int(40.0 / DT):
		c.step(DT)
		if p.phase == p.Phase.WORK and p._t > p.FLANK_FROM: break
	check("half way the horse is not healed yet", c.armory.horse_wounds == 2 and p.get_wound().has_pad("neck_l"))
	# Act: it is broken off
	c._break_off_patch()
	c.step(DT)
	check("the wounds are open again and no linen is left half on", c.get_horse_state() == "led" and p.is_wound_open() and p.get_wound().blood_left("neck_l") > .9 and not p.get_wound().has_pad("neck_l") and p.props_out().is_empty())
	var copy := Ep2ArmoryState.post_hideout()
	copy.restore(JSON.parse_string(JSON.stringify(c.armory.snapshot())))
	check("a save keeps that it is paid for", copy.horse_care_paid and copy.horse_wounds == 2)
	# Act: again, with an empty purse
	check("the second start takes no coin", c.start_rig() and GameManager.purse_balance("btc") == 0 and c.armory.btc_half_change)
	for i in int(45.0 / DT):
		c.step(DT)
		if c.armory.horse_is_sound(): break
	check("both wounds are healed in one moment", c.armory.horse_is_sound() and not c.armory.horse_care_paid and p.phase == p.Phase.WORK)
	check("all four holes are dressed", ["neck_l", "neck_r", "flank_l", "flank_r"].all(func(k: String) -> bool: return p.get_wound().has_pad(k)))
	c.queue_free()
	await get_tree().process_frame


func test_horse_patch_linen_survives_a_reload() -> void:
	# Arrange
	var st := Ep2ArmoryState.post_hideout()
	st.wound_horse()
	st.patch_horse()
	var back := Ep2ArmoryState.post_hideout()
	back.restore(JSON.parse_string(JSON.stringify(st.snapshot())))
	# Act
	var c: LogansLakeChamber = LAKE.instantiate() as LogansLakeChamber
	c.handoff = {"arrived_mounted": true}
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(back)
	c.setup(0, [], 0)
	await get_tree().process_frame
	c.step(DT)
	var w: Ep2HorseWound = c.get_horse_patch().get_wound()
	# Assert
	check("after a reload the sound horse still wears its linen", back.horse_is_sound() and w.has_pad("neck_l") and w.has_pad("flank_r") and w.bandaged("neck") > .99 and w.bandaged() > .99)
	check("and no blood", w.blood_left("neck_l") == 0.0 and w.blood_left("flank_l") == 0.0)
	# Act: shot again
	c._wound_lake_horse()
	c.step(DT)
	check("shot again, the new wound shows and the old linen is off", w.blood_left("flank_l") > .9 and not w.has_pad("flank_l") and w.bandaged() == 0.0)
	back.take_horse("white", Ep2ArmoryState.FROM_DUDE)
	c.get_horse_patch().show_wounds(back.horse_wounds, back.horse_dressed)
	check("another horse wears none of it", back.horse_dressed == 0 and w.bandaged() == 0.0 and w.blood_left("flank_l") == 0.0)
	c.queue_free()
	await get_tree().process_frame
