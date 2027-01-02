class_name Ep2Cemetery
extends RefCounted
## The town's cemetery, far past the auction house and right on the way to the rail stop: a spur off the carriage road to GoldMine
## Station, 70 m short of the platform. Three frames: the town's; the auction house's (`house_xform`: the porch, +z on down the
## road); the yard's (`yard_xform`, in the house's: the gate, +z in through it toward the rail line).

const GATE := Vector3(93.5, 0.0, 158.5)            # house frame: 17.4 m off the carriage road's middle, on its left as he rides
const INWARD := -0.846                             # the yard's yaw in the house frame: it opens away from the road
const HALF_W := 13.0
const DEPTH := 25.5
const GATE_HALF := 2.1
const STOP_IN := 6.0                               # m inside the gate: where the cart stands and turns
## The spur from the carriage road to the gate, house frame x/z (the gate and STOP_IN are joined on in track()).
const TRACK: Array = [Vector2(96.3, 135.5), Vector2(99.6, 139.2), Vector2(100.4, 144.2), Vector2(98.6, 150.0), Vector2(96.2, 154.6)]
const TRACK_W := 3.4
const WAY_HALF := 7.0                              # m either side of the spur he may roam
const ROAD_HALF_WALK := 6.5                        # m either side of the carriage road to the station (it is 9 m wide)
const YARD_ROUND := 5.0                            # ...and round the fence
const ROAD_KEEPS := 24.0                           # the auction road's own open ground reaches this far to its side
const LEAVES_S := Ep2SharedFacts.AUCTION_PORCH_S - 73.0      # off-road story clamp: no beat advances while he is off the road
const SIGN_AT := Vector3(89.5, 0.0, 136.2)
const SIGN_YAW := -2.42
## New graves, yard frame: rows across the right side, then one more row left of the aisle.
const PLOT_X: Array = [3.2, 5.2, 7.2, 9.2, 11.2]
const PLOT_Z: Array = [10.0, 12.7, 15.4, 18.1, 20.8, 23.5]
const PLOTS := 36
const AISLE_X := 1.7
## The graves that were here before, yard frame: [x, z, stone (else a cross), lean]. The back-left corner is left to the crypt.
const OLD: Array = [[-5.2, 10.2, true, 0.03], [-7.4, 10.0, false, -0.08], [-9.7, 10.3, true, 0.0], [-6.1, 13.0, false, 0.05], [-8.5, 12.8, true, -0.05],
	[-11.0, 13.1, false, 0.1], [-5.3, 15.8, true, 0.0], [-7.6, 15.6, false, 0.04], [-10.2, 15.7, true, 0.07], [-6.3, 18.5, true, -0.04],
	[-5.4, 21.2, false, 0.02], [-12.0, 16.2, false, 0.06], [-12.1, 19.2, true, -0.05]]
const TREE := Vector3(-10.4, 0.0, 5.2)
## The other bare trees: [x, z, scale].
const TREES: Array = [[-10.4, 5.2, 1.0], [-4.9, 4.4, 0.8], [12.1, 3.4, 0.88]]
## The stone crypt in the back-left corner: a gabled tomb with pilasters, an iron door facing the gate and two urn posts.
## The stone crypt in the back-left corner (yard frame): x, z, width, depth. Its front (door) faces the gate.
const CRYPT := Rect2(-11.7, 22.35, 3.7, 3.1)
const CRYPT_H := 2.5
## The stone obelisk closing the aisle at the back.
const OBELISK := Vector3(0.45, 0.0, 24.4)
## Dark cypresses along the back fence: [x, z, height].
const CYPRESS: Array = [[-6.1, 24.7, 5.0], [4.6, 24.8, 4.4], [9.6, 24.8, 5.4]]
const WOOD := Color(0.34, 0.27, 0.21)
const STONE := Color(0.56, 0.54, 0.50)
const STONE_DARK := Color(0.42, 0.42, 0.40)
const EARTH := Color(0.36, 0.25, 0.16)
const IRON := Color(0.12, 0.13, 0.14)
const GOLD := Color(0.86, 0.66, 0.26)

static var _walls: Array = []
static var _solids: Array = []
static var _track: PackedVector3Array = PackedVector3Array()
static var _road_pts: PackedVector3Array = PackedVector3Array()


static func house_xform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, Ep2LakeRoad.FORK_YAW), Ep2GoldTown.auction_porch())


static func yard_xform() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, INWARD), GATE)


