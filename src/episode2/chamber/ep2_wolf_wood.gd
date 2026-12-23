class_name Ep2WolfWood
extends Node3D
## The wolves' own ground, either side of the bear woods: old fir forest that closes in with every step away from the trail, windfall, dead
## standing timber, boulders, dens with old bones, and a cold mist that thickens the deeper he goes. It screens whoever comes through it
## (`screened`), and its brush shakes where a wolf pushes past (`stir`).

const SHADER := preload("res://src/episode2/art/river_wood.gdshader")
const Z_FROM := -20.0
const Z_TO := 332.0
const SLICE_Z := 44.0
const BLOCK_X := 80.0                     # each slice is cut into blocks this wide, culled on their own
const START_D := 41.0                     # metres from the trail's line to the first of these trees
const FAR_X := 200.0
const FIR_STEP := 5.3
const BRUSH_STEP := 4.4
const DRAW := 165.0
const DRAW_BRUSH := 110.0
const CELL := 8.0
const STIRS := 8
## The dens: [x, z, turn]. A low rock hollow, bones in front of it, no tree within DEN_CLEAR.
const DENS := [[-88.0, 58.0, 1.45], [92.0, 78.0, -1.5], [-96.0, 164.0, 1.7], [90.0, 196.0, -1.6]]
const DEN_CLEAR := 7.5
## Mist: none at MIST_FROM metres from the trail, all of it at MIST_FULL.
const MIST_FROM := 40.0
const MIST_FULL := 100.0
const MIST_DENSITY := 0.040
const MIST_COLOR := Color(0.56, 0.61, 0.63)
const MIST_GLOW := 1.45                   # the mist holds the daylight: dark shapes stand out against it
const MIST_RATE := 0.45                   # share of the whole change it can make in a second

var mist: float = 0.0
var trees: int = 0
var _woods: WoodsQuadChamber = null
var _screens: Dictionary = {}             # Vector2i cell -> [[Vector2 at, radius of the boughs at eye height]]
var _mats: Array = []
var _kinds: Array = []
var _clear: Dictionary = {}               # the air as it was before the mist
var _centre := PackedVector2Array()       # (z, x) down the middle of the trail and the road


func setup(woods: WoodsQuadChamber) -> void:
	name = "WolfWood"
	_woods = woods
	for tr in [WoodsQuadChamber.SNEAK_TRAIL, WoodsQuadChamber.RIDE_TRAIL]:
		for p in tr:
			_centre.append(Vector2((p as Vector2).y, (p as Vector2).x))


static func slices() -> int:
	return int(ceil((Z_TO - Z_FROM) / SLICE_Z)) * 2


# --- growing it ------------------------------------------------------------------------------------------------------------------

