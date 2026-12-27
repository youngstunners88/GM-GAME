extends Node3D
## Six things in the town: Rich speaks only to a man standing before him, the prices on his walls are the counter's, everything he sells is
## one tap away, Dude talks and gestures from the saddle, a horse can be
## mounted at any time, and Inferno talks with his face clear of his rifle and his right hand free.
##   godot --headless --path . res://tests/ep2_founder_notes_1224_test.tscn -- only=rich,prices,counter,dude,mount,inferno
const D := 1.0 / 30.0
var checks := 0
var failures := 0


func check(label: String, ok: bool, note: String = "") -> void:
	checks += 1
	if not ok: failures += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, note])


func _ready() -> void:
	var only: PackedStringArray = ["rich", "prices", "counter", "dude", "mount", "inferno"]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="): only = a.substr(5).split(",")
	for part in only:
		print("-- ", part.to_upper())
		await call("_test_" + part)
	print("EP2_FOUNDER_NOTES_1224: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(mini(failures, 1))


func _town() -> GoldTownChamber:
	GameManager.personal_armory = {}
	var c: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	return c


func _at(x: float, z: float, y: float = 0.0) -> Vector3:
	return Ep2GoldTown.local_to_world("Bldg_Armory", Vector3(x, y, z))


func _run(c: GoldTownChamber, seconds: float) -> void:
	for i in roundi(seconds / D): c.step(D)


func _test_rich() -> void:
	var c: GoldTownChamber = _town()
	var spoken: Array = []
	c.captioned.connect(func(who: String, text: String) -> void: spoken.append([who, text]))
	c.line_spoken.connect(func(id: String) -> void: if id.begins_with("town_trade"): spoken.append(["RICH", id]))
	c._player_pos = _at(8.0, 6.0)
	c._advance_to(GoldTownChamber.Beat.TIP)
	_run(c, 5.0)
	spoken.clear()
	var early: Array = []
	for p in [[7, 3], [7, -4], [7, -10], [7, -14], [3, -13], [0.4, -12.6], [0, -16], [0, -30], [-3, -13], [-7, -14], [-7, -8], [-7, 2], [0, 4], [0, 1.0]]:
		c._player_pos = _at(p[0], p[1])
		_run(c, 0.8)
		if c.get_beat_name() != "TIP": early.append(p)
	check("round the outside of the Armory, behind it too, Rich's scene does not start", early.is_empty(), str(early))
	check("...and neither he nor Utah says a word", not spoken.any(func(l: Array) -> bool: return l[0] in ["RICH", "UTAH"]), str(spoken))
	c._player_pos = _at(0.4, -3.1, Ep2ArmoryUpstairs.FLOOR_UP)
	check("standing over his head upstairs is not standing before him", not c._before_rich())
	c._player_pos = _at(0.2, -2.6)
	_run(c, 0.5)
	check("in at the door and before his counter, he speaks", c.get_beat_name() == "ARMORY" and spoken.any(func(l: Array) -> bool: return l[0] == "RICH"), str(spoken))
	var intro: Ep2ArmoryIntro = c.get_intro()
	if intro != null:
		var t: float = 0.0
		while intro.shown_lines.size() < 2 and t < 40.0:
			_run(c, 0.2)
			t += 0.2
		c._player_pos = _at(7.0, -4.0)
		_run(c, 9.0)                                   # the sentence he is in may end
		var said: int = intro.shown_lines.size()
		_run(c, 15.0)
		check("walk out on him and he stops talking", intro.shown_lines.size() == said and intro.is_waiting_for_customer(), "%d lines, then %d" % [said, intro.shown_lines.size()])
		check("...and does not keep Dude from talking meanwhile", not intro.has_the_floor())
		c._player_pos = _at(0.2, -2.6)
		_run(c, 8.0)
		check("come back and he goes on where he left off", intro.shown_lines.size() > said)
	c.queue_free()
	await get_tree().process_frame


func _test_prices() -> void:
	var c: GoldTownChamber = _town()
	var bad: Array = []
	var up: Ep2ArmoryUpstairs = c._upstairs
	check("the showroom is there", up != null)
	if up != null:
		for id in up.shown:
			var want: int = int(Ep2ArmoryState.shop_item(id)["price"])
			var label: Label3D = up.shown[id].get_node("Price")
			if label.text != Ep2ArmoryUpstairs.price_words(want): bad.append([id, label.text, want])
		check("every weapon he sells hangs there with a price", up.shown.size() == Ep2ArmoryUpstairs.weapons().size() and bad.is_empty(), str(bad))
		c.armory.acquire(Ep2ArmoryState.WIN)
		up.refresh(c.armory)
		check("a gun Lil Blunt already has is marked as his, not priced", up.shown[Ep2ArmoryState.WIN].get_node("Price").text == Ep2ArmoryUpstairs.YOURS)
		c.armory.confiscate_firearms()
		up.refresh(c.armory)
		check("...and priced again when the Sheriff has it and Rich would sell another", up.shown[Ep2ArmoryState.WIN].get_node("Price").text != Ep2ArmoryUpstairs.YOURS)
	for row in Ep2ArmoryState.SHOP:
		for t in ["btc", "wbtc"]:
			if Ep2ArmoryState.price_in(int(row.price), t) != int(row.price): bad.append([row.id, t])
	check("BTC and WBTC both cost what the wall says", bad.is_empty(), str(bad))
	c.queue_free()
	await get_tree().process_frame


func _test_counter() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var shop := Ep2ArmoryShop.new()
	layer.add_child(shop)
	var st := Ep2ArmoryState.new()
	st.river_gear = true
	st.sniper_owned = true
	shop.open_shop(st, 99)
	shop.grace = 0.0
	var asked: Array = []
	shop.buy_requested.connect(func(id: String, _p: int, _t: String) -> void: asked.append(id))
	for screen in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(844, 390), Vector2i(667, 375), Vector2i(390, 844), Vector2i(1024, 768)]:
		get_window().size = screen
		for f in 3: await get_tree().process_frame
		var panel := Rect2(Vector2.ZERO, shop.size)
		var bad: Array = []
		for i in Ep2ArmoryState.SHOP.size():
			var r: Rect2 = shop.row_rect(i)
			var b: Button = shop._rows[i]
			if not panel.encloses(r) or r.size.y < 33.9 or r.size.x < 60.0 or not b.visible or not b.get_rect().is_equal_approx(r): bad.append([i, r])
			if shop.case_shown() and r.intersects(shop.showcase_rect()): bad.append([i, "case"])
			for k in range(i + 1, Ep2ArmoryState.SHOP.size()):
				if r.intersects(shop.row_rect(k)): bad.append([i, k])
		check("%dx%d: all %d things for sale are on screen together, none over another" % [screen.x, screen.y, Ep2ArmoryState.SHOP.size()], bad.is_empty(), str(bad))
	get_window().size = Vector2i(1280, 720)
	for f in 3: await get_tree().process_frame
	var wrong: Array = []
	for i in Ep2ArmoryState.SHOP.size():
		var id: String = Ep2ArmoryState.SHOP[i]["id"]
		asked.clear()
		var can: bool = shop._available(Ep2ArmoryState.SHOP[i])
		await _click(shop.get_global_transform() * shop.row_rect(i).get_center())
		if asked != ([id] if can else []): wrong.append([id, can, asked.duplicate()])
	check("one real click on a card buys exactly that thing, and nothing that is locked or owned", wrong.is_empty(), str(wrong))
	var reached: Dictionary = {}
	for start in Ep2ArmoryState.SHOP.size():
		for way in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			shop.index = start
			shop.move_highlight(way)
			reached[shop.index] = true
	check("the arrow keys reach every card too", reached.size() == Ep2ArmoryState.SHOP.size(), str(reached.size()))
	var crate: WeakRef = weakref(shop._card_art(Ep2ArmoryState.GATE_ITEM))
	check("the Shipment's picture stays loaded between draws", crate.get_ref() != null)
	check("every card has its picture", shop.cards().all(func(card: Array) -> bool: return shop._card_art(str(Ep2ArmoryState.SHOP[card[0]]["id"])) != null))
	layer.queue_free()
	await get_tree().process_frame


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)
		await get_tree().process_frame


