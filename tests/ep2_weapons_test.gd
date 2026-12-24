extends Node
## WEAPON TABS SHOW ONLY WHAT LIL BLUNT HAS, THE PICKAXE TAB, AND RICH & UTAH'S SHOP ORDER (founder 2026-11-07; skill ep2-build-logic).
## Asserts what the player sees: the tab strip at Rich's counter (Ep2ArmoryShop: its tabs and their visible buttons, the case), the cards and every
## word Tabs draws (Ep2WeaponSelector.drawn_text), the counter's rows from the top, and the chain that locks them.
## Run: .godot-cache/Godot_v4.3-stable_linux.x86_64 --headless res://tests/ep2_weapons_test.tscn

const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")
## Every row id the saves and the story know, pinned: the order may change, these never do.
const ROW_IDS := ["river_gear", "sniper", "sniper_ammo", "winchester_1886", "rifle_ammo", "remington_1875_gold", "revolver_ammo", "bear_longbow",
	"arrows", "borchardt_c93", "borchardt_ammo", "coach_shotgun", "shotgun_ammo", "bergmann_mp18", "mp18_ammo", "thompson_gold", "tommy_ammo"]
## The guns after the Sharps, in the order the story puts them in his hands (hideout, runner, woods archer, the draw, then counter-only stock).
const STORY_GUNS := [Ep2ArmoryState.WIN, Ep2ArmoryState.REM, Ep2ArmoryState.BOW, Ep2ArmoryState.BORCH, Ep2ArmoryState.SHOT, Ep2ArmoryState.MP18,
	Ep2ArmoryState.TOMMY]
## Words Tabs used to write for guns he did not have.
const TEASES := ["SOLD AT RICH", "NOT YET ACQUIRED", "RECOVER FROM AN ARCHER", "REBUY AT RICH"]
var _failures: int = 0
var _layer: CanvasLayer = null


func check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  [PASS] ", label)
	else:
		_failures += 1
		print("  [FAIL] ", label, " ", detail)


