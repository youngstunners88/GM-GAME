extends Node3D
## The rope at a ridge barrack: a hook thrown at the Shipment, the line it leaves behind, and the heaves that bring the crate back.
## The chamber owns the crate; this node says where the hook is and draws the line. Preloaded by its users (no class_name).
signal caught
enum State { COILED, FLYING, MADE_FAST }

const THROW_SPEED := 38.0                    # m/s
const THROW_TIME := Vector2(0.55, 2.0)
const THROW_ARC := 0.10                      # of the distance
const SEGMENTS := 22
const SAG_SLACK := 0.075                     # of the line's length, hanging loose
const SAG_TAUT := 0.012
const TAUT_S := 0.55                         # how long a heave holds the line tight
const HEMP := Color(0.52, 0.42, 0.26)

var state: int = State.COILED
var hook_at: Vector3 = Vector3.ZERO
var heaves: int = 0
var _t: float = 0.0
var _flight: float = 1.0
var _taut: float = 0.0
var _from: Vector3 = Vector3.ZERO
var _line: MultiMeshInstance3D
var _hook: Node3D


static func hemp() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = HEMP
	m.roughness = 0.95
	return m


static func iron() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.16, 0.16, 0.17)
	m.metallic = 0.7
	m.roughness = 0.5
	return m


## A four-pronged hook, its shank up +y.
static func make_hook() -> Node3D:
	var hook := Node3D.new()
	hook.name = "RopeHook"
	var mat: StandardMaterial3D = iron()
	var shank := MeshInstance3D.new()
	var rod := CylinderMesh.new()
	rod.top_radius = 0.014
	rod.bottom_radius = 0.018
	rod.height = 0.26
	rod.radial_segments = 8
	shank.mesh = rod
	shank.material_override = mat
	hook.add_child(shank)
	for k in 4:
		var yaw: float = PI * 0.5 * float(k)
		var out := Vector3(sin(yaw), 0.0, cos(yaw))
		for piece in [[Vector3(0, -0.13, 0), out * 0.10 + Vector3(0, -0.15, 0)], [out * 0.10 + Vector3(0, -0.15, 0), out * 0.15 + Vector3(0, -0.04, 0)]]:
			var prong := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.010
			pm.bottom_radius = 0.013
			pm.height = 1.0
			pm.radial_segments = 6
			prong.mesh = pm
			prong.material_override = mat
			prong.transform = between(piece[0], piece[1], 1.0)
			hook.add_child(prong)
	return hook


## A coil hanging from a peg, with the hook hung over it. Its back is on local -z.
static func make_coil() -> Node3D:
	var coil := Node3D.new()
	coil.name = "RopeCoil"
	var mat: StandardMaterial3D = hemp()
	for k in 5:
		var turn := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.185 + 0.006 * float(k % 2)
		ring.outer_radius = ring.inner_radius + 0.045
		ring.rings = 28
		ring.ring_segments = 8
		turn.mesh = ring
		turn.material_override = mat
		turn.rotation = Vector3(PI * 0.5, 0.0, 0.03 * float(k - 2))
		turn.position = Vector3(0.012 * float(k % 3 - 1), -0.20 - 0.010 * float(k % 2), 0.03 + 0.036 * float(k))
		turn.scale = Vector3(1.0, 1.0, 1.18)
		coil.add_child(turn)
	var peg := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.022
	pm.bottom_radius = 0.026
	pm.height = 0.28
	peg.mesh = pm
	peg.material_override = iron()
	peg.rotation.x = PI * 0.5
	peg.position = Vector3(0.0, 0.0, 0.10)
	coil.add_child(peg)
	var hook: Node3D = make_hook()
	hook.position = Vector3(0.0, -0.16, 0.24)
	coil.add_child(hook)
	return coil


static func between(a: Vector3, b: Vector3, thick: float) -> Transform3D:
	var d: Vector3 = b - a
	var length: float = maxf(d.length(), 0.0001)
	var y: Vector3 = d / length
	var x: Vector3 = y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	return Transform3D(Basis(x * thick, y * length, x.cross(y) * thick), (a + b) * 0.5)


func _ready() -> void:
	_ensure()


func _ensure() -> void:
	if _line != null:
		return
	_line = MultiMeshInstance3D.new()
	_line.name = "RopeLine"
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var seg := CylinderMesh.new()
	seg.top_radius = 1.0
	seg.bottom_radius = 1.0
	seg.height = 1.02
	seg.radial_segments = 6
	seg.rings = 1
	mm.mesh = seg
	mm.instance_count = SEGMENTS
	_line.multimesh = mm
	_line.material_override = hemp()
	_line.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 200, 800))
	add_child(_line)
	_hook = make_hook()
	add_child(_hook)
	_line.hide()
	_hook.hide()


func is_out() -> bool:
	return state != State.COILED


func is_fast() -> bool:
	return state == State.MADE_FAST


func throw_at(from: Vector3, target: Vector3) -> void:
	_ensure()
	state = State.FLYING
	_from = from
	_t = 0.0
	heaves = 0
	_taut = 0.0
	hook_at = from
	_flight = clampf(from.distance_to(target) / THROW_SPEED, THROW_TIME.x, THROW_TIME.y)
	_line.show()
	_hook.show()


func heave() -> void:
	heaves += 1
	_taut = TAUT_S


func coil_up() -> void:
	state = State.COILED
	if _line != null:
		_line.hide()
		_hook.hide()


## One frame: `anchor` is where the line leaves the barrack, `target` the crate's ring now, `eye` the viewer (far rope stays visible).
func step(delta: float, anchor: Vector3, target: Vector3, eye: Vector3) -> void:
	if state == State.COILED:
		return
	_taut = maxf(0.0, _taut - delta)
	if state == State.FLYING:
		_t += delta
		var k: float = clampf(_t / _flight, 0.0, 1.0)
		hook_at = _from.lerp(target, k) + Vector3.UP * _from.distance_to(target) * THROW_ARC * 4.0 * k * (1.0 - k)
		_hook.rotation.x = _t * 9.0
		if k >= 1.0:
			state = State.MADE_FAST
			_hook.rotation = Vector3.ZERO
			caught.emit()
	else:
		hook_at = target
	_hook.position = hook_at
	_draw_line(anchor, eye)


func _draw_line(anchor: Vector3, eye: Vector3) -> void:
	var length: float = anchor.distance_to(hook_at)
	var tight: float = smoothstep(0.0, TAUT_S * 0.6, _taut)
	var sag: float = length * lerpf(SAG_SLACK, SAG_TAUT, tight)
	var last: Vector3 = anchor
	for i in SEGMENTS:
		var k: float = float(i + 1) / float(SEGMENTS)
		var p: Vector3 = anchor.lerp(hook_at, k) - Vector3.UP * sag * 4.0 * k * (1.0 - k)
		_line.multimesh.set_instance_transform(i, between(last, p, maxf(0.018, last.distance_to(eye) * 0.0009)))
		last = p
