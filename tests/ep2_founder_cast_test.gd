extends Node
## EP2 FOUNDER CAST (founder 2026-10-27, Drive): "This is the new sheriff that needs to replace the current one ... He is sheriff James
## so just replace them and keep the narrative and the voice as is"; "This is Renegade the charismatic auctioneer. He hosts the auction."
## Both are the founder's own Tripo models, rigged (Mixamo), reduced with meshoptimizer (clean faces: no Blender decimate), CMU clips,
## streamed in ep2_extras.pck. The town's Sheriff IS Sheriff James: the retired static model is gone, he walks on his clip, talks
## while his line plays and goes back to idle.
## Run: godot --headless res://tests/ep2_founder_cast_test.tscn
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _bone(sk: Skeleton3D, suffix: String) -> int:
	for i in sk.get_bone_count():
		if sk.get_bone_name(i).ends_with(suffix):
			return i
	return -1


## Load a streamed character, check rig, clips, height and budget; returns the instance (freed by the caller) or null.
func _character(label: String, path: String, height: float, clips: Array) -> Node3D:
	check("%s is in the streamed extras" % label, Ep2Extras.has(path))
	var ps: PackedScene = load(path) as PackedScene if ResourceLoader.exists(path) else null
	if ps == null:
		check("%s loads" % label, false)
		return null
	var root: Node3D = ps.instantiate() as Node3D
	add_child(root)
	var skels: Array = root.find_children("*", "Skeleton3D", true, false)
	var sk: Skeleton3D = skels[0] as Skeleton3D if not skels.is_empty() else null
	check("%s is skinned on a 65-bone Mixamo rig" % label, sk != null and Ep2Mouth.body_bones(sk) == 65 and _bone(sk, "Head") >= 0 and _bone(sk, "RightHand") >= 0)
	var aps: Array = root.find_children("*", "AnimationPlayer", true, false)
	var ap: AnimationPlayer = aps[0] as AnimationPlayer if not aps.is_empty() else null
	var missing: Array = []
	for c in clips:
		if ap == null or not ap.has_animation(c):
			missing.append(c)
	check("%s has his clips %s" % [label, str(clips)], missing.is_empty(), "missing %s" % str(missing))
	var lo := INF
	var hi := -INF
	var tris := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var bb: AABB = m.global_transform * m.get_aabb()
		lo = minf(lo, bb.position.y)
		hi = maxf(hi, bb.end.y)
		for si in m.mesh.get_surface_count():
			tris += int(m.mesh.surface_get_array_len(si) / 3) if m.mesh.surface_get_array_index_len(si) == 0 else int(m.mesh.surface_get_array_index_len(si) / 3)
	check("%s stands %.2f m on the ground" % [label, height], absf((hi - lo) - height) < 0.05 and absf(lo) < 0.05, "%.3f m, feet %.3f" % [hi - lo, lo])
	check("%s is a light model (10k - 25k triangles)" % label, tris > 10000 and tris < 25000, str(tris))
	return root


## A shopkeeper scan: streamed, skinned on the townfolk skeleton (Head bone), her Idle clip, her height, a light mesh.
func _keeper_model(label: String, path: String, height: float) -> void:
	check("%s is in the streamed extras" % label, Ep2Extras.has(path))
	var ps: PackedScene = load(path) as PackedScene if ResourceLoader.exists(path) else null
	if ps == null:
		check("%s loads" % label, false)
		return
	var root: Node3D = ps.instantiate() as Node3D
	add_child(root)
	var skels: Array = root.find_children("*", "Skeleton3D", true, false)
	var sk: Skeleton3D = skels[0] as Skeleton3D if not skels.is_empty() else null
	var aps: Array = root.find_children("*", "AnimationPlayer", true, false)
	var ap: AnimationPlayer = aps[0] as AnimationPlayer if not aps.is_empty() else null
	check("%s is skinned (a Head bone) with the Idle clip" % label, sk != null and _bone(sk, "Head") >= 0 and ap != null and ap.has_animation("Idle"))
	var lo := INF
	var hi := -INF
	var tris := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var bb: AABB = m.global_transform * m.get_aabb()
		lo = minf(lo, bb.position.y)
		hi = maxf(hi, bb.end.y)
		for si in m.mesh.get_surface_count():
			tris += int(m.mesh.surface_get_array_len(si) / 3) if m.mesh.surface_get_array_index_len(si) == 0 else int(m.mesh.surface_get_array_index_len(si) / 3)
	check("%s stands %.2f m on the ground" % [label, height], absf((hi - lo) - height) < 0.06 and absf(lo) < 0.05, "%.3f m, feet %.3f" % [hi - lo, lo])
	check("%s is a light model (10k - 32k triangles)" % label, tris > 10000 and tris < 32000, str(tris))
	root.queue_free()


