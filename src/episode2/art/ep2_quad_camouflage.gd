class_name Ep2QuadCamouflage
extends Node3D
## The hide over the flame quad: a cloth net draped on it (baked simulation), cut fir boughs laid down the net like thatch, and two young
## firs leaning on it with their butts on the ground. Inferno's fist moves every piece; each one comes to rest on the ground and stays.
## Local frame = the quad's (+z nose, +x the side he works from).

const BAKE := "res://src/episode2/assets/woods/quad_net.res"
const BOUGH_SPACING := 2.2                          # net cells between bough butts
const BOUGH_CELLS := 7.0                            # a bough's length in net cells
const BOUGH_WIDTH := 1.05
const BOUGH_TINT := Color(0.74, 0.84, 0.66)         # cut boughs, a shade duller than the living firs
const BOUGH_FILL := 0.30                            # the heap is seen from its shaded side
const HEM_REACH := 0.55                             # how far a bough's tip may hang past the net's hem
const FIR_LENGTH := 3.6
const FIR_STEM_R := 0.055
const FIR_GRIP := 1.85                              # metres up the stem from the butt
const FIR_REST_CLEAR := 0.16                        # stem to net: the boughs between them
## [butt on the ground, where the top leans, where it lands (butt), the way it lies]
const FIRS: Array = [
	[Vector3(2.35, 0.0, 1.15), Vector2(-0.35, 0.45), Vector3(4.0, 0.0, 3.3), Vector3(0.96, 0.0, 0.28)],
	[Vector3(2.35, 0.0, -0.10), Vector2(-0.35, -0.85), Vector3(4.4, 0.0, 2.3), Vector3(0.90, 0.0, 0.44)]]
const FLIGHT_S := 0.72
const ROCK_S := 0.7

enum Fir { LEANING, HELD, FLYING, DOWN }

var bake: Ep2QuadNetBake = null
var net_time: float = 0.0
var net_mesh: MeshInstance3D = null
var bough_mesh: MeshInstance3D = null
## The fist's offset from the baked grip (local): the cloth near the grip follows the drawn hand.
var grip_pull: Vector3 = Vector3.ZERO
var _pts := PackedVector3Array()
var _cache: Dictionary = {}                         # frame -> PackedVector3Array (two at most)
var _rest := PackedVector3Array()
var _boughs: Array = []                             # [butt, mid, tip, side a, side b, overhang (m), lift, width, twist]
var _uv := PackedVector2Array()
var _tris := PackedInt32Array()
var _near_grip: Array = []                          # [vertex, weight]
var _firs: Array = []                               # Dictionary per fir


func build(meshes: Dictionary, bark: Material, needles: ShaderMaterial) -> void:
	bake = load(BAKE) as Ep2QuadNetBake
	_rest = bake.frame_points(0)
	_build_grid()
	_lay_boughs()
	net_mesh = MeshInstance3D.new()
	net_mesh.name = "Net"
	net_mesh.material_override = _cloth()
	add_child(net_mesh)
	bough_mesh = MeshInstance3D.new()
	bough_mesh.name = "Boughs"
	var still: ShaderMaterial = needles.duplicate() as ShaderMaterial
	still.set_shader_parameter("sway", 0.0)
	still.set_shader_parameter("flutter", 0.0)
	var cut: ShaderMaterial = still.duplicate() as ShaderMaterial
	cut.set_shader_parameter("tint", BOUGH_TINT)
	cut.set_shader_parameter("fill", BOUGH_FILL)
	bough_mesh.material_override = cut
	add_child(bough_mesh)
	_build_firs(meshes, bark, still)
	reset()


## Everything back as it was hidden (checkpoint retry).
func reset() -> void:
	grip_pull = Vector3.ZERO
	set_net_time(0.0)
	for f in _firs:
		f["state"] = Fir.LEANING
		(f["node"] as Node3D).transform = f["rest"]


# --- the net ---------------------------------------------------------------------------------------------

func net_done() -> bool:
	return net_time >= bake.duration()


## The baked grip point (local) at net time `t`.
func grip_at(t: float) -> Vector3:
	var x: float = clampf(t * bake.fps, 0.0, float(bake.frames - 1))
	var i: int = mini(int(x), bake.frames - 2)
	return bake.point(i, bake.grip).lerp(bake.point(i + 1, bake.grip), x - float(i))


func net_points() -> PackedVector3Array:
	return _pts


