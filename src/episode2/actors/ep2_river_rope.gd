extends Node3D
## The rope at a ridge barrack: a hook thrown at the Shipment, the line it leaves behind, and the heaves that bring the crate back.
## The chamber owns the crate; this node says where the hook is and draws the line. Preloaded by its users (no class_name).
signal caught
signal missed
enum State { COILED, IN_HAND, FLYING, MADE_FAST, REELING }

const THROW_SPEED := 38.0                    # m/s
const THROW_TIME := Vector2(0.55, 2.0)
const THROW_ARC := 0.10                      # of the distance
const SEGMENTS := 22
const SAG_SLACK := 0.075                     # of the line's length, hanging loose
const SAG_TAUT := 0.012
const REEL_S := 1.15                         # a hook that missed comes back in this long
const TAIL_SEGMENTS := 12
const TAUT_S := 0.55                         # how long a heave holds the line tight
const HEMP := Color(0.52, 0.42, 0.26)

var state: int = State.COILED
var hook_at: Vector3 = Vector3.ZERO
var heaves: int = 0
var _t: float = 0.0
var _flight: float = 1.0
var _taut: float = 0.0
var _from: Vector3 = Vector3.ZERO
var _aim: Vector3 = Vector3.ZERO
var _line: MultiMeshInstance3D
var _hook: Node3D
var _tail: MultiMeshInstance3D
var _missing: bool = false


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


## The spare line looped over a hand: three turns hanging from the fist at the origin.
static func make_hand_coil() -> Node3D:
	var coil := Node3D.new()
	coil.name = "HandCoil"
	for k in 4:
		var turn := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = 0.105 + 0.007 * float(k % 2)
		ring.outer_radius = ring.inner_radius + 0.021
		ring.rings = 26
		ring.ring_segments = 7
		turn.mesh = ring
		turn.material_override = hemp()
		turn.rotation = Vector3(0.05 * float(k - 1), 0.0, PI * 0.5 + 0.06 * float(k - 2))
		turn.position = Vector3(0.021 * float(k) - 0.03, -0.115 - 0.008 * float(k % 2), 0.0)
		turn.scale = Vector3(1.22, 1.0, 1.0)
		coil.add_child(turn)
	return coil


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
	_line = _make_line("RopeLine", SEGMENTS)
	_tail = _make_line("RopeTail", TAIL_SEGMENTS)
	_hook = make_hook()
	add_child(_hook)
	_line.hide()
	_tail.hide()
	_hook.hide()


func _make_line(label: String, count: int) -> MultiMeshInstance3D:
	var line := MultiMeshInstance3D.new()
	line.name = label
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var seg := CylinderMesh.new()
	seg.top_radius = 1.0
	seg.bottom_radius = 1.0
	seg.height = 1.02
	seg.radial_segments = 7
	seg.rings = 1
	mm.mesh = seg
	mm.instance_count = count
	line.multimesh = mm
	line.material_override = hemp()
	line.custom_aabb = AABB(Vector3(-400, -100, -400), Vector3(800, 200, 800))
	add_child(line)
	return line


func is_out() -> bool:
	return state != State.COILED


func is_fast() -> bool:
	return state == State.MADE_FAST


## Off its peg and in his hands, the hook swinging.
func take_in_hand() -> void:
	_ensure()
	state = State.IN_HAND
	heaves = 0
	_taut = 0.0
	_line.show()
	_tail.show()
	_hook.show()


## `misses`: the throw is going to `target`, which is not the crate.
func throw_at(from: Vector3, target: Vector3, misses: bool = false) -> void:
	_ensure()
	_missing = misses
	state = State.FLYING
	_from = from
	_aim = target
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
		_tail.hide()
		_hook.hide()


## One frame: `lead` is the fist the line leaves from, `target` the hook's place in the hand or the crate's ring now, `eye` the viewer (far
## rope stays visible), `back` his other fist and `peg` where the rope is tied off behind him.
func step(delta: float, lead: Vector3, target: Vector3, eye: Vector3, back: Vector3, peg: Vector3) -> void:
	if state == State.COILED:
		return
	_taut = maxf(0.0, _taut - delta)
	match state:
		State.IN_HAND:
			hook_at = target
			_hook.quaternion = Quaternion(Vector3.UP, (lead - target).normalized())
		State.FLYING:
			_t += delta
			var k: float = clampf(_t / _flight, 0.0, 1.0)
			var goal: Vector3 = _aim if _missing else target
			hook_at = _from.lerp(goal, k) + Vector3.UP * _from.distance_to(goal) * THROW_ARC * 4.0 * k * (1.0 - k)
			_hook.rotation = Vector3(_t * 9.0, 0.0, 0.0)
			if k >= 1.0:
				_hook.rotation = Vector3.ZERO
				_t = 0.0
				_from = hook_at
				state = State.REELING if _missing else State.MADE_FAST
				if _missing:
					missed.emit()
				else:
					caught.emit()
		State.REELING:
			_t += delta
			var r: float = clampf(_t / REEL_S, 0.0, 1.0)
			hook_at = _from.lerp(lead, r * r)
		State.MADE_FAST:
			hook_at = target
	_hook.position = hook_at
	_draw(_line, SEGMENTS, lead, hook_at, eye, 0.0 if state == State.IN_HAND else 1.0, 0.009)
	_draw_tail(lead, back, peg, eye)


func is_reeled_in() -> bool:
	return state == State.REELING and _t >= REEL_S


func _draw(line: MultiMeshInstance3D, count: int, a: Vector3, b: Vector3, eye: Vector3, slack: float, thin: float) -> void:
	var tight: float = smoothstep(0.0, TAUT_S * 0.6, _taut)
	var sag: float = a.distance_to(b) * lerpf(SAG_SLACK, SAG_TAUT, tight) * slack
	var last: Vector3 = a
	for i in count:
		var k: float = float(i + 1) / float(count)
		var p: Vector3 = a.lerp(b, k) - Vector3.UP * sag * 4.0 * k * (1.0 - k)
		line.multimesh.set_instance_transform(i, between(last, p, maxf(thin, last.distance_to(eye) * 0.0009)))
		last = p


## From the front fist through the back one, then down in a loose bight to the peg it is tied off on.
func _draw_tail(lead: Vector3, back: Vector3, peg: Vector3, eye: Vector3) -> void:
	var last: Vector3 = lead
	for i in TAIL_SEGMENTS:
		var p: Vector3 = back
		if i > 0:
			var k: float = float(i) / float(TAIL_SEGMENTS - 1)
			p = back.lerp(peg, k) - Vector3.UP * 0.5 * 4.0 * k * (1.0 - k)
		_tail.multimesh.set_instance_transform(i, between(last, p, maxf(0.009, last.distance_to(eye) * 0.0009)))
		last = p
