extends RefCounted
## A prop's mesh as the separate pieces it is made of: a chair's legs and slats, each bottle on a shelf, a lamp's chimney. Read once per
## mesh while the room is built; a prop that loses pieces wears a copy of its mesh without them.

const WHOLE_CHUNKS := 9                       # a prop modelled in one skin is broken into this many pieces

static var _read: Dictionary = {}             # mesh id -> {"pieces": [...], "surfaces": [...]}


## {"pieces": [{"box": AABB, "mats": {surface: index array}, "tris": PackedVector3Array, "name": material}], "surfaces": [arrays]} or {}.
static func of(mesh: Mesh) -> Dictionary:
	return _read.get(mesh.get_instance_id(), {}) if mesh != null else {}


## Reads `mesh` a slice at a time.
static func read(mesh: ArrayMesh) -> void:
	if mesh == null or _read.has(mesh.get_instance_id()):
		return
	var surfaces: Array = []
	var ids: Dictionary = {}                     # a corner's place -> its number
	var parent := PackedInt32Array()
	var tri_at: Array = []                      # [surface, first index, a corner's number]
	for s in mesh.get_surface_count():
		if Ep2Slice.due(): await Ep2Slice.next()
		var a: Array = mesh.surface_get_arrays(s)
		surfaces.append(a)
		if mesh.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(pos.size()))
		a[Mesh.ARRAY_INDEX] = idx
		var number := PackedInt32Array()
		number.resize(pos.size())
		for i in pos.size():
			if i % 400 == 0 and Ep2Slice.due(): await Ep2Slice.next()
			var key := Vector3i((pos[i] * 2000.0).round())
			var n: int = ids.get(key, -1)
			if n < 0:
				n = parent.size()
				ids[key] = n
				parent.append(n)
			number[i] = n
		for t in range(0, idx.size(), 3):
			if t % 900 == 0 and Ep2Slice.due(): await Ep2Slice.next()
			var r0: int = _root(parent, number[idx[t]])
			for k in [1, 2]:
				var r: int = _root(parent, number[idx[t + k]])
				if r != r0: parent[r] = r0
			tri_at.append([s, t, number[idx[t]]])
	var pieces: Dictionary = {}
	for i in tri_at.size():
		if i % 400 == 0 and Ep2Slice.due(): await Ep2Slice.next()
		var row: Array = tri_at[i]
		_add(pieces, _root(parent, int(row[2])), surfaces, int(row[0]), int(row[1]))
	var list: Array = pieces.values()
	if list.size() == 1:
		list = _split(list[0], surfaces)
	for p in list:
		var most: int = 0
		for s in p["mats"]:
			if (p["mats"][s] as PackedInt32Array).size() > most:
				most = (p["mats"][s] as PackedInt32Array).size()
				var mat: Material = mesh.surface_get_material(int(s))
				p["name"] = mat.resource_name if mat != null else ""
	_read[mesh.get_instance_id()] = {"pieces": list, "surfaces": surfaces}


static func _root(parent: PackedInt32Array, i: int) -> int:
	while parent[i] != i:
		i = parent[i]
	return i


