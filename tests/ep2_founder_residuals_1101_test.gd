extends Node
## Headless gate for the founder's 2026-11-01 residual packet (docs/founder-feedback/2026-11-01_residuals.md):
## no-subtitle speech pacing, the Armory showcase and the three new guns, Dude's Chill Bud patch, rushing / hiding / seated bandits,
## the lake approach landmarks, Dude's horse drinking and remountable at the lake, and the frame-cost fixes behind the quad and
## elevator stalls (the town crowd's street graph). Run: godot --headless --path . tests/ep2_founder_residuals_1101_test.tscn

const TRAIL := preload("res://src/episode2/chamber/lake_trail.tscn")

var _failures: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  [PASS] %s" % label)
	else:
		_failures += 1
		print("  [FAIL] %s %s" % [label, detail])


func _ready() -> void:
	_test_speech()
	_test_new_guns()
	await _test_showcase()
	_test_bud_patch()
	_test_bandits()
	_test_nav_cost()
	_test_mount_gaze()
	_test_stampede()
	_test_real_bison()
	_test_carrion()
	_test_patch_plants()
	_test_tabs_bud_gate_1122()
	_test_dude_announces()
	_test_horizon()
	await _test_lake_horse()
	print("EP2_RESIDUALS_1101: %s" % ("ALL PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(0 if _failures == 0 else 1)


# --- 4. dialogue: heard, not subtitled; paced by the take -------------------------------------------------------------------------

func _test_speech() -> void:
	print("-- SPEECH: no subtitles, no dead air")
	var voiced_id: String = ""
	for id in Ep2TownVoiceBank.LINES:
		if Ep2TownVoiceBank.stream(str(id)) != null:
			voiced_id = str(id)
			break
	_check("a recorded line is available to test against", voiced_id != "")
	if voiced_id == "":
		return
	var take: float = Ep2TownVoiceBank.stream(voiced_id).get_length()
	var text: String = str(Ep2TownVoiceBank.LINES[voiced_id]["text"])
	_check("a voiced line holds for its take plus a short breath (not a reading time)", absf(Ep2Speech.pace(voiced_id, text) - (take + Ep2Speech.GAP)) < 0.001,
		"%.2f vs take %.2f" % [Ep2Speech.pace(voiced_id, text), take])
	_check("the breath between lines is short (< 0.2 s)", Ep2Speech.GAP < 0.2)
	_check("a missing take falls back to a reading time", Ep2Speech.pace("no_such_line", "Hello there partner.") >= 2.4 and not Ep2Speech.voiced("no_such_line"))
	var hud := Ep2FpsHud.new()
	add_child(hud)
	hud.speech("SHERIFF: " + text, 2.0, true)
	_check("a voiced line draws no subtitle", hud.toast_text == "" and hud.speech_log.size() == 1)
	hud.speech("SHERIFF: (silent line)", 2.0, false)
	# FIX THE SHIT F2 (founder 2026-12-06, third ask): no subtitles at all. A line without a take is caught by ep2_no_subtitles_test,
	# never drawn as a caption (this check used to assert the old caption fallback).
	_check("an unvoiced line draws no caption either (F2: no subtitles, ever)", hud.toast_text == "")
	# founder 2026-11-22 "remove the subtitles": town rooms ask hide_caption(), which keeps a missing take silent unless the dev switch is on
	_check("town captions are off by default (no caption for a voiced line, none for a missing take)",
		not Ep2Speech.captions_for_missing_takes and Ep2Speech.hide_caption(voiced_id) and Ep2Speech.hide_caption("no_such_line"))
	Ep2Speech.captions_for_missing_takes = true
	_check("the dev caption switch brings a missing take's caption back (and never a voiced one)", not Ep2Speech.hide_caption("no_such_line") and Ep2Speech.hide_caption(voiced_id))
	Ep2Speech.captions_for_missing_takes = false
	var town_src: String = FileAccess.get_file_as_string("res://src/episode2/chamber/gold_town.gd")
	# every _hud.speech call in the town passes hide_caption (Mike Dean, Dude, jail, captions, the storekeeper 2026-11-25)
	_check("every town speech call uses hide_caption (Mike Dean, Dude, jail, captions, storekeeper)", town_src.count("Ep2Speech.hide_caption(") == 5
		and town_src.count("_hud.speech(") == 5 and not town_src.contains("Ep2Speech.voiced(id))"))
	hud.queue_free()


# --- 3. the new guns -----------------------------------------------------------------------------------------------------------

func _test_new_guns() -> void:
	print("-- ARMORY: coach gun, Bergmann MP18, golden Thompson")
	for id in Ep2ArmoryState.SHOP_GUNS:
		_check("%s is sold at Rich & Utah's for crypto" % id, not Ep2ArmoryState.shop_item(id).is_empty() and int(Ep2ArmoryState.shop_item(id)["price"]) > 0)
		if not Ep2ArmoryGunView.has_view(id):
			continue          # the Winchester, golden revolver and bow keep their own first-person views
		_check("%s has a first-person model, an icon and report sounds" % id, Ep2ArmoryGunView.model(id) != null and Ep2ArmoryGunView.icon(id) != null
			and ResourceLoader.exists("res://src/assets/sounds/%s.mp3" % str(Ep2ArmoryGunView.SOUNDS[id][0])))
	var st := Ep2ArmoryState.new()
	st.acquire(Ep2ArmoryState.WIN)
	_check("a new gun is refused for a non-crypto tender", not st.purchase_firearm(Ep2ArmoryState.MP18, "gold"))
	_check("the MP18 is bought once for Episode 1 crypto", st.purchase_firearm(Ep2ArmoryState.MP18, "btc") and st.owns(Ep2ArmoryState.MP18)
		and not st.purchase_firearm(Ep2ArmoryState.MP18, "eth"))
	var mp18: Ep2Winchester = st.firearm(Ep2ArmoryState.MP18)
	_check("the MP18 fires while held, from a 32-round snail drum", mp18.automatic and mp18.capacity == 32 and mp18.rounds == 32)
	mp18.locked = false
	var shots: int = 0
	for frame in 60:
		if mp18.trigger() == Ep2Winchester.Shot.OK:
			shots += 1
		mp18.step(1.0 / 60.0)
	_check("a held MP18 trigger empties rounds at its cyclic rate (about 10 per second)", shots >= 9 and shots <= 11, str(shots))
	mp18.rounds = 0
	mp18._cycle = 0.0
	var reserve: int = mp18.reserve
	mp18.reload_locked = false
	mp18.start_reload()
	for frame in int(mp18.reload_interval * 60.0) + 2:
		mp18.step(1.0 / 60.0)
	_check("a drum reload fills the whole drum in one change", mp18.rounds == 32 and mp18.reserve == reserve - 32)
	_check("the Thompson carries a fifty-round drum", (st.firearm(Ep2ArmoryState.TOMMY) as Ep2Winchester).capacity == 50)
	var coach: Ep2Winchester = st.firearm(Ep2ArmoryState.SHOT)
	_check("the lever shotgun (founder's Winchester 1887) holds five shells of buckshot with a heavy kick", coach.capacity == 5 and coach.pellets > 1 and coach.hit_scale > 1.5
		and coach.kick_rad() > (st.firearm(Ep2ArmoryState.WIN) as Ep2Winchester).kick_rad())
	_check("ammunition for an unowned new gun is refused", not st.purchase_ammo(Ep2ArmoryState.TOMMY, 50, "btc"))
	_check("the long-standing guns keep their profiles", (st.firearm(Ep2ArmoryState.WIN) as Ep2Winchester).capacity == Ep2Winchester.MAG
		and not (st.firearm(Ep2ArmoryState.WIN) as Ep2Winchester).automatic and (st.firearm(Ep2ArmoryState.REM) as Ep2Winchester).capacity == 6)
	var saved: Dictionary = st.snapshot()
	var back := Ep2ArmoryState.new()
	back.restore(saved)
	_check("a bought MP18 survives save and restore", back.owns(Ep2ArmoryState.MP18) and not back.owns(Ep2ArmoryState.TOMMY))
	_test_guns_buff()


## "Guns Buff" (founder 2026-11-01 evening): all eight of his guns at Rich & Utah's, his Meshy models, rebuy after jail.
func _test_guns_buff() -> void:
	print("-- GUNS BUFF: eight guns, Meshy models, jail rebuy")
	for id in [Ep2ArmoryState.REM, Ep2ArmoryState.BOW, Ep2ArmoryState.WIN, Ep2ArmoryState.BORCH, Ep2ArmoryState.SHOT, Ep2ArmoryState.MP18, Ep2ArmoryState.TOMMY]:
		_check("%s is a row of Rich's stock" % id, not Ep2ArmoryState.shop_item(id).is_empty())
	_check("the buffalo gun is a row of Rich's stock (story id 'sniper')", "SHARPS 1874" == str(Ep2ArmoryState.shop_item("sniper").get("name", "")))
	for ammo in ["revolver_ammo", "arrows", "rifle_ammo", "borchardt_ammo", "shotgun_ammo", "sniper_ammo", "mp18_ammo", "tommy_ammo"]:
		_check("Rich sells %s" % ammo, int(Ep2ArmoryState.shop_item(ammo).get("rounds", 0)) > 0)
	for id in Ep2ArmoryGunView.MESHY_MODELS:
		var view: Node3D = Ep2ArmoryGunView.make(id)
		_check("%s is the founder's Meshy model (his gun with Lil Blunt's hands)" % id, Ep2ArmoryGunView.meshy(id) and view.get_meta("meshy", false) and view.get_node_or_null("Gun") != null)
		view.free()
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_firearm(Ep2ArmoryState.MP18, "btc")
	_check("buying the buffalo gun puts the Sharps in his quick-switch armory", st.purchase_sniper("eth") and st.sniper_owned and st.owns(Ep2ArmoryState.BUFF))
	_check("Sharps cartridges feed the quick-switch Sharps too", st.purchase_sniper_ammo(10, "btc") and st.firearm(Ep2ArmoryState.BUFF).reserve >= 10)
	st.confiscate_firearms()
	_check("jail: every owned gun is held, he carries the pick", st.is_held(Ep2ArmoryState.WIN) and st.is_held(Ep2ArmoryState.MP18) and st.is_held(Ep2ArmoryState.BUFF) and st.equipped == Ep2ArmoryState.PICK)
	_check("a held gun cannot be selected", not st.select(Ep2ArmoryState.MP18))
	_check("after jail Rich sells a held gun again and it goes straight into his hands", st.purchase_firearm(Ep2ArmoryState.MP18, "sol")
		and not st.is_held(Ep2ArmoryState.MP18) and st.equipped == Ep2ArmoryState.MP18 and st.firearm(Ep2ArmoryState.MP18).rounds == 32)
	_check("a gun he never owned bought while the rest are held is usable too", st.purchase_firearm(Ep2ArmoryState.BORCH, "btc") and st.equipped == Ep2ArmoryState.BORCH)
	_check("the other guns stay held until he buys them or leaves town", st.is_held(Ep2ArmoryState.WIN) and not st.select(Ep2ArmoryState.WIN))
	var shop := Ep2ArmoryShop.new()
	shop.state = st
	_check("the panel offers the held Winchester for sale again", not shop._owned(Ep2ArmoryState.shop_item(Ep2ArmoryState.WIN)))
	shop.free()
	var kept: Dictionary = st.snapshot()
	var back := Ep2ArmoryState.new()
	back.restore(kept)
	_check("holds and the rebought gun survive save and restore", back.is_held(Ep2ArmoryState.WIN) and not back.is_held(Ep2ArmoryState.MP18) and back.equipped == Ep2ArmoryState.BORCH)
	st.return_firearms()
	_check("leaving town returns every held gun and keeps the one in his hands", not st.is_held(Ep2ArmoryState.WIN) and st.equipped == Ep2ArmoryState.BORCH and st.select(Ep2ArmoryState.WIN))
	var old := Ep2ArmoryState.new()
	var legacy: Dictionary = Ep2ArmoryState.post_hideout().snapshot()
	legacy["sniper"] = true
	legacy["sniper_rounds"] = 7
	(legacy["weapons"] as Dictionary).erase(Ep2ArmoryState.BUFF)
	old.restore(legacy)
	_check("an older save that bought the Sharps gets it in the quick-switch armory", old.owns(Ep2ArmoryState.BUFF) and old.firearm(Ep2ArmoryState.BUFF).reserve == 7)


# --- 3. the showcase -----------------------------------------------------------------------------------------------------------

func _test_showcase() -> void:
	print("-- ARMORY SHOWCASE: the highlighted gun turns slowly")
	var layer := CanvasLayer.new()
	add_child(layer)
	get_window().size = Vector2i(1280, 720)          # a screen with room for the turning case
	var shop := Ep2ArmoryShop.new()
	layer.add_child(shop)
	var st := Ep2ArmoryState.new()
	st.acquire(Ep2ArmoryState.WIN)
	shop.open_shop(st, 10)
	var mp18_row: int = -1
	var gear_row: int = -1
	for i in Ep2ArmoryState.SHOP.size():
		if str(Ep2ArmoryState.SHOP[i]["id"]) == Ep2ArmoryState.MP18: mp18_row = i
		if str(Ep2ArmoryState.SHOP[i]["id"]) == "river_gear": gear_row = i
	shop.index = mp18_row
	for f in 4:
		await get_tree().process_frame
	var spin_a: float = shop.showcase_spin
	for f in 30:
		await get_tree().process_frame
	_check("highlighting the MP18 puts the MP18 in the display case", shop.showcase_key == Ep2ArmoryState.MP18)
	_check("...and it turns slowly (well under a turn a second)", shop.showcase_spin > spin_a and Ep2ArmoryShop.SHOWCASE_SPEED < 1.0)
	shop.index = mp18_row + 1                       # its snail drums: the case keeps the gun they feed
	await get_tree().process_frame
	_check("the ammunition row shows the gun it feeds", shop.showcase_key == Ep2ArmoryState.MP18)
	shop.index = gear_row
	await get_tree().process_frame
	await get_tree().process_frame
	_check("the water & river gear has its own piece in the display case (founder 2026-11-03)", shop.showcase_key == "river_gear" and shop._case_box.visible)
	for screen in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(844, 390), Vector2i(390, 844)]:
		get_window().size = screen
		shop.index = Ep2ArmoryState.SHOP.size() - 1
		await get_tree().process_frame
		await get_tree().process_frame
		var last: Rect2 = shop.row_rect(shop.index)
		var case_r: Rect2 = shop.showcase_rect()
		var rows_ok: bool = last.end.y <= shop.size.y and last.position.y >= 0.0 and last.size.y >= 33.9
		var apart: bool = not shop.case_shown() or not case_r.intersects(last)
		_check("%dx%d: the last thing on the counter is on screen without scrolling, beside the case" % [screen.x, screen.y], rows_ok and apart and case_r.end.y <= shop.size.y,
			"%s case %s size %s" % [last, case_r, shop.size])
	shop.hide()
	await get_tree().process_frame
	_check("closing the panel stops the case rendering", shop._case_vp.render_target_update_mode == SubViewport.UPDATE_DISABLED)
	layer.queue_free()


# --- founder 2026-11-02: the real bison, carrion birds, the founder's plants, Dude's telling -----------------------------------

func _test_real_bison() -> void:
	print("-- THE REAL BISON")
	var scene: PackedScene = load(Ep2Stampede.MODEL) as PackedScene
	_check("the bison model is in the project", scene != null)
	if scene == null:
		return
	var bison: Node3D = scene.instantiate() as Node3D
	var ap: AnimationPlayer = bison.find_children("*", "AnimationPlayer", true, false).front()
	_check("it has the gallop the herd plays", ap != null and ap.has_animation("run") and ap.get_animation("run").length > 0.3)
	var tris: int = 0
	for mi in bison.find_children("*", "MeshInstance3D", true, false):
		for s in (mi as MeshInstance3D).mesh.get_surface_count():
			tris += (mi as MeshInstance3D).mesh.surface_get_array_index_len(s) / 3
	_check("it stays within the 15k triangle budget", tris > 3000 and tris <= 15000, str(tris))
	bison.free()


func _test_carrion() -> void:
	print("-- VULTURES AT THE CARCASSES")
	var birds := Ep2CarrionVultures.new()
	add_child(birds)
	var far := Vector3(200.0, 0.0, 0.0)
	birds.add_body(Vector3.ZERO)
	for i in int(19.0 * 10.0):
		birds.step(0.1, far)
	_check("no bird comes straight away (nothing inside 19 s of the death)", birds.birds.is_empty())
	for i in int(22.0 * 10.0):
		birds.step(0.1, far)
	_check("after the delay one or two come down", birds.feeders() >= 1 and birds.feeders() <= Ep2CarrionVultures.MAX_AT_BODY, str(birds.feeders()))
	var high: float = (birds.birds[0]["node"] as Node3D).position.y
	for i in int((Ep2CarrionVultures.DESCEND_S + 0.5) * 10.0):
		birds.step(0.1, far)
	var landed: Node3D = birds.birds[0]["node"]
	_check("they spiral down and land beside the body", birds.feeding() == birds.feeders() and landed.position.y < 0.3 and Vector2(landed.position.x, landed.position.z).length() < 1.5,
		"%s from %.1f" % [str(landed.position), high])
	var neck: Node3D = birds.birds[0]["neck"]
	var angles: Array = []
	for i in 160:                      # eight seconds: it pecks in bouts, with the head up between them
		birds.step(0.05, far)
		angles.append(neck.rotation.x)
	_check("on the ground the head bobs (pecking)", angles.max() - angles.min() > 0.2)
	birds.step(0.1, Vector3(8.0, 0.0, 0.0))
	_check("riding within 12 m lifts them off", birds.feeders() == 0 and not birds.birds.is_empty())
	for i in int((Ep2CarrionVultures.FLEE_S + 0.5) * 10.0):
		birds.step(0.1, Vector3(8.0, 0.0, 0.0))
	_check("they fly off and are gone", birds.birds.is_empty())
	for i in int(45.0 * 10.0):
		birds.step(0.1, Vector3(20.0, 0.0, 0.0))
	_check("no bird comes down while he stands within 25 m", birds.birds.is_empty())
	for i in int(1.0 * 10.0):
		birds.step(0.1, far)
	for i in int((Ep2CarrionVultures.DESCEND_S + 0.5) * 10.0):
		birds.step(0.1, far)
	_check("they come back once he has gone", birds.feeding() >= 1)
	birds.notify_shot(Vector3(100.0, 2.0, 0.0), Vector3(-1.0, 0.0, 0.0))
	_check("a shot past them lifts them off", birds.feeders() == 0)
	birds.clear()
	for i in 12:
		birds.add_body(Vector3(float(i) * 40.0 - 220.0, 0.0, 0.0))
	for i in int(45.0 * 10.0):
		birds.step(0.1, Vector3(0.0, 0.0, 400.0))
	_check("the feeders are capped however many bodies lie out", birds.feeders() > 0 and birds.feeders() <= Ep2CarrionVultures.MAX_FEEDERS, str(birds.feeders()))
	birds.clear()
	_check("a restaged trail clears them", birds.birds.is_empty() and birds.bodies.is_empty())
	birds.queue_free()
	var trail: LakeTrailChamber = TRAIL.instantiate() as LakeTrailChamber
	add_child(trail)
	trail.set_physics_process(false)
	trail.setup(0, [], 0)
	_check("the trail keeps the carrion birds", trail._carrion != null)
	if trail._carrion != null:
		trail._drop_bandit(0)
		_check("a dead bandit is a body for them", trail._carrion.bodies.size() == 1)
	trail.free()


func _test_patch_plants() -> void:
	print("-- THE FOUNDER'S PLANTS IN THE PATCH")
	var root := Node3D.new()
	add_child(root)
	var patch: Node3D = Ep2BudPatch.build(root)
	_check("the drawn stand-ins hold the bed until the pack is there", patch.get_node_or_null("StandInBed") != null)
	var calls: int = 0
	while not Ep2BudPatch.upgrade_step(patch) and calls < 20:
		calls += 1
	_check("one plant per call, so a mounting pack never costs one long frame", calls == Ep2BudPatch.PLANTS.size() - 1, str(calls))
	_check("every founder plant stands in the bed", patch.find_children("ChillBudPlant_founder*", "", true, false).size() == Ep2BudPatch.PLANTS.size())
	_check("the stand-ins are retired", patch.get_node("StandInBed").is_queued_for_deletion())
	for row in Ep2BudPatch.PLANTS:
		_check("not the pickaxe: " + str(row["path"]).get_file(), not "war_pick" in str(row["path"]))
	root.queue_free()


## Founder 2026-11-22 P0-B: Chill Buds are absent from Tabs until Dude's first grant (gift, ranch sale or patch), then stay.
func _test_tabs_bud_gate_1122() -> void:
	print("-- TABS: NO CHILL BUD BEFORE DUDE (2026-11-22)")
	var saved: Dictionary = {"n": GameManager.chill_buds, "u": GameManager.chill_buds_unlocked}
	GameManager.chill_buds = 0
	GameManager.chill_buds_unlocked = false
	var sel := Ep2WeaponSelector.new()
	add_child(sel)
	sel.refresh_supplies()
	sel.select_bud()
	_check("before Dude: no Chill Bud row and nothing to select", not sel.bud_card.visible and not sel.bud_use.visible and not sel.bud_selected)
	GameManager.add_chill_buds(1)
	sel.refresh_supplies()
	_check("after Dude's gift: the row appears", GameManager.chill_buds_unlocked and sel.bud_card.visible)
	GameManager.take_chill_bud()
	sel.refresh_supplies()
	_check("spending the last bud keeps the (earned) row", sel.bud_card.visible)
	sel.queue_free()
	GameManager.chill_buds = int(saved["n"])
	GameManager.chill_buds_unlocked = bool(saved["u"])
	# the bigger farm still stands clear of the paddock fence (x = -4) and reads as more than one cluster
	_check("the farm's west edge clears the paddock fence", Ep2BudPatch.POS.x + Ep2BudPatch.BED_OFFSET.x - Ep2BudPatch.BED.x > -4.0)
	_check("the farm holds several groves", Ep2BudPatch.PLANTS.filter(func(r): return not bool(r["tree"])).size() >= 6)


func _test_dude_announces() -> void:
	print("-- DUDE TELLS HIM ABOUT THE BUDS")
	_check("until its take is recorded the line is still seen, never silent (Dude's voice is on the second account: lines_pending_second_account)",
		Ep2Speech.pace("dude_ranch_16", str(Ep2StableYard.CONV_LINES["dude_ranch_16"][1])) > 2.0)
	var said: String = str(Ep2StableYard.CONV_LINES["dude_ranch_16"][1]).to_lower()
	_check("he says where and what for", "patch" in said and "chill buds" in said and "heal" in said and "logan" in said, said)


# --- 5. the Chill Bud patch ----------------------------------------------------------------------------------------------------

func _test_bud_patch() -> void:
	print("-- DUDE'S CHILL BUD PATCH")
	var root := Node3D.new()
	add_child(root)
	var patch: Node3D = Ep2BudPatch.build(root)
	_check("a small fenced bed of plants stands outside the ranch fence", patch.find_children("*ChillBudPlant*", "", true, false).size() >= 6
		and Ep2BudPatch.POS.x > -4.0 and Ep2BudPatch.BED.x < 3.0, str(patch.find_children("*ChillBudPlant*", "", true, false).size()) + " " + str(patch.get_children().map(func(n): return n.name)))
	_check("E reaches the patch only beside it", Ep2BudPatch.in_reach(Ep2BudPatch.POS + Vector3(1.2, 0, 0)) and not Ep2BudPatch.in_reach(Ep2BudPatch.POS + Vector3(6, 0, 0)))
	root.queue_free()
	var town: GoldTownChamber = (load("res://src/episode2/chamber/gold_town.tscn") as PackedScene).instantiate() as GoldTownChamber
	var buds: int = GameManager.chill_buds
	GameManager.purse_add("btc", 3)
	var btc: int = GameManager.purse_balance("btc")
	_check("a paid patch purchase stores the buds in Tabs", town.buy_buds_at_patch("buds_two", "btc") and GameManager.chill_buds == buds + 2
		and GameManager.purse_balance("btc") == btc - 1)
	GameManager.purse_spend("btc", GameManager.purse_balance("btc"))
	_check("no crypto, no buds (nothing free from the patch)", not town.buy_buds_at_patch("buds_five", "btc") and GameManager.chill_buds == buds + 2)
	_check("the patch panel sells only the patch's stock", Ep2BudPatchShop.new()._catalogue() == Ep2BudPatch.STOCK)
	town.free()


# --- 6. the bandits -----------------------------------------------------------------------------------------------------------

func _test_bandits() -> void:
	print("-- TRAIL BANDITS: rushers, holdouts, a seated rider")
	var c: LakeTrailChamber = TRAIL.instantiate() as LakeTrailChamber
	add_child(c)
	c.set_physics_process(false)
	c.setup(0, [], 0)
	c.debug_invulnerable = true
	var rushers: Array = []
	var holdouts: Array = []
	var rider: Dictionary = {}
	for b in c._bandits:
		match str(b["role"]):
			"rush": rushers.append(b)
			"hold": holdouts.append(b)
			"ride": rider = b
	_check("some bandits rush and the rest hold behind rocks", rushers.size() >= 5 and holdouts.size() >= 8, "%d / %d" % [rushers.size(), holdouts.size()])
	var hidden: bool = true
	for b in holdouts:
		hidden = hidden and is_equal_approx((b["root"] as Node3D).position.y, (b["home"] as Vector3).y - LakeTrailChamber.HOLDOUT_HIDE)
	_check("holdouts crouch fully below their rock's crest until they telegraph", hidden)
	var r: Dictionary = rushers[0]
	var start: Vector3 = c._bandit_world_position(r)
	c._place_at_distance(maxf(0.0, float(r["s"]) - 40.0))
	var rushed: bool = false
	for frame in 60 * 4:
		c.step(1.0 / 60.0)
		if bool(r["exposed"]):
			rushed = true
	var moved: float = c._bandit_world_position(r).distance_to(start)
	_check("a rusher leaves his rock and runs at Lil Blunt", rushed and moved > 3.0, "moved %.1f m" % moved)
	_check("...standing in the open, never crouched", is_equal_approx((r["root"] as Node3D).position.y, (r["home"] as Vector3).y) or str(r["state"]) == "dead")
	# founder 2026-11-22: two landed pick swings put a man down (a round still drops him at once)
	var man: Dictionary = {}
	for b in rushers:
		if str(b["state"]) != "dead" and (b["root"] as Node3D).visible:
			man = b
			break
	if man.is_empty():
		_check("a living rusher to swing at", false)
	else:
		var chest: Vector3 = c._bandit_world_position(man) + Vector3(0.0, 1.1, 0.0)
		var eye: Vector3 = chest + Vector3(1.5, 0.15, 0.0)
		var aim: Vector3 = (chest - eye).normalized()
		c._melee = true
		c._hit_along(eye, aim)
		var after_one: String = str(man["state"])
		c._hit_along(eye, aim)
		c._melee = false
		_check("a man takes two pick swings: the first wounds him, the second puts him down", after_one != "dead" and str(man["state"]) == "dead"
			and int(man.get("pick_hits", 0)) == Ep2ArmoryState.PICK_HITS_PERSON, "%s -> %s (%d)" % [after_one, man["state"], int(man.get("pick_hits", 0))])
	var seated: bool = bool(rider.get("seated", false))
	_check("the chasing rider is a rigged man in the ranch ride pose", seated and (rider["folk"] as Ep2TownFolk).current_clip() == Ep2RanchPose.RIDE.to_lower(),
		(rider["folk"] as Ep2TownFolk).current_clip() if not rider.is_empty() else "no rider")
	_check("...sitting on the saddle, not standing on the horse", seated and float(rider["seat_y"]) < LakeTrailChamber.SADDLE_HEIGHT,
		str(rider.get("seat_y", -1)))
	var folk: Ep2TownFolk = rider["folk"]
	c._bandit_rest(rider)
	_check("...and his rest between shots keeps him seated (never the rig's standing idle)", folk.current_clip() == Ep2RanchPose.RIDE.to_lower())
	_check("the trail names Logan's camp ahead, well before the shore", c._visuals.find_child("LogansLakeSignpost", true, false) != null
		and LakeTrailChamber.SIGNPOST_BEFORE_END > LakeTrailChamber.LAKE_REVEAL_DISTANCE)
	_check("the desert floor turns to grassland toward the lake", bool(c._sand_material.get_shader_parameter("has_forest")))
	# THE SIGHT (Guns Buff): red + a reaction while a living hostile is under it
	var live: int = -1
	for i in c._bandits.size():
		if str(c._bandits[i]["state"]) != "dead" and (c._bandits[i]["root"] as Node3D).visible:
			live = i
			break
	if live >= 0:
		# FIX THE SHIT 2 G10 (2026-12-09): a round no longer passes through rock, so the sight is checked from a side with a clear
		# line to him (a holdout crouches behind his rock; looking through the rock the sight rightly stays off)
		var aimp: Vector3 = c.get_bandit_aim_position(live)
		var eye: Vector3 = Vector3.INF
		for off in [Vector3(0, 0, -6), Vector3(0, 0, 6), Vector3(6, 0, 0), Vector3(-6, 0, 0), Vector3(0, 6, -2), Vector3(4, 4, 4), Vector3(-4, 4, -4)]:
			var e: Vector3 = aimp + off
			if c.shot_line.first_solid(e, (aimp - e).normalized()) > e.distance_to(aimp):
				eye = e
				break
		_check("a living bandit can be seen from some side (not buried in his rock)", eye != Vector3.INF)
		if eye == Vector3.INF:
			eye = aimp + Vector3(0.0, 0.0, -6.0)
		var on: Vector3 = (aimp - eye).normalized()
		_check("the sight reads ON a living bandit under it", c.aim_on_target(eye, on))
		_check("...and OFF when the view is turned away", not c.aim_on_target(eye, -on))
	var hud := Ep2FpsHud.new()
	add_child(hud)
	hud.ads = 1.0
	hud.on_target = true
	for i in 12:
		hud._process(1.0 / 60.0)
	_check("on a target the sight eases to red (lock reaction)", hud._lock_k > 0.95)
	hud.on_target = false
	for i in 30:
		hud._process(1.0 / 60.0)
	_check("off the target it returns to the aim colour", hud._lock_k < 0.05)
	hud.free()
	c.queue_free()


# --- 1/2. frame cost of the town crowd's street graph ------------------------------------------------------------------------------

## Founder 2026-11-01 (evening): mounting Dude's horse "forces the player to turn around". The trail takes the gaze he mounted with,
## whole, and the town's mount never turns him; the ride song is read in a build step, never in the hand-over frame.
func _test_mount_gaze() -> void:
	print("-- MOUNT: no forced turn, no song read at the swap")
	var c: LakeTrailChamber = TRAIL.instantiate() as LakeTrailChamber
	c.handoff = {"yaw": 0.0, "pitch": 0.1}
	add_child(c)
	c.set_physics_process(false)
	var back: float = wrapf(c._travel_yaw + 2.6, -PI, PI)
	c.handoff = {"yaw": back, "pitch": 0.1}
	c.setup(0, [], 0)
	back = wrapf(c._travel_yaw + 2.6, -PI, PI)
	c.handoff = {"yaw": back, "pitch": 0.1}
	c._apply_handoff_gaze(c._travel_yaw, -0.075, PI)
	_check("looking back toward town as he mounts, the trail keeps that view (no swing to the road)", absf(wrapf(c._look_yaw - back, -PI, PI)) < 0.01,
		"look %.2f wanted %.2f" % [c._look_yaw, back])
	var src: String = FileAccess.get_file_as_string("res://src/episode2/chamber/lake_trail.gd")
	_check("the trail's own setup takes the whole gaze (no +-0.65 clamp)", "_apply_handoff_gaze(_travel_yaw, -0.075, PI)" in src)
	_check("the town's mount no longer turns him to a fixed heading", not ("atan2(10.0,-9.0)" in FileAccess.get_file_as_string("res://src/episode2/chamber/gold_town.gd")))
	_check("the ride song is warmed by a trail build step", c._build_steps().has(c._step_warm_music))
	c.free()


## Guns Buff §5: the one-time buffalo stampede - telegraphed, shootable (one Sharps round drops a bison), dodgeable, fair if caught,
## and never again once the herd has passed.
func _test_stampede() -> void:
	print("-- STAMPEDE: shoot or get out of the way, once")
	var keep: bool = GameManager.ep2_stampede_done
	GameManager.ep2_stampede_done = false
	var c: LakeTrailChamber = TRAIL.instantiate() as LakeTrailChamber
	add_child(c)
	c.set_physics_process(false)
	c.setup(0, [], 0)
	c.debug_invulnerable = true
	c._place_at_distance(LakeTrailChamber.STAMPEDE_S - 5.0)
	c._route_s = LakeTrailChamber.STAMPEDE_S - 5.0
	c._tick_stampede(0.1)
	_check("no herd before its stretch of the trail", c._stampede == null)
	c._route_s = LakeTrailChamber.STAMPEDE_S + 1.0
	c._place_at_distance(c._route_s)
	c._speed = LakeTrailChamber.MAX_RIDE_SPEED
	c._tick_stampede(0.1)
	var st: Ep2Stampede = c._stampede
	_check("the herd forms on its stretch of the trail", st != null and st.active and st.herd.size() == Ep2Stampede.COUNT)
	_check("...first a telegraph (rumble and dust, no charge yet)", st != null and st.telegraphing())
	if st == null:
		c.free()
		GameManager.ep2_stampede_done = keep
		return
	var start0: Vector3 = st.herd[0]["pos"]
	for i in int(Ep2Stampede.TELEGRAPH * 60.0) + 30:
		st.step(1.0 / 60.0, Vector3(0, 0, -9999))
	_check("...then it charges", (st.herd[0]["pos"] as Vector3).distance_to(start0) > 3.0)
	# shoot the lead bison with the buffalo gun: one round drops it and it stays down
	var lead: Dictionary = st.herd[0]
	# the eye in front of the herd, looking back down its line: the front row stands first in every line of fire
	var eye: Vector3 = (lead["pos"] as Vector3) + Vector3(0, 1.4, 0) + st.heading * 25.0
	var aim: Vector3 = ((lead["pos"] as Vector3) + Vector3(0, 1.15, 0) - eye).normalized()
	_check("the sight turns red on a charging bison", st.under_sight(eye, aim))
	var hit: float = st.shoot(eye, aim, true)
	_check("one buffalo-gun round drops a bison", hit > 0.0 and bool(lead["dead"]) and st.killed == 1)
	var second: Dictionary = st.herd[1]
	eye = (second["pos"] as Vector3) + Vector3(0, 1.4, 0) + st.heading * 25.0
	var aim2: Vector3 = ((second["pos"] as Vector3) + Vector3(0, 1.15, 0) - eye).normalized()
	st.shoot(eye, aim2, false)
	_check("another gun needs two hits", not bool(second["dead"]))
	st.shoot(eye, aim2, false)
	_check("...and the second drops it", bool(second["dead"]) and st.killed == 2)
	# caught in its path: trampled (a hurt, never an instant death)
	var in_path: Vector3 = (st.herd[4]["pos"] as Vector3) + st.heading * 0.5
	var tramples: int = st.trample_count
	st.step(1.0 / 60.0, in_path)
	_check("standing in the herd's path tramples him", st.trample_count > tramples)
	# out of the way: the rest pass him by and the event ends for good
	for i in 60 * 30:
		st.step(1.0 / 60.0, Vector3(0, 0, -9999))
		if not st.active:
			break
	_check("the herd passes and the stampede is over", st.done and not st.active)
	_check("...and it is written so it never comes again on this save", GameManager.ep2_stampede_done)
	var again := c._stampede
	c._stampede = null
	c._tick_stampede(0.1)
	_check("riding the stretch again: no second herd", c._stampede == null)
	again.queue_free()
	c.free()
	GameManager.ep2_stampede_done = keep


## Guns Buff §6: the horizon tells the truth - Dude's ranch trees are drawn at every range (they stand 160 m on this side of the town,
## so they can never pop in late in front of it), and Logan's Lake stands where the lake road really ends, seen from the woods.
func _test_horizon() -> void:
	print("-- HORIZON: ranch before town, the lake where the road ends")
	var root := Node3D.new()
	add_child(root)
	var props: Array = []
	var walls: Array = []
	Ep2StableYard.build(root, props, walls)
	var ranges_ok: bool = true
	var found: int = 0
	for n in root.find_children("Ranch*", "MultiMeshInstance3D", true, false):
		found += 1
		ranges_ok = ranges_ok and (n as GeometryInstance3D).visibility_range_end == 0.0
	_check("the ranch's trees are drawn at any distance (no late pop-in in front of the town)", found >= 2 and ranges_ok, "%d multimeshes" % found)
	_check("the ranch stands between the forest and the town on the ride in", Ep2StableYard.PADDOCK.position.y < Ep2GoldTown.TOWN_Z
		and Ep2StableYard.PADDOCK.position.y > WoodsQuadChamber.FOREST_END_Z)
	var g: Node3D = Ep2LakeGlimpse.build(root)
	var last: Vector2 = Ep2LakeRoad.POINTS[Ep2LakeRoad.POINTS.size() - 1]
	_check("the woods' distant lake stands at the lake road's real end", g.position.distance_to(Ep2LakeRoad.ORIGIN + Vector3(last.x, 0, last.y)) < 40.0)
	_check("...with water, a pine ring and Logan's camp smoke", g.find_child("GlimpseWater", true, false) != null
		and g.find_child("GlimpseCampSmoke", true, false) != null and (g.find_child("GlimpsePines", true, false) != null or g.find_child("GlimpseCrowns", true, false) != null))
	root.free()
	_check("the woods build the glimpse among their build steps", "_build_lake_glimpse" in FileAccess.get_file_as_string("res://src/episode2/chamber/woods_quad.gd"))


func _test_nav_cost() -> void:
	print("-- STALLS: the town crowd's street graph")
	var holder := Node3D.new()
	add_child(holder)
	var info: Dictionary = Ep2GoldTown.build(holder, true)
	var nav := Ep2TownNavigation.new()
	var t0: int = Time.get_ticks_usec()
	nav.configure(info)
	var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	_check("the crowd's street graph builds in well under a second (was ~9 s in one frame)", ms < 1500.0, "%.0f ms" % ms)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var same: bool = true
	for k in 4000:
		var p := Ep2TownNavigation.ORIGIN + Vector2(rng.randf() * 40.0, rng.randf() * 71.2)
		var inside: bool = true
		for rect in nav.blocked_rects:
			if rect.has_point(p): inside = false
		if inside:
			same = same and nav.is_clear(p) == (Ep2GoldTown.collide(p, Ep2TownNavigation.RADIUS, nav.walls, nav.props).distance_to(p) < 0.002)
	_check("...and answers exactly as the full wall/prop test did", same)
	holder.queue_free()


# --- 7/8. the lake: camp landmark, Dude's horse drinks and stays mountable ------------------------------------------------------

func _test_lake_horse() -> void:
	print("-- LOGAN'S LAKE: the horse drinks through the talk and can be ridden again")
	var session: Ep2SessionRoot = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(session)
	session.configure([{"chamber": "lake_trail"}, {"chamber": "miner_shaft"}], false)
	# CI shares a save directory. This fixture exercises the first meeting, before any shipment launch.
	session.armory.day88_outflow_started = false
	session._enter_chamber()
	var trail: LakeTrailChamber = session.get_active() as LakeTrailChamber
	if trail == null:
		_check("the trail starts", false)
		return
	trail._place_at_distance(trail.get_route_length())          # he rode the whole trail: the hand-over happens at the shore
	trail._player_pos += trail.lake_transform().basis.x * 1.3       # ...after the shore's short dismount to the right
	trail._resolve({"next_chamber": "logans_lake", "arrived_mounted": true, "trail_seconds": 60.0, "bandits_down": 0, "companion": ""})
	var c: LogansLakeChamber = session.get_active() as LogansLakeChamber
	_check("the lake takes over", c != null)
	if c == null:
		return
	c.set_physics_process(false)
	_check("Logan's camp smoke column is part of the lake (copied onto the trail's horizon)", c._visuals.find_child("CampSmokeColumn", true, false) != null)
	var horse: Node3D = c.get_horse_node()
	_check("Dude's horse is at the lake, not left behind with the trail", horse != null and horse.is_inside_tree() and horse.visible)
	_check("...walking down to the water after he slid off", c.get_horse_state() == "lead")
	for i in 60 * 10:
		c.step(1.0 / 60.0)
	_check("...then drinking at the water's edge (within ten seconds)", c.get_horse_state() == "drink" and c.get_horse_clip() == "horse_graze"
		and Vector2(horse.position.x - LogansLakeChamber.HORSE_DRINK.x, horse.position.z - LogansLakeChamber.HORSE_DRINK.z).length() < 0.2,
		"%s %s at %s" % [c.get_horse_state(), c.get_horse_clip(), horse.position])
	# meet Logan (ordinary movement) and let the whole talk run
	for i in 3600:
		var d: Vector3 = Vector3(-5.5, 0, 8) - c.get_player_position()
		if Vector2(d.x, d.z).length() < 0.35:
			break
		c._look_yaw = atan2(d.x, d.z)
		c.set_move_input(Vector2(0, 1))
		c.step(1.0 / 60.0)
	c.set_move_input(Vector2.ZERO)
	_check("meeting Logan starts the talk (he sees Lil Blunt: no [E], founder 2026-11-15)", c.get_beat() == LogansLakeChamber.Beat.INVESTIGATE)
	var drank_all_talk: bool = true
	for i in 60 * 8:
		c.step(1.0 / 60.0)
		if c.get_beat() == LogansLakeChamber.Beat.INVESTIGATE:
			drank_all_talk = drank_all_talk and c.get_horse_state() == "drink" and is_instance_valid(horse) and horse.visible
	_check("the horse drinks the whole time Logan talks", drank_all_talk)
	# the line playing now (since FIX THE SHIT 3 H5 the talk is two-way: Lil Blunt's lines are his own takes)
	var now_parts: PackedStringArray = c._dialogue.text.split(": ", true, 1)
	var now_id: String = Ep2TownVoiceBank.id_for("logan" if now_parts[0] == "LOGAN" else "lil_blunt", now_parts[1] if now_parts.size() == 2 else "")
	_check("...and the talk is subtitled exactly when it is not voiced", c._dialogue_panel.visible == (Ep2TownVoiceBank.stream(now_id) == null and Ep2Speech.captions_for_missing_takes))
	for i in 60 * 90:                                   # the whole talk (H5: ten voiced lines, about a minute)
		if c.get_beat() != LogansLakeChamber.Beat.INVESTIGATE: break
		c.step(1.0 / 60.0)
	# walk to the horse and mount it
	for i in 3600:
		var d2: Vector3 = horse.position - c.get_player_position()
		if c.can_mount_horse():
			break
		c._look_yaw = atan2(d2.x, d2.z)
		c.set_move_input(Vector2(0, 1))
		c.step(1.0 / 60.0)
	c.set_move_input(Vector2.ZERO)
	_check("after the talk, E beside the horse mounts it", c.can_mount_horse() and c.start_rig() and c.is_riding_horse())
	# F7 (2026-12-07): the horse first walks forward to him and stands side-on, then he swings up
	for i in 60 * 14:
		c.step(1.0 / 60.0)
		if c._mount_t < 0.0: break
	for i in 30:
		c.step(1.0 / 60.0)
	_check("...his eye rises into the saddle", c.eye_height > 2.0)
	var before: Vector3 = horse.position
	c._look_yaw = PI
	c.set_move_input(Vector2(0, 1))
	for i in 60:
		c.step(1.0 / 60.0)
	c.set_move_input(Vector2.ZERO)
	_check("...and the horse carries him", horse.position.distance_to(before) > 2.0)
	_check("E again slides him off; the horse stays, ready to be ridden again", c.start_rig() and not c.is_riding_horse() and is_instance_valid(horse) and horse.visible)
	session.queue_free()
