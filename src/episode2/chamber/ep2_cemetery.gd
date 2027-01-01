class_name Ep2Cemetery
extends RefCounted
## The town's cemetery, out past the auction house on the way to the train, and the cart track to it off the auction road.
## Three frames: the town's; the auction house's (`house_xform`: the porch, +z on down the road); the yard's (`yard_xform`, in the
## house's: the gate, +z in through it).

const GATE := Vector3(98.0, 0.0, 76.0)             # house frame
const INWARD := 1.022                              # the yard's yaw in the house frame
const HALF_W := 13.0
const DEPTH := 25.5
const GATE_HALF := 2.1
const STOP_IN := 6.0                               # m inside the gate: where the cart stands and turns
## The track's bends, house frame x/z. It leaves the auction road between two lamp posts and keeps 50 m off the grounds.
const TRACK: Array = [Vector2(1.5, -97.0), Vector2(7.0, -90.0), Vector2(18.0, -78.0), Vector2(38.0, -58.0), Vector2(55.0, -35.0),
	Vector2(63.0, -5.0), Vector2(68.0, 25.0), Vector2(76.0, 52.0), Vector2(87.0, 68.5)]
const TRACK_W := 3.4
const WAY_HALF := 7.0                              # m either side of the track he may roam
const YARD_ROUND := 5.0                            # ...and round the fence
const ROAD_KEEPS := 24.0                           # the auction road's own open ground reaches this far to its side
const LEAVES_S := Ep2SharedFacts.AUCTION_PORCH_S - 73.0      # metres down the road where the track passes out of it
const SIGN_AT := Vector3(6.6, 0.0, -98.5)
## New graves, yard frame: rows across the right side, then one more row left of the aisle.
const PLOT_X: Array = [3.2, 5.2, 7.2, 9.2, 11.2]
const PLOT_Z: Array = [10.0, 12.7, 15.4, 18.1, 20.8, 23.5]
const PLOTS := 36
const AISLE_X := 1.7
## The graves that were here before, yard frame: [x, z, stone (else a cross), lean].
const OLD: Array = [[-5.2, 10.2, true, 0.03], [-7.4, 10.0, false, -0.08], [-9.7, 10.3, true, 0.0], [-6.1, 13.0, false, 0.05], [-8.5, 12.8, true, -0.05],
	[-11.0, 13.1, false, 0.1], [-5.3, 15.8, true, 0.0], [-7.6, 15.6, false, 0.04], [-10.2, 15.7, true, 0.07], [-6.3, 18.5, true, -0.04],
	[-9.0, 18.3, false, -0.1], [-5.4, 21.2, false, 0.02], [-8.1, 21.0, true, 0.05], [-10.9, 21.3, true, -0.06]]
const TREE := Vector3(-10.4, 0.0, 5.2)
const WOOD := Color(0.34, 0.27, 0.21)
const STONE := Color(0.56, 0.54, 0.50)
const EARTH := Color(0.36, 0.25, 0.16)

static var _walls: Array = []
static var _solids: Array = []
static var _track: PackedVector3Array = PackedVector3Array()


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


## The track's centre line, house frame, on through the gate to where the cart stands.
static func track() -> PackedVector3Array:
	if _track.is_empty():
		var pts: Array = TRACK.duplicate()
		for z: float in [0.0, STOP_IN]:
			var p: Vector3 = yard_xform() * Vector3(0.0, 0.0, z)
			pts.append(Vector2(p.x, p.z))
		_track = Ep2LakeRoad.smooth(pts, 1.5)
	return _track


# ---------------------------------------------------------------- walking there

static func _nearest_on_track(l: Vector3) -> Vector3:
	var pts: PackedVector3Array = track()
	var best := Vector3.INF
	var least: float = INF
	for i in range(1, pts.size()):
		var q: Vector3 = Geometry3D.get_closest_point_to_segment(l, pts[i - 1], pts[i])
		var d: float = q.distance_squared_to(l)
		if d < least:
			least = d
			best = q
	return best


static func _ground_rect() -> Rect2:
	return Rect2(-HALF_W, 0.0, HALF_W * 2.0, DEPTH).grow(YARD_ROUND)


## Ground between the road and the cemetery that is open to him (house frame).
static func in_way(l: Vector3) -> bool:
	l.y = 0.0
	var y: Vector3 = yard_xform().affine_inverse() * l
	return _ground_rect().has_point(Vector2(y.x, y.z)) or _nearest_on_track(l).distance_to(l) <= WAY_HALF


