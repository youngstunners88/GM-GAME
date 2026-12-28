extends RefCounted
## One man's shovel: a stroke from the pile to where he throws, both hands on the shaft, knees and hips in it, his whole trunk turning with the load over still feet. Between spells
## the blade stands on the ground and he leans on the handle.

const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const LONG := 1.57
const FLAT := 0.0                        # turned about its shaft so that it lies flat on the ground
const TOP_HAND := 1.35                   # m up the shaft: the trailing hand, at the handle's end
const TOSS_AT := 2.14                    # s into the stroke: the dirt leaves the blade
const FULL_AT := 0.72                    # ...and is on it from here
## [s, share of the turn from pile to throw, tip's reach, tip's height (over the pile's face / the throw's), shaft's rise, roll, stoop, hips' drop,
## his weight: ahead, m up the shaft: the leading hand]. His hips and chest turn together with the load, so the shaft stays in front of him from
## the pile to the throw. The leading hand slides down to the blade to lift and back up the shaft as he throws.
const KEYS := [[0.0, 0.0, 1.27, 0.14, 0.66, 0.0, 0.40, 0.07, 0.00, 0.92], [0.50, 0.0, 1.31, -0.05, 0.60, 0.0, 0.64, 0.16, 0.08, 0.82],
	[0.85, 0.0, 1.28, 0.03, 0.46, 0.0, 0.66, 0.20, 0.02, 0.74], [1.25, 0.08, 1.30, 0.44, 0.30, 0.0, 0.42, 0.10, -0.03, 0.80],
	[1.65, 0.62, 1.36, 0.80, 0.19, 0.0, 0.26, 0.04, -0.02, 0.92], [1.95, 1.0, 1.42, 0.96, 0.12, 0.0, 0.20, 0.02, 0.03, 0.94],
	[2.2, 1.0, 1.49, 0.97, 0.05, 1.9, 0.25, 0.05, 0.09, 0.98], [2.62, 0.62, 1.41, 0.72, 0.31, 0.5, 0.27, 0.02, 0.0, 1.00],
	[2.92, 0.25, 1.36, 0.42, 0.48, 0.2, 0.34, 0.05, 0.0, 0.97], [3.2, 0.0, 1.27, 0.14, 0.66, 0.0, 0.40, 0.07, 0.00, 0.92]]
const HIPS_SHARE := 0.46                 # of the turn; the spine has the rest
const LEADS := 0.42                       # rad his chest stays turned to his right, his leading shoulder over the shaft
const TO_LEFT := 0.13                    # m the blade runs left of the line he faces, so the shaft crosses his front
const ACROSS := 0.24                     # rad the shaft runs from the blade back to his right hip
const FEET := Vector2(0.46, 0.20)

var node: Node3D = null
var clod: Node3D = null
var t: float = 0.0
var pace: float = 1.0
var held: float = 0.0                    # 0 = leaning on it, 1 = working
var from: float = 0.0                    # the pile's bearing from the way he faces, rad (+ to his left)
var to: float = 0.0                      # ...and the throw's
var face: float = 0.1                    # the pile's height where the blade goes in
var lead: float = 0.88                   # m up the shaft his leading hand is now
var over: float = 0.0                    # how much higher than usual he throws


func setup(kit: Node3D, parent: Node3D, m: Node3D, at: Vector3, onto: Vector3) -> void:
	node = SITE.take_moving(kit, "Shovel", parent)
	node.name = "%sShovel" % m.id.capitalize()
	clod = SITE.take(kit, "Heap_Dirt", node)
	clod.name = "Clod"
	clod.transform = Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.18, 0.42, 0.25)), Vector3(0.0, 0.19, 0.0))
	SITE.wet_dirt(clod)
	SITE.ride(clod)
	clod.visible = false
	aim(m, at, onto, 0.0)


## Between strokes: where the next goes in, where it is thrown and how much higher than a barrow's side.
func aim(m: Node3D, at: Vector3, onto: Vector3, higher: float) -> void:
	from = wrapf(m.yaw_to(at) - m.rotation.y, -PI, PI)
	to = wrapf(m.yaw_to(onto) - m.rotation.y, -PI, PI)
	over = higher


