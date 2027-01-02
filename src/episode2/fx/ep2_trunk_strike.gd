extends RefCounted
## Where a line meets the bark of a tree: the real trunk mesh, triangle by triangle, for the few trunks the line passes.

const NEAR := 1.7                             # a trunk mesh is at most this wide from its middle, in its own units

static var _faces: Dictionary = {}            # mesh id -> its triangles


## The nearest bark on the line within `reach`: {"t", "point", "normal", "bend"} (bend: the trunk's radius there), or {}.
## `places` is a MultiMesh buffer of trunks (Array of Transform3D also taken) in `frame`.
static func on_line(mesh: Mesh, places: Variant, frame: Transform3D, eye: Vector3, dir: Vector3, reach: float) -> Dictionary:
	if mesh == null or places == null:
		return {}
	var best: Dictionary = {}
	var into: Transform3D = frame.affine_inverse()
	var e: Vector3 = into * eye
	var d: Vector3 = into.basis * dir
	var flat := Vector2(d.x, d.z)
	var run: float = flat.length()
	if run < 1e-5:
		return {}
	flat /= run
	var packed: bool = places is PackedFloat32Array
	var count: int = places.size() / 12 if packed else places.size()
	for i in count:
		var at: Vector2
		var wide: float
		if packed:
			var k: int = i * 12
			at = Vector2(places[k + 3] - e.x, places[k + 11] - e.z)
			wide = Vector2(places[k], places[k + 8]).length()
		else:
			var xf: Transform3D = places[i]
			at = Vector2(xf.origin.x - e.x, xf.origin.z - e.z)
			wide = xf.basis.x.length()
		wide *= NEAR
		var along: float = at.dot(flat)
		if along < -wide or along - wide > float(best.get("t", reach)) * run or absf(at.cross(flat)) > wide:
			continue
		var tree: Transform3D = frame * (_unpack(places, i) if packed else places[i] as Transform3D)
		var hit: Dictionary = _ray(mesh, tree, eye, dir, float(best.get("t", reach)))
		if not hit.is_empty():
			best = hit
	return best


static func _unpack(buffer: PackedFloat32Array, i: int) -> Transform3D:
	var k: int = i * 12
	return Transform3D(Vector3(buffer[k], buffer[k + 4], buffer[k + 8]), Vector3(buffer[k + 1], buffer[k + 5], buffer[k + 9]),
		Vector3(buffer[k + 2], buffer[k + 6], buffer[k + 10]), Vector3(buffer[k + 3], buffer[k + 7], buffer[k + 11]))


static func _ray(mesh: Mesh, xf: Transform3D, eye: Vector3, dir: Vector3, reach: float) -> Dictionary:
	if not _faces.has(mesh.get_instance_id()):
		_faces[mesh.get_instance_id()] = mesh.get_faces()
	var tris: PackedVector3Array = _faces[mesh.get_instance_id()]
	var into: Transform3D = xf.affine_inverse()
	var o: Vector3 = into * eye
	var d: Vector3 = into.basis * dir
	var best: float = reach
	var which: int = -1
	for i in range(0, tris.size(), 3):
		var p: Variant = Geometry3D.ray_intersects_triangle(o, d, tris[i], tris[i + 1], tris[i + 2])
		if p == null:
			continue
		var t: float = ((p as Vector3) - o).dot(d) / d.length_squared()
		if t < best and t > 0.02:
			best = t
			which = i
	if which < 0:
		return {}
	var n: Vector3 = ((xf * tris[which + 1] - xf * tris[which]).cross(xf * tris[which + 2] - xf * tris[which])).normalized()
	if n.dot(dir) > 0.0:
		n = -n
	var point: Vector3 = eye + dir * best
	return {"t": best, "point": point, "normal": n, "bend": maxf(0.08, Vector2(point.x - xf.origin.x, point.z - xf.origin.z).length())}