## `l` held to that ground, clear of the fence, the posts and the headstones (house frame; its height is not changed).
static func walk(l: Vector3, radius: float = 0.35) -> Vector3:
	var at := Vector3(l.x, 0.0, l.z)
	var inv: Transform3D = yard_xform().affine_inverse()
	if not in_way(at):
		var near: Vector3 = _nearest_on_track(at)
		var by_track: Vector3 = near + (at - near).normalized() * WAY_HALF
		var r: Rect2 = _ground_rect()
		var y: Vector3 = inv * at
		var by_yard: Vector3 = yard_xform() * Vector3(clampf(y.x, r.position.x, r.end.x), 0.0, clampf(y.z, r.position.y, r.end.y))
		at = by_track if by_track.distance_to(at) < by_yard.distance_to(at) else by_yard
	var q: Vector3 = inv * at
	var c: Vector2 = Ep2GoldTown.collide(Vector2(q.x, q.z), radius, walls(), solids())
	at = yard_xform() * Vector3(c.x, 0.0, c.y)
	return Vector3(at.x, l.y, at.z)


## The fence, yard frame.
static func walls() -> Array:
	if _walls.is_empty():
		var a := Vector2(-HALF_W, 0.0)
		var b := Vector2(HALF_W, 0.0)
		var d := Vector2(0.0, DEPTH)
		_walls = [[a, Vector2(-GATE_HALF, 0.0)], [Vector2(GATE_HALF, 0.0), b], [a, a + d], [b, b + d], [a + d, b + d]]
	return _walls


static func solids() -> Array:
	if _solids.is_empty():
		_solids = [[Vector2(-GATE_HALF, 0.0), 0.2], [Vector2(GATE_HALF, 0.0), 0.2], [Vector2(TREE.x, TREE.z), 0.45]]
		for row in OLD:
			_solids.append([Vector2(row[0], float(row[1]) + 1.0), 0.32])
	return _solids


# ---------------------------------------------------------------- what stands there

## Built under `parent`, whose frame is the auction house's. `far`: the skyline's copy, with no ground works and no shadows.
static func build(parent: Node3D, far: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "Cemetery"
	parent.add_child(root)
	var wood: StandardMaterial3D = _mat(WOOD)
	var stone: StandardMaterial3D = _mat(STONE)
	if far:
		for m: StandardMaterial3D in [wood, stone]:
			m.disable_fog = true
			m.albedo_color = m.albedo_color.lerp(Color(0.74, 0.62, 0.50), 0.35)
	else:
		var dirt: ShaderMaterial = Ep2LakeRoad.dirt_road_material()
		dirt.set_shader_parameter("dust_tint", Vector3(0.58, 0.40, 0.25))
		Ep2LakeRoad.ribbon(root, track(), TRACK_W, dirt, 0.016).name = "CemeteryTrack"
		Ep2Signpost.standard(root, "CEMETERY", SIGN_AT, PI, 2.3, wood)
		if Ep2Slice.due(): await Ep2Slice.next()
	var yard := Node3D.new()
	yard.name = "Yard"
	yard.transform = yard_xform()
	root.add_child(yard)
	_fence(yard, wood)
	_arch(yard, wood, far)
	if Ep2Slice.due(): await Ep2Slice.next()
	_tree(yard, wood)
	_old_graves(yard, wood, stone)
	if far:
		for mi in root.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


static func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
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


## Split posts and two rails, none of them quite straight.
static func _fence(yard: Node3D, wood: Material) -> void:
	var posts: Array = []
	var rails: Array = []
	var n: int = 0
	for w in walls():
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
	_many(yard, "FencePosts", _box(Vector3(0.13, 1.25, 0.13)), posts, wood)
	_many(yard, "FenceRails", _box(Vector3(0.06, 0.10, 1.0)), rails, wood)


static func _arch(yard: Node3D, wood: Material, far: bool) -> void:
	var beams: Array = [Transform3D(Basis.from_scale(Vector3(0.24, 4.3, 0.24)), Vector3(-GATE_HALF, 2.0, 0.0)),
		Transform3D(Basis.from_scale(Vector3(0.24, 4.3, 0.24)), Vector3(GATE_HALF, 2.0, 0.0)),
		Transform3D(Basis.from_scale(Vector3(5.4, 0.22, 0.26)), Vector3(0.0, 4.1, 0.0)),
		Transform3D(Basis.from_scale(Vector3(0.12, 1.25, 0.12)), Vector3(0.0, 4.8, 0.0)),
		Transform3D(Basis.from_scale(Vector3(0.72, 0.12, 0.12)), Vector3(0.0, 5.0, 0.0))]
	_many(yard, "GateArch", _box(Vector3.ONE), beams, wood)
	if not far:
		Ep2Signpost.board(yard, Vector3(2.7, 0.56, 0.07), Vector3(0.0, 3.62, -0.02), wood, "CEMETERY")


## One bare tree, tall enough to find the place by from the road.
static func _tree(yard: Node3D, wood: Material) -> void:
	var limbs: Array = []
	_limb(limbs, TREE - Vector3.UP * 0.2, Vector3(0.05, 1.0, 0.03).normalized(), 3.4, 0.34, 0, 0.0)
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
