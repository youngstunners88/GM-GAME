class_name Ep2TownSolids
extends RefCounted
## The town's fixed things as Lil Blunt's body meets them: porch posts, troughs, rails, tables, chairs, counters, stoves, wagons, piles.
## BOXES is generated from the drawn meshes by tools/ep2_shots/build_town_solids.sh; do not edit it by hand.

const CELL := 0.1
const TILE := 2.0
## How near his middle comes to a surface.
const BODY := 0.2
const DATA := preload("res://src/episode2/chamber/ep2_town_solids_data.gd")

static var _tiles: Dictionary = {}


## `p` moved out of every box it touches (ground plane, world metres).
static func push(p: Vector2) -> Vector2:
	if _tiles.is_empty():
		_index()
	for box: Rect2 in _tiles.get(Vector2i((p / TILE).floor()), []):
		var near: Vector2 = p.clamp(box.position, box.end)
		var off: Vector2 = p - near
		if off == Vector2.ZERO:                                 # his middle is inside: out by the nearest side
			var to_low: Vector2 = p - box.position
			var to_high: Vector2 = box.end - p
			var least: float = minf(minf(to_low.x, to_low.y), minf(to_high.x, to_high.y))
			if least == to_low.x: p.x = box.position.x - BODY
			elif least == to_high.x: p.x = box.end.x + BODY
			elif least == to_low.y: p.y = box.position.y - BODY
			else: p.y = box.end.y + BODY
		elif off.length_squared() < BODY * BODY:
			p = near + off.normalized() * BODY
	return p


## How far `p` is inside the body's room round the boxes (0 = clear of them all).
static func depth(p: Vector2) -> float:
	return p.distance_to(push(p))


static var _gone: Array[Rect2] = []


## The thing that stood on `ground` is broken: its boxes stop nobody.
static func take_out(ground: Rect2) -> void:
	if _gone.any(func(g: Rect2) -> bool: return g.is_equal_approx(ground)):
		return
	_gone.append(ground)
	if _tiles.is_empty():
		_index()
		return
	for tile in _tiles:
		var left: Array = []
		for box: Rect2 in _tiles[tile]: left.append_array(_less(box, ground.grow(0.06)))
		_tiles[tile] = left


## What is left of `box` round `hole`, in up to four boxes.
static func _less(box: Rect2, hole: Rect2) -> Array:
	var cut: Rect2 = box.intersection(hole)
	if not cut.has_area():
		return [box]
	return [Rect2(box.position, Vector2(box.size.x, cut.position.y - box.position.y)), Rect2(box.position.x, cut.end.y, box.size.x, box.end.y - cut.end.y),
		Rect2(box.position.x, cut.position.y, cut.position.x - box.position.x, cut.size.y), Rect2(cut.end.x, cut.position.y, box.end.x - cut.end.x, cut.size.y)] \
		.filter(func(r: Rect2) -> bool: return r.size.x > 0.02 and r.size.y > 0.02)


## Everything stands again.
static func put_back() -> void:
	_gone = []
	_tiles = {}


static func _index() -> void:
	var b: Array = DATA.BOXES
	for i in range(0, b.size(), 4):
		var box := Rect2(b[i] * CELL, b[i + 1] * CELL, b[i + 2] * CELL, b[i + 3] * CELL)
		var reach: Rect2 = box.grow(BODY + 0.05)
		for x in range(floori(reach.position.x / TILE), floori(reach.end.x / TILE) + 1):
			for z in range(floori(reach.position.y / TILE), floori(reach.end.y / TILE) + 1):
				var tile := Vector2i(x, z)
				if not _tiles.has(tile):
					_tiles[tile] = []
				_tiles[tile].append(box)
	if _tiles.is_empty():
		_tiles[Vector2i.MAX] = []
	var gone: Array[Rect2] = _gone
	_gone = []
	for ground in gone: take_out(ground)
