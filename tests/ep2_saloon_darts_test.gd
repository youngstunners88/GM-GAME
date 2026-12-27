extends Node
## EP2 SALOON DARTS: the BONDS dart board in the saloon.
##  * Scoring follows the picture: 18 wedges clockwise from the top, bull / triple / double rings, off the board = 0.
##  * The barman sells the darts for exactly 1/28 BTC, once; short of it nothing is taken. The fraction left survives a save.
##  * The board outlives a move of its room (one board, one slate); a dart lands where the drop mark is: true at a full draw, low when short.
##  * Three darts are scored and pulled out again; [E] or walking off ends it; no gun fires meanwhile.
## Run: godot --headless res://tests/ep2_saloon_darts_test.tscn

const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const DT := 1.0 / 60.0
var failures := 0
var checks := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail if not ok else ""])
	if not ok:
		failures += 1


func _until(c: GoldTownChamber, done: Callable, seconds: float = 12.0) -> bool:
	for i in int(seconds / DT):
		if done.call():
			return true
		c.step(DT)
	return done.call()


func _stand(c: GoldTownChamber, local: Vector3) -> void:
	var p: Vector3 = Ep2GoldTown.local_to_world("Bldg_Saloon", local)
	c._player_pos = Vector3(p.x, c._player_pos.y, p.z)
	c.set_move_input(Vector2.ZERO)
	for i in 30:
		c.step(DT)


func _px(r: float, wedge: float) -> Dictionary:
	var a: float = wedge * TAU / 18.0
	return Ep2SaloonDarts.score_at(Vector2(sin(a), cos(a)) * r * Ep2SaloonDarts.PX)


func _scoring() -> void:
	var bonds: Array = []
	var wrong: String = ""
	for i in 18:
		var w: Array = Ep2SaloonDarts.WEDGES[i]
		for edge in [-0.45, 0.0, 0.45]:
			var h: Dictionary = _px(400.0, float(i) + edge)
			if h["bond"] != ("" if w[0] == "STAR" else w[0]):
				wrong += "%d/%.2f " % [i, edge]
		if w[0] != "STAR":
			bonds.append(w[0])
	check("every wedge scores its own bond, right to its edges", wrong == "", wrong)
	check("the save's bond list is the board's", bonds == Array(GameManager.DART_BONDS) and bonds.size() == Ep2SaloonDarts.BOND_COUNT, str(bonds))
	check("the bull is 50", _px(0.0, 0)["points"] == 50 and _px(190.0, 5)["points"] == 50)
	check("single / triple / double", _px(240.0, 0)["points"] == 10 and _px(291.0, 0)["points"] == 30 and _px(508.0, 0)["points"] == 20)
	check("stars score 25 and are no bond", _px(400.0, 1)["points"] == 25 and _px(400.0, 17)["kind"] == "star")
	check("the frame and the wall are a miss", _px(560.0, 3)["points"] == 0 and _px(900.0, 3)["kind"] == "miss")


func _purse() -> void:
	GameManager.reset_session()
	check("a new game has no darts", not GameManager.darts_owned)
	var price: float = Ep2SaloonDarts.PRICE_BTC
	check("the darts cost a 28th of a Bitcoin", is_equal_approx(price * 28.0, 1.0) and Ep2SaloonDarts.PRICE_TEXT == "1/28 BTC")
	GameManager.purse_add("eth", 5)
	check("no BTC: not sold, his ETH untouched", not GameManager.buy_darts(price) and GameManager.token_purse["btc"] is int and GameManager.token_purse["btc"] == 0
		and GameManager.token_purse["eth"] == 5)
	GameManager.purse_add("btc", 2)
	var before: Dictionary = GameManager.checkpoint_ledger()
	check("sold for a 28th of a Bitcoin", GameManager.buy_darts(price) and is_equal_approx(GameManager.purse_btc_balance(), 2.0 - price))
	check("the purse shows it in at most four decimals", GameManager.purse_btc_text() == "1.9643", GameManager.purse_btc_text())
	check("sold once", not GameManager.buy_darts(price) and is_equal_approx(GameManager.purse_btc_balance(), 2.0 - price))
	GameManager.record_dart("SMOKE")
	GameManager.record_dart("SMOKE")
	GameManager.record_dart("NOT A BOND")
	GameManager.record_dart_turn(70)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(GameManager.session_data()))
	GameManager.restore_checkpoint_ledger(before)
	check("a checkpoint gives back both the BTC and the darts", GameManager.purse_btc_balance() == 2.0 and not GameManager.darts_owned)
	GameManager.reset_session()
	GameManager.restore_session_data(saved)
	check("the save keeps the fraction, the darts, the best and the bonds", is_equal_approx(GameManager.purse_btc_balance(), 2.0 - price) and GameManager.darts_owned
		and GameManager.darts_best == 70 and GameManager.darts_bonds == ["SMOKE"], str(GameManager.token_purse))
	GameManager.purse_add("btc", 1)
	GameManager.purse_spend("btc", 2)
	check("whole-BTC trades keep the fraction", is_equal_approx(GameManager.purse_btc_balance(), 1.0 - price))
	saved["ep2_darts"] = {"owned": "yes", "best": 1e12, "bonds": ["XAUT", 7, "XAUT", "HACK"]}
	GameManager.restore_session_data(saved)
	check("a bad save is cleaned", not GameManager.darts_owned and GameManager.darts_best <= 225 and GameManager.darts_bonds == ["XAUT"])
	GameManager.reset_session()


