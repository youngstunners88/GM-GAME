extends Node
## Hammer's men on the lake trail and at the river: Borchardt men charge and 1886 men shoot from their rocks, riders gallop and are thrown
## when shot, a buffalo pays 2 BTC and breaks trees, fourteen men hold the ridge and fall to hip fire, raft crews aim uphill at Lil Blunt,
## and the bears haul the Shipment off the river unless he ropes it back. Args after `--`: any of trail rider herd ridge raft haul.
const DT := 1.0 / 60.0
var _failures: int = 0


func _check(what: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", what, "" if detail == "" else "  (" + detail + ")"])
	if not ok:
		_failures += 1


func _ready() -> void:
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for part in ["trail", "rider", "herd", "ridge", "raft", "haul"]:
		if only.is_empty() or part in only:
			print("-- ", part.to_upper())
			call("_test_" + part)
			await get_tree().process_frame
	print("EP2_HAMMER_MEN_RIVER: %s" % ("ALL PASS" if _failures == 0 else "%d FAILED" % _failures))
	get_tree().quit(1 if _failures > 0 else 0)


func _trail() -> LakeTrailChamber:
	GameManager.ep2_stampede_done = true
	var c: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate()
	add_child(c)
	c.set_physics_process(false)
	c.setup(0, [], 0)
	c.debug_invulnerable = true
	return c


func _river() -> RiverCoverChamber:
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.mark_day88_outflow_started()
	st.purchase_sniper("btc")
	var c: RiverCoverChamber = load("res://src/episode2/chamber/river_cover.tscn").instantiate()
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	return c


func _advance(c: Node3D, seconds: float) -> void:
	for i in roundi(seconds / DT):
		c.call("step", DT)
		_animate(c)


func _animate(c: Node3D) -> void:
	for p in c.find_children("*", "AnimationPlayer", true, false):
		var ap: AnimationPlayer = p
		if ap.is_playing():
			ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			ap.advance(DT)


func _test_trail() -> void:
	var c: LakeTrailChamber = _trail()
	var roles_ok: bool = true
	for b in c._bandits:
		if not bool(b["rider"]):
			roles_ok = roles_ok and (str(b["role"]) == "rush") == (str(b["gun_id"]) == Ep2ArmoryState.BORCH)
	_check("every Borchardt man on foot is a charger and every 1886 man holds his rock", roles_ok)
	var coats: Dictionary = {}
	var strangers: Array = []
	for b in c._bandits:
		var f: Ep2TownFolk = b["folk"]
		if b.get("gun_id", "") == Ep2ArmoryState.WIN:
			continue
		if f.model == null or f.model.scene_file_path != Ep2HammerLoadout.OUTLAW_MODEL:
			strangers.append(str((b["root"] as Node).name))
		coats[int(f.get_meta("coat", -1))] = true
	_check("every pistol man, on foot and mounted, is the founder's outlaw", strangers.is_empty(), ", ".join(strangers))
	_check("...in three different coats", coats.size() == 3 and not coats.has(-1), str(coats.keys()))
	var silent: Array = []
	var far_off: Array = []
	var moved_holdouts: Array = []
	var idlers: int = 0
	var order: Array = range(c._bandits.size()).filter(func(k: int) -> bool: return not bool(c._bandits[k]["rider"]))
	order.sort_custom(func(x: int, y: int) -> bool: return float(c._bandits[x]["s"]) < float(c._bandits[y]["s"]))
	for i in order:                                           # in trail order: a man ridden past gives up for good
		var b: Dictionary = c._bandits[i]
		for o in c._bandits:                                  # one man at a time: the others are down
			if not is_same(o, b) and str(o["state"]) != "dead" and not bool(o["rider"]):
				o["cool"] = 999.0
		b["cool"] = minf(float(b["cool"]), 0.5)
		var was: int = c.get_bandit_shots(i)
		var home: Vector3 = b["home"]
		c._place_at_distance(maxf(0.0, float(b["s"]) - 30.0))
		c._speed = 0.0
		var nearest: float = 999.0
		var idle_t: float = 0.0
		for k in 60 * 9:
			c.step(DT)
			var d: float = c._bandit_world_position(b).distance_to(c._player_pos)
			nearest = minf(nearest, d)
			if c.get_bandit_shots(i) - was >= 2 and (str(b["role"]) == "hold" or nearest < 10.0):
				break
			idle_t = idle_t + DT if str(b["state"]) == "outrun" and d < LakeTrailChamber.GIVE_UP_RANGE else 0.0
		idlers += 1 if idle_t > 0.5 else 0
		if c.get_bandit_shots(i) - was < 2:
			silent.append("%d %s %s" % [i, b["role"], b["state"]])
		if str(b["role"]) == "rush" and nearest > 10.0:
			far_off.append("%d %.1f m" % [i, nearest])
		if str(b["role"]) == "hold" and c._bandit_world_position(b).distance_to(home) > 2.0:
			moved_holdouts.append(i)
		b["cool"] = 999.0
	_check("standing in front of him, every man fires at least twice in 9 s", silent.is_empty(), ", ".join(silent))
	_check("every charger gets within 10 m", far_off.is_empty(), ", ".join(far_off))
	_check("no 1886 man leaves his rock", moved_holdouts.is_empty(), str(moved_holdouts))
	_check("nobody stands about with his gun down while Lil Blunt is within %d m" % int(LakeTrailChamber.GIVE_UP_RANGE), idlers == 0, str(idlers))
	c.free()


func _test_rider() -> void:
	var c: LakeTrailChamber = _trail()
	var b: Dictionary = {}
	for x in c._bandits:
		if bool(x["rider"]):
			b = x
			break
	c._place_at_distance(float(b["spec"]["start"]) + 1.0)
	c.set_move_input(Vector2(0, -1))
	var root: Node3D = b["root"]
	c.step(DT)
	var last: Vector3 = root.position
	var last_yaw: float = root.rotation.y
	var last_pace: float = float(b["pace"])
	var jump: float = 0.0
	var turn: float = 0.0
	var surge: float = 0.0
	var gallop: int = 0
	var changes: int = 0
	var clip: String = ""
	var fired: int = 0
	for k in 60 * 9:
		c.step(DT)
		_animate(c)
		var bend: float = absf(wrapf(root.rotation.y - last_yaw, -PI, PI)) * absf(float(b["lane"]))      # the outside of a bend is longer
		jump = maxf(jump, root.position.distance_to(last) - float(b["pace"]) * DT - bend)
		turn = maxf(turn, absf(wrapf(root.rotation.y - last_yaw, -PI, PI)))
		surge = maxf(surge, absf(float(b["pace"]) - last_pace) / DT)
		last = root.position
		last_yaw = root.rotation.y
		last_pace = float(b["pace"])
		var now: String = str((b["horse_anim"] as AnimationPlayer).current_animation)
		gallop += 1 if now.ends_with("horse_run") else 0
		changes += 1 if now != clip else 0
		clip = now
		if k % 60 == 0:
			print("    t %d  he %.1f m/s at %.0f, rider %.1f m/s at %.0f, %s %s" % [k / 60, c._speed, c._route_s, float(b["pace"]), float(b["chase_s"]), b["state"], now])
	fired = int(b["shots"])
	_check("a chasing horse gallops, and does not flick between gaits", gallop > 60 * 7 and changes <= 4, "%d frames, %d changes" % [gallop, changes])
	_check("he moves at his horse's pace every frame, never slid into place", jump < 0.03 and surge <= LakeTrailChamber.RIDER_ACCEL + 0.1,
		"%.3f m, %.1f m/s2" % [jump, surge])
	_check("he turns with the trail, never in one frame", turn <= LakeTrailChamber.HORSE_TURN_RATE * DT + 0.001, "%.4f rad" % turn)
	_check("he shoots from the saddle", fired >= 1, str(fired))
	var folk: Ep2TownFolk = b["folk"]
	var hips_was: Vector3 = root.transform * (folk.transform * (b["hips"] as Vector3))
	var pace: float = float(b["pace"])
	c.set_move_input(Vector2.ZERO)
	c._drop_bandit(c._bandits.find(b), true)
	var worst: float = 0.0
	var high: float = hips_was.y
	var travelled: float = 0.0
	var from: Vector3 = hips_was
	var horse_from: Vector3 = root.position
	var down_at: float = -1.0
	for k in 60 * 8:
		c.step(DT)
		_animate(c)
		if not bool(b["fall"]["done"]):
			var hips: Vector3 = b["fall"]["hips"]
			worst = maxf(worst, hips.distance_to(hips_was))
			hips_was = hips
			high = maxf(high, hips.y)
			travelled = Vector2(hips.x - from.x, hips.z - from.z).length()
		elif down_at < 0.0:
			down_at = float(k) * DT
	_check("shot, he is thrown from the saddle in one unbroken motion", worst < pace * DT + 0.16, "worst step %.2f m" % worst)
	_check("...carried on by the horse's speed, to the ground, and lies there", travelled > 2.0 and down_at > 0.8 and down_at < 5.0
		and folk.dead and absf(folk.position.y) < 0.35, "%.1f m in %.1f s, y %.2f" % [travelled, down_at, folk.position.y])
	_check("his horse runs on without him, then stops and stands", root.position.distance_to(horse_from) > 6.0 and is_zero_approx(float(b["pace"]))
		and not str((b["horse_anim"] as AnimationPlayer).current_animation).ends_with("horse_run"), "%.1f m" % root.position.distance_to(horse_from))
	c.free()


func _test_herd() -> void:
	var c: LakeTrailChamber = _trail()
	GameManager.ep2_stampede_done = false
	c._place_at_distance(LakeTrailChamber.STAMPEDE_S + 45.0)
	c._begin_stampede()
	var st: Ep2Stampede = c._stampede
	_check("the herd knows the trees in its way", st.trees.size() > 50, str(st.trees.size()))
	for path in Ep2Stampede.BELLOWS + Ep2Stampede.GRUNTS + Ep2Stampede.TREE_HITS:
		_check("the sound is in the build: " + str(path).get_file(), ResourceLoader.exists(path))
	var broken: int = 0
	var bent: int = 0
	for k in 60 * 40:
		if c._stampede == null:
			break
		c.step(DT)
		broken = maxi(broken, st.trees_broken) if is_instance_valid(st) else broken
		bent = maxi(bent, st.trees_damaged) if is_instance_valid(st) else bent
	_check("trees in the herd's path break", broken >= 2, "%d broken, %d bent" % [broken, bent])
	var felled: bool = c._fir_wrecks.any(func(w: Dictionary) -> bool: return bool(w["broke"]) and float(w["angle"]) > 1.3 and w["stump"] != null)
	_check("a broken tree goes down and leaves its stump", felled)
	c._restore_firs()
	var whole: bool = c._fir_wrecks.is_empty()
	for i in (0 if DisplayServer.get_name() == "headless" else c._fir_places.size()):   # the headless renderer keeps no instance transforms
		whole = whole and (c._firs[0] as MultiMeshInstance3D).multimesh.get_instance_transform(i).is_equal_approx(c._fir_places[i])
	_check("a fresh attempt has every tree standing again", whole)
	c._stampede = null
	c._begin_stampede()
	var beast: Dictionary = c._stampede.herd[0]
	beast["pos"] = c._player_pos + Vector3(20.0, 0.0, 0.0)
	c._stampede._place(beast)
	var before: float = GameManager.purse_btc_balance()
	var down: int = c._stampede.killed
	for k in 40:
		var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
		var chest: Vector3 = c.to_global(beast["pos"] as Vector3) + Vector3(0, 1.1, 0)
		c._hit_along(eye, (chest - eye).normalized())
		if c._stampede.killed > down:
			break
	_check("one buffalo down pays 2 BTC", c._stampede.killed == down + 1 and is_equal_approx(GameManager.purse_btc_balance() - before, 2.0),
		"+%.2f BTC, %d down" % [GameManager.purse_btc_balance() - before, c._stampede.killed - down])
	c.free()


func _run(c: RiverCoverChamber, seconds: float) -> void:
	for k in roundi(seconds / DT):
		c._quiet_t = 0.0
		c._health = 3
		c.step(DT)


func _fists_in_front(c: RiverCoverChamber) -> bool:
	var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
	for f in c._rope_hands.fists():
		var to: Vector3 = (f as Vector3) - eye
		if to.length() > 1.0 or rad_to_deg(to.angle_to(c._look_dir())) > 48.0:
			return false
	return true


func _quiet_trigger(c: RiverCoverChamber) -> bool:
	var rounds: int = c.armory.sidearm_ammo if "sidearm_ammo" in c.armory else 0
	c._rope_hands.phase = Ep2RopeHands.Phase.CAST          # mid-cast: the trigger has nothing to do
	c._rope_hands._let_fly = true
	var fired: bool = c.shoot()
	c._rope_hands.take_up()
	return not fired and (rounds == (c.armory.sidearm_ammo if "sidearm_ammo" in c.armory else 0))


func _look_at(c: RiverCoverChamber, at: Vector3) -> void:
	var to: Vector3 = (at - c._player_pos - Vector3(0, c.eye_height, 0)).normalized()
	c._look_yaw = atan2(to.x, to.z)
	c._look_pitch = asin(to.y)


func _test_ridge() -> void:
	var c: RiverCoverChamber = _river()
	_advance(c, 0.2)
	var ws: Array = c.get_watchers()
	var sharps: int = ws.filter(func(w: Dictionary) -> bool: return str(w["gun"]) == Ep2ArmoryState.BUFF).size()
	_check("fourteen men hold the ridge, Sharps and Winchesters both", ws.size() == 14 and sharps >= 5 and ws.size() - sharps >= 7, "%d men, %d Sharps" % [ws.size(), sharps])
	var gap: float = INF
	for a in ws:
		for b in ws:
			if not is_same(a, b):
				gap = minf(gap, (a["folk"] as Node3D).position.distance_to((b["folk"] as Node3D).position))
	_check("no two stand in the same place", gap > 5.0, "%.1f m" % gap)
	var w: Dictionary = ws[0]
	var folk: Node3D = w["folk"]
	c.set_aim(false)
	for metres in [25.0, 60.0, 110.0]:
		c._player_pos = folk.global_position - Vector3(0, 0, metres)
		var hits: int = 0
		var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
		_look_at(c, folk.global_position + Vector3(0, 1.1, 0))
		for k in 60:
			hits += 1 if is_same(c._watcher_on_ray(eye, c.shot_dir()), w) else 0
		_check("from the hip, a round on him at %d m hits him" % int(metres), hits == 60, "%d of 60" % hits)
	_look_at(c, folk.global_position + Vector3(14.0, 1.1, 0))
	var stray: int = 0
	for k in 60:
		stray += 0 if c._watcher_on_ray(c._player_pos + Vector3(0, c.eye_height, 0), c.shot_dir()).is_empty() else 1
	_check("pointed well wide of everyone, it hits nobody", stray == 0, str(stray))
	c.free()


func _launch(c: RiverCoverChamber) -> void:
	c._player_pos = RiverCoverChamber.OVERLOOKS[0]
	c._ground_y = c._player_pos.y
	_look_at(c, c.river_point(c.river_s_of(RiverCoverChamber.LAUNCH_POINT)))
	for k in 400:
		c.step(DT)
		if c.is_launched():
			return


func _test_raft() -> void:
	var c: RiverCoverChamber = _river()
	_launch(c)
	_check("the run is live", c.is_launched())
	c._player_pos = RiverCoverChamber.OVERLOOKS[1]
	c._ground_y = c._player_pos.y
	c._crate_s = c._gate_start_s(1)
	c._begin_gate(1)
	for w in c.get_watchers():
		c.damage_watcher(w)
	var worst: Dictionary = {}
	var least_pitch: float = 90.0
	var fired: Dictionary = {}
	for k in 60 * 45:
		c._health = 3
		c._crate_board = 0.0
		c.step(DT)
		_animate(c)
		for m in c.get_raiders():
			if str(m["state"]) == "tell" and float(m["tell"]) > 0.55:
				var barrel := Vector3.ZERO
				var from: Vector3 = c._raider_muzzle(m)
				if str(m["gun"]) in ["pistol", "sniper"] and m["held"] != null:
					var gun: Node3D = m["held"]
					var hold: BoneAttachment3D = gun.get_parent()
					var skel: Skeleton3D = hold.get_parent()
					var held: Transform3D = skel.global_transform * skel.get_bone_global_pose(skel.find_bone(hold.bone_name)) * gun.transform
					barrel = held.basis.z.normalized()
					from = held.origin
				else:
					for wrap in (m["folk"] as Ep2TownFolk).model.find_children(Ep2HammerLoadout.HELD_WIN, "Node3D", true, false):
						if String(wrap.get_parent().name).to_lower() == "draw":
							barrel = (wrap as Node3D).global_basis.z.normalized()
				var to: Vector3 = (c._player_pos + Vector3(0, c.eye_height - 0.35, 0) - from).normalized()
				worst[m["gun"]] = maxf(float(worst.get(m["gun"], 0.0)), rad_to_deg(barrel.angle_to(to)))
				least_pitch = minf(least_pitch, rad_to_deg(asin(clampf(barrel.y, -1.0, 1.0))))
			if int(m.get("shots", 0)) > 0:
				fired[m["gun"]] = true
		if fired.size() == 2 and k > 60 * 20:
			break
	_check("both the rifle men and the Borchardt men on the rafts fire", fired.has("rifle") and fired.has("pistol"), str(fired.keys()))
	_check("their barrels point at Lil Blunt, not past him", worst.size() == 3 and float(worst.get("sniper", 99.0)) < 10.0 and float(worst.get("rifle", 99.0)) < 10.0 and float(worst.get("pistol", 99.0)) < 12.0, str(worst))
	_check("...which from the water is upward", least_pitch > 4.0 and least_pitch < 80.0, "%.0f degrees" % least_pitch)
	c.free()


func _boarders(c: RiverCoverChamber, count: int) -> void:
	c._spawn_queue.clear()
	for b in c._bears:
		(b["actor"] as Node).queue_free()
	c._bears.clear()
	for i in count:
		c._spawn_river_bear(i)
		var b: Dictionary = c._bears.back()
		b["state"] = "board"
		(b["actor"] as Node3D).position = c._crate.position


func _test_haul() -> void:
	var c: RiverCoverChamber = _river()
	_launch(c)
	c.debug_no_ranged = true
	for m in c.get_raiders():
		c.damage_raider(m)
	_boarders(c, 2)
	var mid: Vector3 = c.river_point(c.crate_s())
	_advance(c, 3.0)
	var off: float = (c.get_crate().position - c.river_point(c.crate_s())).dot(-c.river_right(c.crate_s()))
	_check("bears with hold of it drag the Shipment toward the far bank", off > 2.0 and c.crate_s() < c.river_s_of(Vector2(mid.x, mid.z)) + 1.0, "%.1f m" % off)
	for k in 60 * 20:
		c.step(DT)
		if c.haul_m() > RiverCoverChamber.RIVER_HALF + 2.0:
			break
	_check("...and out of the river onto the bank", c.crate_ashore() and c.get_crate().position.y > 0.2, "%.1f m, y %.2f" % [c.haul_m(), c.get_crate().position.y])
	c._player_pos = c.ridge_nearest(RiverCoverChamber.OVERLOOKS[0] + Vector3(0, 0, 14.0))[0]
	_check("away from a barrack there is no rope to throw", not c.can_throw_rope() and not c.start_rig())
	for b in c._bears:
		c.damage_bear(b, 99)
	c._director_n = 0
	var lies: float = c.haul_m()
	for k in 60 * 2:
		c._quiet_t = 0.0
		c.step(DT)
	_check("left on the bank it stays there: the river cannot take it back", is_equal_approx(c.haul_m(), lies), "%.2f -> %.2f" % [lies, c.haul_m()])
	c._player_pos = RiverCoverChamber.OVERLOOKS[0]
	c._ground_y = c._player_pos.y
	_check("every barrack has a coil of rope", c._rope_coils.size() == 3)
	var squared: bool = true
	for b in c._barracks:
		for wing in c.find_children("Wing*", "MeshInstance3D", true, false):
			var at: Vector3 = (wing as Node3D).global_position
			if at.distance_to(b[0]) < 6.0:
				var long_side: Vector3 = (wing as Node3D).global_basis.z.normalized()
				squared = squared and absf(long_side.dot(b[2])) > 0.99
	_check("a barrack's side walls stand where they stop a round", squared)
	_check("in the barrack he takes the rope in his hands", c.can_throw_rope() and c.start_rig() and c.rope_out())
	_run(c, 0.8)
	_check("...his gun is put away and both gloves are up in front of him", c._viewmodel_lowered() and not c._vm.rifle.visible and c._rope_hands.is_up() and _fists_in_front(c), str(c._rope_hands.fists()))
	_check("...and his trigger does not fire a gun", _quiet_trigger(c))
	_look_at(c, c.get_crate().position + Vector3(0, 60.0, 0))
	_run(c, 0.4)
	c.shoot()
	_run(c, 1.0)
	_check("thrown away from the Shipment the hook does not take hold of it", not c.rope_fast() and c.rope_out())
	_run(c, 4.0)
	_look_at(c, c.get_crate().position)
	_run(c, 0.2)
	_check("...he reels it in and has it in hand again", c._rope.state == c.ROPE.State.IN_HAND and c.shoot())
	_run(c, 3.0)
	_check("thrown at the Shipment, the hook takes hold of it", c.rope_fast())
	var hands: Array = c._rope_hands.fists().duplicate()
	var before: float = c.haul_m()
	var travel: Array = [0.0, 0.0]
	var worst_jump: float = 0.0
	c.start_rig()
	for k in 32:
		c._quiet_t = 0.0
		var h0: float = c.haul_m()
		c.step(DT)
		worst_jump = maxf(worst_jump, h0 - c.haul_m())
		for i in 2:
			travel[i] = maxf(float(travel[i]), (hands[i] as Vector3).distance_to(c._rope_hands.fists()[i]))
	_check("one heave moves both his hands on the line", float(travel[0]) > 0.15 and float(travel[1]) > 0.15, str(travel))
	_check("...and the Shipment comes with them, not in one jump", before - c.haul_m() > 0.5 and worst_jump < 0.2, "%.2f m, worst frame %.2f" % [before - c.haul_m(), worst_jump])
	var heaves: int = 0
	for k in 60 * 12:
		c._quiet_t = 0.0
		if c.rope_fast() and c.start_rig():
			heaves += 1
		c.step(DT)
		if c.rope_saves > 0:
			break
	_check("he heaves it back into the river", c.rope_saves == 1 and c.haul_m() < 0.5 and not c.rope_out() and heaves >= 3, "%d heaves, %.1f m" % [heaves, c.haul_m()])
	var s0: float = c.crate_s()
	for k in 60:
		c._quiet_t = 0.0
		c.step(DT)
	_check("...and it drifts on", c.crate_s() > s0, "%.2f m" % (c.crate_s() - s0))
	var losses: int = c.get_losses()
	_boarders(c, 3)
	for k in 60 * 15:
		c.step(DT)
		if c.get_losses() > losses:
			break
	_check("left alone, they get it into the trees and the gate starts again", c.get_losses() == losses + 1 and c.haul_m() < 0.5)
	c.free()
