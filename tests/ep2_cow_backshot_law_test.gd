extends "res://tests/ep2_town_law_test.gd"
## Cow fine, back-shot sentence and planted hooves. Run: godot --headless res://tests/ep2_cow_backshot_law_test.tscn


func _ready() -> void:
	_cow_fine()
	_back_shot()
	_hooves()
	_shot_train()
	print("EP2_COW_BACKSHOT_LAW: %s" % ("ALL PASS" if _fail == 0 else "%d FAILED" % _fail))
	get_tree().quit(1 if _fail else 0)


## Who moves his mouth to `id` right now: the models' file names, one per mouth.
func _saying(id: String) -> Array:
	var who: Array = []
	for m in Ep2Mouth._all:
		if m.line == id:
			who.append(m.who)
	return who


func _check_mouth(id: String) -> void:
	var wrong: Array = []
	for m in Ep2Mouth._all:
		m.tick(0.02)
		if m.is_talking() and not m.who in Ep2Mouth.CAST.get(Ep2Mouth.speaker_of(m.line), []):
			wrong.append(m.who + ":" + m.line)
	_check("%s: the Sheriff's mouth says it, no other" % id, _saying(id) == ["sheriff_walk"], str(_saying(id)))
	_check("%s: nobody mouths another person's line" % id, wrong.is_empty(), str(wrong))
	_check("%s: with its own mouth track" % id, Ep2LipTracks.LINES.has(id)
		and absf(Ep2LipTracks.track(id).length() / 2.0 / Ep2LipTracks.FPS - Ep2TownVoiceBank.stream(id).get_length()) <= 0.2)


## [id, second] of every recorded line the room speaks, by the law's own clock.
func _listen(c: GoldTownChamber) -> Array:
	var spoken: Array = []
	c.line_spoken.connect(func(id: String) -> void: spoken.append([id, c.get_town_law()._time]))
	return spoken


## The next line starts only after `id` has been heard to its end.
func _check_uncut(spoken: Array, id: String) -> void:
	for i in spoken.size():
		if spoken[i][0] == id:
			var gap: float = float(spoken[i + 1][1]) - float(spoken[i][1]) if i + 1 < spoken.size() else INF
			_check("%s is heard to its end" % id, gap >= Ep2TownVoiceBank.stream(id).get_length(), "next line %s after %.2f s" % [spoken[i + 1][0] if i + 1 < spoken.size() else "-", gap])
			return
	_check("%s is spoken" % id, false, str(spoken))


func _shot_train() -> void:
	print("-- TRAIN SHOUT")
	var c: GoldTownChamber = _fresh()
	GameManager.set_town_standing("cold")                    # the passers-by have something to say too
	var spoken: Array = _listen(c)
	c._train_fined()
	_run(c, 0.2)
	_check("not under the gun", spoken.is_empty())
	_until(c, 2.0, func() -> bool: return not spoken.is_empty())
	_check_mouth("town_law_train")
	for p in c.get_people().people:
		if p.id == "grandma":
			c._player_pos = p.folk.position + Vector3(0.0, 0.0, 2.6)
	_run(c, 12.0)
	_check_uncut(spoken, "town_law_train")
	_check("the passer-by still gets her say afterwards", spoken.any(func(l: Array) -> bool: return str(l[0]).begins_with("town_cold_")), str(spoken))
	_retire(c)


func _cow_fine() -> void:
	print("-- COW")
	GameManager.ep2_ufo_cow_done = false
	GameManager.purse_add_btc(20.0)
	var c: GoldTownChamber = _fresh()
	var law: Ep2TownLaw = c.get_town_law()
	var cow: Node3D = c._ufo.friend
	c._player_pos = cow.position + c._ufo.position + Vector3(6.0, 0.0, 6.0)
	c._player_pos.y = 0.0
	_run(c, 0.2)
	var spoken: Array = _listen(c)
	var before: int = GameManager.purse_balance("btc")
	_check("shot fired at the cow", _fire_at(c, cow.global_position + Vector3(0.0, 1.0, 0.0)))
	_check("the cow is hit", law.cow_hits == 1, str(law.last_shot.get("kind", "")))
	_check_mouth("town_law_cow")
	_check("7 BTC charged", before - GameManager.purse_balance("btc") == 7 and law.last_fine == 7)
	_run(c, 1.2)
	_fire_at(c, cow.global_position + Vector3(0.0, 1.0, 0.0))
	_check("one bill per burst", law.cow_fines == 1)
	_check("no arrest for a cow", law.law_state == "idle")
	GameManager.purse_spend_btc(GameManager.purse_btc_balance())
	GameManager.purse_add("eth", 300)
	_run(c, 9.0)
	_check_uncut(spoken, "town_law_cow")
	var eth: int = GameManager.purse_balance("eth")
	_fire_at(c, cow.global_position + Vector3(0.0, 1.0, 0.0))
	_check("paid in ETH when the BTC is short", law.last_fine_tender == "eth" and eth - GameManager.purse_balance("eth") == 210, "%s %d" % [law.last_fine_tender, GameManager.purse_balance("eth")])
	_retire(c)


