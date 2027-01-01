extends Node3D
## Dude and his stable hand touch what they appear to touch: boots in stirrups, hands on leather, brush on hair, hands on bales.
## Nothing jumps from one frame to the next, nobody walks through anything, and hay is never made or lost.
var failures := 0
var checks := 0
var yard: Ep2StableYard
const FAR := Vector3(6, 0, 1222)
const TREAD_L := Vector3(-0.02, 0.803, -0.305)
const TREAD_R := Vector3(-0.02, 0.803, 0.405)


func check(label: String, ok: bool) -> void:
	checks += 1
	print("  [%s] %s" % ["PASS" if ok else "FAIL", label])
	if not ok: failures += 1


func _ready() -> void:
	yard = Ep2StableYard.build(self, [], [])
	check("rider and stable hand are at work", yard != null and yard.rider != null and yard.hand != null)
	if yard == null or yard.rider == null or yard.hand == null:
		_finish()
		return
	_mount_and_ride()
	_hand_over_mid_ride()
	_helper_shift()
	_hand_over_mid_job()
	_shelter()
	_trough()
	_saddle_sale("cash", 2)
	_saddle_sale("credit", 0)
	_sale_called_off()
	_sale_from_the_saddle()
	_sale_hurried()
	_throw_it_on()
	_reins_and_gun()
	_finish()


func _joints(rig: Ep2ContactRig) -> Array:
	rig.begin()
	var out: Array = []
	for b in ["Hips", "Head", "LeftHand", "RightHand", "LeftFoot", "RightFoot"]: out.append(rig.at(b))
	return out


func _most(a: Array, b: Array) -> float:
	var worst := 0.0
	for i in a.size(): worst = maxf(worst, (a[i] as Vector3).distance_to(b[i]))
	return worst


func _mount_and_ride() -> void:
	var r: Ep2DudeRider = yard.rider
	var horse: Node3D = yard.horses[0]
	yard._ride_next = 9999.0
	yard.step(1.0 / 60.0, FAR)
	yard.actors[0].place(yard.rider.stand() + Vector3(0.4, 0.0, 1.6))
	yard._ride_next = 0.0
	var seen: Dictionary = {}
	var jump := 0.0
	var jump_at := ""
	var slide := 0.0
	var boot := 0.0
	var seat := 0.0
	var turn := 0.0
	var skate := 0.0
	var tilt := 1.0
	var last: Array = _joints(r.rig)
	var planted := Vector3.INF
	var yaw: float = horse.rotation.y
	var was: Vector3 = horse.position
	var t := 0.0
	while t < 120.0:
		yard.step(1.0 / 60.0, FAR)
		t += 1.0 / 60.0
		var state: String = yard._ride_state
		seen[state] = true
		var now: Array = _joints(r.rig)
		var step: float = _most(now, last)
		if step > jump:
			jump = step
			jump_at = "%s %.2f" % [state, yard._ride_mount_t]
		last = now
		var clock: float = yard._ride_mount_t
		var on: Transform3D = r.frame.on("spine")
		if state == "mount" and clock > -2.0 and clock < 1.3:
			if planted == Vector3.INF: planted = now[5]
			slide = maxf(slide, (now[5] as Vector3).distance_to(planted))
		if state in ["mount", "dismount"] and clock > 1.1 or state == "ride":
			boot = maxf(boot, absf((on.affine_inverse() * r.rig.at("LeftToeBase")).y - TREAD_L.y - 0.012))
		if state == "ride":
			boot = maxf(boot, absf((on.affine_inverse() * r.rig.at("RightToeBase")).y - TREAD_R.y - 0.012))
			seat = maxf(seat, (on.affine_inverse() * r.rig.at("Hips")).distance_to(Ep2DudeRider.SEAT))
			tilt = minf(tilt, ((now[1] as Vector3) - (now[0] as Vector3)).normalized().y)
			turn = maxf(turn, absf(wrapf(horse.rotation.y - yaw, -PI, PI)) * 60.0)
			var moved: float = horse.position.distance_to(was) * 60.0
			var ap: AnimationPlayer = yard._horse_anims[0]
			if ap.current_animation == "horse_walk" and yard._ride_along > 0.5 and yard._ride_along < 34.0:
				skate = maxf(skate, absf(moved - ap.speed_scale * Ep2HorseFrame.WALK_MPS))
		yaw = horse.rotation.y
		was = horse.position
		if state == "" and seen.has("dismount"): break
	check("he walks up, mounts, rides, gets down (%s in %.0f s)" % [seen.keys(), t], seen.has("to_horse") and seen.has("mount") and seen.has("ride") and seen.has("dismount") and yard._ride_state == "")
	check("no joint jumps between frames (worst %.3f m at %s)" % [jump, jump_at], jump < 0.085)
	check("his standing foot stays planted while he mounts (%.4f m)" % slide, slide < 0.005)
	check("the balls of his boots stay on the stirrup treads (%.3f m)" % boot, boot < 0.025)
	check("he stays in the saddle (%.3f m)" % seat, seat < 0.03)
	check("he sits upright (%.3f)" % tilt, tilt > 0.95)
	check("the horse turns no faster than a horse (%.2f rad/s)" % turn, turn < 1.10)
	check("its hooves keep pace with the ground (%.3f m/s)" % skate, skate < 0.03)
	check("the horse ends back on its own mark", horse.position.distance_to(Ep2StableYard.HORSES[0][0]) < 0.001)
	check("he is on the ground beside it", yard.actors[0].position.y < 0.06 and yard.actors[0].position.distance_to(horse.position) < 1.6)


