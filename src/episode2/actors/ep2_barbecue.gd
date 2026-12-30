class_name Ep2Barbecue
extends RefCounted
## The cook fires beside the hall: a hog basting on a spit over its pit under a painted sign, and a kettle on a tripod.

const SOLID_HALF := Vector2(1.3, 1.9)        # house x/z half extents of the pit and spit
## Where the two fires stand, house-local: the kettle, then the hog.
const SPOTS := [Vector3(-19.0, 0.0, 18.0), Vector3(17.0, 0.0, 27.0)]


## A hog roast, the spit lying along z. Local origin on the ground at the middle of the pit.
static func hog_roast() -> Node3D:
	var root := _fire_pit()
	root.name = "Barbecue"
	var iron := _mat(Color(0.09, 0.08, 0.08), 0.5)
	var skin := _glow(Color(0.72, 0.3, 0.1), 0.22)       # lit from the coals beneath
	skin.roughness = 0.3
	var crisp := _glow(Color(0.46, 0.16, 0.05), 0.2)
	for side: float in [-1.0, 1.0]:
		_rod(root, iron, Vector3(0.0, 0.0, side * 1.6), Vector3(0.0, 1.25, side * 1.6), 0.05)
		for prong: float in [-0.14, 0.14]:
			_rod(root, iron, Vector3(0.0, 1.2, side * 1.6), Vector3(prong, 1.42, side * 1.6), 0.035)
	var spit := Node3D.new()
	spit.name = "Spit"
	spit.position.y = 1.28
	root.add_child(spit)
	_rod(spit, iron, Vector3(0, 0, -1.85), Vector3(0, 0, 1.85), 0.035)
	_rod(spit, iron, Vector3(0, 0, 1.85), Vector3(0, -0.28, 1.85), 0.03)
	_ball(spit, skin, Vector3(0, 0, 0.1), Vector3(0.33, 0.31, 0.7))           # body
	_ball(spit, skin, Vector3(0, 0.03, -0.85), Vector3(0.25, 0.25, 0.27))     # head, past a neck's notch
	_ball(spit, skin, Vector3(0, 0.0, -0.6), Vector3(0.17, 0.18, 0.22))
	_rod(spit, crisp, Vector3(0, 0.0, -1.0), Vector3(0, -0.02, -1.3), 0.11)   # snout
	_ball(spit, _mat(Color(0.55, 0.1, 0.06), 0.3), Vector3(0, -0.06, -1.36), Vector3.ONE * 0.1)    # the apple
	for side: float in [-1.0, 1.0]:
		_rod(spit, crisp, Vector3(side * 0.12, 0.2, -0.85), Vector3(side * 0.27, 0.5, -0.74), 0.055)
		for end: float in [-0.42, 0.62]:
			_rod(spit, skin, Vector3(side * 0.2, -0.12, end), Vector3(side * 0.24, -0.46, end + signf(end) * 0.2), 0.08)
			_rod(spit, crisp, Vector3(side * 0.24, -0.46, end + signf(end) * 0.2), Vector3(side * 0.22, -0.56, end + signf(end) * 0.34), 0.05)
	_rod(spit, crisp, Vector3(0, 0.08, 0.8), Vector3(0.05, 0.3, 0.98), 0.025)
	spit.tree_entered.connect(func() -> void:
		var turn := spit.create_tween().set_loops()
		turn.tween_property(spit, "rotation:z", 0.28, 2.6).set_trans(Tween.TRANS_SINE)
		turn.tween_property(spit, "rotation:z", -0.28, 2.6).set_trans(Tween.TRANS_SINE), CONNECT_ONE_SHOT)
	_sign(root, "HOG ROAST", Vector3(0.2, 0.0, -2.7))
	return root


## A kettle slung from an iron tripod over its pit.
static func kettle_fire() -> Node3D:
	var root := _fire_pit()
	root.name = "KettleFire"
	var iron := _mat(Color(0.09, 0.08, 0.08), 0.5)
	for i in 3:
		var a: float = TAU * float(i) / 3.0
		_rod(root, iron, Vector3(cos(a) * 1.15, 0.0, sin(a) * 1.15), Vector3(0, 2.05, 0), 0.045)
	_rod(root, iron, Vector3(0, 2.0, 0), Vector3(0, 1.3, 0), 0.015)
	_ball(root, iron, Vector3(0, 0.98, 0), Vector3(0.4, 0.34, 0.4))
	_rod(root, iron, Vector3(0, 1.2, 0), Vector3(0, 1.34, 0), 0.27)
	return root