## Yard frame -> the town's.
static func in_town(p: Vector3) -> Vector3:
	return house_xform() * (yard_xform() * p)


static func plot(i: int) -> Vector3:
	var rows: int = PLOT_Z.size()
	if i < PLOT_X.size() * rows:
		return Vector3(PLOT_X[i % PLOT_X.size()], 0.0, PLOT_Z[i / PLOT_X.size()])
	return Vector3(-3.0, 0.0, PLOT_Z[(i - PLOT_X.size() * rows) % rows])


## The spur's centre line, house frame, on through the gate to where the cart stands.
static func track() -> PackedVector3Array:
	if _track.is_empty():
		var pts: Array = TRACK.duplicate()
		for z: float in [0.0, STOP_IN]:
			var p: Vector3 = yard_xform() * Vector3(0.0, 0.0, z)
			pts.append(Vector2(p.x, p.z))
		_track = Ep2LakeRoad.smooth(pts, 1.5)
	return _track


# ---------------------------------------------------------------- walking there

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


static func _road() -> PackedVector3Array:
	if _road_pts.is_empty():
		_road_pts = Ep2TrainStation.road_line()
	return _road_pts


static func _ground_rect() -> Rect2:
	return Rect2(-HALF_W, 0.0, HALF_W * 2.0, DEPTH).grow(YARD_ROUND)


## Ground open to him (house frame): the yard and its surround, the spur, the carriage road to the station and its forecourt.
static func in_way(l: Vector3) -> bool:
	l.y = 0.0
	var y: Vector3 = yard_xform().affine_inverse() * l
	if _ground_rect().grow(0.06).has_point(Vector2(y.x, y.z)):
		return true
	if Ep2TrainStation.FORECOURT.grow(0.06).has_point(Vector2(l.x, l.z)):
		return true
	if _nearest_on(track(), l).distance_to(l) <= WAY_HALF + 0.06:
		return true
	return _nearest_on(_road(), l).distance_to(l) <= ROAD_HALF_WALK + 0.06


static func _clamp_rect(r: Rect2, at: Vector3) -> Vector3:
	return Vector3(clampf(at.x, r.position.x + 0.02, r.end.x - 0.02), 0.0, clampf(at.z, r.position.y + 0.02, r.end.y - 0.02))


static func _nearest_allowed(at: Vector3) -> Vector3:
	var best: Vector3 = _clamp_rect(Ep2TrainStation.FORECOURT, at)
	var best_d: float = best.distance_to(at)
	var y: Vector3 = yard_xform().affine_inverse() * at
	var r: Rect2 = _ground_rect()
	var by_yard: Vector3 = yard_xform() * Vector3(clampf(y.x, r.position.x, r.end.x), 0.0, clampf(y.z, r.position.y, r.end.y))
	if by_yard.distance_to(at) < best_d:
		best = by_yard
		best_d = by_yard.distance_to(at)
	for pair in [[track(), WAY_HALF], [_road(), ROAD_HALF_WALK]]:
		var near: Vector3 = _nearest_on(pair[0], at)
		var off: Vector3 = at - near
		var inside: Vector3 = near + (off.normalized() if off.length() > 0.001 else Vector3.RIGHT) * float(pair[1])
		if inside.distance_to(at) < best_d:
			best = inside
			best_d = inside.distance_to(at)
	return best


## `l` held to that ground, clear of the fence, the posts, the headstones and the crypt (house frame; its height is not changed).
static func walk(l: Vector3, radius: float = 0.35) -> Vector3:
	var at := Vector3(l.x, 0.0, l.z)
	if not in_way(at):
		at = _nearest_allowed(at)
	var q: Vector3 = yard_xform().affine_inverse() * at
	if _ground_rect().has_point(Vector2(q.x, q.z)):
		var c: Vector2 = Ep2GoldTown.collide(Vector2(q.x, q.z), radius, walls(), solids())
		var back: Vector3 = yard_xform() * Vector3(c.x, 0.0, c.y)
		if in_way(back):
			at = back
	return Vector3(at.x, l.y, at.z)