func _ready() -> void:
	print("EP2 FOUNDER CAST:")
	var james: Node3D = _character("Sheriff James", "res://src/episode2/extras/folk/sheriff_james.glb", 1.80, ["Idle", "Walk", "Greet", "Point", "Talk", "Counter", "CigarPuff"])
	if james != null:
		james.queue_free()
	var renegade: Node3D = _character("Renegade", Ep2Extras.RENEGADE, 1.82, ["Idle", "Walk", "Greet", "Point", "Talk", "Counter"])
	if renegade != null:
		renegade.queue_free()
	var host: bool = false
	for e in Ep2JackHammer.AUCTION_CAST:
		host = host or (str(e["id"]) == "renegade" and str(e["role"]) == "host" and str(e["model"]) == Ep2Extras.RENEGADE)
	check("Renegade hosts the auction (the auction's cast list)", host)
	check("the retired static Sheriff is gone from the main pack", not ResourceLoader.exists("res://src/episode2/assets/town/sheriff.glb"))

	print("-- the walk-in shops' keepers (fix pack 2026-10-27: two more shopkeepers, women, behind the counters)")
	for row in [["the General Store keeper", Ep2Extras.SHOPKEEPER_GENERAL, 1.66], ["the Hotel desk keeper", Ep2Extras.SHOPKEEPER_HOTEL, 1.68],
			["Bam Bankman Free (the cell, fix pack 2026-10-27)", Ep2TownLaw.BAM_MODEL, 1.92]]:
		_keeper_model(str(row[0]), str(row[1]), float(row[2]))
	print("-- the town's Sheriff")
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var sheriff: Ep2TownFolk = c._sheriff
	check("the town restores the founder's previous Sheriff", sheriff != null and sheriff.model != null
		and sheriff.model.scene_file_path == GoldTownChamber.SHERIFF_MODEL)
	check("the previous Sheriff's pipe smoke remains", sheriff.get_node_or_null("CigSmoke") != null)
	var keepers: Array = c.get_shopkeepers()
	var placed: int = 0
	for row in GoldTownChamber.SHOPKEEPERS:
		var spots: Dictionary = Ep2GoldTown.shop_spots(str(row[0]))
		for k in keepers:
			if not spots.is_empty() and str((k as Node).name) == "Shopkeeper_" + str(row[0]):
				var to_counter: Vector3 = (spots["counter"] as Vector3) - (k as Ep2TownFolk).position
				var facing_ok: bool = absf(wrapf(atan2(to_counter.x, to_counter.z) - (k as Ep2TownFolk).rotation.y, -PI, PI)) < 0.35
				if Vector2((k as Ep2TownFolk).position.x - (spots["face"] as Vector3).x, (k as Ep2TownFolk).position.z - (spots["face"] as Vector3).z).length() < 0.2 and facing_ok:
					placed += 1
	check("both shopkeepers stand behind their counters (General Store, Hotel desk), facing the customer's side",
		not Ep2GoldTown.kit_v2 or placed == 2, "%d of %d placed (kit_v2 %s)" % [placed, keepers.size(), str(Ep2GoldTown.kit_v2)])
	if Ep2GoldTown.kit_v2:
		_jam_shop(c)
		_jam_speech(c)
		await _jam_sale(c)
	c.queue_free()
	await get_tree().process_frame
	print("EP2_FOUNDER_CAST: %s" % ["ALL PASS" if failures == 0 else "%d FAILURE(S)" % failures])
	get_tree().quit(failures)


