extends RefCounted
## One man's pickaxe on a rock at his feet: up over his shoulder, down on the dirt that cakes it, a wrench to lever the dirt off, and up
## again. Between spells the pick stands on its head in front of him and he leans on the butt.

const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const SWING := preload("res://src/episode2/extras/stockpile/yard_swing.gd")
const LONG := 0.92
const HEAD_AT := 0.87                    # m up the shaft: the eye of the head
const TIP := Vector3(0.0, 0.80, 0.31)    # the point that strikes
const FLAT := PI * 0.5                   # turned about its shaft so that it lies flat on the ground
const HIT_AT := 0.52                     # s into the stroke
const PRY_TO := 0.92
const LONG_S := 1.75

var node: Node3D = null
var t: float = 0.0
var pace: float = 1.0
var held: float = 0.0                    # 0 = leaning on it, 1 = working
var stand := Vector3.ZERO                # where he stands to it
var yaw: float = 0.0
var _swing: RefCounted = null


func setup(parent: Node3D) -> void:
	node = _build()
	parent.add_child(node)


## Stand `m` so that the point lands on `at` (world, the rock's crown) when he comes from `side` of it (a ground direction).
func measure(m: Node3D, at: Vector3, side: Vector3) -> void:
	yaw = atan2(-side.x, -side.z)
	_swing = SWING.new()
	_swing.measure(m, TIP, at.y - SITE.ground(at))
	var tip: Vector3 = _swing.at(_swing.hit) * TIP
	stand = at - Basis(Vector3.UP, yaw) * Vector3(tip.x, 0.0, tip.z)


## One frame of the stroke; "hit" the moment the point lands, "done" when it is back up. `wait`: he holds it over his shoulder.
func stroke(m: Node3D, delta: float, wait: bool = false) -> String:
	held = move_toward(held, 1.0, delta / 1.1)
	var was: float = t
	if held >= 1.0 and not (wait and t < 0.1):
		t += delta * pace
	_pose(m)
	if t >= LONG_S:
		t = 0.0
		return "done"
	return "hit" if was < HIT_AT and t >= HIT_AT else ""


## Leaning on the butt. `talking`: his body is somebody else's to move, only the hands are ours.
func lean(m: Node3D, delta: float, talking: bool = false) -> void:
	t = 0.0
	held = move_toward(held, 0.0, delta / 1.1)
	_pose(m, talking)


## Somebody else moves his body, fast: the pick comes down in his hands as he goes.
func keep(m: Node3D) -> void:
	t = 0.0
	held = move_toward(held, 0.0, 0.05)
	_pose(m, true, false)


func reset() -> void:
	t = 0.0
	held = 0.0


## Where the swing is in the clip now.
func _k() -> float:
	var hit: float = _swing.hit
	if t < 0.12:
		return SWING.TOP
	if t < HIT_AT:
		return lerpf(SWING.TOP, hit, pow((t - 0.12) / (HIT_AT - 0.12), 1.5))
	if t < PRY_TO:
		return hit - 0.035 * sin((t - HIT_AT) / (PRY_TO - HIT_AT) * PI)
	return lerpf(hit, SWING.TOP, smoothstep(PRY_TO, LONG_S, t))


func _pose(m: Node3D, hands_only: bool = false, body: bool = true) -> void:
	var h: float = smoothstep(0.0, 1.0, held)
	var k: float = _k()
	var up_dir: Vector3 = Vector3(0.05, -1.0, 0.16).normalized()
	var rest: Transform3D = SWING.upright(Vector3(-0.02, 0.97, 0.27), up_dir, Vector3.BACK)
	node.global_transform = m.global_transform * rest.interpolate_with(_swing.at(k), h)
	if not body:
		pass
	elif h > 0.02:
		m.scrub(SWING.CLIP, lerpf(_swing.hit, k, h), 0.5)
	elif not hands_only:
		m.play("Rest")
	var up: Vector3 = node.global_basis.y.normalized()
	var lead: float = clampf((_swing.palm(k, 1) - _swing.at(k).origin).dot(_swing.at(k).basis.y), 0.24, 0.62)
	m.reach("Left", node.global_position + up * lerpf(0.05, 0.08, h), 1.0, 0.86, up)
	m.reach("Right", node.global_position + up * lerpf(0.17, lead, h), 1.0, 0.86, up)


## Ash handle, forged head: two tapering arms that droop from the eye, the front one to a point, the back one to a chisel edge.
static func _build() -> Node3D:
	var n := Node3D.new()
	n.name = "Pickaxe"
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for row in [[0.0, 0.021, 0.027], [0.05, 0.018, 0.023], [0.45, 0.016, 0.021], [0.78, 0.019, 0.026], [LONG, 0.022, 0.030]]:
		rings.append(_ring(Vector3(0.0, row[0], 0.0), Vector3.RIGHT * row[1], Vector3.BACK * row[2], 8))
	_skin(st, rings)
	_part(n, "Handle", st, SITE.tool_wood())
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	rings = []
	for row in [[-0.28, 0.030, 0.004], [-0.20, 0.022, 0.011], [-0.06, 0.020, 0.022], [0.0, 0.032, 0.030], [0.06, 0.020, 0.022], [0.20, 0.013, 0.014], [TIP.z, 0.002, 0.002]]:
		var z: float = row[0]
		var droop: float = (HEAD_AT - TIP.y) * pow(absf(z) / TIP.z, 1.7)
		rings.append(_ring(Vector3(0.0, HEAD_AT - droop, z), Vector3.RIGHT * row[1], Vector3.UP * row[2], 6))
	_skin(st, rings)
	_part(n, "Head", st, SITE.depot_mat("SD_Iron"))
	return n


static func _ring(at: Vector3, a: Vector3, b: Vector3, sides: int) -> Array:
	return range(sides).map(func(i: int) -> Vector3: return at + a * cos(TAU * i / sides) + b * sin(TAU * i / sides))


static func _skin(st: SurfaceTool, rings: Array) -> void:
	st.set_smooth_group(-1)
	var n: int = rings[0].size()
	for r in rings.size() - 1:
		for i in n:
			var j: int = (i + 1) % n
			for v in [rings[r][i], rings[r + 1][i], rings[r][j], rings[r][j], rings[r + 1][i], rings[r + 1][j]]:
				st.add_vertex(v)
	for cap in [rings[0], rings[-1]]:
		for i in range(1, n - 1):
			for v in [cap[0], cap[i], cap[i + 1]]:
				st.add_vertex(v)


static func _part(parent: Node3D, called: String, st: SurfaceTool, mat: Material) -> void:
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = called
	mi.mesh = st.commit()
	var both := mat.duplicate() as StandardMaterial3D
	both.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = both
	parent.add_child(mi)
