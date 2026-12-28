extends Node
## Nothing in the town stands IN its floor: every barrel, crate, keg, lamp, trough, rail, bench and wagon of the street is dropped on the
## boards or ground drawn under it, measured off the meshes themselves.
## godot --headless --path . res://tests/ep2_props_on_floor_test.tscn   -> EP2_PROPS_ON_FLOOR: N checks, 0 failed
const SUNK := 0.03                       # m of a prop's foot that may be under the boards
const AIR := 0.07                        # m of air allowed under it
const LOOK_FROM := 1.0                   # m: a deck or step is lower than this, a table top or awning is not looked at
const KINDS := {"barrel": 5, "crate": 3, "LampPost": 5, "HitchRail": 4, "Trough": 3, "Bench": 5, "Wagon": 2, "Arm_PowderKeg": 2, "River_Crate": 1}
var checks := 0
var failures := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	failures += 0 if ok else 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])


static func kind_of(n: Node3D) -> String:
	if n.scene_file_path == Ep2GoldTown.BARREL: return "barrel"
	if n.scene_file_path == Ep2GoldTown.CRATE: return "crate"
	for k in KINDS:
		if String(n.name).contains(k): return k
	return ""


static func meshes(n: Node) -> Array:
	var out: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D: out.append(n)
	return out.filter(func(m: MeshInstance3D) -> bool: return m.mesh != null and m.is_visible_in_tree())


## World points of the prop's foot: everything within 6 cm of its lowest point.
static func foot(n: Node3D) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var low := INF
	for m in meshes(n):
		for s in m.mesh.get_surface_count():
			for v in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				var w: Vector3 = m.global_transform * v
				pts.append(w)
				low = minf(low, w.y)
	var out := PackedVector3Array()
	for p in pts:
		if p.y < low + 0.06: out.append(p)
	return out


## The highest thing drawn under `p` and lower than LOOK_FROM; the open street is 0.
func floor_at(p: Vector3, ground: Array) -> float:
	var y := 0.0
	for g in ground:
		if not (g[1] as AABB).grow(0.01).intersects_segment(Vector3(p.x, LOOK_FROM, p.z), Vector3(p.x, -0.5, p.z)): continue
		var inv: Transform3D = (g[0] as MeshInstance3D).global_transform.affine_inverse()
		var hit: Dictionary = _ray(g[2], inv * Vector3(p.x, LOOK_FROM, p.z), (inv.basis * Vector3.DOWN).normalized())
		if not hit.is_empty():
			y = maxf(y, ((g[0] as MeshInstance3D).global_transform * (hit.position as Vector3)).y)
	return y


static func _ray(faces: PackedVector3Array, from: Vector3, dir: Vector3) -> Dictionary:
	var best := {}
	var near := INF
	for i in range(0, faces.size(), 3):
		var h: Variant = Geometry3D.ray_intersects_triangle(from, dir, faces[i], faces[i + 1], faces[i + 2])
		if h != null and from.distance_to(h) < near:
			near = from.distance_to(h)
			best = {"position": h}
	return best


func _ready() -> void:
	print("EP2_PROPS_ON_FLOOR")
	var world := Node3D.new()
	add_child(world)
	Ep2GoldTown.build(world, false, false)
	await get_tree().process_frame
	var town: Node3D = world.get_node("GoldTown")
	var props: Array = []
	var ground: Array = []
	for c in town.get_children():
		if not c is Node3D: continue
		if kind_of(c) != "":
			props.append(c)
		elif String(c.name).begins_with("Bldg_") or String(c.name).contains("Porch") or String(c.name).contains("Trim"):
			for m in meshes(c):
				ground.append([m, m.global_transform * m.get_aabb(), m.mesh.get_faces()])
	var n := {}
	for p in props: n[kind_of(p)] = int(n.get(kind_of(p), 0)) + 1
	var short: Array = KINDS.keys().filter(func(k: String) -> bool: return int(n.get(k, 0)) < int(KINDS[k]))
	check("the street's furniture was all found, and the buildings it stands by", short.is_empty() and ground.size() > 10, "%s, %d building meshes" % [n, ground.size()])
	var sunk: Array = []
	var floats: Array = []
	for p in props:
		var f: PackedVector3Array = foot(p)
		var worst := -INF
		var best := INF
		for i in range(0, f.size(), maxi(1, f.size() / 24)):
			var d: float = floor_at(f[i], ground) - f[i].y      # + = under the boards
			worst = maxf(worst, d)
			best = minf(best, d)
		var at := "%s at (%.1f, %.1f) %.2f m" % [kind_of(p), p.global_position.x, p.global_position.z, worst]
		if worst > SUNK: sunk.append(at)
		if best < -AIR: floats.append("%s at (%.1f, %.1f) %.2f m" % [kind_of(p), p.global_position.x, p.global_position.z, -best])
	check("nothing is sunk into the boards it stands on", sunk.is_empty(), str(sunk))
	check("nothing hangs in the air or over the edge of a porch", floats.is_empty(), str(floats))
	print("EP2_PROPS_ON_FLOOR: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)
