extends Node
## EP2 BAR FIXES: Rich sells again after his lesson and Utah keeps the Gatling until the sale is over; everyone who drinks in the saloon holds the
## glass and drinks from it; Inferno waits and talks at the bar with the rifle upright in his left fist and his right arm free.
##   godot --headless --fixed-fps 60 --path . res://tests/ep2_bar_fixes_test.tscn   -> EP2_BAR_FIXES: N checks, 0 FAIL
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const DT := 1.0 / 60.0
var n := 0
var bad := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	n += 1
	bad += 0 if ok else 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, "" if ok else detail])


func _town() -> GoldTownChamber:
	GameManager.reset_session()
	GameManager.personal_armory = {}
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	return c


func _until(c: GoldTownChamber, done: Callable, seconds: float) -> bool:
	for i in int(seconds / DT):
		if done.call():
			return true
		c.step(DT)
	return done.call()


func _ready() -> void:
	await _rich_and_utah()
	await _drinkers()
	await _inferno()
	GameManager.reset_session()
	print("EP2_BAR_FIXES: %d checks, %d FAIL" % [n, bad])
	get_tree().quit(1 if bad else 0)


func _rich_and_utah() -> void:
	print("-- Rich and Utah")
	var c: GoldTownChamber = _town()
	await get_tree().process_frame
	GameManager.purse_add("btc", 20)
	var counter: Vector3 = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	c._player_pos = counter
	c._advance_to(GoldTownChamber.Beat.ARMORY)
	var intro: Ep2ArmoryIntro = c.get_intro()
	var invited := func() -> bool: return intro.shown_lines.any(func(l: Array) -> bool: return "not for sale" in l[1])
	check("the lesson ends with the counter open, not with the invitation", _until(c, func() -> bool: return intro.stage == Ep2ArmoryIntro.Stage.TRADE, 90.0) and not invited.call(),
		Ep2ArmoryIntro.Stage.keys()[intro.stage])
	_until(c, func() -> bool: return false, 6.0)
	check("Utah gives him time to ask for something", not invited.call())
	c.start_rig()
	check("Rich trades", c.is_shop_open())
	_until(c, func() -> bool: return false, 60.0)
	check("Utah waits a whole minute while the counter is open", c.is_shop_open() and not invited.call())
	check("he can buy", c.buy("river_gear", 0, "btc") and c.buy("rifle_ammo", 0, "btc"))
	c._close_shop()
	check("then Utah invites him out to the Gatling", _until(c, invited, 20.0))
	# --- he remembers something once Utah has gone out
	_until(c, func() -> bool: return intro.stage == Ep2ArmoryIntro.Stage.GATLING_WAIT, 40.0)
	c._player_pos = counter
	_until(c, func() -> bool: return false, Ep2ArmoryIntro.FOLLOW_WAIT_MAX + 5.0)
	check("he goes back to the counter: Utah waits at the post", intro.stage == Ep2ArmoryIntro.Stage.GATLING_WAIT, Ep2ArmoryIntro.Stage.keys()[intro.stage])
	c.skip_armory_intro()
	# --- and after the visit is over
	for b in ["MINISTER2", "STABLES", "GEARED"]:
		c._player_pos = Ep2GoldTown.door_world("Bldg_Armory", 6.0)
		c._show_active = false
		c._advance_to(GoldTownChamber.Beat[b])
		_until(c, func() -> bool: return c._free_to_act(), 30.0)
		c._player_pos = counter
		_until(c, func() -> bool: return false, 0.5)
		check("%s: the offer to trade is on the screen at the counter" % b, "Trade with Rich" in c.get_hud()._search.text, c.get_hud()._search.text)
		c.start_rig()
		check("%s: Rich still sells" % b, c.is_shop_open() and c.buy("rifle_ammo", 0, "btc"))
		c._close_shop()
		check("%s: Rich comes back behind his counter" % b, _until(c, func() -> bool: return c._rich_brain.spot == "counter_rich", 40.0), c._rich_brain.spot)
	c._player_pos = Ep2GoldTown.door_world("Bldg_Armory", 6.0)
	_until(c, func() -> bool: return false, 0.5)
	check("the offer goes away with him, and Rich goes back to work", not "Trade" in c.get_hud()._search.text and not c._rich_brain.directed)
	c.queue_free()
	await get_tree().process_frame


