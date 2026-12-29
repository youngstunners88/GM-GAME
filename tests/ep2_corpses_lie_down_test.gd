extends Node
## J9 gate (founder 2026-12-14, FIX THE SHIT 4, a repeat): "I told you that the dead cunts must not be floating. They must have blood on
## them and they must be level with the ground!!!" (image j09_floating_corpse_ridge.png: one of Hammer's ridge riflemen, shot, with a boot
## and his held-out hands a metre in the air at the end of the ridge road). Skill: ep2-corpses-lie-down.
## Every shot ridge man, in the real Day-88 room, measured on his own mesh against the ridge skin he lies on (RiverCoverChamber.ground_at,
## the drawn triangles):
##  - his lowest point is within 3 cm of the ground; nothing of him stands more than 45 cm off it (the statue's stride and hands);
##  - the ground under his WHOLE length is touched (each quarter of the body has a point within 12 cm): no head out over the cliff;
##  - he lies with the slope under him (within 10 degrees);
##  - a blood pool under him and a stain on him; 30 s later he is still there, unmoved.
## Plus the hard cases: a man shot on the lip with his back to the river (his fall line is out over the cliff), and a man who dies in the
## air above sloping ground (he drops to it and lies along the slope). Mutation: skip the settle (Ep2TownFolk._lay_out) -> FAIL.
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")
const DT := 1.0 / 30.0
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	await _test_ridge_men()
	await _test_mid_air_on_a_slope()
	print("EP2_CORPSES_LIE_DOWN: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)


func _room() -> RiverCoverChamber:
	var c: RiverCoverChamber = RIVER.instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.debug_no_ranged = true
	c.bind_armory(Ep2ArmoryState.post_hideout())
	c.setup(0, [], 0)
	return c


## Every visible vertex of his body (sampled), in world space.
func _body_points(f: Ep2TownFolk) -> PackedVector3Array:
	var out := PackedVector3Array()
	for node in f.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh == null or not mi.is_visible_in_tree() or String(mi.name).begins_with("Blood") or not (mi.mesh is ArrayMesh):
			continue
		var xf: Transform3D = mi.global_transform
		for si in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(si)
			if arr.is_empty():
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			for i in range(0, v.size(), 5):
				out.append(xf * v[i])
	return out


## Measures a dead man lying on `ground` (world point -> height). Returns a dictionary of the numbers the checks read.
func _measure(f: Ep2TownFolk, ground: Callable) -> Dictionary:
	var pts: PackedVector3Array = _body_points(f)
	if pts.is_empty():
		return {}
	var head: Vector3 = f.model.global_basis.y.normalized()           # the model's up is the body's feet->head line
	var feet: Vector3 = f.global_position
	var low: float = INF
	var top: float = -INF
	var bins: Array = [INF, INF, INF, INF]
	var length: float = 0.0
	for p in pts:
		length = maxf(length, (p - feet).dot(head))
	for p in pts:
		var g: float = float(ground.call(p))
		if is_nan(g):
			continue
		var gap: float = p.y - g
		low = minf(low, gap)
		top = maxf(top, gap)
		var q: int = clampi(int(4.0 * (p - feet).dot(head) / maxf(length, 0.01)), 0, 3)
		bins[q] = minf(float(bins[q]), gap)
	var flat_head := Vector3(head.x, 0.0, head.z).normalized()
	var g0: float = float(ground.call(feet))
	var g1: float = float(ground.call(feet + flat_head * length * 0.9))
	var slope: float = rad_to_deg(atan2(g1 - g0, length * 0.9))
	var body: float = rad_to_deg(asin(clampf(head.y, -1.0, 1.0)))
	return {"low": low, "top": top, "bins": bins, "tilt": absf(body - slope), "len": length}


func _lies_down(label: String, f: Ep2TownFolk, ground: Callable) -> void:
	if f.has_clips():                                       # rigged, shot on his belly: his bones tell how he lies
		f.anim_player().advance(1.0)
		var skel: Skeleton3D = f.model.find_children("*", "Skeleton3D", true, false)[0]
		var high: float = -INF
		var low: float = INF
		for b in skel.get_bone_count():
			var at: Vector3 = (skel.global_transform * skel.get_bone_global_pose(b)).origin
			high = maxf(high, at.y - float(ground.call(at)))
			low = minf(low, at.y - float(ground.call(at)))
		check(label + ": he lies on his belly on the ground, no bone over 45 cm or under it", high <= 0.45 and low >= -0.08, "%.2f .. %.2f m" % [low, high])
		check(label + ": a pool of blood under him and a stain on him",
			f.find_child("BloodPool", true, false) != null and f.find_child("BloodStain", true, false) != null)
		return
	var m: Dictionary = _measure(f, ground)
	if m.is_empty():
		check(label + ": his body can be measured", false)
		return
	var worst_bin: float = -INF
	for b in m["bins"]:
		worst_bin = maxf(worst_bin, float(b))
	check(label + ": his lowest point is on the ground (<= 3 cm)", absf(float(m["low"])) <= 0.03, "%.3f m" % float(m["low"]))
	check(label + ": nothing of him stands in the air (<= 45 cm)", float(m["top"]) <= 0.45, "top %.2f m" % float(m["top"]))
	check(label + ": the ground under his whole length (each quarter <= 12 cm)", worst_bin <= 0.12, str((m["bins"] as Array).map(func(x): return snappedf(float(x), 0.01))))
	check(label + ": he lies with the slope (<= 10 deg)", float(m["tilt"]) <= 10.0, "%.1f deg" % float(m["tilt"]))
	check(label + ": a pool of blood under him and a stain on him",
		f.find_child("BloodPool", true, false) != null and f.find_child("BloodStain", true, false) != null)


func _test_ridge_men() -> void:
	print("J9: Hammer's ridge riflemen, shot")
	var c: RiverCoverChamber = _room()
	await get_tree().process_frame
	var ws: Array = c.get_watchers()
	check("the ridge has its riflemen", ws.size() >= 3, "%d" % ws.size())
	var ground := func(p: Vector3) -> float: return c.ground_at(c._visuals.to_local(p)) if c._visuals.is_inside_tree() else c.ground_at(p)
	# the hard case first: the man on the lip with his back to the river - his fall line goes out over the cliff
	var w0: Dictionary = ws[0]
	var f0: Ep2TownFolk = w0["folk"]
	var river: Vector3 = w0["river"]
	var near: Array = c.ridge_nearest(f0.position)
	f0.place((near[0] as Vector3) + river * (RiverCoverChamber.RIDGE_HALF + 0.2))
	f0.face_yaw(atan2(-river.x, -river.z))
	f0.rotation.y = f0.facing
	for w in ws:
		c.damage_watcher(w, false)
	for i in int(2.0 / DT):
		c._step_watchers(DT)
	await get_tree().process_frame
	var before: Array = []
	for w in ws:
		var f: Ep2TownFolk = w["folk"]
		_lies_down("%s%s" % [w["id"], " (on the lip, back to the river)" if w == w0 else ""], f, ground)
		before.append(f.global_transform)
	for i in int(30.0 / DT):
		c._step_watchers(DT)
	var still: bool = true
	for i in ws.size():
		var f: Ep2TownFolk = ws[i]["folk"]
		if not is_instance_valid(f) or not f.is_visible_in_tree() or f.global_position.distance_to((before[i] as Transform3D).origin) > 0.01:
			still = false
	check("30 s later every body is still there, unmoved", still)
	c.queue_free()
	await get_tree().process_frame


func _test_mid_air_on_a_slope() -> void:
	print("J9: a man who dies in the air above sloping ground")
	var root := Node3D.new()
	add_child(root)
	var f := Ep2TownFolk.new()
	root.add_child(f)
	f.setup(Ep2HammerLoadout.RIFLEMAN_MODEL, 1.85, Color(0.22, 0.16, 0.11), false)
	var slope := func(p: Vector3) -> float: return 1.0 + tan(deg_to_rad(12.0)) * p.z
	f.use_height = true
	f.corpse_ground_fn = slope
	f.place(Vector3(0.0, 3.2, 0.0))                  # a saddle, a ledge: 2.2 m above the ground under him
	f.face_yaw(PI)                                   # facing down the slope: he falls back, up it
	f.rotation.y = f.facing
	f.fall_dead()
	for i in int(3.0 / DT):
		f.step(DT)
	await get_tree().process_frame
	_lies_down("the man shot in the air", f, slope)
	root.queue_free()
	await get_tree().process_frame
