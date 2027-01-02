class_name Ep2TownGlass
extends Node3D

const GLASS_MAT := "GlassDay"
const BACKING_MAT := "Dark"
const GLASS_NAMES: Array[String] = ["GlassDay", "GlassClear"]     # the town kit's day glass; the two-storey Armory's clear glass
const SHARD_POOL := 48
const SHARDS_PER_BREAK := 8
const GRAVITY := 9.8

## "building#pane" -> every blow it has taken: [across (m from the pane's middle), up (m), kind, seed].
static var BROKEN: Dictionary = {}
static var _glass_mat: StandardMaterial3D = null
static var _backing_mat: StandardMaterial3D = null
static var _crack_mat: StandardMaterial3D = null
## kind of blow -> [radius of the hole it punches (m), share of the glass round it that drops out at once].
const PUNCH := {"round": [0.075, 0.36], "heavy": [0.12, 0.50], "arrow": [0.05, 0.20], "axe": [0.18, 0.64]}
const KNOCK := 1.9                               # a later blow knocks out what is left within this many holes of it
static var _pane_cache: Dictionary = {}          # Mesh RID -> [surface index, panes]

var _shards: MultiMeshInstance3D = null
var _shard_state: Array = []                     # per shard: [pos, vel, spin_axis, angle, spin, floor_y, moving]
var _shard_next: int = 0
var _buildings: Dictionary = {}                  # building key -> {mi, surface, panes, broken:{}, glass_mi}
var breaks: int = 0


## Transparent window glass, a slight cool tint, sharp highlight, no depth pre-pass (Compatibility renders it as the web build does).
static func glass_material() -> StandardMaterial3D:
	if _glass_mat == null:
		var m := StandardMaterial3D.new()
		m.resource_name = GLASS_MAT
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.62, 0.74, 0.78, 0.24)
		m.roughness = 0.04
		m.metallic_specular = 0.9
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_glass_mat = m
	return _glass_mat


## The room behind the glass of a building with no interior: a dim, warm, faintly lit back wall instead of a black hole.
static func backing_material() -> StandardMaterial3D:
	if _backing_mat == null:
		var m := StandardMaterial3D.new()
		m.resource_name = BACKING_MAT
		m.albedo_color = Color(0.25, 0.18, 0.12)
		m.roughness = 0.95
		m.emission_enabled = true
		m.emission = Color(0.30, 0.20, 0.11)
		m.emission_energy_multiplier = 0.35
		_backing_mat = m
	return _backing_mat


## Ep2GoldTown._apply_mats calls this with its material map so every kit copy (town, roads) draws the same glass.
static func dress_materials(mats: Dictionary) -> void:
	mats[GLASS_MAT] = glass_material()
	mats[BACKING_MAT] = backing_material()


static func key_for(piece: String, xf: Transform3D) -> String:
	return "%s@%d,%d" % [piece, roundi(xf.origin.x * 10.0), roundi(xf.origin.z * 10.0)]


func _ready() -> void:
	name = "TownGlass"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.11)
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.78, 0.88, 0.92, 0.55)
	sm.roughness = 0.05
	sm.metallic_specular = 1.0
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = sm
	mm.mesh = q
	mm.instance_count = SHARD_POOL
	mm.visible_instance_count = 0
	_shards = MultiMeshInstance3D.new()
	_shards.name = "GlassShards"
	_shards.multimesh = mm
	_shards.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shards)
	_shards.top_level = true
	_shards.global_transform = Transform3D.IDENTITY


