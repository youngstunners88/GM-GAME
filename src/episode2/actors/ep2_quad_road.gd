extends RefCounted
## The quad's road with animals on it: how far it may roll before its hull meets one, how long it waits, and the way round.
## Shared by the two rooms Inferno rides away in (the woods' drop-off and the town). A body is [Vector2, Vector2, radius]: a capsule on the ground.

const HALF := Vector2(1.0, 1.9)        # the quad's hull, half its width and length
const KEEP := 0.35                     # m between the hull and an animal it passes
const STAND_OFF := 1.6                 # m further back than that it stops for one in its road
const BRAKE := 6.0                     # m/s^2
const LOOK := 14.0                     # m of road it watches
const SAMPLE := 0.3
const TURN_PER_M := 0.45               # how much of a bend its hull has taken a metre on, at speed
const WAIT_S := 3.0                    # s it waits for an animal that stands; one on the move gets three times that
const MOVING_WAIT := 0.33
const MAX_ROUNDS := 3
const TRIES := 3                       # ways round weighed a frame, while it stands
const SIDE := [2.2, 2.8, 3.5, 4.4, 5.5]
const REJOIN := [4.5, 7.5, 11.0, 16.0]
const WAYS := 5 * 2 * 4 * 2 * 2

var waited: float = 0.0
var rounds: int = 0                    # times it went round one on this ride
var bent: Dictionary = {}              # {"pts", "s", "added"}: the new road, for the owner to take
var stuck: bool = false                # no way round, or too many of them: the owner decides
var _last: Array = []
var _try: int = 0


func reset() -> void:
	waited = 0.0
	rounds = 0
	bent = {}
	stuck = false
	_last = []
	_try = 0


## Metres it may roll this frame (INF = open road). `fits` (Vector3 at, float yaw) -> bool: clear ground for the hull off the road.
func look(delta: float, pts: Array, s: float, yaw: float, bodies: Array, fits: Callable) -> float:
	bent = {}
	stuck = false
	var hit: Array = room(pts, s, yaw, bodies)
	if hit.is_empty():
		waited = 0.0
		_last = []
		_try = 0
		return INF
	var free: float = maxf(0.0, float(hit[0]) - STAND_OFF)
	if free > 0.3:
		return free
	var still: bool = not _last.is_empty() and (_last[0] as Vector2).distance_to(hit[1][0]) < 0.001
	_last = hit[1]
	waited += delta * (1.0 if still else MOVING_WAIT)
	if waited < WAIT_S:
		return 0.0
	for i in TRIES:
		if _try >= WAYS or rounds >= MAX_ROUNDS:
			stuck = true
			rounds = 0
			break
		bent = way_round(_try, pts, s, yaw, bodies, s + float(hit[0]), hit[1], fits)
		_try += 1
		if not bent.is_empty():
			rounds += 1
			break
	if stuck or not bent.is_empty():
		waited = 0.0
		_try = 0
	return 0.0


## Speed after `delta`, easing off in time to stand within `free` metres.
static func pace(speed: float, want: float, accel: float, free: float, delta: float) -> float:
	if free == INF:
		return move_toward(speed, want, accel * delta)
	var most: float = sqrt(2.0 * BRAKE * maxf(0.0, free))
	return minf(move_toward(speed, want, accel * delta), most)


## [position, heading, index of the point behind] at `s` metres along `pts`.
static func pose(pts: Array, s: float) -> Array:
	var i: int = 0
	var acc: float = 0.0
	while i < pts.size() - 2 and acc + (pts[i] as Vector3).distance_to(pts[i + 1]) <= s + 0.0005:
		acc += (pts[i] as Vector3).distance_to(pts[i + 1])
		i += 1
	var a: Vector3 = pts[i]
	var b: Vector3 = pts[i + 1]
	return [a.lerp(b, clampf((s - acc) / maxf(a.distance_to(b), 0.01), 0.0, 1.0)), atan2(b.x - a.x, b.z - a.z), i]


static func length(pts: Array) -> float:
	var out: float = 0.0
	for i in pts.size() - 1:
		out += (pts[i] as Vector3).distance_to(pts[i + 1])
	return out


