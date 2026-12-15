extends Node3D
## New Fixes C1 (founder 2026-11-29, images 07-09, "the roof of Rich and Utah still hasn't been fixed"): every town building's roof is
## closed. A ray audit on the real streamed GLBs: from points inside each building (2.2 m up, centre and four quarter points), a fan of
## rays (elevation 25-85 degrees, every 15 degrees round) must all hit the building's own geometry - a gable, the roof, a ceiling, a
## wall, glass - and none reach the sky. Before the fix the kit's gable ends were open (no end walls under the pitched roof) and the
## Armory's right roof slab was mirrored (a lean-to, open along its whole side). A second check, from above: each roof falls from the
## ridge to both eaves.
## New Fixes C2 (image09, "windows look boarded shut"): every window pane of every kit building has curtains behind it (a "Curtain"
## surface within 0.35 m inside the glass), so no pane reads as a blank board; and in the real furnished town no fitting (the General
## store's wall of goods, the assay shelves, a bar's back shelf) stands right behind a pane - its plank back read as a board.
const KIT := "res://src/episode2/extras/town/town_kit2.glb"
const ARMORY := "res://src/episode2/extras/armory/armory2.glb"
## Storeys built as separate kit pieces that stand in the same frame as their building (J4: the Grand Hotel upper floor).
const STOREYS := {"Bldg_F": ["GHotel_Upper"]}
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
		var parts: Array = [src]
		for extra in STOREYS.get(piece, []):              # a storey built as its own kit piece (the Grand Hotel's upper floor)
			var ex: Node3D = kit.find_child(str(extra), true, false) as Node3D
			if ex != null:
				parts.append(ex)
		for part in parts:
			for mi in (part as Node3D).find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				var faces: PackedVector3Array = m.mesh.get_faces()
				var xf: Transform3D = (part as Node3D).global_transform.affine_inverse() * m.global_transform if (part as Node3D).is_inside_tree() else _rel(part, m)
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
	_test_windows(kit)
	kit.free()
	arm.free()
	if not Array(OS.get_cmdline_user_args()).any(func(x): return String(x).begins_with("kit=")):
		_test_fittings_behind_glass()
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


## C2: each GlassDay pane (Ep2TownGlass._split_panes) has Curtain geometry right behind it, in every kit building.
func _test_windows(kit: Node3D) -> void:
	for piece in PIECES:
		if piece == "Bldg_Armory2":
			continue                                           # the two-storey Armory has its own glass and racks behind it
		var src: Node3D = kit.find_child(piece, true, false) as Node3D
		if src == null:
			continue
		var panes: Array = []
		var curtains: Array = []
		for mi in src.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			var xf: Transform3D = _rel(src, m)
			for si in m.mesh.get_surface_count():
				var mat: Material = m.mesh.surface_get_material(si)
				var nm: String = String(mat.resource_name).get_slice(".", 0) if mat != null else ""
				if nm == "GlassDay":
					for pn in Ep2TownGlass._split_panes(m.mesh, si):
						var bb: AABB = pn["aabb"]
						if bb.size.y < 0.6:
							continue                           # a door's transom or fan-light, not a window
						panes.append(xf * bb.get_center())
				elif nm == "Curtain":
					var arr: Array = m.mesh.surface_get_arrays(si)
					for v in arr[Mesh.ARRAY_VERTEX]:
						curtains.append(xf * v)
		var blank: int = 0
		for c in panes:
			var near: bool = false
			for v in curtains:
				if (v as Vector3).distance_to(c) < 0.85:          # a window is 0.95 x 1.45 m; the next one is 1.7+ m away
					near = true
					break
			if not near:
				blank += 1
		check("%s: every window has curtains behind the glass (no blank board)" % piece, panes.size() > 0 and blank == 0,
			"%d of %d panes blank" % [blank, panes.size()])


