extends Node
## The hidden quad and the uncovering: the hide really covers it, every piece rests on something, nothing moves before Inferno's fist has
## it, everything he moves ends on the ground clear of the quad and its road, and a retry puts it all back.
##   godot --headless --path . res://tests/ep2_quad_hide_test.tscn
const DT := 1.0 / 60.0
var _fails: int = 0


func _check(name: String, ok: bool, info: String = "") -> void:
	if not ok:
		_fails += 1
	print("  %s %s%s" % ["PASS" if ok else "FAIL", name, ("  [" + info + "]") if info != "" else ""])


## Share of the quad's surface points an eye can see past the net and its boughs.
func _seen(hide: Ep2QuadCamouflage, pts: PackedVector3Array, eye: Vector3) -> float:
	var tris: Array = []
	for mi in [hide.net_mesh, hide.bough_mesh]:
		tris.append((mi as MeshInstance3D).mesh.surface_get_arrays(0))
	var seen: int = 0
	for p in pts:
		var blocked: bool = false
		for arr in tris:
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for t in range(0, ix.size(), 3):
				if Geometry3D.segment_intersects_triangle(eye, p, v[ix[t]], v[ix[t + 1]], v[ix[t + 2]]) != null:
					blocked = true
					break
			if blocked:
				break
		if not blocked:
			seen += 1
	return float(seen) / float(pts.size())


