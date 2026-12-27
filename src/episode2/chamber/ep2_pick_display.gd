class_name Ep2PickDisplay
extends RefCounted
## The War Pick on its own: Lil Blunt's scan without the glove and arm, its handle carried on to a plain butt.

const BUTT_BELOW := -0.46                    # where the handle ends, along the handle from Ep2Viewmodel.PICK_AXIS_AT
const BARE_FROM := 0.05                      # this far above the viewmodel's glove cut the wood is bare all the way round
const GRAIN := 0.10                          # the length of bare wood repeated down to the butt
static var _mesh: ArrayMesh = null


static func make() -> Node3D:
	if not Ep2Extras.has(Ep2Viewmodel.PICK_HELD_MODEL):
		return null
	if _mesh == null:
		var held: Node3D = (load(Ep2Viewmodel.PICK_HELD_MODEL) as PackedScene).instantiate() as Node3D
		_mesh = _bare(held)
		held.free()
	if _mesh == null:
		return null
	var root := Node3D.new()
	root.name = "PickDisplay"
	var mi := MeshInstance3D.new()
	mi.name = "WarPick"
	mi.mesh = _mesh
	mi.rotation.y = PI * 0.5                  # its head lies across, like the guns
	root.add_child(mi)
	return root


## The scan's pick surface above the fist, its bare handle repeated downwards to make the part the fist covered.
static func _bare(held: Node3D) -> ArrayMesh:
	var found: Array = held.find_children("*", "MeshInstance3D", true, false)
	if found.size() != 1:
		return null
	var src: Mesh = (found[0] as MeshInstance3D).mesh
	var arrays: Array = src.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var axis: Vector3 = Ep2Viewmodel.PICK_AXIS_DIR.normalized()
	var cut: float = Ep2Viewmodel.PICK_GLOVE_BELOW
	var top: float = Ep2Viewmodel.PICK_GLOVE_BELOW + BARE_FROM
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for t in range(0, index.size() - 2, 3):
		var tri: Array = []
		for k in 3:
			var v: int = index[t + k]
			tri.append([verts[v], normals[v], uvs[v], (verts[v] - Ep2Viewmodel.PICK_AXIS_AT).dot(axis)])
		if maxf(tri[0][3], maxf(tri[1][3], tri[2][3])) < top:
			continue
		_add(st, _clip(tri, top, 1.0), Vector3.ZERO)
		var piece: Array = _clip(_clip(tri, top, 1.0), top + GRAIN, -1.0)
		var down: float = GRAIN
		while top + GRAIN - down > BUTT_BELOW:
			_add(st, _clip(piece, BUTT_BELOW + down, 1.0), -axis * down)
			down += GRAIN
	_cap(st, verts, uvs, axis, top)
	st.index()
	st.generate_tangents()
	st.set_material(src.surface_get_material(0))
	return st.commit()


## The part of a convex polygon ([point, normal, uv, along the handle] a corner) on one side of a cut across the handle.
static func _clip(poly: Array, at: float, side: float) -> Array:
	var out: Array = []
	for i in poly.size():
		var a: Array = poly[i]
		var b: Array = poly[(i + 1) % poly.size()]
		var da: float = (a[3] - at) * side
		var db: float = (b[3] - at) * side
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			var k: float = da / (da - db)
			out.append([(a[0] as Vector3).lerp(b[0], k), (a[1] as Vector3).lerp(b[1], k), (a[2] as Vector2).lerp(b[2], k), at])
	return out


static func _add(st: SurfaceTool, poly: Array, shift: Vector3) -> void:
	for i in range(1, poly.size() - 1):
		for c in [poly[0], poly[i], poly[i + 1]]:
			st.set_normal((c[1] as Vector3).normalized())
			st.set_uv(c[2])
			st.add_vertex((c[0] as Vector3) + shift)


## The butt's flat end, in the colour of the bare wood.
static func _cap(st: SurfaceTool, verts: PackedVector3Array, uvs: PackedVector2Array, axis: Vector3, top: float) -> void:
	var wood := Vector2.ZERO
	var radius: float = 0.0
	for v in verts.size():
		var off: Vector3 = verts[v] - Ep2Viewmodel.PICK_AXIS_AT
		var along: float = off.dot(axis)
		if along > top and along < top + GRAIN:
			wood = uvs[v]
			radius = maxf(radius, (off - axis * along).length())
	var centre: Vector3 = Ep2Viewmodel.PICK_AXIS_AT + axis * (BUTT_BELOW + 0.001)
	var x: Vector3 = axis.cross(Vector3.UP).normalized() * radius * 0.94
	for i in 12:
		for p in [centre, centre + x.rotated(axis, TAU * i / 12.0), centre + x.rotated(axis, TAU * (i + 1) / 12.0)]:
			st.set_normal(-axis)
			st.set_uv(wood)
			st.add_vertex(p)