## The fence and the crypt walls, yard frame.
static func walls() -> Array:
	if _walls.is_empty():
		var a := Vector2(-HALF_W, 0.0)
		var b := Vector2(HALF_W, 0.0)
		var d := Vector2(0.0, DEPTH)
		_walls = [[a, Vector2(-GATE_HALF, 0.0)], [Vector2(GATE_HALF, 0.0), b], [a, a + d], [b, b + d], [a + d, b + d]]
		var c0 := CRYPT.position
		var c1 := CRYPT.end
		_walls.append_array([[c0, Vector2(c1.x, c0.y)], [Vector2(c1.x, c0.y), c1], [c1, Vector2(c0.x, c1.y)], [Vector2(c0.x, c1.y), c0]])
	return _walls


static func solids() -> Array:
	if _solids.is_empty():
		_solids = [[Vector2(-GATE_HALF, 0.0), 0.2], [Vector2(GATE_HALF, 0.0), 0.2]]
		for t in TREES:
			_solids.append([Vector2(float(t[0]), float(t[1])), 0.45])
		for row in OLD:
			_solids.append([Vector2(row[0], float(row[1]) + 1.0), 0.32])
		_solids.append([Vector2(OBELISK.x, OBELISK.z), 0.62])
		for c in CYPRESS:
			_solids.append([Vector2(float(c[0]), float(c[1])), 0.45])
	return _solids


# ---------------------------------------------------------------- what stands there

## Built under `parent`, whose frame is the auction house's. `far`: the skyline's copy, with no ground works and no shadows.
static func build(parent: Node3D, far: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "Cemetery"
	parent.add_child(root)
	var wood: StandardMaterial3D = _mat(WOOD)
	var stone: StandardMaterial3D = _mat(STONE)
	var stone_dark: StandardMaterial3D = _mat(STONE_DARK)
	var iron: StandardMaterial3D = _mat(IRON, 0.55, 0.45)
	var gold: StandardMaterial3D = _mat(GOLD, 0.34, 0.7)
	if far:
		for m: StandardMaterial3D in [wood, stone, stone_dark, iron, gold]:
			m.disable_fog = true
			m.albedo_color = m.albedo_color.lerp(Color(0.74, 0.62, 0.50), 0.35)
	else:
		var dirt: ShaderMaterial = Ep2LakeRoad.dirt_road_material()
		dirt.set_shader_parameter("dust_tint", Vector3(0.58, 0.40, 0.25))
		Ep2LakeRoad.ribbon(root, track(), TRACK_W, dirt, 0.016).name = "CemeteryTrack"
		Ep2Signpost.standard(root, "CEMETERY", SIGN_AT, SIGN_YAW, 2.3, wood)
		if Ep2Slice.due(): await Ep2Slice.next()
	var yard := Node3D.new()
	yard.name = "Yard"
	yard.transform = yard_xform()
	root.add_child(yard)
	_fence(yard, wood, stone, iron, gold, far)
	_arch(yard, wood, iron, gold, far)
	if Ep2Slice.due(): await Ep2Slice.next()
	if not far:
		_aisle(yard)
	_trees(yard, wood)
	_old_graves(yard, wood, stone)
	_crypt(yard, stone, stone_dark, iron, gold)
	_obelisk(yard, stone, gold)
	_cypress(yard, far)
	if far:
		for mi in root.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


static func _mat(c: Color, rough: float = 0.95, metal: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


## Turned earth.
static func earth(c: Color) -> StandardMaterial3D:
	if not Ep2Pbr.available():
		return _mat(c)
	var m: StandardMaterial3D = Ep2Pbr.make("bank_dry", c.lightened(0.15), 0.9)
	m.roughness = 1.0
	return m


static func _many(parent: Node3D, label: String, mesh: Mesh, at: Array, mat: Material) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = mm
	node.material_override = mat
	parent.add_child(node)


static func _box(size: Vector3) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = size
	return m


## Front: a low stone plinth with iron pickets and gold spear tips between timber posts, either side of the gate.
## Sides and back: split posts and two rails, none of them quite straight.
static func _fence(yard: Node3D, wood: Material, stone: Material, iron: Material, gold: Material, far: bool) -> void:
	var posts: Array = []
	var rails: Array = []
	var n: int = 0
	var front: Array = [walls()[0], walls()[1]]
	var sides: Array = [walls()[2], walls()[3], walls()[4]]
	for w in sides:
		var a := Vector3(w[0].x, 0.0, w[0].y)
		var b := Vector3(w[1].x, 0.0, w[1].y)
		var bays: int = maxi(1, roundi(a.distance_to(b) / 2.7))
		var along: Vector3 = (b - a).normalized()
		for i in bays + 1:
			n += 1
			var tilt := Basis(along, 0.05 * sin(n * 2.3)) * Basis(Vector3.UP, n * 1.1)
			posts.append(Transform3D(tilt, a.lerp(b, float(i) / bays) + Vector3.UP * (0.55 + 0.05 * sin(n * 1.7))))
			if i == bays:
				continue
			var mid: Vector3 = a.lerp(b, (i + 0.5) / bays)
			for y: float in [0.45, 0.92]:
				var turn := Basis(Vector3.UP, atan2(along.x, along.z)) * Basis(Vector3.RIGHT, 0.025 * sin(n * 3.1 + y * 5.0))
				rails.append(Transform3D(turn * Basis.from_scale(Vector3(1.0, 1.0, a.distance_to(b) / bays + 0.12)), mid + Vector3.UP * y))
	for cx in [-HALF_W + 0.1, HALF_W - 0.1]:
		posts.append(Transform3D(Basis.from_scale(Vector3(1.25, 1.45, 1.25)), Vector3(cx, 0.70, 0.0)))
	_many(yard, "FencePosts", _box(Vector3(0.13, 1.25, 0.13)), posts, wood)
	_many(yard, "FenceRails", _box(Vector3(0.06, 0.10, 1.0)), rails, wood)
	var plinths: Array = []
	var pickets: Array = []
	var tips: Array = []
	var irails: Array = []
	for w in front:
		var a2 := Vector3(w[0].x, 0.0, w[0].y)
		var b2 := Vector3(w[1].x, 0.0, w[1].y)
		var long: float = a2.distance_to(b2)
		var mid2: Vector3 = (a2 + b2) * 0.5
		var dir: Vector3 = (b2 - a2) / long
		var yaw: float = atan2(dir.x, dir.z)
		plinths.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(0.34, 0.42, long + 0.2)), mid2 + Vector3.UP * 0.21))
		for y2: float in [0.62, 1.08]:
			irails.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(0.05, 0.07, long)), mid2 + Vector3.UP * y2))
		var count: int = int(long / 0.17)
		for i in count + 1:
			var p: Vector3 = a2.lerp(b2, float(i) / maxi(count, 1)) + Vector3.UP * 0.95
			pickets.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(0.034, 1.12, 0.034)), p))
			tips.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(0.075, 0.13, 0.045)), p + Vector3.UP * 0.59))
	_many(yard, "FrontPlinth", _box(Vector3.ONE), plinths, stone)
	_many(yard, "FrontRails", _box(Vector3.ONE), irails, iron)
	_many(yard, "FrontPickets", _box(Vector3.ONE), pickets, iron)
	_many(yard, "FrontTips", _box(Vector3.ONE), tips, gold)
	if not far:
		var balls: Array = []
		for cx in [-HALF_W + 0.1, HALF_W - 0.1]:
			balls.append(Transform3D(Basis.from_scale(Vector3(3.2, 3.2, 3.2)), Vector3(cx, 1.58, 0.0)))
		var ball := SphereMesh.new()
		ball.radius = 0.11
		ball.height = 0.22
		_many(yard, "FrontBalls", ball, balls, gold)