func set_net_time(t: float) -> void:
	net_time = clampf(t, 0.0, bake.duration())
	var x: float = net_time * bake.fps
	var i: int = mini(int(x), bake.frames - 2)
	var a: PackedVector3Array = _frame(i)
	var b: PackedVector3Array = _frame(i + 1)
	var k: float = x - float(i)
	_pts.resize(a.size())
	for v in a.size():
		_pts[v] = a[v].lerp(b[v], k)
	if grip_pull != Vector3.ZERO:
		for g in _near_grip:
			_pts[int(g[0])] += grip_pull * float(g[1])
	_draw_net()
	_draw_boughs()


func _frame(i: int) -> PackedVector3Array:
	if not _cache.has(i):
		for k in _cache.keys():
			if absi(int(k) - i) > 1:
				_cache.erase(k)
		_cache[i] = bake.frame_points(i)
	return _cache[i]


func _build_grid() -> void:
	for i in bake.nx:
		for j in bake.nz:
			_uv.append(Vector2(i, j) * bake.cell)
	for i in bake.nx - 1:
		for j in bake.nz - 1:
			var a: int = i * bake.nz + j
			_tris.append_array([a, a + bake.nz, a + 1, a + 1, a + bake.nz, a + bake.nz + 1])
	var gi: int = bake.grip / bake.nz
	var gj: int = bake.grip % bake.nz
	for i in range(maxi(0, gi - 4), mini(bake.nx, gi + 5)):
		for j in range(maxi(0, gj - 4), mini(bake.nz, gj + 5)):
			var d: float = Vector2(i - gi, j - gj).length()
			if d < 4.2:
				_near_grip.append([i * bake.nz + j, 1.0 - smoothstep(1.0, 4.2, d)])


func _cloth() -> Material:
	var src: StandardMaterial3D = Ep2Pbr.make("fabric_burlap", Color(0.30, 0.30, 0.17), 0.8) if Ep2Pbr.available() else null
	var m: StandardMaterial3D = src.duplicate() as StandardMaterial3D if src != null else StandardMaterial3D.new()
	m.uv1_triplanar = false
	m.normal_enabled = false
	m.albedo_color = Color(0.20, 0.22, 0.11)
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _draw_net() -> void:
	var n: int = bake.nz
	var nrm := PackedVector3Array()
	nrm.resize(_pts.size())
	for i in bake.nx:
		for j in n:
			var v: int = i * n + j
			var dx: Vector3 = _pts[mini(i + 1, bake.nx - 1) * n + j] - _pts[maxi(i - 1, 0) * n + j]
			var dz: Vector3 = _pts[i * n + mini(j + 1, n - 1)] - _pts[i * n + maxi(j - 1, 0)]
			nrm[v] = dz.cross(dx).normalized()
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _pts
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_INDEX] = _tris
	_set_mesh(net_mesh, arr)


static func _set_mesh(mi: MeshInstance3D, arr: Array) -> void:
	var m: ArrayMesh = mi.mesh as ArrayMesh
	if m == null:
		m = ArrayMesh.new()
		mi.mesh = m
	m.clear_surfaces()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


# --- the boughs ------------------------------------------------------------------------------------------

static func _rand(i: float, j: float, k: float) -> float:
	var h: float = sin(i * 12.9898 + j * 78.233 + k * 37.719) * 43758.5453
	return h - floor(h)


## Thatch: every bough lies down the slope with its butt toward the ridge, the upper rows over the lower ones.
func _lay_boughs() -> void:
	var mid := Vector2(float(bake.nx - 1), float(bake.nz - 1)) * 0.5
	var rows: Array = []
	var gi: float = 0.6
	while gi < float(bake.nx) - 0.6:
		var gj: float = 0.6
		while gj < float(bake.nz) - 0.6:
			var c := Vector2(gi + (_rand(gi, gj, 1.0) - 0.5) * 1.6, gj + (_rand(gi, gj, 2.0) - 0.5) * 1.6)
			var out := Vector2((c.x - mid.x) / mid.x, (c.y - mid.y) / mid.y)
			rows.append([out.length(), c, out])
			gj += BOUGH_SPACING
		gi += BOUGH_SPACING
	rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	for r in rows.size():
		var c: Vector2 = rows[r][1]
		var out: Vector2 = rows[r][2]
		var dir: Vector2 = Vector2(out.x * absf(out.x), out.y * absf(out.y))
		dir = (dir.normalized() if dir.length() > 0.02 else Vector2.RIGHT).rotated((_rand(c.x, c.y, 3.0) - 0.5) * 0.9)
		var butt: Vector2 = c - dir * BOUGH_CELLS * 0.35
		butt = butt.clamp(Vector2.ZERO, mid * 2.0)
		var run: float = BOUGH_CELLS
		while run > 2.0 and not Rect2(Vector2.ZERO, mid * 2.0 + Vector2(0.01, 0.01)).has_point(butt + dir * run):
			run -= 0.5
		var side := Vector2(-dir.y, dir.x)
		var m: Vector2 = butt + dir * run * 0.5
		_boughs.append([_at(butt), _at(m), _at(butt + dir * run), _at(m - side * 1.5), _at(m + side * 1.5),
			minf(HEM_REACH, (BOUGH_CELLS - run) * bake.cell), 0.035 + 0.07 * float(r) / float(rows.size()),
			BOUGH_WIDTH * (0.85 + 0.4 * _rand(c.x, c.y, 4.0)), (_rand(c.x, c.y, 5.0) - 0.5) * 0.7])


