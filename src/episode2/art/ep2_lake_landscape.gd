class_name Ep2LakeLandscape
extends RefCounted
const KIT := "res://src/episode2/extras/lake/landscape/shore_kit.glb"
## `_compute_ground()` saved by tools/ep2_lake/bake_ground.gd. Re-bake after any change to Ep2LakeLandform's heights or the grid below.
const GROUND := "res://src/episode2/extras/lake/landscape/shore_ground.res"
const FLOOR := "res://src/episode2/assets/woods/tex_woods_floor.jpg"
const BARK := "res://src/episode2/assets/woods/tex_woods_bark.jpg"
const BARK_N := "res://src/episode2/assets/woods/tex_woods_bark_n.png"
const GROUND_ART := [GROUND, FLOOR, BARK_N, "res://src/episode2/assets/textures/tex_gravel.jpg", "res://src/episode2/art/lake_ground.gdshader"]
const BRANCH := "res://src/episode2/assets/woods/tex_woods_branch.png"
var root: Node3D
var flora: Node3D
var upgraded: bool = false
var water_material: ShaderMaterial
var trees: Array[Vector4] = []
var tree_instances: int = 0
var _plants_seeded: bool = false
var _dock: Node3D
var _dock_dressed: bool = false
var _rocks_dressed: bool = false

# The first lake still stands behind the ridge during the return build.
# Share only geometry and let it go when the last lake leaves the tree.
static var _ground_ref: WeakRef

var _ground: ArrayMesh = null

func _ground_mesh() -> ArrayMesh:
	Ep2Slice.hold()
	_grow_ground()
	Ep2Slice.release()
	return _ground


func _grow_ground() -> void:
	_ground = _ground_ref.get_ref() as ArrayMesh if _ground_ref != null else null
	if _ground != null:
		return
	if Ep2Extras.has(GROUND):
		_ground = load(GROUND) as ArrayMesh
	if _ground == null:
		await _compute_ground()
	_ground_ref = weakref(_ground)


func _compute_ground() -> void:
	# Shared corners and their smoothed normals are worked out here, a little per frame: SurfaceTool does each in one long call.
	var points := PackedVector3Array()
	for ix in 151:
		if Ep2Slice.due(): await Ep2Slice.next()
		for iz in 156:
			var px: float = GRID_X0 + ix * 2.0
			var pz: float = GRID_Z0 + iz * 2.0
			points.append(Vector3(px, Ep2LakeLandform.terrain_height(px, pz) - 0.012, pz))
	var corners := PackedInt32Array()
	for ix in 150:
		if Ep2Slice.due(): await Ep2Slice.next()
		for iz in 155:
			var at: int = ix * 156 + iz
			corners.append_array([at, at + 156, at + 1, at + 156, at + 157, at + 1])
	if Ep2Slice.due(): await Ep2Slice.next()
	_build_foot(points, corners)
	var normals := PackedVector3Array()
	normals.resize(points.size())
	for t in range(0, corners.size(), 3):
		if t % 768 == 0 and Ep2Slice.due(): await Ep2Slice.next()
		var p: Vector3 = points[corners[t]]
		var n: Vector3 = (p - points[corners[t + 2]]).cross(p - points[corners[t + 1]]).normalized()
		for k in 3:
			normals[corners[t + k]] += n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		if i % 256 == 0 and Ep2Slice.due(): await Ep2Slice.next()
		st.set_uv(Vector2(points[i].x, points[i].z) * 0.20)
		st.set_normal(normals[i].normalized())
		st.add_vertex(points[i])
	for i in corners.size():
		if i % 1024 == 0 and Ep2Slice.due(): await Ep2Slice.next()
		st.add_index(corners[i])
	if Ep2Slice.due(): await Ep2Slice.next()
	st.generate_tangents()
	if Ep2Slice.due(): await Ep2Slice.next()
	_ground = st.commit()


func build_ground(parent: Node3D) -> void:
	root = parent
	await _grow_ground()
	if Ep2Slice.due(): await Ep2Slice.next()
	var mi := MeshInstance3D.new()
	mi.name = "ShoreAndMountain"
	mi.mesh = _ground
	var m := ShaderMaterial.new()
	m.shader = load("res://src/episode2/art/lake_ground.gdshader")
	m.set_shader_parameter("forest_floor", load(FLOOR))
	m.set_shader_parameter("gravel_tex", load("res://src/episode2/assets/textures/tex_gravel.jpg"))
	m.set_shader_parameter("gravel_normal", load(BARK_N))
	m.set_shader_parameter("trail_cx", Ep2LakeLandform.trail_cx_table())   # J13: the path south of the mouth is the trail's own line
	mi.material_override = m
	root.add_child(mi)

