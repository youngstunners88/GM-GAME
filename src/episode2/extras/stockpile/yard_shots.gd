extends RefCounted
## How the yard takes gunfire. A round that goes elsewhere gets a glance over the shoulder and the work goes on; a round into the yard
## stops the men for a moment. A man who has just stopped or looked does not do it again for every shot that follows.
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const IMPACTS := preload("res://src/episode2/fx/ep2_impacts.gd")
const EARSHOT := 45.0
const ALARM := 4.0                       # s a man stops for a round into the yard
const WARY := 24.0                       # s before another one stops him again
const HEED := 11.0                       # s before he looks round at a shot again
const NEAR_MISS := 2.0                   # m from a man that counts as shot at
const REACH := 70.0
const YARD := AABB(Vector3(-10.5, -0.2, -7.5), Vector3(21.0, 3.2, 14.5))      # in the site's frame
var crew: Node = null
var _wary: Dictionary = {}               # man -> s left
var _heed: Dictionary = {}


func setup(p_crew: Node) -> void:
	crew = p_crew


func clear() -> void:
	_wary.clear()
	_heed.clear()


func step(delta: float) -> void:
	for d: Dictionary in [_wary, _heed]:
		for m in d.keys():
			d[m] -= delta
			if d[m] <= 0.0:
				d.erase(m)


## A round leaves `eye` along `dir`.
func hear(eye: Vector3, dir: Vector3) -> void:
	if into_yard(eye, dir.normalized()):
		crew.notify_danger(eye)
		return
	for j in crew.loss.men_up():
		_look_round(crew.loss.body(j), eye)


## True when the man of `job` is to stop for the danger at `where`; when he has only just done so he looks round instead.
func stops(m: Node3D, where: Vector3) -> bool:
	if _wary.has(m):
		_look_round(m, where)
		return false
	_wary[m] = WARY
	return true


func into_yard(eye: Vector3, dir: Vector3) -> bool:
	var reach: float = REACH
	var floor_at: Variant = IMPACTS.ground_point(eye, dir, 0.0, REACH)
	if floor_at != null:
		reach = eye.distance_to(floor_at)
	var inv: Transform3D = SITE.xform().affine_inverse()
	if YARD.intersects_segment(inv * eye, inv * (eye + dir * reach)):
		return true
	for j in crew.loss.men_up():
		var chest: Vector3 = crew.loss.body(j).global_position + Vector3.UP * 1.1
		if Geometry3D.get_closest_point_to_segment(chest, eye, eye + dir * reach).distance_to(chest) < NEAR_MISS:
			return true
	return false


func _look_round(m: Node3D, where: Vector3) -> void:
	if _heed.has(m) or m.global_position.distance_to(where) > EARSHOT:
		return
	_heed[m] = HEED
	m.glance_at(where)
