extends Node3D
## The iron rifle mount on the quad's right handlebar: two clamps round the bar, two rails and a brace out to a swivel post, and on the
## post a yoke and cradle that hold the rifle's fore-end and turn with it. Preloaded by its users (no class_name).
const NODE_NAME := "GunMount"
const RIFLE_SCALE := Ep2BullHero.RIFLE_SCALE_PER_M * 2.9     # Inferno's rifle: he stands 2.9 m
const BAR_IN := Vector3(-0.35, 1.70, 0.49)                   # the bar beside its middle block, and out by the grip
const BAR_OUT := Vector3(-0.56, 1.70, 0.43)
const STEM := Vector3(-0.24, 1.42, 0.74)                     # the body under the bar's middle, where the brace is bolted
const POST_UNDER := 0.19                                     # m the top of the post sits under the middle of the fore-end
const CHEEK := 0.066                                         # m from the rifle's middle to each cheek of the cradle

static var _parts: Dictionary = {}
static var _iron: StandardMaterial3D = null
static var _brass: StandardMaterial3D = null

var _yoke: Node3D = null
var _cradle: Node3D = null


## Bolts the mount on `quad` once and returns it.
static func fit(quad: Node3D) -> Node3D:
	var have: Node = quad.get_node_or_null(NODE_NAME)
	if have != null:
		return have
	var m: Node3D = new()
	m.name = NODE_NAME
	quad.add_child(m)
	m._build()
	return m


## Where the fore-end lies, in the quad's frame.
static func pivot() -> Vector3:
	return Ep2TownQuad.gun_local(RIFLE_SCALE) * Ep2BullHipFire.FORE_GRIP


## Turns the yoke and cradle with a rifle whose world frame is `rifle`.
func follow(rifle: Transform3D) -> void:
	_turn((get_parent() as Node3D).global_transform.basis.orthonormalized().inverse() * rifle.basis.orthonormalized())


## The empty cradle points straight ahead.
func rest() -> void:
	_turn(Ep2TownQuad.gun_local(1.0).basis)


func _turn(b: Basis) -> void:
	_yoke.basis = Basis(Vector3.UP, atan2(b.z.x, b.z.z))
	_cradle.basis = b


func _build() -> void:
	var at: Vector3 = pivot()
	var post := at - Vector3.UP * POST_UNDER
	if _parts.is_empty():
		_make_parts(at, post)
	add_child(_drawn("frame"))
	_yoke = _drawn("yoke")
	_yoke.position = post
	add_child(_yoke)
	_cradle = _drawn("cradle")
	_cradle.position = at
	add_child(_cradle)
	rest()


static func _drawn(part: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part.capitalize()
	mi.mesh = _parts[part]
	return mi


static func _make_parts(at: Vector3, post: Vector3) -> void:
	_iron = StandardMaterial3D.new()
	_iron.albedo_color = Color(0.36, 0.34, 0.32)
	_iron.metallic = 0.45
	_iron.roughness = 0.46
	_brass = StandardMaterial3D.new()
	_brass.albedo_color = Color(0.80, 0.58, 0.27)
	_brass.metallic = 0.55
	_brass.roughness = 0.36
	var iron := SurfaceTool.new()
	var brass := SurfaceTool.new()
	# --- fixed to the quad
	var bar: Vector3 = (BAR_OUT - BAR_IN).normalized()
	var hub: Vector3 = post - Vector3.UP * 0.075
	for c in [BAR_IN, BAR_OUT]:
		_rod(iron, c - bar * 0.030, c + bar * 0.030, 0.043)                     # the clamp's collar
		_box(iron, Transform3D(Basis(bar, Vector3.UP, bar.cross(Vector3.UP)), c + Vector3(0, 0.0, 0.050)), Vector3(0.052, 0.070, 0.040))
		for y in [-0.022, 0.022]:
			_rod(brass, c + Vector3(0, y, 0.062), c + Vector3(0, y, 0.084), 0.011, 6)  # its two bolts
		_rod(iron, c + Vector3(0, -0.015, 0.060), hub, 0.019)
	_rod(iron, STEM, hub - Vector3.UP * 0.03, 0.016)
	_rod(iron, STEM - Vector3(0, 0.035, 0.0), STEM + Vector3(0, 0.035, 0.0), 0.034)
	_rod(iron, hub - Vector3.UP * 0.055, hub + Vector3.UP * 0.045, 0.046, 18)
	_rod(brass, hub + Vector3.UP * 0.045, hub + Vector3.UP * 0.060, 0.052, 18)
	_store("frame", iron, brass)
	# --- turns about the post
	iron = SurfaceTool.new()
	brass = SurfaceTool.new()
	var up: float = at.y - post.y
	_rod(iron, Vector3(0, -0.02, 0), Vector3(0, 0.022, 0), 0.040, 18)
	_box(iron, Transform3D(Basis(), Vector3(0, 0.030, 0)), Vector3(2.0 * CHEEK + 0.052, 0.020, 0.062))
	for x in [-1.0, 1.0]:
		var side: float = x * (CHEEK + 0.018)
		_box(iron, Transform3D(Basis(), Vector3(side, 0.020 + (up + 0.012) * 0.5, 0)), Vector3(0.015, up + 0.012, 0.050))
		_rod(brass, Vector3(side + x * 0.006, up, 0), Vector3(side + x * 0.030, up, 0), 0.020, 8)      # the trunnion bolt
	_store("yoke", iron, brass)
	# --- tips with the rifle
	iron = SurfaceTool.new()
	brass = SurfaceTool.new()
	for x in [-1.0, 1.0]:
		_box(iron, Transform3D(Basis(), Vector3(x * CHEEK, -0.012, 0)), Vector3(0.012, 0.100, 0.150))
	_box(iron, Transform3D(Basis(), Vector3(0, -0.066, 0)), Vector3(2.0 * CHEEK + 0.012, 0.012, 0.150))
	_store("cradle", iron, brass)


static func _store(part: String, iron: SurfaceTool, brass: SurfaceTool) -> void:
	var mesh: ArrayMesh = iron.commit()
	mesh.surface_set_material(0, _iron)
	var second: ArrayMesh = brass.commit()
	if second.get_surface_count() > 0:
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, second.surface_get_arrays(0))
		mesh.surface_set_material(1, _brass)
	_parts[part] = mesh


static func _rod(st: SurfaceTool, a: Vector3, b: Vector3, r: float, sides: int = 12) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = a.distance_to(b)
	m.radial_segments = sides
	m.rings = 0
	var y: Vector3 = (b - a).normalized()
	var x: Vector3 = y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	st.append_from(m, 0, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5))


static func _box(st: SurfaceTool, xf: Transform3D, size: Vector3) -> void:
	var m := BoxMesh.new()
	m.size = size
	st.append_from(m, 0, xf)