const FOOT_RUN := 2.6
const FOOT_RINGS := 6
const FOOT_FLOOR := -0.35                             # tucked just under the desert floor (y 0) the trail and the road lie on
const GRID_X0 := -130.0
const GRID_X1 := 170.0
const GRID_Z0 := -100.0
const GRID_Z1 := 210.0

func _build_foot(points: PackedVector3Array, corners: PackedInt32Array) -> void:
	var known: Dictionary = {}                          # a foot corner -> its place in `points`; the grid's own edge first
	for i in points.size():
		known[points[i]] = i
	# the grid's edge as one closed loop of 2 m steps, with its outward direction (corners: the diagonal)
	var loop: Array = []
	var x: float = GRID_X0
	while x < GRID_X1:
		loop.append(Vector2(x, GRID_Z0)); x += 2.0
	var z: float = GRID_Z0
	while z < GRID_Z1:
		loop.append(Vector2(GRID_X1, z)); z += 2.0
	x = GRID_X1
	while x > GRID_X0:
		loop.append(Vector2(x, GRID_Z1)); x -= 2.0
	z = GRID_Z1
	while z > GRID_Z0:
		loop.append(Vector2(GRID_X0, z)); z -= 2.0
	var mid := Vector2((GRID_X0 + GRID_X1) * 0.5, (GRID_Z0 + GRID_Z1) * 0.5)
	var rings: Array = []                               # rings[k][i] = Vector3
	for p in loop:
		var q: Vector2 = p
		var out := Vector2(signf(q.x - mid.x) if (q.x == GRID_X0 or q.x == GRID_X1) else 0.0,
			signf(q.y - mid.y) if (q.y == GRID_Z0 or q.y == GRID_Z1) else 0.0).normalized()
		var h: float = Ep2LakeLandform.terrain_height(q.x, q.y) - 0.012
		var run: float = maxf(4.0, (h - FOOT_FLOOR) * FOOT_RUN)
		var col: Array = []
		for k in FOOT_RINGS + 1:
			var t: float = float(k) / float(FOOT_RINGS)
			# a hill's foot: steeper near the top, easing out onto the plain, with a little wander so the skirt is not a ruled cone
			var wobble: float = 1.0 + 0.12 * sin(q.x * 0.09 + q.y * 0.07 + t * 2.0)
			var r: Vector2 = q + out * run * t * wobble
			col.append(Vector3(r.x, lerpf(h, FOOT_FLOOR, 1.0 - pow(1.0 - t, 1.7)) if k > 0 else h, r.y))
		rings.append(col)
	for i in loop.size():
		var a: Array = rings[i]
		var b: Array = rings[(i + 1) % loop.size()]
		if maxf((a[0] as Vector3).y, (b[0] as Vector3).y) < 0.4:
			continue                                      # the ground is already at the desert's height here: no foot to build
		for k in FOOT_RINGS:
			var quad := [a[k], a[k + 1], b[k], b[k], a[k + 1], b[k + 1]]     # the grid's own winding (normals up)
			for v in quad:
				if not known.has(v):
					known[v] = points.size()
					points.append(v)
				corners.append(known[v])


func build_water(sun: DirectionalLight3D) -> void:
	water_material = ShaderMaterial.new()
	water_material.shader = load("res://src/episode2/art/lake_water.gdshader")
	water_material.set_shader_parameter("branch_tex", load(BRANCH))
	water_material.set_shader_parameter("sun_direction", sun.global_transform.basis.z.normalized())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 160:
		var a: float = float(i) / 160.0 * TAU
		var b: float = float(i + 1) / 160.0 * TAU
		for p in [Vector2.ZERO, Vector2(cos(a), sin(a)) * Ep2LakeLandform.rim_radius(a) * 1.11, Vector2(cos(b), sin(b)) * Ep2LakeLandform.rim_radius(b) * 1.11]:
			st.set_normal(Vector3.UP)
			st.set_uv(p * 0.5 + Vector2(0.5, 0.5))
			st.add_vertex(Vector3(Ep2LakeLandform.CENTER_X + p.x * Ep2LakeLandform.RADIUS_X, -0.18, 20 + p.y * Ep2LakeLandform.RADIUS_Z))
	var lake := MeshInstance3D.new()
	lake.name = "StillWater"
	lake.mesh = st.commit()
	lake.material_override = water_material
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(lake)
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 51:
		for uv in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 0), Vector2(1, 1), Vector2(-1, 1)]:
			var z: float = 44.0 + (float(i) + uv.y) * 2.0
			var x: float = Ep2LakeLandform.flow_center(z) + uv.x * (Ep2LakeLandform.flow_width(z) + 2.5)
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2((uv.x + 1.0) * 0.5, z / 100.0))
			st.add_vertex(Vector3(x, -0.175, z))
	var river := MeshInstance3D.new()
	river.name = "Day88Outflow"
	river.mesh = st.commit()
	river.material_override = water_material
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(river)