## C2: in the real town (Ep2GoldTown._furnish), no furnished fitting stands within 0.5 m behind any window pane of its building.
func _test_fittings_behind_glass() -> void:
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	town.set_process(false)
	var vis: Node = town.find_child("Visuals", true, false)
	for e in Ep2GoldTown.LAYOUT:
		var piece: String = str(e[0])
		if not Ep2GoldTown.FOOTPRINT.has(piece):
			continue
		var bnode: Node3D = null
		var fittings: Array = []
		for n in vis.find_children("*", "Node3D", true, false):
			var nm := String(n.name)
			if nm == piece and bnode == null:
				bnode = n as Node3D
			elif nm.ends_with("_" + piece) and not nm.begins_with("Bldg"):
				var bb := AABB()
				var first := true
				for mi in (n as Node).find_children("*", "MeshInstance3D", true, false):
					var a: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
					bb = a if first else bb.merge(a)
					first = false
				if not first:
					fittings.append([nm, bb])
		if bnode == null or fittings.is_empty():
			continue
		var d: float = float(Ep2GoldTown.FOOTPRINT[piece][1])
		var centre: Vector3 = Ep2GoldTown.local_to_world(piece, Vector3(0.0, 0.0, -d * 0.5))
		var hidden: Array = []
		var n_panes: int = 0
		var cur_tris: Array = []                              # the building's curtain triangles (world): a drawn curtain hides the fitting
		for mi in bnode.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for si in m.mesh.get_surface_count():
				var mat: Material = m.get_active_material(si)
				if mat == null or String(mat.resource_name) != "Curtain":
					continue
				var arr: Array = m.mesh.surface_get_arrays(si)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				for k in range(0, ix.size(), 3):
					cur_tris.append([m.global_transform * vs[ix[k]], m.global_transform * vs[ix[k + 1]], m.global_transform * vs[ix[k + 2]]])
		for mi in bnode.find_children("*", "MeshInstance3D", true, false):
			var m := mi as MeshInstance3D
			for si in m.mesh.get_surface_count():
				var mat: Material = m.get_active_material(si)
				if mat == null or String(mat.resource_name) != "GlassDay":
					continue
				for pn in Ep2TownGlass._split_panes(m.mesh, si):
					var bb: AABB = pn["aabb"]
					if bb.size.y < 0.6:
						continue
					n_panes += 1
					var c: Vector3 = m.global_transform * bb.get_center()
					var to_c: Vector3 = Vector3(centre.x - c.x, 0.0, centre.z - c.z)
					var inward: Vector3 = Vector3(signf(to_c.x), 0.0, 0.0) if absf(to_c.x) > absf(to_c.z) else Vector3(0.0, 0.0, signf(to_c.z))
					var behind: Vector3 = c + inward * 0.5
					var inv: Transform3D = Ep2GoldTown.building_xform(e).affine_inverse()
					var lc: Vector3 = inv * c
					var curtained: bool = false
					for t in cur_tris:
						if Geometry3D.segment_intersects_triangle(c, behind, t[0], t[1], t[2]) != null:
							curtained = true
							break
					for f in fittings:
						if not curtained and (f[1] as AABB).grow(0.05).has_point(behind):
							hidden.append("%s@local(%.2f,%.2f,%.2f)" % [f[0], lc.x, lc.y, lc.z])
		# ...and no fitting pokes out through its own walls (Gen_Shelves stood 2 cm proud of the General store's back wall: its plank
		# back WAS the outside of the wall - the red "boarded" panel in image09)
		var w: float = float(Ep2GoldTown.FOOTPRINT[piece][0])
		var inv2: Transform3D = Ep2GoldTown.building_xform(e).affine_inverse()
		var proud: Array = []
		for f in fittings:
			var fb: AABB = f[1]
			for i in 8:
				var lp: Vector3 = inv2 * fb.get_endpoint(i)
				if absf(lp.x) > w * 0.5 - 0.02 or lp.z < -d + 0.02:
					proud.append("%s local(%.2f,%.2f)" % [f[0], lp.x, lp.z])
					break
		check("%s: every fitting stays inside its walls (none pokes through to the outside)" % piece, proud.is_empty(), ", ".join(proud))
		check("%s: no fitting shows right behind a window (its back reads as a board) unless the curtains are drawn" % piece, hidden.is_empty(),
			"%d of %d panes: %s" % [hidden.size(), n_panes, ", ".join(hidden.slice(0, 4))])
	town.free()