## Find the building's glass surface and split it into panes. Returns the street-front panes in the building's own frame
## (z = 0 is the front plane, +z faces the street): [{"pane": i, "centre": Vector3, "size": Vector2}]. Empty when no kit glass.
func register(key: String, building: Node3D, xf: Transform3D) -> Array:
	if building == null:
		return []
	var found: Array = _glass_surface(building)
	if found.is_empty():
		return []
	var mi: MeshInstance3D = found[0]
	var si: int = found[1]
	var panes: Array = found[2]
	var to_local: Transform3D = xf.affine_inverse() * mi.global_transform if mi.is_inside_tree() else Transform3D.IDENTITY
	if not mi.is_inside_tree():
		var t := Transform3D.IDENTITY
		var n: Node = mi
		while n != null and n != building:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		to_local = t
	_buildings[key] = {"mi": mi, "surface": si, "panes": panes, "broken": {}, "glass_mi": null, "to_local": to_local}
	var out: Array = []
	for i in panes.size():
		var box: AABB = panes[i]["aabb"]
		var c: Vector3 = to_local * box.get_center()
		var sz: Vector3 = (to_local.basis * box.size).abs()
		# a street-front pane: thin along z, in the front wall, at least hand-sized (skips the door transoms' slivers too)
		if sz.z < minf(sz.x, sz.y) and c.z > -0.6 and sz.x >= 0.25 and sz.y >= 0.25:
			out.append({"pane": i, "centre": c, "size": Vector2(sz.x, sz.y)})
	for i in panes.size():
		if BROKEN.has("%s#%d" % [key, i]):
			(_buildings[key]["broken"] as Dictionary)[i] = true
	if not (_buildings[key]["broken"] as Dictionary).is_empty():
		_rebuild_glass(key)
		for i in (_buildings[key]["broken"] as Dictionary).keys():
			_add_broken_rim(key, int(i))
	return out


func is_broken(key: String, pane: int) -> bool:
	return BROKEN.has("%s#%d" % [key, pane])


## Break one pane where it is struck: the glass cracks outward from that point, the middle drops out and the rest stays in the frame.
## A later blow on the same pane knocks out more of what is left (`add_blow`). False when it was already broken.
func break_pane(key: String, pane: int, hit_point: Vector3, normal: Vector3, kind: String = "round") -> bool:
	var b: Dictionary = _buildings.get(key, {})
	if b.is_empty() or (b["broken"] as Dictionary).has(pane):
		return false
	(b["broken"] as Dictionary)[pane] = true
	BROKEN["%s#%d" % [key, pane]] = []
	breaks += 1
	_rebuild_glass(key)
	add_blow(key, pane, hit_point, normal, kind)
	return true