func _mat(tex: String, height: float, tint: Color, shake: float, flutter: float, cutout: bool = true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("albedo_tex", load(tex))
	m.set_shader_parameter("bend_height", height)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("wind", 0.006 * height)
	m.set_shader_parameter("shake", shake)
	m.set_shader_parameter("flutter", flutter)
	m.set_shader_parameter("cutout", cutout)
	m.set_shader_parameter("fill", 0.36)
	m.set_shader_parameter("glow", 0.42)
	m.set_shader_parameter("reach", 2.6)
	_mats.append(m)
	return m


func _make_kinds() -> void:
	var bark := _mat(WoodsQuadChamber.BARK_TEX, 14.0, Color(0.46, 0.44, 0.42), 0.25, 0.0, false)
	var needles := _mat(WoodsQuadChamber.BRANCH_TEX, 14.0, Color(0.70, 0.86, 0.72), 0.25, 0.10)
	var low := _mat(WoodsQuadChamber.BRANCH_TEX, 2.4, Color(0.74, 0.86, 0.66), 0.45, 0.14)
	var fern := _mat(WoodsQuadChamber.FERN_TEX, 1.3, Color(0.52, 0.60, 0.42), 0.34, 0.07)
	var grey := _mat(WoodsQuadChamber.BARK_TEX, 12.0, Color(0.62, 0.66, 0.66), 0.0, 0.0, false)
	# mesh, height, trunk radius at scale 1, the boughs' radius where they hang at eye height (0: he sees under them)
	_kinds = [
		[Ep2RiverWood.fir_mesh(19.0, 3.3, 15, 8, 0.19, bark, needles), 19.0, 0.40, 0.0],
		[Ep2RiverWood.fir_mesh(13.0, 2.7, 12, 8, 0.23, bark, needles), 13.0, 0.28, 0.0],
		[Ep2RiverWood.fir_mesh(6.5, 2.0, 9, 7, 0.05, bark, needles), 6.5, 0.60, 1.35],
		[_dead_tree_mesh(grey), 11.0, 0.26, 0.0],
		[Ep2RiverWood.bush_mesh(low), 2.0, 0.0, 0.8],
		[Ep2RiverWood.fern_mesh(fern), 1.3, 0.0, 0.0]]


## A dead fir: a bare tapering pole, snapped off at the top, with the stubs of its boughs.
static func _dead_tree_mesh(mat: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color.WHITE)
	_limb(st, Vector3(0, -0.2, 0), Vector3(0.35, 11.0, 0.2), 0.27, 0.10, 7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 17:
		var y: float = rng.randf_range(2.2, 10.2)
		var a: float = float(i) * 2.4 + rng.randf_range(-0.3, 0.3)
		var from := Vector3(0.032 * y, y, 0.018 * y)
		var out := Vector3(cos(a), rng.randf_range(-0.45, 0.12), sin(a)) * rng.randf_range(0.5, 1.9) * (1.15 - y * 0.06)
		_limb(st, from, from + out, 0.045, 0.012, 3)
	st.set_material(mat)
	return st.commit()


static func _limb(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, sides: int) -> void:
	var ax: Vector3 = (b - a).normalized()
	var u: Vector3 = ax.cross(Vector3.RIGHT if absf(ax.x) < 0.8 else Vector3.UP).normalized()
	var v: Vector3 = ax.cross(u)
	var long: float = a.distance_to(b)
	for k in sides:
		var t0: float = TAU * float(k) / float(sides)
		var t1: float = TAU * float(k + 1) / float(sides)
		var d0: Vector3 = u * cos(t0) + v * sin(t0)
		var d1: Vector3 = u * cos(t1) + v * sin(t1)
		var u0: float = float(k) / float(sides)
		var u1: float = float(k + 1) / float(sides)
		for c in [[a + d0 * ra, d0, Vector2(u0, 0)], [a + d1 * ra, d1, Vector2(u1, 0)], [b + d0 * rb, d0, Vector2(u0, long * 0.3)],
				[a + d1 * ra, d1, Vector2(u1, 0)], [b + d1 * rb, d1, Vector2(u1, long * 0.3)], [b + d0 * rb, d0, Vector2(u0, long * 0.3)]]:
			st.set_normal(c[1])
			st.set_uv(c[2])
			st.add_vertex(c[0])


func _trail_x(z: float) -> float:
	for i in range(1, _centre.size()):
		if z <= _centre[i].x:
			var a: Vector2 = _centre[i - 1]
			var b: Vector2 = _centre[i]
			return lerpf(a.y, b.y, clampf((z - a.x) / maxf(b.x - a.x, 0.01), 0.0, 1.0))
	return _centre[_centre.size() - 1].y


## Nothing grows at p: the cliff, a den's mouth, a bear's beat, a trunk that already stands there.
func _taken(p: Vector2, room: float) -> bool:
	if p.y < Ep2WoodsRim.edge_z(p.x) + 2.5:
		return true
	for d in DENS:
		if p.distance_to(Vector2(d[0], d[1])) < DEN_CLEAR:
			return true
	if absf(p.x) < 85.0:
		for c in _woods._clearings:
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(p, c[0], c[1])
			if p.distance_to(near) < float(c[2]) + room:
				return true
	for t in _woods._trees_near(p, 1):
		if p.distance_to(t[0]) < float(t[1]) + room:
			return true
	return false


## Slice `i`: even ones left of the trail (-x), odd ones right of it. Deterministic: the wood is the same wood on every visit.
func grow(i: int) -> void:
	if _kinds.is_empty():
		_make_kinds()
	var side: float = -1.0 if i % 2 == 0 else 1.0
	var z0: float = Z_FROM + float(i / 2) * SLICE_Z
	var blocks: Dictionary = {}                                  # [block, kind] -> transforms
	var logs: Array = []
	var rocks: Array = []
	var giants: Array = []
	var crowns: Array = []
	var z: float = z0
	while z < minf(z0 + SLICE_Z, Z_TO) - 0.1:
		var mid: float = _trail_x(z)
		var x: float = START_D
		while x < FAR_X:
			var r1: float = _woods._hash01(x * side, z, 1.7)
			var r2: float = _woods._hash01(z, x * side, 3.1)
			var r3: float = _woods._hash01(x * side + 3.0, z, 6.3)
			var p := Vector2(mid + side * x + (r1 - 0.5) * 4.6, z + (r2 - 0.5) * 4.6)
			var deep: float = smoothstep(START_D, 105.0, x)
			x += FIR_STEP
			if absf(p.x) > FAR_X:
				break
			var glade: float = 0.5 + 0.5 * sin(p.x * 0.071 + 1.3) * sin(p.y * 0.083 + p.x * 0.02)
			if r2 < 0.055 or r3 > lerpf(0.26, 1.0, deep) * (0.45 if glade < 0.14 else 1.0):
				if r2 < 0.026 and not _taken(p, 1.6):
					var xl := Transform3D(Basis(Vector3.UP, r1 * TAU) * Basis.from_scale(Vector3(0.9 + 0.7 * r3, 0.7 + 0.4 * r1, 0.7 + 0.4 * r1)), Vector3(p.x, -0.1, p.y))
					if _woods._place_obstacle(xl, true):
						logs.append(xl)
				elif r2 < 0.055 and not _taken(p, 1.2):
					for k in 2:
						var s: float = (0.7 + 1.3 * r3) * (1.0 - 0.45 * float(k))
						var xr := Transform3D(Basis(Vector3.UP, r1 * TAU + float(k)) * Basis.from_scale(Vector3(s, s * 0.9, s)), Vector3(p.x + float(k) * 1.5 * s, -0.12, p.y + float(k) * 0.7))
						if _woods._place_obstacle(xr, false):
							rocks.append(xr)
				continue
			if _taken(p, 1.3):
				continue
			var tall: float = lerpf(0.84, 0.60, deep)                   # tall trees with room under them at the edge, thickets of young ones deep in
			var kind: int = 0 if r1 < tall * 0.5 else (1 if r1 < tall else (2 if r1 < 0.94 else 3))
			var sc: float = 0.78 + 0.5 * r2
			var turn := Basis(Vector3.UP, r3 * 40.0)
			if r2 > 0.95 and _woods._kit_meshes.has("Trunk") and _woods._kit_meshes.has("Crown"):          # an old giant here and there
				var h: float = 33.0 + 10.0 * r1
				giants.append(Transform3D(turn * Basis.from_scale(Vector3(0.8, h, 0.8)), Vector3(p.x, -0.15, p.y)))
				crowns.append(Transform3D(turn * Basis.from_scale(Vector3.ONE * h / 40.0), Vector3(p.x, 0.0, p.y)))
				_woods._add_tree(p, 1.25, h)
				_screen(p, 1.1)
				trees += 1
				continue
			var lean := Basis(Vector3.RIGHT, (r1 - 0.5) * (0.35 if kind == 3 else 0.07))
			_put(blocks, x, kind, Transform3D(turn * lean * Basis.from_scale(Vector3.ONE * sc), Vector3(p.x, 0.0, p.y)))
			_woods._add_tree(p, float(_kinds[kind][2]) * sc, float(_kinds[kind][1]) * sc)
			_screen(p, float(_kinds[kind][3]) * sc)
			trees += 1
		z += FIR_STEP
	z = z0
	while z < minf(z0 + SLICE_Z, Z_TO) - 0.1:
		var mid2: float = _trail_x(z)
		var x2: float = START_D - 3.0
		while x2 < FAR_X - 20.0:
			var b1: float = _woods._hash01(x2 * side, z, 8.9)
			var b2: float = _woods._hash01(z, x2 * side, 2.3)
			var q := Vector2(mid2 + side * x2 + (b1 - 0.5) * 4.2, z + (b2 - 0.5) * 4.2)
			x2 += BRUSH_STEP
			if b1 > 0.70 or _taken(q, 0.5):
				continue
			var bush: bool = b2 < lerpf(0.10, 0.36, smoothstep(50.0, 100.0, x2))
			var bs: float = (0.55 + 0.75 * b1) if bush else (0.7 + 0.8 * b1)
			_put(blocks, x2, 4 if bush else 5, Transform3D(Basis(Vector3.UP, b2 * 50.0) * Basis.from_scale(Vector3.ONE * bs), Vector3(q.x, -0.04, q.y)))
			if bush:
				_screen(q, 0.8 * bs)
		z += BRUSH_STEP
	for key in blocks:
		var kind2: int = key.y
		var mmi: MultiMeshInstance3D = _woods._multi(_kinds[kind2][0], blocks[key], null, DRAW if kind2 < 4 else DRAW_BRUSH)
		mmi.name = "WolfWood_%d_%d_%d" % [i, key.x, kind2]
		if kind2 >= 2:                                                 # the tall firs make the shade; the low growth stands in it
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not giants.is_empty():
		_woods._multi(_woods._kit_meshes["Trunk"], giants, _woods._bark_mat, 200.0).name = "WolfWoodGiants_%d" % i
		_woods._multi(_woods._kit_meshes["Crown"], crowns, _woods._crown_mat, 200.0).name = "WolfWoodCrowns_%d" % i
	if _woods._kit_meshes.has("Snag") and not logs.is_empty():
		_woods._multi(_woods._kit_meshes["Snag"], logs, _woods._bark_mat, 120.0).name = "WolfWoodLogs_%d" % i
	for d in DENS:
		if signf(float(d[0])) == side and float(d[1]) >= z0 and float(d[1]) < z0 + SLICE_Z:
			rocks.append_array(_den(Vector3(d[0], 0.0, d[1]), float(d[2])))
	_woods._scatter_rocks(rocks)


func _put(blocks: Dictionary, x: float, kind: int, xf: Transform3D) -> void:
	var key := Vector2i(int(x / BLOCK_X), kind)
	if not blocks.has(key):
		blocks[key] = []
	(blocks[key] as Array).append(xf)


func _screen(p: Vector2, r: float) -> void:
	if r <= 0.0:
		return
	var c := Vector2i(int(floor(p.x / CELL)), int(floor(p.y / CELL)))
	if not _screens.has(c):
		_screens[c] = []
	(_screens[c] as Array).append([p, r])


## Boulders leaning together over a dark hollow that opens along `turn`, and what the pack left in front of it. Returns the rocks.
func _den(at: Vector3, turn: float) -> Array:
	var b := Basis(Vector3.UP, turn)
	var out: Array = []
	for r in [[-1.75, -0.1, 0.3, 1.5], [1.75, -0.1, 0.2, 1.6], [0.0, -0.2, -1.9, 2.1], [-1.5, -0.2, -1.6, 1.7], [1.6, -0.2, -1.5, 1.8], [-2.9, -0.2, 0.9, 0.8], [2.8, -0.2, 1.2, 0.7]]:
		var xf := Transform3D(Basis(Vector3.UP, turn + float(r[0]) * 1.9) * Basis.from_scale(Vector3(r[3], float(r[3]) * 1.05, r[3])), at + b * Vector3(r[0], r[1], r[2]))
		_woods._place_obstacle(xf, false)
		out.append(xf)
	out.append(Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, 0.12) * Basis.from_scale(Vector3(2.3, 0.85, 1.7)), at + b * Vector3(0.0, 1.35, -0.35)))      # the roof slab
	var dark := MeshInstance3D.new()
	var hole := SphereMesh.new()
	hole.radius = 1.0
	hole.height = 2.0
	hole.radial_segments = 14
	hole.rings = 7
	dark.mesh = hole
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.012, 0.011, 0.010)
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	dark.material_override = m
	dark.transform = Transform3D(b * Basis.from_scale(Vector3(0.95, 1.15, 0.8)), at + b * Vector3(0.0, 0.15, -0.35))
	dark.name = "DenHollow"
	dark.visibility_range_end = 90.0
	add_child(dark)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_color(Color.WHITE)
	for i in 7:                                                    # an old kill: the ribs still stand along the spine
		var z: float = 0.17 * float(i)
		for s in [-1.0, 1.0]:
			var last := Vector3(0.0, 0.06, z)
			for k in range(1, 5):
				var a: float = float(k) / 4.0 * 2.1
				var to := Vector3(s * 0.27 * sin(a), 0.06 + 0.21 * (1.0 - cos(a)), z + 0.03 * float(k))
				_limb(st, last, to, 0.017 - 0.002 * float(k), 0.015 - 0.002 * float(k), 5)
				last = to
	_limb(st, Vector3(0, 0.06, -0.35), Vector3(0, 0.06, 1.25), 0.032, 0.026, 6)
	for l in [[-0.9, 0.5, 0.4, 0.55], [0.8, -0.3, 1.9, 0.5], [1.15, 1.0, 0.9, 0.4]]:
		var from := Vector3(l[0], 0.04, l[1])
		_limb(st, from, from + Vector3(sin(l[2]), 0.03, cos(l[2])) * float(l[3]), 0.028, 0.022, 6)
	var bones := MeshInstance3D.new()
	bones.mesh = st.commit()
	var bone := StandardMaterial3D.new()
	bone.albedo_color = Color(0.56, 0.52, 0.42)
	bone.roughness = 0.9
	bones.material_override = bone
	bones.transform = Transform3D(b * Basis(Vector3.UP, 0.8), at + b * Vector3(0.7, 0.0, 3.2))
	bones.visibility_range_end = 45.0
	bones.name = "OldBones"
	add_child(bones)
	return out