## The storefront woman's jam (founder 2026-11-25): labelled jars on the General Store's counter top, her recorded walk-in line when Lil
## Blunt steps inside (heard from her: a 3D player on her), the second at her counter, nothing while he is out in the street.
func _jam_shop(c: GoldTownChamber) -> void:
	print("-- the General Store's jam and the storekeeper's voice (2026-11-25)")
	var js: Dictionary = c.get_jam_shop()
	var disp: Node3D = js["display"]
	check("jars of jam stand on the General Store's counter", disp != null and int(disp.jars) >= 8)
	if disp == null:
		return
	var tops: Array = []
	for j in disp.find_children("Jar_*", "Node3D", false, false):
		tops.append((j as Node3D).global_position.y)
	var counter: Vector3 = Ep2GoldTown.shop_spots("Bldg_A")["counter"]
	var off: float = Vector2(disp.global_position.x - counter.x, disp.global_position.z - counter.z).length()
	check("...resting on the counter top (jar centres 1.06-1.35 m), at the counter (%.2f m from its customer spot)" % off,
		tops.size() >= 8 and tops.min() > 1.06 and tops.max() < 1.35 and off < 2.2, str(tops))
	var labels: int = disp.find_children("Label", "MeshInstance3D", true, false).size()
	check("each jar is labelled and the card reads HOMEMADE JAM (one good only)", labels == int(disp.jars)
		and disp.find_child("Sign_HOMEMADE_JAM", true, false) != null)
	for id in GoldTownChamber.JAM_LINES:
		check("her line %s is recorded in the main pack" % id, Ep2TownVoiceBank.stream(id) != null
			and str(Ep2TownVoiceBank.LINES[id]["path"]).begins_with("res://src/episode2/audio/town_main/"))
	c._player_pos = Ep2GoldTown.shop_spots("Bldg_A")["out"]
	for i in 30:
		c.step(1.0 / 60.0)
	check("out in the street she says nothing", (js["said"] as Array).is_empty())
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_A", Vector3(0.0, 0.0, -1.2))
	c.step(1.0 / 60.0)
	check("walking in: \"Afternoon, sugar! Fresh jam today...\" from her own mouth", (js["said"] as Array) == [GoldTownChamber.JAM_LINES[0]]
		and (js["voice"] as AudioStreamPlayer3D).stream != null and (js["voice"] as AudioStreamPlayer3D).get_parent() == js["keeper"], str(js["said"]))
	c._player_pos = Vector3(counter.x, 0.0, counter.z)
	for i in 60 * 8:
		c.step(1.0 / 60.0)
	check("at her counter: the second line, once", (js["said"] as Array) == GoldTownChamber.JAM_LINES, str(js["said"]))


## Every spoken town line sounding right now, from any player in the tree.
func _heard() -> Array:
	var out: Array = []
	for n in get_tree().root.find_children("*", "AudioStreamPlayer3D", true, false) + get_tree().root.find_children("*", "AudioStreamPlayer", true, false):
		if n.playing and n.stream != null and Ep2TownVoiceBank.LINES.has(n.stream.resource_path.get_file().get_basename()):
			out.append(n.stream.resource_path.get_file().get_basename())
	return out


