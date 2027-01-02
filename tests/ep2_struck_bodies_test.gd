extends Node
## Whatever is struck answers where and how it was struck. Args after `--`: any of rider horse body bear bearfall horsewound tree window goods.
const DT := 1.0 / 60.0
var _failures: int = 0
var _ran: int = 0


func _check(what: String, ok: bool, detail: String = "") -> void:
	_ran += 1
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", what, "" if detail == "" else "  (" + detail + ")"])
	if not ok:
		_failures += 1


func _ready() -> void:
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for part in ["rider", "horse", "body", "bear", "bearfall", "horsewound", "tree", "window", "goods"]:
		if (only.is_empty() or part in only) and has_method("_test_" + part):
			print("-- ", part.to_upper())
			await call("_test_" + part)
			await get_tree().process_frame
	print("EP2_STRUCK_BODIES: %s (%d checks)" % ["ALL PASS" if _failures == 0 else "%d FAILED" % _failures, _ran])
	get_tree().quit(1 if _failures > 0 else 0)


func _trail() -> LakeTrailChamber:
	GameManager.ep2_stampede_done = true
	var c: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate()
	add_child(c)
	c.set_physics_process(false)
	c.setup(0, [], 0)
	c.debug_invulnerable = true
	return c


func _animate(c: Node3D) -> void:
	for p in c.find_children("*", "AnimationPlayer", true, false):
		var ap: AnimationPlayer = p
		if ap.is_playing():
			ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			ap.advance(DT)


func _rider_of(c: LakeTrailChamber) -> Dictionary:
	for x in c._bandits:
		if bool(x["rider"]):
			return x
	return {}


func _test_rider() -> void:
	var c: LakeTrailChamber = _trail()
	var b: Dictionary = _rider_of(c)
	c._place_at_distance(float(b["spec"]["start"]) + 1.0)
	c.set_move_input(Vector2(0, -1))
	var seat: Variant = b["saddle"]
	_check("the outlaw has a seat on his horse", is_instance_valid(seat))
	if not is_instance_valid(seat):
		c.free()
		return
	var in_clip: float = 0.0
	var inside: float = 0.0
	var off: float = 0.0
	var boots: float = 0.0
	for k in 60 * 6:
		c.step(DT)
		_animate(c)
		if k < 120:
			continue
		in_clip = maxf(in_clip, seat.legs_inside())
		seat.lay()
		inside = maxf(inside, seat.legs_inside())
		off = maxf(off, absf(seat.rig.at("Hips").y - (seat.on_back() * seat.SEAT).y))
		for side in [-1.0, 1.0]:
			boots = maxf(boots, seat.rig.at("LeftFoot" if side < 0.0 else "RightFoot").distance_to(seat.on_back() * seat.boot(side)))
	_check("his legs go down the outside of the horse, never through it", inside < 0.02, "%.3f m inside; the bare clip %.3f m" % [inside, in_clip])
	_check("his seat stays on the saddle at a gallop", off < 0.09, "%.3f m" % off)
	_check("his boots stay in the stirrups", boots < 0.05, "%.3f m" % boots)
	c.free()


