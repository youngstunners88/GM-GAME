extends Node3D

const LEAVES := "res://src/episode2/extras/auction/oak/oak_leaves.png"
const BARK := "res://src/episode2/assets/woods/tex_woods_bark.jpg"
const BARK_N := "res://src/episode2/assets/woods/tex_woods_bark_n.png"
const FOLIAGE := "res://src/episode2/art/lake_foliage.gdshader"
const BARK_TILE := 1.4                               # metres of trunk per repeat of the bark photo

var trunk_diameter: float = 0.0
var canopy_radius: float = 0.0
var height: float = 0.0
var triangles: int = 0
const LOD_FAR := 0.0
var triangles_far: int = 0
## Leaf alpha kept against the mip chain (lake_foliage.gdshader mip_alpha_keep): without it the far crown thins to scattered blobs.
const MIP_ALPHA_KEEP := 0.45
var _rng := RandomNumberGenerator.new()
var _wood := SurfaceTool.new()
var _leaf := SurfaceTool.new()
var _clusters: Array = []                           # [centre, size] for leaf cards
var _twigs: Array = []                              # [point, direction]
## Read after build() (the gate does): each apple's centre and the twig tip its stem hangs from; the windfalls on the ground.
var apples: Array = []                              # [centre, stem_top]
var windfalls: Array = []
var apple_triangles: int = 0
## M7: apples sit on the OUTSIDE of the dome (where his eye is, riding up the road), in clusters of 2-3, a touch of emission so dusk
## does not turn them brown. 0.18 m: a big apple; at 45 m one is ~4 px and a cluster ~6-8 px of red on a 720p frame.
const APPLE_R := 0.18
const APPLES_MAX := 290
const WINDFALLS := 26
## The crown: an oblate dome (horizontal radius, radius above and below its centre, centre height, all x size) filled by overlapping leafy
## boughs. Each tier: [how many boughs, height on the dome in degrees, how far out 0..1, bough radius as a share of CROWN_R].
const CROWN_R := 9.4
const CROWN_RY_UP := 8.2
const CROWN_RY_DOWN := 5.6
const CROWN_CY := 12.0
const BOUGHS := [[1, 90.0, 0.62, 0.45], [5, 44.0, 0.65, 0.40], [8, 8.0, 0.69, 0.37], [7, -34.0, 0.64, 0.35]]
const BOUGH_CARDS := 80
const CORE_CARDS := 130
var crown_centre := Vector3.ZERO
var crown_floor: float = 0.0                        # the crown's lowest leaf height (the shot's trunk/crown split)
var _shell: Array = []                              # [point, outward normal] of the crown's outer leaf cards (apples go among them)
var _size: float = 1.0
## False for an ornamental tree with no fruit (the claim wagon's two shade trees); set before build().
var with_apples: bool = true


func build(seed_value: int, size: float = 1.0) -> void:
	_rng.seed = seed_value
	_size = size
	_wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	_leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_r: float = 0.88 * size
	trunk_diameter = base_r * 2.0
	# the trunk: short and heavy, a little lean, waisted above the roots and swelling again where the limbs leave it
	var lean := Vector3(_rng.randf_range(-0.25, 0.25), 0.0, _rng.randf_range(-0.25, 0.25))
	var trunk: Array = []
	var radii: Array = []
	for i in 7:
		var t: float = float(i) / 6.0
		trunk.append(Vector3(lean.x * t * t, 3.7 * size * t, lean.z * t * t))
		radii.append(base_r * (0.98 - 0.30 * sin(t * PI * 0.62) + 0.16 * smoothstep(0.6, 1.0, t)))
	_tube(trunk, radii, 18, true)
	if Ep2Slice.due(): await Ep2Slice.next()
	var fork: Vector3 = trunk[trunk.size() - 1]
	var limbs: int = 6
	var turn: float = _rng.randf() * TAU
	for i in limbs:
		if Ep2Slice.due(): await Ep2Slice.next()
		var az: float = turn + float(i) * TAU / float(limbs) + _rng.randf_range(-0.3, 0.3)
		var elev: float = deg_to_rad(_rng.randf_range(30.0, 46.0))          # M7: limbs climb into the tall round dome
		_limb(fork - Vector3(0, 0.25 * size, 0), Vector3(cos(az) * cos(elev), sin(elev), sin(az) * cos(elev)), _rng.randf_range(7.4, 8.8) * size,
			base_r * 0.56, 2)
	_limb(fork, Vector3(_rng.randf_range(-0.15, 0.15), 1.0, _rng.randf_range(-0.15, 0.15)).normalized(), 7.0 * size, base_r * 0.46, 2)
	if Ep2Slice.due(): await Ep2Slice.next()
	await _build_crown(size)
	if Ep2Slice.due(): await Ep2Slice.next()
	var top: float = crown_centre.y + CROWN_RY_UP * size
	height = top + 2.0 * size
	var wood_mesh: ArrayMesh = _wood.commit()
	if Ep2Slice.due(): await Ep2Slice.next()
	var leaf_mesh: ArrayMesh = _leaf.commit()
	triangles = (_count(wood_mesh) + _count(leaf_mesh)) / 3
	triangles_far = triangles
	var bark: StandardMaterial3D = _bark()
	if Ep2Slice.due(): await Ep2Slice.next()
	var leaves: Material = _foliage()
	if Ep2Slice.due(): await Ep2Slice.next()
	var wood := MeshInstance3D.new()
	wood.name = "OakWood"
	wood.mesh = wood_mesh
	wood.material_override = bark
	add_child(wood)
	var crown := MeshInstance3D.new()
	crown.name = "OakCrown"
	crown.mesh = leaf_mesh
	crown.material_override = leaves
	add_child(crown)
	if with_apples:
		_build_apples()
	# one tree at every distance: no visibility range, so nothing hands over (and nothing pops) between the fork and the porch
	for part in [wood, crown]:
		(part as GeometryInstance3D).visibility_range_end = LOD_FAR


