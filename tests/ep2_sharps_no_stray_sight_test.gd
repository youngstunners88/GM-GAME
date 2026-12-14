extends Node
## H7 (FIX THE SHIT 3, founder 2026-12-12, image h4): "Remove thios from the rifle as it doesnt make sense" - a small upright blade with a
## flat piece under it, on top of the barrel just ahead of the scope. It was the original rifle's ladder rear sight: the scoped build cut
## away only what stood above 0.027 m, and its base and lowered leaf (up to 0.031 m where the barrel's top is ~0.016 m) stayed.
## tools/ep2_forge/strip_sharps_ladder.py pressed that stretch down onto the barrel's own top line; nothing else in the file changed.
## On the scoped Sharps every first-person view, Rich's case, the racks and the ridge Sharps men use (Ep2Extras.SHARPS_SCOPED):
##  - nothing on the barrel between the scope's front and the barrel band stands more than 1 mm above the barrel's top line;
##  - the scope and its mounts are where they were (their bounds unchanged), so the scope's sight line is untouched;
##  - the rifle body is otherwise the same (vertex count, bounds).
## Run: godot --headless --path . res://tests/ep2_sharps_no_stray_sight_test.tscn -> "EP2_SHARPS_NO_STRAY_SIGHT: N checks, 0 FAIL"
const Z_SPOT := Vector2(0.095, 0.205)
const CLEAN := [Vector2(0.05, 0.07), Vector2(0.21, 0.25)]
const BIN := 0.002

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _verts(n: Node3D, name: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	var m: MeshInstance3D = n.find_child(name, true, false) as MeshInstance3D
	if m == null:
		return out
	var xf: Transform3D = n.global_transform.affine_inverse() * m.global_transform
	for si in m.mesh.get_surface_count():
		for v in m.mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
			out.append(xf * v)
	return out


func _bounds(vs: PackedVector3Array) -> AABB:
	var b := AABB(vs[0], Vector3.ZERO) if vs.size() > 0 else AABB()
	for v in vs:
		b = b.expand(v)
	return b


func _ready() -> void:
	print("EP2_SHARPS_NO_STRAY_SIGHT: the scoped Sharps' barrel ahead of the scope")
	check("the scoped Sharps is in the pack", ResourceLoader.exists(Ep2Extras.SHARPS_SCOPED))
	if not ResourceLoader.exists(Ep2Extras.SHARPS_SCOPED):
		_done()
		return
	var n: Node3D = (load(Ep2Extras.SHARPS_SCOPED) as PackedScene).instantiate()
	add_child(n)
	await get_tree().process_frame
	var gun: PackedVector3Array = _verts(n, "Gun")
	# the barrel's top line across its width, from the clean barrel either side of the stretch
	var tops: Array = [{}, {}]
	for i in 2:
		for v in gun:
			if v.z > CLEAN[i].x and v.z < CLEAN[i].y and absf(v.x) < 0.034 and v.y > -0.03:
				var k: int = roundi(v.x / BIN)
				tops[i][k] = maxf(float(tops[i].get(k, -1.0)), v.y)
	var worst: float = 0.0
	var at: Vector3 = Vector3.ZERO
	for v in gun:
		if v.z > Z_SPOT.x and v.z < Z_SPOT.y and absf(v.x) < 0.034 and v.y > 0.0:
			var k: int = roundi(v.x / BIN)
			var cap: float = INF
			for d in 6:
				for kk in [k - d, k + d]:
					if tops[0].has(kk) and tops[1].has(kk) and cap == INF:
						cap = minf(float(tops[0][kk]), float(tops[1][kk]))
			if cap != INF and v.y - cap > worst:
				worst = v.y - cap
				at = v
	check("nothing ahead of the scope stands over 1 mm above the barrel's top line (the old ladder sight stood 20 mm)", worst <= 0.001,
		"%.1f mm at %s" % [worst * 1000.0, at])
	var mount: AABB = _bounds(_verts(n, "ScopeMount"))
	var tube: AABB = _bounds(_verts(n, "ScopeTube"))
	check("the scope tube is where it was (its bounds)", tube.position.is_equal_approx(Vector3(-0.043148, 0.047774, -0.138349)) or tube.position.distance_to(Vector3(-0.043148, 0.047774, -0.138349)) < 0.0005, str(tube))
	check("the scope mounts are where they were (their bounds)", mount.position.distance_to(Vector3(-0.032108, 0.011597, -0.072)) < 0.0005 and mount.end.distance_to(Vector3(0.032108, 0.111463, 0.037)) < 0.0005, str(mount))
	var b: AABB = _bounds(gun)
	check("the rifle body is otherwise the same: 9514 vertices, the same length and width", gun.size() == 9514 and absf(b.position.z + 0.45945) < 0.0005
		and absf(b.end.z - 0.749794) < 0.0005 and absf(b.size.x - 0.116868) < 0.0005, "%d %s" % [gun.size(), b])
	n.queue_free()
	await _hands_post()
	_done()


## J6 (FIX THE SHIT 4, founder 2026-12-14, image j06 "I told you to remove this shit"): the upright post he circled at the scope's front is
## not on the rifle - the rifle alone shows none - but on his GLOVES file (sharps_hands.glb, cut from his Meshy Sharps), whose own front
## sight stood 119 mm over the bore at z 0.24-0.26. tools/ep2_forge/strip_sharps_hands_post.py drops just those faces:
##  - with it the flat piece under it: shards of that model's barrel shell lying on and beside the barrel up to 40 mm;
##  - ahead of the scope's front no face of the gloves file lies over the barrel's top (its centre above 6 mm);
##  - the gloves are otherwise there (the support glove under the fore-end, the sleeve's bottom).
func _hands_post() -> void:
	check("the gloves for the Sharps are in the pack", ResourceLoader.exists(Ep2Extras.SHARPS_HANDS))
	if not ResourceLoader.exists(Ep2Extras.SHARPS_HANDS):
		return
	var h: Node3D = (load(Ep2Extras.SHARPS_HANDS) as PackedScene).instantiate()
	add_child(h)
	await get_tree().process_frame
	var worst := Vector3(0, -INF, 0)
	var over: int = 0
	var count: int = 0
	var low := INF
	var grip: int = 0
	for node in h.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		var xf: Transform3D = h.global_transform.affine_inverse() * mi.global_transform
		for si in mi.mesh.get_surface_count():
			var arr: Array = mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			count += v.size()
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(v.size()))
			for t in idx.size() / 3:
				var a: int = idx[t * 3]
				var b: int = idx[t * 3 + 1]
				var c: int = idx[t * 3 + 2]
				if a == b or b == c or a == c:
					continue                                    # a dropped face
				var centre: Vector3 = (xf * v[a] + xf * v[b] + xf * v[c]) / 3.0
				low = minf(low, centre.y)
				if centre.z > 0.15 and centre.z < 0.3 and centre.y < -0.03:
					grip += 1                                   # the support glove under the fore-end
				if centre.z > 0.1 and centre.z < 0.45:           # ahead of the scope's front (0.096)
					if centre.y > 0.006:
						over += 1
					if centre.y > worst.y:
						worst = centre
	check("J6: ahead of the scope's front no face of the gloves lies over the barrel (the Meshy front sight stood 119 mm, its shell 40 mm)",
		over == 0, "%d faces, the highest at %.1f mm %s" % [over, worst.y * 1000.0, worst])
	check("J6: the gloves are otherwise there (the support glove under the fore-end, the sleeve's bottom where it was)", grip > 300 and low < -0.43,
		"%d grip faces, low %.4f, %d vertices" % [grip, low, count])
	h.queue_free()


func _done() -> void:
	print("EP2_SHARPS_NO_STRAY_SIGHT: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
