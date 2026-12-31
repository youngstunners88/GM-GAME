class_name Ep2TrailBoard
extends Node3D
## Rich's trail board: a frontier skateboard for the ridge road. Three walnut laths with raised ends under leather wraps and brass tacks,
## wrought-iron axles on leaf springs, a horseshoe on the nose and four fat knobbly wheels. Its nose points down +z; the wheels stand
## on y = 0 and `DECK_Y` is where his boots go.

const PRICE_BTC := 2.0
const DECK_Y := 0.285
const LENGTH := 1.12
const WHEEL_R := 0.115
const AXLE_Z := 0.34
const TRACK := 0.185

var _wheels: Array[Node3D] = []


func _init() -> void:
	name = "TrailBoard"


func _ready() -> void:
	if get_child_count() == 0:
		build()


func build() -> void:
	var wood: Material = _material("wood_walnut", Color(0.25, 0.155, 0.095), 0.35)
	var leather: Material = _material("leather_brown", Color(0.17, 0.095, 0.055), 0.25)
	var iron: Material = _material("iron_painted", Color(0.17, 0.16, 0.16), 0.4, 0.4)
	var brass: Material = _material("brass_worn", Color(0.72, 0.53, 0.24), 0.3, 0.85)
	var tyre: Material = _plain(Color(0.075, 0.07, 0.065), 0.95)
	var parts: Dictionary = {}
	# three laths, each bent up at both ends
	var z_at: Array = [-0.575, -0.51, -0.45, -0.37, 0.37, 0.45, 0.51, 0.585]
	var y_at: Array = [0.090, 0.050, 0.018, 0.0, 0.0, 0.018, 0.052, 0.105]
	var last: int = z_at.size() - 2
	for k in 3:
		var x: float = -0.092 + 0.092 * float(k)
		for i in z_at.size() - 1:
			var trim: float = 0.030 if k != 1 else 0.0                       # the outer laths stop short: a rounded nose and tail
			var a := Vector3(x, DECK_Y - 0.014 + float(y_at[i]), float(z_at[i]) + (trim if i == 0 else 0.0))
			var b := Vector3(x, DECK_Y - 0.014 + float(y_at[i + 1]), float(z_at[i + 1]) - (trim if i == last else 0.0))
			_beam(parts, wood, a, b, 0.088, 0.028, 0.006)
	# leather where his boots stand, tacked along the edges
	for z in [-0.22, 0.24]:
		_beam(parts, leather, Vector3(0, DECK_Y - 0.012, z - 0.11), Vector3(0, DECK_Y - 0.012, z + 0.11), 0.292, 0.040)
		for sx in [-1.0, 1.0]:
			for t in 5:
				_ball(parts, brass, Vector3(sx * 0.128, DECK_Y + 0.009, z - 0.09 + 0.045 * float(t)), 0.0075)
	# golden lining: a rail round the deck's whole edge, rounded across the nose and tail
	var gold: Material = _material("brass_worn", Color(1.0, 0.78, 0.30), 0.3, 1.0)
	for sx in [-1.0, 1.0]:
		for i in z_at.size() - 1:
			var a := Vector3(sx * 0.141, DECK_Y - 0.014 + float(y_at[i]), float(z_at[i]) + (0.030 if i == 0 else 0.0))
			var b := Vector3(sx * 0.141, DECK_Y - 0.014 + float(y_at[i + 1]), float(z_at[i + 1]) - (0.030 if i == last else 0.0))
			_beam(parts, gold, a, b, 0.018, 0.036, 0.004)
		for end in [[0, 1.0], [z_at.size() - 1, -1.0]]:
			var y: float = DECK_Y - 0.014 + float(y_at[end[0]])
			var corner := Vector3(sx * 0.141, y, float(z_at[end[0]]) + 0.030 * float(end[1]))
			var tip := Vector3(sx * 0.048, y, float(z_at[end[0]]))
			_beam(parts, gold, corner, tip, 0.018, 0.036, 0.006)
			_beam(parts, gold, tip, Vector3(0, y, float(z_at[end[0]])), 0.018, 0.036, 0.006)
	# iron straps across the bends, a horseshoe nailed on the nose
	for z in [-0.40, 0.40]:
		_beam(parts, iron, Vector3(0, DECK_Y - 0.013, z - 0.016), Vector3(0, DECK_Y - 0.013, z + 0.016), 0.288, 0.036)
	var nose := Transform3D(Basis(Vector3.RIGHT, -atan2(0.053, 0.075)), Vector3(0, DECK_Y + 0.071, 0.525))
	for i in 9:
		var a0: float = lerpf(-0.75, PI + 0.75, float(i) / 9.0)
		var a1: float = lerpf(-0.75, PI + 0.75, float(i + 1) / 9.0)
		_beam(parts, brass, nose * Vector3(cos(a0) * 0.042, 0, sin(a0) * 0.042), nose * Vector3(cos(a1) * 0.042, 0, sin(a1) * 0.042), 0.017, 0.008, -0.004)
	# springs, hangers and axles
	for z in [-AXLE_Z, AXLE_Z]:
		_beam(parts, iron, Vector3(0, DECK_Y - 0.040, z - 0.06), Vector3(0, DECK_Y - 0.040, z + 0.06), 0.13, 0.024)
		for sx in [-1.0, 1.0]:
			for leaf in 3:
				var half: float = 0.11 - 0.028 * float(leaf)
				var y: float = DECK_Y - 0.062 - 0.011 * float(leaf)
				_beam(parts, iron, Vector3(sx * 0.055, y + 0.010, z - half), Vector3(sx * 0.055, y - 0.012, z), 0.030, 0.008, -0.004)
				_beam(parts, iron, Vector3(sx * 0.055, y - 0.012, z), Vector3(sx * 0.055, y + 0.010, z + half), 0.030, 0.008, -0.004)
			_beam(parts, iron, Vector3(sx * 0.055, WHEEL_R - 0.02, z - 0.014), Vector3(sx * 0.055, WHEEL_R - 0.02, z + 0.014), 0.036, DECK_Y - 0.09 - WHEEL_R + 0.03)
		_beam(parts, iron, Vector3(-TRACK, WHEEL_R - 0.014, z), Vector3(TRACK, WHEEL_R - 0.014, z), 0.028, 0.028)
	_commit(parts, self, "Deck")
	var wheel: Dictionary = {}
	_tyre(wheel, tyre)
	for side in [-1.0, 1.0]:
		_disc(wheel, brass, side * 0.040, 0.030, 0.016)
		_disc(wheel, iron, side * 0.034, 0.066, 0.010)
	var proto := Node3D.new()
	_commit(wheel, proto, "Wheel")
	for z in [-AXLE_Z, AXLE_Z]:
		for sx in [-1.0, 1.0]:
			var w: Node3D = proto.duplicate()
			w.name = "Wheel%d" % _wheels.size()
			w.position = Vector3(sx * TRACK, WHEEL_R, z)
			add_child(w)
			_wheels.append(w)
	proto.free()