func _hand_over_mid_ride() -> void:
	for stop in ["mount", "ride", "dismount"]:
		yard._ride_next = 0.0
		var guard := 0
		while yard._ride_state != stop and guard < 9000:
			yard.step(1.0 / 60.0, FAR)
			guard += 1
		for i in 70: yard.step(1.0 / 60.0, FAR)
		var twin: Ep2StableYard = Ep2StableYard.build(self, [], [])
		twin.restore(yard.snapshot())
		yard.step(1.0 / 60.0, FAR)
		twin.step(1.0 / 60.0, FAR)
		var off: float = _most(_joints(yard.rider.rig), _joints(twin.rider.rig))
		if off > 0.05: print("    apart: ", _joints(yard.rider.rig), " / ", _joints(twin.rider.rig), " horse ", yard._horse_anims[0].current_animation_position, " / ", twin._horse_anims[0].current_animation_position)
		check("a hand-over in the middle of the %s changes nothing (%.3f m)" % [stop, off], yard._ride_state == stop and off < 0.06)
		twin.free()


func _hay() -> int:
	var h: Ep2StableHand = yard.hand
	return h.stack + h.store + (1 if h.carrying else 0) + yard.hay_bales_moved


func _helper_shift() -> void:
	var h: Ep2StableHand = yard.hand
	var folk: Ep2TownFolk = yard.actors[1]
	yard._ride_next = 9999.0
	var hay: int = _hay()
	var kept := true
	var jump := 0.0
	var jump_at := ""
	var glide := 0.0
	var close := INF
	var close_to := ""
	var hair := 0.0
	var held := 0.0
	var held_at := ""
	var glide_at := ""
	var grip := 0.0
	var tasks: Dictionary = {}
	var sides: Dictionary = {}
	var steps: Dictionary = {"manger": 0}
	var last: Array = _joints(h.rig)
	var from: Vector3 = folk.position
	var t := 0.0
	while t < 330.0:
		yard.step(1.0 / 40.0, FAR)
		t += 1.0 / 40.0
		kept = kept and _hay() == hay and h.bale.visible == h.carrying
		tasks[h.task + (":" + str(h.goal.get("place", "")) if h.task in ["lift", "set"] else "")] = true
		var now: Array = _joints(h.rig)
		var step: float = _most(now, last) * 40.0
		if step > jump:
			jump = step
			jump_at = "%s %s %.2f" % [h.task, h.goal, h.clock]
			if step > 4.0: print("    jump ", jump_at, " ", range(6).map(func(i): return snappedf(last[i].distance_to(now[i]), 0.01)))
		last = now
		if h.task == "walk":
			var moved: float = Vector2(folk.position.x - from.x, folk.position.z - from.z).length() * 40.0
			var ap: AnimationPlayer = folk.anim_player()
			if folk.is_walking() and moved > 0.42 and absf(moved - ap.speed_scale * Ep2StableHand.STRIDE_MPS) > glide:
				glide = absf(moved - ap.speed_scale * Ep2StableHand.STRIDE_MPS)
				glide_at = "moved %.2f speed %.2f scale %.2f %s" % [moved, folk._speed, ap.speed_scale, ap.current_animation]
			var p := Vector2(folk.position.x, folk.position.z)
			for line in yard.obstacles + h._moving_lines(Vector3.INF).filter(func(l): return l[0] != l[1]):
				var gap: float = Ep2StableHand._gap(p, p, line)
				if gap < close:
					close = gap
					close_to = str(line)
		if h.carrying and h.task == "walk":
			for side in ["Left", "Right"]:
				var at: Vector3 = (h.bale.global_transform).affine_inverse() * h.rig.at(side + "HandMiddle1")
				grip = maxf(grip, absf(absf(at.x) - Ep2StableKit.BALE.x * 0.5))
		if h.task == "brush":
			sides["%d%+d" % [h.goal["horse"], h.goal["side"]]] = true
			var into: float = fmod(h.clock - Ep2StableHand.TAKE, Ep2StableHand.STROKE)
			if h.clock > Ep2StableHand.TAKE and h.clock < Ep2StableHand.TAKE + 3.0 * Ep2StableHand.STROKE and into > 0.03 and into < 0.85:
				var f: Ep2HorseFrame = h._frame(int(h.goal["horse"]))
				var bristle: Vector3 = f.on("spine").affine_inverse() * ((folk.transform * h.brush.transform) * Vector3(0.0, -0.032, 0.0))
				hair = maxf(hair, absf(bristle.z - f.coat(float(h.goal["side"]), bristle.x, bristle.y).z))
				var from_hand: float = h.rig.at("RightHandMiddle1").distance_to((folk.transform * h.brush.transform).origin)
				if from_hand > held:
					held = from_hand
					held_at = "%s at %.2f, shoulder to wrist %.2f" % [h.goal, h.clock, h.rig.at("RightArm").distance_to(h.rig.at("RightHand"))]
		from = folk.position
	print("    now ", h.task, " ", h.goal, " at ", folk.position, " dude ", yard.actors[0].position, " ", yard._ride_state)
	print("    helper did ", tasks.keys(), " brushed ", sides.keys(), " strokes ", yard.brush_strokes, " bales ", yard.hay_bales_moved)
	check("he brushes several horses, both sides", sides.size() >= 4 and yard.brush_strokes >= 36)
	check("he feeds the manger from the stack", tasks.has("lift:stack") and tasks.has("set:manger"))
	check("he fills the stack from the shelter", tasks.has("lift:store") and tasks.has("set:stack"))
	check("every bale is somewhere, always", kept)
	check("none of his joints jump (worst %.2f m/s at %s)" % [jump, jump_at], jump < 4.0)
	check("he does not glide: legs and ground agree (%.3f m/s, %s)" % [glide, glide_at], glide < 0.12)
	check("he walks round things (closest %.2f m to %s)" % [close, close_to], close > 0.15)
	check("the bristles are on the coat (%.3f m)" % hair, hair < 0.02)
	check("the brush is in his hand (%.3f m, %s)" % [held, held_at], held < 0.10)
	check("his hands are on the ends of the bale he carries (%.3f m)" % grip, grip < 0.05)


