class_name Ep2WoodsRim
extends Node3D
## The back of the bear woods: the lift's stone headhouse he can walk round (spray paint on its back and side walls), and the cliff
## that ends the plateau behind it. Built by WoodsQuadChamber, which asks it where the ground stops and what is solid.

const SPRAY_BACK := "res://src/episode2/extras/woods/spray_28_always_good.png"
const SPRAY_SIDE := "res://src/episode2/extras/woods/spray_cut_the_noise.png"

## The headhouse over the shaft (woods metres): outer stone faces.
const HOUSE_HALF_X := 7.2
const HOUSE_Z0 := -12.3
const HOUSE_Z1 := -5.9
const HOUSE_H := 8.2
## The hill the adit is cut into, either side of it.
const HILL_IN_X := 2.1
const HILL_OUT_X := 9.1
const HILL_Z0 := -6.0
const HILL_Z1 := 2.6
const BODY_R := 0.4

const EDGE_Z := -23.0                     # the plateau ends about here (`edge_z` wavers round it)
## [x, z, size] round the building's foot. The mine mouth's jambs hide them from the lift, whose own view of the wood leaves them out.
const FOOT_BOULDERS := [[-9.5, 2.3, 1.7], [-9.9, -0.6, 1.3], [-9.4, -3.4, 1.9], [-8.6, -6.4, 1.2], [9.5, 2.2, 1.6], [9.8, -1.2, 1.5],
	[9.3, -4.2, 1.2], [-6.2, 3.2, 1.25], [6.3, 3.1, 1.4], [-3.6, 3.0, 0.7], [3.7, 3.1, 0.8]]
const FLOOR_Z := -16.0                    # the forest floor slab stops here; the rim's own strip carries the moss to the edge
const HALF_W := 220.0
const STEP_X := 2.5
const CLIFF_DEPTH := 48.0
const CLIFF_BATTER := 0.10                # metres the face leans out per metre down
const LETHAL_Y := -11.0                   # below this he is not coming back

var _stone: StandardMaterial3D = null
var _faces: Array = []                    # [MeshInstance3D, pbr set, tile, gain] waiting for the streamed sets
var _sprays: Array = []                   # [MeshInstance3D, path] waiting for the streamed paint
var _dress_in: float = 0.0


## Where the plateau stops at `x`.
static func edge_z(x: float) -> float:
	return EDGE_Z + 1.2 * sin(x * 0.13 + 0.4) + 0.7 * sin(x * 0.31 + 1.9) + 0.35 * sin(x * 0.83)


static func over_edge(p: Vector3) -> bool:
	return p.z < edge_z(p.x)


func build(woods: WoodsQuadChamber) -> void:
	name = "WoodsRim"
	_build_plateau(woods)
	if Ep2Slice.due(): await Ep2Slice.next()
	_build_cliff(woods)
	if Ep2Slice.due(): await Ep2Slice.next()
	_build_valley(woods)
	if Ep2Slice.due(): await Ep2Slice.next()
	_build_headhouse(woods)
	for side in [-1.0, 1.0]:
		if Ep2Slice.due(): await Ep2Slice.next()
		_build_hill(side)
	if Ep2Slice.due(): await Ep2Slice.next()
	_dress_edge(woods)
	if Ep2Slice.due(): await Ep2Slice.next()
	for r in solids():
		var box: Rect2 = r
		var h: float = HOUSE_H if box.position.y < -10.0 else 6.0
		woods.shot_line.add_box(Transform3D.IDENTITY, AABB(Vector3(box.position.x, 0.0, box.position.y), Vector3(box.size.x, h, box.size.y)), "Headhouse")
	await dress()


## The footprints (x, z) nobody walks through.
static func solids() -> Array:
	return [Rect2(-HOUSE_HALF_X, HOUSE_Z0, HOUSE_HALF_X * 2.0, HOUSE_Z1 - HOUSE_Z0),
		Rect2(-HILL_OUT_X, HILL_Z0, HILL_OUT_X - HILL_IN_X, HILL_Z1 - HILL_Z0),
		Rect2(HILL_IN_X, HILL_Z0, HILL_OUT_X - HILL_IN_X, HILL_Z1 - HILL_Z0)]