static func _add(pieces: Dictionary, key: Variant, surfaces: Array, s: int, t: int) -> void:
	var pos: PackedVector3Array = surfaces[s][Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = surfaces[s][Mesh.ARRAY_INDEX]
	if not pieces.has(key):
		pieces[key] = {"box": AABB(pos[idx[t]], Vector3.ZERO), "mats": {}, "tris": PackedVector3Array(), "name": ""}
	var p: Dictionary = pieces[key]
	if not p["mats"].has(s):
		p["mats"][s] = PackedInt32Array()
	for k in 3:
		p["mats"][s].append(idx[t + k])
		p["tris"].append(pos[idx[t + k]])
		p["box"] = (p["box"] as AABB).expand(pos[idx[t + k]])


## A one-skin prop (a barrel, a crate) in staves: cut round its middle, above and below.
static func _split(whole: Dictionary, surfaces: Array) -> Array:
	var c: Vector3 = (whole["box"] as AABB).get_center()
	var parts: Dictionary = {}
	for s in whole["mats"]:
		var idx: PackedInt32Array = whole["mats"][s]
		var pos: PackedVector3Array = surfaces[s][Mesh.ARRAY_VERTEX]
		var old: PackedInt32Array = surfaces[s][Mesh.ARRAY_INDEX]
		surfaces[s][Mesh.ARRAY_INDEX] = idx
		for t in range(0, idx.size(), 3):
			var m: Vector3 = (pos[idx[t]] + pos[idx[t + 1]] + pos[idx[t + 2]]) / 3.0 - c
			_add(parts, floori((atan2(m.z, m.x) / TAU + 0.5) * (WHOLE_CHUNKS - 0.001)), surfaces, s, t)
		surfaces[s][Mesh.ARRAY_INDEX] = old
	return parts.values()


## A mesh of the pieces in `keep`, moved by `-about`.
static func build(mesh: Mesh, keep: Array, about: Vector3 = Vector3.ZERO) -> ArrayMesh:
	var data: Dictionary = of(mesh)
	var out := ArrayMesh.new()
	for s in (data["surfaces"] as Array).size():
		var idx := PackedInt32Array()
		for i in keep:
			if (data["pieces"][i]["mats"] as Dictionary).has(s):
				idx.append_array(data["pieces"][i]["mats"][s])
		if idx.is_empty():
			continue
		var a: Array = (data["surfaces"][s] as Array).duplicate()
		if about != Vector3.ZERO:                   # a loose piece carries its own corners only
			a = _own(a, idx, about)
		else:
			a[Mesh.ARRAY_INDEX] = idx
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		out.surface_set_material(out.get_surface_count() - 1, mesh.surface_get_material(s))
		out.surface_set_name(out.get_surface_count() - 1, str(s))
	return out


static func _own(a: Array, idx: PackedInt32Array, about: Vector3) -> Array:
	var out: Array = []
	out.resize(Mesh.ARRAY_MAX)
	var number: Dictionary = {}
	var from := PackedInt32Array()
	var now := PackedInt32Array()
	for i in idx:
		if not number.has(i):
			number[i] = from.size()
			from.append(i)
		now.append(number[i])
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	for i in from:
		pos.append((a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i] - about)
		if a[Mesh.ARRAY_NORMAL] != null: nrm.append((a[Mesh.ARRAY_NORMAL] as PackedVector3Array)[i])
		if a[Mesh.ARRAY_TEX_UV] != null: uv.append((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[i])
	out[Mesh.ARRAY_VERTEX] = pos
	if not nrm.is_empty(): out[Mesh.ARRAY_NORMAL] = nrm
	if not uv.is_empty(): out[Mesh.ARRAY_TEX_UV] = uv
	if a[Mesh.ARRAY_COLOR] != null:
		var col := PackedColorArray()
		for i in from: col.append((a[Mesh.ARRAY_COLOR] as PackedColorArray)[i])
		out[Mesh.ARRAY_COLOR] = col
	out[Mesh.ARRAY_INDEX] = now
	return out


## The nearest piece on a line given in the mesh's own space, `gone` ones apart: [distance, piece, normal] or [].
static func on_line(mesh: Mesh, gone: Dictionary, o: Vector3, d: Vector3, reach: float) -> Array:
	var best: Array = []
	var far: float = reach
	var pieces: Array = of(mesh).get("pieces", [])
	for i in pieces.size():
		if gone.has(i):
			continue
		var enter: float = Ep2ShotLine.ray_box(o, d, (pieces[i]["box"] as AABB).grow(0.004))
		if enter < 0.0 or enter > far:
			continue
		var tris: PackedVector3Array = pieces[i]["tris"]
		for t in range(0, tris.size(), 3):
			var p: Variant = Geometry3D.ray_intersects_triangle(o, d, tris[t], tris[t + 1], tris[t + 2])
			if p == null:
				continue
			var at: float = ((p as Vector3) - o).dot(d) / d.length_squared()
			if at > 0.02 and at < far:
				far = at
				best = [at, i, (tris[t + 1] - tris[t]).cross(tris[t + 2] - tris[t]).normalized()]
	return best