func _foliage(texture_path: String, height: float, sway: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/episode2/art/lake_foliage.gdshader")
	m.set_shader_parameter("albedo_tex", load(texture_path))
	m.set_shader_parameter("bend_height", height)
	m.set_shader_parameter("sway", sway)
	return m

func _bark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load(BARK)
	m.albedo_color = Color(0.78, 0.74, 0.65)
	m.normal_enabled = true
	m.normal_texture = load(BARK_N)
	m.normal_scale = 0.7
	m.roughness = 0.94
	return m

func _instances(parent: Node3D, mesh: Mesh, transforms: Array, material: Material, name: String, tones: Array = []) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, tones[i] if i < tones.size() else Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.name = name
	mi.multimesh = mm
	mi.material_override = material
	parent.add_child(mi)
	return mi

func build_vegetation(parent: Node3D) -> void:
	root = parent
	if flora != null:
		flora.free()
	flora = Node3D.new()
	flora.name = "LakeWoodland"
	root.add_child(flora)
	upgraded = Ep2Extras.has(KIT)
	await Ep2Slice.warm(KIT if upgraded else "res://src/episode2/assets/woods/forest_kit.glb")
	var kit: Node3D = (load(KIT if upgraded else "res://src/episode2/assets/woods/forest_kit.glb") as PackedScene).instantiate() as Node3D
	var rng := RandomNumberGenerator.new()
	rng.seed = 882727
	var layouts: Array = [[], [], []]
	var tones: Array = [[], [], []]
	trees.clear()
	# Unequal groves with an open, readable water/dock view; keep the whole
	# walked corridor and the narrow outflow free of trunks.
	for i in 175:
		if Ep2Slice.due(): await Ep2Slice.next()
		var a: float = rng.randf_range(-PI, PI)
		var radius: float = rng.randf_range(1.17, 1.58) if i < 125 else rng.randf_range(1.60, 2.65)
		var x: float = Ep2LakeLandform.CENTER_X + cos(a) * 57.0 * radius
		var z: float = 20.0 + sin(a) * 48.0 * radius
		if i < 6:
			x = -17.0 - float(i % 2) * 3.0
			z = -8.0 + float(i) * 13.0
		# Continue the woodland downstream; avoid both the channel and the
		# overlook's near-camera crown envelope.
		if i >= 145:
			z = rng.randf_range(64.0, 140.0)
			x = Ep2LakeLandform.flow_center(z) + (-1.0 if i % 2 == 0 else 1.0) * rng.randf_range(12.0, 27.0)
		# A shore-facing opening, visible from the final mounted approach.
		if z < -12.0 and x > -18.0 and x < 65.0: continue
		if Ep2LakeLandform.cabin_clearance(x, z): continue
		if x > -25.0 and x < 10.0 and z > 51.0 and z < 73.0: continue
		if (x > -16.0 and x < -1.5) or (z > 45.0 and absf(x - Ep2LakeLandform.flow_center(z)) < 11.0): continue
		if radius < 1.45 and sin(a * 5.0 + 0.6) > 0.6 and i % 3 != 0: continue
		var kind: int = i % 3
		var h: float = rng.randf_range(9.0, 19.0) if kind != 2 else rng.randf_range(4.5, 8.5)
		var y: float = Ep2LakeLandform.terrain_height(x, z)
		var authored_h: float = [12.0, 14.0, 7.0][kind]
		var xf := Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * h / authored_h), Vector3(x, y - 0.04, z))
		var shade: float = rng.randf_range(0.82, 1.08)
		if Ep2LakeLandform.road_cut(x, z) > 0.05: continue
		layouts[kind].append(xf)
		tones[kind].append(Color(shade, shade, shade * 0.96))
		if radius < 1.50 and trees.size() < 16: trees.append(Vector4(x, z, y + h, h * 0.23))
	# Deliberate fir backdrop: outside both the building and crown-clearance envelope.
	for spec in [[-33.0,8.0,0,16.0],[-34.0,18.0,1,18.0],[-29.0,26.0,0,14.0],[-22.0,25.0,2,7.0],[-29.0,0.0,1,17.0],[-19.0,1.0,2,6.0]]:
		var kind: int = int(spec[2])
		var p := Vector3(float(spec[0]), Ep2LakeLandform.terrain_height(float(spec[0]),float(spec[1]))-.04,float(spec[1]))
		var xf := Transform3D(Basis(Vector3.UP,rng.randf_range(-PI,PI)).scaled(Vector3.ONE*float(spec[3])/float([12.0,14.0,7.0][kind])),p)
		layouts[kind].append(xf)
		tones[kind].append(Color(.92,.95,.88))
	tree_instances = 0
	for kind in 3:
		var prefix: String = ["FirA", "FirB", "YoungFir"][kind]
		if upgraded:
			for piece in ["Wood", "Needles"]:
				var template := kit.find_child(prefix + "_" + piece, true, false) as MeshInstance3D
				_instances(flora, template.mesh, layouts[kind], _bark() if piece == "Wood" else _foliage(BRANCH, [12.0, 14.0, 7.0][kind], 0.10), prefix + "_" + piece, tones[kind])
		else:
			# Existing art remains as a complete download fallback.
			for piece in ["Trunk", "Crown"]:
				var template := kit.find_child(piece, true, false) as MeshInstance3D
				var fallback: Array = []
				for tr in layouts[kind]:
					var xf: Transform3D = tr
					xf.basis = xf.basis.scaled(Vector3(0.3, [12.0, 14.0, 7.0][kind], 0.3) if piece == "Trunk" else Vector3.ONE * [12.0, 14.0, 7.0][kind] / 40.0)
					fallback.append(xf)
				_instances(flora, template.mesh, fallback, _bark() if piece == "Trunk" else _foliage(BRANCH, 40.0, 0.16), prefix + "_" + piece, tones[kind])
		tree_instances += layouts[kind].size()
	if water_material != null:
		var reflections := PackedVector4Array()
		for tr in trees: reflections.append(tr)
		while reflections.size() < 16: reflections.append(Vector4.ZERO)
		water_material.set_shader_parameter("trees", reflections)
		water_material.set_shader_parameter("tree_count", trees.size())
	if upgraded: _understory(kit, rng)
	kit.free()
	if not _plants_seeded:
		_shore_rocks_and_logs(rng)
		_plants_seeded = true
		if Ep2Pbr.available(): _dress_rocks()