## Metres from the hull at `at` turned `yaw` to a body's skin (negative once they overlap).
static func gap(at: Vector3, yaw: float, body: Array) -> float:
	var f := Vector2(sin(yaw), cos(yaw))
	var side := Vector2(f.y, -f.x)
	var o := Vector2(at.x, at.z)
	var a := Vector2(((body[0] as Vector2) - o).dot(side), ((body[0] as Vector2) - o).dot(f))
	var b := Vector2(((body[1] as Vector2) - o).dot(side), ((body[1] as Vector2) - o).dot(f))
	var best: float = minf(a.distance_to(a.clamp(-HALF, HALF)), b.distance_to(b.clamp(-HALF, HALF)))
	var corners: Array = [-HALF, Vector2(HALF.x, -HALF.y), HALF, Vector2(-HALF.x, HALF.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(a, b, corners[i], corners[(i + 1) % 4]) != null:
			best = 0.0
		best = minf(best, (corners[i] as Vector2).distance_to(Geometry2D.get_closest_point_to_segment(corners[i], a, b)))
	return best - float(body[2])


## [metres of road before the hull comes within `keep` of a body, that body], or [] when the next `reach` metres are open.
## Moving off from one it already stands close to is always allowed.
static func room(pts: Array, s: float, yaw: float, bodies: Array, reach: float = LOOK, keep: float = KEEP) -> Array:
	if pts.size() < 2:
		return []
	var near: Array = []
	var now: Array = []
	var here: Vector3 = pose(pts, s)[0]
	for b in bodies:
		var g: float = gap(here, yaw, b)
		if g < reach + HALF.y:
			near.append(b)
			now.append(g)
	if near.is_empty():
		return []
	var left: float = length(pts) - s
	var turned: float = yaw
	var d: float = 0.0
	while d < minf(reach, left):
		d = minf(d + SAMPLE, left)
		var p: Array = pose(pts, s + d)
		turned = lerp_angle(turned, p[1], TURN_PER_M * SAMPLE)
		var o := Vector2((p[0] as Vector3).x, (p[0] as Vector3).z)
		for i in near.size():
			if Geometry2D.get_closest_point_to_segment(o, near[i][0], near[i][1]).distance_to(o) > HALF.length() + keep + float(near[i][2]):
				continue
			for y in [turned, lerp_angle(turned, p[1], 0.5), p[1]]:
				var g: float = gap(p[0], y, near[i])
				if g < keep and g < float(now[i]) - 0.01:
					return [maxf(0.0, d - SAMPLE), near[i]]
	return []


## One way round `body`, number `k` of `WAYS`: out to one side of it, past it and back onto the road; {} when that one is not clear.
## Points already passed stay in `pts`.
static func way_round(k: int, pts: Array, s: float, yaw: float, bodies: Array, hit_s: float, body: Array, fits: Callable) -> Dictionary:
	var by_bend: bool = k % 2 == 1                      # straight by one point, where a bend is near; else along its flank
	k /= 2
	var back: float = REJOIN[k % REJOIN.size()]
	k /= REJOIN.size()
	var hand: float = 1.0 if k % 2 == 0 else -1.0
	k /= 2
	var off: float = SIDE[k % SIDE.size()]
	var at: Array = pose(pts, s)
	var total: float = length(pts)
	var again: float = minf(hit_s + HALF.y + back, total)
	var join: Array = pose(pts, again)
	var heading: float = pose(pts, minf(hit_s + HALF.y, total))[1] if k < SIDE.size() else float(join[1])
	var f := Vector3(sin(heading), 0.0, cos(heading))
	var mid: Vector2 = ((body[0] as Vector2) + (body[1] as Vector2)) * 0.5
	var out: Vector3 = Vector3(mid.x, (at[0] as Vector3).y, mid.y) + Vector3(f.z, 0.0, -f.x) * (off * hand)
	var added: Array = [at[0], out] if by_bend else [at[0], out - f * 1.2, out + f * 2.2]
	var rest: Array = pts.slice(int(join[2]) + 1)
	var ends: bool = again >= total - 0.5
	if not ends:
		added.append(join[0])
	var passed: Array = pts.slice(0, int(at[2]) + 1)
	var road: Array = passed + added + rest
	var start: float = length(passed + [at[0]])
	var way: float = length(added + (rest.slice(0, 1) if ends else [])) + 3.0
	if _clear(road, start, yaw, way, fits) and room(road, start, yaw, bodies, way, KEEP + 0.1).is_empty():
		return {"pts": road, "s": start, "added": added}
	return {}


static func _clear(road: Array, s: float, yaw: float, way: float, fits: Callable) -> bool:
	var turned: float = yaw
	var d: float = 0.5
	var left: float = minf(way, length(road) - s)
	while d < left:
		var p: Array = pose(road, s + d)
		turned = lerp_angle(turned, p[1], TURN_PER_M * 0.5)
		if not fits.call(p[0], turned):
			return false
		d += 0.5
	return true


## The `fits` test for a room: nothing of its walls, props, fixed things or `people` (Vector3) under the hull, near `here`.
## `drawn`: the town kit is in, so Ep2TownSolids holds its things.
static func open_ground(here: Vector3, walls: Array, props: Array, people: Array, drawn: bool) -> Callable:
	var tiles: Dictionary = {}
	var from := Vector2(here.x, here.z)
	for w in walls:
		_lay(tiles, from, [w[0], w[1], 0.1])
	for p in props:
		if p.size() > 2 and drawn:
			continue                            # a berth round a drawn thing: Ep2TownSolids has the thing itself
		_lay(tiles, from, [p[0], p[0], float(p[1])])
	for q: Vector3 in people:
		if absf(q.y - here.y) < 2.0:
			_lay(tiles, from, [Vector2(q.x, q.z), Vector2(q.x, q.z), 0.4])
	return func(at: Vector3, yaw: float) -> bool:
		var o := Vector2(at.x, at.z)
		for b in tiles.get(Vector2i((o / TILE).floor()), []):
			if gap(at, yaw, b) < 0.1:
				return false
		var f := Vector2(sin(yaw), cos(yaw))
		for x in [-HALF.x, 0.0, HALF.x]:
			for z in [-HALF.y, 0.0, HALF.y]:
				if Ep2TownSolids.depth(o + Vector2(f.y, -f.x) * float(x) + f * float(z)) > 0.0:
					return false
		return true


const TILE := 4.0
const NEAR := 30.0

static func _lay(tiles: Dictionary, from: Vector2, b: Array) -> void:
	if Geometry2D.get_closest_point_to_segment(from, b[0], b[1]).distance_to(from) > NEAR:
		return
	var box := Rect2(b[0], Vector2.ZERO).expand(b[1]).grow(HALF.length() + 0.1 + float(b[2])).intersection(Rect2(from, Vector2.ZERO).grow(NEAR))
	var low := Vector2i((box.position / TILE).floor())
	var high := Vector2i((box.end / TILE).floor())
	for x in range(low.x, high.x + 1):
		for z in range(low.y, high.y + 1):
			tiles.get_or_add(Vector2i(x, z), []).append(b)
