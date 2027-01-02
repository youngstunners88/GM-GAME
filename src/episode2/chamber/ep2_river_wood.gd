class_name Ep2RiverWood
extends Node3D
## The dense wood on both banks of the day-88 river: firs over a hedge of brush. It hides whoever stands in it (cover_at, hide_spot),
## and it moves where they move (stir), so a bear is seen coming before he is seen.

const SHADER := preload("res://src/episode2/art/river_wood.gdshader")
const FERN := "res://src/episode2/assets/woods/tex_woods_fern.png"
const HEDGE := Vector2(9.2, 12.4)           # m from the river's centre line: the brush hedge at the wood's edge
const TREES_FROM := 13.4                    # m from the centre line to the first firs
const TREES_TO := 47.0
const Z_FROM := -34.0
const Z_TO := 292.0
const NEAR_Z_TO := 214.0                    # the ridge side stops short of the dock ledge and its view
const CLIFF_FOOT := 12.6                    # m from the ridge path's centre to the foot of its cliff
const CHUNKS := 5                           # stretches along the river, culled on their own
const STIRS := 8
const STIR_FADE := 1.6                      # 1/s a stir dies away once nothing feeds it
const BIRDS_EVERY := 5.0                    # s between two flights of birds put up

var trees: Array = []                       # [Vector2 xz, height, crown radius at the skirt, trunk radius]
var _cells: Dictionary = {}                 # Vector2i (8 m) -> indices into trees
var _river: Callable                        # s -> Vector3
var _right: Callable                        # s -> Vector3 (towards the ridge)
var _length: float = 0.0
var _ridge: Callable                        # Vector3 -> [centre, arc, right]
var _mats: Array = []
var _stirs: Dictionary = {}                 # key -> [Vector2 xz, strength, phase, fed this tick]
var _birds_t: float = 0.0
var _bird_mesh: ArrayMesh
var _bird_mat: ShaderMaterial
var _near_depth: Dictionary = {}


func setup(river: Callable, right: Callable, length: float, ridge: Callable) -> void:
	name = "RiverWood"
	_river = river
	_right = right
	_length = length
	_ridge = ridge


# --- growing it ------------------------------------------------------------------------------------------------------------------

