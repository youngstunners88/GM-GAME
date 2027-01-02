extends Node
## The mounted chase from the auction rail to GoldMine Station: who rides in it, how they move, and that it always ends at the train.
## Each ride is stepped on the real room. `late` mounts up after the royal carriages are parked, the other one while they are on the road.
## On a renderer: `-- capture` saves his view (.farm/chase/ride*.jpg) and close looks at the riders and the wagon (close*.jpg).
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const DT := 1.0 / 30.0
const OUT := "res://.farm/chase/"
var failures: int = 0
var checks: int = 0
var road: Node
var house: Node
var look: Camera3D
var look_view: SubViewport


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 HAMMER CHASE")
	await _stage(false)
	await _ride(false)
	house.reset()
	road.armory.partners_joined = false
	road._on_setup()
	check("starting over leaves nobody of the gang behind", road._elite == null and house.find_child("GangWagon", true, false) == null)
	if not OS.get_cmdline_user_args().has("capture"):
		road.free()
		await _stage(true)
		await _ride(true)
	print("EP2_HAMMER_CHASE: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _stage(late: bool) -> void:
	RenderingServer.render_loop_enabled = false
	road = ROAD.instantiate()
	road.handoff = {"road_mounted": false}
	add_child(road)
	road.set_physics_process(false)
	road.bind_armory(Ep2ArmoryState.post_hideout())
	road.setup(0, [], 0)
	road.set_process(false)
	var guard: int = 0
	while (road.house() == null or not road.house().built) and guard < 4000:
		road._claim_done = true
		road._spooked = true
		road._player_pos = road.from_house(Vector3(1.5, 0, -2.0))
		road.step(DT)
		guard += 1
	house = road.house()
	_to_the_rail(late)


func _to_the_rail(late: bool) -> void:
	road._claim_done = true
	road._spooked = true
	road.film_played = true
	house.film_heist(road.hammer_men())
	road._on_heist_film_done()
	# the walk out to the horse: the gang is got ready a little a frame meanwhile
	var worst: float = 0.0
	var steps: int = 0
	var t: float = 0.0
	while t < (14.0 if late else 9.0) or (late and not house.aftermath.getaway.gone and t < 120.0):
		if road._elite == null or not road._elite._ready_to_ride:
			var from: int = Time.get_ticks_usec()
			road._ready_gang(3.0)
			worst = maxf(worst, float(Time.get_ticks_usec() - from) / 1000.0)
			steps += 1
		road.step(DT)
		t += DT
	check("the gang is ready before he reaches his horse", road._elite != null and road._elite._ready_to_ride, "%d steps, worst %.0f ms" % [steps, worst])
	check("...and none of them can be seen yet", road._elite.crew.all(func(r): return not r.pair.visible) and not road._elite.wagon.visible)
	road._player_pos = road.from_house(Vector3(-6.5, 0, -14.0))
	road._hitched = true
	road._horse.position = road._player_pos + Vector3(1.0, 0, 0)
	t = 0.0
	while not road._can_remount() and t < 60.0:
		road.step(DT)
		t += DT
	if not late:
		var palace = house.aftermath.getaway.carriages[0]
		check("...with Hammer's carriage still on the road ahead", not palace.gone and palace.s < palace.length - 20.0, "%.0f of %.0f m" % [palace.s, palace.length])
	check("he may mount up once Rich and Utah have heard him out", road._can_remount(), "%.1f s" % t)


func _ride(late: bool) -> void:
	var tag: String = "late: " if late else ""
	var capture: bool = OS.get_cmdline_user_args().has("capture")
	road.start_rig()
	var gang = road._elite
	var wagon = gang.wagon
	check(tag + "three elite riders, three more riders and a manned wagon", gang.riders.size() == 3 and gang.crew.size() == 3
		and wagon.men.size() == 3 and not wagon.men.has(null))
	var pinned: Array = []
	for man in gang.riders.map(func(r): return r.man) + gang.crew.map(func(r): return r.man) + wagon.men:
		if _legs_on_hips(man) > 0.05: pinned.append(man.model.scene_file_path.get_file())
	check(tag + "every man's legs bend with his own knees", pinned.is_empty(), str(pinned))
	var ended: Array = [false]
	road.chamber_cleared.connect(func(r: Dictionary) -> void: ended[0] = bool(r.get("chase_begun", false)), CONNECT_ONE_SHOT)
	var bodies: Array = []
	for r in gang.crew + gang.riders:
		bodies.append({"name": str(r.pair.name), "node": r.pair, "r": r, "half": 0.42, "front": 1.3, "back": 1.3})
	bodies.append({"name": "Wagon", "node": wagon.rig, "half": 1.05, "front": 1.9, "back": 2.0})
	for h in wagon.horses:
		bodies.append({"name": "Team", "node": h[0], "half": 0.42, "front": 1.3, "back": 1.3, "team": true})
	var royal: Array = house.aftermath.getaway.carriages
	for c in royal:
		bodies.append({"name": c.kind, "node": c.rig, "half": c.spec["half"].x, "front": 6.6, "back": c.spec["half"].y})
	var solids: Array = _roadside()
	var brushed: Array = [INF, ""]
	var seen: Dictionary = {}
	var popped: Array = []
	var jump: float = 0.0
	var jumper: String = ""
	var turn: float = 0.0
	var closest: Array = [INF, ""]
	# contacts are read as each pose is finished: the engine puts a modified skeleton back after it is drawn
	var touch: Dictionary = {"saddle": 0.0, "grip": 0.0, "bench": 0.0, "feet": 0.0, "read": 0}
	road.armory.put_on_gold_coat()
	var aim: Array = [1.0, ""]
	var hud: Array = [false, 3.0]
	var on_shot: Callable = func(_from: Vector3) -> void:
		var arm = gang._burst[0].arm
		var true_to: float = (arm.gun.basis.z as Vector3).dot((arm.target - arm.muzzle()).normalized())
		if true_to < aim[0]: aim.assign([true_to, gang._burst[0].name])
	gang.struck.connect(on_shot)
	gang.missed.connect(on_shot)
	for r in gang.crew + gang.riders:
		r.arm.modification_processed.connect(_read_rider.bind(r, touch))
	for i in range(1, wagon.men.size()):
		wagon.arms[i].modification_processed.connect(_read_passenger.bind(wagon, i, touch))
	var heard: float = 0.0
	var oncoming: float = 0.0
	var indoors: int = 0
	var side_by_side: float = 0.0
	var t: float = 0.0
	var frame: int = 0
	var last: Dictionary = {}
	var shown: Dictionary = {}
	for b in bodies:
		shown[b.node] = (b.node as Node3D).is_visible_in_tree()
	if capture:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
		_close_view()
	while not ended[0] and t < 80.0:
		if AudioManager.is_voice_playing() and t > heard + 5.0:
			AudioManager._voice_player.stop()        # takes play in real time, the ride is stepped faster
		if not AudioManager.is_voice_playing(): heard = t
		road.step(DT)
		if road._hud.show_health: hud = [true, road._hud.health - road._hud.heart_worn]
		t += DT
		frame += 1
		var cam: Camera3D = road._camera
		for b in bodies:
			var node: Node3D = b.node
			var drawn: bool = node.is_visible_in_tree()
			var on_screen: bool = drawn and cam.is_position_in_frustum(node.global_position + Vector3.UP * 1.8)
			if on_screen and not shown[node] and node.global_position.distance_to(cam.global_position) < 150.0:
				popped.append(b.name)
			shown[node] = drawn
			if on_screen and node.global_position.distance_to(cam.global_position) < 45.0:
				seen[b.name] = float(seen.get(b.name, 0.0)) + DT
			if drawn and last.has(node) and not b.has("team") and (b.has("r") or b.name == "Wagon"):
				var was: Transform3D = last[node]
				var moved: Vector3 = node.position - was.origin
				var pace: float = b.r.speed if b.has("r") else wagon.speed
				var off: float = absf(moved.length() - pace * DT) - 0.25 * pace * DT
				if off > jump:
					jump = off
					jumper = "%s at %.1f s" % [b.name, t]
				if moved.length() > 0.05:
					turn = maxf(turn, rad_to_deg(moved.angle_to(node.basis.z)))
			if drawn: last[node] = node.transform
		for i in bodies.size():
			for j in range(i + 1, bodies.size()):
				if bodies[i].has("team") and (bodies[j].has("team") or bodies[j].name == "Wagon") or bodies[j].has("team") and bodies[i].name == "Wagon":
					continue
				if bodies[i].node in royal.map(func(c): return c.rig) and bodies[j].node in royal.map(func(c): return c.rig):
					continue
				if shown[bodies[i].node] and shown[bodies[j].node]:
					var d: float = _apart(bodies[i], bodies[j])
					if d < closest[0]:
						closest = [d, "%s / %s at %.1f s" % [bodies[i].name, bodies[j].name, t]]
		for b in bodies:
			if not shown[b.node] or b.node in royal.map(func(c): return c.rig): continue
			var home: Transform3D = (house as Node3D).global_transform.affine_inverse() * (b.node as Node3D).global_transform
			for q in solids:
				var p: Vector3 = home.affine_inverse() * (q[0] as Vector3)
				var miss := Vector2(maxf(absf(p.x) - b.half, 0.0), maxf(maxf(p.z - b.front, -b.back - p.z), 0.0)).length() - float(q[1])
				if miss < brushed[0]: brushed = [miss, "%s / %s at %.1f s" % [b.name, q[2], t]]
		for r in gang.crew:
			if r.pair.visible and house.inside(r.pair.position): indoors += 1
			if r.state == "out" and r.pair.visible and cam.is_position_in_frustum(r.pair.global_position + Vector3.UP * 1.8):
				oncoming += DT
		if wagon.speed > 6.0 and seen.has("Wagon") and absf(wagon.rig.position.distance_to(road.to_house(road._player_pos))) < 18.0:
			side_by_side += DT
		if capture or frame % 5 == 0:
			if capture and frame % 6 == 0:
				RenderingServer.render_loop_enabled = true
				await RenderingServer.frame_post_draw
			else:
				await get_tree().process_frame
		if capture and frame % 6 == 0:
			get_viewport().get_texture().get_image().save_jpg(OUT + "ride%04d.jpg" % frame, 0.92)
			if frame % 120 == 0: await _cost(gang, t)
			_close_shot(gang, frame)
			RenderingServer.render_loop_enabled = false
	print("   seen near him (s): ", seen)
	print("   shots: ", gang.shots)
	check(tag + "he reaches the train and the chase ends there", ended[0] and t < 75.0 and house.aftermath.getaway.at_train(road.to_house(road._player_pos)), "%.1f s" % t)
	check(tag + "two riders come at him from the station", oncoming > 3.0, "%.1f rider-seconds in view" % oncoming)
	for who in ["BlackSuit", "RiverVeteran", "RiverRider", "hammer_tommy_gold", "Wagon"]:
		check(tag + "%s is close in his view" % who, float(seen.get(who, 0.0)) > 0.9, "%.1f s" % float(seen.get(who, 0.0)))
	check(tag + "the wagon runs beside him", side_by_side > 3.0, "%.1f s" % side_by_side)
	check(tag + "nobody rides through the hall", indoors == 0, "%d" % indoors)
	check(tag + "his orders stay the chase", road._hud.objective == "After Jack Hammer!", road._hud.objective)
	check(tag + "nobody appears in front of his eyes", popped.is_empty(), str(popped))
	check(tag + "they cover the ground at their own pace, no jumps", jump < 0.06, "%.3f m %s" % [jump, jumper])
	check(tag + "...facing the way they go", turn < 12.0, "%.1f deg" % turn)
	check(tag + "no horse or wagon runs through another", closest[0] > 0.15, "%.2f m, %s" % closest)
	check(tag + "nobody rides through a kerb stone, a lamp or a sign", brushed[0] > 0.05 and solids.size() > 20, "%.2f m, %s" % brushed)
	check(tag + "hips stay on the saddles", touch.saddle < 0.08 and touch.read > 100, "%.3f m in %d poses" % [touch.saddle, touch.read])
	check(tag + "...and on the wagon's seats, boots on the boards", touch.bench < 0.05 and touch.feet < 0.06, "%.3f m, boots %.3f m" % [touch.bench, touch.feet])
	var left: float = road.get_health() - road._heart_worn
	var per_man: Dictionary = {}
	for x in gang.shots: per_man[String(x[0])] = int(per_man.get(String(x[0]), 0)) + 1
	check(tag + "both Tommy guns are fired at him, in bursts", int(per_man.get("hammer_tommy_gold", 0)) >= 9 and int(per_man.get("hammer_tommy_a", 0)) >= 9, str(per_man))
	check(tag + "the machine guns cost him something, the coat keeps it small", road.chase_hits >= 8 and left < 2.7 and left > 1.2, "%d hits, %.2f of 3 hearts left" % [road.chase_hits, left])
	check(tag + "...a twentieth of a heart a round, shown on his hearts", absf(3.0 - left - road.chase_hits * 0.05) < 0.001 and hud[0] and absf(hud[1] - left) < 0.06, str(hud))
	check(tag + "every barrel points at him as it fires", aim[0] > 0.88, "%.2f, %s" % aim)
	check(tag + "every long gun is in its man's hand", touch.grip < 0.02, "%.3f m" % touch.grip)
	var turned: float = float(wagon.wheels[0][0].rotation.x) * float(wagon.wheels[0][1]) if not wagon.wheels.is_empty() else 0.0
	check(tag + "four wheels turn by the ground they cover", wagon.wheels.size() == 4 and wagon.s > 60.0 and absf(turned - wagon.s) < 0.1, "%.1f of %.1f m" % [turned, wagon.s])
	var quiet: bool = gang.shots.all(func(x): return x[1] <= gang.QUIET.x + 2.0 or x[1] >= gang.QUIET.y)
	var names: Dictionary = {}
	for x in gang.shots: names[x[0]] = true
	check(tag + "different men fire, with breathing room, silent past the cemetery", names.size() >= 4 and quiet and gang.shots.all(func(x): return x[2]), "%d shots, %s" % [gang.shots.size(), names.keys()])
	var said: Dictionary = house.aftermath.coat_talk.said
	var log: Array = road._hud.speech_log
	check(tag + "Lil Blunt says once that the coat held, after a bullet", said.has(Ep2CoatTalk.HELD_LINE) and log.count(Ep2CoatTalk.HELD_LINE) == 1, str(said))
	check(tag + "Jack Hammer knows the coat, once, with time to say it before the train", log.count(Ep2CoatTalk.JACK_LINE) == 1
		and float(said.get(Ep2CoatTalk.JACK_LINE, 0.0)) / AuctionRoadChamber.CHASE_RIDE_SPEED > 4.7, "%.1f m" % float(said.get(Ep2CoatTalk.JACK_LINE, 0.0)))


## Draw calls and triangles of his view, with and without the crew and the wagon.
func _cost(gang: Node3D, t: float) -> void:
	var extra: Array = gang.crew.map(func(r): return r.pair) + [gang.wagon]
	var was: Array = extra.map(func(n): return n.visible)
	var out: Array = []
	for on in [true, false]:
		for i in extra.size(): extra[i].visible = was[i] and on
		for i in 2: await RenderingServer.frame_post_draw
		out.append([int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
	for i in extra.size(): extra[i].visible = was[i]
	print("   COST %.1f s: draws %d (%d without), triangles %d (%d without)" % [t, out[0][0], out[1][0], out[0][1], out[1][1]])


## [place, radius, name] of what stands along the last stretch to the station.
func _roadside() -> Array:
	var out: Array = [[Ep2Cemetery.SIGN_AT, 0.6, "cemetery sign"], [Vector3(133.5, 0, 169.5), 0.6, "station sign"],
		[Vector3(126.5, 0, 169.0), 0.3, "lamp"], [Vector3(140.5, 0, 183.5), 0.3, "lamp"]]
	var line: PackedVector3Array = Ep2TrainStation.road_line()
	var total: float = 0.0
	for i in range(1, line.size()): total += line[i].distance_to(line[i - 1])
	var acc: float = 0.0
	for i in range(1, line.size()):
		var seg: Vector3 = line[i] - line[i - 1]
		if acc + seg.length() > total - 78.0 and acc > 40.0 and seg.length() > 0.01:
			var on: Vector3 = seg.normalized()
			out.append([line[i - 1].lerp(line[i], 0.5) + Vector3(on.z, 0, -on.x) * (Ep2TrainStation.ROAD_W * 0.5 + 0.5), 0.14, "kerb"])
		acc += seg.length()
	return out


## Share of a man's shins and boots that hangs stiff off his hips.
func _legs_on_hips(man: Ep2TownFolk) -> float:
	var stiff: float = 0.0
	var all: float = 0.0
	var sk: Skeleton3D = man.model.find_children("*", "Skeleton3D", true, false)[0]
	for mi: MeshInstance3D in man.model.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or mi.mesh == null or mi.mesh.get_aabb().size.y < 1.0:
			continue
		var arrays: Array = mi.mesh.surface_get_arrays(0)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var per: int = int(bones.size() / verts.size())
		for v in verts.size():
			if verts[v].y > 0.45: continue
			for n in per:
				var bind: int = bones[v * per + n]
				var bone: int = mi.skin.get_bind_bone(bind)
				var bone_name: String = String(mi.skin.get_bind_name(bind)) if bone < 0 else sk.get_bone_name(bone)
				all += weights[v * per + n]
				if bone_name.ends_with("Hips"): stiff += weights[v * per + n]
	return stiff / maxf(all, 1.0)


func _read_rider(r: Dictionary, touch: Dictionary) -> void:
	if not r.pair.visible or r.speed < 5.0:
		return
	touch.read += 1
	r.arm.rig.begin()
	touch.saddle = maxf(touch.saddle, r.arm.rig.at("Hips").distance_to(r.seat.on_back() * r.seat.SEAT))
	touch.grip = maxf(touch.grip, r.arm.gun.position.distance_to(r.arm.rig.at("RightHand")))


func _read_passenger(wagon, i: int, touch: Dictionary) -> void:
	var rig: Ep2ContactRig = wagon.arms[i].rig
	rig.begin()
	touch.bench = maxf(touch.bench, rig.at("Hips").distance_to(wagon.MEN[i][1]))
	# an ankle is a hand's breadth over the boards
	touch.feet = maxf(touch.feet, absf(minf(rig.at("LeftFoot").y, rig.at("RightFoot").y) - wagon.arms[i].boards - wagon.arms[i].ANKLE))
	touch.grip = maxf(touch.grip, wagon.arms[i].gun.position.distance_to(rig.at("RightHand")))


## Metres between two bodies' footprints (ellipse-free: the gap along the wider axis of their oriented boxes), negative when they overlap.
func _apart(a: Dictionary, b: Dictionary) -> float:
	var best: float = -INF
	for pair in [[a, b], [b, a]]:
		var me: Dictionary = pair[0]
		var you: Dictionary = pair[1]
		var into: Transform3D = (me.node as Node3D).global_transform.orthonormalized().affine_inverse() * (you.node as Node3D).global_transform.orthonormalized()
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for c in [Vector3(-you.half, 0, -you.back), Vector3(you.half, 0, -you.back), Vector3(you.half, 0, you.front), Vector3(-you.half, 0, you.front)]:
			var p: Vector3 = into * c
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.z))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.z))
		best = maxf(best, maxf(maxf(lo.x - me.half, -me.half - hi.x), maxf(lo.y - me.front, -me.back - hi.y)))
	return best