func _quad_points(quad: Node3D, every: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	var inv: Transform3D = quad.global_transform.affine_inverse()
	for n in quad.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var v: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in range(0, v.size(), every):
			out.append(inv * mi.global_transform * v[i])
	return out


func _ready() -> void:
	var w: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(w)
	w.setup()
	w.debug_invulnerable = true
	await get_tree().process_frame
	w.set_process(false)
	w.set_physics_process(false)
	var q: Vector3 = WoodsQuadChamber.QUAD_POS
	var hide: Ep2QuadCamouflage = w.get_hide()
	_check("the quad is hidden", w.is_quad_hidden() and hide != null)
	print("-- THE HIDE")
	var body: PackedVector3Array = _quad_points(w.get_quad_node(), 400)
	for eye in [["the trail", Vector3(-6.5, 1.55, 205.0)], ["the trail's end", Vector3(-7.0, 1.55, 214.0)], ["behind it", q + Vector3(0.0, 1.55, -5.0)]]:
		var s: float = _seen(hide, body, (eye[1] as Vector3) - q)
		_check("no more than 2 %% of the quad shows from %s" % eye[0], s <= 0.02, "%.1f %% of %d points" % [s * 100.0, body.size()])
	var low: float = INF
	for p in hide.net_points():
		low = minf(low, p.y)
	_check("the net hangs to the ground", low < 0.05, "%.2f m" % low)
	for i in hide.fir_count():
		var xf: Transform3D = hide.fir_node(i).transform
		var gap: float = INF
		for k in 30:
			var on_stem: Vector3 = xf * Vector3(0.0, Ep2QuadCamouflage.FIR_LENGTH * float(k) / 29.0, 0.0)
			for p in hide.net_points():
				gap = minf(gap, on_stem.distance_to(p))
		_check("leaning fir %d: butt on the ground, stem resting on the hide" % i, absf(xf.origin.y) < 0.06 and gap < 0.30, "butt %.2f m, stem to net %.2f m" % [xf.origin.y, gap])
	var trunks: MultiMeshInstance3D = w._visuals.get_node("HideFirTrunks")
	_check("the thicket's firs are rooted", trunks.multimesh.instance_count == WoodsQuadChamber.HIDE_FIRS.size()
		and WoodsQuadChamber._young_fir(Vector2.ZERO, 5.0, 0.0)[0].origin.y <= 0.0)
	for f in WoodsQuadChamber.HIDE_FIRS:
		var clear: float = w._distance_to_trails(Vector2(q.x + f.x, q.z + f.y))
		_check("fir at (%.1f, %.1f) keeps off the road" % [f.x, f.y], clear > 2.4, "%.1f m" % clear)

	print("-- THE UNCOVERING")
	w._player_pos = Vector3(-6.0, 0.0, 210.2)
	w._bull.position = Vector3(-7.0, 0.0, 213.6)
	w._hold = 0.0
	w._advance_to(WoodsQuadChamber.Beat.REVEAL)
	var before: Array = []
	for i in hide.fir_count():
		before.append(hide.fir_node(i).transform)
	var taken: Dictionary = {}
	var grab_err: Array = []
	var held_worst: float = 0.0
	var fir_jump: float = 0.0
	var early: int = 0
	var pull_err: float = -1.0
	var haul_worst: float = 0.0
	var bull_jump: float = 0.0
	var prev_bull: Vector3 = w._bull.position
	var t: float = 0.0
	while w.get_beat_name() == "REVEAL" and t < 40.0:
		var err: float = w.net_contact_error()
		w.step(DT)
		await get_tree().process_frame
		t += DT
		bull_jump = maxf(bull_jump, w._bull.position.distance_to(prev_bull))
		prev_bull = w._bull.position
		for i in hide.fir_count():
			var xf: Transform3D = hide.fir_node(i).transform
			var grip: Vector3 = xf * Vector3(0.0, Ep2QuadCamouflage.FIR_GRIP, 0.0)
			fir_jump = maxf(fir_jump, grip.distance_to((before[i] as Transform3D) * Vector3(0.0, Ep2QuadCamouflage.FIR_GRIP, 0.0)))
			if hide.fir_state(i) == Ep2QuadCamouflage.Fir.LEANING and not xf.is_equal_approx(before[i]):
				early += 1
			if hide.fir_state(i) == Ep2QuadCamouflage.Fir.HELD:
				if not taken.has(i):
					taken[i] = t
					grab_err.append(err)
				held_worst = maxf(held_worst, (grip + q).distance_to(Ep2BullHero.final_grip_world(w._bull)))
			before[i] = xf
		if hide.net_time > 0.0 and pull_err < 0.0:
			pull_err = err
		if w._hand == WoodsQuadChamber.Hand.NET_PULL and w._reveal_t > 0.5:
			haul_worst = maxf(haul_worst, w.net_contact_error())
	_check("he takes both firs, each only once his fist is on the stem", taken.size() == hide.fir_count() and early == 0
		and grab_err.max() <= 0.10, "fist to stem %s m" % str(grab_err))
	_check("a held fir stays in his fist", held_worst < 0.12, "%.3f m" % held_worst)
	_check("no fir jumps", fir_jump < 0.20, "%.2f m in one frame" % fir_jump)
	_check("the net comes only once his fist is on it", pull_err >= 0.0 and pull_err <= 0.10, "%.3f m" % pull_err)
	_check("...and his fist stays with it as he backs off", haul_worst < 0.30, "worst %.2f m" % haul_worst)
	_check("he walks, he does not slide in jumps", bull_jump < 0.06, "%.3f m in one frame" % bull_jump)
	_check("the quad is uncovered in good time", w.get_beat_name() != "REVEAL" and not w.is_quad_hidden(), "%.1f s" % t)

	print("-- WHAT IS LEFT")
	while not hide.net_done() and w.get_beat_name() == "MOUNT":
		w.step(DT)
	_check("the net has settled before they ride", hide.net_done() and w.get_beat_name() == "MOUNT")
	var at_quad: int = 0
	var top: float = 0.0
	var road: float = INF
	for p in hide.net_points():
		top = maxf(top, p.y)
		road = minf(road, w._distance_to_trails(Vector2(q.x + p.x, q.z + p.z)))
		if absf(p.x) < 1.25 and absf(p.z) < 2.0:
			at_quad += 1
	_check("the net lies in a heap on the ground, clear of the quad", hide.net_mesh.is_visible_in_tree() and at_quad == 0 and top < 0.95, "%d points on the quad, top %.2f m" % [at_quad, top])
	_check("...and out of the quad's wheel tracks", road > 1.15, "%.1f m from its middle" % road)
	for i in hide.fir_count():
		var xf: Transform3D = hide.fir_node(i).transform
		var clear: float = INF
		for k in 12:
			var s: Vector3 = xf * Vector3(0.0, Ep2QuadCamouflage.FIR_LENGTH * float(k) / 11.0, 0.0)
			clear = minf(clear, w._distance_to_trails(Vector2(q.x + s.x, q.z + s.z)))
		_check("fir %d lies on the ground beside the road" % i, hide.fir_state(i) == Ep2QuadCamouflage.Fir.DOWN and xf.origin.y < 0.1
			and (xf * Vector3(0.0, Ep2QuadCamouflage.FIR_LENGTH, 0.0)).y < 0.75 and clear > 1.6, "top %.2f m up, %.1f m from the road's middle" % [(xf * Vector3(0.0, Ep2QuadCamouflage.FIR_LENGTH, 0.0)).y, clear])

	print("-- RETRY")
	w._retry_from_surface()
	_check("a retry hides it again", w.is_quad_hidden() and hide.net_time == 0.0 and hide.fir_state(0) == Ep2QuadCamouflage.Fir.LEANING
		and hide.fir_state(1) == Ep2QuadCamouflage.Fir.LEANING and hide.net_points()[0].is_equal_approx(hide.bake.point(0, 0)))
	print("QUAD HIDE: %s" % ("ALL PASS" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)