func _at(g: Vector2) -> int:
	return clampi(roundi(g.x), 0, bake.nx - 1) * bake.nz + clampi(roundi(g.y), 0, bake.nz - 1)


func bough_count() -> int:
	return _boughs.size()


func _draw_boughs() -> void:
	var pos := PackedVector3Array()
	var nrm := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for b in _boughs:
		var p0: Vector3 = _pts[b[0]]
		var p1: Vector3 = _pts[b[1]]
		var p2: Vector3 = _pts[b[2]]
		var along: Vector3 = p2 - p0
		if along.length_squared() < 0.04:
			along = (p1 - p0) if (p1 - p0).length_squared() > 0.01 else Vector3(0.3, 0.0, 0.0)
		var ax: Vector3 = along.normalized()
		p2 += (p2 - p1).normalized() * float(b[5])
		var side: Vector3 = _pts[b[4]] - _pts[b[3]]
		side -= ax * side.dot(ax)
		side = side.normalized() if side.length_squared() > 1e-4 else ax.cross(Vector3.UP).normalized()
		var up: Vector3 = side.cross(ax).normalized()
		if up.y < 0.0 and absf(up.y) > 0.3:
			up = -up
			side = -side
		side = side.rotated(ax, float(b[8]))
		var o: int = pos.size()
		var row: int = 0
		for p in [p0, p1, p2]:
			var c: Vector3 = p + up * float(b[6])
			for s in [-0.5, 0.0, 0.5]:
				var q: Vector3 = c + side * (float(s) * float(b[7])) - up * (0.10 * absf(float(s)))
				q.y = maxf(q.y, 0.02)
				pos.append(q)
				nrm.append((up + Vector3.UP * 0.5 + side * float(s) * 0.6).normalized())
				uv.append(Vector2(0.5 + float(s), 0.02 + 0.48 * float(row)))
			row += 1
		for r in 2:
			for s in 2:
				var a: int = o + r * 3 + s
				idx.append_array([a, a + 3, a + 1, a + 1, a + 3, a + 4])
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	_set_mesh(bough_mesh, arr)


# --- the leaning firs --------------------------------------------------------------------------------------

## A fir's own frame: butt at the origin, stem up +y.
func _build_firs(meshes: Dictionary, bark: Material, needles: Material) -> void:
	for i in FIRS.size():
		var spec: Array = FIRS[i]
		var node := Node3D.new()
		node.name = "LeaningFir_%d" % i
		add_child(node)
		var stem := MeshInstance3D.new()
		stem.mesh = meshes["Trunk"]
		stem.material_override = bark
		stem.scale = Vector3(FIR_STEM_R, FIR_LENGTH * 0.97, FIR_STEM_R)
		node.add_child(stem)
		var crown := MeshInstance3D.new()
		crown.mesh = meshes["Crown"]
		crown.material_override = needles
		var box: AABB = crown.mesh.get_aabb()
		var tall: float = (FIR_LENGTH * 1.03 - FIR_GRIP - 0.05) / box.size.y
		crown.scale = Vector3(tall * 1.5, tall, tall * 1.5)
		crown.rotation.y = 2.1 * float(i)
		crown.position.y = FIR_LENGTH * 1.03 - box.end.y * tall
		node.add_child(crown)
		_firs.append({"node": node, "rest": _lean(spec[0], spec[1]), "down": _lying(spec[2], spec[3]), "state": Fir.LEANING,
			"t": 0.0, "from": Transform3D(), "from_q": Quaternion()})