static func _arch(yard: Node3D, wood: Material, iron: Material, gold: Material, far: bool) -> void:
	var beams: Array = [Transform3D(Basis.from_scale(Vector3(0.24, 4.3, 0.24)), Vector3(-GATE_HALF, 2.0, 0.0)),
		Transform3D(Basis.from_scale(Vector3(0.24, 4.3, 0.24)), Vector3(GATE_HALF, 2.0, 0.0)),
		Transform3D(Basis.from_scale(Vector3(5.4, 0.22, 0.26)), Vector3(0.0, 4.1, 0.0)),
		Transform3D(Basis.from_scale(Vector3(0.12, 1.25, 0.12)), Vector3(0.0, 4.8, 0.0)),
		Transform3D(Basis.from_scale(Vector3(0.72, 0.12, 0.12)), Vector3(0.0, 5.0, 0.0)),
		Transform3D(Basis.from_scale(Vector3(0.6, 0.15, 0.3)), Vector3(-GATE_HALF, 4.22, 0.0)),
		Transform3D(Basis.from_scale(Vector3(0.6, 0.15, 0.3)), Vector3(GATE_HALF, 4.22, 0.0))]
	_many(yard, "GateArch", _box(Vector3.ONE), beams, wood)
	var ball := SphereMesh.new()
	ball.radius = 0.14
	ball.height = 0.28
	_many(yard, "GateFinial", ball, [Transform3D(Basis.IDENTITY, Vector3(0.0, 5.42, 0.0))], gold)
	if not far:
		Ep2Signpost.board(yard, Vector3(2.7, 0.56, 0.07), Vector3(0.0, 3.62, -0.02), wood, "CEMETERY")
		var bars: Array = []
		for side in [-1.0, 1.0]:
			var pivot := Vector3(side * GATE_HALF, 0.0, 0.0)
			var ang: float = side * 1.25
			var along := Vector3(-sin(ang) * side, 0.0, cos(ang) * side)
			var reach: float = GATE_HALF - 0.15
			for k in 6:
				var t: float = (float(k) + 0.5) / 6.0
				var p: Vector3 = pivot + along * reach * t
				bars.append(Transform3D(Basis.from_scale(Vector3(0.035, 1.75 + 0.18 * sin(k * 1.7 + float(side)), 0.035)), p + Vector3.UP * 0.98))
			for y: float in [0.35, 1.45]:
				bars.append(Transform3D(Basis(Vector3.UP, atan2(along.x, along.z)) * Basis.from_scale(Vector3(0.06, 0.06, reach)), pivot + along * reach * 0.5 + Vector3.UP * y))
		_many(yard, "GateLeaves", _box(Vector3.ONE), bars, iron)
		var lamps: Array = []
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(1.0, 0.80, 0.5)
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.68, 0.34)
		glow.emission_energy_multiplier = 2.0
		for side in [-1.0, 1.0]:
			lamps.append(Transform3D(Basis.from_scale(Vector3(0.17, 0.26, 0.17)), Vector3(side * (GATE_HALF + 0.22), 2.42, 0.0)))
		_many(yard, "GateLanterns", _box(Vector3.ONE), lamps, glow)
		var cap: Array = [Transform3D(Basis.from_scale(Vector3(0.32, 0.09, 0.32)), Vector3(-GATE_HALF - 0.22, 2.58, 0.0)),
			Transform3D(Basis.from_scale(Vector3(0.32, 0.09, 0.32)), Vector3(GATE_HALF + 0.22, 2.58, 0.0))]
		_many(yard, "GateLanternCaps", _box(Vector3.ONE), cap, iron)
		var o := OmniLight3D.new()
		o.name = "GateLight"
		o.position = Vector3(0.0, 3.0, -1.2)
		o.light_color = Color(1.0, 0.74, 0.42)
		o.light_energy = 1.1
		o.omni_range = 9.0
		o.omni_attenuation = 1.4
		o.shadow_enabled = false
		yard.add_child(o)