func _ready() -> void:
	var save_guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().size = Vector2i(1280, 720)
	_layer = CanvasLayer.new()
	add_child(_layer)
	await _test_new_save()
	await _test_purchase_reveals()
	await _test_confiscation_hides()
	await _test_pickaxe_tab()
	await _test_pickaxe_always()
	await _test_pickaxe_melee()
	_test_shop_order()
	_test_lock_chain()
	await _test_case_takeout()
	await _test_h6_his_hands()
	save_guard = null
	print("EP2_WEAPONS: %s" % ("ALL PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(0 if _failures == 0 else 1)


# --- helpers: what the player sees ------------------------------------------------------------------------------------------

func _shop_for(st: Ep2ArmoryState) -> Ep2ArmoryShop:
	var shop := Ep2ArmoryShop.new()
	_layer.add_child(shop)
	shop.open_shop(st, 50)
	shop.grace = 0.0
	return shop


func _tab_keys(shop: Ep2ArmoryShop) -> Array:
	var out: Array = []
	for tab in shop._tabs():
		out.append(str(tab["key"]))
	return out


func _visible_tab_buttons(shop: Ep2ArmoryShop) -> int:
	var n: int = 0
	for b in shop._tab_btns:
		n += 1 if b.visible else 0
	return n


func _selector_for(st: Ep2ArmoryState) -> Ep2WeaponSelector:
	var sel := Ep2WeaponSelector.new()
	sel.state = st
	_layer.add_child(sel)
	return sel


func _frames(n: int = 3) -> void:
	for i in n:
		await get_tree().process_frame


## Names of guns he does not have now, as Tabs or the strip would write them.
func _unearned_words(st: Ep2ArmoryState) -> Array:
	var out: Array = []
	for id in Ep2ArmoryState.IDS:
		if not (st.owns(id) and not st.is_held(id)):
			out.append(str(Ep2ArmoryState.NAMES[id]).to_upper())
	for tab in Ep2ArmoryShop.WEAPON_TABS:
		if not Ep2ArmoryShop.tab_owned(st, tab):
			out.append(str(tab["label"]))
	return out


func _named(text: PackedStringArray, words: Array) -> Array:
	var hits: Array = []
	var all: String = " | ".join(text)
	for w in words:
		if all.contains(str(w)):
			hits.append(w)
	return hits


# --- the tests ------------------------------------------------------------------------------------------------------------

func _test_new_save() -> void:
	print("-- A NEW SAVE: nothing he has not earned shows or is named")
	var bare := Ep2ArmoryState.new()                       # before the hideout hands him the Winchester
	var shop := _shop_for(bare)
	await _frames()
	check("before any gun, the strip at Rich's has only his pickaxe", _tab_keys(shop) == [Ep2ArmoryState.PICK] and _visible_tab_buttons(shop) == 1, str(_tab_keys(shop)))
	shop.queue_free()
	var st := Ep2ArmoryState.post_hideout()                # the town's real starting state: the Winchester from the hideout
	shop = _shop_for(st)
	await _frames()
	check("in town: the Winchester and the pickaxe, and nothing else", _tab_keys(shop) == [Ep2ArmoryState.WIN, Ep2ArmoryState.PICK], str(_tab_keys(shop)))
	check("one visible tab button per tab he owns", _visible_tab_buttons(shop) == 2, str(_visible_tab_buttons(shop)))
	var sel := _selector_for(st)
	await _frames()
	check("Tabs has one card, the Winchester", sel.shown_ids() == [Ep2ArmoryState.WIN], str(sel.shown_ids()))
	var visible_cards: int = 0
	for c in sel.cards:
		visible_cards += 1 if c.visible else 0
	check("...and one card on screen", visible_cards == 1, str(visible_cards))
	var hits: Array = _named(sel.drawn_text, _unearned_words(st) + TEASES)
	check("Tabs names no gun he has not earned, and teases none", hits.is_empty(), str(hits))
	check("no bear arrows line before a bow or an arrow", not " ".join(sel.drawn_text).contains("BEAR ARROWS"))
	var switched: bool = false
	for id in Ep2ArmoryState.IDS:
		if id != Ep2ArmoryState.WIN:
			switched = switched or st.select(id)
	check("no quick-switch key brings out a gun he does not have", not switched and st.equipped == Ep2ArmoryState.WIN)
	sel.queue_free()
	shop.queue_free()
	await _frames(1)


func _test_purchase_reveals() -> void:
	print("-- BUYING A GUN REVEALS ITS TAB")
	var st := Ep2ArmoryState.post_hideout()
	var shop := _shop_for(st)
	var sel := _selector_for(st)
	await _frames()
	check("before the Sharps is bought, no SHARPS tab and no Buffalo Gun card", not _tab_keys(shop).has(Ep2ArmoryState.BUFF) and sel.card_slot(Ep2ArmoryState.BUFF) < 0)
	st.purchase_river_gear("btc")
	await _frames()
	check("the Shipment is logistics, not a gun: it adds no weapon tab", _tab_keys(shop) == [Ep2ArmoryState.WIN, Ep2ArmoryState.PICK], str(_tab_keys(shop)))
	st.purchase_sniper("btc")
	await _frames()
	check("the Sharps bought: its tab is on the strip", _tab_keys(shop).has(Ep2ArmoryState.BUFF) and _visible_tab_buttons(shop) == 3, str(_tab_keys(shop)))
	check("...and its card is in Tabs, named", sel.card_slot(Ep2ArmoryState.BUFF) >= 0 and " ".join(sel.drawn_text).contains("SHARPS 1874"))
	check("...and its quick-switch key works", st.select(Ep2ArmoryState.BUFF))
	st.purchase_firearm(Ep2ArmoryState.TOMMY, "btc")
	await _frames()
	check("a second gun: both its tabs (gun and held) appear, nothing else", _tab_keys(shop).has(Ep2ArmoryState.TOMMY) and _tab_keys(shop).has(Ep2ArmoryState.TOMMY + "_held")
		and not _tab_keys(shop).has(Ep2ArmoryState.MP18) and _visible_tab_buttons(shop) == 5, str(_tab_keys(shop)))
	var hits: Array = _named(sel.drawn_text, _unearned_words(st) + TEASES)
	check("Tabs still names only what he owns", hits.is_empty(), str(hits))
	sel.queue_free()
	shop.queue_free()
	await _frames(1)


func _test_confiscation_hides() -> void:
	print("-- A JAIL CONFISCATION HIDES THEM; BUYING BACK SHOWS THEM AGAIN")
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.purchase_sniper("btc")
	var shop := _shop_for(st)
	var sel := _selector_for(st)
	st.confiscate_firearms()
	await _frames()
	check("the Sheriff holds the irons: the strip shows only the pickaxe", _tab_keys(shop) == [Ep2ArmoryState.PICK] and _visible_tab_buttons(shop) == 1, str(_tab_keys(shop)))
	check("Tabs shows no card", sel.shown_ids().is_empty())
	var said: String = " ".join(sel.drawn_text)
	check("Tabs says where they are, and names no gun", said.contains("THE SHERIFF HOLDS YOUR IRONS") and _named(sel.drawn_text, _unearned_words(st)).is_empty(), said)
	st.purchase_sniper("btc")                             # bought back at Rich's while the rest are held
	await _frames()
	check("the Sharps bought back: its tab and card return, the Winchester's do not", _tab_keys(shop) == [Ep2ArmoryState.BUFF, Ep2ArmoryState.PICK]
		and sel.shown_ids() == [Ep2ArmoryState.BUFF], "%s %s" % [str(_tab_keys(shop)), str(sel.shown_ids())])
	st.return_firearms()
	await _frames()
	check("the irons returned: every gun he owns is back", _tab_keys(shop) == [Ep2ArmoryState.BUFF, Ep2ArmoryState.WIN, Ep2ArmoryState.PICK]
		and sel.shown_ids() == [Ep2ArmoryState.WIN, Ep2ArmoryState.BUFF], "%s %s" % [str(_tab_keys(shop)), str(sel.shown_ids())])
	sel.queue_free()
	shop.queue_free()
	await _frames(1)


func _test_pickaxe_tab() -> void:
	print("-- THE PICKAXE TAB (his own tool: there from the start, sold nowhere)")
	var tab: Dictionary = {}
	for t in Ep2ArmoryShop.WEAPON_TABS:
		if str(t["key"]) == Ep2ArmoryState.PICK:
			tab = t
	check("WEAPON_TABS has a pickaxe tab keyed to Ep2ArmoryState.PICK, with no shop row", not tab.is_empty() and str(tab["row"]) == "")
	check("its model is the founder's War Pick, streamed (extras), not the 62 MB Meshy download",
		not tab.is_empty() and str(tab["model"]) == Ep2Extras.SHOWCASE_DIR + "war_pick_held.glb" and Ep2Extras.has(str(tab["model"])))
	check("no shop row sells a pickaxe", Ep2ArmoryState.shop_item(Ep2ArmoryState.PICK).is_empty())
	var st := Ep2ArmoryState.post_hideout()
	var shop := _shop_for(st)
	var bought: Array = []
	shop.buy_requested.connect(func(id: String, _p: int, _t: String) -> void: bought.append(id))
	await _frames()
	var at: int = _tab_keys(shop).find(Ep2ArmoryState.PICK)
	var row_before: int = shop.index
	shop._tab_btns[at].pressed.emit()
	await _frames(4)
	check("its tab puts the pick in the case and lights the tab", shop.showcase_key == Ep2ArmoryState.PICK and shop._case_piece != null and shop.active_tab() == at)
	check("...without moving the highlight or buying anything", shop.index == row_before and bought.is_empty())
	shop.index = 1
	await _frames(2)
	check("moving the highlight hands the case back to that row", shop.showcase_key != Ep2ArmoryState.PICK and shop.active_tab() != at)
	st.confiscate_firearms()
	await _frames()
	check("the Sheriff never takes it: its tab stays through a confiscation", _tab_keys(shop).has(Ep2ArmoryState.PICK))
	shop.queue_free()
	await _frames(1)


## Founder 2026-11-14: the native pickaxe is always usable in the shooter, not only while the Sheriff holds the irons.
func _test_pickaxe_always() -> void:
	print("-- THE PICKAXE IS ALWAYS IN REACH (never bought, never confiscated to get it, the guns stay his)")
	var st := Ep2ArmoryState.post_hideout()
	st.acquire(Ep2ArmoryState.REM)
	var rifle_rounds: int = st.firearm(Ep2ArmoryState.WIN).rounds
	check("a normal run, nothing confiscated: the pick can be taken up", not st.firearms_confiscated and st.can_select(Ep2ArmoryState.PICK) and st.select(Ep2ArmoryState.PICK)
		and st.equipped == Ep2ArmoryState.PICK)
	check("it is not a ninth gun: IDS is still the eight firearms and nothing was bought", not Ep2ArmoryState.IDS.has(Ep2ArmoryState.PICK) and not st.owns(Ep2ArmoryState.PICK))
	check("the guns stay owned, loaded and un-held", st.owns(Ep2ArmoryState.WIN) and st.owns(Ep2ArmoryState.REM) and not st.is_held(Ep2ArmoryState.WIN)
		and st.firearm(Ep2ArmoryState.WIN).rounds == rifle_rounds and not st.firearms_confiscated)
	st.step(Ep2ArmoryState.SWITCH_TIME + 0.05)
	check("the pick is ready to swing once the switch is done", st.ready())
	check("Q (previous) takes the rifle back, and Q again the pick", st.select_previous() and st.equipped == Ep2ArmoryState.WIN and st.select_previous() and st.equipped == Ep2ArmoryState.PICK)
	check("a gun key takes any owned gun back", st.select(Ep2ArmoryState.REM) and st.equipped == Ep2ArmoryState.REM)
	st.select(Ep2ArmoryState.PICK)
	var copy: Ep2ArmoryState = st.detached_copy()
	check("the pick stays up through a room hand-over and a save, with the gun to return to remembered", copy.equipped == Ep2ArmoryState.PICK and copy.previous == Ep2ArmoryState.REM
		and copy.owns(Ep2ArmoryState.WIN) and not copy.firearms_confiscated)
	check("the pick has its own key (9) beside the eight gun keys", InputMap.has_action(Ep2ArmoryState.PICK_ACTION) or Ep2ArmoryState.ACTIONS.has(Ep2ArmoryState.PICK_ACTION))
	# the first-person view: visible in his hands, a swing counts and lands once, and the rifle fires again afterwards
	var cam := Camera3D.new()
	add_child(cam)
	var vm := Ep2Viewmodel.new()
	add_child(vm)
	var st2 := Ep2ArmoryState.post_hideout()
	vm.bind_armory(st2)
	vm.attach(cam)
	st2.select(Ep2ArmoryState.PICK)
	var landed := [0]
	vm.pickaxe_landed.connect(func() -> void: landed[0] += 1)
	for i in 20:
		vm.step(1.0 / 60.0, false, false, 0.0)
	var view: Node3D = vm.rifle
	check("the pick view is in his hands and shown (not the rifle, not hidden)", view != null and view.name == "PickaxeViewmodel" and view.visible and view.get_parent() == cam)
	check("it is the founder's War Pick in his glove, his bare forearm running out of frame (streamed pack mounted)", view.has_meta("held")
		and view.find_child("PickaxeHeld", true, false) != null and view.find_child("ForearmSkin", true, false) != null)
	var s: Vector3 = view.global_transform.basis.get_scale()
	check("sane size on screen (0.5 - 1.2 of the model)", s.x > 0.5 and s.x < 1.2 and absf(s.x - s.y) < 0.01, str(s))
	var rounds_before: int = st2.firearm(Ep2ArmoryState.WIN).rounds
	check("fire swings it: the swing counts and costs no round", vm.fire() and vm.pickaxe_swings == 1 and st2.firearm(Ep2ArmoryState.WIN).rounds == rounds_before)
	check("a second press mid-swing does nothing", not vm.fire() and vm.pickaxe_swings == 1)
	for i in 40:
		vm.step(1.0 / 60.0, false, false, 0.0)
	check("the swing lands exactly once", landed[0] == 1, str(landed[0]))
	check("and it swings again when the first is done", vm.fire() and vm.pickaxe_swings == 2)
	# founder 2026-11-22: thumb over the handle, fingers under (the glove is turned on its own, the head is not), and a real high-to-low cut
	var glove: Node3D = view.find_child("PickGlove", true, false) as Node3D
	check("the glove is regripped about the handle, separate from the pick head", glove != null and not glove.transform.basis.is_equal_approx(Basis.IDENTITY)
		and view.find_child("ForearmSkin", true, false).get_parent() == glove)
	var cocked: float = Ep2Viewmodel.pick_chop_angle(0.20)
	var landing: float = Ep2Viewmodel.pick_chop_angle(Ep2Viewmodel.PICK_LAND_AT)
	var follow: float = Ep2Viewmodel.pick_chop_angle(Ep2Viewmodel.PICK_LAND_AT + 0.08)
	check("the swing cocks the pick up and back first (%.2f)" % cocked, cocked > 0.4)
	check("then cuts DOWN through the crosshair as the hit lands (%.2f) and follows through below (%.2f)" % [landing, follow], landing < 0.0 and follow < landing)
	check("and settles back to the carry", absf(Ep2Viewmodel.pick_chop_angle(1.0)) < 0.001)
	# 2026-12-06: the four-cut combo (overhead, diagonal, flat sweep, backhand); each cut lands across the crosshair on its own plane
	check("the second press in the window is the diagonal cut", vm.pick_combo == 1, str(vm.pick_combo))
	for i in 20:
		vm.step(1.0 / 60.0, false, false, 0.0)
	check("a press late in the recovery is buffered into the next cut", vm.fire() == false and vm._pick_buffered)
	for i in 12:
		vm.step(1.0 / 60.0, false, false, 0.0)
	check("and that cut (the flat sweep) starts by itself as the last one ends", vm.pick_combo == 2 and vm.pickaxe_swings == 3, "%d %d" % [vm.pick_combo, vm.pickaxe_swings])
	var head: Vector3 = Ep2Viewmodel.PICK_HELD_UP.normalized()
	var flat_cock: Vector3 = Ep2Viewmodel.pick_swing_basis(2, 0.24) * head
	var flat_follow: Vector3 = Ep2Viewmodel.pick_swing_basis(2, Ep2Viewmodel.PICK_LAND_AT + 0.10) * head
	check("the sweep cocks to the right and cuts across to the left (%.2f -> %.2f)" % [flat_cock.x, flat_follow.x], flat_cock.x > 0.5 and flat_follow.x < flat_cock.x - 0.5)
	var diag_cock: Vector3 = Ep2Viewmodel.pick_swing_basis(1, 0.24) * head
	check("the diagonal cocks up and to the right", diag_cock.x > 0.3 and diag_cock.y > 0.3, str(diag_cock))
	var back_cock: Vector3 = Ep2Viewmodel.pick_swing_basis(3, 0.24) * head
	check("the backhand cocks up and to the left", back_cock.x < -0.3 and back_cock.y > 0.3, str(back_cock))
	for k in 4:
		check("cut %d starts from and settles back to the carry" % k, Ep2Viewmodel.pick_swing_basis(k, 0.0).is_equal_approx(Basis.IDENTITY)
			and Ep2Viewmodel.pick_swing_basis(k, 1.0).is_equal_approx(Basis.IDENTITY))
	for i in 90:
		vm.step(1.0 / 60.0, false, false, 0.0)
	check("after a pause the combo starts again at the overhead", vm.fire() and vm.pick_combo == 0)
	for i in 40:
		vm.step(1.0 / 60.0, false, false, 0.0)
	check("a swing forgives aim a little (crosshair first, then a ring)", Ep2Viewmodel.melee_fan()[0] == Vector2.ZERO and Ep2Viewmodel.melee_fan().size() > 4)
	# founder 2026-11-22: four landed swings for a bear, two for a man
	var bear_world := Node3D.new()
	add_child(bear_world)
	for hp in [2, 3]:
		var brain := Ep2BearBrain.new(Ep2BearKit.make_bear(bear_world, Vector3.ZERO), {"hp": hp, "routine": "watch"}, 3)
		var deaths: Array[bool] = []
		for k in 4:
			deaths.append(brain.take_pick_hit(Vector3(0, 0, 5)))
		check("a %d-hp bear takes four pick swings: the first three wound it, the fourth kills it" % hp, deaths == [false, false, false, true] and brain.is_dead(), str(deaths))
	var shot_bear := Ep2BearBrain.new(Ep2BearKit.make_bear(bear_world, Vector3.ZERO), {"hp": 2, "routine": "watch"}, 4)
	shot_bear.take_hit(Vector3(0, 0, 5))
	check("a bear already wounded by a round needs proportionally fewer swings (2 of 4)", shot_bear.pick_hits_needed() == 2)
	bear_world.queue_free()
	check("two pick swings for a person", Ep2ArmoryState.PICK_HITS_PERSON == 2 and Ep2ArmoryState.PICK_HITS_BEAR == 4)
	for i in 40:
		vm.step(1.0 / 60.0, false, false, 0.0)
	st2.select(Ep2ArmoryState.WIN)
	for i in 30:
		vm.step(1.0 / 60.0, false, false, 0.0)
	check("back on the rifle it fires a round as before", vm.rifle.name == "Viewmodel" and vm.fire() and st2.firearm(Ep2ArmoryState.WIN).rounds == rounds_before - 1)
	vm.queue_free()
	cam.queue_free()
	# Tabs: his own tile, never a gun card
	var sel := _selector_for(st)
	await _frames()
	check("Tabs has a pickaxe tile of its own; the gun cards are still only his guns", sel.pick_card != null and sel.pick_card.visible
		and sel.shown_ids() == [Ep2ArmoryState.WIN, Ep2ArmoryState.REM] and sel.cards.size() == Ep2ArmoryState.IDS.size(), str(sel.shown_ids()))
	check("the tile is on screen and clear of every gun card", Rect2(Vector2.ZERO, sel.size).encloses(sel.pick_rect())
		and not sel.pick_rect().intersects(sel.card_rect(0)) and not sel.pick_rect().intersects(sel.card_rect(3)), str(sel.pick_rect()))
	st.select(Ep2ArmoryState.WIN)
	sel.point_at(sel.pick_card.get_global_rect().get_center())
	check("pointing at it previews the pick (release equips it)", sel.highlighted == Ep2ArmoryState.PICK and st.can_select(sel.highlighted))
	await _frames()
	check("it is named on the tile where keys are shown", " ".join(sel.drawn_text).contains("PICKAXE"))
	sel.queue_free()
	await _frames(1)


## The swing is a real melee hit in the real woods: arm's length only, no round spent, and the rifle still his.
func _test_pickaxe_melee() -> void:
	print("-- A PICKAXE SWING HITS WHAT IS IN REACH (real woods room, a real bear)")
	var w: WoodsQuadChamber = (load("res://src/episode2/chamber/woods_quad.tscn") as PackedScene).instantiate() as WoodsQuadChamber
	add_child(w)
	w.setup(0, [], 0)
	await get_tree().process_frame
	var br: Ep2BearBrain = w.get_bear("Twitch")
	check("the woods has its scout bear", br != null)
	if br == null:
		w.queue_free()
		return
	br.actor.stop()
	Ep2BearKit.pose(br.actor, "idle")
	br.actor.visible = true
	br.hp = 1
	w._player_pos = Vector3.ZERO
	check("in the woods the pick is taken up like any weapon (no jail needed)", w.select_weapon(Ep2ArmoryState.PICK) and w.armory.equipped == Ep2ArmoryState.PICK)
	var rounds: int = w.armory.firearm(Ep2ArmoryState.WIN).rounds
	var swing := func(distance: float) -> bool:
		br.actor.position = Vector3(0.0, 0.0, distance)
		var swung: bool = false
		for i in 50:
			var eye: Vector3 = w._player_pos + Vector3(0.0, w.eye_height, 0.0)
			var t: Vector3 = br.actor.position + Vector3(0.0, br.actor.height_m * 0.55, 0.0) - eye
			w._look_yaw = atan2(t.x, t.z)
			w._look_pitch = atan2(t.y, Vector2(t.x, t.z).length())
			if i == 12:
				swung = w.shoot()
			w._bull_fire_cd = 99.0      # Bull covers a wounded-and-alert bear in the game; this check is the pick alone
			w._bull_ride_cd = 99.0
			w.step(1.0 / 60.0)
			br.actor.position = Vector3(0.0, 0.0, distance)      # hold him there: this is about reach, not his charge
		return swung
	var far: bool = swing.call(9.0)
	check("a swing at a bear 9 m away swings and does not touch him", far and not br.is_dead() and br.hp == 1, "swung %s hp %d" % [far, br.hp])
	# founder 2026-11-22: a bear takes four landed swings from full health (this one is set to full health 1 so it is a pure pick test)
	br.hp_max = 1
	var near: bool = true
	for k in Ep2ArmoryState.PICK_HITS_BEAR - 1:
		near = swing.call(1.9) and near
	check("within reach, three swings wound him but he is still up", near and not br.is_dead() and br.pick_hits == Ep2ArmoryState.PICK_HITS_BEAR - 1, "pick_hits %d" % br.pick_hits)
	near = swing.call(1.9)
	check("a swing at a bear within reach lands: the fourth puts him down, the kill is Lil Blunt's", near and br.is_dead() and str(br.get_meta("killed_by", "")) == "player",
		"swung %s dead %s" % [near, br.is_dead()])
	check("no round was spent and the rifle is still his", w.armory.firearm(Ep2ArmoryState.WIN).rounds == rounds and w.armory.owns(Ep2ArmoryState.WIN)
		and w.select_weapon(Ep2ArmoryState.WIN))
	w.queue_free()
	await _frames(1)


func _test_shop_order() -> void:
	print("-- RICH & UTAH'S COUNTER, TOP TO BOTTOM")
	var ids: Array = []
	for row in Ep2ArmoryState.SHOP:
		ids.append(str(row["id"]))
	var sorted_ids: Array = ids.duplicate()
	sorted_ids.sort()
	var pinned: Array = ROW_IDS.duplicate()
	pinned.sort()
	check("every row and save id is unchanged (only the order moved)", sorted_ids == pinned, str(ids))
	check("first THE SHIPMENT", ids[0] == "river_gear" and str(Ep2ArmoryState.SHOP[0]["name"]) == "THE SHIPMENT")
	check("second the SHARPS 1874", ids[1] == "sniper" and str(Ep2ArmoryState.SHOP[1]["name"]) == "SHARPS 1874")
	check("third its SHARPS CARTRIDGES", ids[2] == "sniper_ammo" and str(Ep2ArmoryState.SHOP[2]["name"]) == "SHARPS CARTRIDGES")
	var gun_order: Array = []
	var paired: bool = true
	for i in ids.size():
		if Ep2ArmoryState.SHOP_GUNS.has(ids[i]):
			gun_order.append(ids[i])
			var next: String = ids[i + 1] if i + 1 < ids.size() else ""
			paired = paired and Ep2ArmoryState.SHOP_AMMO.get(next, "") == ids[i]
	check("then each gun with its own ammunition right under it", paired, str(ids))
	check("the guns in the order the story puts them in his hands", gun_order == STORY_GUNS, str(gun_order))
	var opener_first: bool = true
	for id in Ep2ArmoryState.SHOP_GUNS:
		opener_first = opener_first and ids.find("sniper") < ids.find(id)
	check("the Sharps, which opens the other guns, sits above every gun it opens", opener_first)


func _test_lock_chain() -> void:
	print("-- THE CHAIN STILL HOLDS")
	var st := Ep2ArmoryState.post_hideout()
	var shut: bool = true
	for row in Ep2ArmoryState.SHOP:
		if str(row["id"]) != Ep2ArmoryState.GATE_ITEM:
			shut = shut and Ep2ArmoryState.lock_note(st, str(row["id"])) == "SHIPMENT FIRST"
	check("before the Shipment every other row says SHIPMENT FIRST", shut)
	st.purchase_river_gear("btc")
	check("after it the Sharps is open", Ep2ArmoryState.unlocks_stock(st, "sniper"))
	var waiting: bool = true
	for id in Ep2ArmoryState.SHOP_GUNS:
		if not st.owns(id):
			waiting = waiting and Ep2ArmoryState.lock_note(st, id) == "SHARPS FIRST"
	check("every gun he does not own waits for the Sharps", waiting)
	check("ammunition for the gun he carries stays on sale", Ep2ArmoryState.unlocks_stock(st, "rifle_ammo"))
	st.purchase_sniper("btc")
	var open: bool = true
	for row in Ep2ArmoryState.SHOP:
		open = open and Ep2ArmoryState.unlocks_stock(st, str(row["id"]))
	check("with the Sharps every row is open", open)


## Founder 2026-11-07: "improve the way Rich takes it out the glass so that it's not tacky". Headless through the real chamber: the logic that
## makes it believable (the frames are in docs/episode2-quality/weapon-tabs-2026-11-07/takeout).
func _test_case_takeout() -> void:
	print("-- RICH TAKES THE SHARPS OUT OF THE CASE, AND PUTS IT BACK")
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var case: Ep2SharpsCase = c._case
	check("the case has its own lid and one rifle (the scoped showcase Sharps), and the kit rifle is put away", case != null and case.lid != null and case.rifle != null
		and c._sharps_case == case.rifle and not (c._visuals.find_child("Arm2_Sharps_Bldg_Armory", true, false) as Node3D).visible)
	if case == null:
		c.queue_free()
		return
	# founder 2026-11-22 "why isn't his joint lit with smoke twirling": an ember on the modelled joint's tip, riding his head, and a curl of smoke
	var joint: Ep2RichJoint = c._rich_joint
	check("Rich's joint is lit: an emissive ember and a smoke curl on it", joint != null and joint.ember != null and joint.smoke != null and joint.smoke.emitting
		and (joint.ember.material_override as StandardMaterial3D).emission_enabled)
	if joint != null:
		var rsk: Skeleton3D = c.get_rich().model.find_children("*", "Skeleton3D", true, false)[0]
		var hb: int = -1
		for b in rsk.get_bone_count():
			if rsk.get_bone_name(b).ends_with("Head"):
				hb = b
		var head_w: Vector3 = rsk.global_transform * rsk.get_bone_global_pose(hb).origin
		var tip_w: Vector3 = joint.global_position
		check("the ember sits on the joint's tip: at mouth height, a hand's width in front of his face (%.2f m from the head bone, %.2f m below it)" % [tip_w.distance_to(head_w), head_w.y - tip_w.y],
			tip_w.distance_to(head_w) > 0.12 and tip_w.distance_to(head_w) < 0.32 and absf(head_w.y - tip_w.y) < 0.12, "tip %s head %s" % [tip_w, head_w])
		check("the ember is a few millimetres across, in metres whatever the rig's units", absf(joint.ember.global_transform.basis.get_scale().x * Ep2RichJoint.EMBER_R - Ep2RichJoint.EMBER_R) < 0.002,
			str(joint.ember.global_transform.basis.get_scale()))
	var held_scene: String = (POSE.make_rifle().get_child(0) as Node).scene_file_path
	check("the rifle in the case is the model he holds", (case.rifle.get_child(0) as Node).scene_file_path == held_scene and held_scene != "")
	var intro: Ep2ArmoryIntro = c.get_intro()
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	c._advance_to(GoldTownChamber.Beat.ARMORY)
	for i in 60 * 60:
		if intro.stage == Ep2ArmoryIntro.Stage.SHARPS_REACH:
			break
		c.step(1.0 / 60.0)
	var rest: Vector3 = case.rest_point()
	var stand: Vector3 = c.get_rich().global_position
	check("he walks to the case first and stands within arm's reach of the grip", intro.stage == Ep2ArmoryIntro.Stage.SHARPS_REACH
		and Vector2(stand.x - rest.x, stand.z - rest.z).length() < 0.65, "%.2f m" % Vector2(stand.x - rest.x, stand.z - rest.z).length())
	var through_glass: int = 0
	var hand_off: int = 0
	var moved: int = 0
	var lid_peak: float = 0.0
	var at_chest: float = INF
	var ik: Ep2ArmIK = case._ik.get("Right")
	var held_checks: int = 0
	var body_hits: int = 0
	var worst: float = INF
	for i in 60 * 120:                                     # the reach, every line he says, the put-back
		if intro.stage == Ep2ArmoryIntro.Stage.GATLING_WALK:
			break
		var was_free: bool = case.rifle.visible
		var before: Transform3D = case.rifle.global_transform
		c.step(1.0 / 60.0)
		lid_peak = maxf(lid_peak, case.lid_angle)
		if case.rifle.visible and case.rifle.global_position.distance_to(rest) > 0.01:
			moved += 1
			if case.lid_angle < Ep2SharpsCase.LID_OPEN * 0.9:
				through_glass += 1
			var grip: Vector3 = case.rifle.global_transform * POSE.wrist_on_rifle("Right")
			# F4 (2026-12-07): on the grip by the full arm solve, or SEATED on the drawn hand (its grip put where the hand is drawn: the hand-over
			# and the start of the put-back, where the solve eases instead of switching; the drawn contact is measured on real frames in
			# ep2_spatial_fit_test "hand_contact_right")
			var seated: bool = case._seat == Ep2SharpsCase.SEAT_HAND or (case._seat == Ep2SharpsCase.SEAT_SLIDE and case._seat_w >= 0.999)
			if ik == null or (((ik.reach_weight if ik.reach_weight >= 0.0 else ik.influence) < 0.99 or ik.target_world.distance_to(grip) > 0.001) and not seated):
				hand_off += 1
		if was_free and not case.rifle.visible and intro.stage == Ep2ArmoryIntro.Stage.SHARPS_REACH:
			at_chest = 0.0
		if i % 30 == 0 and c.get_rich().held_prop("Sharps") != null:
			held_checks += 1
			var inside: Array = _rifle_in_body(c.get_rich(), c.get_rich().held_prop("Sharps"))
			body_hits = maxi(body_hits, int(inside[0]))
			worst = minf(worst, float(inside[1]))
	check("the lid opens (about 75 degrees) before the rifle comes out", lid_peak >= Ep2SharpsCase.LID_OPEN * 0.99, "%.2f" % lid_peak)
	check("the rifle travels (it is never swapped between frames)", moved > 60, str(moved))
	check("it never moves while the lid is shut: nothing passes through the glass", through_glass == 0, str(through_glass))
	check("whenever it moves his right hand is solved onto its grip (or the rifle is seated on the drawn hand)", hand_off == 0, str(hand_off))
	# B6 2026-11-30: the free rifle now travels from the chest point to where his own held clip has it and swaps onto his hand bone there.
	# Whether it jumps at the swap needs drawn poses (this loop renders none): tests/ep2_spatial_fit_test.gd "B6 ... no jump" measures it.
	check("the rifle goes onto his hand bone during the reach", at_chest == 0.0, str(at_chest))
	# founder 2026-11-22 "Rich holds the rifle inside his body": while it is in his hand no rifle vertex is inside his torso capsule or his head
	check("held in his hand, the Sharps never enters his body or head (%d checks, closest %.3f m)" % [held_checks, worst], held_checks > 3 and body_hits == 0, "worst vertex %.3f m clear, %d inside" % [worst, body_hits])
	check("put back: home on the felt, the lid shut, his arms his own again", intro.stage == Ep2ArmoryIntro.Stage.GATLING_WALK and case.rifle.visible
		and case.rifle.global_position.distance_to(rest) < 0.001 and case.lid_angle == 0.0 and ik != null and ik.influence == 0.0 and c.get_rich().held_prop("Sharps") == null,
		"stage %d visible %s off %.3f lid %.2f ik %.2f" % [intro.stage, case.rifle.visible, case.rifle.global_position.distance_to(rest), case.lid_angle, ik.influence if ik != null else -1.0])
	c.queue_free()
	await get_tree().process_frame


## Rifle vertices inside the folk's torso capsule (Hips -> Neck, r 0.13 m) or head sphere (r 0.11 m): [count, closest clearance in m].
func _rifle_in_body(folk: Ep2TownFolk, rifle: Node3D) -> Array:
	var sk: Skeleton3D = folk.model.find_children("*", "Skeleton3D", true, false)[0]
	var find := func(part: String) -> Vector3:
		for b in sk.get_bone_count():
			if sk.get_bone_name(b).ends_with(part):
				return sk.global_transform * sk.get_bone_global_pose(b).origin
		return Vector3.INF
	var hips: Vector3 = find.call("Hips")
	var neck: Vector3 = find.call("Neck")
	var head: Vector3 = find.call("Head")
	var hits: int = 0
	var worst: float = INF
	# the held pose as the IK sees it (headless does not refresh the BoneAttachment3D): skeleton * hand bone * holder
	var held: Transform3D = rifle.global_transform
	var att: BoneAttachment3D = rifle.get_parent() as BoneAttachment3D
	if att != null and sk.find_bone(att.bone_name) >= 0:
		held = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(att.bone_name)) * rifle.transform
	var to_world: Transform3D = held * rifle.global_transform.affine_inverse()
	for mi in rifle.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var v: PackedVector3Array = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0, v.size(), 7):
			var p: Vector3 = to_world * (m.global_transform * v[i])
			var q: Vector3 = Geometry3D.get_closest_point_to_segment(p, hips, neck)
			var torso: float = p.distance_to(q) - 0.13
			var skull: float = p.distance_to(head + (head - neck) * 0.6) - 0.11
			var clear: float = minf(torso, skull)
			worst = minf(worst, clear)
			if clear < 0.0:
				hits += 1
	return [hits, worst]