func _mat(tex: String, height: float, tint: Color, shake: float, flutter: float, cutout: bool = true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("albedo_tex", load(tex))
	m.set_shader_parameter("bend_height", height)
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("wind", 0.005 * height)
	m.set_shader_parameter("shake", shake)
	m.set_shader_parameter("flutter", flutter)
	m.set_shader_parameter("cutout", cutout)
	_mats.append(m)
	return m


## A fir of `h` metres as a trunk and whorls of hanging branch cards, sparse enough to stand by the hundred.
static func fir_mesh(h: float, spread: float, whorls: int, per: int, skirt: float, bark: Material, needles: Material) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(h * 100.0) + whorls * 7 + per
	var trunk := SurfaceTool.new()
	trunk.begin(Mesh.PRIMITIVE_TRIANGLES)
	trunk.set_color(Color.WHITE)
	for k in 6:
		var a0: float = TAU * float(k) / 6.0
		var a1: float = TAU * float(k + 1) / 6.0
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var r: float = 0.021 * h
		for v in [[d0 * r, d0, Vector2(k / 6.0, h * 0.25)], [d0 * r * 0.15 + Vector3(0, h * 0.97, 0), d0, Vector2(k / 6.0, 0)], [d1 * r, d1, Vector2((k + 1) / 6.0, h * 0.25)],
				[d1 * r, d1, Vector2((k + 1) / 6.0, h * 0.25)], [d0 * r * 0.15 + Vector3(0, h * 0.97, 0), d0, Vector2(k / 6.0, 0)], [d1 * r * 0.15 + Vector3(0, h * 0.97, 0), d1, Vector2((k + 1) / 6.0, 0)]]:
			trunk.set_normal(v[1])
			trunk.set_uv(v[2])
			trunk.add_vertex(v[0])
	trunk.set_material(bark)
	var mesh: ArrayMesh = trunk.commit()
	var crown := SurfaceTool.new()
	crown.begin(Mesh.PRIMITIVE_TRIANGLES)
	for w in whorls:
		var t: float = float(w) / float(whorls - 1)
		var y: float = lerpf(skirt * h, h * 0.93, pow(t, 0.92))
		var reach: float = lerpf(spread, 0.35, pow(t, 0.85))
		var n: int = maxi(4, per - int(t * 3.0))
		for i in n:
			var a: float = TAU * (float(i) + 0.5 * float(w % 2)) / float(n) + rng.randf_range(-0.2, 0.2)
			var out := Vector3(cos(a), 0, sin(a))
			var side := Vector3(-out.z, 0, out.x)
			var len: float = reach * rng.randf_range(0.82, 1.12)
			var tip: Vector3 = out * len + Vector3(0, y - len * lerpf(0.52, 0.1, t) , 0)
			var root: Vector3 = out * 0.02 * h * (1.0 - t) + Vector3(0, y + 0.12 * len, 0)
			_card(crown, root, tip, side * len * 0.62, (out * 0.75 + Vector3.UP * 0.65).normalized(), lerpf(0.62, 1.12, t))
	for i in 3:                                                    # the leader
		var a2: float = PI * float(i) / 3.0
		var sd := Vector3(cos(a2), 0, sin(a2)) * 0.05 * h
		_card(crown, Vector3(0, h * 1.02, 0), Vector3(0, h * 0.86, 0), sd, Vector3.UP, 1.1)
	crown.set_material(needles)
	return crown.commit(mesh)


## One textured card from `root` (the texture's top, where the spray is joined on) to `tip`, `half` to either side.
static func _card(st: SurfaceTool, root: Vector3, tip: Vector3, half: Vector3, normal: Vector3, shade: float) -> void:
	var inner := Color(shade * 0.72, shade * 0.74, shade * 0.72)
	var outer := Color(shade, shade, shade)
	for v in [[root - half, Vector2(0, 0), inner], [root + half, Vector2(1, 0), inner], [tip + half, Vector2(1, 1), outer],
			[root - half, Vector2(0, 0), inner], [tip + half, Vector2(1, 1), outer], [tip - half, Vector2(0, 1), outer]]:
		st.set_normal(normal)
		st.set_uv(v[1])
		st.set_color(v[2])
		st.add_vertex(v[0])


## A bush: fir sprays thrown up and out from one root, 2 m high.
static func bush_mesh(leaves: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in 15:
		var ring: int = i % 3
		var a: float = TAU * float(i) / 15.0 * 2.0 + rng.randf_range(-0.25, 0.25)
		var out := Vector3(cos(a), 0, sin(a))
		var tip: Vector3 = out * [1.15, 0.8, 0.35][ring] * rng.randf_range(0.85, 1.15) + Vector3(0, [0.95, 1.55, 2.0][ring], 0) * rng.randf_range(0.88, 1.1)
		_card(st, out * 0.05 + Vector3(0, -0.1, 0), tip, Vector3(-out.z, 0, out.x) * 0.66, (out * 0.6 + Vector3.UP * 0.8).normalized(), [0.72, 0.92, 1.12][ring])
	st.set_material(leaves)
	return st.commit()


static func fern_mesh(leaves: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 3:
		var a: float = PI * float(i) / 3.0
		_card(st, Vector3(0, 1.3, 0), Vector3(0, -0.12, 0), Vector3(cos(a), 0, sin(a)) * 0.85, Vector3.UP, 1.1)
	st.set_material(leaves)
	return st.commit()


## The far bank (side -1) or the ridge's own bank (side 1); await it (a background build pauses between pieces). Deterministic: the wood is the same wood on every visit.
func grow(side: float) -> void:
	if _mats.is_empty():
		_mat(Ep2LakeLandscape.BARK, 13.0, Color(0.50, 0.46, 0.42), 1.7, 0.0, false)
		_mat(Ep2LakeLandscape.BRANCH, 13.0, Color(0.72, 1.08, 0.56), 1.7, 0.22)
		_mat(Ep2LakeLandscape.BRANCH, 2.0, Color(0.92, 1.08, 0.70), 0.6, 0.14)
		_mat(FERN, 1.3, Color(0.66, 0.76, 0.52), 0.34, 0.07)
	if Ep2Slice.due(): await Ep2Slice.next()
	var kinds: Array = [{"mesh": fir_mesh(13.0, 2.9, 12, 8, 0.12, _mats[0], _mats[1]), "h": 13.0, "r": 2.6}]
	if Ep2Slice.due(): await Ep2Slice.next()
	kinds.append({"mesh": fir_mesh(11.0, 3.4, 10, 8, 0.10, _mats[0], _mats[1]), "h": 11.0, "r": 3.0})
	if Ep2Slice.due(): await Ep2Slice.next()
	kinds.append({"mesh": bush_mesh(_mats[2]), "h": 2.0, "r": 1.1})
	kinds.append({"mesh": fern_mesh(_mats[3]), "h": 1.3, "r": 0.8})
	var placed: Array = []                                         # per chunk, per kind: [Transform3D, Color]
	for i in CHUNKS:
		placed.append([[], [], [], []])
	var rng := RandomNumberGenerator.new()
	rng.seed = 1888 if side < 0.0 else 88
	var s: float = 0.0
	while s < _length:
		if Ep2Slice.due(): await Ep2Slice.next()
		var c: Vector3 = _river.call(s)
		if c.z < Z_FROM or c.z > (Z_TO if side < 0.0 else NEAR_Z_TO):
			s += 1.0
			continue
		var r: Vector3 = (_right.call(s) as Vector3) * side
		var chunk: Array = placed[clampi(int((c.z - Z_FROM) / (Z_TO - Z_FROM) * CHUNKS), 0, CHUNKS - 1)]
		var deep: float = TREES_TO if side < 0.0 else near_foot(s)
		# the hedge and what grows under the first firs
		for k in 3:
			var off: float = lerpf(HEDGE.x, HEDGE.y, (float(k) + rng.randf()) / 3.0)
			if off < deep:
				_plant(chunk, 2, c + r * off + _along(r) * rng.randf_range(-0.8, 0.8), rng.randf_range(0.62, 1.12), rng, kinds)
		if rng.randf() < 0.75 and HEDGE.x - 0.6 < deep:
			_plant(chunk, 3, c + r * rng.randf_range(HEDGE.x - 1.0, HEDGE.y + 3.0) + _along(r) * rng.randf_range(-0.8, 0.8), rng.randf_range(0.7, 1.3), rng, kinds)
		s += 1.5
	s = 0.0
	var row: int = 0
	while s < _length:
		if Ep2Slice.due(): await Ep2Slice.next()
		var c2: Vector3 = _river.call(s)
		if c2.z < Z_FROM or c2.z > (Z_TO if side < 0.0 else NEAR_Z_TO):
			s += 1.0
			continue
		var r2: Vector3 = (_right.call(s) as Vector3) * side
		var chunk2: Array = placed[clampi(int((c2.z - Z_FROM) / (Z_TO - Z_FROM) * CHUNKS), 0, CHUNKS - 1)]
		if side < 0.0:
			var off2: float = TREES_FROM + (1.9 if row % 2 == 1 else 0.0)
			while off2 < TREES_TO:
				var at: Vector3 = c2 + r2 * (off2 + rng.randf_range(-0.7, 0.7)) + _along(r2) * rng.randf_range(-0.8, 0.8)
				_plant(chunk2, 0 if rng.randf() < 0.6 else 1, at, rng.randf_range(0.72, 1.2), rng, kinds)
				if off2 < 30.0 and rng.randf() < 0.55:
					_plant(chunk2, 2, at + _along(r2) * 1.9, rng.randf_range(0.7, 1.15), rng, kinds)
				off2 += lerpf(3.9, 5.4, clampf((off2 - TREES_FROM) / 25.0, 0.0, 1.0))
			s += 4.1
		else:
			# young firs between the bank and the cliff, kept under the line from the ridge to the water
			var deep2: float = near_foot(s)
			var off3: float = TREES_FROM - 0.6 + (1.3 if row % 2 == 1 else 0.0)
			while off3 < deep2 - 0.4:
				var at2: Vector3 = c2 + r2 * (off3 + rng.randf_range(-0.4, 0.4))
				_plant(chunk2, row % 2, at2, minf(rng.randf_range(0.40, 0.52), _sight_cap(s, off3) / 13.0), rng, kinds)
				off3 += 2.9
			s += 2.8
		row += 1
	for i in CHUNKS:
		for k in kinds.size():
			if Ep2Slice.due(): await Ep2Slice.next()
			var list: Array = placed[i][k]
			if list.is_empty():
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = kinds[k]["mesh"]
			mm.instance_count = list.size()
			for n in list.size():
				mm.set_instance_transform(n, list[n][0])
				mm.set_instance_color(n, list[n][1])
			var mi := MultiMeshInstance3D.new()
			mi.name = "%s_%s_%d" % ["Far" if side < 0.0 else "Near", ["FirTall", "FirBroad", "Bush", "Fern"][k], i]
			mi.multimesh = mm
			if k != 2:                                  # only the brush shades the bank: under firs' shadows a bear on it could not be made out
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)


func _along(r: Vector3) -> Vector3:
	return Vector3(r.z, 0, -r.x)


func _plant(chunk: Array, kind: int, at: Vector3, k: float, rng: RandomNumberGenerator, kinds: Array) -> void:
	at.y = 0.2
	var shade: float = rng.randf_range(0.78, 1.12)
	(chunk[kind] as Array).append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k, k * rng.randf_range(0.92, 1.1), k)), at),
		Color(shade, shade * rng.randf_range(0.96, 1.03), shade * 0.95)])
	if kind < 2:
		var h: float = float(kinds[kind]["h"]) * k
		var cell := Vector2i(floori(at.x / 8.0), floori(at.z / 8.0))
		if not _cells.has(cell):
			_cells[cell] = []
		(_cells[cell] as Array).append(trees.size())
		trees.append([Vector2(at.x, at.z), h, float(kinds[kind]["r"]) * k, 0.021 * h])