func _test_horse() -> void:
	var c: LakeTrailChamber = _trail()
	var b: Dictionary = _rider_of(c)
	c._place_at_distance(float(b["spec"]["start"]) + 1.0)
	c.set_move_input(Vector2(0, -1))
	for k in 60 * 4:
		c.step(DT)
		_animate(c)
	var horse: Node3D = b["horse"]
	var lane: float = float(b["lane"])
	var flank: Vector3 = horse.to_global(Vector3(0.3, 0.95, 0.35))
	var dir: Vector3 = -horse.global_basis.x.normalized()
	c._hit_creature({"kind": "bandit_horse", "t": 4.0, "node": horse}, flank - dir * 4.0, dir)
	var pain: Node = c.PAIN.of(horse)
	_check("a round in an outlaw's horse hurts it", pain != null and pain.pain > 0.5)
	if pain == null:
		c.free()
		return
	_check("the sore leg is the near foreleg, where it was hit", pain.sore in ["FL", "FR"], pain.sore)
	var far: float = 0.0
	var fastest: float = 0.0
	var aimed: bool = false
	for k in 60 * 2:
		c.step(DT)
		_animate(c)
		far = maxf(far, absf(float(b["lane"]) - lane))
		fastest = maxf(fastest, float(b["pace"]))
		aimed = aimed or str(b["state"]) == "telegraph"
	_check("it bolts off the trail with him and he cannot aim", far > 2.0 and not aimed, "%.1f m aside at %.1f m/s" % [far, fastest])
	for k in 60 * 4:
		c.step(DT)
		_animate(c)
	_check("after that it is lame and falls behind", float(b["pace"]) <= c.LAME_MPS + 0.1, "%.1f m/s" % float(b["pace"]))
	# the head goes up as the sore leg takes weight
	var sk: Skeleton3D = pain.get_parent()
	var up: Array = [0.0, 0]
	var down: Array = [0.0, 0]
	for k in 240:
		c.HORSE_GAIT.drive(pain.anim, 3.4)
		pain.anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		pain.anim.advance(DT)
		var plain: float = (sk.get_bone_global_pose(sk.find_bone("head")).origin).y
		pain._process_modification()
		var nod: float = sk.get_bone_global_pose(sk.find_bone("head")).origin.y - plain
		var side: Array = up if pain._load > 0.5 else down
		side[0] = float(side[0]) + nod
		side[1] = int(side[1]) + 1
	var lift: float = float(up[0]) / maxi(1, int(up[1])) - float(down[0]) / maxi(1, int(down[1]))
	_check("its head goes up each time the sore leg lands", int(up[1]) > 20 and int(down[1]) > 20 and lift > 0.03, "%.3f m, %d and %d frames" % [lift, up[1], down[1]])
	c.free()
	await get_tree().process_frame
	# a horse at the hitching rail
	GameManager.set_town_standing("warm")
	var t: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(t)
	t.set_physics_process(false)
	t.setup(0, [], 0)
	t.step(DT)
	var law: Ep2TownLaw = t.get_town_law()
	var rail: Node3D = t._visuals.find_child("Horse0", true, false)
	var life: Node = rail.get_parent()
	life.set_process(false)
	var home: Vector3 = rail.position
	var eye: Vector3 = rail.global_position + Vector3(1.0, 1.5, 6.0)
	var aim: Vector3 = (rail.global_position + Vector3(0, 1.05, 0) - eye).normalized()
	law._resolve_hit({"kind": "horse", "node": rail, "t": 6.0, "point": rail.global_position + Vector3(0, 1.05, 0)}, aim)
	var hp: Node = _pain_of(rail)
	_check("a shot horse at the rail runs", hp != null and hp.is_fleeing())
	if hp != null:
		hp.set_process(false)
		var walls: Array = t._town_col["walls"]
		var through: int = 0
		var quickest: float = 0.0
		var jump: float = 0.0
		for k in 60 * 20:
			var was: Vector3 = rail.position
			var going: float = hp.speed
			hp.step(DT)
			life._step_runaways()
			jump = maxf(jump, was.distance_to(rail.position) - maxf(going, hp.speed) * DT)
			quickest = maxf(quickest, hp.speed)
			var at := Vector2(rail.position.x, rail.position.z)
			if Ep2GoldTown.collide(at, 0.5, walls, []).distance_to(at) > 0.01:
				through += 1
			if not hp.is_fleeing():
				break
		_check("...well away from the gun, at a gallop, and then stands lame", rail.position.distance_to(home) > 12.0 and quickest > 4.8 and not hp.is_fleeing() and hp.pain > 0.5,
			"%.1f m, %.1f m/s" % [rail.position.distance_to(home), quickest])
		_check("...never through a wall, never slid", through == 0 and jump < 0.01, "%d frames, %.3f m" % [through, jump])
		var row: Array = life.rows_of(rail)[0]
		_check("...and is solid where it stands now", (row[0] as Vector2).distance_to(Vector2(rail.position.x, rail.position.z)) < 0.05)
	t.free()