func _drinkers() -> void:
	print("-- the drinkers")
	var c: GoldTownChamber = _town()
	await get_tree().process_frame
	var crowd: Ep2TownPeople = c.get_people()
	for pair in [["lady", 2], ["clerk", 3], ["rancher", 4], ["dressmaker", 5], ["grandma", 6]]:
		crowd.seat_drinker(crowd.person(pair[0]), pair[1])
	for id in ["lady", "clerk", "rancher", "dressmaker", "grandma", "bald_worker", "grandmother", "grandfather", "oldtimer"]:
		var p: Ep2TownPeople.Person = crowd.person(id)
		var sk: Skeleton3D = p.folk.model.find_children("*", "Skeleton3D", true, false)[0]
		var hold: Ep2GlassHold = sk.get_node_or_null("GlassHold") as Ep2GlassHold
		var glass: Node3D = hold.glass if hold != null else null
		check("%s has a glass, a hand with fingers and a hold on it" % id, glass != null and hold != null and sk.find_bone("RightHandIndex3") >= 0)
		if glass == null or hold == null:
			continue
		var player: AnimationPlayer = p.folk.anim_player()
		player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		player.advance(p.folk.clip_blend + 0.1)
		var beats: Array = player.get_animation(player.current_animation).get_meta("lift")
		var upright := 1.0
		var foot := Vector3.INF
		var slip := 0.0
		var off_lips := 0.0
		var tipped := 0.0
		var step := 0.0
		var was := Vector3.INF
		for i in 90:
			var t: float = player.current_animation_length * i / 90.0
			player.seek(t, true)
			sk.advance(DT) if sk.has_method("advance") else sk.force_update_all_bone_transforms()
			await get_tree().process_frame
			slip = maxf(slip, hold.grip_error)
			if was.is_finite():
				step = maxf(step, glass.global_position.distance_to(was))
			was = glass.global_position
			if t < beats[0] - 0.1:
				upright = minf(upright, glass.global_basis.y.normalized().y)
				foot = glass.global_position
			elif t > beats[1] + 0.05 and t < beats[2] - 0.05:
				off_lips = maxf(off_lips, hold.rim.distance_to(hold.mouth))
				tipped = maxf(tipped, -glass.global_basis.y.normalized().dot(p.folk.global_basis.z))
		var kind: String = Ep2GoldTown.saloon_seats()[p.seat]["kind"]
		check("%s: at rest the glass is upright" % id, upright > 0.999, "%.3f" % upright)
		if kind != "balcony":
			var top: float = Ep2DrinkPose.TABLE_TOP + 0.06 if kind == "table" else 1.20
			check("%s: ...and stands on the %s" % [id, kind], absf(foot.y - top) < 0.012, "%.3f above it" % (foot.y - top))
		check("%s: the rim is on the lips through the swallow" % id, off_lips < 0.012, "%.3f m" % off_lips)
		check("%s: ...and the glass tips toward the mouth" % id, tipped > 0.5, "%.2f" % tipped)
		check("%s: the glass never leaves the hand" % id, slip < 0.02, "%.3f m" % slip)
		check("%s: ...and never jumps" % id, step < 0.12, "%.3f m in %.2f s" % [step, player.current_animation_length / 90.0])
	crowd._stop_drinking(crowd.person("lady"))
	await get_tree().process_frame
	await get_tree().process_frame
	check("she gets up without it", crowd.person("lady").folk.find_children("Glass", "Node3D", true, false).is_empty())
	c.queue_free()
	await get_tree().process_frame


func _inferno() -> void:
	print("-- Inferno at the bar")
	var c: GoldTownChamber = _town()
	await get_tree().process_frame
	c.skip_armory_intro()
	c._minister_task = ""
	c.get_opponent().position = Ep2GoldTown.DROP_POINT
	var bull: Ep2Actor = c.get_bull()
	bull.visible = true
	c._player_pos = Ep2GoldTown.door_world("Bldg_Saloon", 9.0)
	c._advance_to(GoldTownChamber.Beat.DRINKS)
	bull.position = Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(0.9, 0.0, -6.6))
	c._bull_route([Ep2GoldTown.local_to_world("Bldg_Saloon", GoldTownChamber.BULL_AT_BAR)], 1.4)
	var hero: Ep2BullHero = bull.get_node("BullHero")
	for i in 60 * 6:
		c.step(DT)
		await get_tree().process_frame
	_stance("waiting for him", bull, hero)
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Saloon", GoldTownChamber.BAR_SPOT)
	var spoke := {}
	c.line_spoken.connect(func(id: String) -> void: spoke[id] = true)
	var laid := false
	var t := 0.0
	while t < 60.0 and not spoke.has("town_inferno_license_1"):
		c.step(DT)
		await get_tree().process_frame
		laid = laid or hero.rifle_at_bar()
		t += DT
	check("he still lays it down for the drink", laid and c._bull_drank)
	for i in 60:
		c.step(DT)
		await get_tree().process_frame
	_stance("talking to him", bull, hero)
	var to: Vector3 = c._player_pos - bull.global_position
	check("...turned to Lil Blunt, not to the bar", absf(angle_difference(bull.rotation.y, atan2(to.x, to.z))) < 0.35, "%.2f rad off" % angle_difference(bull.rotation.y, atan2(to.x, to.z)))
	c.queue_free()


func _stance(when: String, bull: Ep2Actor, hero: Ep2BullHero) -> void:
	var sk: Skeleton3D = bull.skeleton
	var up: Vector3 = hero.rifle.global_basis.z.normalized()
	var left: Vector3 = Basis(Vector3.UP, bull.rotation.y) * Vector3.RIGHT
	check("%s: the rifle stands upright, leaning a little away from his head" % when, hero.rifle.visible and up.y > 0.93 and up.dot(left) > 0.12, "%s lean %.2f" % [up, up.dot(left)])
	check("%s: his left fist is on the wrist of the stock" % when, hero.hip.left_error < 0.02, "%.3f m" % hero.hip.left_error)
	var right: Vector3 = Ep2SpatialFit.bone_world(sk, sk.find_bone("RightHand")).origin
	var hips: Vector3 = Ep2SpatialFit.bone_world(sk, sk.find_bone("Hips")).origin
	check("%s: his right arm is off the rifle" % when, is_nan(hero.hip.right_error) and right.distance_to(hero.rifle.global_transform * Ep2BullHipFire.WRIST_GRIP) > 0.45)
	var chest: Vector3 = Ep2SpatialFit.bone_world(sk, sk.find_bone("neck")).origin - hips
	check("%s: he stands straight, not bent over the bar" % when, chest.normalized().y > 0.95, "%.2f" % chest.normalized().y)
