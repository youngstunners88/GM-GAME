class_name Ep2GroundObstacles
extends RefCounted
## Rocks and fallen logs as solid things with a top (founder 2026-11-29: "Lil Blunt must not walk through rocks. He may jump on or
## over them. Same for fallen trees/logs."). Collision only: the bears' sight lines and bullets keep their own trunk test, so a boulder
## the height of his knee never hides him or stops a round (skill ep2-world-common-sense, separation of collision from perception).
##
## Each obstacle is a capsule on the ground: a segment a->b (a == b for a rock) with a radius and a top height.
## - resolve(): an obstacle whose top is above his feet + STEP_UP pushes him out sideways (he cannot walk through it);
##   at or above its top he is not blocked at all (he jumped over or onto it).
## - ground_at(): the top he can stand on where he is (0 when nothing is under him), so a jump lands on the log / rock and walking
##   off its edge drops him back to the floor under gravity.
## - crosses(): build-time question - would this footprint cut into a corridor (the quad road, the sneak trail)?

const STEP_UP := 0.32         # a lip he walks up without a jump (a root, a flat stone)
const FOOT_R := 0.28          # his body's half width against a rock or log side
const CELL := 8.0

var _cells: Dictionary = {}   # Vector2i -> Array of [a: Vector2, b: Vector2, r: float, top: float]
var count: int = 0


func add_rock(center: Vector2, r: float, top: float) -> void:
	_add([center, center, r, top])


func add_log(a: Vector2, b: Vector2, r: float, top: float) -> void:
	_add([a, b, r, top])


func _add(o: Array) -> void:
	var a: Vector2 = o[0]
	var b: Vector2 = o[1]
	var pad: float = float(o[2]) + FOOT_R
	var c0 := Vector2i(floori((minf(a.x, b.x) - pad) / CELL), floori((minf(a.y, b.y) - pad) / CELL))
	var c1 := Vector2i(floori((maxf(a.x, b.x) + pad) / CELL), floori((maxf(a.y, b.y) + pad) / CELL))
	for cx in range(c0.x, c1.x + 1):
		for cz in range(c0.y, c1.y + 1):
			var k := Vector2i(cx, cz)
			if not _cells.has(k):
				_cells[k] = []
			(_cells[k] as Array).append(o)
	count += 1


func _near(p: Vector2) -> Array:
	return _cells.get(Vector2i(floori(p.x / CELL), floori(p.y / CELL)), [])


static func _closest(p: Vector2, a: Vector2, b: Vector2) -> Vector2:
	var ab: Vector2 = b - a
	var t: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	return a + ab * t


## Where he may stand after moving `from` -> `to` (y = his feet).
func resolve(from: Vector3, to: Vector3) -> Vector3:
	var q := to
	for o in _near(Vector2(q.x, q.z)):
		if from.y >= float(o[3]) - 0.02:
			continue                                  # above its top: he passes over it or stands on it
		if float(o[3]) <= from.y + STEP_UP:
			continue
		var p := Vector2(q.x, q.z)
		var c: Vector2 = _closest(p, o[0], o[1])
		var d: Vector2 = p - c
		var reach: float = float(o[2]) + FOOT_R
		if d.length() < reach:
			var out: Vector2 = d.normalized() if d.length_squared() > 1e-8 else (Vector2(from.x, from.z) - c).normalized()
			if out.length_squared() < 0.5:
				out = Vector2(1.0, 0.0)
			q.x = c.x + out.x * reach
			q.z = c.y + out.y * reach
	return q


## The highest top under his feet that he can be standing on (he is at or above it, or within a step of it).
func ground_at(p: Vector3) -> float:
	var best: float = 0.0
	for o in _near(Vector2(p.x, p.z)):
		var top: float = o[3]
		if top <= best or p.y < top - STEP_UP:
			continue
		var c: Vector2 = _closest(Vector2(p.x, p.z), o[0], o[1])
		if Vector2(p.x, p.z).distance_to(c) <= float(o[2]) * 0.85:
			best = top
	return best


## A polyline (Vector3 x,z points) bucketed by CELL so a footprint test touches only the few segments near it. Build once per road.
static func corridor(pts: PackedVector3Array) -> Dictionary:
	var out: Dictionary = {}
	for i in range(1, pts.size()):
		var p0 := Vector2(pts[i - 1].x, pts[i - 1].z)
		var p1 := Vector2(pts[i].x, pts[i].z)
		for cx in range(floori(minf(p0.x, p1.x) / CELL), floori(maxf(p0.x, p1.x) / CELL) + 1):
			for cz in range(floori(minf(p0.y, p1.y) / CELL), floori(maxf(p0.y, p1.y) / CELL) + 1):
				var k := Vector2i(cx, cz)
				if not out.has(k):
					out[k] = []
				(out[k] as Array).append([p0, p1])
	return out


## Does a capsule (a->b, radius r) come within `clear` of a corridor (see corridor())? Build time only.
static func crosses(a: Vector2, b: Vector2, r: float, road: Dictionary, clear: float) -> bool:
	var pad: float = r + clear
	for cx in range(floori((minf(a.x, b.x) - pad) / CELL), floori((maxf(a.x, b.x) + pad) / CELL) + 1):
		for cz in range(floori((minf(a.y, b.y) - pad) / CELL), floori((maxf(a.y, b.y) + pad) / CELL) + 1):
			for sg in road.get(Vector2i(cx, cz), []):
				var cp: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a, b, sg[0], sg[1])
				if cp.size() == 2 and cp[0].distance_to(cp[1]) < pad:
					return true
	return false
