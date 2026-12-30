class_name Ep2HorseRoute
extends RefCounted
## A walking horse's way across level ground: round every solid footprint, never through one.

const CELL := 0.5
const CLEAR := 0.6                    # half a horse's width and a hand


## Corner points from `from` to `to` (x/z, the frame of `solids`), excluding `from`. A straight line when no way exists.
static func plan(from: Vector2, to: Vector2, solids: Array, area: Rect2) -> Array[Vector2]:
	var grown: Array[Rect2] = []
	for r: Rect2 in solids:
		grown.append(r.grow(CLEAR))
	var bounds: Rect2 = area.expand(from).expand(to)
	var start := Vector2i(((from - bounds.position) / CELL).round())
	var goal := Vector2i(((to - bounds.position) / CELL).round())
	var size := Vector2i((bounds.size / CELL).floor()) + Vector2i.ONE
	var came := {start: start}
	var open: Array[Vector2i] = [start]
	var head := 0
	while head < open.size() and not came.has(goal):
		var at: Vector2i = open[head]
		head += 1
		for step: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
				Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var next: Vector2i = at + step
			if came.has(next) or next.x < 0 or next.y < 0 or next.x > size.x or next.y > size.y:
				continue
			# a start inside a margin may walk out of it, never back in
			if next != goal and _blocked(bounds.position + Vector2(next) * CELL, grown) \
					and not _blocked(bounds.position + Vector2(at) * CELL, grown):
				continue
			came[next] = at
			open.append(next)
	var out: Array[Vector2] = [to]
	if not came.has(goal):
		return out
	var cells: Array[Vector2] = [to]
	var c: Vector2i = goal
	while c != start:
		c = came[c]
		cells.push_front(bounds.position + Vector2(c) * CELL if c != start else from)
	out.clear()
	var i := 0
	while i < cells.size() - 1:
		var j: int = cells.size() - 1
		while j > i + 1 and not _clear_line(cells[i], cells[j], grown):
			j -= 1
		out.append(cells[j])
		i = j
	return out


static func _blocked(p: Vector2, grown: Array[Rect2]) -> bool:
	for r in grown:
		if r.has_point(p):
			return true
	return false


static func _clear_line(a: Vector2, b: Vector2, grown: Array[Rect2]) -> bool:
	var n: int = ceili(a.distance_to(b) / (CELL * 0.5))
	for k in range(1, n):
		if _blocked(a.lerp(b, float(k) / float(n)), grown):
			return false
	return true
