extends Node
## FIX THE SHIT F8 (founder 2026-12-06, image4 - "the road on the way to the ridge", asked for many times). One continuous road from
## Logan's mark at the lake, up the overlook and on along the ridge to the last overlook (the cover position over the dock):
##  - the top surface along the route's centreline, found by casting down onto the REAL meshes, is the road, and its albedo does not
##    read as grass: no 10 m stretch may be grass (>= 30 % of its samples off the road, or the road's own albedo green);
##  - it is wide enough to read from the saddle (>= 3 m of road at the trail head, the ridge's ~7 m on the ridge);
##  - one material across the lake-to-ridge seam: the same texture, the same tint, the gravel's grain continuous across the swap;
##  - from the overlook top (image4's spot) the road is seen going on: the lake room carries it past the top;
##  - nothing grows on it: no foliage / rock instance within its half width.
const LAKE := preload("res://src/episode2/chamber/logans_lake.tscn")
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 RIDGE ROAD (F8)")
	var lake: LogansLakeChamber = LAKE.instantiate()
	add_child(lake)
	lake.setup(0, [], 0)
	lake.set_physics_process(false)
	lake.set_process(false)
	var river: RiverCoverChamber = RIVER.instantiate()
	add_child(river)
	river.setup(0, [], 0)
	river.set_physics_process(false)
	river.set_process(false)
	for i in 3: await get_tree().process_frame
	# --- the lake room: Logan's mark -> the overlook top -> seen on along the ridge's course
	var lake_pts: Array = []
	var z: float = Ep2LakeShorePath.Z_FROM + 0.5
	while z <= _sp_const("AHEAD_TO", Ep2LakeShorePath.Z_TO) - 1.0:
		lake_pts.append(Vector3(Ep2LakeShorePath.center_x(z), 0.0, z))
		z += 1.0
	await _route("lake: Logan's mark to the overlook and on", lake, lake_pts, 1.0)
	var trail: MeshInstance3D = lake.find_child("ShoreTrail", true, false) as MeshInstance3D
	var ahead: MeshInstance3D = lake.find_child("ShoreTrailAhead", true, false) as MeshInstance3D
	check("from the overlook top the road is seen going on (lake room)", ahead != null and ahead.visible
		and ahead.get_aabb().end.z > LogansLakeChamber.WALK_ON_Z + 60.0, "to z %.0f" % (ahead.get_aabb().end.z if ahead else -1.0))
	check("the road at the trail head reads from the saddle (>= 3 m)", _half_at(0.0) * 2.0 >= 3.0, "%.1f m" % (_half_at(0.0) * 2.0))
	# --- the river room: the ridge from its first point (the lake's overlook) to the last overlook
	var secs: Array = river._ridge_sections
	var ridge_pts: Array = []
	for sec in secs:
		var c: Vector3 = sec[0]
		if Vector2(c.x, c.z).distance_to(Vector2((RiverCoverChamber.OVERLOOKS[-1] as Vector3).x, (RiverCoverChamber.OVERLOOKS[-1] as Vector3).z)) < 2.0 or float(sec[2]) > float(secs[-1][2]) - 1.0:
			break
		ridge_pts.append(Vector3(c.x, 0.0, c.z))
	await _route("ridge: the overlook to the cover position", river, ridge_pts, 2.0)
	var trail_w: float = RiverCoverChamber.RIDGE_HALF * 2.0 + 0.9
	check("the ridge road is wide (>= 6 m)", trail_w >= 6.0, "%.1f m" % trail_w)
	# --- one material across the seam
	var ridge_node: MeshInstance3D = river.find_child("Ridge", true, false) as MeshInstance3D
	var lm: StandardMaterial3D = trail.material_override as StandardMaterial3D if trail else null
	var rm: StandardMaterial3D = ridge_node.get_surface_override_material(0) as StandardMaterial3D if ridge_node else null
	check("lake road and ridge road wear the same material", lm != null and rm != null and lm.albedo_texture == rm.albedo_texture
		and lm.albedo_color.is_equal_approx(rm.albedo_color) and lm.uv1_scale.is_equal_approx(rm.uv1_scale),
		"%s / %s" % [lm.albedo_texture.resource_path if lm and lm.albedo_texture else "-", rm.albedo_texture.resource_path if rm and rm.albedo_texture else "-"])
	# a lake point + LAKE_OFFSET is the same point in the river room: the gravel's texture coordinate must agree there
	if lm != null and rm != null:
		var p := Vector3(-8.0, 6.0, 62.0)
		var uv_l: Vector3 = p * lm.uv1_scale + lm.uv1_offset
		var uv_r: Vector3 = (p + RiverCoverChamber.LAKE_OFFSET) * rm.uv1_scale + rm.uv1_offset
		check("the gravel's grain is continuous across the swap", uv_l.is_equal_approx(uv_r), "%s vs %s" % [uv_l, uv_r])
	# the seam: the lake road's top end meets the ridge's first point
	var top := Vector3(Ep2LakeShorePath.center_x(Ep2LakeShorePath.Z_TO), 0, Ep2LakeShorePath.Z_TO) + RiverCoverChamber.LAKE_OFFSET
	var first: Vector3 = RiverCoverChamber.RIDGE_POINTS[0]
	check("the lake road runs into the ridge road (no gap at the seam)", Vector2(top.x, top.z).distance_to(Vector2(first.x, first.z)) < 4.0,
		"%.2f m apart" % Vector2(top.x, top.z).distance_to(Vector2(first.x, first.z)))
	# --- nothing grows on it
	_nothing_on_it("lake", lake, lake_pts, func(q: Vector3) -> float: return _half_at(q.z) * 0.9)
	_nothing_on_it("ridge", river, ridge_pts, func(_q: Vector3) -> float: return 2.0)
	print("EP2_RIDGE_ROAD: %s" % ("ALL PASS" if failures == 0 else "%d FAIL" % failures))
	get_tree().quit(1 if failures > 0 else 0)