func _hand_over_mid_job() -> void:
	var h: Ep2StableHand = yard.hand
	for stop in ["lift", "set", "brush"]:
		var guard := 0
		while (h.task != stop or h.clock < 1.4) and guard < 16000:
			yard.step(1.0 / 40.0, FAR)
			guard += 1
		var twin: Ep2StableYard = Ep2StableYard.build(self, [], [])
		twin.restore(yard.snapshot())
		yard.step(1.0 / 60.0, FAR)
		twin.step(1.0 / 60.0, FAR)
		var off: float = _most(_joints(h.rig), _joints(twin.hand.rig))
		check("a hand-over in the middle of a %s changes nothing (%.3f m)" % [stop, off], off < 0.05 and twin.hand.stack == h.stack and twin.hand.store == h.store and twin.hand.carrying == h.carrying)
		twin.free()


func _shelter() -> void:
	var shed: MeshInstance3D = yard.get_node_or_null("BuilDeFiShelter")
	check("the BuilDeFi shelter stands behind the stables", shed != null and shed.position.x < Ep2StableYard.STABLE_POS.x - 9.0 and absf(shed.position.z - Ep2StableYard.STABLE_POS.z) < 4.0)
	if shed == null: return
	var logo := false
	for i in shed.mesh.get_surface_count():
		var m := shed.mesh.surface_get_material(i) as StandardMaterial3D
		logo = logo or (m != null and m.albedo_texture != null and m.albedo_texture.resource_path == Ep2StableKit.LOGO)
	check("its board wears the client's logo", logo)
	var way: Array = yard.hand.plan(Vector3(-12, 0, 1210), Ep2StableYard.SHELTER + Vector3(-1.0, 0, 3.0))
	var end: Vector3 = way[-1]
	check("there is a way in through the west gate", way.size() > 1 and end.distance_to(Ep2StableYard.SHELTER + Vector3(-1.0, 0, 3.0)) < 0.1)