## The men behind her shop are heard only beside them: never at her counter, never through her back wall.
func _jam_speech(c: GoldTownChamber) -> void:
	print("-- only the storekeeper is heard in her shop")
	var js: Dictionary = c.get_jam_shop()
	var miners: Ep2BackLotMiners = c._miners
	var lot: Dictionary = miners._lot["L"]
	var digger = miners.miner("digger")
	var forkman = miners.miner("forkman")
	var beside: Vector3 = (digger.folk.position + forkman.folk.position) * 0.5
	var spot: Vector3 = Ep2GoldTown.shop_spots("Bldg_A")["counter"]
	var counter := Vector3(spot.x, 0.0, spot.z)
	var tick := func(at: Vector3, n: int) -> void:
		for i in n:
			c._player_pos = at
			c.step(1.0 / 60.0)
			miners._process(1.0 / 60.0)
	tick.call(beside, 5)
	lot["talk"] = 0
	lot["line"] = -1
	lot["t"] = 0.0
	(js["said"] as Array).clear()
	c._jam_wait = 0.0
	tick.call(beside, 2)
	check("beside them the miners' talk is heard", _heard() == ["miners_day88_1"], str(_heard()))
	tick.call(counter, 1)
	check("one step into her shop: their line stops, hers starts", _heard() == [GoldTownChamber.JAM_LINES[0]], str(_heard()))
	var others: Array = []
	var said: int = miners.talks_done.size()
	for i in 60 * 13:
		tick.call(counter, 1)
		for id in _heard():
			if not GoldTownChamber.JAM_LINES.has(id) and not others.has(id):
				others.append(id)
	check("through both her lines nobody else is heard", (js["said"] as Array) == GoldTownChamber.JAM_LINES and others.is_empty()
		and miners.talks_done.size() == said, "said %s, also heard %s" % [js["said"], others])
	(js["said"] as Array).clear()
	tick.call(counter, 2)
	tick.call(beside, 1)
	check("walking out on her stops her line", not (js["voice"] as AudioStreamPlayer3D).playing and (js["said"] as Array).is_empty(), str(js["said"]))
	tick.call(beside, 40)
	check("back beside the miners they tell the cut line again", _heard() == ["miners_day88_1"], str(_heard()))
	# the two gold talkers stand 1.6 m behind a shop: 2 m from them in the open, then as near on the other side of its wall
	tick.call(counter, 1)
	var other: Dictionary = miners._lot["R"]
	other["talk"] = 0
	other["line"] = -1
	other["t"] = 0.0
	tick.call(Vector3(21.4, 0.0, 1431.8), 2)
	var open_air: Array = _heard()
	tick.call(Vector3(20.0, 0.0, 1431.8), 1)
	check("a wall between cuts their talk, the open yard does not", open_air == ["miners_certs_1"] and _heard().is_empty(), "%s then %s" % [open_air, _heard()])