func _riding_yard() -> Ep2StableYard:
	GameManager.dude_free_bud_claimed = false
	var yard: Ep2StableYard = Ep2StableYard.build(self, [], [])
	yard._ride_next = 0.0
	var far := Vector3(8.0, 0.0, 1222.0)
	for i in 6000:
		yard.step(D, far)
		if yard._ride_state == "ride" and yard._ride_along > 4.0: break
	return yard


func _test_dude() -> void:
	var yard: Ep2StableYard = _riding_yard()
	check("Dude is out on his horse", yard._ride_state == "ride")
	var rig: Ep2ContactRig = Ep2ContactRig.of(yard.actors[0])
	var g: Ep2NpcGesture = yard._dude_gesture
	g.set_process(false)
	for side in [Vector3(0.6, 0.0, 6.0), Vector3(-1.5, 0.0, -6.0)]:
		yard._conv_active = false
		yard._greeted = false
		yard._auto_armed = true
		var visitor: Vector3 = yard.horses[0].position + side
		check("Lil Blunt comes up and Dude speaks from the saddle", yard.try_auto_greet(visitor) and yard.conversation_active() and yard.is_dude_riding())
		var kinds: Dictionary = {}
		var worst_rein: float = 0.0
		var moved: float = 0.0
		var from: Vector3 = yard.horses[0].position
		var faced: float = 0.0
		var t: float = 0.0
		while yard.conversation_active() and t < 60.0:
			yard.step(D, visitor)
			g.tick(D)
			t += D
			if g.raised() > 0.95: kinds[g.drawn()] = true
			rig.begin()
			moved = maxf(moved, yard.horses[0].position.distance_to(from))
			if t > 1.0:
				var rein: Vector3 = yard.rider.frame.on("spine") * Ep2DudeRider.REIN_HAND
				worst_rein = maxf(worst_rein, rig.at("LeftHand").distance_to(rein))
			if t > 4.5: faced = maxf(faced, _face_off(yard, rig, visitor))
		check("...the horse stands while he talks", moved < 0.05, "(%.2f m)" % moved)
		check("...he uses at least four different gestures", kinds.size() >= 4, str(kinds.keys()))
		check("...his left hand stays on the reins", worst_rein < 0.05, "(%.3f m)" % worst_rein)
		check("...and he looks at Lil Blunt", faced < 35.0, "(%.0f deg off)" % faced)
	var gone := Vector3(8.0, 0.0, 1222.0)
	for i in 6000:
		yard.step(D, gone)
		if yard._ride_state == "": break
	check("afterwards he finishes his ride and gets down", yard._ride_state == "" and yard.actors[0].position.y < 0.1)
	var silent: Array = []
	for id in Ep2StableYard.CONV_LINES:
		if Ep2StableYard.CONV_LINES[id][0] == "DUDE" and (Ep2NpcGesture.CUES.get(id, []) as Array).size() < 2: silent.append(id)
	check("every line of his has at least two gestures", silent.is_empty(), str(silent))
	yard.queue_free()
	await get_tree().process_frame