## Metres from the river's centre line to the foot of the ridge's cliff at `s`: how deep the ridge-side bank is.
func near_foot(s: float) -> float:
	var key: int = roundi(s)
	if not _near_depth.has(key):
		var c: Vector3 = _river.call(s)
		var n: Vector3 = _ridge.call(c)[0]
		_near_depth[key] = Vector2(c.x - n.x, c.z - n.z).length() - CLIFF_FOOT
	return float(_near_depth[key])


## The tallest a ridge-side fir may stand and leave the middle of the river in view from the path.
func _sight_cap(s: float, off: float) -> float:
	var c: Vector3 = _river.call(s)
	var n: Vector3 = _ridge.call(c)[0]
	var far: float = maxf(Vector2(c.x - n.x, c.z - n.z).length() - 3.0, 1.0)
	return (n.y + 1.5) * off / far * 0.62


# --- hiding in it ------------------------------------------------------------------------------------------------------------------

## Can a bear come out of the wood on this side at `s`? (The ridge side is too narrow in places to hide one.)
func can_hide(side: float, s: float) -> bool:
	var z: float = (_river.call(s) as Vector3).z
	if side < 0.0:
		return z > Z_FROM + 4.0 and z < Z_TO - 4.0
	return z > Z_FROM + 4.0 and z < NEAR_Z_TO - 4.0 and near_foot(s) > TREES_FROM + 5.0