## Cast down onto the room's real meshes at every centreline point; classify the top surface: road (the shared road material) with
## its albedo, or anything else.
func _route(label: String, room: Node, pts: Array, step_m: float) -> void:
	var bodies: Array = []
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for p in pts:
		lo = lo.min(p); hi = hi.max(p)
	var corridor := AABB(lo - Vector3(8, 200, 8), (hi - lo) + Vector3(16, 400, 16))
	for n in room.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.skin != null: continue
		if not (mi.global_transform * mi.get_aabb()).intersects(corridor): continue
		var shape: Shape3D = mi.mesh.create_trimesh_shape()
		if shape == null: continue
		(shape as ConcavePolygonShape3D).backface_collision = true      # the ridge is drawn double-sided: its faces may wind downward
		var body := StaticBody3D.new()
		body.collision_layer = 1 << 19
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		body.set_meta("mi", mi)
		mi.add_child(body)
		bodies.append(body)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var space: PhysicsDirectSpaceState3D = (room as Node3D).get_world_3d().direct_space_state if room is Node3D else get_viewport().world_3d.direct_space_state
	var road: Array = []
	var on_count: int = 0
	var green_road: int = 0
	var road_albedo := Color(0, 0, 0)
	for p in pts:
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 300.0, p.z), Vector3(p.x, -50.0, p.z), 1 << 19)
		var hit: Dictionary = space.intersect_ray(q)
		var on_road: bool = false
		var grass: bool = true                       # nothing under it at all counts against the road too
		if not hit.is_empty():
			var mi: MeshInstance3D = (hit["collider"] as Node).get_meta("mi")
			var mat: Material = _surface_mat(mi, int(hit.get("face_index", -1)))
			if mat != null and mat.has_meta("ep2_road"):
				on_road = true
				var a: Color = _albedo(mat as StandardMaterial3D)
				road_albedo = a
				grass = a.g > a.r * 1.05 and a.g > a.b * 1.1
				if grass: green_road += 1
			elif mat is StandardMaterial3D:
				var a2: Color = _albedo(mat as StandardMaterial3D)
				grass = a2.g > a2.r * 1.05 and a2.g > a2.b * 1.1            # a prop on the road (an ammo box, the steps at a drop) is not grass
			# a ShaderMaterial up there is the terrain's grass shader: grass
		if not on_road and OS.get_environment("ROAD_DEBUG") != "" :
			print("    off-road at (%.0f,%.0f): %s" % [p.x, p.z, "nothing" if hit.is_empty() else "%s y %.1f" % [((hit["collider"] as Node).get_meta("mi") as Node).get_path(), (hit["position"] as Vector3).y]])
		road.append(not grass)
		if on_road: on_count += 1
	for b in bodies: b.queue_free()
	var per: int = maxi(1, int(round(10.0 / step_m)))
	var worst: float = 1.0
	var worst_at: Vector3 = Vector3.ZERO
	for i in range(0, maxi(1, road.size() - per + 1)):
		var k: int = 0
		for j in range(i, mini(i + per, road.size())):
			if road[j]: k += 1
		var f: float = float(k) / float(mini(per, road.size() - i))
		if f < worst:
			worst = f
			worst_at = pts[i]
	check("%s: no 10 m stretch of the centreline reads as grass (%d samples)" % [label, pts.size()], worst >= 0.7,
		"worst 10 m: %.0f %% road at (%.0f, %.0f)" % [worst * 100.0, worst_at.x, worst_at.z])
	check("%s: the road's albedo is earth, not grass" % label, green_road == 0, "albedo %s" % road_albedo)
	check("%s: the road itself is the top surface along >= 95 %% of the centreline" % label, on_count >= int(0.95 * pts.size()),
		"%d of %d" % [on_count, pts.size()])