func _back_shot() -> void:
	print("-- BACK SHOT")
	var c: GoldTownChamber = _fresh()
	var law: Ep2TownLaw = c.get_town_law()
	c.armory.acquire(Ep2ArmoryState.REM)
	c._player_pos = Ep2GoldTown.door_world("Bldg_Saloon", 4.0)
	c._advance_to(GoldTownChamber.Beat.SQUARE_UP)
	_until(c, 20.0, func() -> bool: return c._opp.position.x < 3.5 and c._opp.is_walking())
	var ahead: Vector3 = Vector3(sin(c._opp.rotation.y), 0.0, cos(c._opp.rotation.y))
	c._player_pos = c._opp.position - ahead * 4.0
	c._player_pos.y = 0.0
	var spoken: Array = _listen(c)
	_fire_at(c, c._opp.position + Vector3(0.0, 1.2, 0.0))
	_check_mouth("town_law_backshot")
	_check("sentenced at once", law.sentences == 1 and law.is_in_cell(), "%s %s" % [law.law_state, str(law.last_shot.get("id", ""))])
	_check("he is in the cell", law.player_in_cell())
	_check("irons confiscated", c.armory.firearms_confiscated)
	_until(c, Ep2TownLaw.CELL_SECONDS + 5.0, func() -> bool: return law.law_state == "release")
	_check_mouth("town_law_patched")
	_check_uncut(spoken, "town_law_backshot")
	_check("released after his time", _until(c, Ep2TownLaw.CELL_SECONDS + 30.0, func() -> bool: return law.law_state == "idle"), law.law_state)
	_check("the stranger stands again", not c._opp.dead)
	_check("irons back for the draw", not c.armory.firearms_confiscated)
	c._player_pos = GoldTownChamber.DUEL_MARK
	_check("the draw still happens", _until(c, 40.0, func() -> bool: return c._beat == GoldTownChamber.Beat.DRAW), str(c._beat))
	_run(c, 6.5)
	_check_uncut(spoken, "town_law_patched")
	_retire(c)


func _hooves() -> void:
	print("-- HOOVES")
	GameManager.ep2_ufo_cow_done = false
	var u := Ep2UfoAbduction.new()
	add_child(u)
	u.build()
	u.manual = true
	_check("the cow has her skeleton", u.friend_rig != null)
	if u.friend_rig == null:
		return
	for i in 60:
		u.step_friend(1.0 / 60.0)
	u.friend_state = "watching"
	u._friend_yaw_goal = u.friend.rotation.y + 1.4
	u._friend_turn_t = 99.0
	var yaw: float = u.friend.rotation.y
	var worst: float = 0.0
	var last: Dictionary = {}
	for i in 360:
		u.step_friend(1.0 / 60.0)
		var sliding := 0
		for leg in Ep2CowRig.LEGS:
			var at: Vector3 = u.friend_rig.hoof_at(leg)
			if last.has(leg) and not u.friend_rig._swing.has(leg) and absf(at.y - (last[leg] as Vector3).y) < 0.002:
				sliding += 1
				worst = maxf(worst, Vector2(at.x - (last[leg] as Vector3).x, at.z - (last[leg] as Vector3).z).length())
			last[leg] = at
	_check("she turned", absf(u.friend.rotation.y - yaw) > 0.3, str(u.friend.rotation.y - yaw))
	_check("she took steps to do it", u.friend_rig.steps_taken >= 4, str(u.friend_rig.steps_taken))
	_check("a standing hoof stays put (under 1.5 cm a frame)", worst < 0.015, "%.4f" % worst)