## How many crowns stand between `eye` and a body at `p`.
func cover_at(eye: Vector3, p: Vector3) -> int:
	var a := Vector2(eye.x, eye.z)
	var b := Vector2(p.x, p.z)
	var ab: Vector2 = b - a
	var len2: float = maxf(ab.length_squared(), 0.01)
	var n: int = 0
	var seen: Dictionary = {}
	# only the last stretch of the line is low enough to meet a crown
	var from: float = clampf(1.0 - 45.0 / sqrt(len2), 0.0, 1.0)
	var steps: int = 14
	for i in steps + 1:
		var q: Vector2 = a + ab * lerpf(from, 1.0, float(i) / float(steps))
		var cell := Vector2i(floori(q.x / 8.0), floori(q.y / 8.0))
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				for id in _cells.get(cell + Vector2i(dx, dz), []):
					if seen.has(id):
						continue
					seen[id] = true
					var tr: Array = trees[id]
					var t: float = clampf(((tr[0] as Vector2) - a).dot(ab) / len2, 0.0, 1.0)
					var y: float = lerpf(eye.y, p.y + 1.2, t)
					var up: float = y / maxf(float(tr[1]), 0.1)
					if up < 0.06 or up > 0.97:
						continue
					if (tr[0] as Vector2).distance_to(a + ab * t) < float(tr[2]) * (1.0 - up) + 0.15:
						n += 1
	return n


