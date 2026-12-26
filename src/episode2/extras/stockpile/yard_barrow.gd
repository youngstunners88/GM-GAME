extends RefCounted
## A wheelbarrow in a man's hands: the grips follow him, the wheel stays on the ground and turns with it, the load is one heap that grows
## by the shovelful.

const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const WHEEL_R := 0.22
const LEAD := 1.65
const HAND_AHEAD := 0.30
const FIRM := 0.86
const TRAY := Vector3(0.0, 0.40, -0.45)

var node: Node3D = null
var load_node: Node3D = null
var lift: float = 0.0
var full: float = 0.0                    # 0..1, the load wanted
var circle: Array = [Vector2.ZERO, 0.5]
var spin: float = 0.0
var s: float = 0.0
var _shown: float = 0.0
var _wheel: Node3D = null
var _grips: Dictionary = {}
var _mid := Vector3.ZERO
var _axle := Vector3.INF
var _ahead: float = HAND_AHEAD


func setup(kit: Node3D, parent: Node3D, m: Node3D) -> void:
	node = SITE.take_moving(kit, "Wheelbarrow", parent)
	node.name = "DirtBarrow"
	_wheel = node.find_child("Wheel", true, false) as Node3D
	var ore: Node3D = node.find_child("Load", true, false) as Node3D
	if ore != null:
		ore.hide()
	load_node = SITE.take(kit, "Heap_Dirt", node)
	load_node.name = "Dirt"
	SITE.wet_dirt(load_node)
	SITE.ride(load_node)
	var a: Node3D = node.find_child("Grip_L", true, false) as Node3D
	var b: Node3D = node.find_child("Grip_R", true, false) as Node3D
	_mid = (a.position + b.position) * 0.5
	_grips = {"Left": a, "Right": b} if a.position.x > b.position.x else {"Left": b, "Right": a}
	place(m, true)
	show_load(1.0)


func tray() -> Vector3:
	return node.global_transform * TRAY


func show_load(delta: float) -> void:
	_shown = move_toward(_shown, full, delta * 0.9)
	load_node.visible = _shown > 0.01
	load_node.transform = Transform3D(Basis.from_scale(Vector3(0.32 + 0.12 * _shown, 0.55 + 0.75 * _shown, 0.44 + 0.14 * _shown)), Vector3(0.0, 0.17, -0.46))


func grip(m: Node3D, w: float = 1.0) -> void:
	for side in _grips:
		m.reach(side, (_grips[side] as Node3D).global_position, w, FIRM, node.global_basis.z)


## `follow`: it goes where he goes. Otherwise it stands on its legs where it is.
func place(m: Node3D, follow: bool) -> void:
	var dir: Vector3 = m.global_basis.z if follow else node.global_basis.z
	dir = (dir * Vector3(1, 0, 1)).normalized()
	var back: float = _mid.y * sin(lift) + _mid.z * cos(lift)
	if follow or _axle == Vector3.INF:
		var at: Vector3 = m.global_position + dir * (_ahead - back)
		if _axle != Vector3.INF:
			spin -= (at - _axle).dot(dir) / WHEEL_R
		_axle = at
	else:
		_ahead = (_axle - m.global_position).dot(dir) + back
	node.global_transform = Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)) * Basis(Vector3.RIGHT, lift), Vector3(_axle.x, SITE.ground(_axle) + WHEEL_R, _axle.z))
	_wheel.rotation.x = spin
	var mid: Vector3 = node.global_transform * Vector3(0.0, 0.0, -0.45)
	circle[0] = Vector2(mid.x, mid.z)


## Stood on its legs in front of a man at his post, as at the start of a shift.
func park(m: Node3D) -> void:
	lift = 0.0
	s = 0.0
	_ahead = HAND_AHEAD
	_axle = Vector3.INF
	place(m, true)


## Along `path` behind the wheel; true at its end.
func roll(m: Node3D, path: Curve3D, mps: float, delta: float, gait: String, stop: bool) -> bool:
	var long: float = path.get_baked_length()
	var end_dir: Vector3 = (path.sample_baked(long) - path.sample_baked(long - 0.2)).normalized()
	var ahead: Vector3 = path.sample_baked(minf(s + LEAD, long)) + end_dir * maxf(0.0, s + LEAD - long)
	var off: float = m.turn_to(m.yaw_to(ahead), delta, 1.5)
	var goal: float = 0.0 if stop else mps * maxf(0.25, cos(minf(off * 1.6, 1.4))) * clampf((long - s) / 0.5, 0.3, 1.0)
	m.speed = move_toward(m.speed, goal, delta * 1.3)
	var ds: float = minf(m.speed * delta, long - s)
	s += ds
	_ahead = move_toward(_ahead, HAND_AHEAD, ds * 0.2)
	var p: Vector3 = path.sample_baked(s)
	m.position.x = p.x
	m.position.z = p.z
	if m.speed > 0.03:
		m.stride(m.speed, gait)
	else:
		m.play("Observe")
	lift = lift_for(m) + 0.012 * sin(s * 9.0) * full
	place(m, true)
	if s >= long - 0.002:
		m.speed = 0.0
		return true
	return false


## The lift that brings the grips to where his arms hang.
func lift_for(m: Node3D) -> float:
	var want: float = m.shoulder_height() - m.arm_length() - WHEEL_R - 0.03
	var lo: float = -0.1
	var hi: float = 0.6
	for i in 14:
		var mid: float = (lo + hi) * 0.5
		if _mid.y * cos(mid) - _mid.z * sin(mid) < want:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5