## A pale gravel walk from the gate up the aisle and across to the graves on the left.
static func _aisle(yard: Node3D) -> void:
	var mat: ShaderMaterial = Ep2LakeRoad.dirt_road_material()
	mat.set_shader_parameter("dust_tint", Vector3(0.72, 0.63, 0.50))
	mat.set_shader_parameter("rut_dark", 0.12)
	Ep2LakeRoad.ribbon(yard, Ep2LakeRoad.smooth([Vector2(0.0, 1.6), Vector2(0.2, 5.0), Vector2(1.2, 8.0), Vector2(1.7, 12.0), Vector2(1.7, 22.6)], 1.2), 1.7, mat, 0.02).name = "AisleNew"
	Ep2LakeRoad.ribbon(yard, Ep2LakeRoad.smooth([Vector2(1.2, 8.0), Vector2(-0.6, 8.6), Vector2(-1.4, 10.0), Vector2(-1.4, 22.0)], 1.2), 1.3, mat, 0.019).name = "AisleOld"


## The bare trees, tall enough to find the place by from the road.
static func _trees(yard: Node3D, wood: Material) -> void:
	var limbs: Array = []
	for t in TREES:
		var at := Vector3(float(t[0]), 0.0, float(t[1]))
		var sc: float = float(t[2])
		_limb(limbs, at - Vector3.UP * 0.2, Vector3(0.05 + 0.05 * sin(sc * 9.0), 1.0, 0.03).normalized(), 3.4 * sc, 0.34 * sc, 0, sc * 3.0)
	var m := CylinderMesh.new()
	m.top_radius = 0.68
	m.bottom_radius = 1.0
	m.height = 1.0
	m.radial_segments = 7
	m.rings = 1
	_many(yard, "BareTree", m, limbs, wood)