## One frame of the stroke; "full" the moment the blade comes up loaded, "toss" when it is thrown, "done" at the end.
func stroke(m: Node3D, delta: float) -> String:
	held = move_toward(held, 1.0, delta / 0.8)
	var was: float = t
	if held >= 1.0:
		t += delta * pace
	var done: bool = t >= float(KEYS[-1][0])
	_pose(m)
	if done:
		t = 0.0
		return "done"
	if was < FULL_AT and t >= FULL_AT:
		clod.visible = true
		return "full"
	if was < TOSS_AT and t >= TOSS_AT:
		clod.visible = false
		return "toss"
	return ""


## Leaning on the handle, the blade on the ground in front of him. `talking`: his body is somebody else's to move, only the hands are ours.
func lean(m: Node3D, delta: float, talking: bool = false) -> void:
	held = move_toward(held, 0.0, delta / 0.9)
	_pose(m, talking)


## The shovel stays in his hands exactly where it is.
func keep(m: Node3D) -> void:
	_pose(m)


## Out of his hands and back at the first pose of a spell of leaning.
func reset() -> void:
	t = 0.0
	held = 0.0
	clod.visible = false


func _pose(m: Node3D, hands_only: bool = false) -> void:
	var i: int = 0
	while i < KEYS.size() - 2 and t >= float(KEYS[i + 1][0]):
		i += 1
	var u: Array = KEYS[i]
	var v: Array = KEYS[i + 1]
	var k: float = smoothstep(float(u[0]), float(v[0]), t)
	var turn: float = lerpf(u[1], v[1], k)
	var high: float = lerpf(u[3], v[3], k) + face * (1.0 - smoothstep(0.0, 0.5, turn)) + over * turn
	var h: float = smoothstep(0.0, 1.0, held)
	var a: float = lerpf(from, to, turn)
	var work: Transform3D = _frame(a, lerpf(u[2], v[2], k), high, lerpf(u[4], v[4], k), lerpf(u[5], v[5], k))
	var rest: Transform3D = _frame(from * 0.35, 0.40, 0.0, 1.42, 0.0)
	node.global_transform = m.global_transform * rest.interpolate_with(work, h)
	m.twist = (a * (1.0 - HIPS_SHARE) - LEADS) * h
	if not hands_only or h > 0.02:
		m.look = (LEADS * 0.8 + clampf(a * 0.12, -0.2, 0.2)) * h
		m.nod = 0.20 * h * (1.0 - turn)
	if h > 0.02:
		var ahead := Vector2(sin(a), cos(a)) * lerpf(u[8], v[8], k)
		m.brace(a * HIPS_SHARE * h, lerpf(u[7], v[7], k) * h, (ahead + Vector2(signf(a) * 0.05 * absf(turn - 0.5) * 2.0, 0.0)) * h, FEET)
	if h > 0.02:
		m.scrub("Stoop", lerpf(u[6], v[6], k) * h)
	elif not hands_only:
		m.play("Rest")
	lead = lerpf(u[9], v[9], k)
	var up: Vector3 = node.global_basis.y.normalized()
	m.reach("Left", node.global_position + up * lerpf(0.98, lead, h), 1.0, 0.86, up)
	m.reach("Right", node.global_position + up * lerpf(1.13, TOP_HAND, h), 1.0, 0.86, up)


## The shovel in his frame: the blade's tip `r` out along bearing `a` and `high` off the ground, the shaft rising `rise` back toward him.
static func _frame(a: float, r: float, high: float, rise: float, roll: float) -> Transform3D:
	var d := Vector3(sin(a), 0.0, cos(a))
	var left := Vector3(cos(a), 0.0, -sin(a))
	var back: Vector3 = (-d * cos(ACROSS) - left * sin(ACROSS)).normalized()
	var y: Vector3 = back * cos(rise) + Vector3.UP * sin(rise)
	var z: Vector3 = (Vector3.UP * cos(rise) - back * sin(rise)).rotated(y, roll)
	return Transform3D(Basis(y.cross(z), y, z), d * r + left * TO_LEFT * smoothstep(1.4, 1.0, rise) + Vector3.UP * high)