## H6 (FIX THE SHIT 3, founder 2026-12-12): "no changing of weaponary. The player has to make that decision on their own!!!"
## Nothing but his own key changes the gun in his hands: a new gun only goes into EMPTY hands, the pick he chose stays up, a checkpoint
## gives his rounds back and leaves his hands alone, and the cart's lent Remington is handed back when the leg ends.
func _test_h6_his_hands() -> void:
	print("-- H6: ONLY HIS KEY CHANGES THE GUN IN HIS HANDS")
	var st := Ep2ArmoryState.new()
	st.acquire(Ep2ArmoryState.REM)
	check("H6: his first gun goes into empty hands", st.equipped == Ep2ArmoryState.REM)
	st.acquire(Ep2ArmoryState.WIN)
	check("H6: a Winchester acquired later stays slung: the Remington he holds stays in his hands", st.equipped == Ep2ArmoryState.REM, st.equipped)
	st.select(Ep2ArmoryState.PICK)
	st.acquire(Ep2ArmoryState.MP18)
	check("H6: a gun acquired while he holds the pick by choice does not take the pick from him", st.equipped == Ep2ArmoryState.PICK, st.equipped)
	st.take_found(Ep2ArmoryState.BORCH)
	check("H6: a gun found in the world never changes what is in his hands", st.equipped == Ep2ArmoryState.PICK and st.owns(Ep2ArmoryState.BORCH))
	var checkpoint: Dictionary = st.snapshot()
	st.select(Ep2ArmoryState.WIN)
	st.firearm(Ep2ArmoryState.WIN).rounds = 1
	st.restore_keep_hands(checkpoint)
	check("H6: a checkpoint retry gives the rounds back and keeps the gun he chose since (the Winchester)",
		st.equipped == Ep2ArmoryState.WIN and st.firearm(Ep2ArmoryState.WIN).rounds == int(checkpoint["weapons"][Ep2ArmoryState.WIN]["loaded"]), st.equipped)
	# the cart: an armed leg lends him the Remington; when the leg reaches its chamber his own choice is back
	var root := Ep2SessionRoot.new()
	root.input_enabled = false
	add_child(root)
	root.configure([{"chamber_z": 200, "armed": true, "obstacles": [], "chamber": "mine_lift"}], false)
	root.armory.restore(Ep2ArmoryState.new().snapshot())     # a clean armory: configure() loads whatever the shared save holds
	root.armory.acquire(Ep2ArmoryState.WIN)
	root.armory.acquire(Ep2ArmoryState.REM)
	check("H6 (cart): he holds the Winchester before the leg", root.armory.equipped == Ep2ArmoryState.WIN)
	root.start()
	check("H6 (cart): the runner's own revolver hand is the Remington for the ride", root.armory.equipped == Ep2ArmoryState.REM)
	if root.get_active() != null:
		root.get_active().set_physics_process(false)
	root._on_chamber_reached()
	check("H6 (cart): the leg over, the Winchester he held is back in his hands", root.armory.equipped == Ep2ArmoryState.WIN, root.armory.equipped)
	root.queue_free()
	await get_tree().process_frame