func _ready() -> void:
	print("-- EP2 SALOON DARTS")
	_scoring()
	_purse()
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	c.step(DT)
	var d: Ep2SaloonDarts = c.get_darts()
	check("the board is on the saloon wall", d != null and d.is_ready())
	if d == null or not d.is_ready():
		_finish()
		return
	# the room is moved in the tree on every arrival and return
	var holder := Node.new()
	add_child(holder)
	c.reparent(holder)
	for i in 3:
		await get_tree().process_frame
	for i in 90:
		c.step(DT)
	check("moving the room leaves one board and one slate", d.is_ready() and d.find_children("Chalk*", "", true, false).size() == 1
		and d.find_children("*", "Label3D", true, false).size() == 2, str(d.get_children()))
	for id in ["dart_throw", "dart_thunk", "dart_pull"]:
		check("the %s sound is there to be loaded with the room" % id, ResourceLoader.exists(Ep2TownSoundscape.file(id)))
	# the lane from the line to the board
	var blocked: String = ""
	for i in 20:
		var p: Vector3 = d.transform * Vector3(0, 0, 0.8 + 0.14 * i)
		var q: Vector3 = c._collide(Vector3(p.x, 0.0, p.z))
		if Vector2(q.x - p.x, q.z - p.z).length() > 0.02:
			blocked += "%.2f " % (0.8 + 0.14 * i)
	check("nothing stands in the throwing lane", blocked == "", blocked)

	# --- at the bar ---
	_stand(c, GoldTownChamber.BAR_SPOT)
	check("the bar offers the darts and their price", "Buy darts - 1/28 BTC" in c._darts_prompt, c._darts_prompt)
	c.start_rig()
	check("short of BTC: nothing sold, he says so", not GameManager.darts_owned and c.get_darts_box() == null and c._hold > 0.5)
	_until(c, func() -> bool: return c._hold <= 0.0)
	GameManager.purse_add("btc", 1)
	c.start_rig()
	check("bought with a 28th of a Bitcoin", GameManager.darts_owned and is_equal_approx(GameManager.purse_btc_balance(), 1.0 - Ep2SaloonDarts.PRICE_BTC))
	var box: Node3D = c.get_darts_box()
	check("the barman brings the box up from under the bar", box != null and not box.visible)
	var poured: Array = [false]
	var seen: Array = [false]
	var arrived: bool = _until(c, func() -> bool:
		poured[0] = poured[0] or c.get_barman().stream.visible
		seen[0] = seen[0] or (is_instance_valid(box) and box.visible)
		return c.get_darts_box() == null)
	check("it slides along to him, nothing is poured, he takes it", arrived and seen[0] and not poured[0])
	_until(c, func() -> bool: return c._hold <= 0.0)
	c.step(DT)
	check("the bar stops selling once he has them", c._darts_prompt == "", c._darts_prompt)

	# --- at the line ---
	_stand(c, Vector3(2.6, 0.0, -4.7))
	var held: MeshInstance3D = d._hand_dart as MeshInstance3D
	check("his throwing hand is ready before the first throw, out of sight", held != null and not d._hand.visible)
	var vanes: int = 0
	for i in held.mesh.get_surface_count():
		var m := held.get_active_material(i) as StandardMaterial3D
		if m.albedo_texture != null and m.albedo_texture.resource_path == Ep2SaloonDarts.FEATHER:
			vanes += 1
			check("the held dart's feathers are lit by the room", not m.emission_enabled or m.emission_energy_multiplier == 0.0)
	check("the dart has painted feathers, not plain card", vanes > 0 and (load(Ep2SaloonDarts.FEATHER) as Texture2D).get_width() == 256)
	check("his first finger is whole", d._hand.find_child("FingerLeather", true, false) != null)
	check("the board offers a throw", "Throw darts" in c._darts_prompt, c._darts_prompt)
	var rounds: int = c.get_ammo()
	c.start_rig()
	check("he steps up", d.active())
	_until(c, func() -> bool: return d.phase == Ep2SaloonDarts.Phase.AIM)
	check("his feet are behind the line", absf((d.transform.affine_inverse() * c.get_player_position()).z - Ep2SaloonDarts.FACE_Z - Ep2SaloonDarts.OCHE) < 0.02)
	check("no weapon swap, reload or jump at the line", not c.select_weapon("remington") and not c.reload() and not c.jump())
	c.set_aim(true)
	for i in 30:
		c.step(DT)
	check("holding aim steadies his arm", d.steady > 0.95)
	c.set_aim(false)
	var worst: float = 0.0
	var start: Vector2 = d._aim
	c.look(Vector2(60, 0))
	check("the mouse moves the aim to the right", d._aim.x > start.x)
	for i in 3:
		# put the sight on a chosen bond, then let go
		var goal: Vector2 = Vector2(sin(i * 2.0), cos(i * 2.0)) * 400.0 * Ep2SaloonDarts.PX
		var eye: Vector3 = d.transform.affine_inverse() * c.get_camera().position
		var to := Vector3(goal.x, goal.y, Ep2SaloonDarts.FACE_Z) - eye
		var bull := Vector3(0, 0, Ep2SaloonDarts.FACE_Z) - eye
		var want := Vector2(atan2(to.x, -to.z) - atan2(bull.x, -bull.z), atan2(to.y, Vector2(to.x, to.z).length()) - atan2(bull.y, Vector2(bull.x, bull.z).length()))
		var r: bool = c.shoot()
		_until(c, func() -> bool: return d.draw >= 1.0 - DT, 3.0)
		d._aim += want - d.aim_now() - Vector2(0.0, d.drop_now())
		c.release_trigger()
		var n: int = i + 1
		_until(c, func() -> bool: return d.throws.size() == n or not r, 2.0)
		worst = maxf(worst, (d.last_hit["at"] as Vector2).distance_to(goal))
		if i < 2:
			_until(c, func() -> bool: return d.phase == Ep2SaloonDarts.Phase.AIM and d._t > 0.2, 2.0)
	check("three darts drawn true land where they were aimed", d.throws.size() == 3 and worst < 0.02, "%d darts, %.3f m off" % [d.throws.size(), worst])
	check("no round was fired", c.get_ammo() == rounds)
	check("the slate shows the turn", "This turn  %d" % d.turn_total() in d.slate_text() and d.turn_total() > 0 and GameManager.darts_best == d.turn_total(), d.slate_text())
	check("every word on the slate has its own figure, and they never share a place", d._slate.text.count("\n") == d._figures.text.count("\n")
		and d._slate.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT and d._figures.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT, d.slate_text())
	check("he throws from further back than a pub's 2.37 m", Ep2SaloonDarts.OCHE >= 3.4)
	check("three darts stand in the board", d._stuck.size() == 3)
	check("he pulls them out and steps back for another turn", _until(c, func() -> bool: return d.phase == Ep2SaloonDarts.Phase.AIM and d.throws.is_empty() and d._t > 0.2, 8.0) and d._stuck.is_empty())
	d._aim = Vector2.ZERO
	c.shoot()
	_until(c, func() -> bool: return d.draw >= 0.45, 2.0)
	check("he is still drawing: nothing flies before he lets go", d.drawing() and d.throws.is_empty() and c.get_hud().drop_mark < -0.1, str(c.get_hud().drop_mark))
	c.release_trigger()
	_until(c, func() -> bool: return d.throws.size() == 1, 2.0)
	check("drawn short, the dart drops low, and he is told why", (d.last_hit["at"] as Vector2).y < -0.2 and "SHORT" in d.draw_note(d.last_hit), str(d.last_hit))
	_until(c, func() -> bool: return d.phase == Ep2SaloonDarts.Phase.AIM and d._t > 0.3, 2.0)
	c.shoot()
	_until(c, func() -> bool: return d.draw >= 1.4, 3.0)
	c.release_trigger()
	_until(c, func() -> bool: return d.throws.size() == 2, 2.0)
	check("drawn too far it sails high", (d.last_hit["at"] as Vector2).y > 0.12 and "HIGH" in d.draw_note(d.last_hit), str(d.last_hit))
	check("no mark is left in the sight once it has flown", is_nan(c.get_hud().drop_mark))
	_until(c, func() -> bool: return d.phase == Ep2SaloonDarts.Phase.AIM, 2.0)
	c.start_rig()
	check("[E] ends it once his darts are out", _until(c, func() -> bool: return not d.active(), 6.0) and d._stuck.is_empty())
	for i in 40:
		c.step(DT)
	check("his own view and ammunition are back", c.get_hud().show_ammo and c.get_camera().fov > 60.0)
	var at: Vector3 = c.get_player_position()
	c._look_yaw = d.transform.basis.z.signed_angle_to(Vector3.BACK, Vector3.DOWN)
	c.set_move_input(Vector2(0, 1))
	for i in 20:
		c.step(DT)
	check("he walks away freely", c.get_player_position().distance_to(at) > 0.4)
	_finish()


func _finish() -> void:
	GameManager.reset_session()
	print("EP2 SALOON DARTS: %d checks, %d failures" % [checks, failures])
	print("ALL PASS" if failures == 0 else "FAILED")
	get_tree().quit(1 if failures > 0 else 0)
