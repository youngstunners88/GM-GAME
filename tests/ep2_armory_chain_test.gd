extends Node
## Rich & Utah's unlock chain and weapon tabs, and the bud in Tabs (founder 2026-11-03).
## Run: .godot-cache/Godot_v4.3-stable_linux.x86_64 --headless res://tests/ep2_armory_chain_test.tscn

const OTHER_GUNS := [Ep2ArmoryState.REM, Ep2ArmoryState.BOW, Ep2ArmoryState.WIN, Ep2ArmoryState.BORCH, Ep2ArmoryState.SHOT,
	Ep2ArmoryState.MP18, Ep2ArmoryState.TOMMY]
var _failures: int = 0


func _check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		print("  [PASS] ", label)
	else:
		_failures += 1
		print("  [FAIL] ", label, " ", detail)


func _ready() -> void:
	var save_guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_window().size = Vector2i(1280, 720)
	_test_chain()
	_test_never_stranded()
	_test_saved()
	await _test_tabs()
	_test_assets()
	await _test_bud_in_tabs()
	save_guard = null
	print("EP2_ARMORY_CHAIN: %s" % ("ALL PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(0 if _failures == 0 else 1)


func _test_chain() -> void:
	print("-- THE CHAIN: Shipment, then the Sharps, then the rest")
	var town := GoldTownChamber.new()
	GameManager.purse_spend("btc", GameManager.purse_balance("btc"))
	GameManager.purse_add("btc", 60)
	_check("the Shipment is the counter's first row", str(Ep2ArmoryState.SHOP[0]["id"]) == Ep2ArmoryState.GATE_ITEM and str(Ep2ArmoryState.SHOP[0]["name"]) == "THE SHIPMENT")
	_check("before the Shipment the Sharps is refused and no coin moves", not town.buy("sniper", 3, "btc") and not town.armory.sniper_owned and GameManager.purse_balance("btc") == 60)
	for id in OTHER_GUNS:
		_check("before the Shipment %s is refused" % id, not town.buy(id, 0, "btc"))
	_check("the Shipment is sold first", town.buy("river_gear", 2, "btc") and town.armory.river_gear and GameManager.purse_balance("btc") == 58)
	for id in OTHER_GUNS:
		if not town.armory.owns(id):
			_check("after the Shipment %s still waits for the Sharps, and no coin moves" % id, not town.buy(id, 0, "btc") and not town.armory.owns(id) and GameManager.purse_balance("btc") == 58)
	_check("the row says what it is waiting for", Ep2ArmoryState.lock_note(town.armory, Ep2ArmoryState.MP18) == "SHARPS FIRST" and Ep2ArmoryState.lock_note(Ep2ArmoryState.new(), Ep2ArmoryState.MP18) == "SHIPMENT FIRST")
	_check("the Sharps is sold next", town.buy("sniper", 3, "btc") and town.armory.sniper_owned and town.armory.owns(Ep2ArmoryState.BUFF))
	for id in OTHER_GUNS:
		_check("the Sharps opens %s" % id, Ep2ArmoryState.unlocks_stock(town.armory, id))
		if not town.armory.owns(id):
			_check("...and %s can be bought" % id, town.buy(id, 0, "btc") and town.armory.owns(id))
	town.free()
	GameManager.purse_spend("btc", GameManager.purse_balance("btc"))


func _test_never_stranded() -> void:
	print("-- THE CHAIN NEVER STRANDS HIM")
	var st := Ep2ArmoryState.post_hideout()
	st.river_gear = true
	_check("ammunition for a gun he carries stays on sale before the Sharps", Ep2ArmoryState.unlocks_stock(st, "rifle_ammo"))
	st.acquire(Ep2ArmoryState.BORCH)
	_check("a gun he already owns is not waiting on the Sharps (the stranger's Borchardt)", Ep2ArmoryState.unlocks_stock(st, Ep2ArmoryState.BORCH))
	st.confiscate_firearms()
	_check("a gun the Sheriff holds can be bought back before the Sharps", st.is_held(Ep2ArmoryState.BORCH) and Ep2ArmoryState.unlocks_stock(st, Ep2ArmoryState.BORCH))
	_check("the lake ride needs the Shipment only, so an unaffordable Sharps never stops the story", st.river_gear and not st.sniper_owned)


func _test_saved() -> void:
	print("-- THE UNLOCKS ARE SAVED")
	var st := Ep2ArmoryState.new()
	st.purchase_river_gear("btc")
	var after: Ep2ArmoryState = _reload(st)
	_check("a save after the Shipment comes back with the Sharps open and the rest shut", Ep2ArmoryState.unlocks_stock(after, "sniper") and not Ep2ArmoryState.unlocks_stock(after, Ep2ArmoryState.TOMMY))
	st.purchase_sniper("btc")
	after = _reload(st)
	_check("a save after the Sharps comes back with everything open", after.sniper_owned and Ep2ArmoryState.unlocks_stock(after, Ep2ArmoryState.TOMMY))
	var fresh: Ep2ArmoryState = _reload(Ep2ArmoryState.new())
	_check("a fresh save starts locked", not Ep2ArmoryState.unlocks_stock(fresh, "sniper"))


## Through JSON, the way a save file carries it.
func _reload(st: Ep2ArmoryState) -> Ep2ArmoryState:
	var loaded := Ep2ArmoryState.new()
	loaded.restore(JSON.parse_string(JSON.stringify(st.snapshot())))
	return loaded


func _test_tabs() -> void:
	print("-- THE WEAPON TABS (every gun owned: the mystery rule is tests/ep2_weapons_test)")
	var layer := CanvasLayer.new()
	add_child(layer)
	var shop := Ep2ArmoryShop.new()
	layer.add_child(shop)
	var bought: Array = []
	shop.buy_requested.connect(func(id: String, _p: int, _t: String) -> void: bought.append(id))
	var owner := Ep2ArmoryState.post_hideout()
	owner.purchase_river_gear("btc")
	owner.purchase_sniper("btc")
	for id in Ep2ArmoryState.IDS:
		owner.acquire(id)
	shop.open_shop(owner, 50)
	shop.grace = 0.0
	await get_tree().process_frame
	var tabs: Array = shop._tabs()
	var keys: Dictionary = {}
	for tab in tabs:
		keys[str(tab["key"])] = true
	_check("eight tabs once he owns every gun: one per gun and his pickaxe, no gun twice", tabs.size() == 8 and keys.size() == 8 and tabs.size() == Ep2ArmoryShop.WEAPON_TABS.size() and shop._tab_btns.size() == 8, "%d tabs, %d buttons" % [tabs.size(), shop._tab_btns.size()])
	for i in tabs.size():
		shop._tab_btns[i].pressed.emit()
		for f in 3:
			await get_tree().process_frame
		var spin_a: float = shop.showcase_spin
		for f in 6:
			await get_tree().process_frame
		_check("%s: its model is in the case and turning" % tabs[i]["label"], shop.showcase_key == str(tabs[i]["key"]) and shop._case_piece != null and shop.showcase_spin > spin_a and shop.active_tab() == i)
		if str(tabs[i]["row"]) != "":
			_check("%s: the highlight is on the row that sells it" % tabs[i]["label"], str(Ep2ArmoryState.SHOP[shop.index]["id"]) == str(tabs[i]["row"]))
	_check("looking at a tab never buys anything, locked or not", bought.is_empty())
	shop.index = 0
	for f in 3:
		await get_tree().process_frame
	_check("the Shipment row shows the crate, and no gun tab is lit", shop.showcase_key == Ep2ArmoryState.GATE_ITEM and shop.active_tab() == -1)
	await _check_case_bow(shop)
	await _check_no_hands(layer)
	for screen in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(844, 390), Vector2i(667, 375), Vector2i(390, 844)]:
		get_window().size = screen
		for f in 3:
			await get_tree().process_frame
		var inside: bool = true
		var clear: bool = true
		var panel := Rect2(Vector2.ZERO, shop.size)
		if not shop.case_shown():
			_check("%dx%d: a phone has the cards alone, no tabs and no case" % [screen.x, screen.y], not shop._tab_btns.any(func(b: Button) -> bool: return b.visible) and shop.tabs_height() == 0.0)
			continue
		for t in tabs.size():
			var r: Rect2 = shop.tab_rect(t)
			inside = inside and panel.encloses(r)
			clear = clear and not r.intersects(shop.showcase_rect()) and not range(Ep2ArmoryState.SHOP.size()).any(func(i: int) -> bool: return r.intersects(shop.row_rect(i)))
			for u in range(t + 1, tabs.size()):
				clear = clear and not r.intersects(shop.tab_rect(u))
			var widest: float = Ep2ArmoryShop.FONT.get_string_size(str(tabs[t]["label"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 9 if r.size.x < 80.0 else 12).x
			inside = inside and widest <= r.size.x
		_check("%dx%d: every tab is on screen, its name fits, and it covers no row, tab or the case" % [screen.x, screen.y], inside and clear)
	get_window().size = Vector2i(1280, 720)
	var patch := Ep2BudPatchShop.new()
	layer.add_child(patch)
	patch.open_patch(5)
	_check("Dude's patch has no weapon tabs and never asks for the Shipment", patch._tab_btns.is_empty() and patch.tabs_height() == 0.0 and patch._lock_note("buds_two") == "")
	layer.queue_free()
	await get_tree().process_frame


## Nothing on the counter shows Lil Blunt's hands: not a tab, not a card's picture, not the case, for a gun he owns or not.
func _check_no_hands(layer: CanvasLayer) -> void:
	var seen_models: Dictionary = {}
	for tab in Ep2ArmoryShop.WEAPON_TABS:
		seen_models[str(tab["row"]) + str(tab["key"]).trim_suffix("_held")] = true
	_check("no weapon has two tabs", seen_models.size() == Ep2ArmoryShop.WEAPON_TABS.size())
	for owned in [true, false]:
		var st := Ep2ArmoryState.post_hideout() if owned else Ep2ArmoryState.new()
		if owned:
			for id in Ep2ArmoryState.IDS:
				st.acquire(id)
		var shop := Ep2ArmoryShop.new()
		layer.add_child(shop)
		shop.open_shop(st, 50)
		await get_tree().process_frame
		for id in Ep2ArmoryState.IDS + [Ep2ArmoryState.PICK]:
			var piece: Node3D = shop._showcase_model(id)
			_check("%s (%s): the case has its model, and it is the weapon alone" % [id, "owned" if owned else "not owned"], piece != null and _hands_on(piece).is_empty(), str(_hands_on(piece)) if piece != null else "no model")
			if piece != null:
				piece.free()
		shop.queue_free()
	var cards := Ep2ArmoryShop.new()
	for row in Ep2ArmoryState.SHOP:
		var id: String = str(row["id"])
		if id == Ep2ArmoryState.GATE_ITEM or Ep2ArmoryState.SHOP_AMMO.has(id) or id == "sniper_ammo":
			continue
		var art: Texture2D = cards._card_art(id)
		_check("%s: its card has a picture of its own, not the selector's (his gloves are on those)" % id, art != null and (id == Ep2ArmoryState.SHARPS_ITEM or art != Ep2WeaponSelector.ICONS[id]))
		if art != null and not id in [Ep2ArmoryState.WIN, Ep2ArmoryState.BOW]:      # these two carry the green GM emblem
			_check("%s: no green sleeve in it" % id, _green_share(art) < 0.002, "%.4f" % _green_share(art))
	cards.free()


## The parts of a model that are a hand, glove or arm: by name, by surface, or a scan known to carry them.
func _hands_on(piece: Node3D) -> Array:
	var out: Array = []
	for n in [piece] + piece.find_children("*", "", true, false):
		var file: String = str(n.scene_file_path)
		if file.contains("/meshy/") or file.contains("_held") or file.ends_with("winchester_1886_founder.glb") or file.ends_with("lil_blunt_gun_hand.glb"):
			out.append(file)
		if str(n.name).contains("Hand") or str(n.name).contains("Glove"):
			out.append(str(n.name))
		if n is MeshInstance3D:
			for i in (n as MeshInstance3D).mesh.get_surface_count():
				var m: Material = (n as MeshInstance3D).mesh.surface_get_material(i)
				if m != null and m.resource_name.begins_with("LilBlunt"):
					out.append(m.resource_name)
	return out


func _green_share(tex: Texture2D) -> float:
	var img: Image = tex.get_image()
	if img.is_compressed():
		img.decompress()
	var opaque: int = 0
	var green: int = 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c: Color = img.get_pixel(x, y)
			if c.a >= 0.5:
				opaque += 1
				if c.g > 0.20 and c.g > c.r * 1.10 and c.g > c.b * 1.30:
					green += 1
	return float(green) / maxf(opaque, 1.0)


## The case shows the bow he holds: braced, strung tip to tip, no arrow, no hands, and whole in the picture at every turn.
func _check_case_bow(shop: Ep2ArmoryShop) -> void:
	for id in [Ep2ArmoryState.BOW, "arrows"]:
		for i in Ep2ArmoryState.SHOP.size():
			if str(Ep2ArmoryState.SHOP[i]["id"]) == id:
				shop.index = i
		for f in 3:
			await get_tree().process_frame
		var bow: Node3D = shop._case_piece.find_child("DisplayBow", true, false) as Node3D if shop._case_piece != null else null
		_check("%s: the case shows the bow he holds" % id, bow != null and bow.get_node("Model").scene_file_path == Ep2Extras.BOW)
		if bow == null:
			continue
		_check("%s: no arrow and no hands on it" % id, bow.find_child("Arrow", true, false) == null and bow.find_child("*Hand*", true, false) == null)
		for i in 2:
			var tip: Vector3 = (bow.find_child(["Tip_Up", "Tip_Low"][i], true, false) as Node3D).position
			var line: MeshInstance3D = bow.get_node("String%d" % i)
			var half: float = (line.mesh as CylinderMesh).height * 0.5
			var ends: Array = [line.transform * Vector3(0, half, 0), line.transform * Vector3(0, -half, 0)]
			var middle := Vector3(0.0, 0.0, tip.z)
			_check("%s: the string runs from limb tip %d straight to the middle" % [id, i], (ends[0].distance_to(tip) < 0.002 and ends[1].distance_to(middle) < 0.002)
				or (ends[1].distance_to(tip) < 0.002 and ends[0].distance_to(middle) < 0.002), str(ends))
	for screen in [Vector2i(1280, 720), Vector2i(844, 390), Vector2i(390, 844)]:
		get_window().size = screen
		for f in 3:
			await get_tree().process_frame
		var view := Rect2(Vector2.ZERO, Vector2(shop._case_vp.size))
		var whole: bool = true
		var wide: float = 0.0
		for turn in 8:
			shop._case_turn.rotation.y = turn * PI * 0.25
			var lo := Vector2(INF, INF)
			var hi := -lo
			for n in shop._case_piece.find_children("*", "MeshInstance3D", true, false):
				var mi := n as MeshInstance3D
				for surface in mi.mesh.get_surface_count():
					for v in mi.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
						var p: Vector2 = shop._case_cam.unproject_position(mi.global_transform * v)
						lo = lo.min(p)
						hi = hi.max(p)
			whole = whole and view.encloses(Rect2(lo, hi - lo))
			wide = maxf(wide, (hi.x - lo.x) / view.size.x)
		_check("%dx%d: the whole bow stays in the case as it turns, and is big enough to read" % [screen.x, screen.y], whole and wide > 0.35, "whole %s width %.2f" % [whole, wide])


func _test_assets() -> void:
	print("-- THE MODELS ARE PACK-SAFE")
	var paths: Array = [Ep2Extras.SHIPMENT, Ep2Extras.PATCH_FROST]
	for tab in Ep2ArmoryShop.WEAPON_TABS:
		paths.append(str(tab["model"]))
	for path in paths:
		_check("%s streams with the extras pack, not the main pack" % str(path).get_file(), str(path).begins_with("res://src/episode2/extras/") and ResourceLoader.exists(path))
		if not ResourceLoader.exists(path):
			continue
		var model: Node3D = (load(path) as PackedScene).instantiate() as Node3D
		var tris: int = 0
		var marker: bool = false
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			marker = marker or str((mi as Node).name).to_lower().contains("icosphere")
			for s in (mi as MeshInstance3D).mesh.get_surface_count():
				tris += (mi as MeshInstance3D).mesh.surface_get_array_index_len(s) / 3
		_check("%s is within budget, with no marker sphere or rig" % str(path).get_file(), tris > 1000 and tris <= 12500 and not marker and model.find_children("*", "Skeleton3D", true, false).is_empty(), str(tris))
		model.free()


func _test_bud_in_tabs() -> void:
	print("-- A BUD BOUGHT FROM DUDE IS USABLE IN TABS")
	StateMachine.change_state(StateMachine.State.TRANSITIONING)
	StateMachine.change_state(StateMachine.State.PLAYING)
	var woods: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(woods)
	woods.setup()
	woods.set_physics_process(false)
	woods._health = 1
	woods._hud.health = 1
	woods._show_active = false
	woods._show_blocks_control = false
	var hud: Ep2FpsHud = woods.get_hud()
	GameManager.chill_buds = 0
	GameManager.purse_add("btc", Ep2StableYard.BUD_PRICE)
	var yard := Ep2StableYard.new()
	_check("Dude takes the coin and hands over the buds", yard.buy_buds() and GameManager.chill_buds == Ep2StableYard.BUD_PACK)
	yard.free()
	hud.toggle_armory()
	await get_tree().process_frame
	await get_tree().process_frame
	var panel: Ep2WeaponSelector = hud._panel
	_check("they show in Tabs with their count", panel.bud_card.is_visible_in_tree() and panel.bud_card.text.contains("×%d" % Ep2StableYard.BUD_PACK), panel.bud_card.text)
	panel.select_bud()
	panel.refresh_supplies()
	_check("they can be used from Tabs", not panel.bud_use.disabled)
	panel.bud_use.pressed.emit()
	_check("using one heals him and spends one", woods.get_health() == 3 and GameManager.chill_buds == Ep2StableYard.BUD_PACK - 1)
	hud.close_armory(false)
	woods.queue_free()
	await get_tree().process_frame
