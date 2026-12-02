extends Node3D
## New Fixes C1 (founder 2026-11-29, images 07-09, "the roof of Rich and Utah still hasn't been fixed"): every town building's roof is
## closed. A ray audit on the real streamed GLBs: from points inside each building (2.2 m up, centre and four quarter points), a fan of
## rays (elevation 25-85 degrees, every 15 degrees round) must all hit the building's own geometry - a gable, the roof, a ceiling, a
## wall, glass - and none reach the sky. Before the fix the kit's gable ends were open (no end walls under the pitched roof) and the
## Armory's right roof slab was mirrored (a lean-to, open along its whole side). A second check, from above: each roof falls from the
## ridge to both eaves.
const KIT := "res://src/episode2/extras/town/town_kit2.glb"
const ARMORY := "res://src/episode2/extras/armory/armory2.glb"
const PIECES := ["Bldg_Certificates", "Bldg_Saloon", "Bldg_Treasury", "Bldg_A", "Bldg_B", "Bldg_C", "Bldg_D", "Bldg_E", "Bldg_F", "Church",
	"Bldg_Armory", "Bldg_Armory2"]
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 TOWN ROOFS (C1 ray audit)")
	var kit: Node3D = (load(KIT) as PackedScene).instantiate() as Node3D
	var arm: Node3D = (load(ARMORY) as PackedScene).instantiate() as Node3D
	# kit=<file.glb> / armory=<file.glb>: audit a GLB straight from disk (proving the gate fails on the old kits)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kit="):
			kit.free()
			kit = _from_file(a.substr(4))
		elif a.begins_with("armory="):
			arm.free()
			arm = _from_file(a.substr(7))
	var slot := 0
	var placed: Dictionary = {}
	for piece in PIECES:
		var src: Node3D = (arm if piece == "Bldg_Armory2" else kit).find_child(piece, true, false) as Node3D
		if src == null:
			check("%s is in its GLB" % piece, false)
			continue
		var at := Vector3(slot * 60.0, 0.0, 0.0)               # each building alone, 60 m apart, so a ray can only meet its own walls
		slot += 1
		var body := StaticBody3D.new()
		body.position = at
		add_child(body)
		for mi in src.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var faces: PackedVector3Array = m.mesh.get_faces()
			var xf: Transform3D = src.global_transform.affine_inverse() * m.global_transform if src.is_inside_tree() else _rel(src, m)
			var world := PackedVector3Array()
			for f in faces:
				world.append(xf * f)
			var shape := ConcavePolygonShape3D.new()
			shape.backface_collision = true
			shape.set_faces(world)
			var cs := CollisionShape3D.new()
			cs.shape = shape
			body.add_child(cs)
		placed[piece] = at
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space := get_world_3d().direct_space_state
	for piece in placed:
		var fp: Array = Ep2GoldTown.FOOTPRINT[piece]
		var w: float = float(fp[0])
		var d: float = float(fp[1])
		var at: Vector3 = placed[piece]
		var escaped: int = 0
		var rays: int = 0
		var first := ""
		for p in [Vector2(0.0, -d * 0.5), Vector2(-w * 0.25, -d * 0.3), Vector2(w * 0.25, -d * 0.3), Vector2(-w * 0.25, -d * 0.7), Vector2(w * 0.25, -d * 0.7)]:
			var o: Vector3 = at + Vector3(p.x, 2.2, p.y)
			for el in range(25, 90, 15):
				for az in range(0, 360, 15):
					var e: float = deg_to_rad(float(el))
					var a: float = deg_to_rad(float(az))
					var dir := Vector3(cos(e) * sin(a), sin(e), cos(e) * cos(a))
					var q := PhysicsRayQueryParameters3D.create(o, o + dir * 40.0)
					q.hit_back_faces = true
					rays += 1
					if space.intersect_ray(q).is_empty():
						escaped += 1
						if first == "":
							first = "first from local (%.1f, 2.2, %.1f) el %d az %d" % [p.x, p.y, el, az]
		check("%s: no sky through the roof or the gables" % piece, escaped == 0, "%d/%d rays escaped %s" % [escaped, rays, first])
		# from above, at mid-depth: the roof is a gable that falls from the ridge to BOTH eaves (the Armory's right slab was mirrored:
		# a lean-to rising to its right eave, open to the sky along that side)
		var hy: Array = []
		for fx in [-0.45, -0.25, 0.0, 0.25, 0.45]:
			var top: Vector3 = at + Vector3(fx * w, 40.0, -d * 0.5)
			var q := PhysicsRayQueryParameters3D.create(top, top + Vector3.DOWN * 45.0)
			q.hit_back_faces = true
			var hit: Dictionary = space.intersect_ray(q)
			hy.append(float(hit["position"].y) if not hit.is_empty() else -1.0)
		var falls: bool = hy[2] > hy[1] + 0.2 and hy[1] > hy[0] + 0.2 and hy[2] > hy[3] + 0.2 and hy[3] > hy[4] + 0.2
		check("%s: the roof falls from the ridge to both eaves" % piece, falls, "heights %s" % str(hy.map(func(v): return snappedf(v, 0.01))))
	kit.free()
	arm.free()
	print("TOWN_ROOFS: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


## The mesh's transform relative to the piece, when the GLB scene is not in the tree (walk the parents).
func _rel(root: Node3D, n: Node3D) -> Transform3D:
	var t := Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != root:
		if cur is Node3D:
			t = (cur as Node3D).transform * t
		cur = cur.get_parent()
	return t


func _from_file(path: String) -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_file(path, state)
	return doc.generate_scene(state) as Node3D