func _surface_mat(mi: MeshInstance3D, face: int) -> Material:
	if mi.material_override != null: return mi.material_override
	var surf: int = 0
	if face >= 0:
		var acc: int = 0
		for s in mi.mesh.get_surface_count():
			var idx: int = mi.mesh.surface_get_array_index_len(s)
			var tris: int = (idx if idx > 0 else mi.mesh.surface_get_array_len(s)) / 3
			if face < acc + tris:
				surf = s
				break
			acc += tris
	var m: Material = mi.get_surface_override_material(surf)
	return m if m != null else mi.mesh.surface_get_material(surf)


var _tex_mean: Dictionary = {}
func _albedo(m: StandardMaterial3D) -> Color:
	var c: Color = m.albedo_color
	if m.albedo_texture != null:
		var key: String = m.albedo_texture.resource_path
		if not _tex_mean.has(key):
			var img: Image = m.albedo_texture.get_image()
			if img == null:
				_tex_mean[key] = Color(1, 1, 1)
			else:
				if img.is_compressed(): img.decompress()
				img.resize(1, 1, Image.INTERPOLATE_BILINEAR)
				_tex_mean[key] = img.get_pixel(0, 0)
		var t: Color = _tex_mean[key]
		c = Color(c.r * t.r, c.g * t.g, c.b * t.b)
	return c


## No foliage, fern or rock instance stands on the road's running surface (the verge stones are its edge, outside it).
func _nothing_on_it(label: String, room: Node, pts: Array, half_fn: Callable) -> void:
	var on: Array = []
	for n in room.find_children("*", "MultiMeshInstance3D", true, false):
		var mmi: MultiMeshInstance3D = n
		if mmi.multimesh == null or not mmi.is_visible_in_tree() or mmi.name == "ShoreTrailStones": continue
		for i in mmi.multimesh.instance_count:
			var w: Vector3 = mmi.global_transform * mmi.multimesh.get_instance_transform(i).origin
			for p in pts:
				if Vector2(w.x, w.z).distance_to(Vector2(p.x, p.z)) < float(half_fn.call(p)):
					on.append("%s @(%.0f,%.0f)" % [mmi.name, w.x, w.z])
					break
	check("%s: nothing grows or lies on the road" % label, on.is_empty(), str(on.slice(0, 6)))


# Read through the script (not the class name) so this gate still compiles on the pre-F8 code for the mutation check.
const _SP := "res://src/episode2/art/ep2_lake_shore_path.gd"


func _sp_const(name: String, fallback: float) -> float:
	return float((load(_SP) as Script).get_script_constant_map().get(name, fallback))


func _half_at(z: float) -> float:
	var sp: Variant = load(_SP)
	for m in (sp as Script).get_script_method_list():
		if str(m["name"]) == "half_at":
			return float(sp.half_at(z))
	return _sp_const("HALF", 1.0)