## Keep a body out of the building and, once he has dropped below the lip, out of the cliff.
static func resolve(p: Vector3, body_r: float = BODY_R) -> Vector3:
	var q := p
	if q.y < -0.4:
		q.z = minf(q.z, edge_z(q.x) - 0.5 + q.y * CLIFF_BATTER)
		return q
	for r in solids():
		var b: Rect2 = (r as Rect2).grow(body_r)
		if not b.has_point(Vector2(q.x, q.z)):
			continue
		var left: float = q.x - b.position.x
		var right: float = b.end.x - q.x
		var back: float = q.z - b.position.y
		var front: float = b.end.y - q.z
		var least: float = minf(minf(left, right), minf(back, front))
		if least == left:
			q.x = b.position.x
		elif least == right:
			q.x = b.end.x
		elif least == back:
			q.z = b.position.y
		else:
			q.z = b.end.y
	return q


# --- the plateau's edge, the face below it, the valley ------------------------------------------------------------------------

func _build_plateau(woods: WoodsQuadChamber) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = int(HALF_W * 2.0 / STEP_X)
	for i in n + 1:
		var x: float = -HALF_W + float(i) * STEP_X
		st.add_vertex(Vector3(x, 0.0, FLOOR_Z))
		st.add_vertex(Vector3(x, 0.0, edge_z(x) + 0.5))
		st.add_vertex(Vector3(x, -0.16, edge_z(x)))
		st.add_vertex(Vector3(x, -0.7, edge_z(x) - 0.12))
	_grid_indices(st, n, 4)
	st.generate_normals()
	_mesh(st.commit(), woods._ground_mat, "RimGround")


func _build_cliff(_woods: WoodsQuadChamber) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 28
	noise.frequency = 0.075
	noise.fractal_octaves = 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: int = 22
	var n: int = int(HALF_W * 2.0 / STEP_X)
	for i in n + 1:
		var x: float = -HALF_W + float(i) * STEP_X
		for k in rows:
			var d: float = 0.35 + (CLIFF_DEPTH - 0.35) * pow(float(k) / float(rows - 1), 1.35)
			var amp: float = clampf(d * 0.5, 0.0, 2.2)
			var ledge: float = 0.7 * (fposmod(d * 0.21 + noise.get_noise_2d(x * 0.6, 7.0), 1.0) - 0.5) * clampf(d * 0.4, 0.0, 1.0)
			var z: float = edge_z(x) - 0.05 - d * CLIFF_BATTER + amp * noise.get_noise_2d(x * 1.6, d * 1.9) + ledge
			var shade: float = lerpf(0.95, 0.62, clampf(d / 30.0, 0.0, 1.0)) * (0.86 + 0.28 * noise.get_noise_2d(x * 3.0, d * 3.0))
			st.set_color(Color(shade, shade, shade))
			st.add_vertex(Vector3(x + 0.8 * noise.get_noise_2d(d * 2.0, x * 2.0), -d, z))
	_grid_indices(st, n, rows)
	st.generate_normals()
	var mi := _mesh(st.commit(), _stand_in(Color(0.36, 0.33, 0.29)), "RimCliff")
	_faces.append([mi, "cliff_layered", 7.0, Color(0.23, 0.205, 0.17), true])