static func _limb(out: Array, from: Vector3, dir: Vector3, long: float, thick: float, level: int, spin: float) -> void:
	var side: Vector3 = dir.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var b := Basis(side, dir, side.cross(dir))
	out.append(Transform3D(b * Basis.from_scale(Vector3(thick, long, thick)), from + dir * long * 0.5))
	if level >= 4:
		return
	var tip: Vector3 = from + dir * long * 0.97
	for i in (2 if level < 3 else 3):
		var a: float = spin + 2.1 * level + TAU * i / (2.0 if level < 3 else 3.0)
		var lean: float = 0.42 + 0.16 * sin(a * 3.0 + level)
		var to: Vector3 = (dir * cos(lean) + (side * cos(a) + side.cross(dir) * sin(a)) * sin(lean) + Vector3.UP * 0.12).normalized()
		_limb(out, tip, to, long * (0.72 + 0.08 * sin(a)), thick * 0.66, level + 1, a)


static func _old_graves(yard: Node3D, wood: Material, stone: Material) -> void:
	var slabs: Array = []
	var caps: Array = []
	var bars: Array = []
	var mounds: Array = []
	for row in OLD:
		var at := Vector3(row[0], 0.0, row[1])
		var head: Vector3 = at + Vector3(0.0, 0.0, 1.0)
		var tilt := Basis(Vector3.FORWARD, float(row[3])) * Basis(Vector3.RIGHT, float(row[3]) * 0.7)
		mounds.append(mound_xform(at, 0.45))
		if row[2]:
			slabs.append(Transform3D(tilt, head + tilt * Vector3(0.0, 0.36, 0.0)))
			caps.append(Transform3D(tilt * Basis(Vector3.RIGHT, PI * 0.5), head + tilt * Vector3(0.0, 0.76, 0.0)))
		else:
			bars.append_array(cross_xforms(head, tilt))
	_many(yard, "OldStones", _box(Vector3(0.56, 0.80, 0.11)), slabs, stone)
	var cap := CylinderMesh.new()
	cap.top_radius = 0.28
	cap.bottom_radius = 0.28
	cap.height = 0.11
	cap.radial_segments = 20
	_many(yard, "OldStoneTops", cap, caps, stone)
	_many(yard, "OldCrosses", _box(Vector3.ONE), bars, wood)
	_many(yard, "OldMounds", mound_mesh(), mounds, earth(EARTH.lerp(Color(0.62, 0.50, 0.34), 0.6)))


