class_name Ep2LocalPath
extends RefCounted
## Short-range walking route round circles [[Vector2, radius]] and wall segments [[Vector2, Vector2]] on a flat floor.

const CELL := 0.35
const MARGIN := 7.0          # m of room round the start-goal box to go the long way round


## True when a body of `radius` can walk the straight line a -> b. A circle or wall already holding an end point is not counted.
static func clear(a: Vector2, b: Vector2, circles: Array, walls: Array, radius: float) -> bool:
	var line := Rect2(a, Vector2.ZERO).expand(b)
	var reach: Rect2 = line.grow(radius)
	for c in circles:
		var p: Vector2 = c[0]
		var r: float = float(c[1]) - 0.02
		if r <= 0.0 or not line.grow(r).has_point(p):
			continue
		if a.distance_to(p) < r or b.distance_to(p) < r:
			continue
		if Geometry2D.get_closest_point_to_segment(p, a, b).distance_to(p) < r:
			return false
	for w in walls:
		if not reach.intersects(Rect2(w[0], Vector2.ZERO).expand(w[1]), true):
			continue
		if Geometry2D.segment_intersects_segment(a, b, w[0], w[1]) != null:
			return false
		var near: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a, b, w[0], w[1])
		if near[0].distance_to(near[1]) < radius - 0.02 and near[0].distance_to(a) > radius and near[0].distance_to(b) > radius:
			return false
	return true


## Waypoints from `a` to `b` (both excluded from the obstacles they stand in). Empty when there is no way.
static func find(a: Vector2, b: Vector2, circles: Array, walls: Array, radius: float) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var box := Rect2(a, Vector2.ZERO).expand(b).grow(MARGIN)
	# Every step of the way lies in this box: what cannot reach into it is left out.
	circles = circles.filter(func(c: Array) -> bool: return box.grow(float(c[1]) + CELL).has_point(c[0]))
	var reach: Rect2 = box.grow(radius + CELL)
	walls = walls.filter(func(w: Array) -> bool: return reach.intersects(Rect2(w[0], Vector2.ZERO).expand(w[1]), true))
	var size := Vector2i(ceili(box.size.x / CELL) + 1, ceili(box.size.y / CELL) + 1)
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(Vector2i.ZERO, size)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for c in circles:
		var p: Vector2 = c[0]
		var r: float = float(c[1])
		_mark(grid, size, box.position, Rect2(p, Vector2.ZERO).grow(r), func(at: Vector2) -> bool: return at.distance_to(p) < r)
	for w in walls:
		var u: Vector2 = w[0]
		var v: Vector2 = w[1]
		_mark(grid, size, box.position, Rect2(u, Vector2.ZERO).expand(v).grow(radius),
			func(at: Vector2) -> bool: return Geometry2D.get_closest_point_to_segment(at, u, v).distance_to(at) < radius)
	var from: Vector2i = _free_cell(grid, size, box.position, a)
	var to: Vector2i = _free_cell(grid, size, box.position, b)
	if from.x < 0 or to.x < 0:
		return result
	var ids: Array[Vector2i] = grid.get_id_path(from, to)
	if ids.is_empty():
		return result
	var points: Array[Vector2] = []
	for id in ids:
		points.append(box.position + Vector2(id) * CELL)
	points.append(b)
	var anchor: Vector2 = a
	var i: int = 0
	while i < points.size():
		var last: int = i
		while last + 1 < points.size() and clear(anchor, points[last + 1], circles, walls, radius):
			last += 1
		result.append(points[last])
		anchor = points[last]
		i = last + 1
	return result


static func _mark(grid: AStarGrid2D, size: Vector2i, origin: Vector2, area: Rect2, inside: Callable) -> void:
	var lo := Vector2i(((area.position - origin) / CELL).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	var hi := Vector2i(((area.end - origin) / CELL).ceil()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	for y in range(lo.y, hi.y + 1):
		for x in range(lo.x, hi.x + 1):
			if inside.call(origin + Vector2(x, y) * CELL):
				grid.set_point_solid(Vector2i(x, y))


static func _free_cell(grid: AStarGrid2D, size: Vector2i, origin: Vector2, p: Vector2) -> Vector2i:
	var cell := Vector2i(((p - origin) / CELL).round())
	var best := Vector2i(-1, -1)
	var best_d: float = INF
	for y in range(cell.y - 6, cell.y + 7):
		for x in range(cell.x - 6, cell.x + 7):
			var c := Vector2i(x, y)
			if x < 0 or y < 0 or x >= size.x or y >= size.y or grid.is_point_solid(c):
				continue
			var d: float = (origin + Vector2(c) * CELL).distance_to(p)
			if d < best_d:
				best_d = d
				best = c
	return best
