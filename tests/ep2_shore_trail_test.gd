extends Node
## New Fixes C6 (founder 2026-11-29, images 15-16, asked "many times"): the objective says "Follow the shore trail to the river overlook"
## and now there is a trail to follow. In the real lake room: a worn path is drawn from beside Logan to the top of the overlook path
## (LogansLakeChamber.WALK_ON_Z), unbroken, on the ground's own height (never under it, never floating), inside the walkable corridor,
## ending at the overlook, a trodden-earth colour distinct from the grass, and edged with stones. Before the fix the only "trail" was the
## terrain shader's dark band down the corridor: lost in the trees' shade at the trail head (image15) and a muddy rut on the climb
## (image16) - nothing a player reads as a path.
const LAKE := preload("res://src/episode2/chamber/logans_lake.tscn")
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 SHORE TRAIL (C6)")
	var lake: Node = LAKE.instantiate()
	add_child(lake)
	lake.set_physics_process(false)
	if lake.has_method("setup"):
		lake.setup(0, [], 0)
	lake.set_process(false)
	var trail: MeshInstance3D = lake.find_child("ShoreTrail", true, false) as MeshInstance3D
	check("the shore trail is drawn in the lake room", trail != null and trail.is_visible_in_tree())
	if trail == null:
		_done(lake)
		return
	var verts: PackedVector3Array = trail.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var zmin: float = INF
	var zmax: float = -INF
	var worst_y: float = 0.0
	var outside: int = 0
	var rows: Dictionary = {}
	for v in verts:
		var w: Vector3 = trail.global_transform * v
		zmin = minf(zmin, w.z)
		zmax = maxf(zmax, w.z)
		worst_y = maxf(worst_y, absf(w.y - (Ep2LakeLandform.path_height(w.z) + Ep2LakeShorePath.LIFT)))
		if w.x < -14.0 or w.x > -0.5:
			outside += 1
		rows[int(round(w.z))] = true
	check("it runs from beside Logan to the top of the overlook path", zmin <= LogansLakeChamber.LOGAN_MARK.z - 8.0 and zmax >= LogansLakeChamber.WALK_ON_Z,
		"z %.1f .. %.1f (Logan z %.1f, overlook top z %.1f)" % [zmin, zmax, LogansLakeChamber.LOGAN_MARK.z, LogansLakeChamber.WALK_ON_Z])
	var gaps: int = 0
	for z in range(int(ceil(zmin)), int(floor(zmax))):
		if not rows.has(z) and not rows.has(z + 1):
			gaps += 1
	check("...unbroken, a row every metre", gaps == 0, "%d gaps" % gaps)
	check("...on the ground's own height up the climb (never buried, never floating)", worst_y < 0.01, "worst %.3f m" % worst_y)
	check("...inside the walkable corridor (x -14 .. -0.5)", outside == 0, "%d vertices outside" % outside)
	var end := Vector2(Ep2LakeShorePath.center_x(LogansLakeChamber.OVERLOOK.z), LogansLakeChamber.OVERLOOK.z)
	check("...ending on the overlook", end.distance_to(Vector2(LogansLakeChamber.OVERLOOK.x, LogansLakeChamber.OVERLOOK.z)) < 1.0,
		"centre at the overlook %s vs %s" % [end, Vector2(LogansLakeChamber.OVERLOOK.x, LogansLakeChamber.OVERLOOK.z)])
	var mat := trail.material_override as StandardMaterial3D
	var c: Color = mat.albedo_color if mat != null else Color.WHITE
	check("it reads as trodden earth: a warm earth tint (r > g > b) on the lake's earth texture, not a grey or green strip",
		mat != null and mat.albedo_texture != null and c.r > c.g + 0.08 and c.g > c.b + 0.08, "tint %s" % c)
	var stones: MultiMeshInstance3D = lake.find_child("ShoreTrailStones", true, false) as MultiMeshInstance3D
	check("its verges are edged with stones", stones != null and stones.multimesh.instance_count >= 40,
		"%d stones" % (stones.multimesh.instance_count if stones else 0))
	_done(lake)


func _done(lake: Node) -> void:
	lake.free()
	print("EP2_SHORE_TRAIL: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)