# --- what it does ------------------------------------------------------------------------------------------------------------------

## Do boughs or trunks stand between a and b, for something about a metre wide at b?
func screened(a: Vector2, b: Vector2) -> bool:
	var along: Vector2 = (b - a).normalized()
	var across := Vector2(-along.y, along.x) * 0.6
	return _blocked(a, b) and _blocked(a, b + across) and _blocked(a, b - across)


## Is a wolf at b in plain view from a, with room to spare for the flare of the trunks he looks past?
func open_line(a: Vector2, b: Vector2) -> bool:
	var along: Vector2 = (b - a).normalized()
	var across := Vector2(-along.y, along.x) * 1.4
	return not _blocked(a, b) and not _blocked(a, b + across) and not _blocked(a, b - across)


func _blocked(a: Vector2, b: Vector2) -> bool:
	var d: float = a.distance_to(b)
	var n: int = int(ceil(d / (CELL * 0.5)))
	var seen: Dictionary = {}
	for i in n + 1:
		var q: Vector2 = a.lerp(b, float(i) / float(maxi(n, 1)))
		var c := Vector2i(int(floor(q.x / CELL)), int(floor(q.y / CELL)))
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var k := Vector2i(c.x + dx, c.y + dz)
				if seen.has(k):
					continue
				seen[k] = true
				for e in _screens.get(k, []):
					var near: Vector2 = Geometry2D.get_closest_point_to_segment(e[0], a, b)
					if near.distance_to(e[0]) < float(e[1]) * 0.8 and near.distance_to(a) > 2.5:
						return true
	return _woods._los_blocked(a, b)