## The wheels turn for `metres` of road.
func roll(metres: float) -> void:
	for w in _wheels:
		w.rotation.x = wrapf(w.rotation.x + metres / WHEEL_R, 0.0, TAU)


# --- parts ------------------------------------------------------------------------------------------------------------

static func _material(set_id: String, color: Color, tile: float, metal: float = 0.0) -> Material:
	var m: Material = Ep2Pbr.make(set_id, color, tile, metal)
	return m if m != null else _plain(color, 0.8)


static func _plain(color: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


static func _tool(parts: Dictionary, mat: Material) -> SurfaceTool:
	if not parts.has(mat):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		parts[mat] = st
	return parts[mat]


## A flat bar from a to b (its underside's middle line), `wide` across and `thick` up; each end runs on by `over`.
static func _beam(parts: Dictionary, mat: Material, a: Vector3, b: Vector3, wide: float, thick: float, over: float = 0.0) -> void:
	var dir: Vector3 = (b - a).normalized()
	var across: Vector3 = Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.FORWARD * signf(dir.x)
	if absf(dir.x) >= 0.001 and absf(dir.x) < 0.9:
		across = Vector3.UP.cross(dir).normalized()
	var up: Vector3 = dir.cross(across).normalized()
	var box := BoxMesh.new()
	box.size = Vector3(wide, thick, a.distance_to(b) + over * 2.0)
	_tool(parts, mat).append_from(box, 0, Transform3D(Basis(across, up, dir), (a + b) * 0.5 + up * thick * 0.5))


static func _ball(parts: Dictionary, mat: Material, at: Vector3, r: float) -> void:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 1.2
	s.radial_segments = 8
	s.rings = 4
	_tool(parts, mat).append_from(s, 0, Transform3D(Basis.IDENTITY, at))


static func _disc(parts: Dictionary, mat: Material, x: float, r: float, thick: float) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = thick
	c.radial_segments = 16
	c.rings = 1
	_tool(parts, mat).append_from(c, 0, Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(x, 0, 0)))


## A fat off-road tyre: a round-shouldered body with two staggered rows of lugs.
static func _tyre(parts: Dictionary, mat: Material) -> void:
	for layer in [[0.056, WHEEL_R - 0.024], [0.076, WHEEL_R - 0.034]]:
		_disc(parts, mat, 0.0, float(layer[1]), float(layer[0]))
	for row in 2:
		for i in 13:
			var a: float = TAU * (float(i) + 0.5 * float(row)) / 13.0
			var lug := BoxMesh.new()
			lug.size = Vector3(0.040, 0.026, 0.026)
			var spin := Basis(Vector3.RIGHT, a)
			_tool(parts, mat).append_from(lug, 0, Transform3D(spin, spin * Vector3(0, WHEEL_R - 0.013, 0) + Vector3(-0.018 + 0.036 * float(row), 0, 0)))


static func _commit(parts: Dictionary, parent: Node3D, label: String) -> void:
	for mat in parts:
		var mi := MeshInstance3D.new()
		mi.name = "%s%d" % [label, parent.get_child_count()]
		mi.mesh = (parts[mat] as SurfaceTool).commit()
		mi.material_override = mat
		parent.add_child(mi)