## One blow on a broken pane. False when it went through where the glass is already gone.
func add_blow(key: String, pane: int, hit_point: Vector3, normal: Vector3, kind: String = "round") -> bool:
	var b: Dictionary = _buildings.get(key, {})
	var id: String = "%s#%d" % [key, pane]
	if b.is_empty() or not BROKEN.has(id):
		return false
	var at: Vector2 = _on_pane(b, pane, hit_point)
	var blows: Array = BROKEN[id]
	if not blows.is_empty() and not shatter(_half(b["panes"][pane]["aabb"]), blows).any(
			func(p: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(at, p)):
		return false
	blows.append([at.x, at.y, kind, hash("%s %.3f %.3f" % [id, at.x, at.y])])
	_add_broken_rim(key, pane)
	_spawn_shards(hit_point, normal, (b["panes"][pane]["aabb"] as AABB), b)
	return true


## Pieces of glass still standing in a broken pane's frame, -1 when it has none drawn.
func shards_left(key: String, pane: int) -> int:
	var rim: Node = _rim_of(key, pane)
	return int(rim.get_meta("shards")) if rim != null else -1


func _rim_of(key: String, pane: int) -> MeshInstance3D:
	return (_buildings[key]["mi"] as Node).get_node_or_null("BrokenPane_%d" % pane) as MeshInstance3D if _buildings.has(key) else null


## Advance the falling shards (Ep2TownLaw.step drives it, so headless tests and the game share one clock).
func step(delta: float) -> void:
	if _shards == null:
		return
	var mm: MultiMesh = _shards.multimesh
	for i in _shard_state.size():
		var s: Array = _shard_state[i]
		if not bool(s[6]):
			continue
		var pos: Vector3 = s[0]
		var vel: Vector3 = s[1]
		vel.y -= GRAVITY * delta
		pos += vel * delta
		s[3] = float(s[3]) + float(s[4]) * delta
		if pos.y <= float(s[5]):
			pos.y = float(s[5])
			s[6] = false
			s[3] = PI * 0.5                      # lies flat on the boards
		s[0] = pos
		s[1] = vel
		mm.set_instance_transform(i, Transform3D(Basis((s[2] as Vector3), float(s[3])), pos))


func moving_shards() -> int:
	var n: int = 0
	for s in _shard_state:
		n += 1 if bool(s[6]) else 0
	return n


# --- internals -------------------------------------------------------------------------------------------------------------

func _glass_surface(building: Node3D) -> Array:
	for node in building.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null or mi.has_meta("town_glass_copy"):
			continue
		var rid: RID = mi.mesh.get_rid()
		if _pane_cache.has(rid):
			var c: Array = _pane_cache[rid]
			if int(c[0]) >= 0:
				return [mi, int(c[0]), c[1]]
			continue
		var found: int = -1
		for si in mi.mesh.get_surface_count():
			var m: Material = mi.mesh.surface_get_material(si)
			if m != null and String(m.resource_name) in GLASS_NAMES:
				found = si
				break
		var panes: Array = _split_panes(mi.mesh, found) if found >= 0 else []
		_pane_cache[rid] = [found, panes]
		if found >= 0:
			return [mi, found, panes]
	return []


## Cluster the glass surface's triangles into panes: two triangles belong to one pane when their boxes touch.
static func _split_panes(mesh: Mesh, si: int) -> Array:
	var arrays: Array = mesh.surface_get_arrays(si)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if idx.is_empty():
		for i in verts.size():
			idx.append(i)
	var tri_n: int = idx.size() / 3
	var boxes: Array = []
	for t in tri_n:
		var bb := AABB(verts[idx[t * 3]], Vector3.ZERO)
		bb = bb.expand(verts[idx[t * 3 + 1]]).expand(verts[idx[t * 3 + 2]])
		boxes.append(bb.grow(0.004))
	var parent: PackedInt32Array = PackedInt32Array()
	parent.resize(tri_n)
	for t in tri_n:
		parent[t] = t
	for a in tri_n:
		for b in range(a + 1, tri_n):
			if (boxes[a] as AABB).intersects(boxes[b]):
				var ra: int = a
				while parent[ra] != ra:
					ra = parent[ra]
				var rb: int = b
				while parent[rb] != rb:
					rb = parent[rb]
				if ra != rb:
					parent[rb] = ra
	var groups: Dictionary = {}
	for t in tri_n:
		var r: int = t
		while parent[r] != r:
			r = parent[r]
		if not groups.has(r):
			groups[r] = []
		(groups[r] as Array).append(t)
	var panes: Array = []
	for r in groups.keys():
		var tris: Array = groups[r]
		var bb: AABB = (boxes[tris[0]] as AABB).grow(-0.004)
		for t in tris:
			bb = bb.merge((boxes[t] as AABB).grow(-0.004))
		panes.append({"aabb": bb, "tris": tris})
	return panes


## A per-building copy of the glass surface without its broken panes; the kit surface is hidden on this building only.
func _rebuild_glass(key: String) -> void:
	var b: Dictionary = _buildings[key]
	var mi: MeshInstance3D = b["mi"]
	var si: int = int(b["surface"])
	var arrays: Array = mi.mesh.surface_get_arrays(si)
	var src_idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	if src_idx.is_empty():
		for i in (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			src_idx.append(i)
	var keep := PackedInt32Array()
	var panes: Array = b["panes"]
	for p in panes.size():
		if (b["broken"] as Dictionary).has(p):
			continue
		for t in panes[p]["tris"]:
			keep.append(src_idx[int(t) * 3])
			keep.append(src_idx[int(t) * 3 + 1])
			keep.append(src_idx[int(t) * 3 + 2])
	var gm: MeshInstance3D = b["glass_mi"]
	if gm == null:
		gm = MeshInstance3D.new()
		gm.name = "TownGlassCopy"
		gm.set_meta("town_glass_copy", true)
		gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(gm)
		var hide := StandardMaterial3D.new()
		hide.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		hide.albedo_color = Color(0, 0, 0, 0)
		hide.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.set_surface_override_material(si, hide)
		b["glass_mi"] = gm
	var am := ArrayMesh.new()
	if not keep.is_empty():
		arrays[Mesh.ARRAY_INDEX] = keep
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		am.surface_set_material(0, mi.mesh.surface_get_material(si))      # the same glass the rest of the building wears
	gm.mesh = am


## The pane's own plane: its middle, and the axes across and up it, in the building's mesh space.
static func _plane_of(box: AABB) -> Transform3D:
	var thin_z: bool = box.size.z <= minf(box.size.x, box.size.y)
	return Transform3D(Basis.IDENTITY if thin_z else Basis(Vector3.UP, PI * 0.5), box.get_center())


func _on_pane(b: Dictionary, pane: int, at: Vector3) -> Vector2:
	var mi: MeshInstance3D = b["mi"]
	var local: Vector3 = _plane_of(b["panes"][pane]["aabb"]).affine_inverse() * (mi.global_transform.affine_inverse() * at if mi.is_inside_tree() else at)
	var half: Vector2 = _half(b["panes"][pane]["aabb"])
	return Vector2(local.x, local.y).clamp(-half, half)


static func _half(box: AABB) -> Vector2:
	return Vector2(box.size.x if box.size.z <= minf(box.size.x, box.size.y) else box.size.z, box.size.y) * 0.5


## What is left of the pane after every blow it has taken: pieces of glass with cracks between them, all running from where it was struck.
func _add_broken_rim(key: String, pane: int) -> void:
	var b: Dictionary = _buildings[key]
	var mi: MeshInstance3D = b["mi"]
	var box: AABB = b["panes"][pane]["aabb"]
	var old: MeshInstance3D = _rim_of(key, pane)
	if old != null:
		mi.remove_child(old)
		old.queue_free()
	var pieces: Array = shatter(_half(box), BROKEN.get("%s#%d" % [key, pane], []))
	var rim := MeshInstance3D.new()
	rim.name = "BrokenPane_%d" % pane
	rim.mesh = _glass_pieces(pieces)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(rim)
	rim.transform = _plane_of(box)
	rim.set_meta("pane", pane)
	rim.set_meta("shards", pieces.size())


## The pieces (PackedVector2Array outlines, metres from the pane's middle) left standing in a pane of half-size `half` after `blows`.
static func shatter(half: Vector2, blows: Array) -> Array:
	if blows.is_empty():
		return []
	var first: Array = blows[0]
	var c := Vector2(float(first[0]), float(first[1]))
	var punch: Array = PUNCH.get(str(first[2]), PUNCH["round"])
	var rng := RandomNumberGenerator.new()
	rng.seed = int(first[3])
	var hole: float = float(punch[0]) * rng.randf_range(0.85, 1.25)
	# cracks run out from the blow at uneven angles, and one into each corner of the frame
	var angles: Array = []
	var spokes: int = rng.randi_range(7, 11)
	var start: float = rng.randf() * TAU
	for i in spokes:
		angles.append(fposmod(start + TAU * (float(i) + rng.randf_range(-0.34, 0.34)) / spokes, TAU))
	for corner in [half, Vector2(-half.x, half.y), -half, Vector2(half.x, -half.y)]:
		if c.distance_to(corner) > 0.01:
			angles.append(fposmod((corner - c).angle(), TAU))
	angles.sort()
	var rings: Array = []                         # per crack: the hole's edge, a crack across, the frame
	for a in angles:
		var edge: float = _to_frame(c, half, float(a))
		var inner: float = minf(hole * rng.randf_range(0.7, 1.9), edge)
		rings.append([inner, lerpf(inner, edge, rng.randf_range(0.32, 0.62)), edge])
	var out: Array = []
	for i in angles.size():
		var j: int = (i + 1) % angles.size()
		if absf(angle_difference(float(angles[i]), float(angles[j]))) < 0.02:
			continue
		var u := Vector2.from_angle(float(angles[i]))
		var v := Vector2.from_angle(float(angles[j]))
		var above: float = clampf((u + v).normalized().y, 0.0, 1.0)          # glass over the hole has nothing under it
		for ring in 2:
			var drop: float = float(punch[1]) * (1.5 if ring == 0 else 0.35) * (1.0 + 0.7 * above)
			var falls: bool = rng.randf() < drop
			var piece := PackedVector2Array([c + u * float(rings[i][ring]), c + u * float(rings[i][ring + 1]),
				c + v * float(rings[j][ring + 1]), c + v * float(rings[j][ring])])
			if falls or _area(piece) < 0.0004:
				continue
			var mid: Vector2 = (piece[0] + piece[1] + piece[2] + piece[3]) * 0.25
			var knocked: bool = false
			for k in range(1, blows.size()):
				var at := Vector2(float(blows[k][0]), float(blows[k][1]))
				var reach: float = float((PUNCH.get(str(blows[k][2]), PUNCH["round"]) as Array)[0]) * KNOCK
				knocked = knocked or mid.distance_to(at) < reach or Geometry2D.is_point_in_polygon(at, piece)
			if not knocked:
				out.append(piece)
	return out


static func _to_frame(c: Vector2, half: Vector2, a: float) -> float:
	var d := Vector2.from_angle(a)
	var x: float = ((half.x if d.x > 0.0 else -half.x) - c.x) / d.x if absf(d.x) > 1e-5 else INF
	var y: float = ((half.y if d.y > 0.0 else -half.y) - c.y) / d.y if absf(d.y) > 1e-5 else INF
	return maxf(minf(x, y), 0.0)


static func _area(p: PackedVector2Array) -> float:
	var sum: float = 0.0
	for i in p.size():
		sum += p[i].cross(p[(i + 1) % p.size()])
	return absf(sum) * 0.5


## Each piece a hair out of line with its neighbours, its broken edges bright.
static func _glass_pieces(pieces: Array) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	if pieces.is_empty():
		return mesh
	var glass := SurfaceTool.new()
	var edge := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	edge.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in pieces.size():
		var p: PackedVector2Array = pieces[k]
		var tilt := Vector3(0.05 * sin(k * 2.4), 0.05 * cos(k * 1.7), 1.0).normalized()
		var z: float = 0.002 * sin(k * 3.1)
		for i in [0, 1, 2, 0, 2, 3]:
			glass.set_normal(tilt)
			glass.add_vertex(Vector3(p[i].x, p[i].y, z))
		for i in 4:
			var a: Vector2 = p[i]
			var b: Vector2 = p[(i + 1) % 4]
			if a.distance_to(b) < 0.004:
				continue
			var wide: Vector2 = (b - a).orthogonal().normalized() * (0.003 if i != 3 else 0.006)
			for q in [a - wide, b - wide, b + wide, a - wide, b + wide, a + wide]:
				edge.set_normal(Vector3.BACK)
				edge.add_vertex(Vector3((q as Vector2).x, (q as Vector2).y, z + 0.001))
	glass.set_material(glass_material())
	glass.commit(mesh)
	edge.set_material(_crack_material())
	edge.commit(mesh)
	return mesh


static func _crack_material() -> StandardMaterial3D:
	if _crack_mat == null:
		_crack_mat = StandardMaterial3D.new()
		_crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_crack_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.86)
		_crack_mat.roughness = 0.1
		_crack_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _crack_mat


func _spawn_shards(at: Vector3, normal: Vector3, box: AABB, b: Dictionary) -> void:
	var mm: MultiMesh = _shards.multimesh
	var mi: MeshInstance3D = b["mi"]
	var floor_y: float = (mi.global_transform * Vector3(box.position.x, 0.0, box.position.z)).y + 0.03 if mi.is_inside_tree() else 0.03
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(at))
	for k in SHARDS_PER_BREAK:
		var i: int = _shard_next % SHARD_POOL
		_shard_next += 1
		var vel: Vector3 = normal * rng.randf_range(0.6, 2.4) + Vector3(rng.randf_range(-0.9, 0.9), rng.randf_range(-0.2, 1.4), rng.randf_range(-0.9, 0.9))
		var axis := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		if axis == Vector3.ZERO:
			axis = Vector3.UP
		var state: Array = [at + normal * 0.03, vel, axis, rng.randf_range(0.0, TAU), rng.randf_range(-14.0, 14.0), floor_y, true]
		if i < _shard_state.size():
			_shard_state[i] = state
		else:
			_shard_state.append(state)
		mm.set_instance_transform(i, Transform3D(Basis(axis, float(state[3])), state[0]))
	mm.visible_instance_count = mini(SHARD_POOL, maxi(mm.visible_instance_count, _shard_state.size()))