static func _fire_pit() -> Node3D:
	var root := Node3D.new()
	var stone := _mat(Color(0.33, 0.29, 0.26), 0.95)
	var wood := _mat(Color(0.14, 0.07, 0.03), 0.9)
	for i in 16:
		var a: float = TAU * float(i) / 16.0
		_ball(root, stone, Vector3(cos(a) * 0.95, 0.11, sin(a) * 0.95), Vector3(0.22, 0.17 + 0.03 * float(i % 3), 0.2))
	for i in 4:
		var a: float = PI * float(i) / 4.0
		var d := Vector3(cos(a), 0.0, sin(a)) * 0.72
		_rod(root, wood, Vector3(0, 0.12, 0) - d, Vector3(0, 0.16, 0) + d, 0.08)
	var flame := _glow(Color(1.0, 0.42, 0.06), 2.4)
	var core := _glow(Color(1.0, 0.8, 0.25), 3.0)
	for i in 11:
		var a: float = 2.4 * float(i)
		var at := Vector3(cos(a), 0.0, sin(a)) * (0.52 * sqrt(float(i) / 11.0))
		var tall: float = 0.62 - 0.3 * float(i) / 11.0 + 0.07 * float(i % 2)
		var cone := CylinderMesh.new()
		cone.top_radius = 0.0
		cone.bottom_radius = 0.13 if i % 3 else 0.09
		cone.height = tall
		cone.radial_segments = 6
		var tongue := _piece(root, cone, core if i % 3 == 0 else flame, at + Vector3(0, 0.14 + tall * 0.5, 0))
		tongue.rotation = Vector3(sin(a) * 0.14, 0.0, -cos(a) * 0.14)
		tongue.tree_entered.connect(_lick.bind(tongue, i), CONNECT_ONE_SHOT)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.22)
	light.light_energy = 2.0
	light.omni_range = 6.0
	light.position.y = 0.8
	root.add_child(light)
	return root


static func _lick(tongue: Node3D, i: int) -> void:
	var lick := tongue.create_tween().set_loops()
	lick.tween_property(tongue, "scale:y", 1.35, 0.17 + 0.03 * float(i % 4))
	lick.tween_property(tongue, "scale:y", 0.8, 0.2 + 0.02 * float(i % 5))


static func _sign(root: Node3D, words: String, foot: Vector3) -> void:
	var post := _mat(Color(0.24, 0.15, 0.08), 0.9)
	var board := Node3D.new()
	board.name = "Sign"
	board.position = foot
	board.rotation.y = -PI * 0.5 + 0.45            # its face to the porch and the road
	root.add_child(board)
	_rod(board, post, Vector3.ZERO, Vector3(0, 2.0, 0), 0.07)
	var plank := BoxMesh.new()
	plank.size = Vector3(1.7, 0.55, 0.08)
	_piece(board, plank, post, Vector3(0, 2.1, 0))
	for face: float in [1.0, -1.0]:
		var text := Label3D.new()
		text.text = words
		text.font_size = 96
		text.pixel_size = 0.0027
		text.modulate = Color(1.0, 0.86, 0.5)
		text.outline_size = 14
		text.position = Vector3(0, 2.1, face * 0.05)
		text.rotation.y = 0.0 if face > 0.0 else PI
		board.add_child(text)


static func _mat(color: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


static func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var m := _mat(color, 1.0)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


static func _piece(parent: Node3D, mesh: Mesh, mat: Material, at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	parent.add_child(mi)
	return mi


static func _ball(parent: Node3D, mat: Material, at: Vector3, radii: Vector3) -> MeshInstance3D:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 14
	m.rings = 8
	var mi := _piece(parent, m, mat, at)
	mi.scale = radii
	return mi


static func _rod(parent: Node3D, mat: Material, a: Vector3, b: Vector3, radius: float) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = radius
	m.bottom_radius = radius
	m.height = a.distance_to(b)
	m.radial_segments = 8
	var mi := _piece(parent, m, mat, (a + b) * 0.5)
	var up: Vector3 = (b - a).normalized()
	var side: Vector3 = up.cross(Vector3.RIGHT if absf(up.x) < 0.9 else Vector3.BACK).normalized()
	mi.basis = Basis(side, up, side.cross(up))
	return mi