## L8: red apples hanging on short stems from the twig tips round the OUTSIDE of the crown (lower and side shell, where the road sees
## them, never buried in the core), plus a few windfalls in the grass under the canopy. One MultiMesh for the fruit, one for the stems.
func _build_apples() -> void:
	var r: float = APPLE_R * maxf(0.8, _size)
	# in clusters on the boughs' outer faces, sides and lower half (what the road sees), never on the very top or under the fork.
	# Each hangs on a short stem from a leaf spur just inside the outer cards (recorded in _twigs: the gate checks every stem).
	var spots: Array = []
	for d in _shell:
		var up: float = ((d[0] as Vector3).y - crown_centre.y) / (CROWN_RY_UP * _size)
		if up > -0.5 and up < 0.66:
			spots.append(d)
	for i in range(spots.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp = spots[i]
		spots[i] = spots[j]
		spots[j] = tmp
	var si := 0
	while apples.size() < APPLES_MAX and not spots.is_empty():
		var spot: Array = spots[si % spots.size()]
		si += 1
		var inward: Vector3 = -(spot[1] as Vector3)
		var at: Vector3 = (spot[0] as Vector3) - inward * _rng.randf_range(0.4, 0.7) + _in_ball(0.4)
		var wide: float = Vector2(at.x, at.z).length()
		var most: float = canopy_radius - 0.5                 # the fruit stays within the crown's reach
		if wide > most:
			at = Vector3(at.x * most / wide, at.y, at.z * most / wide)
		for k in _rng.randi_range(2, 3):
			if apples.size() >= APPLES_MAX:
				break
			var drop: float = _rng.randf_range(0.06, 0.12)
			var stem_top: Vector3 = at + Vector3(_rng.randf_range(-0.28, 0.28), _rng.randf_range(-0.2, 0.2), _rng.randf_range(-0.28, 0.28))
			apples.append([stem_top - Vector3(0, drop + r, 0), stem_top])
			_twigs.append([stem_top + inward * 0.25, -inward])
	for i in WINDFALLS:
		var a: float = _rng.randf() * TAU
		var d: float = _rng.randf_range(2.0, maxf(3.0, canopy_radius * 0.85))
		windfalls.append(Vector3(cos(a) * d, r * 0.92, sin(a) * d))
	var fruit := SphereMesh.new()
	fruit.radius = r
	fruit.height = r * 1.85
	fruit.radial_segments = 8
	fruit.rings = 4
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.85, 0.06, 0.04)
	skin.roughness = 0.42
	skin.vertex_color_use_as_albedo = true
	# M7: a little of its own glow so a backlit dusk crown does not turn the fruit brown-black from the road
	skin.emission_enabled = true
	skin.emission = Color(0.85, 0.05, 0.03)
	skin.emission_energy_multiplier = 0.9
	fruit.material = skin
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = fruit
	mm.instance_count = apples.size() + windfalls.size()
	var i := 0
	for ap in apples:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, _rng.randf() * TAU), ap[0]))
		mm.set_instance_color(i, Color(1.0, _rng.randf_range(0.85, 1.6), 1.0) if _rng.randf() < 0.25 else Color.WHITE)   # a few blush yellow
		i += 1
	for w in windfalls:
		mm.set_instance_transform(i, Transform3D(Basis(Vector3(_rng.randf(), 0.3, _rng.randf()).normalized(), _rng.randf() * TAU), w))
		mm.set_instance_color(i, Color(0.8, 0.8, 0.8))
		i += 1
	var fruit_node := MultiMeshInstance3D.new()
	fruit_node.name = "OakApples"
	fruit_node.multimesh = mm
	add_child(fruit_node)
	var stem := CylinderMesh.new()
	stem.top_radius = 0.008
	stem.bottom_radius = 0.008
	stem.height = 1.0
	stem.radial_segments = 4
	stem.rings = 1
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.28, 0.2, 0.12)
	stem.material = wood
	var sm := MultiMesh.new()
	sm.transform_format = MultiMesh.TRANSFORM_3D
	sm.mesh = stem
	sm.instance_count = apples.size()
	for j in apples.size():
		var top: Vector3 = apples[j][1]
		var bottom: Vector3 = (apples[j][0] as Vector3) + Vector3(0, r * 0.85, 0)
		var len: float = maxf(0.02, top.y - bottom.y)
		sm.set_instance_transform(j, Transform3D(Basis().scaled(Vector3(1, len, 1)), (top + bottom) * 0.5))
	var stem_node := MultiMeshInstance3D.new()
	stem_node.name = "OakAppleStems"
	stem_node.multimesh = sm
	add_child(stem_node)
	apple_triangles = (apples.size() + windfalls.size()) * 64 + apples.size() * 8   # a MultiMesh: one draw call each, counted apart from the crown budget