## The jam: 1/888 BTC out of the real purse and into the real save, handed over, eaten, and a leap for joy.
func _jam_sale(c: GoldTownChamber) -> void:
	print("-- buying the jam")
	var price: float = 1.0 / 888.0
	var purse: Dictionary = GameManager.token_purse.duplicate()
	var saved: String = FileAccess.get_file_as_string(GameManager.SAVE_PATH) if FileAccess.file_exists(GameManager.SAVE_PATH) else ""
	var spot: Vector3 = Ep2GoldTown.shop_spots("Bldg_A")["counter"]
	var counter := Vector3(spot.x, 0.0, spot.z)
	var away: Vector3 = Ep2GoldTown.shop_spots("Bldg_A")["out"]
	var visit := func(at: Vector3) -> void:
		c._player_pos = at
		for i in 3: c.step(1.0 / 60.0)
	var keeper: Ep2TownFolk = c._jam_keeper
	GameManager.token_purse["btc"] = price - 1e-8
	visit.call(away)
	check("away from her counter nothing is offered", not c._jam_prompt and not c._jam_try())
	visit.call(counter)
	check("at the counter the prompt names the jam and its exact price", c._hud._search.text.contains("jam") and c._hud._search.text.contains("1/888 BTC"), c._hud._search.text)
	check("a purse a hair short buys nothing", c.start_rig() and c._jam_t < 0.0 and GameManager.purse_btc_balance() == price - 1e-8)
	visit.call(away)
	check("walking away costs nothing and clears the prompt", GameManager.purse_btc_balance() == price - 1e-8 and c._hud._search.text == "", c._hud._search.text)
	# the save cannot be written: a folder stands where its temporary file goes
	GameManager.token_purse["btc"] = price
	visit.call(counter)
	var block: String = GameManager.SAVE_PATH + ".tmp"
	DirAccess.make_dir_absolute(block)
	c.start_rig()
	check("a save that fails gives the money back and serves nothing", c._jam_t < 0.0 and GameManager.purse_btc_balance() == price and c._jam_stock.visible)
	DirAccess.remove_absolute(block)
	check("exact funds buy it", c.start_rig() and c._jam_t >= 0.0 and GameManager.purse_btc_balance() == 0.0, str(GameManager.purse_btc_balance()))
	visit.call(away)
	check("leaving in the middle puts the shop back: jar, woman, his hands", c._jam_t < 0.0 and c._jam_stock.visible and keeper.position.is_equal_approx(c._jam_home)
		and keeper.rotation.x == 0.0 and c.has_player_control())
	GameManager.token_purse["btc"] = 1.0
	c._jam_said.clear()
	c._jam_wait = 0.0
	visit.call(counter)
	var her: AudioStreamPlayer3D = c.get_jam_shop()["voice"]
	check("she is talking when he buys", her.playing and c._jam_wait > 0.0)
	var skel: Skeleton3D = keeper.find_children("*", "Skeleton3D", true, false)[0]
	var wrist: int = Ep2BackLotMiners._bone(skel, ["righthand", "hand_r", "r_hand", "handr"])
	var hips: int = Ep2BackLotMiners._bone(skel, ["hips", "pelvis"])
	var drawn: Dictionary = {}
	var read := func() -> void:                       # the pose as drawn, after her reach is applied
		drawn["wrist"] = skel.global_transform * skel.get_bone_global_pose(wrist).origin
		drawn["hips"] = skel.global_transform * skel.get_bone_global_pose(hips).origin
	skel.skeleton_updated.connect(read)
	check("with a whole BTC he buys a jar", c.start_rig() and c._jam_t >= 0.0 and not c._jam_stock.visible and not c.has_player_control())
	var far: float = 0.0
	var hips_z: float = -9.0
	var peak: float = 0.0
	var gripped: bool = false
	var yum: String = ""
	var over: bool = false                            # she and he speak at once
	var t: float = 0.0
	while c._jam_t >= 0.0 and t < 6.0:
		c.start_rig()                                 # he keeps pressing
		c.step(1.0 / 60.0)
		t += 1.0 / 60.0
		await get_tree().process_frame
		peak = maxf(peak, c._player_pos.y - c._ground_y)
		if c._jam_t > 0.6 and c._jam_t < 1.0:
			far = maxf(far, (drawn["wrist"] as Vector3).distance_to(c._jam_jar.global_position))
			hips_z = maxf(hips_z, (Ep2GoldTown.world_to_local("Bldg_A", drawn["hips"]) - GoldTownChamber.JAM_COUNTER.COUNTER).z)
		for id in _heard():
			if GoldTownChamber.JAM_YUM.has(id):
				yum = id
				over = over or her.playing
		gripped = gripped or c._jam_t > 1.1 and is_instance_valid(c._jam_jar) and c._jam_jar.get_node("JamGrip").visible
	skel.skeleton_updated.disconnect(read)
	check("her hand is on the jar while she lifts it (wrist to jar %.2f m)" % far, far > 0.0 and far < 0.13)
	check("...and she leans over the counter, not through it (hips %.2f m from its middle, edge 0.43)" % -hips_z, hips_z < -0.5)
	check("Lil Blunt's own glove takes it", gripped)
	check("he leaps for joy (%.2f m) and lands on the boards with his hands free" % peak, peak > 0.3 and peak < 0.6 and c._player_pos.y == c._ground_y and c.has_player_control())
	check("he says how good it is, and nobody talks over him", yum == GoldTownChamber.JAM_YUM[0] and not over, "%s, over her: %s" % [yum, over])
	c._jam_said.erase(GoldTownChamber.JAM_LINES[1])
	c.step(1.0 / 60.0)
	check("she waits for him to finish", not her.playing and Ep2LbSays.busy(c))
	check("pressing all the while charged him once", absf(1.0 - GameManager.purse_btc_balance() - price) < 1e-12, "%.15f" % GameManager.purse_btc_balance())
	c.step(1.0 / 60.0)
	check("one jar a visit", not c._jam_prompt and not c._jam_try())
	GameManager.token_purse["btc"] = 5
	check("the save file loads", GameManager.load_session())
	check("after a reload the fraction is still spent", absf(1.0 - GameManager.purse_btc_balance() - price) < 1e-12, "%.15f" % GameManager.purse_btc_balance())
	visit.call(away)
	visit.call(counter)
	check("the next visit offers another", c._jam_prompt)
	GameManager.token_purse = purse
	if saved != "":
		var f := FileAccess.open(GameManager.SAVE_PATH, FileAccess.WRITE)
		f.store_string(saved)
		f.close()
	else:
		DirAccess.remove_absolute(GameManager.SAVE_PATH)
