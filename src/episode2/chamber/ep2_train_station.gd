class_name Ep2TrainStation
extends RefCounted
## GoldMine Station: the 1870s timber rail stop at the end of the carriage road from the auction hall, on the gold train's line.
## Station frame: origin at FRAME (house-local, the platform's middle), +X down the rails, +Z from the depot across the platform
## to the track. Everything here is house-local through FRAME - the road ribbon is built in the house frame under `ground`.

const FRAME := Vector3(150.0, 0.0, 201.0)
const RAIL_Z := 205.0
const RAIL_X := Vector2(20.0, 320.0)
const TRAIN_AT := Vector3(140.0, 0.6, 205.0)
const TRACK_LZ := 4.0                                 # the track's centre, station-local
const PLAT_X0 := -16.5
const PLAT_X1 := 11.5
const PLAT_Z0 := -2.1
const PLAT_Z1 := 2.1
const PLAT_Y := 0.8                                   # platform top
const D_X0 := -15.0                                   # the depot: waiting room + ticket office
const D_X1 := -2.5
const D_Z0 := -7.85
const D_Z1 := -2.05
const D_TOP := 4.7                                    # wall plate
const D_RIDGE_Y := 7.0
const D_ZC := -4.95                                   # middle of the roof (fixed once the walls are set)
const F_X0 := 4.6                                     # the freight house
const F_X1 := 11.0
const F_Z0 := -7.2
const F_Z1 := -2.05
const F_TOP := 3.85
const F_RIDGE_Y := 5.45
const F_ZC := -4.625
const TOWER := Vector3(18.4, 0.0, -5.2)
const SIGNAL := Vector3(16.6, 0.0, 7.4)
## The carriage road from the auction grounds to the station forecourt (house frame x/z): the gang's way, drawn and kept walkable.
const ROAD: Array = [Vector2(5.0, -16.0), Vector2(10.5, -9.5), Vector2(14.2, -2.5), Vector2(16.2, 5.0), Vector2(17.2, 15.0),
	Vector2(18.0, 26.0), Vector2(19.2, 35.0), Vector2(21.5, 45.0), Vector2(30.0, 61.0), Vector2(46.0, 80.0), Vector2(68.0, 104.0),
	Vector2(95.0, 134.0), Vector2(118.0, 160.0), Vector2(137.0, 182.0), Vector2(148.5, 192.5), Vector2(151.0, 196.0)]
const ROAD_W := 9.0
const FORECOURT := Rect2(131.0, 176.5, 35.5, 21.8)    # house frame x/z: the dirt apron and open ground in front of the platform
const DUST_TINT := Vector3(0.58, 0.40, 0.25)
const RUT_DARK := 0.24
const INK_DARK := Color(0.10, 0.14, 0.12)
const INK_GOLD := Color(0.96, 0.80, 0.42)

static var _mats: Dictionary = {}
static var _road: PackedVector3Array = PackedVector3Array()
static var _road_arc: PackedFloat32Array = PackedFloat32Array()


## The road's centre line in the house frame, smoothed (1.5 m steps).
static func road_line() -> PackedVector3Array:
	if _road.is_empty():
		_road = Ep2LakeRoad.smooth(ROAD.duplicate(), 2.0)
		_road_arc = PackedFloat32Array([0.0])
		for i in range(1, _road.size()):
			_road_arc.append(_road_arc[-1] + Vector2(_road[i].x - _road[i - 1].x, _road[i].z - _road[i - 1].z).length())
	return _road


static func _nearest_on(points: PackedVector3Array, l: Vector3) -> Vector3:
	var best := Vector3.INF
	var least: float = INF
	var flat := Vector3(l.x, 0.0, l.z)
	for i in range(1, points.size()):
		var q: Vector3 = Geometry3D.get_closest_point_to_segment(flat, points[i - 1], points[i])
		var d: float = q.distance_squared_to(flat)
		if d < least:
			least = d
			best = q
	return best


# ---------------------------------------------------------------- the road and the forecourt

