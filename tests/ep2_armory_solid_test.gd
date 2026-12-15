extends Node3D
## Extra to FIX THE SHIT 4 (founder 2026-12-14): "Rich and Utah's weapons in the armory are looking transparent".
##
## Cause (measured): rack_guns.glb cut the founder's guns with the UV seams split, so cracks opened along every seam (the Winchester went
## from 12 open edges to 5374), and the guns wore their Tripo materials with back faces culled - through each crack the camera saw the
## green felt behind. Rich's Sharps (case and hands) is an open shell with the same culling. This gate, in the real town build:
##  1. every opaque surface of every Armory gun (racks, cases, counter, gallery) is drawn double-sided;
##  2. the cut guns stay closed (open edges per piece, the founder model's own few left);
##  3. a ray audit from the player's eye across the back racks (ep2-solid-models): no ray meets the back of a culled face first, i.e. no
##     ray looks through a gun;
##  4. Rich's Sharps and the Armory showcase are solid the same way.
var failures := 0
var passes := 0
const RACKS := "res://src/episode2/actors/ep2_armory_racks.gd"
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")
const CLOSED := ["winchester", "coach", "tommy", "mp18", "borchardt", "remington", "rem75", "bergmann", "longbow"]


func check(label: String, ok: bool, detail: String = "") -> void:
	if ok:
		passes += 1
		print("  [PASS] ", label)
	else:
		failures += 1
		print("  [FAIL] ", label, "  ", detail)


func _culled(m: Material) -> bool:
	var bm := m as BaseMaterial3D
	return bm != null and bm.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and bm.cull_mode != BaseMaterial3D.CULL_DISABLED


func _culled_surfaces(root: Node) -> Array:
	var bad: Array = []
	var list: Array = root.find_children("*", "MeshInstance3D", true, false)
	if root is MeshInstance3D:
		list.append(root)
	for n in list:
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for si in mi.mesh.get_surface_count():
			if _culled(mi.get_active_material(si)):
				bad.append("%s/%d" % [mi.name, si])
	return bad


func _open_edges(mesh: Mesh) -> int:
	var edges := {}
	for si in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(si)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if ix.is_empty():
			ix = PackedInt32Array(range(vs.size()))
		for k in range(0, ix.size(), 3):
			for e in 3:
				var a: Vector3 = vs[ix[k + e]].snapped(Vector3.ONE * 1e-4)
				var b: Vector3 = vs[ix[k + (e + 1) % 3]].snapped(Vector3.ONE * 1e-4)
				var key: String = str(a) + str(b) if str(a) < str(b) else str(b) + str(a)
				edges[key] = int(edges.get(key, 0)) + 1
	var open := 0
	for v in edges.values():
		if int(v) == 1:
			open += 1
	return open


## Rays from `eye` through a grid over the gun's box: [rays that met the gun, rays whose first hit is the back of a culled face].
func _ray_audit(eye: Vector3, mi: MeshInstance3D) -> Array:
	var xf: Transform3D = mi.global_transform
	var tris: Array = []
	for si in mi.mesh.get_surface_count():
		var culled: bool = _culled(mi.get_active_material(si))
		var arr: Array = mi.mesh.surface_get_arrays(si)
		var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		if ix.is_empty():
			ix = PackedInt32Array(range(vs.size()))
		for k in range(0, ix.size(), 3):
			tris.append([xf * vs[ix[k]], xf * vs[ix[k + 1]], xf * vs[ix[k + 2]], culled])
	var bb: AABB = xf * mi.get_aabb()
	var met := 0
	var through := 0
	for gx in 7:
		for gy in 9:
			for gz in 3:
				var p: Vector3 = bb.position + bb.size * Vector3((gx + 0.5) / 7.0, (gy + 0.5) / 9.0, (gz + 0.5) / 3.0)
				var dir: Vector3 = (p - eye).normalized()
				var best := INF
				var back := false
				var cul := false
				for t in tris:
					var hit: Variant = Geometry3D.ray_intersects_triangle(eye, dir, t[0], t[1], t[2])
					if hit == null:
						continue
					var d: float = eye.distance_to(hit)
					if d < best:
						best = d
						var nrm: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
						back = nrm.dot(dir) < 0.0            # Godot's front faces wind clockwise: (b-a)x(c-a) points INTO the surface
						cul = t[3]
				if best < INF:
					met += 1
					if back and cul:
						through += 1
	return [met, through]


