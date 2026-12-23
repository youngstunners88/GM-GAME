extends "res://tests/ep2_town_law_test.gd"
## The GoldMine train: the DAY 288 plates, the working rods, its sounds, and the 10 BTC bill for shooting it with a gun or the Gatling,
## into a deficit when the purse is short. Run: godot --headless res://tests/ep2_gold_train_test.tscn

const VAULT_AT := Vector3(10.1, 2.4, 0.0)


func _ready() -> void:
	_model()
	_rods()
	_purse()
	_shot_with_the_rifle()
	_shot_with_the_gatling()
	print("EP2_GOLD_TRAIN: %s" % ("ALL PASS" if _fail == 0 else "%d FAILED" % _fail))
	get_tree().quit(1 if _fail else 0)


func _wears(node: Node, surface: String) -> bool:
	var all: Array = node.find_children("*", "MeshInstance3D", true, false)
	all.append(node)
	for m in all:
		if m is MeshInstance3D:
			for s in (m as MeshInstance3D).mesh.get_surface_count():
				var mat: Material = (m as MeshInstance3D).get_surface_override_material(s)
				if mat != null and mat.resource_name == surface and (mat as StandardMaterial3D).albedo_texture != null:
					return true
	return false


func _model() -> void:
	print("-- MODEL")
	var train: Ep2GoldTrain = Ep2GoldTrain.make()
	add_child(train)
	_check("the streamed model is drawn", train.streamed)
	_check("an engine and six cars", train.find_child("Locomotive", false, false) != null and train.cars.size() == 6)
	_check("DAY 288 on the engine", _wears(train.find_child("Locomotive", false, false), "Day288"))
	for car in train.cars:
		_check("DAY 288 on %s" % car.name, _wears(car, "Day288"))
	for i in range(1, train.cars.size()):
		var kinds: Array = Ep2GoldTrain.CONSIST
		var gap: float = train.cars[i].position.x - train.cars[i - 1].position.x
		_check("car %d is coupled to the one ahead" % i, is_equal_approx(gap, Ep2GoldTrain.HALF[kinds[i]] + Ep2GoldTrain.HALF[kinds[i - 1]]))
	train.free()


func _rods() -> void:
	print("-- RODS")
	var train: Ep2GoldTrain = Ep2GoldTrain.make()
	add_child(train)
	var driver: Node3D = train.find_child("Driver_0", true, false)
	var worst: float = 0.0
	for i in 40:
		train.roll(0.31)
		for side in [["L", 0.0], ["R", PI * 0.5]]:
			var pin: Vector3 = driver.position + Vector3(cos(driver.rotation.z + side[1]), sin(driver.rotation.z + side[1]), 0.0) * Ep2GoldTrain.CRANK
			var main: Node3D = train.find_child("MainRod_" + str(side[0]), true, false)
			var tip: Vector3 = main.transform * Vector3(Ep2GoldTrain.ROD_REACH, 0.0, 0.0)
			var coupled: Node3D = train.find_child("SideRod_" + str(side[0]), true, false)
			worst = maxf(worst, maxf(Vector2(tip.x - pin.x, tip.y - pin.y).length(), Vector2(coupled.position.x - pin.x, coupled.position.y - pin.y).length()))
	_check("both rods stay on the crank pins all the way round", worst < 0.005, "%.4f m" % worst)
	var a: float = driver.rotation.z
	train.roll(0.1)
	_check("the wheels turn with the track covered", absf(wrapf(driver.rotation.z - a, -PI, PI) - 0.1 / Ep2GoldTrain.DRIVER_R) < 0.001)
	train.free()


func _purse() -> void:
	print("-- DEFICIT")
	GameManager.token_purse = {"eth": 0, "btc": 4, "sol": 0}
	GameManager.purse_charge_btc(10)
	_check("4 BTC less 10 is a deficit of 6", GameManager.purse_btc_balance() == -6.0)
	_check("the banner says what he owes", "YOU OWE 6" in Ep2GoldTrain.fine_text(), Ep2GoldTrain.fine_text())
	_check("nothing can be bought on a deficit", not GameManager.purse_spend("btc", 1) and not GameManager.purse_spend_btc(0.5))
	GameManager._load_purse({"token_purse": GameManager.token_purse.duplicate()})
	_check("a save keeps the deficit", GameManager.purse_btc_balance() == -6.0)
	GameManager.purse_add_btc(8.5)
	_check("earnings pay the deficit first", GameManager.purse_btc_balance() == 2.5)


## The town with its train stopped where `x` puts it.
func _town_with_train(x: float) -> GoldTownChamber:
	var c: GoldTownChamber = _fresh()
	_park(c, x)
	return c