func _pain_of(horse: Node3D) -> Node:
	return (load("res://src/episode2/actors/ep2_horse_pain.gd") as GDScript).of(horse)


func _man(at: Vector3) -> Ep2TownFolk:
	var f := Ep2TownFolk.new()
	add_child(f)
	f.setup(Ep2HammerLoadout.OUTLAW_MODEL, 1.82)
	f.place(at)
	f.play_clip("Idle")
	f.anim_player().advance(0.1)
	f.step(DT)
	return f


func _bone(sk: Skeleton3D, n: String) -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin


func _test_body() -> void:
	var fx := Node3D.new()
	add_child(fx)
	var worst: float = 0.0
	var wrong: Array = []
	var bends: Array = []
	# [bone aimed at, the way the round flies, the part that must carry the wound]
	for row in [["Head", Vector3(0, 0, -1), ["head", "neck", "lip"]], ["LeftForeArm", Vector3(0, 0, -1), ["leftarm", "leftforearm", "lefthand"]],
			["RightLeg", Vector3(0, 0, -1), ["rightleg", "rightupleg"]], ["Spine01", Vector3(-1, 0, 0), ["spine", "arm", "shoulder", "hips"]], ["Spine01", Vector3(0, 0, 1), ["spine", "hips", "shoulder"]]]:
		var f: Ep2TownFolk = _man(Vector3(40.0, 0.0, 0.0))
		f.facing = 0.0
		f.rotation.y = 0.0
		var sk: Skeleton3D = f.model.find_children("*", "Skeleton3D", true, false)[0]
		var aim: Vector3 = _bone(sk, row[0])
		var dir: Vector3 = row[1]
		var hit: Dictionary = Ep2BloodFx.wound(fx, f, aim, dir, 1.0, "round")
		if hit.is_empty():
			wrong.append("%s: nothing" % row[0])
			f.free()
			continue
		var off: Vector3 = hit["point"] - aim
		worst = maxf(worst, (off - dir * off.dot(dir)).length())
		var carrier: String = sk.get_bone_name(int(hit["bone"])).to_lower()
		if off.dot(dir) > 0.02 or not (row[2] as Array).any(func(k: String) -> bool: return k in carrier):
			wrong.append("%s: on %s, %.2f m deep" % [row[0], carrier, off.dot(dir)])
		var layer: Node = sk.get_node("ImpactPose")
		layer.set_process(false)
		var chest: Vector3 = _bone(sk, "neck")
		var most: float = -INF
		for k in 30:
			layer.step(DT)
			var keep: Array = []
			for i in sk.get_bone_count():
				keep.append(sk.get_bone_pose_rotation(i))
			layer._process_modification()
			most = maxf(most, (_bone(sk, "neck") - chest).dot(dir))
			for i in sk.get_bone_count():
				sk.set_bone_pose_rotation(i, keep[i])
		if str(row[0]) == "Spine01":
			bends.append(most)
		for k in 180:
			layer.step(DT)
		if layer.is_moving():
			wrong.append("%s: still swinging after 3 s" % row[0])
		f.free()
	_check("the wound is on the line, on the near side of the skin, on the part that was hit", wrong.is_empty() and worst < 0.06, "%.3f m; %s" % [worst, wrong])
	_check("the body gives way the way the round goes, from the side and from behind", bends.size() == 2 and bends.all(func(m: float) -> bool: return m > 0.03), str(bends))
	# the pick against a round
	var by: Dictionary = {}
	for kind in ["round", "axe"]:
		var f: Ep2TownFolk = _man(Vector3(44.0, 0.0, 0.0))
		var hit: Dictionary = Ep2BloodFx.wound(fx, f, f.position + Vector3(0, 1.35, 0), Vector3(0, 0, -1), 1.0, kind)
		var layer: Node = (hit["skel"] as Node).get_node("ImpactPose")
		layer.set_process(false)
		var most: float = 0.0
		for k in 30:
			layer.step(DT)
			for bone in layer._springs:
				most = maxf(most, layer.bend_of(bone).length())
		by[kind] = most
		f.free()
	_check("a pick blow moves him more than a round", float(by["axe"]) > float(by["round"]) * 1.3, str(by))
	# which way a dead man goes down
	var falls: Array = []
	for dir in [Vector3(0, 0, -1), Vector3(0, 0, 1), Vector3(1, 0, 0)]:
		var f: Ep2TownFolk = _man(Vector3(48.0, 0.0, 0.0))
		f.fall_dead()
		f.struck(dir)
		for k in 120:
			f.step(DT)
		var head: Vector3 = f.global_transform * f.model.transform * Vector3(0, 1.0, 0) - f.global_position
		falls.append(Vector2(head.x, head.z).normalized().dot(Vector2(dir.x, dir.z)))
		f.free()
	_check("shot dead he goes down along the blow: from the front, from behind, from the side", falls.all(func(d: float) -> bool: return d > 0.8), str(falls))
	fx.free()


