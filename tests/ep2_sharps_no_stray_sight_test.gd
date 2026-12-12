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
	_done()


func _done() -> void:
	print("EP2_SHARPS_NO_STRAY_SIGHT: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