## The best-covered standing room in the wood near `s` on `side`, seen from `eye`.
func hide_spot(s: float, side: float, eye: Vector3) -> Vector3:
	var best: Vector3 = Vector3.INF
	var best_n: float = -1.0
	var lo: float = 25.0 if side < 0.0 else TREES_FROM + 1.0
	var hi: float = 33.0 if side < 0.0 else maxf(near_foot(s) - 1.0, lo + 0.5)
	for i in 15:
		var at_s: float = s + (float(i % 5) - 2.0) * 1.7
		var c: Vector3 = _river.call(at_s)
		var p: Vector3 = c + (_right.call(at_s) as Vector3) * side * lerpf(lo, hi, float(i / 5) / 2.0)
		p.y = 0.25
		if trunks_near(p, 1.2).size() > 0:
			continue
		var n: float = float(mini(cover_at(eye, p), 6)) + 0.01 * float(i % 3)
		if n > best_n:
			best_n = n
			best = p
	return best if best != Vector3.INF else (_river.call(s) as Vector3) + (_right.call(s) as Vector3) * side * hi


## Trunks within `r` metres as actor obstacles: [centre, radius].
## The first fir trunk a line meets within `reach`: {"t", "point", "normal", "bend"}, or {}.
func bark_on_line(eye: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var e := Vector2(eye.x, eye.z)
	var flat := Vector2(dir.x, dir.z)
	var a: float = flat.length_squared()
	if a < 1e-8:
		return {}
	var best: Dictionary = {}
	for tree in trees:
		var to: Vector2 = e - (tree[0] as Vector2)
		var r: float = float(tree[3])
		var b: float = to.dot(flat)
		var disc: float = b * b - a * (to.length_squared() - r * r)
		if disc < 0.0:
			continue
		var t: float = (-b - sqrt(disc)) / a
		if t < 0.02 or t > float(best.get("t", reach)):
			continue
		var at: Vector3 = eye + dir * t
		if at.y < 0.0 or at.y > float(tree[1]) * 0.8:
			continue
		var out: Vector2 = Vector2(at.x, at.z) - (tree[0] as Vector2)
		best = {"t": t, "point": at, "normal": Vector3(out.x, 0.0, out.y).normalized(), "bend": r}
	return best


func trunks_near(p: Vector3, r: float) -> Array:
	var out: Array = []
	var q := Vector2(p.x, p.z)
	var reach: int = ceili(r / 8.0)
	var cell := Vector2i(floori(q.x / 8.0), floori(q.y / 8.0))
	for dx in range(-reach, reach + 1):
		for dz in range(-reach, reach + 1):
			for id in _cells.get(cell + Vector2i(dx, dz), []):
				if (trees[id][0] as Vector2).distance_to(q) < r + float(trees[id][3]):
					out.append([trees[id][0], float(trees[id][3])])
	return out


# --- moving with whoever is in it ----------------------------------------------------------------------------------------------------

## Something is pushing through at `p` this tick. `key` names it, so its shake follows it.
func stir(key: int, p: Vector3, strength: float) -> void:
	if not _stirs.has(key):
		if _stirs.size() >= STIRS:
			return
		_stirs[key] = [Vector2(p.x, p.z), 0.0, float(key % 97), true]
	var st: Array = _stirs[key]
	st[0] = Vector2(p.x, p.z)
	st[1] = maxf(float(st[1]), move_toward(float(st[1]), clampf(strength, 0.0, 1.0), 0.12))
	st[3] = true


func stirring(p: Vector3, r: float = 3.0) -> float:
	var best: float = 0.0
	for key in _stirs:
		if (_stirs[key][0] as Vector2).distance_to(Vector2(p.x, p.z)) < r:
			best = maxf(best, float(_stirs[key][1]))
	return best


func tick(delta: float) -> void:
	_birds_t = maxf(0.0, _birds_t - delta)
	if _stirs.is_empty():
		return
	var points := PackedVector4Array()
	for key in _stirs.keys():
		var st: Array = _stirs[key]
		if not bool(st[3]):
			st[1] = float(st[1]) - STIR_FADE * delta
			if float(st[1]) <= 0.0:
				_stirs.erase(key)
				continue
		st[3] = false
		points.append(Vector4((st[0] as Vector2).x, (st[0] as Vector2).y, float(st[1]), float(st[2])))
	var n: int = points.size()
	while points.size() < STIRS:
		points.append(Vector4.ZERO)
	for m in _mats:
		(m as ShaderMaterial).set_shader_parameter("stirs", points)
		(m as ShaderMaterial).set_shader_parameter("stir_count", n)


## Leaves and needles knocked off where a body breaks out of the hedge.
func burst(p: Vector3) -> void:
	var fx := CPUParticles3D.new()
	fx.name = "Leaves"
	fx.one_shot = true
	fx.amount = 40
	fx.lifetime = 1.5
	fx.explosiveness = 0.9
	fx.direction = Vector3.UP
	fx.spread = 75.0
	fx.initial_velocity_min = 1.5
	fx.initial_velocity_max = 4.2
	fx.gravity = Vector3(0, -3.4, 0)
	fx.damping_min = 0.8
	fx.damping_max = 1.6
	fx.angular_velocity_min = -300.0
	fx.angular_velocity_max = 300.0
	fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fx.emission_sphere_radius = 0.8
	var leaf := QuadMesh.new()
	leaf.size = Vector2(0.11, 0.05)
	fx.mesh = leaf
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.26, 0.40, 0.14)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fx.material_override = m
	_play(fx, p + Vector3(0, 1.1, 0), 2.2)