func _close_view() -> void:
	look_view = SubViewport.new()
	look_view.size = Vector2i(960, 540)
	look_view.world_3d = get_viewport().find_world_3d()
	look_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(look_view)
	RenderingServer.render_loop_enabled = false
	look = Camera3D.new()
	look.fov = 45.0
	look_view.add_child(look)


func _close_shot(gang, frame: int) -> void:
	look_view.get_texture().get_image().save_jpg(OUT + "close%04d_%s.jpg" % [frame, look.get_meta("who", "none")], 0.92)
	var list: Array = gang.crew.filter(func(r): return r.pair.visible).map(func(r): return [r.pair, str(r.pair.name), 4.6])
	list.append([gang.wagon.rig, "Wagon", 8.0])
	list.append([gang.wagon.rig, "WagonMen", 4.2])
	for r in gang.riders:
		if r.pair.visible: list.append([r.pair, str(r.pair.name), 4.6])
	var pick: Array = list[(frame / 6) % list.size()]
	var node: Node3D = pick[0]
	var side: float = 1.0 if (frame / 6) % 2 == 0 else -1.0
	var at: Vector3 = node.global_transform * Vector3(side * float(pick[2]) * 0.8, 2.4, float(pick[2]) * 0.7)
	look.look_at_from_position(at, node.global_transform * Vector3(0, 1.9 if pick[1] == "WagonMen" else 1.5, 0.4))
	look.set_meta("who", pick[1])