func _finish() -> void:
	print("EP2_STABLE_PHYSICALITY: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


## Every point of the horse's own skin in the yard's space, in the pose it has now with its neck laid on.
func _skin(i: int) -> PackedVector3Array:
	var horse: Node3D = yard.horses[i]
	var sk: Skeleton3D = horse.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = yard._horse_anims[i]
	ap.seek(ap.current_animation_position, true)
	(yard._necks[i] as Ep2HorseTroughNeck)._process_modification()
	var mi: MeshInstance3D = horse.find_children("*", "MeshInstance3D", true, false)[0]
	var arr: Array = mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
	var per: int = bones.size() / verts.size()
	var binds: Array = []
	for k in mi.skin.get_bind_count():
		var b: int = mi.skin.get_bind_bone(k)
		if b < 0: b = sk.find_bone(mi.skin.get_bind_name(k))
		binds.append(sk.global_transform * sk.get_bone_global_pose(b) * mi.skin.get_bind_pose(k))
	var out := PackedVector3Array()
	for v in verts.size():
		var at := Vector3.ZERO
		for k in per:
			var w: float = weights[v * per + k]
			if w > 0.0: at += (binds[bones[v * per + k]] * verts[v]) * w
		out.append(yard.to_local(at))
	return out


## Skin points inside the trough's planks (3 mm of grace), and the lowest point of the horse over the water.
func _against_trough(skin: PackedVector3Array) -> Array:
	var walls: Array = []
	for part in yard.get_node("WaterTrough").get_children():
		if not part is MeshInstance3D or part.name == "TroughWater": continue
		var box: AABB = (part as MeshInstance3D).get_aabb()
		walls.append(AABB(Ep2StableYard.TROUGH_POS + (part as Node3D).position + box.position, box.size).grow(-0.003))
	var hits := 0
	var low := INF
	var wet := 0
	for p in skin:
		for wall in walls:
			if (wall as AABB).has_point(p): hits += 1
		var off: Vector3 = p - Ep2StableYard.TROUGH_POS
		if absf(off.x) < 0.37 and absf(off.z) < 1.38:
			low = minf(low, off.y)
			if off.y < Ep2StableYard.TROUGH_WATER: wet += 1
	return [hits, low, wet]


func _trough() -> void:
	yard.free()
	yard = Ep2StableYard.build(self, [], [])
	yard._drink_next = 0.0
	var drank: Dictionary = {}
	var hits := 0
	var dry := ""
	var jerk := 0.0
	var both := false
	var was: Array = [0.0, 0.0]
	for frame in 1100:
		yard.step(1.0 / 30.0, FAR)
		var w: Array = Ep2StableYard.DRINKERS.map(func(i): return yard._necks[i].weight)
		both = both or (w[0] > 0.0 and w[1] > 0.0)
		for k in 2:
			jerk = maxf(jerk, absf(w[k] - was[k]))
			var i: int = Ep2StableYard.DRINKERS[k]
			if w[k] > 0.0 and frame % 9 == 0:
				var touch: Array = _against_trough(_skin(i))
				hits += int(touch[0])
				if w[k] >= 1.0:
					drank[i] = true
					var deep: float = Ep2StableYard.TROUGH_WATER - float(touch[1])
					if deep < 0.02 or deep > 0.14: dry += " %d:%.3f" % [i, deep]
		was = w
	check("both trough horses take their turn to drink", drank.size() == 2 and not both)
	check("drinking, the muzzle is in the trough's water, 2 to 14 cm deep (%s)" % dry, dry == "")
	check("no part of the horse goes through the planks on the way down, drinking or on the way up (%d points)" % hits, hits == 0)
	check("the head never snaps (%.3f of the way in one frame)" % jerk, jerk < 0.05)
	for i in Ep2StableYard.DRINKERS:
		check("horse %d stands clear of the trough with its head up" % i, int(_against_trough(_skin(i))[0]) == 0)
	yard._drink_next = 0.0
	for frame in 90: yard.step(1.0 / 30.0, FAR)
	var who: int = yard._drink_horse
	var kept: Dictionary = yard.snapshot()
	var other: Ep2StableYard = Ep2StableYard.build(self, [], [])
	other.restore(kept)
	check("a hand-over mid-drink keeps its head in the water", yard._necks[who].weight >= 1.0 and is_equal_approx(other._necks[who].weight, 1.0))
	other.free()
	yard.mount_here(who)
	for frame in 36: yard.step(1.0 / 30.0, FAR)
	check("mounted, its head is up before the 1.2 s mount is over", yard._necks[who].weight == 0.0)


# --- the saddle that goes with the horse -----------------------------------------------------------------------------------------


const BUYER := Vector3(-11.2, 0.0, 1221.6)


func _sale_yard(btc: int) -> Ep2StableYard:
	GameManager.token_purse.clear()
	GameManager.titanx_collected = 0
	GoldMineSystem.wbtc_balance = 0
	GameManager.dude_free_bud_claimed = true
	GameManager.token_purse["btc"] = btc
	var y: Ep2StableYard = Ep2StableYard.build(self, [], [])
	y._ride_next = 9999.0
	y.set_referred(true)
	return y


## Every saddle that can be seen in the yard apart from the one on Dude's own horse.
func _saddles(y: Ep2StableYard) -> int:
	var n: int = 1 if y.sale._saddle.visible else 0
	for i in range(1, y.horses.size()): n += 1 if Ep2HorseTack.of(y.horses[i]) != null else 0
	return n


func _saddle_sale(how: String, btc: int) -> void:
	var y := _sale_yard(btc)
	var sold: Array = []
	y.horse_bought.connect(func(paid: int, credit: int) -> void: sold.append([paid, credit]))
	check("[%s] the saddle waits on its rack" % how, y.sale != null and y.sale.owner_now == Ep2SaddleSale.RACK and y.sale._saddle.visible)
	y.try_talk(BUYER, 9.0)
	var owners: Array = [y.sale.owner_now]
	var at_deal := ""
	var gap := 0.0
	var jump := 0.0
	var one := true
	var early := false
	var last: Vector3 = y.sale._saddle.position
	var twin_ok := true
	var twinned := false
	for i in 1500:
		y.sale.step_his(1.0 / 30.0)
		y.step(1.0 / 30.0, BUYER)
		y.try_talk(BUYER, 9.0)                       # he keeps pressing: still one sale
		var s: Ep2SaddleSale = y.sale
		if owners[-1] != s.owner_now: owners.append(s.owner_now)
		if at_deal == "" and not sold.is_empty(): at_deal = "%s %.1f" % [s.owner_now, s.offer]
		if s.owner_now == Ep2SaddleSale.DUDE:
			y.rider.rig.begin()
			gap = maxf(gap, y.rider.rig.at("LeftHand").distance_to(s._saddle.transform * Ep2DudeRider.FORK))
			gap = maxf(gap, y.rider.rig.at("RightHand").distance_to(s._saddle.transform * Ep2DudeRider.CANTLE))
			jump = maxf(jump, s._saddle.position.distance_to(last))
			early = early or y.mount_candidate(y.horses[3].position) >= 0 and y._horse_deal_done
		last = s._saddle.position
		one = one and _saddles(y) == 1
		if not twinned and s.owner_now == Ep2SaddleSale.DUDE and s.lift >= Ep2SaddleSale.LIFTED:
			twinned = true
			var twin: Ep2StableYard = Ep2StableYard.build(self, [], [])
			twin.restore(y.snapshot())
			twin.step(0.0001, BUYER)
			twin_ok = twin.sale.owner_now == Ep2SaddleSale.DUDE and _saddles(twin) == 1 and twin.sale._saddle.position.distance_to(s._saddle.position) < 0.12
			twin.free()
		if s.owner_now == Ep2SaddleSale.BLUNT and not y._conv_active: break
	check("[%s] one sale however often he presses (%s)" % [how, sold], sold == [[btc, 2 - btc]])
	check("[%s] it goes from the rack to Dude to Lil Blunt, once each (%s)" % [how, owners], owners == ["rack", "dude", "blunt"])
	check("[%s] Dude is holding it out when the deal is struck (%s)" % [how, at_deal], at_deal == "dude 1.0")
	check("[%s] both his hands stay on it all the way (%.3f m)" % [how, gap], gap > 0.0 and gap < 0.06)
	check("[%s] it never jumps in his arms (%.3f m in a frame)" % [how, jump], jump < 0.16)
	check("[%s] there is one saddle in every frame, and no mount without it" % how, one and not early)
	check("[%s] a hand-over mid-carry keeps it in his arms" % how, twinned and twin_ok)
	var later: Ep2StableYard = Ep2StableYard.build(self, [], [])
	later.restore(y.snapshot())
	check("[%s] after a reload it is still Lil Blunt's, and not sold again" % how, later.sale.in_his_hands() and later._horse_deal_done and _saddles(later) == 1)
	later.free()
	y.free()


## He walks off before the deal: the saddle goes back where it came from, and nothing is sold.
func _sale_called_off() -> void:
	var y := _sale_yard(2)
	y.try_talk(BUYER, 9.0)
	var guard := 0
	while (y.sale.owner_now != Ep2SaddleSale.DUDE or y.sale.lift < Ep2SaddleSale.LIFTED) and guard < 600:
		y.step(1.0 / 30.0, BUYER)
		guard += 1
	var away := Vector3(4.0, 0.0, 1221.0)
	for i in 900:
		y.step(1.0 / 30.0, away)
		if y.sale.owner_now == Ep2SaddleSale.RACK and y.sale.lift <= 0.0: break
	check("called off, the saddle is back on the rack and nothing is sold", y.sale.owner_now == Ep2SaddleSale.RACK and not y._horse_deal_done
		and y.sale._saddle.position.distance_to(Ep2SaddleSale.on_rack().origin) < 0.001 and GameManager.purse_balance("btc") == 2)
	y.free()


## Spoken to while he is riding, he gets down, fetches it and hands it over all the same.
func _sale_from_the_saddle() -> void:
	var y := _sale_yard(2)
	y.set_referred(false)
	y.actors[0].place(y.rider.stand())
	y._begin_mount()
	while y._ride_distance < 4.0: y.step(1.0 / 30.0, FAR)
	y.set_referred(true)
	var near: Vector3 = y.horses[0].position + Vector3(2.9, 0.0, 0.0)
	var held_out: Array = []
	y.horse_bought.connect(func(_paid: int, _credit: int) -> void: held_out.append(y.sale.owner_now == Ep2SaddleSale.DUDE and y.sale.offer >= 1.0))
	y.try_talk(near, 9.0)
	for i in 1800:
		y.sale.step_his(1.0 / 30.0)
		y.step(1.0 / 30.0, near)
		if y.sale.in_his_hands(): break
	check("met in the saddle he gets down and brings it", y.sale.in_his_hands() and y._ride_state == "" and y._horse_deal_done)
	check("...and the closing line waits until he holds it out", held_out == [true])
	y.free()


## The talk is skipped and he is already at the far end of the yard: no mount without the saddle, and it is brought to him there.
func _sale_hurried() -> void:
	var y := _sale_yard(2)
	y.try_talk(BUYER, 9.0)
	y._perform_conversation_action("horse_deal")
	y._conv_queue.clear()
	var far: Vector3 = y.horses[4].position + Vector3(1.6, 0.0, 0.0)
	var waits: bool = y.mount_candidate(far) < 0 and y.sale.coming()
	for i in 1800:
		y.sale.step_his(1.0 / 30.0)
		y.step(1.0 / 30.0, far)
		if y.sale.in_his_hands(): break
	check("a skipped talk makes the mount wait, and the saddle still comes to the far end of the yard", waits and y.sale.in_his_hands() and y.mount_candidate(y.horses[4].position) == 4)
	y.free()


func _throw_it_on() -> void:
	var eye := Camera3D.new()
	add_child(eye)
	eye.current = true
	var bad := ""
	for i in range(1, Ep2StableYard.HORSES.size()):
		var y := _sale_yard(2)
		y._perform_conversation_action("horse_deal")
		y.sale._pass_to_blunt()
		var h: Node3D = y.horses[i]
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var me: Vector3 = h.transform * Vector3(0.2, 0.0, 1.2 * side)
		eye.look_at_from_position(me + Vector3.UP * 1.55, h.position + Vector3.UP * 1.3)
		for k in 40: y.sale.step_his(1.0 / 30.0)
		y.sale.lay()
		y.mount_here(i)
		var seconds: float = y.sale.throw_on(h)
		var before: int = _saddles(y)
		var t := 0.0
		var lands := INF
		while t < seconds:
			t += 1.0 / 60.0
			y.sale.step_his(1.0 / 60.0)
			y.step(1.0 / 60.0, me, true)
			y.sale.lay()
			if y.sale.owner_now == Ep2SaddleSale.BLUNT: lands = (y.sale.global_transform * y.sale._saddle.transform).origin.distance_to(y.sale._back().origin)
		var tack: Ep2HorseTack = Ep2HorseTack.of(h)
		if seconds <= 0.0 or before != 1 or _saddles(y) != 1 or tack == null or not tack.is_cinched() or tack.run_out < 1.0 or lands > 0.05 or Ep2HorseCoat.coat_of(h) != y.chosen_coat():
			bad += " %d(%s, %d saddles, %.3f m)" % [i, Ep2HorseCoat.coat_of(h), _saddles(y), lands]
		y.free()
	check("thrown on any of the yard's horses, from either side, it lands on its back and is cinched (%s)" % bad, bad == "")
	eye.free()


# --- reins and gun ----------------------------------------------------------------------------------------------------------------


## In the saddle the left hand has the reins and the right hand has the gun, in every gait, turning, firing and reloading.
func _reins_and_gun() -> void:
	const GAIT := preload("res://src/episode2/actors/ep2_horse_gait.gd")
	var horse := Node3D.new()
	add_child(horse)
	var model: Node3D = (load(Ep2TownLife.HORSE) as PackedScene).instantiate()
	model.rotation.y = -PI * 0.5
	horse.add_child(model)
	var anim: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	GAIT.install(anim)
	Ep2HorseCoat.apply(horse, "white")
	Ep2HorseTack.put_on(horse)
	Ep2HorseCoat.apply(horse, "black")
	var tack: Ep2HorseTack = Ep2HorseTack.of(horse)
	var tinted := 0
	for node in ["SaddleLoose", "Cinch", "Bridle"]:
		if (model.find_child(node, true, false) as MeshInstance3D).get_surface_override_material(0) != null: tinted += 1
	check("a new coat never colours the tack", tinted == 0)
	check("putting tack on twice leaves one saddle", Ep2HorseTack.put_on(horse) == tack and model.find_children("SaddleLoose", "MeshInstance3D", true, false).size() == 1)
	var eye := Camera3D.new()
	add_child(eye)
	var vm := Ep2Viewmodel.new()
	add_child(vm)
	var st := Ep2ArmoryState.post_hideout()
	vm.bind_armory(st)
	vm.attach(eye)
	var hand := Ep2ReinHand.new()
	hand.build()
	add_child(hand)
	var at_bit := 0.0
	var at_fist := 0.0
	var glove := 0.0
	var reach := 0.0
	var two := 0
	var t := 0.0
	for i in 420:
		t += 1.0 / 30.0
		horse.rotation.y += 0.03 * sin(t * 1.7)
		horse.position += horse.basis.z * 0.2
		GAIT.drive(anim, [0.0, 2.0, 5.0, 10.0][int(t / 3.5) % 4])
		anim.advance(1.0 / 30.0)
		eye.look_at_from_position(horse.position + Vector3.UP * 2.18, horse.position + Vector3.UP * 2.1 + Basis(Vector3.UP, 0.9 * sin(t)) * horse.basis.z)
		if i % 20 == 0: vm.fire()
		vm.step(1.0 / 30.0, false, false, 0.0)
		hand.step(1.0 / 30.0, horse, false, vm, eye, eye.rotation.y + PI)
		hand.lay()
		tack.draw()
		if not hand.holding(): continue
		for k in 2:
			at_bit = maxf(at_bit, (tack.ends[k][0] as Vector3).distance_to(tack.frame.inside("head") * (Ep2HorseTack.BIT[k] as Vector3)))
			at_fist = maxf(at_fist, (horse.transform * model.transform * (tack.ends[k][1] as Vector3)).distance_to(hand.get_meta("grip")))
		if not hand._hands.is_empty():
			glove = maxf(glove, (hand._hands[0].transform * Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_FIST, true)).distance_to(hand.get_meta("grip")))
		if hand.hold >= 1.0: reach = maxf(reach, Ep2PushArms.shoulder(eye.position, horse.rotation.y, -1.0).distance_to(hand.get_meta("grip")))
		two += 0 if bool(vm.rifle.get_meta("left_off", false)) else 1
	check("both reins run from the bit rings to his fist at every gait (%.3f m, %.3f m)" % [at_bit, at_fist], hand.hold >= 1.0 and at_bit < 0.005 and at_fist < 0.02)
	check("the glove is closed on them (%.3f m) within his arm's reach (%.2f m)" % [glove, reach], glove < 0.01 and reach < 0.75)
	check("holding reins, his left hand is never on the gun too (%d frames)" % two, two == 0)
	vm.gun.rounds = 1
	vm.reload()
	for i in 14:
		vm.step(1.0 / 30.0, false, false, 0.0)
		hand.step(1.0 / 30.0, horse, false, vm, eye, 0.0)
		hand.lay()
		tack.draw()
	check("to reload he lays the reins over the horn and the hand goes to the gun", vm.gun.reloading and not hand.holding() and tack.held == 0.0 and not vm.one_handed
		and not bool(vm.rifle.get_meta("left_off", false)))
	vm.gun.cancel_reload()
	for i in 20: hand.step(1.0 / 30.0, horse, false, vm, eye, 0.0)
	check("then he takes them up again", hand.holding() and vm.one_handed)
	hand.step(1.0 / 30.0, null, false, vm, eye, 0.0)
	check("off the horse both hands are back on the gun, which is the gun it was", not vm.one_handed and not bool(vm.rifle.get_meta("left_off", false)))
	for n in [hand, vm, eye, horse]: n.free()