func _park(c: GoldTownChamber, x: float) -> Ep2GoldTrain:
	var life: Ep2TownLife = c._visuals.find_child("TownLife", true, false)
	life.set_process(false)
	life._train.visible = true
	life._train.position.x = x
	return life._train


func _shot_with_the_rifle() -> void:
	print("-- RIFLE")
	var c: GoldTownChamber = _town_with_train(0.0)
	var train: Ep2GoldTrain = _park(c, -10.0)
	GameManager.token_purse = {"eth": 0, "btc": 12, "sol": 0}
	c._player_pos = Vector3(20.0, 0.0, 1492.0)
	_run(c, 0.2)
	_check("fired", _fire_at(c, train.to_global(VAULT_AT)))
	_check("one round costs 10 BTC", train.hits == 1 and GameManager.purse_btc_balance() == 2.0, "%d hits, %s BTC" % [train.hits, GameManager.purse_btc_balance()])
	_check("the banner names the train", "SHOT THE TRAIN" in c._hud.toast_text, c._hud.toast_text)
	_run(c, 1.6)
	_fire_at(c, train.to_global(VAULT_AT))
	_check("the same burst is one bill", train.hits == 2 and train.bills == 1 and GameManager.purse_btc_balance() == 2.0)
	train._t += Ep2GoldTrain.FINE_GAP
	_run(c, 1.6)
	_fire_at(c, train.to_global(VAULT_AT))
	_check("shooting it again later puts him in deficit", train.bills == 2 and GameManager.purse_btc_balance() == -8.0, str(GameManager.purse_btc_balance()))
	train._t += Ep2GoldTrain.FINE_GAP
	_run(c, 1.6)
	_fire_at(c, train.to_global(Vector3(10.0, 14.0, 0.0)))
	_check("a round over the roof costs nothing", train.bills == 2)
	c._player_pos = Vector3(0.0, 0.0, 1470.0)
	_run(c, 1.6)
	_check("a building on the line stops the round", c._train_covered(Vector3(0.0, 1.5, 1470.0), Vector3(0.0, 0.0, 1.0), 76.0))
	train.visible = false
	c._player_pos = Vector3(20.0, 0.0, 1492.0)
	_run(c, 1.6)
	_fire_at(c, train.to_global(VAULT_AT))
	_check("no train, no bill", train.bills == 2)
	_retire(c)


func _shot_with_the_gatling() -> void:
	print("-- GATLING")
	var c: GoldTownChamber = _town_with_train(0.0)
	var gun: Ep2GatlingPost = c.get_gatling()
	_check("the Gatling stands in the yard", gun != null)
	if gun == null:
		_retire(c)
		return
	GameManager.token_purse = {"eth": 0, "btc": 3, "sol": 0}
	c._mounted = true
	c._player_pos = gun.stand_position()
	var best: Vector3 = Vector3.INF
	for x in range(-130, 60, 4):
		var at := Vector3(float(x), 2.6, Ep2GoldTown.TRACK_Z)
		var to: Vector3 = at - gun.muzzle_position()
		if absf(wrapf(atan2(to.x, to.z) - gun.heading, -PI, PI)) < Ep2GatlingPost.ARC_YAW - 0.06 and not c._train_covered(gun.muzzle_position(), to.normalized(), to.length() - 2.0):
			best = at
			break
	_check("part of the line is inside the Gatling's arc", best != Vector3.INF)
	if best != Vector3.INF:
		var train: Ep2GoldTrain = _park(c, best.x - VAULT_AT.x)
		for i in 30:
			var to: Vector3 = best - gun.eye_position()
			gun.aim_delta(Vector2(-wrapf(atan2(to.x, to.z) - gun.aim_yaw, -PI, PI), gun.aim_pitch - atan2(to.y, Vector2(to.x, to.z).length())) / Ep2GatlingPost.AIM_SENS * 0.8)
			c.step(1.0 / 60.0)
		gun.fire_burst(2.0)
		_run(c, 2.6)
		_check("a Gatling burst into the train is one 10 BTC bill", train.hits > 3 and train.bills == 1 and GameManager.purse_btc_balance() == -7.0,
			"%d hits, %d bills, %s BTC, %d rounds" % [train.hits, train.bills, GameManager.purse_btc_balance(), gun.shots_fired])
		train._t += Ep2GoldTrain.FINE_GAP
		c._mounted = false
		var bills: int = train.bills
		gun.fire_burst(1.0)
		_run(c, 1.4)
		_check("Lil Blunt is not billed for Utah's rounds", train.bills == bills)
	_retire(c)