func _test_bear() -> void:
	var fx := Node3D.new()
	add_child(fx)
	var a: Ep2Actor = Ep2BearKit.make_bear(fx, Vector3(60, 0, 0), 2.2)
	var br := Ep2BearBrain.new(a, {"hp": 3, "routine": "watch", "role": "brawler"}, 7)
	for k in 10:
		br.step(DT, Vector3(60, 0, 6))
	var sk: Skeleton3D = a.skeleton
	var dir := Vector3(0.6, 0, -0.8).normalized()
	var paw: Vector3 = _bone(sk, "RightForeArm")
	var t0: int = Time.get_ticks_usec()
	var hit: Dictionary = Ep2BloodFx.wound(fx, a, paw, dir, 1.2, "round")
	var first_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	t0 = Time.get_ticks_usec()
	Ep2BloodFx.wound(fx, a, paw, dir, 1.2, "round")
	var next_ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	_check("a bear hit in the arm bleeds from the arm", not hit.is_empty() and "right" in sk.get_bone_name(int(hit["bone"])).to_lower(), sk.get_bone_name(int(hit.get("bone", 0))))
	_check("finding the place costs little", next_ms < 12.0, "first %.1f ms, then %.1f ms" % [first_ms, next_ms])
	var was: Vector3 = a.position
	br.struck(dir, "axe")
	br.take_pick_hit(Vector3(60, 0, 6), "player")
	for k in 20:
		br.step(DT, Vector3(60, 0, 6))
	var moved: Vector3 = a.position - was
	_check("wounded and not dead, the pick drives him back along the swing", not br.is_dead() and moved.dot(dir) > 0.25 and moved.normalized().dot(dir) > 0.9, "%.2f m" % moved.dot(dir))
	fx.free()


func _test_tree() -> void:
	var w: Node3D = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(w)
	w.set_physics_process(false)
	w.setup(0, [], 0)
	var chips: int = 0
	var off: float = 0.0
	var tried: int = 0
	var slowest: float = 0.0
	var eye := Vector3(0.0, 1.7, 60.0)                       # in the wood, clear of the adit
	for k in 48:
		var dir: Vector3 = Vector3(sin(TAU * k / 48.0), 0.02, cos(TAU * k / 48.0)).normalized()
		var before: Array = w.attempt_fx_root().get_children().filter(func(n: Node) -> bool: return n.has_meta("chip"))
		if not w._ray_tree_blocked(eye, dir, 60.0, 0.0, 0.0):
			continue
		tried += 1
		var t0: int = Time.get_ticks_usec()
		w._mark_floor(eye, dir, 170.0)
		slowest = maxf(slowest, float(Time.get_ticks_usec() - t0) / 1000.0)
		for n in w.attempt_fx_root().get_children():
			if n.has_meta("chip") and not n in before:
				chips += 1
				var to: Vector3 = (n as Node3D).global_position - eye
				off = maxf(off, (to - dir * to.dot(dir)).length())
	_check("trees on the line are chipped", tried > 6 and chips > tried / 2, "%d chips for %d trees" % [chips, tried])
	_check("...exactly where the round went in, in little time", off < 0.05 and slowest < 25.0, "%.3f m, slowest %.1f ms" % [off, slowest])
	w.free()