## Leaning on the net: the butt on the ground, the stem just clear of the boughs under it.
func _lean(butt: Vector3, top: Vector2) -> Transform3D:
	var flat := Vector3(top.x - butt.x, 0.0, top.y - butt.z).normalized()
	var side := Vector3(-flat.z, 0.0, flat.x)
	var pitch: float = 0.2
	for p in _rest:
		var d: Vector3 = p - butt
		var run: float = d.dot(flat)
		if run > 0.1 and run < FIR_LENGTH and absf(d.dot(side)) < 0.25:
			pitch = maxf(pitch, atan2(p.y + FIR_REST_CLEAR, run))
	var up: Vector3 = flat * cos(pitch) + Vector3.UP * sin(pitch)
	return Transform3D(Basis(side, up, side.cross(up).normalized()).orthonormalized(), butt + Vector3(0.0, -0.03, 0.0))


## Lying on the ground: the butt down, the crown propped a little on its own branches.
func _lying(butt: Vector3, along: Vector3) -> Transform3D:
	var up: Vector3 = (along.normalized() + Vector3.UP * 0.13).normalized()
	var side: Vector3 = up.cross(Vector3.UP).normalized()
	return Transform3D(Basis(side, up, side.cross(up).normalized()).orthonormalized(), butt + Vector3(0.0, 0.05, 0.0))


func fir_count() -> int:
	return _firs.size()


func fir_state(i: int) -> int:
	return int(_firs[i]["state"])


func fir_node(i: int) -> Node3D:
	return _firs[i]["node"]


## Where his fist closes on fir `i`'s stem (local) while it leans.
func fir_grip(i: int) -> Vector3:
	return (_firs[i]["rest"] as Transform3D) * Vector3(0.0, FIR_GRIP, 0.0)


func take_fir(i: int) -> void:
	_firs[i]["state"] = Fir.HELD


## Fir `i` in his fist at `fist` (local), `k` 0..1 of the lift: the stem turns from its lean toward upright, tipped the way it will go.
func carry_fir(i: int, fist: Vector3, k: float) -> void:
	var f: Dictionary = _firs[i]
	if int(f["state"]) != Fir.HELD:
		return
	var rest_q: Quaternion = (f["rest"] as Transform3D).basis.get_rotation_quaternion()
	var way: Vector3 = FIRS[i][3]
	var tip: Vector3 = (Vector3.UP + way * 0.45).normalized()
	var turn := Quaternion(rest_q * Vector3.UP, tip)
	var b := Basis(rest_q.slerp(turn * rest_q, smoothstep(0.0, 1.0, k)))
	(f["node"] as Node3D).transform = Transform3D(b, fist - b * Vector3(0.0, FIR_GRIP, 0.0))


func toss_fir(i: int) -> void:
	var f: Dictionary = _firs[i]
	f["state"] = Fir.FLYING
	f["t"] = 0.0
	f["from"] = (f["node"] as Node3D).transform


## Thrown firs fly, land and rock to a stop.
func tick(delta: float) -> void:
	for f in _firs:
		if int(f["state"]) != Fir.FLYING:
			continue
		f["t"] = float(f["t"]) + delta
		var t: float = f["t"]
		var from: Transform3D = f["from"]
		var down: Transform3D = f["down"]
		var k: float = clampf(t / FLIGHT_S, 0.0, 1.0)
		var b := Basis(from.basis.get_rotation_quaternion().slerp(down.basis.get_rotation_quaternion(), k * k * (1.4 - 0.4 * k)))
		var hold := Vector3(0.0, FIR_GRIP, 0.0)
		var c: Vector3 = (from * hold).lerp(down * hold, k)
		c.y += 4.9 * FLIGHT_S * FLIGHT_S * k * (1.0 - k)
		if t > FLIGHT_S:
			var r: float = clampf((t - FLIGHT_S) / ROCK_S, 0.0, 1.0)
			b = Basis(down.basis.x.normalized(), 0.10 * sin(r * PI * 3.0) * (1.0 - r) * (1.0 - r)) * b
			if r >= 1.0:
				f["state"] = Fir.DOWN
				(f["node"] as Node3D).transform = down
				continue
			(f["node"] as Node3D).transform = Transform3D(b, down.origin)
			continue
		(f["node"] as Node3D).transform = Transform3D(b, c - b * hold)
