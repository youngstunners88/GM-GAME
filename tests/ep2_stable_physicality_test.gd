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