func refresh_streamed() -> void:
	if not upgraded and Ep2Extras.has(KIT): build_vegetation(root)
	if Ep2Pbr.available():
		if _dock != null and not _dock_dressed: _dress_dock()
		if not _rocks_dressed: _dress_rocks()

func register_dock(dock: Node3D) -> void:
	_dock = dock
	if Ep2Pbr.available(): _dress_dock()

func _dress_dock() -> void:
	for node in _dock.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var base := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if base != null and base.resource_name.begins_with("Aged cedar"):
				mi.set_surface_override_material(i, Ep2Pbr.make("planks_weathered", Color(.48, .35, .23).srgb_to_linear(), .90))
	_dock_dressed = true

func _dress_rocks() -> void:
	if root == null: return
	for node in root.find_children("BankGranite_*", "Node3D", true, false):
		for child in node.find_children("*", "MeshInstance3D", true, false):
			var stone := StandardMaterial3D.new()
			stone.albedo_texture = load("res://src/episode2/extras/pbr/stone_rustic/albedo.jpg")
			stone.albedo_color = Color(.50, .53, .48)
			stone.normal_enabled = true
			stone.normal_texture = load("res://src/episode2/extras/pbr/stone_rustic/normal.jpg")
			stone.normal_scale = .4
			stone.roughness = .94
			child.material_override = stone
	_rocks_dressed = true

