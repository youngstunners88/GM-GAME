class_name Ep2LooseHay
extends RefCounted
## Loose hay: an uneven mound under a coat of separate straws, and the straws that stick out of a bale.


## A heap `size` across (x, z) and high (y), with its middle on the ground at the origin.
static func heap(size: Vector3, hay: Material, seed_value: int = 1299) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var lumps := FastNoiseLite.new()
	lumps.seed = seed_value
	lumps.frequency = 1.1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 9
	const SIDES := 26
	for r in RINGS + 1:
		for s in SIDES + 1:
			st.add_vertex(_mound(float(r) / RINGS, TAU * float(s % SIDES) / SIDES, size, lumps))
	for r in RINGS:
		for s in SIDES:
			var a: int = r * (SIDES + 1) + s
			var b: int = a + SIDES + 1
			for i in [a, b, a + 1, a + 1, b, b + 1]: st.add_index(i)
	st.generate_normals()
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.name = "Mound"
	body.mesh = st.commit()
	var under: StandardMaterial3D = (hay as StandardMaterial3D).duplicate()
	under.albedo_color = Color(0.74, 0.68, 0.56)               # the shaded straw between the top blades
	body.material_override = under
	root.add_child(body)
	var spots: Array = []
	for i in 1900:
		var out: float = sqrt(rng.randf()) * 1.16                 # past the rim too: pulled straw lies scattered round it
		var turn: float = rng.randf() * TAU
		var at: Vector3 = _mound(minf(out, 1.0), turn, size, lumps)
		if out > 1.0:
			at = Vector3(at.x * out, 0.015, at.z * out)
		spots.append([at, (Vector3(cos(turn), 0.0, sin(turn)) * out + Vector3.UP * (1.25 - minf(out, 1.0))).normalized()])
	root.add_child(straws(spots, hay, rng, 1.6))
	return root


## Straws sticking out of a box of `size` centred on `middle`.
static func bale_straws(middle: Vector3, size: Vector3, hay: Material, seed_value: int) -> MeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var spots: Array = []
	for i in 320:
		var side: int = rng.randi() % 5
		var n: Vector3 = [Vector3.UP, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK][side]
		var p := Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
		for axis in 3:
			if n[axis] != 0.0: p[axis] = n[axis] * 0.5
		spots.append([middle + p * size, n])
	return straws(spots, hay, rng, 1.7)


## One thin bent blade a spot ([where, which way is out]), all in one mesh.
static func straws(spots: Array, hay: Material, rng: RandomNumberGenerator, stand: float = 1.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for spot in spots:
		var n: Vector3 = spot[1]
		var any := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
		var lie: Vector3 = (any - n * any.dot(n)).normalized()
		var run: float = rng.randf_range(0.10, 0.26)
		var wide: Vector3 = n.cross(lie) * rng.randf_range(0.0035, 0.007)
		var a: Vector3 = spot[0] - lie * run * 0.4
		var b: Vector3 = spot[0] + n * run * rng.randf_range(0.08, 0.22) * stand
		var c: Vector3 = b + (lie + n * rng.randf_range(-0.15, 0.5) * stand).normalized() * run * 0.6
		var shade: float = rng.randf_range(0.55, 1.2)
		st.set_color(Color(shade, shade, shade * 0.94))
		st.set_normal(n)
		for v in [a - wide, a + wide, b + wide, a - wide, b + wide, b - wide, b - wide, b + wide, c]: st.add_vertex(v)
	var blades: StandardMaterial3D = (hay as StandardMaterial3D).duplicate()
	blades.cull_mode = BaseMaterial3D.CULL_DISABLED
	blades.vertex_color_use_as_albedo = true
	var mi := MeshInstance3D.new()
	mi.name = "Straws"
	mi.mesh = st.commit()
	mi.material_override = blades
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## A point of the mound: `out` 0 at the crown, 1 at the rim.
static func _mound(out: float, turn: float, size: Vector3, lumps: FastNoiseLite) -> Vector3:
	var way := Vector2(cos(turn), sin(turn))
	var bump: float = lumps.get_noise_3d(way.x * out * 1.5, way.y * out * 1.5, 3.0)
	var rim: float = 1.0 + lumps.get_noise_2d(way.x * 1.4, way.y * 1.4) * 0.16
	var up: float = pow(cos(out * PI * 0.5), 1.05) * (1.0 + bump * 0.22)
	return Vector3(way.x * out * rim * size.x * 0.5, maxf(up, 0.0) * size.y, way.y * out * rim * size.z * 0.5)