func _count(m: ArrayMesh) -> int:
	if m == null or m.get_surface_count() == 0:
		return 0
	var a: Array = m.surface_get_arrays(0)
	return (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() if a[Mesh.ARRAY_INDEX] != null else (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()


func _in_ball(r: float) -> Vector3:
	var v := Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
	while v.length() > 1.0:
		v = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
	return v * r


## A limb: a heavy curve outward that lifts at its end (an oak's limbs climb back up toward the light); `depth` more levels of side branches.
func _limb(from: Vector3, dir: Vector3, length: float, r0: float, depth: int) -> void:
	var segs: int = 6 if depth >= 2 else (4 if depth == 1 else 3)
	var pts: Array = [from]
	var radii: Array = [r0]
	var d: Vector3 = dir.normalized()
	var p: Vector3 = from
	for i in segs:
		var t: float = float(i + 1) / float(segs)
		d = (d + Vector3(_rng.randf_range(-0.12, 0.12), 0.02 + 0.09 * t * t, _rng.randf_range(-0.12, 0.12))).normalized()
		p += d * length / float(segs)
		pts.append(p)
		radii.append(lerpf(r0, maxf(0.035, r0 * 0.22), pow(t, 0.8)))
	_tube(pts, radii, 9 if depth >= 2 else (6 if depth == 1 else 3), false)     # the last twigs are three-sided: the crown hides them
	if depth > 0:
		var kids: int = 4 if depth >= 2 else 2
		for k in kids:
			var t: float = lerpf(0.35, 0.92, float(k) / float(maxi(1, kids - 1)))
			var at: int = clampi(int(round(t * segs)), 1, segs)
			var base: Vector3 = pts[at]
			var side: Vector3 = dir.cross(Vector3.UP).normalized() * (1.0 if k % 2 == 0 else -1.0)
			var kd: Vector3 = (dir * 0.6 + side * _rng.randf_range(0.5, 0.9) + Vector3.UP * _rng.randf_range(0.2, 0.55)).normalized()
			_limb(base, kd, length * _rng.randf_range(0.36, 0.52), float(radii[at]) * 0.55, depth - 1)
	for i in range(2, pts.size()):
		_twigs.append([pts[i], d])
		_twigs.append([(pts[i] as Vector3).lerp(pts[i - 1], 0.5), d])
	if depth <= 1:
		_clusters.append([pts[pts.size() - 1], 8])
		_clusters.append([(pts[pts.size() - 1] as Vector3).lerp(pts[maxi(0, pts.size() - 3)], 0.5), 5])


## A tube along `pts` with radius `radii[i]` at each point, `sides` round, bark UVs in metres. The trunk's base flares into buttress roots.
func _tube(pts: Array, radii: Array, sides: int, roots: bool) -> void:
	var rings: Array = []
	var up_ref := Vector3(1, 0, 0)
	var along: float = 0.0
	var n_prev := Vector3.ZERO
	for i in pts.size():
		var p: Vector3 = pts[i]
		var tan: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var n: Vector3 = (up_ref - tan * up_ref.dot(tan)).normalized() if i == 0 else (n_prev - tan * n_prev.dot(tan)).normalized()
		if n.length() < 0.5:
			n = tan.cross(Vector3.FORWARD).normalized()
		n_prev = n
		var b: Vector3 = tan.cross(n).normalized()
		if i > 0:
			along += p.distance_to(pts[i - 1])
		var ring: Array = []
		for s in sides + 1:
			var a: float = float(s) / float(sides) * TAU
			var r: float = float(radii[i])
			if roots and p.y < 1.3 * _size:
				var k: float = 1.0 - p.y / (1.3 * _size)
				r *= 1.0 + 0.50 * k * k + 0.55 * k * k * maxf(0.0, cos(a * 5.0 + 0.7))
			if roots:
				r *= 1.0 + 0.055 * sin(a * 5.0 + 0.7 + p.y * 0.5) + 0.03 * sin(a * 9.0 - p.y * 1.3)      # fluted, not a turned post
			var dir_out: Vector3 = n * cos(a) + b * sin(a)
			ring.append([p + dir_out * r, dir_out, Vector2(float(s) / float(sides) * maxf(1.0, round(TAU * float(radii[i]) / BARK_TILE)), along / BARK_TILE)])
		rings.append(ring)
	if roots:
		# the root flare meets the ground: one extra ring just below the surface so no gap shows at the boots
		var ground: Array = []
		for v in rings[0]:
			ground.append([Vector3((v[0] as Vector3).x * 1.08, -0.06, (v[0] as Vector3).z * 1.08), v[1], (v[2] as Vector2) + Vector2(0, -0.05)])
		rings.push_front(ground)
	for i in rings.size() - 1:
		for s in sides:
			var a0: Array = rings[i][s]
			var a1: Array = rings[i][s + 1]
			var b0: Array = rings[i + 1][s]
			var b1: Array = rings[i + 1][s + 1]
			for v in [a0, b0, b1, a0, b1, a1]:
				_wood.set_normal(v[1])
				_wood.set_uv(v[2])
				_wood.add_vertex(v[0])


## The crown: tiers of leafy boughs, each a round clump of leaf cards lit on top and shaded underneath, over a dark core that closes the
## gaps between them. Cards that would be buried in a neighbouring bough are left out.
func _build_crown(size: float) -> void:
	crown_centre = Vector3(0, CROWN_CY * size, 0)
	canopy_radius = (CROWN_R + 1.2) * size
	crown_floor = crown_centre.y - CROWN_RY_DOWN * size
	var golden: float = PI * (3.0 - sqrt(5.0))
	var boughs: Array = []                          # [centre, radius, tone]
	for tier in BOUGHS:
		var n: int = int(tier[0])
		var turn: float = _rng.randf() * TAU
		for i in n:
			var az: float = turn + (float(i) + _rng.randf_range(-0.18, 0.18)) * TAU / float(n)
			var el: float = deg_to_rad(float(tier[1]) + _rng.randf_range(-7.0, 7.0) * float(n > 1))
			var dir := Vector3(cos(az) * cos(el), sin(el), sin(az) * cos(el))
			boughs.append([_dome_point(dir, float(tier[2]) * _rng.randf_range(0.95, 1.05)), float(tier[3]) * CROWN_R * size * _rng.randf_range(0.93, 1.08),
				_rng.randf_range(0.92, 1.08)])
	for b in boughs:
		if Ep2Slice.due(): await Ep2Slice.next()
		var c: Vector3 = b[0]
		var r: float = b[1]
		for i in BOUGH_CARDS:
			var yv: float = 1.0 - 2.0 * (float(i) + 0.5) / float(BOUGH_CARDS)
			var rr: float = sqrt(maxf(0.0, 1.0 - yv * yv))
			var dir := Vector3(cos(golden * float(i)) * rr, yv, sin(golden * float(i)) * rr)
			var p: Vector3 = c + dir * r * _rng.randf_range(0.84, 0.98)
			if _buried(p, boughs, b) or (p - crown_centre).dot(dir) < 0.0:
				continue
			p.y = maxf(p.y, crown_floor + 0.9 * size)
			var n: Vector3 = (dir * 0.75 + _dome_normal(p) * 0.35).normalized()
			_shell.append([p, n])
			_twigs.append([p, n])
			_card(p, n, _rng.randf_range(1.9, 2.6) * size, (0.36 + 0.84 * smoothstep(-0.75, 0.95, dir.y)) * float(b[2]))
	if Ep2Slice.due(): await Ep2Slice.next()
	for i in CORE_CARDS:
		var dir: Vector3 = _in_ball(1.0).normalized()
		var p: Vector3 = _dome_point(dir, _rng.randf_range(0.60, 0.74))
		_card(p, _dome_normal(p), _rng.randf_range(2.8, 3.5) * size, 0.34)


func _buried(p: Vector3, boughs: Array, own: Array) -> bool:
	for b in boughs:
		if b != own and p.distance_to(b[0]) < float(b[1]) * 0.80:
			return true
	return false


## A point on the dome along unit `dir`, `k` of the way out (1 = its surface).
func _dome_point(dir: Vector3, k: float) -> Vector3:
	var ry: float = (CROWN_RY_UP if dir.y > 0.0 else CROWN_RY_DOWN) * _size
	return crown_centre + Vector3(dir.x * CROWN_R * _size, dir.y * ry, dir.z * CROWN_R * _size) * k


## The dome's outward normal at `p` (an ellipsoid's gradient).
func _dome_normal(p: Vector3) -> Vector3:
	var q: Vector3 = p - crown_centre
	var ry: float = (CROWN_RY_UP if q.y > 0.0 else CROWN_RY_DOWN) * _size
	var rh: float = CROWN_R * _size
	return Vector3(q.x / (rh * rh), q.y / (ry * ry), q.z / (rh * rh)).normalized()


## One leaf card at `p` facing roughly along `n` (its light comes from `n`), `tone` bright.
func _card(p: Vector3, n: Vector3, s: float, tone: float) -> void:
	var warm: float = _rng.randf_range(-0.05, 0.05)
	_quad(p, (n + _in_ball(0.6)).normalized(), n, s, Color(tone * (1.0 + warm), tone, tone * (0.96 - warm)))


func _quad(p: Vector3, face: Vector3, shade_n: Vector3, s: float, col: Color) -> void:
	var roll: float = _rng.randf_range(-0.7, 0.7)
	var right: Vector3 = face.cross(Vector3.UP if absf(face.y) < 0.95 else Vector3.RIGHT).normalized()
	var upv: Vector3 = right.cross(face).normalized()
	right = right.rotated(face, roll)
	upv = upv.rotated(face, roll)
	var h: float = s * 0.5
	var corners := [[-h, -h, Vector2(0, 1)], [h, -h, Vector2(1, 1)], [h, h, Vector2(1, 0)], [-h, h, Vector2(0, 0)]]
	for idx in [0, 1, 2, 0, 2, 3]:
		var c: Array = corners[idx]
		_leaf.set_color(col)
		_leaf.set_normal((shade_n * 0.8 + face * 0.2).normalized())
		_leaf.set_uv(c[2])
		_leaf.add_vertex(p + right * float(c[0]) + upv * float(c[1]))


func _bark() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(BARK):
		m.albedo_texture = load(BARK)
	m.albedo_color = Color(0.80, 0.70, 0.58)
	if ResourceLoader.exists(BARK_N):
		m.normal_enabled = true
		m.normal_texture = load(BARK_N)
		m.normal_scale = 1.5
	m.roughness = 0.95
	return m


func _foliage() -> Material:
	if not ResourceLoader.exists(FOLIAGE) or not ResourceLoader.exists(LEAVES):
		var flat := StandardMaterial3D.new()
		flat.albedo_color = Color(0.22, 0.3, 0.12)
		flat.vertex_color_use_as_albedo = true
		return flat
	var m := ShaderMaterial.new()
	m.shader = load(FOLIAGE)
	m.set_shader_parameter("albedo_tex", load(LEAVES))
	m.set_shader_parameter("tint", Color(0.94, 1.0, 0.90))
	m.set_shader_parameter("through", 0.22)
	m.set_shader_parameter("keep_green", 0.34)
	m.set_shader_parameter("bend_height", maxf(8.0, 14.0 * _size))
	m.set_shader_parameter("sway", 0.09)
	m.set_shader_parameter("mip_alpha_keep", MIP_ALPHA_KEEP)
	return m