func _ready() -> void:
	print("EP2_ARMORY_SOLID: Rich & Utah's Armory guns read solid")
	var racks: Script = load(RACKS)
	var world := Node3D.new()
	add_child(world)
	Ep2GoldTown.build(world, true)
	await get_tree().process_frame
	var holder: Node3D = world.find_child("Arm2_Guns_Bldg_Armory", true, false) as Node3D
	check("the Armory racks carry the founder's guns", holder != null and holder.get_child_count() > 40,
		"holder %s" % ("missing" if holder == null else str(holder.get_child_count())))
	if holder == null:
		_end()
		return
	var bad: Array = _culled_surfaces(holder)
	check("every opaque surface of every Armory gun is drawn from both sides (no culled back faces)", bad.is_empty(),
		"%d culled surfaces, e.g. %s" % [bad.size(), ", ".join(bad.slice(0, 4))])
	var seen := {}
	var leaky: Array = []
	for g in holder.get_children():
		var mi := g as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		var parts: PackedStringArray = String(mi.name).split("_")
		var key: String = parts[1] + "_" + parts[2] if parts.size() > 2 else String(mi.name)
		if seen.has(key) or parts.size() < 3 or not (parts[2] in CLOSED):
			continue
		seen[key] = _open_edges(mi.mesh)
		if int(seen[key]) > 200:
			leaky.append("%s %d" % [key, seen[key]])
	check("the cut guns stay closed - no cracks along their seams (open edges per piece <= 200)", not seen.is_empty() and leaky.is_empty(),
		"cracked: %s" % ", ".join(leaky))
	print("    open edges: ", seen)
	# the player's eye at the back racks (armory_real_guns_shot c4 / d1)
	var xf: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Armory"))
	var met := 0
	var through := 0
	var guns := 0
	for eye_l in [Vector3(-0.4, 1.2, -9.6), Vector3(1.6, 1.65, -9.0)]:
		var eye: Vector3 = xf * eye_l
		for g in holder.get_children():
			var mi := g as MeshInstance3D
			if mi == null or not String(mi.name).begins_with("Gun_Rack_") or mi.global_position.distance_to(eye) > 3.2:
				continue
			var r: Array = _ray_audit(eye, mi)
			met += int(r[0])
			through += int(r[1])
			guns += 1
	check("ray audit from his eye at the back racks: no ray looks through a gun", guns > 4 and met > 500 and through == 0,
		"%d guns, %d rays met a gun, %d first met the culled back of a face (see-through)" % [guns, met, through])
	print("    ray audit: %d guns, %d rays met, %d see-through" % [guns, met, through])
	# Rich's Sharps (the case and his hands) and the showcase
	var rifle: Node3D = POSE.make_rifle()
	if rifle != null:
		var rb: Array = _culled_surfaces(rifle)
		check("Rich's Sharps (case and hands) is drawn from both sides", rb.is_empty(), ", ".join(rb))
		rifle.free()
	var shop_src: String = FileAccess.get_file_as_string("res://src/episode2/chamber/ep2_armory_shop.gd")
	check("the Armory showcase draws its turning gun from both sides", racks.has_method("make_solid") and shop_src.contains("make_solid(piece)"))
	world.queue_free()
	_end()


func _end() -> void:
	print("EP2_ARMORY_SOLID: %d checks, %d failed" % [passes + failures, failures])
	get_tree().quit(1 if failures > 0 else 0)
