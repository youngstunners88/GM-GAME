class_name Ep2MessyHair
extends RefCounted
## Loose strands that stand out from a woman's hair, in her own hair colour, riding her Head bone. Built to the measure of her own head.

const TUFTS := 17                                  # locks come loose round her head
const HAIRS := 5                                   # strands to a lock
const LOCKS := 4                                   # long ones fallen over her brow and cheek
const SEGMENTS := 10


## Null when she has no head bone to hang it from. Hidden until shown.
static func make(folk: Ep2TownFolk) -> Node3D:
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(folk)
	if sk == null:
		return null
	var bone := -1
	for i in sk.get_bone_count():
		var n: String = Ep2TownFolk._bone_key(sk.get_bone_name(i))
		if n == "head" or n.ends_with("_head"):
			bone = i
			break
	if bone < 0:
		return null
	# her head's own box and hair colour, measured on the vertices that ride the Head bone
	var rest: Basis = sk.get_bone_global_rest(bone).basis.orthonormalized()
	var up: Vector3 = rest.inverse() * Vector3.UP
	var fwd: Vector3 = rest.inverse() * Vector3.BACK          # the model faces +z
	var side: Vector3 = up.cross(fwd).normalized()
	fwd = side.cross(up).normalized()
	var frame := Basis(side, up, fwd)
	var pts: PackedVector3Array = PackedVector3Array()
	var cols: Array = []
	for mi: MeshInstance3D in folk.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.skin == null:
			continue
		var bind := -1
		for j in mi.skin.get_bind_count():
			if mi.skin.get_bind_bone(j) == bone or str(mi.skin.get_bind_name(j)) == sk.get_bone_name(bone):
				bind = j
				break
		if bind < 0:
			continue
		var to_head: Transform3D = mi.skin.get_bind_pose(bind)
		for s in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var weights: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			if v.is_empty() or bones.is_empty():
				continue
			var per: int = bones.size() / v.size()
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV] if a[Mesh.ARRAY_TEX_UV] != null else PackedVector2Array()
			var own := mi.mesh.surface_get_material(s) as BaseMaterial3D      # a seated skirt wears a drape shader over it
			var img: Image = null
			if own != null and own.albedo_texture != null and not uv.is_empty():
				img = own.albedo_texture.get_image()
				if img != null and img.is_compressed():
					img.decompress()
			for i in v.size():
				var on_head := false
				for k in per:
					on_head = on_head or (bones[i * per + k] == bind and weights[i * per + k] > 0.6)
				if not on_head:
					continue
				pts.append(frame.inverse() * (to_head * v[i]))
				cols.append(img.get_pixel(posmod(int(uv[i].x * img.get_width()), img.get_width()),
					posmod(int(uv[i].y * img.get_height()), img.get_height())) if img != null else Color(0.2, 0.12, 0.07))
	if pts.size() < 20:
		return null
	var box := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		box = box.expand(p)
	var unit: float = 1.0 / maxf(0.0001, sk.global_transform.basis.get_scale().x)       # skeleton units in a metre
	var mid: Vector3 = box.get_center()
	# her hair's colour: the back of her head, under any headpiece
	var hair: Array = []
	for i in pts.size():
		var rise: float = (pts[i].y - box.position.y) / box.size.y
		if pts[i].z < mid.z - box.size.z * 0.15 and rise > 0.35 and rise < 0.75:
			hair.append(cols[i])
	var colour := Color(0.2, 0.12, 0.07)
	if not hair.is_empty():
		hair.sort_custom(func(x: Color, y: Color) -> bool: return x.get_luminance() < y.get_luminance())
		colour = hair[int(hair.size() * 0.6)]
	var half: Vector3 = box.size * 0.5
	half.x = minf(half.x, 0.13 * unit)
	half.y = minf(half.y, 0.17 * unit)
	half.z = minf(half.z, 0.13 * unit)
	var centre := Vector3(mid.x, box.end.y - half.y, mid.z)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(folk.name))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for tuft in TUFTS + LOCKS:
		var lock: bool = tuft >= TUFTS
		var turn: float = rng.randf_range(0.75, TAU - 0.75)                        # round the head from the face: never across the eyes
		var lift: float = rng.randf_range(-0.25, 1.2)
		if lock:
			turn = [0.55, -0.6, 0.85, -0.95][tuft - TUFTS]
			lift = 0.9
		var out := Vector3(sin(turn) * cos(lift), sin(lift), cos(turn) * cos(lift))
		var flick := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.3, 0.2), rng.randf_range(-1.0, 1.0))
		if lock:
			flick = Vector3(-signf(out.x) * 0.4, 0.0, 1.0)                       # forward, over her brow
		var length: float = (rng.randf_range(0.22, 0.3) if lock else rng.randf_range(0.2, 0.34)) * unit
		var shade: Color = colour.lightened(rng.randf_range(0.04, 0.24))
		for one in HAIRS:
			var at: Vector3 = centre + out * half + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * 0.012 * unit
			# it leaves the head a little way, runs the way it was pushed, and its own weight brings it down over her
			var going: Vector3 = (out * 0.6 + flick * 0.7 + Vector3(rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.2, 0.2))).normalized()
			var across: Vector3 = going.cross(out).normalized() * rng.randf_range(0.0045, 0.0085) * unit
			var long: float = length * rng.randf_range(0.7, 1.15)
			var wave: float = rng.randf_range(0.0, TAU)
			var before: Array = []
			for step in SEGMENTS + 1:
				var k: float = float(step) / SEGMENTS
				var w: Vector3 = across * (1.0 - k * 0.85)
				var now: Array = [at - w, at + w]
				if not before.is_empty():
					for q in [before[0], before[1], now[0], before[1], now[1], now[0]]:
						st.set_color(shade)
						st.set_normal(out)
						st.add_vertex(q)
				before = now
				going = (going + Vector3.DOWN * 0.34).normalized()
				at += going * (long / SEGMENTS) + across.normalized() * sin(k * 12.0 + wave) * 0.007 * unit
				var from_middle: Vector3 = (at - centre) / (half * 1.22)          # never through her head or hairdo: over them
				if from_middle.length() < 1.0:
					at = centre + from_middle.normalized() * half * 1.22
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.65
	var mesh := MeshInstance3D.new()
	mesh.name = "Strands"
	mesh.mesh = st.commit()
	mesh.material_override = mat
	mesh.transform = Transform3D(frame, Vector3.ZERO)
	var holder := Node3D.new()
	holder.name = "MessyHair"
	holder.add_child(mesh)
	if not folk.attach_prop(holder, sk.get_bone_name(bone)):
		holder.free()
		return null
	holder.scale = Vector3.ONE                          # the strands are already in the skeleton's own units
	holder.visible = false
	return holder