static func _crypt(yard: Node3D, stone: Material, stone_dark: Material, iron: Material, gold: Material) -> void:
	var c := Node3D.new()
	c.name = "Crypt"
	var cx: float = CRYPT.position.x + CRYPT.size.x * 0.5
	var cz: float = CRYPT.position.y + CRYPT.size.y * 0.5
	c.position = Vector3(cx, 0.0, cz)
	yard.add_child(c)
	var hw: float = CRYPT.size.x * 0.5
	var hd: float = CRYPT.size.y * 0.5
	var wall_h: float = CRYPT_H
	var y_mid: float = 0.28 + wall_h * 0.5
	var door_x: float = -0.36 * hw
	var door_half: float = 0.58
	_many(c, "CryptBase", _box(Vector3.ONE), [Transform3D(Basis.from_scale(Vector3(hw * 2.0 + 0.4, 0.28, hd * 2.0 + 0.4)), Vector3(0.0, 0.14, 0.0))], stone_dark)
	var walls_x: Array = [Transform3D(Basis.from_scale(Vector3(0.34, wall_h, hd * 2.0)), Vector3(-hw + 0.17, y_mid, 0.0)),
		Transform3D(Basis.from_scale(Vector3(0.34, wall_h, hd * 2.0)), Vector3(hw - 0.17, y_mid, 0.0))]
	_many(c, "CryptWallsX", _box(Vector3.ONE), walls_x, stone)
	# front wall (local -z, facing the gate) either side of the doorway, and the lintel over it
	var left_w: float = (door_x - door_half) - (-hw)
	var right_w: float = hw - (door_x + door_half)
	var walls_z: Array = [Transform3D(Basis.from_scale(Vector3(hw * 2.0, wall_h, 0.34)), Vector3(0.0, y_mid, hd - 0.17))]
	if left_w > 0.01:
		walls_z.append(Transform3D(Basis.from_scale(Vector3(left_w, wall_h, 0.34)), Vector3(-hw + left_w * 0.5, y_mid, -hd + 0.17)))
	if right_w > 0.01:
		walls_z.append(Transform3D(Basis.from_scale(Vector3(right_w, wall_h, 0.34)), Vector3(hw - right_w * 0.5, y_mid, -hd + 0.17)))
	_many(c, "CryptWallsZ", _box(Vector3.ONE), walls_z, stone)
	_many(c, "CryptLintel", _box(Vector3.ONE), [Transform3D(Basis.from_scale(Vector3(door_half * 2.0, wall_h - 1.86, 0.34)), Vector3(door_x, 0.28 + 1.86 + (wall_h - 1.86) * 0.5, -hd + 0.17))], stone)
	# pilasters, cornice, gable roof with ridge along z
	for sx in [-1.0, 1.0]:
		_many(c, "CryptPilaster", _box(Vector3.ONE), [Transform3D(Basis.from_scale(Vector3(0.34, wall_h + 0.1, 0.2)), Vector3(sx * (hw - 0.2), y_mid, -hd - 0.02))], stone_dark)
	_many(c, "CryptCornice", _box(Vector3.ONE), [Transform3D(Basis.from_scale(Vector3(hw * 2.0 + 0.5, 0.2, hd * 2.0 + 0.5)), Vector3(0.0, 0.28 + wall_h + 0.1, 0.0))], stone_dark)
	var roof := PrismMesh.new()
	roof.size = Vector3(hw * 2.0 + 0.6, 1.05, hd * 2.0 + 0.5)
	roof.left_to_right = 0.5
	var rm := MeshInstance3D.new()
	rm.name = "CryptRoof"
	rm.mesh = roof
	rm.material_override = stone_dark
	rm.position = Vector3(0.0, 0.28 + wall_h + 0.2 + 0.525, 0.0)
	c.add_child(rm)
	# the door in the front wall: iron with a brass cross, on a stone step
	var dz: float = -hd + 0.17
	_many(c, "CryptDoorFrame", _box(Vector3.ONE), [Transform3D(Basis.from_scale(Vector3(1.16, 1.98, 0.14)), Vector3(door_x, 0.28 + 0.99, dz - 0.1))], stone_dark)
	_many(c, "CryptDoor", _box(Vector3.ONE), [Transform3D(Basis.from_scale(Vector3(0.88, 1.78, 0.08)), Vector3(door_x, 0.28 + 0.93, dz - 0.19))], iron)
	_many(c, "CryptCrossV", _box(Vector3.ONE), [Transform3D(Basis.from_scale(Vector3(0.09, 0.62, 0.05)), Vector3(door_x, 0.28 + 1.12, dz - 0.245))], gold)
	_many(c, "CryptCrossH", _box(Vector3.ONE), [Transform3D(Basis.from_scale(Vector3(0.4, 0.09, 0.05)), Vector3(door_x, 0.28 + 1.24, dz - 0.245))], gold)
	_many(c, "CryptStep", _box(Vector3.ONE), [Transform3D(Basis.from_scale(Vector3(1.7, 0.16, 0.5)), Vector3(door_x, 0.08, dz - 0.45))], stone_dark)
	# a stone urn on each front corner of the cornice
	var urn := CylinderMesh.new()
	urn.top_radius = 0.2
	urn.bottom_radius = 0.08
	urn.height = 0.42
	urn.radial_segments = 10
	var urns: Array = []
	for sx in [-1.0, 1.0]:
		urns.append(Transform3D(Basis.IDENTITY, Vector3(sx * (hw - 0.34), 0.28 + wall_h + 0.62, -hd + 0.02)))
	_many(c, "CryptUrns", urn, urns, stone)
	# a gold cross on the gable front (facing the gate)
	var gy: float = 0.28 + wall_h + 0.2 + 0.36
	_many(c, "CryptRoofCrossV", _box(Vector3.ONE), [Transform3D(Basis.from_scale(Vector3(0.08, 0.62, 0.06)), Vector3(0.0, gy + 0.5, -hd - 0.23))], gold)
	_many(c, "CryptRoofCrossH", _box(Vector3.ONE), [Transform3D(Basis.from_scale(Vector3(0.34, 0.08, 0.06)), Vector3(0.0, gy + 0.6, -hd - 0.23))], gold)