func _understory(kit: Node3D, rng: RandomNumberGenerator) -> void:
	for variant in 2:
		var transforms: Array = []
		for i in 38:
			var a: float = rng.randf_range(-PI, PI)
			var r: float = rng.randf_range(0.99, 1.075) * Ep2LakeLandform.rim_radius(a)
			var x: float = Ep2LakeLandform.CENTER_X + cos(a) * Ep2LakeLandform.RADIUS_X * r
			var z: float = 20 + sin(a) * Ep2LakeLandform.RADIUS_Z * r
			if x < -2.5 or (z > 45 and absf(x - Ep2LakeLandform.flow_center(z)) < 8) or (x > -5 and x < 6 and z > 7 and z < 17): continue
			var s: float = rng.randf_range(.65, 1.2)
			transforms.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3.ONE * s), Vector3(x, Ep2LakeLandform.terrain_height(x, z) - 0.03, z)))
		for part in ["Blade", "Seed"]:
			var template := kit.find_child("Rush" + str(variant) + "_" + part, true, false) as MeshInstance3D
			_instances(flora, template.mesh, transforms, null, "BankRush" + str(variant) + part)
	var fern_kit: Node3D = (load("res://src/episode2/assets/woods/forest_kit.glb") as PackedScene).instantiate() as Node3D
	var fern := fern_kit.find_child("Fern", true, false) as MeshInstance3D
	var transforms: Array = []
	for i in 360:
		var x: float = rng.randf_range(-29.0, 63.0) if i > 110 else rng.randf_range(-21.0, -14.2)
		var z: float = rng.randf_range(-22.0, 73.0)
		if i >= 280:
			x = rng.randf_range(-6.0, -3.0)
			if absf(z - 8.0) < 3 or absf(z - 17.0) < 3: continue
		elif Ep2LakeLandform.lake_radius(x, z) < 1.11 or (x > -14 and x < -2.5): continue
		if Ep2LakeLandform.cabin_clearance(x, z): continue
		var s: float = rng.randf_range(.55, 1.25) * (.58 if i >= 280 else 1.0)
		var fern_xf := Transform3D(Basis(Vector3.UP, rng.randf_range(-PI, PI)).scaled(Vector3.ONE * s), Vector3(x, Ep2LakeLandform.terrain_height(x, z), z))
		if _on_auction_road(x, z): continue                          # after its draws: the other ferns keep their places
		transforms.append(fern_xf)
	var fern_material := _foliage("res://src/episode2/assets/woods/tex_woods_fern.png", 1.0, .045)
	fern_material.set_shader_parameter("tint", Color(.58,.70,.51))
	_instances(flora, fern.mesh, transforms, fern_material, "ShoreFerns")
	fern_kit.free()

## The auction road's strip and its shoulders, from the signpost on: nothing stands or lies across it.
static func _on_auction_road(x: float, z: float) -> bool:
	var f: Vector2 = Ep2LakeLandform.road_frame(x, z)
	return f.x > -4.0 and absf(f.y) < AuctionRoadChamber.ROAD_HALF + 3.0


func _shore_rocks_and_logs(rng: RandomNumberGenerator) -> void:
	var packed := load("res://src/episode2/assets/woods/woods_rock.glb") as PackedScene
	for i in 55:
		var a: float = rng.randf_range(-PI, PI)
		var r: float = rng.randf_range(1.01, 1.17) * Ep2LakeLandform.rim_radius(a)
		var x: float = Ep2LakeLandform.CENTER_X + cos(a) * Ep2LakeLandform.RADIUS_X * r
		var z: float = 20 + sin(a) * Ep2LakeLandform.RADIUS_Z * r
		if x < -2.5 or (z > 44 and absf(x - Ep2LakeLandform.flow_center(z)) < 10) or (x > -5 and x < 6 and z > 7 and z < 17): continue
		var rock := packed.instantiate() as Node3D
		rock.name = "BankGranite_" + str(i)
		rock.position = Vector3(x, Ep2LakeLandform.terrain_height(x, z) - .22, z)
		rock.rotation.y = rng.randf_range(-PI, PI)
		var s: float = rng.randf_range(.22, 1.25)
		rock.scale = Vector3(s, s * rng.randf_range(.6, 1.0), s)
		if _on_auction_road(x, z):                                   # after its draws: the other rocks keep their places
			rock.free()
			continue
		root.add_child(rock)
		for node in rock.find_children("*", "MeshInstance3D", true, false):
			var stone := StandardMaterial3D.new()
			stone.albedo_texture = load(FLOOR)
			stone.albedo_color = Color(0.45, 0.47, 0.40)
			stone.roughness = 0.93
			node.material_override = stone
	if Ep2Extras.has(KIT):
		var kit: Node3D = (load(KIT) as PackedScene).instantiate() as Node3D
		var template := kit.find_child("Driftwood", true, false) as MeshInstance3D
		for pos in [Vector2(-1.0, -2.0), Vector2(7.0, -11.0), Vector2(51.0, 31.0), Vector2(44.0, 49.0)]:
			var log_piece := MeshInstance3D.new()
			log_piece.name = "WeatheredShoreLog"
			log_piece.mesh = template.mesh
			log_piece.material_override = _bark()
			log_piece.position = Vector3(pos.x, Ep2LakeLandform.terrain_height(pos.x, pos.y), pos.y)
			log_piece.rotation.y = rng.randf_range(-PI, PI)
			if _on_auction_road(pos.x, pos.y):                     # (7, -11) lay across the road's first metres
				log_piece.free()
				continue
			root.add_child(log_piece)
		kit.free()