## How much of something `metres` away still shows through the air (1 all of it, 0 nothing).
func clearness(metres: float) -> float:
	var env: Environment = _woods._env_node.environment if _woods._env_node != null else null
	return exp(-env.fog_density * metres) if env != null else 1.0


## Shake the brush round these points: [[Vector3 at, strength 0..1]].
func stir(at: Array) -> void:
	var s := PackedVector4Array()
	for e in at.slice(0, STIRS):
		s.append(Vector4((e[0] as Vector3).x, (e[0] as Vector3).z, float(e[1]), float(s.size()) * 1.7))
	var n: int = s.size()
	while s.size() < STIRS:
		s.append(Vector4.ZERO)
	for m in _mats:
		(m as ShaderMaterial).set_shader_parameter("stirs", s)
		(m as ShaderMaterial).set_shader_parameter("stir_count", n)


func tick(delta: float, trail_d: float) -> void:
	var want: float = smoothstep(MIST_FROM, MIST_FULL, trail_d) if trail_d < 1000.0 else 0.0
	if want != mist:
		_set_mist(move_toward(mist, want, MIST_RATE * delta))


func clear_air() -> void:
	_set_mist(0.0)


func _set_mist(k: float) -> void:
	var env: Environment = _woods._env_node.environment if _woods._env_node != null else null
	if env == null or (k <= 0.0 and mist <= 0.0):
		mist = 0.0
		return
	if _clear.is_empty():
		_clear = {"density": env.fog_density, "color": env.fog_light_color, "sky": env.fog_sky_affect, "scatter": env.fog_sun_scatter, "glow": env.fog_light_energy, "sun": _woods._sun.light_energy, "ambient": env.ambient_light_energy}
	mist = k
	env.fog_density = lerpf(_clear["density"], MIST_DENSITY, k)
	var pale: float = sqrt(k)                                # its light is there before its thickness
	env.fog_light_energy = lerpf(_clear["glow"], MIST_GLOW, pale)
	env.fog_light_color = (_clear["color"] as Color).lerp(MIST_COLOR, pale)
	env.fog_sky_affect = lerpf(_clear["sky"], 0.92, k)
	env.fog_sun_scatter = lerpf(_clear["scatter"], 0.08, k)
	env.ambient_light_energy = lerpf(_clear["ambient"], float(_clear["ambient"]) * 2.1, pale)      # the mist throws the light about
	_woods._sun.light_energy = lerpf(_clear["sun"], float(_clear["sun"]) * 0.5, k)
	if k <= 0.0:
		_clear = {}