## Degrees between where his face points and Lil Blunt, over the ground.
func _face_off(_yard: Ep2StableYard, rig: Ep2ContactRig, visitor: Vector3) -> float:
	var fwd: Vector3 = rig._to.basis * rig.skel.get_bone_global_pose(rig._b["Head"]).basis * rig._head_forward()
	var to: Vector3 = visitor - rig.at("Head")
	return rad_to_deg(absf(Vector2(fwd.x, fwd.z).angle_to(Vector2(to.x, to.z))))


func _test_mount() -> void:
	var yard: Ep2StableYard = _riding_yard()
	var beside: Vector3 = yard.horses[Ep2StableYard.RAIL].position + Vector3(1.5, 0.0, 0.0)
	check("a horse can be mounted while Dude is out riding", yard.is_dude_riding() and yard.mount_candidate(beside) == Ep2StableYard.RAIL)
	var waits: int = 0
	var frames: int = 0
	yard._ride_next = 0.0
	for i in roundi(150.0 / D):
		yard.step(D, Vector3(8.0, 0.0, 1222.0))
		frames += 1
		if yard.mount_candidate(beside) < 0: waits += 1
	check("...at every moment of two and a half minutes", waits == 0, "(refused %d of %d frames)" % [waits, frames])
	yard._ride_state = ""
	check("Dude's own horse is still his", yard.mount_candidate(yard.horses[0].position + Vector3(0.3, 0.0, 0.0)) < 0)
	yard.queue_free()
	await get_tree().process_frame