## A stone obelisk on a stepped plinth at the head of the aisle.
static func _obelisk(yard: Node3D, stone: Material, gold: Material) -> void:
	var o := Node3D.new()
	o.name = "Obelisk"
	o.position = OBELISK
	yard.add_child(o)
	_many(o, "ObeliskPlinth", _box(Vector3.ONE), [Transform3D(Basis.from_scale(Vector3(1.05, 0.34, 1.05)), Vector3(0.0, 0.17, 0.0)),
		Transform3D(Basis.from_scale(Vector3(0.8, 0.24, 0.8)), Vector3(0.0, 0.46, 0.0))], stone)
	var shaft := CylinderMesh.new()
	shaft.top_radius = 0.17
	shaft.bottom_radius = 0.33
	shaft.height = 2.3
	shaft.radial_segments = 4
	shaft.rings = 1
	var sm := MeshInstance3D.new()
	sm.name = "ObeliskShaft"
	sm.mesh = shaft
	sm.material_override = stone
	sm.position = Vector3(0.0, 0.58 + 1.15, 0.0)
	sm.rotation.y = PI * 0.25
	o.add_child(sm)
	var tip := CylinderMesh.new()
	tip.top_radius = 0.0
	tip.bottom_radius = 0.24
	tip.height = 0.42
	tip.radial_segments = 4
	tip.rings = 1
	var tm := MeshInstance3D.new()
	tm.name = "ObeliskTip"
	tm.mesh = tip
	tm.material_override = gold
	tm.position = Vector3(0.0, 0.58 + 2.3 + 0.21, 0.0)
	tm.rotation.y = PI * 0.25
	o.add_child(tm)
	# a small plaque facing the gate
	Ep2Signpost.board(o, Vector3(0.64, 0.22, 0.05), Vector3(0.0, 0.46, 0.41), stone, "1849", Color(0.96, 0.80, 0.42))


## Dark cypress cones along the back fence: the yard's silhouette from the road.
static func _cypress(yard: Node3D, far: bool) -> void:
	var cones: Array = []
	var trunks: Array = []
	var tips: Array = []
	var k: int = 0
	for c in CYPRESS:
		var h: float = float(c[2])
		var at := Vector3(float(c[0]), 0.0, float(c[1]))
		k += 1
		# three overlapping, slightly leaning skirts: a column of dark foliage, not a traffic cone
		for tier in 3:
			var lean := Vector3(0.10 * sin(k * 2.1 + tier * 1.7), 0.0, 0.10 * cos(k * 1.3 + tier * 2.3))
			cones.append(Transform3D(Basis(Vector3(0.07 * cos(tier + k), 1.0, 0.07 * sin(tier + k * 0.7)).normalized(), 0.2 * sin(k + tier)) * Basis.from_scale(Vector3(0.52 - 0.06 * tier, h * 0.36, 0.52 - 0.06 * tier)), at + lean + Vector3.UP * (h * (0.40 + 0.2 * tier))))
		tips.append(Transform3D(Basis.from_scale(Vector3(0.3, h * 0.26, 0.3)), at + Vector3.UP * (h * 0.93)))
		trunks.append(Transform3D(Basis.from_scale(Vector3(0.22, 0.9, 0.22)), at + Vector3.UP * 0.45))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 1.0
	cone.height = 1.0
	cone.radial_segments = 9
	cone.rings = 2
	var leaf := _mat(Color(0.13, 0.20, 0.14), 0.98)
	if far:
		leaf.disable_fog = true
		leaf.albedo_color = leaf.albedo_color.lerp(Color(0.40, 0.42, 0.36), 0.45)
	_many(yard, "Cypress", cone, cones, leaf)
	_many(yard, "CypressTop", cone, tips, leaf)
	_many(yard, "CypressTrunk", _box(Vector3.ONE), trunks, _mat(WOOD))


## The two boards of a grave's cross, for a one-metre box.
static func cross_xforms(head: Vector3, tilt: Basis) -> Array:
	return [Transform3D(tilt * Basis.from_scale(Vector3(0.10, 1.25, 0.05)), head + tilt * Vector3(0.0, 0.48, 0.0)),
		Transform3D(tilt * Basis.from_scale(Vector3(0.62, 0.11, 0.05)), head + tilt * Vector3(0.0, 0.76, -0.05))]


static func mound_mesh() -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 16
	m.rings = 8
	return m


## Earth heaped over a grave; `full` 1 is fresh, and it settles with the years.
static func mound_xform(at: Vector3, full: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(1.0, 0.52 * full, 2.15)), at - Vector3.UP * 0.03)