## What he sees over the edge: a wooded valley floor far below in the haze, and two ridges behind it.
func _build_valley(woods: WoodsQuadChamber) -> void:
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900.0, 420.0)
	floor_mi.mesh = pm
	floor_mi.material_override = woods._ground_mat
	floor_mi.position = Vector3(0.0, -CLIFF_DEPTH + 1.0, EDGE_Z - 208.0)
	floor_mi.name = "RimValley"
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(floor_mi)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2808
	if woods._kit_meshes.has("Crown") and woods._kit_meshes.has("Trunk"):
		var crowns: Array = []
		var trunks: Array = []
		for i in 170:
			var p := Vector2(rng.randf_range(-150.0, 150.0), EDGE_Z - 16.0 - 170.0 * pow(rng.randf(), 1.3))
			var s: float = rng.randf_range(0.62, 1.0)
			var turn := Basis(Vector3.UP, rng.randf() * TAU)
			crowns.append(Transform3D(turn * Basis.from_scale(Vector3.ONE * s), Vector3(p.x, -CLIFF_DEPTH + 0.8, p.y)))
			trunks.append(Transform3D(turn * Basis.from_scale(Vector3(0.8, 40.0 * s, 0.8)), Vector3(p.x, -CLIFF_DEPTH + 0.8, p.y)))
		for layer in [[woods._kit_meshes["Crown"], crowns, woods._crown_mat], [woods._kit_meshes["Trunk"], trunks, woods._bark_mat]]:
			var mmi: MultiMeshInstance3D = woods._multi(layer[0], layer[1], layer[2], 0.0)
			mmi.name = "RimValleyTrees"
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var noise := FastNoiseLite.new()
	noise.seed = 6
	noise.frequency = 0.011
	noise.fractal_octaves = 5
	for ridge in [[175.0, -20.0, 22.0], [265.0, 6.0, 46.0]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 121:
			var a: float = lerpf(-1.85, 1.85, float(i) / 120.0)            # an arc: it closes the view to both sides of the drop
			var rad: float = float(ridge[0])
			var top: float = float(ridge[1]) + float(ridge[2]) * maxf(0.12, 0.5 + noise.get_noise_2d(a * 210.0, rad))
			top = lerpf(top, -CLIFF_DEPTH, smoothstep(1.3, 1.85, absf(a)))   # both ends run down into the ground
			st.add_vertex(Vector3(rad * sin(a), top, EDGE_Z - rad * cos(a)))
			st.add_vertex(Vector3((rad - 45.0) * sin(a), -CLIFF_DEPTH, EDGE_Z - (rad - 45.0) * cos(a)))
		_grid_indices(st, 120, 2)
		st.generate_normals()
		var m := _stand_in(Color(0.16, 0.21, 0.17))
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mesh(st.commit(), m, "RimRidge").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Rows of `per` vertices, `n` + 1 of them: two triangles a cell, facing away from the plateau.
static func _grid_indices(st: SurfaceTool, n: int, per: int) -> void:
	for i in n:
		for k in per - 1:
			var a: int = i * per + k
			var b: int = a + per
			for v in [a, a + 1, b, b, a + 1, b + 1]:
				st.add_index(v)


## The hillside each side of the adit: weathered rock with a rounded brow, over the plain mass of the mine hut.
func _build_hill(side: float) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = 88 + int(side)
	noise.frequency = 0.22
	noise.fractal_octaves = 4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = 44
	var rows: int = 16
	for i in n + 1:
		var a: float = TAU * float(i) / float(n)
		for k in rows:
			var b: float = PI * 0.5 * float(k) / float(rows - 1)
			var d := Vector3(cos(a) * cos(b), sin(b), sin(a) * cos(b))
			var sup: float = pow(pow(absf(d.x), 4.0) + pow(absf(d.y), 3.0) + pow(absf(d.z), 4.0), -0.27)
			var v := d * sup * Vector3(4.35, 6.9, 5.35)
			v += d * (0.55 * noise.get_noise_3dv(v * 1.4 + Vector3(side * 20.0, 0.0, 0.0)) + 0.12)
			v += Vector3(side * 5.5, -0.15, -1.6)
			v.x = side * maxf(side * v.x, 1.92)
			var shade: float = 0.80 + 0.35 * noise.get_noise_3dv(v * 2.6)
			st.set_color(Color(shade, shade, shade))
			st.add_vertex(v)
	for i in n:
		for k in rows - 1:
			var p: int = i * rows + k
			var q: int = p + rows
			for v in [p, q, p + 1, q, q + 1, p + 1]:
				st.add_index(v)
	st.generate_normals()
	var mi := _mesh(st.commit(), _stand_in(Color(0.36, 0.33, 0.29)), "RimHill")
	_faces.append([mi, "cliff_layered", 4.5, Color(0.15, 0.13, 0.105), true])


# --- the headhouse ----------------------------------------------------------------------------------------------------------

func _build_headhouse(woods: WoodsQuadChamber) -> void:
	var depth: float = HOUSE_Z1 - HOUSE_Z0
	var mid_z: float = (HOUSE_Z0 + HOUSE_Z1) * 0.5
	var timber: StandardMaterial3D = woods._tex(Ep2Interlude.TIMBER_TEX, Color(0.50, 0.42, 0.34), 0.6)
	var walls := _box(Vector3(HOUSE_HALF_X * 2.0, HOUSE_H, depth), Vector3(0.0, HOUSE_H * 0.5, mid_z), _stand_in(Color(0.60, 0.55, 0.46)), "HeadhouseWalls")
	_faces.append([walls, "stone_dressed", 2.9, Color(0.175, 0.155, 0.12), false])
	# a rough plinth, corner quoins and the wall plate under the eaves
	var plinth := _box(Vector3(HOUSE_HALF_X * 2.0 + 0.36, 0.75, depth + 0.36), Vector3(0.0, 0.3, mid_z), _stand_in(Color(0.42, 0.38, 0.31)), "HeadhousePlinth")
	_faces.append([plinth, "stone_rustic", 1.6, Color(0.105, 0.09, 0.066), false])
	for sx in [-1.0, 1.0]:
		for z in [HOUSE_Z0, HOUSE_Z1]:
			var quoin := _box(Vector3(0.62, HOUSE_H, 0.62), Vector3(sx * (HOUSE_HALF_X - 0.2), HOUSE_H * 0.5, z + (0.2 if z == HOUSE_Z0 else -0.2)), _stand_in(Color(0.42, 0.38, 0.31)), "HeadhouseQuoin")
			_faces.append([quoin, "stone_rustic", 1.6, Color(0.12, 0.104, 0.078), false])
	_box(Vector3(HOUSE_HALF_X * 2.0 + 0.5, 0.34, depth + 0.5), Vector3(0.0, HOUSE_H + 0.1, mid_z), timber, "HeadhousePlate")
	# the iron roof: two sheets on a low pitch, rafters showing under the eaves, boarded gables
	var half: float = depth * 0.5 + 0.75
	var pitch: float = 0.46
	var iron := _stand_in(Color(0.44, 0.33, 0.24))
	for s in [-1.0, 1.0]:
		var sheet := _box(Vector3(HOUSE_HALF_X * 2.0 + 1.5, 0.07, half / cos(pitch)), Vector3(0.0, HOUSE_H + 0.25 + tan(pitch) * half * 0.5, mid_z + s * half * 0.5), iron, "HeadhouseRoof")
		sheet.rotation.x = s * pitch
		_faces.append([sheet, "iron_painted", 1.5, Color(0.20, 0.135, 0.085), false])
		for i in 11:
			var rafter := _box(Vector3(0.13, 0.16, half / cos(pitch) - 0.1), Vector3(-HOUSE_HALF_X - 0.35 + float(i) * 1.51, HOUSE_H + 0.13 + tan(pitch) * half * 0.5, mid_z + s * half * 0.5), timber, "HeadhouseRafter")
			rafter.rotation.x = s * pitch
	var gable := SurfaceTool.new()
	gable.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in [-1.0, 1.0]:
		var gx: float = s * (HOUSE_HALF_X - 0.05)
		var tri: Array = [Vector3(gx, HOUSE_H + 0.2, mid_z - half + 0.7), Vector3(gx, HOUSE_H + 0.2 + tan(pitch) * (half - 0.7), mid_z), Vector3(gx, HOUSE_H + 0.2, mid_z + half - 0.7)]
		if s < 0.0:
			tri.reverse()
		for v in tri:
			gable.set_normal(Vector3(s, 0.0, 0.0))
			gable.add_vertex(v)
	_mesh(gable.commit(), timber, "HeadhouseGables")
	# a rusted downpipe on the back wall's corner
	var pipe := _box(Vector3(0.12, HOUSE_H, 0.12), Vector3(-HOUSE_HALF_X + 0.75, HOUSE_H * 0.5, HOUSE_Z0 - 0.09), iron, "HeadhousePipe")
	_faces.append([pipe, "iron_painted", 0.6, Color(0.16, 0.09, 0.05), false])
	# the paint: one line across the back wall, the four lines on the side wall
	_spray(SPRAY_BACK, 11.2, Vector3(0.0, 3.05, HOUSE_Z0 - 0.02), PI)
	_spray(SPRAY_SIDE, 5.0, Vector3(HOUSE_HALF_X + 0.02, 3.0, mid_z - 0.05), PI * 0.5)


## One piece of spray paint `width` metres wide, on the wall face that looks along `yaw`.
func _spray(path: String, width: float, at: Vector3, yaw: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = QuadMesh.new()
	mi.position = at
	mi.rotation.y = yaw
	mi.visible = false
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Spray_" + path.get_file().get_basename()
	mi.set_meta("width", width)
	add_child(mi)
	_sprays.append([mi, path])


## Rocks, ferns' neighbours and a broken guard rail along the drop: he can see where the ground stops.
func _dress_edge(woods: WoodsQuadChamber) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1886
	var rocks: Array = []
	var x: float = -96.0
	while x < 96.0:
		x += rng.randf_range(5.0, 11.0)
		if absf(x) < 3.0:
			continue
		var s: float = rng.randf_range(0.5, 1.35)
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * s), Vector3(x, -0.12, edge_z(x) + 0.9 + rng.randf() * 0.9))
		if woods._place_obstacle(xf, false):
			rocks.append(xf)
	# tumbled boulders at the foot of the hill and the headhouse: no bare box corners on the way round
	for b in FOOT_BOULDERS:
		var bf := Transform3D(Basis(Vector3.UP, float(b[0]) * 2.1) * Basis.from_scale(Vector3(b[2], float(b[2]) * 1.15, b[2])), Vector3(b[0], -0.15, b[1]))
		if woods._place_obstacle(bf, false):
			rocks.append(bf)
	woods._scatter_rocks(rocks)
	var timber: StandardMaterial3D = woods._tex(Ep2Interlude.TIMBER_TEX, Color(0.52, 0.44, 0.36), 1.2)
	for i in 9:
		var px: float = -14.0 + float(i) * 3.5
		if i == 4 or i == 7:
			continue                                     # two bays of the rail have already gone over
		var pz: float = edge_z(px) + 0.75
		var post := _box(Vector3(0.14, 1.25, 0.14), Vector3(px, 0.5, pz), timber, "RimPost")
		post.rotation = Vector3(rng.randf_range(-0.22, 0.05), rng.randf() * 0.6, rng.randf_range(-0.12, 0.12))
		if i in [0, 2, 5]:
			var nx: float = px + 3.5
			var a := Vector3(px, 0.92, pz)
			var c := Vector3(nx, 0.86 if i != 2 else 0.15, edge_z(nx) + 0.75)
			var rail := _box(Vector3(0.07, 0.13, a.distance_to(c)), (a + c) * 0.5, timber, "RimRail")
			rail.basis = Basis.looking_at(c - a, Vector3.UP)