func _test_inferno() -> void:
	var c: GoldTownChamber = _town()
	c.skip_armory_intro()
	var bull: Ep2Actor = c.get_bull()
	var hero: Ep2BullHero = bull.get_node_or_null("BullHero")
	check("he has hands to talk with", hero != null and hero.speak != null)
	var bad: Array = []
	for id in Ep2BullSpeak.CUES:
		var row: Dictionary = Ep2TownVoiceBank.LINES.get(id, {})
		for cue in Ep2BullSpeak.CUES[id]:
			if str(row.get("speaker", "")) != "inferno" or not str(cue[2]) in str(row.get("text", "")): bad.append([id, cue[2]])
	check("every gesture lands on words he says", bad.is_empty(), str(bad))
	bull.visible = true
	c._bull_task = "greeted"
	bull.position = Vector3(0.0, 0.0, 1440.0)
	c._player_pos = bull.position + Vector3(0.0, 0.0, 2.6)
	bull.face_point(c._player_pos)
	bull.play(GoldTownChamber.BULL_IDLE, 1.0, 0.0)
	await _drawn(c, 2.5)
	var head: Vector3 = bull.head_world()
	var clear: float = INF
	for i in 21:
		var p: Vector3 = hero.hip.rifle_xf * Vector3(0.0, 0.04, lerpf(-0.6, 0.6, i / 20.0))
		clear = minf(clear, Vector2(p.x - head.x, p.y - head.y).length())
	check("standing, his rifle is nowhere before his face", clear > 0.32, "(%.2f m from his head, seen from the front)" % clear)
	check("...it is still in his left hand", hero.hip.left_error < 0.03, "(%.3f m)" % hero.hip.left_error)
	c._start_show(c._caption_steps(GoldTownChamber.BULL_BACK_LINES), false)
	var kinds: Dictionary = {}
	var miss: float = 0.0
	for i in 70:
		await _drawn(c, 0.1)
		if hero.speak.raised() > 0.99:
			kinds[hero.speak.drawn()] = true
			miss = maxf(miss, hero.speak.wrist.distance_to(hero.speak.wrist_goal))
	check("he points, opens his hand and waves Lil Blunt along as he talks", kinds.has("point") and kinds.has("open") and kinds.has("beckon"), str(kinds.keys()))
	check("...his hand really gets there", miss < 0.05, "(%.3f m)" % miss)
	bull.walk_to(bull.position + Vector3(0.0, 0.0, -4.0), 1.4)
	await _drawn(c, 1.0)
	check("walking off he still has it upright in his left hand", bull.is_walking() and hero.hip.easy >= 0.99 and hero.hip.left_error < 0.03, "(%.3f m)" % hero.hip.left_error)
	var hide: Array = bull.skeleton.find_children("*", "MeshInstance3D", false, false).filter(func(m: MeshInstance3D) -> bool: return m.get_surface_override_material(0) is ShaderMaterial)
	check("his skin is drawn by the hide shader", not hide.is_empty())
	c.queue_free()
	await get_tree().process_frame


func _drawn(c: GoldTownChamber, seconds: float) -> void:
	for i in roundi(seconds / D):
		c.step(D)
		if i % 3 == 2: await get_tree().process_frame
	await get_tree().process_frame
