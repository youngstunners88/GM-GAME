extends RefCounted
## Where a blow lands on a skinned body: the point on the skin under the line, the way the skin faces there and the bone that carries it.
## Each mesh is thinned once to SAMPLES points kept under the bone that moves them, so a strike follows any pose.

const SAMPLES := 3600
const ON_LINE := 0.055                        # metres off the line within which a skin point is under it
const LEAD := 3.0                             # metres before the given point the search starts

static var _skins: Dictionary = {}            # mesh id -> [[bind, points, normals, centre, radius], ...]


## {"point", "normal", "bone", "skel"} in world space and "rest", the same skin on the resting model, or {} for a body without a skinned mesh in the tree.
static func find(body: Node3D, at: Vector3, dir: Vector3) -> Dictionary:
	if body == null or not body.is_inside_tree() or dir.length_squared() < 1e-8:
		return {}
	var line: Vector3 = dir.normalized()
	var from: Vector3 = at - line * LEAD
	var under: Array = []                     # [distance along the line, ...] of the first skin under the line
	var near: Array = []                      # the skin nearest to the line when nothing is under it
	for mi in meshes(body):
		var sk: Skeleton3D = mi.get_node_or_null(mi.skeleton) as Skeleton3D
		for group in _thin(mi):
			var bone: int = _bone_of(mi.skin, sk, int(group[0]))
			if bone < 0:
				continue
			var xf: Transform3D = sk.global_transform * sk.get_bone_global_pose(bone) * mi.skin.get_bind_pose(int(group[0]))
			var middle: Vector3 = xf * (group[3] as Vector3) - from
			var along: float = middle.dot(line)
			var off: float = (middle - line * along).length() - float(group[4]) * xf.basis.get_scale().x
			if off > (ON_LINE if near.is_empty() else float(near[0])):
				continue
			var pts: PackedVector3Array = xf * (group[1] as PackedVector3Array)
			for i in pts.size():
				var p: Vector3 = pts[i] - from
				var t: float = p.dot(line)
				var d: float = (p - line * t).length()
				if d < ON_LINE:
					var depth: float = t + d * 0.5
					if under.is_empty() or depth < float(under[0]):
						under = [depth, pts[i], group, i, xf, bone, sk]
				elif under.is_empty() and (near.is_empty() or d < float(near[0])):
					near = [d, pts[i], group, i, xf, bone, sk]
	var hit: Array = under if not under.is_empty() else near
	if hit.is_empty():
		return {}
	var n: Vector3 = ((hit[4] as Transform3D).basis * (hit[2][2] as PackedVector3Array)[int(hit[3])]).normalized()
	if n.dot(line) > -0.15:
		n = (n - line * (n.dot(line) + 0.4)).normalized()
	var point: Vector3 = hit[1]
	if not under.is_empty():
		point = from + line * (point - from).dot(line)          # on the line itself, at the skin's depth
	return {"point": point, "normal": n, "bone": int(hit[5]), "skel": hit[6],
		"rest": (hit[2][1] as PackedVector3Array)[int(hit[3])]}


static func meshes(body: Node3D) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.mesh is ArrayMesh and mi.skin != null and mi.is_visible_in_tree() and not str(mi.name).begins_with("Wound_") \
				and mi.get_node_or_null(mi.skeleton) is Skeleton3D:
			out.append(mi)
	return out


## Reads the body's skin ahead of the first strike.
static func warm(body: Node3D) -> void:
	for mi in meshes(body):
		_thin(mi)


static func _bone_of(skin: Skin, sk: Skeleton3D, bind: int) -> int:
	var named: String = skin.get_bind_name(bind)
	return sk.find_bone(named) if named != "" else skin.get_bind_bone(bind)


static func _thin(mi: MeshInstance3D) -> Array:
	if _skins.has(mi.mesh.get_instance_id()):
		return _skins[mi.mesh.get_instance_id()]
	var total: int = 0
	for s in mi.mesh.get_surface_count():
		total += (mi.mesh as ArrayMesh).surface_get_array_len(s)
	var step: int = maxi(1, total / SAMPLES)
	var points: Dictionary = {}
	var normals: Dictionary = {}
	for s in mi.mesh.get_surface_count():
		var a: Array = mi.mesh.surface_get_arrays(s)
		if a[Mesh.ARRAY_BONES] == null or a[Mesh.ARRAY_WEIGHTS] == null or a[Mesh.ARRAY_NORMAL] == null:
			continue
		var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var per: int = bones.size() / maxi(1, pos.size())
		for i in range(0, pos.size(), step):
			var best: int = i * per
			for k in range(i * per + 1, i * per + per):
				if weights[k] > weights[best]:
					best = k
			var bind: int = bones[best]
			if not points.has(bind):
				points[bind] = PackedVector3Array()
				normals[bind] = PackedVector3Array()
			points[bind].append(pos[i])
			normals[bind].append(nrm[i])
	var out: Array = []
	for bind in points:
		var box := AABB(points[bind][0], Vector3.ZERO)
		for p in points[bind]:
			box = box.expand(p)
		out.append([bind, points[bind], normals[bind], box.get_center(), box.size.length() * 0.5])
	_skins[mi.mesh.get_instance_id()] = out
	return out