# --- helpers --------------------------------------------------------------------------------------------------------------------

func _stand_in(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	return m


func _mesh(mesh: Mesh, mat: Material, label: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.name = label
	add_child(mi)
	return mi


func _box(size: Vector3, at: Vector3, mat: Material, label: String) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := _mesh(bm, mat, label)
	mi.position = at
	return mi


func is_dressed() -> bool:
	return _faces.is_empty() and _sprays.is_empty()


func tick(delta: float) -> void:
	if is_dressed():
		return
	_dress_in -= delta
	if _dress_in <= 0.0:
		_dress_in = 0.5
		dress()


## Put the streamed stone, iron and paint on, as soon as the extras pack is mounted.
func dress() -> void:
	if Ep2Pbr.available():
		for f in _faces:
			await Ep2Pbr.warm_set(str(f[1]))
			var tone: Color = f[3]
			var m: StandardMaterial3D = Ep2Pbr.make(str(f[1]), tone.linear_to_srgb(), float(f[2]), 0.0, 1.0)
			if m == null:
				return
			if bool(f[4]):
				m = m.duplicate()
				m.vertex_color_use_as_albedo = true
			(f[0] as MeshInstance3D).material_override = m
		_faces.clear()
	for i in range(_sprays.size() - 1, -1, -1):
		if Ep2Slice.due(): await Ep2Slice.next()
		var path: String = _sprays[i][1]
		if not Ep2Extras.has(path):
			continue
		var tex: Texture2D = load(path)
		var mi: MeshInstance3D = _sprays[i][0]
		var width: float = float(mi.get_meta("width"))
		(mi.mesh as QuadMesh).size = Vector2(width, width * float(tex.get_height()) / float(tex.get_width()))
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = tex
		paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED      # flat black in sun and shade: neither the glare nor the haze greys it
		paint.disable_fog = true
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mi.material_override = paint
		mi.visible = true
		_sprays.remove_at(i)