func _test_window() -> void:
	var half := Vector2(0.5, 0.7)
	var middle: Array = Ep2TownGlass.shatter(half, [[0.0, 0.0, "round", 5]])
	var corner: Array = Ep2TownGlass.shatter(half, [[0.38, 0.55, "round", 5]])
	var axe: Array = Ep2TownGlass.shatter(half, [[0.0, 0.0, "axe", 5]])
	var twice: Array = Ep2TownGlass.shatter(half, [[0.0, 0.0, "round", 5], [-0.3, -0.5, "round", 9]])
	var area := func(pieces: Array) -> float:
		var s: float = 0.0
		for p in pieces:
			s += Ep2TownGlass._area(p)
		return s / (4.0 * half.x * half.y)
	var mid := func(pieces: Array) -> Vector2:
		var s := Vector2.ZERO
		for p in pieces:
			for q in p:
				s += q / 4.0
		return s / maxf(1.0, pieces.size())
	_check("glass is left in the frame after one round", area.call(middle) > 0.35 and area.call(middle) < 0.99, "%.2f" % area.call(middle))
	_check("nothing is left where it was struck", not middle.any(func(p: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(Vector2.ZERO, p))
		and not corner.any(func(p: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(Vector2(0.38, 0.55), p)))
	_check("struck in the corner it breaks differently from struck in the middle", (mid.call(middle) as Vector2).distance_to(mid.call(corner)) > 0.08)
	_check("the pick takes out more than a round", area.call(axe) < area.call(middle) - 0.1, "%.2f against %.2f" % [area.call(axe), area.call(middle)])
	_check("a second round takes out more", area.call(twice) < area.call(middle), "%.2f against %.2f" % [area.call(twice), area.call(middle)])
	_check("the same blow breaks it the same way again (a reload)", str(Ep2TownGlass.shatter(half, [[0.0, 0.0, "round", 5]])) == str(middle))


func _test_bearfall() -> void:
	var fx := Node3D.new()
	add_child(fx)
	var ways: Array = []
	var high: Array = []
	var sunk: float = 0.0
	for dir in [Vector3(0, 0, -1), Vector3(0, 0, 1)]:
		var a: Ep2Actor = Ep2BearKit.make_bear(fx, Vector3(70, 0, 0), 2.2)
		var br := Ep2BearBrain.new(a, {"hp": 1, "routine": "watch"}, 3)
		a.facing = 0.0
		a.rotation.y = 0.0
		var t0: int = Time.get_ticks_usec()
		br.struck(dir, "heavy")
		br.take_hit(a.position - dir * 8.0, "player")
		print("    the fall made in %.1f ms" % (float(Time.get_ticks_usec() - t0) / 1000.0))
		var skin: Array = Ep2BearKit.FRONT_FALL._skin_of(a)
		for k in 60 * 5:
			br.step(DT, Vector3(70, 0, 30))
			a.anim.advance(DT)
			if k > 6 and Ep2BearKit.fell_forward(a):
				var low: float = Ep2BearKit.FRONT_FALL._lowest(a.skeleton, skin, Vector3.UP) * a.skeleton.global_basis.get_scale().y
				sunk = maxf(sunk, absf(low))
		var head: Vector3 = _bone(a.skeleton, "Head") - a.position
		ways.append(Vector3(head.x, 0, head.z).normalized().dot(dir))
		high.append(head.y)
		a.free()
	_check("shot from in front a bear goes over backwards, from behind onto his face", ways.all(func(w: float) -> bool: return w > 0.8), str(ways))
	_check("...and lies down flat", high.all(func(h: float) -> bool: return h < 0.65), str(high))
	_check("...on the ground all the way, not in it or over it", sunk < 0.08, "%.3f m" % sunk)
	fx.free()


## Lil Blunt's own horse: blood where it was hit, and Logan at that very place.
func _test_horsewound() -> void:
	var c: LakeTrailChamber = _trail()
	c.bind_armory(Ep2ArmoryState.post_hideout())
	c._mounted = true
	c._horse_hp = 3
	var horse: Node3D = c._horse
	var at: Vector3 = horse.to_global(Vector3(-0.3, 1.1, -0.70))                     # its right rump
	var dir: Vector3 = (horse.global_basis.x).normalized()
	c._wound_mount(at, dir)
	var spot: Array = c.armory.horse_spots[0] if not c.armory.horse_spots.is_empty() else []
	_check("the place is remembered: right side, on the rump", spot.size() == 3 and absf(float(spot[0]) + 0.70) < 0.12 and absf(float(spot[1]) - 1.1) < 0.12 and float(spot[2]) == 1.0, str(spot))
	var w: Ep2HorseWound = Ep2HorseWound.of(horse)
	_check("it bleeds there and nowhere else", w.blood_left("w0_r") > 0.9 and w.blood_left("flank_l") == 0.0 and w.blood_left("flank_r") == 0.0 and w.blood_left("neck_l") == 0.0)
	var hole: Vector3 = horse.transform * w.skin_at(float(spot[0]), float(spot[1]), float(spot[2])).origin
	var line: Vector3 = horse.get_parent_node_3d().global_transform * hole - at
	_check("...on the line the round flew", (line - dir * line.dot(dir)).length() < 0.08, "%.3f m" % (line - dir * line.dot(dir)).length())
	c._invuln = 0.0
	c._wound_mount(horse.to_global(Vector3(0.3, 1.55, 0.50)), -dir)
	var kept := Ep2ArmoryState.new()
	kept.restore(c.armory.snapshot(), true)
	_check("a saved game keeps both places", kept.horse_spots.size() == 2 and str(kept.horse_spots) == str(c.armory.horse_spots), str(kept.horse_spots))
	kept.restore({"horse_wounds": 1, "horse_spots": [["x", 2, {}]]}, true)
	_check("a broken one is not believed", kept.horse_spots.is_empty())
	var spots: Array = c.armory.horse_spots.duplicate(true)
	c.free()
	await get_tree().process_frame
	# Logan mends both, one on each side
	GameManager.token_purse["btc"] = 2
	var st := Ep2ArmoryState.post_hideout()
	for s in spots: st.wound_horse(s)
	var lake: LogansLakeChamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
	lake.handoff = {"arrived_mounted": true}
	add_child(lake)
	lake.set_physics_process(false)
	lake.bind_armory(st)
	lake.setup(0, [], 0)
	lake.step(DT)
	lake._place_horse(Vector3(-6.0, 0, 9.5), 0.4)
	lake._player_pos = Vector3(-7.6, 0, 10.2)
	lake._beat = lake.Beat.ARRIVE
	lake.step(DT)
	var p: Ep2HorsePatch = lake.get_horse_patch()
	_check("he takes the work", lake._can_offer_salve() and lake._buy_salve(), lake.get_horse_state())
	var near: Dictionary = {}
	var through: float = INF
	var step: float = 0.0
	var hips: Vector3 = lake._skiff._pose_world("Hips").origin
	var sides: Dictionary = {}
	var t: float = 0.0
	while p.is_working() and p.phase != p.Phase.BACK and t < 70.0:
		lake.step(DT)
		t += DT
		lake._horse_anim.advance(DT)
		var now: Vector3 = lake._skiff._pose_world("Hips").origin
		step = maxf(step, now.distance_to(hips))
		hips = now
		var local: Vector3 = lake._horse.to_local(Vector3(now.x, lake._horse.global_position.y, now.z))
		if absf(local.z) < 1.1: through = minf(through, absf(local.x))
		if p.phase == p.Phase.WORK:
			sides[p._side] = true
			near[p.site()] = minf(float(near.get(p.site(), INF)), p.palm_gap(p.BAG_HAND))
	_check("Logan puts his hand on each wound", near.size() == 2 and near.values().all(func(g: float) -> bool: return g < 0.05), str(near))
	_check("...from the side each is on, walking round the horse", sides.size() == 2 and through > 0.35 and step < 0.08, "%.2f m from its middle, %.3f m/frame" % [through, step])
	w = p.get_wound()
	_check("the linen is on those places only, and it is healed", st.horse_is_sound() and w.has_pad("w0_r") and w.has_pad("w1_l") and not w.has_pad("flank_l") and not w.has_pad("neck_l") and w.blood_left("w0_r") == 0.0, "%.1f s" % t)
	lake.free()


func _test_goods() -> void:
	GameManager.set_town_standing("warm")
	Ep2TownSolids.put_back()
	var t: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(t)
	t.set_physics_process(false)
	t.setup(0, [], 0)
	t.step(DT)
	var law: Ep2TownLaw = t.get_town_law()
	var goods: Node3D = law.goods
	var names: Dictionary = {}
	var t0: int = Time.get_ticks_usec()
	for thing in goods.things: names[str((thing["mi"] as Node).name).rstrip("0123456789_")] = true
	_check("the town's bottles, lamps, jars and furniture can be hit", goods.things.size() > 60 and names.has("Twn_BackBar_geo") and names.has("Twn_Chandelier_geo") and names.has("Twn_Chair_geo"), "%d things" % goods.things.size())
	var of := func(what: String, falls: bool = false) -> Dictionary:
		for thing in goods.things:
			if str((thing["mi"] as Node).name).begins_with(what) and not thing["down"] and (not falls or int(thing["hp"]) > 0): return thing
		return {}
	var aim := func(thing: Dictionary, made: Array) -> Array:      # [eye, dir, piece] with that piece in the open
		var pieces: Array = goods.PIECES.of(thing["mesh"])["pieces"]
		for i in pieces.size():
			if thing["gone"].has(i) or not pieces[i]["name"] in made: continue
			var at: Vector3 = (thing["mi"] as Node3D).global_transform * (pieces[i]["box"] as AABB).get_center()
			for a in 12:
				var dir := Vector3(sin(TAU * a / 12.0), -0.15, cos(TAU * a / 12.0)).normalized()
				var eye: Vector3 = at - dir * 1.6
				var hit: Dictionary = goods.trace(eye, dir, 3.0)
				if not hit.is_empty() and is_same(hit["thing"], thing) and int(hit["piece"]) == i: return [eye, dir, i, at]
		return []
	# a bottle behind the bar
	var bar: Dictionary = of.call("Twn_BackBar")
	var shot: Array = aim.call(bar, ["Bottle"])
	var hit: Dictionary = goods.trace(shot[0], shot[1], 3.0) if not shot.is_empty() else {}
	t0 = Time.get_ticks_usec()
	var heard: Dictionary = goods.strike(hit, shot[1], "round", t.attempt_fx_root(), 0.0)
	var ms: float = float(Time.get_ticks_usec() - t0) / 1000.0
	_check("a bottle on the back bar shatters, and only that one", heard.get("glass", false) and bar["gone"].has(shot[2]) and bar["gone"].size() < 9 and (bar["mi"] as Node3D).visible, "%d pieces, %.1f ms" % [bar["gone"].size(), ms])
	var again: Dictionary = goods.trace(shot[0], shot[1], 3.0)
	_check("...and the next round goes where it stood", again.is_empty() or int(again["piece"]) != int(shot[2]))
	_check("...with what was in it on the floor", t.attempt_fx_root().find_children("Spilt*", "", true, false).size() == 1)
	# a lamp
	var lamp: Dictionary = of.call("Twn_HangLamp")
	shot = aim.call(lamp, ["LampGlass", "Opal"])
	var light: OmniLight3D = null
	for node in t.find_children("*", "OmniLight3D", true, false):
		if (node as Node3D).global_position.distance_to(shot[3]) < goods.LAMP_REACH: light = node
	var bright: float = light.light_energy if light != null and light.visible else 0.0
	for k in 3:
		if not shot.is_empty(): goods.strike(goods.trace(shot[0], shot[1], 3.0), shot[1], "round", t.attempt_fx_root(), 0.0)
		shot = aim.call(lamp, ["LampGlass"])
	_check("a lamp that is shot goes out", light != null and bright > 0.5 and (not light.visible or light.light_energy < 0.05), "%.1f -> %.2f" % [bright, light.light_energy if light != null else -1.0])
	# a chair
	var chair: Dictionary = of.call("Twn_Chair_geo", true)
	var mid: Vector3 = (chair["box"] as AABB).get_center()
	var flat := Vector2(mid.x, mid.z)
	goods._bodies = Callable()
	var solid: bool = Ep2TownSolids.depth(flat) > 0.0
	var blows: int = 0
	var broke_first: int = 0
	for k in 8:
		if chair["down"]: break
		shot = aim.call(chair, ["DarkWood", "GunWood", "Cane"])
		if shot.is_empty(): break
		goods.strike(goods.trace(shot[0], shot[1], 3.0), shot[1], "round", t.attempt_fx_root(), 0.0)
		blows += 1
		if blows == 1: broke_first = chair["gone"].size()
	_check("a chair loses the piece that was hit, then comes apart", chair["down"] and blows == 3 and broke_first >= 1, "%d rounds, %d piece gone after one" % [blows, broke_first])
	_check("...and nobody walks round it any more", solid and Ep2TownSolids.depth(flat) == 0.0)
	var flying: int = goods.in_the_air()
	for k in 60 * 6: goods.step(DT)
	var low: float = INF
	var high: float = -INF
	for bit in goods._lying:
		var b: AABB = (bit as MeshInstance3D).global_transform * (bit as MeshInstance3D).mesh.get_aabb()
		var boards: float = Ep2GoldTown.ground_y(b.get_center())
		low = minf(low, b.position.y - boards)
		high = maxf(high, b.position.y - boards)
	_check("its pieces fly and come to lie on the floor", flying > 4 and goods.in_the_air() == 0 and low > -0.03 and high < 0.08, "%d pieces, from %.3f to %.3f m" % [flying, low, high])
	# through the law: the pick, the bill
	var table: Dictionary = of.call("Twn_Table_geo", true)
	shot = aim.call(table, ["DarkWood"])
	var bill: int = law._bill_holes
	t._melee = true
	law.melee_swing(shot[0], shot[1], 3.0)
	t._melee = false
	_check("the pick works on it through the law, and it is billed", law._bill_holes > bill and int(table["left"]) == int(table["hp"]) - 2, str(law.last_shot.get("kind", "")))
	var saved: int = goods.BROKEN.size()
	t.free()
	await get_tree().process_frame
	var t2: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(t2)
	t2.set_physics_process(false)
	t2.setup(0, [], 0)
	var downs: int = t2.get_town_law().goods.things.filter(func(x: Dictionary) -> bool: return x["down"]).size()
	_check("built again, what was broken is still broken", saved >= 3 and downs == 1, "%d remembered, %d down" % [saved, downs])
	goods = null
	t2.get_town_law().goods.BROKEN.clear()
	Ep2TownSolids.put_back()
	t2.free()