## The carriage road from the auction grounds to the station, its forecourt apron, and the kerb stones and lamps that mark it.
## Built under `parent` in the house frame (the auction road's ground node).
static func build_road(parent: Node3D, far: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "StationRoad"
	parent.add_child(root)
	var dust: ShaderMaterial = Ep2LakeRoad.dirt_road_material()
	dust.set_shader_parameter("dust_tint", DUST_TINT)
	dust.set_shader_parameter("rut_dark", RUT_DARK)
	Ep2LakeRoad.ribbon(root, road_line(), ROAD_W, dust, 0.022).name = "StationRoadRibbon"
	if Ep2Slice.due(): await Ep2Slice.next()
	var apron := MeshInstance3D.new()
	apron.name = "StationForecourt"
	var pm := PlaneMesh.new()
	pm.size = Vector2(35.0, 21.0)
	apron.mesh = pm
	apron.material_override = dust
	apron.position = Vector3(148.2, 0.014, 187.2)
	apron.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(apron)
	if not far:
		_road_props(root)
	return root


## Lamp posts on the last stretch before the station, a few kerb stones, and the station name at the forecourt mouth.
static func _road_props(root: Node3D) -> void:
	var m: Dictionary = _materials()
	var lamps: Array = [[Vector2(126.5, 169.0), 2.8], [Vector2(140.5, 183.5), 2.8]]
	for e in lamps:
		var c: Vector2 = e[0]
		_build_lamp(root, "ApproachLamp", Vector3(c.x, 0.0, c.y), float(e[1]), m, false)
	var wood: StandardMaterial3D = m["timber"]
	Ep2Signpost.standard(root, "GOLDMINE STATION  >", Vector3(133.5, 0.0, 169.5), 0.63, 3.3, wood, 2.0, 0.52, 2.7)
	# whitewashed kerb stones along the station-side edge of the last 70 m
	var stones: Array = []
	var line: PackedVector3Array = road_line()
	var acc: float = 0.0
	for i in range(1, line.size()):
		var a: Vector3 = line[i - 1]
		var b: Vector3 = line[i]
		var seg: float = Vector2(b.x - a.x, b.z - a.z).length()
		if seg < 0.01:
			continue
		if acc + seg > _road_arc[-1] - 78.0 and acc > 40.0:
			var t: Vector3 = (b - a).normalized()
			var side := Vector3(t.z, 0.0, -t.x)
			var pos: Vector3 = a.lerp(b, 0.5) + side * (ROAD_W * 0.5 + 0.5)
			stones.append(Transform3D(Basis(Vector3.UP, atan2(t.x, t.z)) * Basis.from_scale(Vector3(0.26, 0.30, 0.62 + 0.1 * sin(acc))), pos + Vector3.UP * 0.11))
		acc += seg
	if not stones.is_empty():
		_many(root, "ApproachKerbs", _box_mesh(Vector3.ONE), stones, m["cream"])
	if Ep2Slice.due(): await Ep2Slice.next()


# ---------------------------------------------------------------- the station

## Build under `parent` (house-local origin, the getaway's "HeistTrain" node). Returns the station root, already at FRAME.
static func build(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "GoldMineStation"
	root.position = FRAME
	parent.add_child(root)
	var m: Dictionary = _materials()
	_track(root, m)
	if Ep2Slice.due(): await Ep2Slice.next()
	_platform(root, m)
	_depot(root, m)
	if Ep2Slice.due(): await Ep2Slice.next()
	_freight(root, m)
	_water_tower(root, m)
	_signal(root, m)
	if Ep2Slice.due(): await Ep2Slice.next()
	_telegraph(root, m)
	_lamps(root, m)
	_furniture(root, m)
	_signs(root, m)
	_fence(root, m)
	return root


## Built for the town's skyline copy (`Ep2AuctionFar`): the tall landmark shapes only, no lights, no particles, no shadows.
static func build_far(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "GoldMineStationFar"
	root.position = FRAME
	parent.add_child(root)
	var m: Dictionary = _materials()
	_track(root, m, true)
	_platform(root, m, true)
	_depot(root, m, true)
	_freight(root, m, true)
	_water_tower(root, m, true)
	_signal(root, m, true)
	_telegraph(root, m, true)
	for mi in root.find_children("*", "GeometryInstance3D", true, false):
		(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


static func _materials() -> Dictionary:
	if not _mats.is_empty():
		return _mats
	var d := {}
	d["siding"] = Ep2GoldTown._tex_mat("tex_siding.jpg", Color(0.19, 0.27, 0.22), 0.45, Ep2GoldTown.PLANK_TEX)      # GoldMine green clapboard
	d["cream"] = Ep2GoldTown._tex_mat("tex_siding.jpg", Color(0.92, 0.86, 0.72), 0.45, Ep2GoldTown.PLANK_TEX)     # warm painted trim
	d["red"] = Ep2GoldTown._tex_mat("tex_siding.jpg", Color(0.52, 0.27, 0.19), 0.45, Ep2GoldTown.PLANK_TEX)       # freight house boards
	d["roof"] = Ep2GoldTown._tex_mat("tex_roof.jpg", Color(0.66, 0.70, 0.68), 0.35)                                # tin roof
	(d["roof"] as StandardMaterial3D).metallic = 0.28
	(d["roof"] as StandardMaterial3D).roughness = 0.42
	d["timber"] = Ep2GoldTown._tex_mat("tex_siding.jpg", Color(0.50, 0.36, 0.24), 0.7, Ep2GoldTown.TIMBER_TEX)
	d["timber_dark"] = Ep2GoldTown._tex_mat("", Color(0.24, 0.17, 0.12), 0.8, Ep2GoldTown.TIMBER_TEX)
	d["planks"] = Ep2GoldTown._tex_mat("tex_siding.jpg", Color(0.58, 0.45, 0.32), 0.6, Ep2GoldTown.PLANK_TEX)
	d["deck"] = Ep2GoldTown._tex_mat("tex_siding.jpg", Color(0.62, 0.50, 0.36), 0.55, Ep2GoldTown.PLANK_TEX)
	var stone: Material = Ep2Pbr.make("stone_rustic", Color(0.60, 0.56, 0.50), 1.3)
	if stone == null:
		stone = Ep2GoldTown._tex_mat("tex_sandstone.jpg", Color(0.70, 0.65, 0.58), 0.9)
	d["stone"] = stone
	var brick: Material = Ep2Pbr.make("brick_red", Color(0.50, 0.26, 0.16), 0.8)
	if brick == null:
		brick = _plain(Color(0.48, 0.26, 0.16), 0.9)
	d["brick"] = brick
	d["gold"] = _gold(Color(0.92, 0.68, 0.24), 0.78, 0.30)
	d["brass"] = _gold(Color(0.84, 0.64, 0.30), 0.85, 0.26)
	d["steel"] = _gold(Color(0.60, 0.60, 0.63), 0.85, 0.34)
	d["rail"] = _plain(Color(0.24, 0.22, 0.21), 0.62, 0.55)
	d["iron"] = _plain(Color(0.13, 0.14, 0.15), 0.55, 0.45)
	d["coal"] = _plain(Color(0.055, 0.055, 0.06), 0.75, 0.1)
	d["ballast"] = _ballast()
	d["sleeper"] = _plain(Color(0.20, 0.15, 0.11), 0.95)
	d["glass"] = _glow(Color(0.95, 0.72, 0.40), Color(1.0, 0.64, 0.28), 0.85, 0.22)
	d["lantern"] = _glow(Color(1.0, 0.82, 0.52), Color(1.0, 0.70, 0.34), 2.3, 0.2)
	d["dark"] = _plain(Color(0.05, 0.05, 0.05), 0.95)
	d["red_cloth"] = _plain(Color(0.66, 0.11, 0.08), 0.9)
	d["white_cloth"] = _plain(Color(0.90, 0.88, 0.82), 0.9)
	d["red_lens"] = _glow(Color(0.90, 0.20, 0.12), Color(1.0, 0.16, 0.08), 2.0, 0.3)
	d["board_cream"] = _plain(Color(0.90, 0.85, 0.72), 0.82)
	d["board_green"] = _plain(Color(0.10, 0.17, 0.13), 0.8)
	d["board_dark"] = _plain(Color(0.11, 0.10, 0.09), 0.85)
	d["white_paint"] = _plain(Color(0.88, 0.85, 0.78), 0.9)
	d["leather"] = _plain(Color(0.34, 0.23, 0.14), 0.85)
	d["burlap"] = _plain(Color(0.56, 0.48, 0.35), 0.97)
	d["wire"] = _plain(Color(0.08, 0.08, 0.09), 0.8)
	d["ink_dark"] = _ink(INK_DARK)
	d["ink_gold"] = _ink(INK_GOLD)
	_mats = d
	return d


static func _plain(c: Color, rough: float = 0.9, metal: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = rough
	mat.metallic = metal
	return mat


static func _gold(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var mat := _plain(c, rough, metal)
	mat.emission_enabled = true
	mat.emission = c * 0.18
	return mat


static func _glow(c: Color, e: Color, energy: float, rough: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = rough
	mat.emission_enabled = true
	mat.emission = e
	mat.emission_energy_multiplier = energy
	return mat


static func _ink(c: Color) -> StandardMaterial3D:
	var mat := _plain(c, 0.85)
	return mat


static func _ballast() -> StandardMaterial3D:
	var mat: StandardMaterial3D = Ep2Pbr.make("stone_dressed", Color(0.44, 0.40, 0.36), 1.1)
	if mat != null:
		return mat
	return _plain(Color(0.44, 0.40, 0.36), 0.98)


# ---------------------------------------------------------------- primitives

static func _mi(parent: Node3D, nm: String, mesh: Mesh, at: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.rotation = rot
	parent.add_child(mi)
	return mi


static func _box_mesh(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


static func _box(parent: Node3D, nm: String, size: Vector3, at: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _mi(parent, nm, _box_mesh(size), at, mat, rot)


static func _cyl_mesh(top: float, bottom: float, height: float, segs: int = 12) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = segs
	c.rings = 1
	return c


static func _cyl(parent: Node3D, nm: String, top: float, bottom: float, height: float, at: Vector3, mat: Material, segs: int = 12, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return _mi(parent, nm, _cyl_mesh(top, bottom, height, segs), at, mat, rot)


static func _many(parent: Node3D, nm: String, mesh: Mesh, xforms: Array, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var node := MultiMeshInstance3D.new()
	node.name = nm
	node.multimesh = mm
	node.material_override = mat
	parent.add_child(node)
	return node


static func _sign(parent: Node3D, words: String, size: Vector3, at: Vector3, yaw: float, board: Material, ink: Color, two_sided: bool = true) -> TextMesh:
	var h := Node3D.new()
	h.name = "Board_" + words.strip_edges().replace(" ", "_").replace(">", "").left(18)
	h.position = at
	h.rotation.y = yaw
	parent.add_child(h)
	return Ep2Signpost.board(h, size, Vector3.ZERO, board, words, ink, two_sided)


## A beam between two points (a wire, a brace, a rail of the canopy).
static func _beam(parent: Node3D, nm: String, a: Vector3, b: Vector3, thick: float, mat: Material) -> MeshInstance3D:
	var d: Vector3 = b - a
	var length: float = d.length()
	var mi := _box(parent, nm, Vector3(thick, thick, length), (a + b) * 0.5, mat)
	if length > 0.001:
		var dir: Vector3 = d / length
		var up: Vector3 = Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
		var right: Vector3 = dir.cross(up).normalized()
		var up2: Vector3 = right.cross(dir).normalized()
		mi.transform = Transform3D(Basis(right, up2, dir), (a + b) * 0.5)
	return mi


# ---------------------------------------------------------------- the line

static func _track(root: Node3D, m: Dictionary, far: bool = false) -> void:
	var length: float = RAIL_X.y - RAIL_X.x
	var mid: float = (RAIL_X.x + RAIL_X.y) * 0.5 - FRAME.x       # 20
	# ballast bed (wider shoulders than the old strip: it reads as a railway from far off)
	_box(root, "Ballast", Vector3(length, 0.26, 5.2), Vector3(mid, 0.13, TRACK_LZ), m["ballast"])
	if not far:
		# sleepers: one multimesh, every 0.72 m
		var ties: Array = []
		var x: float = -length * 0.5 + 0.6
		while x < length * 0.5:
			ties.append(Transform3D(Basis(Vector3.UP, 0.02 * sin(x * 0.7)), Vector3(mid + x, 0.31, TRACK_LZ)))
			x += 0.72
		_many(root, "Sleepers", _box_mesh(Vector3(0.24, 0.16, 2.7)), ties, m["sleeper"])
	for side in [-0.78, 0.78]:
		_box(root, "Rail", Vector3(length, 0.12, 0.12), Vector3(mid, 0.50, TRACK_LZ + float(side)), m["rail"])
		_box(root, "RailHead", Vector3(length, 0.05, 0.075), Vector3(mid, 0.58, TRACK_LZ + float(side)), m["steel"])
	if far:
		return
	# a short siding behind the platform with an ore cart on it: the line is a working line, not a stage
	var sx: float = 24.0
	var sz: float = 11.8
	_box(root, "SidingBallast", Vector3(34.0, 0.2, 2.8), Vector3(sx, 0.10, sz), m["ballast"])
	for side in [-0.62, 0.62]:
		_box(root, "SidingRail", Vector3(34.0, 0.10, 0.09), Vector3(sx, 0.46, sz + float(side)), m["rail"])
	var ties2: Array = []
	var x2: float = sx - 16.0
	while x2 < sx + 16.0:
		ties2.append(Transform3D(Basis.IDENTITY, Vector3(x2, 0.29, sz)))
		x2 += 0.8
	_many(root, "SidingSleepers", _box_mesh(Vector3(0.2, 0.13, 2.1)), ties2, m["sleeper"])
	_ore_cart(root, Vector3(sx - 7.5, 0.30, sz), m)


## A gold-ore wagon on the siding: timber box, iron wheels, a heaped load with gold flecks.
static func _ore_cart(root: Node3D, at: Vector3, m: Dictionary) -> void:
	var c := Node3D.new()
	c.name = "OreCart"
	c.position = at
	root.add_child(c)
	_box(c, "Bed", Vector3(1.7, 0.16, 1.15), Vector3(0, 0.42, 0), m["timber_dark"])
	_box(c, "WallL", Vector3(1.7, 0.62, 0.08), Vector3(0, 0.78, 0.55), m["red"])
	_box(c, "WallR", Vector3(1.7, 0.62, 0.08), Vector3(0, 0.78, -0.55), m["red"])
	_box(c, "WallA", Vector3(0.08, 0.62, 1.15), Vector3(0.83, 0.78, 0), m["red"])
	_box(c, "WallB", Vector3(0.08, 0.62, 1.15), Vector3(-0.83, 0.78, 0), m["red"])
	_box(c, "GoldBand", Vector3(1.74, 0.07, 1.19), Vector3(0, 1.04, 0), m["gold"])
	for wx in [-0.52, 0.52]:
		for wz in [-0.62, 0.62]:
			_cyl(c, "Wheel", 0.26, 0.26, 0.10, Vector3(wx, 0.10, wz), m["iron"], 12, Vector3(PI * 0.5, 0, 0))
	var heap := SphereMesh.new()
	heap.radius = 0.55
	heap.height = 0.62
	heap.radial_segments = 10
	heap.rings = 5
	var mi := _mi(c, "Ore", heap, Vector3(0, 1.06, 0), m["gold"])
	mi.scale = Vector3(1.45, 0.55, 0.95)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- platform

static func _platform(root: Node3D, m: Dictionary, far: bool = false) -> void:
	var cx: float = (PLAT_X0 + PLAT_X1) * 0.5
	var len_x: float = PLAT_X1 - PLAT_X0
	_box(root, "PlatformPlinth", Vector3(len_x + 0.2, PLAT_Y - 0.10, 4.3), Vector3(cx, (PLAT_Y - 0.10) * 0.5, 0.0), m["stone"])
	_box(root, "PlatformDeck", Vector3(len_x, 0.10, 4.2), Vector3(cx, PLAT_Y - 0.05, 0.0), m["deck"])
	_box(root, "PlatformEdge", Vector3(len_x, 0.07, 0.24), Vector3(cx, PLAT_Y - 0.005, PLAT_Z1 - 0.10), m["cream"])
	_box(root, "PlatformKerb", Vector3(0.22, 0.07, 4.2), Vector3(PLAT_X0 + 0.11, PLAT_Y - 0.005, 0.0), m["cream"])
	_box(root, "PlatformKerbE", Vector3(0.22, 0.07, 4.2), Vector3(PLAT_X1 - 0.11, PLAT_Y - 0.005, 0.0), m["cream"])
	# west ramp down to the yard
	var rise: float = PLAT_Y
	var run: float = 2.6
	var ang: float = atan2(rise, run)
	_box(root, "PlatformRamp", Vector3(sqrt(run * run + rise * rise) + 0.1, 0.10, 3.2), Vector3(PLAT_X0 - run * 0.5 + 0.05, rise * 0.5 - 0.05, 0.0), m["deck"], Vector3(0, 0, ang))
	_box(root, "RampKerbS", Vector3(sqrt(run * run + rise * rise), 0.08, 0.16), Vector3(PLAT_X0 - run * 0.5 + 0.05, rise * 0.5 + 0.02, 1.5), m["cream"], Vector3(0, 0, ang))
	_box(root, "RampKerbN", Vector3(sqrt(run * run + rise * rise), 0.08, 0.16), Vector3(PLAT_X0 - run * 0.5 + 0.05, rise * 0.5 + 0.02, -1.5), m["cream"], Vector3(0, 0, ang))
	# steps up from the forecourt, between the depot and the freight house (where the carriage draws up)
	var steps_x: float = 1.1
	var step_w: float = 3.2
	for i in 3:
		var h: float = PLAT_Y * float(i + 1) / 4.0
		_box(root, "Step", Vector3(step_w, h, 0.36), Vector3(steps_x, h * 0.5, PLAT_Z0 - 0.36 * float(3 - i) + 0.18), m["stone"])
	for sx in [-0.5, 0.5]:
		var px: float = steps_x + sx * (step_w + 0.12)
		_box(root, "StepPost", Vector3(0.12, 1.0, 0.12), Vector3(px, 0.95, -2.6), m["timber_dark"])
		_box(root, "StepRail", Vector3(0.09, 0.07, 1.05), Vector3(px, 1.42, -2.6), m["timber_dark"], Vector3(0.72, 0, 0))
	if far:
		return


# ---------------------------------------------------------------- the depot

static func _window_z(parent: Node3D, nm: String, cx: float, cy: float, w: float, h: float, zf: float, m: Dictionary, lit: bool = true) -> void:
	_box(parent, nm + "Frame", Vector3(w + 0.2, h + 0.2, 0.08), Vector3(cx, cy, zf + 0.02), m["cream"])
	_box(parent, nm + "Glass", Vector3(w, h, 0.04), Vector3(cx, cy, zf + 0.065), m["glass"] if lit else m["dark"])
	_box(parent, nm + "MullV", Vector3(0.055, h, 0.03), Vector3(cx, cy, zf + 0.092), m["cream"])
	_box(parent, nm + "MullH", Vector3(w, 0.055, 0.03), Vector3(cx, cy + h * 0.12, zf + 0.092), m["cream"])
	_box(parent, nm + "Sill", Vector3(w + 0.34, 0.07, 0.18), Vector3(cx, cy - h * 0.5 - 0.13, zf + 0.09), m["cream"])


## The same window on a wall whose outer face looks toward -Z (the depot's back wall, facing the forecourt and the approach road).
static func _window_back(parent: Node3D, nm: String, cx: float, cy: float, w: float, h: float, zf: float, m: Dictionary, lit: bool = true) -> void:
	_box(parent, nm + "Frame", Vector3(w + 0.2, h + 0.2, 0.08), Vector3(cx, cy, zf - 0.02), m["cream"])
	_box(parent, nm + "Glass", Vector3(w, h, 0.04), Vector3(cx, cy, zf - 0.065), m["glass"] if lit else m["dark"])
	_box(parent, nm + "MullV", Vector3(0.055, h, 0.03), Vector3(cx, cy, zf - 0.092), m["cream"])
	_box(parent, nm + "MullH", Vector3(w, 0.055, 0.03), Vector3(cx, cy + h * 0.12, zf - 0.092), m["cream"])
	_box(parent, nm + "Sill", Vector3(w + 0.34, 0.07, 0.18), Vector3(cx, cy - h * 0.5 - 0.13, zf - 0.09), m["cream"])


static func _door_z(parent: Node3D, nm: String, cx: float, y0: float, w: float, h: float, zf: float, m: Dictionary, panel: Material, transom: bool = true) -> void:
	_box(parent, nm + "Frame", Vector3(w + 0.22, h + 0.2, 0.08), Vector3(cx, y0 + h * 0.5 + 0.02, zf + 0.02), m["cream"])
	_box(parent, nm + "Panel", Vector3(w, h, 0.05), Vector3(cx, y0 + h * 0.5, zf + 0.07), panel)
	_box(parent, nm + "InsetLo", Vector3(w * 0.62, h * 0.32, 0.03), Vector3(cx, y0 + h * 0.26, zf + 0.10), m["timber_dark"])
	_box(parent, nm + "InsetUp", Vector3(w * 0.62, h * 0.34, 0.03), Vector3(cx, y0 + h * 0.68, zf + 0.10), m["timber_dark"])
	_cyl(parent, nm + "Knob", 0.045, 0.045, 0.07, Vector3(cx + w * 0.36, y0 + h * 0.46, zf + 0.12), m["brass"], 8, Vector3(PI * 0.5, 0, 0))
	if transom:
		_box(parent, nm + "Transom", Vector3(w, 0.42, 0.04), Vector3(cx, y0 + h + 0.33, zf + 0.06), m["glass"])
		_box(parent, nm + "TransomBar", Vector3(w + 0.1, 0.06, 0.08), Vector3(cx, y0 + h + 0.56, zf + 0.07), m["cream"])


static func _depot(root: Node3D, m: Dictionary, far: bool = false) -> void:
	var d := Node3D.new()
	d.name = "Depot"
	root.add_child(d)
	var x0: float = D_X0
	var x1: float = D_X1
	var w: float = x1 - x0
	var depth: float = D_Z1 - D_Z0
	var cx: float = (x0 + x1) * 0.5
	var wall_h: float = D_TOP - PLAT_Y
	var wall_y: float = PLAT_Y + wall_h * 0.5
	var zf: float = D_Z1
	# plinth and walls
	_box(d, "Plinth", Vector3(w + 0.5, PLAT_Y, depth + 0.4), Vector3(cx, PLAT_Y * 0.5, D_ZC), m["stone"])
	_box(d, "WallFront", Vector3(w, wall_h, 0.16), Vector3(cx, wall_y, zf - 0.08), m["siding"])
	_box(d, "WallBack", Vector3(w, wall_h, 0.16), Vector3(cx, wall_y, D_Z0 + 0.08), m["siding"])
	_box(d, "WallWest", Vector3(0.16, wall_h, depth), Vector3(x0 + 0.08, wall_y, D_ZC), m["siding"])
	_box(d, "WallEast", Vector3(0.16, wall_h, depth), Vector3(x1 - 0.08, wall_y, D_ZC), m["siding"])
	# corner boards, water table, frieze, gold line
	for cxx in [x0 + 0.10, x1 - 0.10]:
		_box(d, "CornerFront", Vector3(0.2, wall_h, 0.1), Vector3(cxx, wall_y, zf + 0.03), m["cream"])
		_box(d, "CornerBack", Vector3(0.2, wall_h, 0.1), Vector3(cxx, wall_y, D_Z0 - 0.03), m["cream"])
	for czz in [D_Z0, zf]:
		_box(d, "CornerSide", Vector3(0.1, wall_h, 0.2), Vector3(x0 - 0.03, wall_y, czz + (-0.1 if czz == zf else 0.1)), m["cream"])
		_box(d, "CornerSideE", Vector3(0.1, wall_h, 0.2), Vector3(x1 + 0.03, wall_y, czz + (-0.1 if czz == zf else 0.1)), m["cream"])
	_box(d, "WaterTableF", Vector3(w + 0.16, 0.24, 0.1), Vector3(cx, PLAT_Y + 0.12, zf + 0.04), m["timber_dark"])
	_box(d, "FriezeF", Vector3(w + 0.22, 0.30, 0.12), Vector3(cx, D_TOP - 0.15, zf + 0.05), m["cream"])
	_box(d, "GoldLineF", Vector3(w + 0.22, 0.07, 0.05), Vector3(cx, D_TOP - 0.36, zf + 0.09), m["gold"])
	_box(d, "FriezeE", Vector3(0.12, 0.30, depth + 0.2), Vector3(x1 + 0.05, D_TOP - 0.15, D_ZC), m["cream"])
	_box(d, "GoldLineE", Vector3(0.05, 0.07, depth + 0.2), Vector3(x1 + 0.09, D_TOP - 0.36, D_ZC), m["gold"])
	_box(d, "FriezeW", Vector3(0.12, 0.30, depth + 0.2), Vector3(x0 - 0.05, D_TOP - 0.15, D_ZC), m["cream"])
	_box(d, "GoldLineW", Vector3(0.05, 0.07, depth + 0.2), Vector3(x0 - 0.09, D_TOP - 0.36, D_ZC), m["gold"])
	# roof: two tin slopes and the ridge
	var rise: float = D_RIDGE_Y - 4.75
	var eave_zf: float = zf + 0.55
	var eave_zb: float = D_Z0 - 0.55
	var run_f: float = eave_zf - D_ZC
	var slope_len: float = sqrt(run_f * run_f + rise * rise) + 0.15
	var pitch: float = atan2(rise, run_f)
	var roof_w: float = w + 1.0
	_box(d, "RoofFront", Vector3(roof_w, 0.16, slope_len), Vector3(cx, (D_RIDGE_Y + 4.75) * 0.5 + 0.04, (eave_zf + D_ZC) * 0.5), m["roof"], Vector3(pitch, 0, 0))
	_box(d, "RoofBack", Vector3(roof_w, 0.16, slope_len), Vector3(cx, (D_RIDGE_Y + 4.75) * 0.5 + 0.04, (eave_zb + D_ZC) * 0.5), m["roof"], Vector3(-pitch, 0, 0))
	_box(d, "RidgeCap", Vector3(roof_w + 0.1, 0.16, 0.32), Vector3(cx, D_RIDGE_Y + 0.12, D_ZC), m["gold"])
	var finial := SphereMesh.new()
	finial.radius = 0.14
	finial.height = 0.28
	for fx in [x0 - 0.42, x1 + 0.42]:
		_cyl(d, "RidgeFinial", 0.05, 0.12, 0.55, Vector3(float(fx), D_RIDGE_Y + 0.45, D_ZC), m["brass"], 8)
		_mi(d, "FinialBall", finial, Vector3(float(fx), D_RIDGE_Y + 0.82, D_ZC), m["brass"])
	# gable end walls (triangular prisms, rotated so the base lies along Z)
	var gable := PrismMesh.new()
	gable.size = Vector3(D_Z1 - D_Z0 + 1.1, D_RIDGE_Y - 4.75, 0.16)
	gable.left_to_right = 0.5
	_mi(d, "GableEast", gable, Vector3(x1 - 0.08, (D_RIDGE_Y + 4.75) * 0.5, D_ZC), m["siding"], Vector3(0, PI * 0.5, 0))
	_mi(d, "GableWest", gable, Vector3(x0 + 0.08, (D_RIDGE_Y + 4.75) * 0.5, D_ZC), m["siding"], Vector3(0, PI * 0.5, 0))
	# front cross gablet carrying the GoldMine medallion
	var gz: float = zf + 0.72
	var gw: float = 5.2
	var gh: float = 1.72
	var gy: float = 5.28
	var gablet := PrismMesh.new()
	gablet.size = Vector3(gw, gh, 0.85)
	gablet.left_to_right = 0.5
	_mi(d, "Gablet", gablet, Vector3(cx, gy + gh * 0.5, gz - 0.3), m["siding"])
	# gablet bargeboards in gold, a little proud of the face
	for side in [-1.0, 1.0]:
		var a := Vector3(cx, gy + gh + 0.02, gz + 0.14)
		var b := Vector3(cx + side * (gw * 0.5 + 0.12), gy - 0.02, gz + 0.14)
		_beam(d, "GabletTrim", a, b, 0.11, m["gold"])
	_box(d, "GabletSill", Vector3(gw + 0.3, 0.12, 0.14), Vector3(cx, gy - 0.04, gz + 0.14), m["cream"])
	_medallion(d, "GabletMedallion", Vector3(cx, gy + gh * 0.42, gz + 0.15), 1.18, 0.0)
	# the west gable medallion: the first thing the riders see of the station
	_medallion(d, "WestMedallion", Vector3(x0 - 0.13, 5.98, D_ZC), 1.5, -PI * 0.5)
	if far:
		return
	# front openings: two doors, the ticket bay, three windows
	_door_z(d, "DoorWaiting", -12.6, PLAT_Y, 1.2, 2.25, zf, m, m["board_green"])
	_door_z(d, "DoorAgent", -4.35, PLAT_Y, 1.05, 2.25, zf, m, m["board_green"])
	_window_z(d, "WinWest", -14.0, 2.75, 0.72, 1.25, zf, m)
	_window_z(d, "WinMid", -10.3, 2.78, 0.92, 1.3, zf, m)
	_window_z(d, "WinEast", -5.85, 2.78, 0.62, 1.1, zf, m)
	# the ticket bay window projecting onto the platform
	var bx: float = -7.45
	_box(d, "BayBase", Vector3(2.5, 0.72, 0.72), Vector3(bx, 1.44, zf + 0.30), m["siding"])
	_box(d, "BayFace", Vector3(2.5, 1.95, 0.12), Vector3(bx, 2.75, zf + 0.64), m["siding"])
	_box(d, "BayTrimLo", Vector3(2.62, 0.12, 0.85), Vector3(bx, 1.14, zf + 0.36), m["cream"])
	_box(d, "BayRoof", Vector3(2.8, 0.09, 1.05), Vector3(bx, 3.83, zf + 0.32), m["roof"], Vector3(0.16, 0, 0))
	_box(d, "BayCounter", Vector3(2.4, 0.07, 0.22), Vector3(bx, 1.86, zf + 0.78), m["cream"])
	for i in 3:
		_window_z(d, "BayWin%d" % i, bx + (i - 1) * 0.76, 2.75, 0.62, 1.2, zf + 0.58, m)
	_sign(d, "TICKETS", Vector3(1.5, 0.26, 0.05), Vector3(bx, 3.56, zf + 0.72), 0.0, m["board_green"], INK_GOLD)
	# the back wall faces the forecourt and the approach road: three lit windows and the name over them
	for bwx in [-12.4, -8.75, -4.7]:
		_window_back(d, "WinBack%d" % int(absf(float(bwx)) * 10.0), float(bwx), 2.8, 0.86, 1.24, D_Z0, m)
	_sign(d, "GOLDMINE STATION", Vector3(5.0, 0.58, 0.08), Vector3(cx, 4.3, D_Z0 - 0.13), PI, m["board_cream"], INK_DARK)
	_box(d, "BackGoldLine", Vector3(w + 0.22, 0.07, 0.05), Vector3(cx, D_TOP - 0.36, D_Z0 - 0.1), m["gold"])
	_box(d, "BackWaterTable", Vector3(w + 0.16, 0.24, 0.1), Vector3(cx, PLAT_Y + 0.12, D_Z0 - 0.04), m["timber_dark"])
	# east and west side windows
	_box(d, "WinEastS_Frame", Vector3(0.08, 1.5, 1.02), Vector3(x1 + 0.02, 2.75, -5.9), m["cream"])
	_box(d, "WinEastS_Glass", Vector3(0.04, 1.28, 0.82), Vector3(x1 + 0.065, 2.75, -5.9), m["glass"])
	_box(d, "WinEastS_MullV", Vector3(0.03, 1.28, 0.055), Vector3(x1 + 0.092, 2.75, -5.9), m["cream"])
	_box(d, "WinEastS_MullH", Vector3(0.03, 0.055, 0.82), Vector3(x1 + 0.092, 2.75, -5.9), m["cream"])
	_box(d, "WinWestS_Frame", Vector3(0.08, 1.5, 1.02), Vector3(x0 - 0.02, 2.75, -3.5), m["cream"])
	_box(d, "WinWestS_Glass", Vector3(0.04, 1.28, 0.82), Vector3(x0 - 0.065, 2.75, -3.5), m["glass"])
	# canopy over the platform: sloping tin roof on four bracketed posts, resting on the depot front
	var can_z0: float = zf
	var can_z1: float = zf + 3.95
	var can_y0: float = 4.28
	var can_y1: float = 3.38
	var can_run: float = can_z1 - can_z0
	var can_pitch: float = atan2(can_y0 - can_y1, can_run)
	_box(d, "Canopy", Vector3(w + 0.9, 0.11, sqrt(can_run * can_run + pow(can_y0 - can_y1, 2.0)) + 0.1), Vector3(cx, (can_y0 + can_y1) * 0.5, (can_z0 + can_z1) * 0.5), m["roof"], Vector3(can_pitch, 0, 0))
	_box(d, "CanopyBeam", Vector3(w + 0.9, 0.2, 0.13), Vector3(cx, can_y1 - 0.09, can_z1 - 0.06), m["siding"])
	_box(d, "CanopyBeamGold", Vector3(w + 0.9, 0.055, 0.15), Vector3(cx, can_y1 - 0.225, can_z1 - 0.06), m["gold"])
	var post_xs: Array = [-14.6, -11.2, -3.9, -2.85]
	for px in post_xs:
		if absf(float(px) - (-7.45)) < 1.6:
			continue
		_box(d, "CanopyPost", Vector3(0.15, can_y1 - PLAT_Y - 0.1, 0.15), Vector3(px, (can_y1 - 0.15 + PLAT_Y) * 0.5, can_z1 - 0.09), m["cream"])
		_box(d, "CanopyCap", Vector3(0.22, 0.1, 0.22), Vector3(px, PLAT_Y + 0.05, can_z1 - 0.09), m["gold"])
		# knee brace on both sides of each post
		_beam(d, "Brace", Vector3(px, can_y1 - 0.85, can_z1 - 0.09), Vector3(px + 0.55, can_y1 - 0.22, can_z1 - 0.09), 0.07, m["cream"])
		_beam(d, "Brace", Vector3(px, can_y1 - 0.85, can_z1 - 0.09), Vector3(px - 0.55, can_y1 - 0.22, can_z1 - 0.09), 0.07, m["cream"])
	# rafters under the canopy
	for rx in [-13.6, -11.6, -9.6, -7.6, -5.6, -3.6]:
		_box(d, "Rafter", Vector3(0.08, 0.1, sqrt(can_run * can_run + pow(can_y0 - can_y1, 2.0)) - 0.1), Vector3(float(rx), (can_y0 + can_y1) * 0.5 - 0.1, (can_z0 + can_z1) * 0.5), m["timber_dark"], Vector3(can_pitch, 0, 0))
	# fascia sign under the canopy edge, facing the track: the station's name
	_sign(d, "GOLDMINE STATION", Vector3(8.4, 0.62, 0.09), Vector3(cx - 0.2, can_y1 - 0.52, can_z1 + 0.02), 0.0, m["board_cream"], INK_DARK)
	_box(d, "FasciaGoldTop", Vector3(8.6, 0.05, 0.11), Vector3(cx - 0.2, can_y1 - 0.18, can_z1 + 0.02), m["gold"])
	_box(d, "FasciaGoldBot", Vector3(8.6, 0.05, 0.11), Vector3(cx - 0.2, can_y1 - 0.855, can_z1 + 0.02), m["gold"])
	# east and west gable lettering
	_sign(d, "GOLDMINE STATION", Vector3(4.9, 0.58, 0.08), Vector3(x1 + 0.11, 4.38, D_ZC), PI * 0.5, m["board_cream"], INK_DARK)
	_sign(d, "GOLDMINE", Vector3(3.3, 0.5, 0.08), Vector3(x0 - 0.11, 4.34, D_ZC), -PI * 0.5, m["board_cream"], INK_DARK)
	# chimney with stove smoke
	var chx: float = -5.0
	var chz: float = -6.9
	var roof_y: float = 4.75 + (chz - eave_zb) / (D_ZC - eave_zb) * (D_RIDGE_Y - 4.75)
	_box(d, "Chimney", Vector3(0.78, 2.85, 0.78), Vector3(chx, roof_y + 1.0, chz), m["brick"])
	_box(d, "ChimneyCap", Vector3(0.94, 0.12, 0.94), Vector3(chx, roof_y + 2.46, chz), m["stone"])
	_cyl(d, "ChimneyPot", 0.15, 0.17, 0.42, Vector3(chx, roof_y + 2.72, chz), m["brick"], 10)
	_stove_smoke(d, Vector3(chx, roof_y + 2.95, chz))


static func _medallion(parent: Node3D, nm: String, at: Vector3, size: float, yaw: float) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var mat := StandardMaterial3D.new()
	var tex: Texture2D = load("res://src/episode2/extras/auction/gm_logo_disc.png") if ResourceLoader.exists("res://src/episode2/extras/auction/gm_logo_disc.png") else null
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.roughness = 0.38
	mat.metallic = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if tex != null:
		mat.emission_enabled = true
		mat.emission_texture = tex
		mat.emission_energy_multiplier = 0.38
	var mi := _mi(parent, nm, q, at, mat)
	mi.rotation.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("station_medallion", true)


static func _stove_smoke(parent: Node3D, at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.name = "StoveSmoke"
	p.position = at
	p.amount = 10
	p.lifetime = 3.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.1
	p.direction = Vector3(0.25, 1, 0.1)
	p.spread = 14.0
	p.initial_velocity_min = 0.45
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0.12, 0.18, 0.04)
	p.scale_amount_min = 0.28
	p.scale_amount_max = 0.62
	var g := Gradient.new()
	g.set_color(0, Color(0.62, 0.60, 0.58, 0.5))
	g.set_color(1, Color(0.55, 0.55, 0.55, 0.0))
	p.color_ramp = g
	var mesh := QuadMesh.new()
	mesh.size = Vector2(1.0, 1.0)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.72, 0.70, 0.68)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	sm.billboard_keep_scale = true
	sm.vertex_color_use_as_albedo = true
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material = sm
	p.mesh = mesh
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)


# ---------------------------------------------------------------- the freight house

static func _freight(root: Node3D, m: Dictionary, far: bool = false) -> void:
	var d := Node3D.new()
	d.name = "FreightHouse"
	root.add_child(d)
	var w: float = F_X1 - F_X0
	var depth: float = F_Z1 - F_Z0
	var cx: float = (F_X0 + F_X1) * 0.5
	var wall_h: float = F_TOP - PLAT_Y
	var wall_y: float = PLAT_Y + wall_h * 0.5
	var zf: float = F_Z1
	_box(d, "Plinth", Vector3(w + 0.4, PLAT_Y, depth + 0.3), Vector3(cx, PLAT_Y * 0.5, F_ZC), m["stone"])
	_box(d, "WallFront", Vector3(w, wall_h, 0.16), Vector3(cx, wall_y, zf - 0.08), m["red"])
	_box(d, "WallBack", Vector3(w, wall_h, 0.16), Vector3(cx, wall_y, F_Z0 + 0.08), m["red"])
	_box(d, "WallWest", Vector3(0.16, wall_h, depth), Vector3(F_X0 + 0.08, wall_y, F_ZC), m["red"])
	_box(d, "WallEast", Vector3(0.16, wall_h, depth), Vector3(F_X1 - 0.08, wall_y, F_ZC), m["red"])
	for cxx in [F_X0 + 0.1, F_X1 - 0.1]:
		_box(d, "Corner", Vector3(0.18, wall_h, 0.1), Vector3(cxx, wall_y, zf + 0.03), m["cream"])
	_box(d, "FriezeF", Vector3(w + 0.18, 0.24, 0.1), Vector3(cx, F_TOP - 0.12, zf + 0.04), m["cream"])
	_box(d, "GoldLineF", Vector3(w + 0.18, 0.055, 0.05), Vector3(cx, F_TOP - 0.29, zf + 0.08), m["gold"])
	# roof
	var eave_zf: float = zf + 0.45
	var eave_zb: float = F_Z0 - 0.45
	var half_run: float = eave_zf - F_ZC
	var rise: float = F_RIDGE_Y - F_TOP
	var pitch: float = atan2(rise, half_run)
	var slope: float = sqrt(half_run * half_run + rise * rise) + 0.14
	var roof_w: float = w + 0.9
	_box(d, "RoofFront", Vector3(roof_w, 0.14, slope), Vector3(cx, F_RIDGE_Y - rise * 0.5 + 0.03, (eave_zf + F_ZC) * 0.5), m["roof"], Vector3(pitch, 0, 0))
	_box(d, "RoofBack", Vector3(roof_w, 0.14, slope), Vector3(cx, F_RIDGE_Y - rise * 0.5 + 0.03, (eave_zb + F_ZC) * 0.5), m["roof"], Vector3(-pitch, 0, 0))
	_box(d, "RidgeCap", Vector3(roof_w + 0.1, 0.14, 0.28), Vector3(cx, F_RIDGE_Y + 0.1, F_ZC), m["gold"])
	var gable := PrismMesh.new()
	gable.size = Vector3(depth + 0.9, rise, 0.16)
	gable.left_to_right = 0.5
	_mi(d, "GableEast", gable, Vector3(F_X1 - 0.08, F_TOP + rise * 0.5, F_ZC), m["red"], Vector3(0, PI * 0.5, 0))
	_mi(d, "GableWest", gable, Vector3(F_X0 + 0.08, F_TOP + rise * 0.5, F_ZC), m["red"], Vector3(0, PI * 0.5, 0))
	if far:
		return
	# the wide door, slid half open onto the platform, with cargo in the dark behind it
	var dx: float = 8.4
	_box(d, "DoorFrame", Vector3(2.8, 2.5, 0.07), Vector3(dx, PLAT_Y + 1.25, zf + 0.02), m["timber_dark"])
	_box(d, "OpenDoor", Vector3(2.4, 2.36, 0.09), Vector3(dx - 0.78, PLAT_Y + 1.22, zf + 0.12), m["timber"])
	_box(d, "OpenDoorBand", Vector3(2.4, 0.1, 0.11), Vector3(dx - 0.78, PLAT_Y + 2.3, zf + 0.12), m["gold"])
	_box(d, "OpenDoorBrace", Vector3(0.1, 3.2, 0.11), Vector3(dx - 0.78, PLAT_Y + 1.22, zf + 0.12), m["timber"], Vector3(0, 0, 0.72))
	_box(d, "DoorRail", Vector3(5.6, 0.09, 0.08), Vector3(dx - 0.3, PLAT_Y + 2.52, zf + 0.14), m["iron"])
	_box(d, "CargoDark", Vector3(4.6, 2.3, 2.4), Vector3(dx + 0.2, PLAT_Y + 1.15, zf - 1.45), m["dark"])
	_box(d, "CargoCrate1", Vector3(0.85, 0.8, 0.8), Vector3(dx - 0.2, PLAT_Y + 0.42, zf - 0.35), m["timber"])
	_box(d, "CargoCrateBand", Vector3(0.87, 0.1, 0.82), Vector3(dx - 0.2, PLAT_Y + 0.62, zf - 0.35), m["gold"])
	_box(d, "CargoCrate2", Vector3(0.7, 0.6, 0.7), Vector3(dx + 0.75, PLAT_Y + 0.31, zf - 0.3), m["timber"])
	_sign(d, "FREIGHT", Vector3(2.1, 0.42, 0.07), Vector3(dx, F_TOP - 0.56, zf + 0.1), 0.0, m["board_green"], INK_GOLD)
	_window_z(d, "WinFreight", 5.75, 2.55, 0.74, 0.95, zf, m)
	_box(d, "ShutterL", Vector3(0.34, 1.0, 0.05), Vector3(5.75 - 0.6, 2.55, zf + 0.07), m["siding"])
	_box(d, "ShutterR", Vector3(0.34, 1.0, 0.05), Vector3(5.75 + 0.6, 2.55, zf + 0.07), m["siding"])
	# east gable: the protocol's name on the wall facing the forecourt
	_sign(d, "GOLDMINE PROTOCOL", Vector3(3.9, 0.46, 0.07), Vector3(F_X1 + 0.11, 3.42, F_ZC), PI * 0.5, m["board_green"], INK_GOLD)
	_sign(d, "GOLDMINE", Vector3(3.2, 0.46, 0.07), Vector3(F_X0 - 0.11, 3.42, F_ZC), -PI * 0.5, m["board_green"], INK_GOLD)


# ---------------------------------------------------------------- water tower and crane

static func _water_tower(root: Node3D, m: Dictionary, far: bool = false) -> void:
	var t := Node3D.new()
	t.name = "WaterTower"
	t.position = TOWER
	root.add_child(t)
	_box(t, "Pad", Vector3(4.3, 0.5, 4.3), Vector3(0, 0.25, 0), m["stone"])
	var leg_h: float = 6.4
	for sx in [-1.45, 1.45]:
		for sz in [-1.45, 1.45]:
			_box(t, "Leg", Vector3(0.28, leg_h, 0.28), Vector3(sx, 0.5 + leg_h * 0.5, sz), m["timber"])
	for y in [2.1, 4.4]:
		for s in [-1.45, 1.45]:
			_box(t, "TieX", Vector3(3.2, 0.16, 0.14), Vector3(0, y, s), m["timber_dark"])
			_box(t, "TieZ", Vector3(0.14, 0.16, 3.2), Vector3(s, y, 0), m["timber_dark"])
	if not far:
		for sx in [-1.45, 1.45]:
			_beam(t, "Brace", Vector3(sx, 2.15, -1.45), Vector3(sx, 4.35, 1.45), 0.1, m["timber_dark"])
			_beam(t, "Brace", Vector3(sx, 2.15, 1.45), Vector3(sx, 4.35, -1.45), 0.1, m["timber_dark"])
	# tank
	var tank_y: float = 8.45
	_cyl(t, "Tank", 2.35, 2.35, 3.9, Vector3(0, tank_y, 0), m["planks"], 16)
	for y in [6.75, 7.8, 8.85, 9.9]:
		var torus := TorusMesh.new()
		torus.inner_radius = 2.32
		torus.outer_radius = 2.44
		torus.rings = 16
		torus.ring_segments = 5
		_mi(t, "Hoop", torus, Vector3(0, y, 0), m["iron"])
	_cyl(t, "TankFloor", 2.45, 2.1, 0.3, Vector3(0, 6.42, 0), m["timber_dark"], 16)
	var cone := CylinderMesh.new()
	cone.top_radius = 0.06
	cone.bottom_radius = 2.72
	cone.height = 1.55
	cone.radial_segments = 16
	cone.rings = 1
	_mi(t, "TankRoof", cone, Vector3(0, 10.4 + 0.775, 0), m["roof"])
	_cyl(t, "FinialRod", 0.035, 0.035, 0.8, Vector3(0, 12.0, 0), m["brass"], 6)
	var ball := SphereMesh.new()
	ball.radius = 0.16
	ball.height = 0.32
	_mi(t, "FinialBall", ball, Vector3(0, 12.45, 0), m["brass"])
	# "GOLDMINE" belt around the tank front: a dark board curved to read from the road (flat, facing the forecourt -Z)
	_sign(t, "GOLDMINE", Vector3(3.4, 0.62, 0.08), Vector3(0, tank_y, -2.42), PI, m["board_green"], INK_GOLD)
	_sign(t, "WATER", Vector3(1.8, 0.44, 0.08), Vector3(0, tank_y, 2.4), 0.0, m["board_green"], INK_GOLD)
	if far:
		return
	# the spout: a swinging pipe from the tank's foot toward the track, elbow and leather hose at the end, counterweight behind
	var pivot := Vector3(0.0, 6.35, 2.2)
	_beam(t, "Spout", pivot, Vector3(0.0, 2.95, 4.85), 0.24, m["rail"])
	_cyl(t, "SpoutElbow", 0.2, 0.2, 0.55, Vector3(0.0, 2.78, 4.92), m["rail"], 10, Vector3(PI * 0.5 - 0.14, 0, 0))
	_cyl(t, "SpoutHose", 0.17, 0.2, 0.6, Vector3(0.0, 2.42, 4.98), m["leather"], 10)
	_beam(t, "SpoutArm", pivot, Vector3(0.0, 6.95, -0.65), 0.16, m["iron"])
	_cyl(t, "Counterweight", 0.42, 0.42, 0.5, Vector3(0.0, 7.02, -0.75), m["iron"], 10, Vector3(PI * 0.5, 0, 0))
	_box(t, "SpoutBracket", Vector3(0.5, 0.55, 0.9), Vector3(0, 6.35, 2.05), m["iron"])
	_beam(t, "SpoutChain", Vector3(0, 5.0, 4.2), Vector3(0, 3.3, 4.9), 0.05, m["iron"])


# ---------------------------------------------------------------- semaphore signal

static func _signal(root: Node3D, m: Dictionary, far: bool = false) -> void:
	var s := Node3D.new()
	s.name = "Signal"
	s.position = SIGNAL
	root.add_child(s)
	_box(s, "Base", Vector3(0.6, 0.5, 0.6), Vector3(0, 0.25, 0), m["stone"])
	_cyl(s, "Post", 0.075, 0.115, 7.2, Vector3(0, 3.6, 0), m["white_paint"], 10)
	for i in 6:
		_box(s, "LadderRung", Vector3(0.5, 0.05, 0.05), Vector3(0, 1.1 + i * 0.55, 0.16), m["iron"])
	var ball := SphereMesh.new()
	ball.radius = 0.12
	ball.height = 0.24
	_mi(s, "TopBall", ball, Vector3(0, 7.32, 0), m["brass"])
	# the arm: lower quadrant, pointing down the line at the oncoming train, red with a white band; a red lamp beside the pivot
	var pivot := Vector3(0, 6.3, 0.14)
	var ang: float = -0.52
	_box(s, "Arm", Vector3(1.65, 0.24, 0.07), pivot + Vector3(-cos(ang) * 0.78, sin(ang) * 0.78, 0.0), m["red_cloth"], Vector3(0, 0, -ang))
	_box(s, "ArmBand", Vector3(0.24, 0.26, 0.08), pivot + Vector3(-cos(ang) * 0.45, sin(ang) * 0.45, 0.0), m["white_cloth"], Vector3(0, 0, -ang))
	_box(s, "Spectacle", Vector3(0.34, 0.5, 0.3), Vector3(0, 6.3, 0.0), m["iron"])
	_box(s, "Lens", Vector3(0.2, 0.2, 0.06), Vector3(-0.06, 6.42, 0.17), m["red_lens"])
	if not far:
		_box(s, "Weight", Vector3(0.22, 0.8, 0.22), pivot + Vector3(0.72, -0.68, 0.0), m["iron"])
		_beam(s, "ArmRod", pivot + Vector3(0.6, 0.0, 0.0), pivot + Vector3(0.72, -0.3, 0.0), 0.05, m["iron"])
		_box(s, "Plaque", Vector3(0.9, 0.26, 0.05), Vector3(0, 4.4, 0.12), m["board_cream"])


# ---------------------------------------------------------------- telegraph line

static func _telegraph(root: Node3D, m: Dictionary, far: bool = false) -> void:
	var poles_x: Array = [-118.0, -100.0, -82.0, -64.0, -46.0, -28.0, 27.0, 45.0, 63.0, 81.0, 99.0, 117.0, 135.0, 153.0]
	var pz: float = 7.6
	var pole_mesh: CylinderMesh = _cyl_mesh(0.09, 0.13, 8.2, 8)
	var poles: Array = []
	var arms: Array = []
	var arms2: Array = []
	var insul: Array = []
	for px: float in poles_x:
		poles.append(Transform3D(Basis.IDENTITY, Vector3(px, 4.1, pz)))
		arms.append(Transform3D(Basis.IDENTITY, Vector3(px, 7.35, pz)))
		arms2.append(Transform3D(Basis.IDENTITY, Vector3(px, 6.6, pz)))
		for ox in [-0.86, -0.32, 0.32, 0.86]:
			insul.append(Transform3D(Basis.IDENTITY, Vector3(px + float(ox), 7.47, pz)))
			insul.append(Transform3D(Basis.IDENTITY, Vector3(px + float(ox), 6.72, pz)))
	_many(root, "TelegraphPoles", pole_mesh, poles, m["timber"])
	_many(root, "TelegraphArms", _box_mesh(Vector3(2.05, 0.13, 0.11)), arms, m["timber_dark"])
	_many(root, "TelegraphArms2", _box_mesh(Vector3(1.6, 0.11, 0.1)), arms2, m["timber_dark"])
	_many(root, "Insulators", _cyl_mesh(0.04, 0.055, 0.13, 6), insul, m["cream"])
	if far:
		return
	# four wires, pole to pole, as thin beams (no shadows)
	for i in range(1, poles_x.size()):
		var xa: float = poles_x[i - 1]
		var xb: float = poles_x[i]
		for ox in [-0.86, -0.32, 0.32, 0.86]:
			var w := _beam(root, "Wire", Vector3(xa + float(ox), 7.54, pz), Vector3(xb + float(ox), 7.54, pz), 0.022, m["wire"])
			w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var w2 := _beam(root, "WireLow", Vector3(xa + float(ox), 6.78, pz), Vector3(xb + float(ox), 6.78, pz), 0.022, m["wire"])
			w2.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ---------------------------------------------------------------- lamps

static func _build_lamp(parent: Node3D, nm: String, at: Vector3, height: float, m: Dictionary, light: bool) -> Node3D:
	var l := Node3D.new()
	l.name = nm
	l.position = at
	parent.add_child(l)
	_cyl(l, "LampBase", 0.10, 0.17, 0.42, Vector3(0, 0.21, 0), m["board_green"], 10)
	_cyl(l, "LampPost", 0.05, 0.065, height, Vector3(0, height * 0.5 + 0.3, 0), m["board_green"], 8)
	_cyl(l, "LampCollar", 0.09, 0.07, 0.1, Vector3(0, height + 0.33, 0), m["gold"], 8)
	_box(l, "LampGlass", Vector3(0.25, 0.34, 0.25), Vector3(0, height + 0.58, 0), m["lantern"])
	for sx in [-0.13, 0.13]:
		for sz in [-0.13, 0.13]:
			_box(l, "LampFrame", Vector3(0.035, 0.38, 0.035), Vector3(sx, height + 0.58, sz), m["board_green"])
	_cyl(l, "LampCap", 0.02, 0.23, 0.2, Vector3(0, height + 0.84, 0), m["board_green"], 8)
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.11
	_mi(l, "LampFinial", ball, Vector3(0, height + 0.99, 0), m["gold"])
	if light:
		var o := OmniLight3D.new()
		o.name = "LampLight"
		o.position = Vector3(0, height + 0.56, 0)
		o.light_color = Color(1.0, 0.74, 0.42)
		o.light_energy = 1.35
		o.omni_range = 9.5
		o.omni_attenuation = 1.4
		o.shadow_enabled = false
		l.add_child(o)
	return l


static func _lamps(root: Node3D, m: Dictionary) -> void:
	var g := Node3D.new()
	g.name = "Lamps"
	root.add_child(g)
	# platform posts
	_build_lamp(g, "PlatformLampW", Vector3(-15.6, PLAT_Y, 1.72), 2.6, m, false)
	_build_lamp(g, "PlatformLampC", Vector3(-1.25, PLAT_Y, 1.72), 2.6, m, true)
	_build_lamp(g, "PlatformLampE", Vector3(10.6, PLAT_Y, 1.72), 2.6, m, true)
	# hanging lanterns under the canopy
	for hx in [-11.9, -3.4]:
		var h := Node3D.new()
		h.name = "CanopyLantern"
		h.position = Vector3(hx, 3.02, -0.9)
		g.add_child(h)
		_cyl(h, "Rod", 0.018, 0.018, 0.6, Vector3(0, 0.32, 0), m["iron"], 6)
		_box(h, "Glass", Vector3(0.2, 0.28, 0.2), Vector3(0, 0.0, 0), m["lantern"])
		_cyl(h, "Cap", 0.02, 0.19, 0.16, Vector3(0, 0.21, 0), m["iron"], 8)
		_cyl(h, "Cup", 0.14, 0.06, 0.08, Vector3(0, -0.17, 0), m["brass"], 8)
	var o := OmniLight3D.new()
	o.name = "CanopyLight"
	o.position = Vector3(-7.5, 2.95, -0.8)
	o.light_color = Color(1.0, 0.76, 0.46)
	o.light_energy = 1.25
	o.omni_range = 9.0
	o.omni_attenuation = 1.4
	o.shadow_enabled = false
	g.add_child(o)
	# two forecourt lamps out on the approach apron
	_build_lamp(g, "ForecourtLampW", Vector3(-11.5, 0.0, -13.6), 3.1, m, true)
	_build_lamp(g, "ForecourtLampE", Vector3(6.5, 0.0, -12.2), 3.1, m, false)



# ---------------------------------------------------------------- furniture: benches, trunks, crates, barrels, barrow

static func _bench(parent: Node3D, at: Vector3, yaw: float, m: Dictionary) -> void:
	var b := Node3D.new()
	b.name = "Bench"
	b.position = at
	b.rotation.y = yaw
	parent.add_child(b)
	_box(b, "Seat", Vector3(1.85, 0.07, 0.46), Vector3(0, 0.46, 0), m["timber"])
	_box(b, "Back", Vector3(1.85, 0.5, 0.06), Vector3(0, 0.82, -0.24), m["timber"])
	_box(b, "BackTop", Vector3(1.95, 0.07, 0.1), Vector3(0, 1.09, -0.24), m["gold"])
	for sx in [-0.78, 0.78]:
		_box(b, "LegF", Vector3(0.07, 0.46, 0.07), Vector3(sx, 0.23, 0.18), m["iron"])
		_box(b, "LegB", Vector3(0.07, 1.1, 0.07), Vector3(sx, 0.55, -0.24), m["iron"])
		_box(b, "Arm", Vector3(0.08, 0.06, 0.48), Vector3(sx, 0.66, -0.02), m["iron"])


static func _trunk(parent: Node3D, at: Vector3, size: Vector3, yaw: float, m: Dictionary, gm: bool = false) -> void:
	var t := Node3D.new()
	t.name = "Trunk"
	t.position = at
	t.rotation.y = yaw
	parent.add_child(t)
	_box(t, "Body", Vector3(size.x, size.y, size.z), Vector3(0, size.y * 0.5, 0), m["leather"])
	_box(t, "LidBand", Vector3(size.x + 0.02, 0.05, size.z + 0.02), Vector3(0, size.y * 0.84, 0), m["brass"])
	for sx in [-0.32, 0.32]:
		_box(t, "Strap", Vector3(size.x * 0.08, size.y + 0.02, size.z + 0.03), Vector3(sx * size.x, size.y * 0.5, 0), m["brass"])
	if gm:
		_box(t, "GmBand", Vector3(size.x + 0.04, 0.09, size.z + 0.04), Vector3(0, size.y * 0.42, 0), m["gold"])
		_medallion(t, "GmDisc", Vector3(0, size.y * 0.62, size.z * 0.5 + 0.012), minf(size.y, size.x) * 0.7, 0.0)


static func _crate(parent: Node3D, at: Vector3, size: float, yaw: float, m: Dictionary, gm: bool = true) -> void:
	var c := Node3D.new()
	c.name = "Crate"
	c.position = at
	c.rotation.y = yaw
	parent.add_child(c)
	_box(c, "Box", Vector3(size, size, size), Vector3(0, size * 0.5, 0), m["timber"])
	_box(c, "BraceA", Vector3(size + 0.02, 0.07, 0.07), Vector3(0, size * 0.82, size * 0.5), m["timber_dark"])
	_box(c, "BraceB", Vector3(size + 0.02, 0.07, 0.07), Vector3(0, size * 0.18, size * 0.5), m["timber_dark"])
	if gm:
		_box(c, "GoldBand", Vector3(size + 0.025, 0.085, size + 0.025), Vector3(0, size * 0.52, 0), m["gold"])
		_box(c, "GoldBand2", Vector3(size + 0.025, 0.04, size + 0.025), Vector3(0, size * 0.14, 0), m["gold"])


static func _barrel(parent: Node3D, at: Vector3, m: Dictionary, scale_f: float = 1.0) -> void:
	var b := Node3D.new()
	b.name = "Barrel"
	b.position = at
	parent.add_child(b)
	_cyl(b, "Staves", 0.30 * scale_f, 0.30 * scale_f, 0.9 * scale_f, Vector3(0, 0.45 * scale_f, 0), m["timber"], 14)
	_cyl(b, "Bulge", 0.34 * scale_f, 0.34 * scale_f, 0.36 * scale_f, Vector3(0, 0.45 * scale_f, 0), m["timber"], 14)
	for y in [0.16, 0.74]:
		var torus := TorusMesh.new()
		torus.inner_radius = 0.30 * scale_f
		torus.outer_radius = 0.33 * scale_f
		torus.rings = 14
		torus.ring_segments = 4
		_mi(b, "Hoop", torus, Vector3(0, y * scale_f, 0), m["iron"])


static func _luggage_barrow(parent: Node3D, at: Vector3, yaw: float, m: Dictionary) -> void:
	var b := Node3D.new()
	b.name = "LuggageBarrow"
	b.position = at
	b.rotation.y = yaw
	parent.add_child(b)
	_box(b, "Bed", Vector3(1.5, 0.08, 0.86), Vector3(0, 0.42, 0), m["timber"])
	_box(b, "BedEdge", Vector3(1.54, 0.07, 0.9), Vector3(0, 0.47, 0), m["iron"])
	for wx in [-0.5, 0.5]:
		for wz in [-0.34, 0.34]:
			_cyl(b, "Wheel", 0.2, 0.2, 0.08, Vector3(wx, 0.2, wz), m["iron"], 12, Vector3(PI * 0.5, 0, 0))
	for sz in [-0.3, 0.3]:
		_beam(b, "Handle", Vector3(-0.72, 0.44, sz), Vector3(-1.3, 1.05, sz), 0.06, m["timber_dark"])
	_box(b, "HandleGrip", Vector3(0.08, 0.08, 0.72), Vector3(-1.3, 1.05, 0), m["timber_dark"])
	_trunk(b, Vector3(-0.18, 0.46, 0), Vector3(0.78, 0.46, 0.5), 0.08, m, true)
	_trunk(b, Vector3(0.42, 0.46, 0.03), Vector3(0.52, 0.36, 0.42), -0.1, m, false)


static func _furniture(root: Node3D, m: Dictionary) -> void:
	var g := Node3D.new()
	g.name = "Furniture"
	root.add_child(g)
	# benches on the platform
	_bench(g, Vector3(-10.3, PLAT_Y, -1.58), 0.0, m)
	_bench(g, Vector3(-2.95, PLAT_Y, PLAT_Z1 - 0.55), PI, m)
	_bench(g, Vector3(5.2, PLAT_Y, -1.55), 0.0, m)
	# the ticket bay's little queue rail
	for i in 2:
		_box(g, "QueuePost", Vector3(0.07, 0.95, 0.07), Vector3(-8.4 + i * 1.5, PLAT_Y + 0.475, 0.35), m["brass"])
	_beam(g, "QueueRope", Vector3(-8.4, PLAT_Y + 0.86, 0.35), Vector3(-6.9, PLAT_Y + 0.86, 0.35), 0.035, m["red_cloth"])
	# luggage barrow and trunks on the platform near the steps
	_luggage_barrow(g, Vector3(3.75, PLAT_Y, -0.9), 0.35, m)
	_trunk(g, Vector3(2.75, PLAT_Y, -1.5), Vector3(0.8, 0.48, 0.52), 0.12, m)
	_trunk(g, Vector3(-13.6, PLAT_Y, -1.5), Vector3(0.7, 0.42, 0.48), -0.1, m, true)
	# crates and barrels at the freight door and the platform ends
	_crate(g, Vector3(10.2, PLAT_Y, -1.15), 0.72, 0.15, m)
	_crate(g, Vector3(9.4, PLAT_Y, -1.05), 0.56, -0.1, m)
	_crate(g, Vector3(-15.4, PLAT_Y, -1.2), 0.62, 0.2, m)
	_barrel(g, Vector3(11.0, PLAT_Y, -1.25), m, 0.95)
	_barrel(g, Vector3(10.75, PLAT_Y, -0.45), m, 0.85)
	# stock on the forecourt ground beside the freight house and by the steps
	_crate(g, Vector3(13.2, 0.0, -3.6), 0.95, 0.3, m)
	_crate(g, Vector3(13.3, 0.95, -3.55), 0.66, -0.2, m)
	_crate(g, Vector3(-0.8, 0.0, -4.4), 0.8, 0.1, m)
	_barrel(g, Vector3(14.3, 0.0, -5.2), m, 1.0)
	_barrel(g, Vector3(-1.9, 0.0, -4.8), m, 0.9)
	# gold-ore sacks waiting for the freight car
	for i in 4:
		var bag := SphereMesh.new()
		bag.radius = 0.34
		bag.height = 0.55
		bag.radial_segments = 10
		bag.rings = 5
		var mi := _mi(g, "OreSack", bag, Vector3(14.4 + 0.32 * sin(i * 1.9), 0.22, -6.6 + 0.4 * (i % 2)), m["burlap"])
		mi.scale = Vector3(1.15 - 0.08 * i, 0.82, 1.0)
		mi.rotation.y = i * 0.9
	# hitching rail and a stone trough where arrivals tie up behind the depot, facing the forecourt
	for hx in [-12.6, -8.4]:
		_box(g, "HitchPost", Vector3(0.16, 1.25, 0.16), Vector3(float(hx), 0.62, -10.4), m["timber"])
	_beam(g, "HitchRail", Vector3(-12.6, 1.1, -10.4), Vector3(-8.4, 1.1, -10.4), 0.11, m["timber"])
	_box(g, "Trough", Vector3(1.9, 0.42, 0.62), Vector3(-10.5, 0.21, -11.06), m["stone"])
	_box(g, "TroughWater", Vector3(1.7, 0.04, 0.46), Vector3(-10.5, 0.43, -11.06), m["iron"])
	# a coal heap by the water tower, the camel-back tender of the age
	var coal := SphereMesh.new()
	coal.radius = 1.0
	coal.height = 1.2
	coal.radial_segments = 12
	coal.rings = 6
	var cm := _mi(g, "CoalHeap", coal, Vector3(15.6, 0.2, -8.2), m["coal"])
	cm.scale = Vector3(1.6, 0.55, 1.3)


# ---------------------------------------------------------------- boards, flags and the yard fence

static func _pennant(parent: Node3D, at: Vector3, m: Dictionary) -> void:
	var p := Node3D.new()
	p.name = "PenitentFlagpole"
	p.position = at
	parent.add_child(p)
	_cyl(p, "FlagPole", 0.06, 0.10, 9.2, Vector3(0, 4.6, 0), m["white_paint"], 8)
	_cyl(p, "FlagBase", 0.24, 0.32, 0.5, Vector3(0, 0.25, 0), m["stone"], 10)
	_cyl(p, "FlagFinial", 0.02, 0.11, 0.26, Vector3(0, 9.32, 0), m["gold"], 8)
	var ball := SphereMesh.new()
	ball.radius = 0.11
	ball.height = 0.22
	_mi(p, "FlagBall", ball, Vector3(0, 9.52, 0), m["gold"])
	var flag: MeshInstance3D = Ep2GmFlag.build(2.6, 1.7, 0.35)
	flag.name = "GmFlag"
	flag.position = Vector3(0.0, 9.15, 0.0)
	flag.rotation.y = 0.55
	p.add_child(flag)


static func _signs(root: Node3D, m: Dictionary) -> void:
	var g := Node3D.new()
	g.name = "StationBoards"
	root.add_child(g)
	# the classic name boards on the platform edge, facing the track and the arriving riders
	_sign(g, "GOLDMINE", Vector3(4.4, 0.56, 0.09), Vector3(4.4, PLAT_Y + 1.78, PLAT_Z1 - 0.35), 0.0, m["board_cream"], INK_DARK)
	for px in [2.5, 6.3]:
		_box(g, "NameBoardPost", Vector3(0.11, 1.7, 0.11), Vector3(px, PLAT_Y + 0.85, PLAT_Z1 - 0.35), m["board_green"])
	# the west-end board: readable from the road at speed, facing the way he comes
	_sign(g, "GOLDMINE", Vector3(4.2, 0.62, 0.09), Vector3(PLAT_X0 + 1.0, PLAT_Y + 2.0, -0.2), -0.62, m["board_green"], INK_GOLD)
	for px in [-1.7, 1.7]:
		var off := Vector3(px * cos(-0.62), 0.0, -px * sin(-0.62))
		_box(g, "WestBoardPost", Vector3(0.12, 2.0, 0.12), Vector3(PLAT_X0 + 1.0 + off.x, PLAT_Y + 1.0, -0.2 + off.z), m["board_green"])
	# a little "EST. 1849" plaque on the east gable and the "TELEGRAPH" over the agent's door
	_sign(g, "TELEGRAPH", Vector3(1.3, 0.28, 0.05), Vector3(-4.35, 3.55, D_Z1 + 0.1), 0.0, m["board_green"], INK_GOLD)
	_pennant(g, Vector3(6.8, 0.0, -14.4), m)
	# the yard notice board beside the steps
	var nb := Node3D.new()
	nb.name = "NoticeBoard"
	nb.position = Vector3(-4.6, 0.0, -9.6)
	nb.rotation.y = 0.22
	g.add_child(nb)
	for px in [-0.62, 0.62]:
		_box(nb, "NoticePost", Vector3(0.1, 2.1, 0.1), Vector3(px, 1.05, 0), m["timber_dark"])
	_box(nb, "NoticeFace", Vector3(1.55, 1.05, 0.08), Vector3(0, 1.62, 0.04), m["board_cream"])
	_box(nb, "NoticeHead", Vector3(1.62, 0.07, 0.1), Vector3(0, 2.18, 0.04), m["gold"])
	_sign(nb, "GOLDMINE STATION", Vector3(1.36, 0.2, 0.04), Vector3(0, 1.95, 0.09), 0.0, m["board_cream"], INK_DARK)
	_sign(nb, "TRAINS ON THE HOUR", Vector3(1.36, 0.16, 0.04), Vector3(0, 1.68, 0.09), 0.0, m["board_cream"], INK_DARK)
	_sign(nb, "DAY 288 LINE", Vector3(1.36, 0.16, 0.04), Vector3(0, 1.45, 0.09), 0.0, m["board_cream"], INK_DARK)
	_sign(nb, "FREIGHT  -  TELEGRAPH", Vector3(1.36, 0.15, 0.04), Vector3(0, 1.22, 0.09), 0.0, m["board_cream"], INK_DARK)


static func _fence(root: Node3D, m: Dictionary) -> void:
	var posts: Array = []
	var rails: Array = []
	var n: int = 0
	# the back fence leaves a 13 m opening where the carriage road comes in (its middle crosses z -15.5 at x -9)
	var runs: Array = [[Vector2(-21.5, -15.5), Vector2(-15.8, -15.5)], [Vector2(-2.2, -15.5), Vector2(16.5, -15.5)],
		[Vector2(-21.5, -15.5), Vector2(-21.5, -3.0)], [Vector2(16.5, -15.5), Vector2(16.5, -9.0)]]
	for run in runs:
		var a := Vector3(run[0].x, 0.0, run[0].y)
		var b := Vector3(run[1].x, 0.0, run[1].y)
		var bays: int = maxi(1, roundi(a.distance_to(b) / 3.0))
		var along: Vector3 = (b - a).normalized()
		for i in bays + 1:
			n += 1
			var tilt := Basis(along, 0.025 * sin(n * 2.1)) * Basis(Vector3.UP, n * 0.7)
			posts.append(Transform3D(tilt, a.lerp(b, float(i) / bays) + Vector3.UP * 0.55))
			if i == bays:
				continue
			var mid: Vector3 = a.lerp(b, (i + 0.5) / bays)
			for y in [0.42, 0.86]:
				var turn := Basis(Vector3.UP, atan2(along.x, along.z))
				rails.append(Transform3D(turn * Basis.from_scale(Vector3(1.0, 1.0, a.distance_to(b) / bays + 0.1)), mid + Vector3.UP * float(y)))
	_many(root, "YardFencePosts", _box_mesh(Vector3(0.14, 1.2, 0.14)), posts, m["white_paint"])
	_many(root, "YardFenceRails", _box_mesh(Vector3(0.06, 0.1, 1.0)), rails, m["timber"])