## Birds go up out of the crowns over whoever is coming. At most one flight every BIRDS_EVERY seconds.
func flush_birds(p: Vector3, away: Vector3) -> bool:
	if _birds_t > 0.0:
		return false
	_birds_t = BIRDS_EVERY
	if _bird_mesh == null:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(0, 0, 0.20), Vector3(0.58, 0, -0.06), Vector3(0, 0, -0.16), Vector3(0, 0, 0.20), Vector3(0, 0, -0.16), Vector3(-0.58, 0, -0.06),
				Vector3(-0.07, 0.0, -0.1), Vector3(0, 0, 0.32), Vector3(0.07, 0, -0.1)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
		_bird_mesh = st.commit()
		var sh := Shader.new()
		sh.code = "shader_type spatial;render_mode cull_disabled,unshaded;void vertex(){float p=float(INSTANCE_ID)*1.7;VERTEX.y+=abs(VERTEX.x)*sin(TIME*21.0+p)*.95;}void fragment(){ALBEDO=vec3(.055,.05,.05);}"
		_bird_mat = ShaderMaterial.new()
		_bird_mat.shader = sh
	var fx := CPUParticles3D.new()
	fx.name = "Birds"
	fx.one_shot = true
	fx.amount = 9
	fx.lifetime = 5.5
	fx.explosiveness = 0.82
	fx.direction = (away.normalized() * 0.55 + Vector3.UP).normalized()
	fx.spread = 34.0
	fx.initial_velocity_min = 5.0
	fx.initial_velocity_max = 8.5
	fx.gravity = Vector3(away.x, 0.0, away.z).normalized() * 1.6 + Vector3(0, -0.7, 0)
	fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fx.emission_sphere_radius = 1.6
	fx.scale_amount_min = 0.8
	fx.scale_amount_max = 1.15
	fx.mesh = _bird_mesh
	fx.material_override = _bird_mat
	_play(fx, p + Vector3(0, 9.0, 0), 6.2)
	return true


func _play(fx: CPUParticles3D, at: Vector3, life: float) -> void:
	fx.emitting = false
	add_child(fx)
	fx.position = at
	fx.emitting = true
	if is_inside_tree():
		get_tree().create_timer(life).timeout.connect(fx.queue_free)
	else:
		fx.queue_free()
