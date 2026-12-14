class_name Ep2LakeLandform
extends RefCounted
const CENTER_X := 51.0
const RADIUS_X := 54.0
const RADIUS_Z := 45.0
## Shared metre-scale shoreline and walking-height contract. Terrain, reflection
## tree roots, bank dressing and navigation sample the same continuous surface.
static func path_height(z: float) -> float:
	return clampf((z - 33.0) / 28.0, 0.0, 1.0) * 6.0

static func rim_radius(angle: float) -> float:
	return 1.0 + 0.038 * sin(angle * 3.0 + 0.4) + 0.020 * sin(angle * 7.0 - 0.6)

static func lake_radius(x: float, z: float) -> float:
	var p := Vector2((x - CENTER_X) / RADIUS_X, (z - 20.0) / RADIUS_Z)
	return p.length() / rim_radius(atan2(p.y, p.x))

static func flow_center(z: float) -> float:
	return 24.0 + 3.0 * sin(maxf(0.0, z - 51.0) * 0.05)

static func flow_width(z: float) -> float:
	return 4.1 + 0.5 * sin(z * 0.09)

## THE AUCTION ROAD'S CUT (founder 2026-11-22: "I dont understand why we are teleporting to the fucking auction road"). The road to the
## auction leaves the lake at its signpost and runs south-east, away from the water, through a flat open cut in the lake's own terrain:
## the same ground the road room stands on (AuctionRoadChamber.lake_xform() maps this frame onto the road's), so riding out is one world.
const ROAD_FROM := Vector3(-3.0, 0.0, -9.0)        # = LogansLakeChamber.AUCTION_SIGN: the road starts at the signpost
const ROAD_YAW := PI * 0.75                       # south-east (yaw 0 = +Z): away from the water, the trail mouth and Logan's cabin
const ROAD_FLAT := 26.0                           # flat either side of the road (the road room lets him roam 24 m off it)
const ROAD_BANK := 12.0                           # the cut's banks back up to the lake's own hills

## (along, across) the auction road from its signpost, in metres.
static func road_frame(x: float, z: float) -> Vector2:
	var rel := Vector2(x - ROAD_FROM.x, z - ROAD_FROM.z)
	return Vector2(rel.dot(Vector2(sin(ROAD_YAW), cos(ROAD_YAW))), rel.dot(Vector2(cos(ROAD_YAW), -sin(ROAD_YAW))))

## 1 on the cut's flat ground, 0 off it: never behind the signpost, never the water or its bank.
## New Fixes C7 (founder 2026-12-02): the auction road no longer leaves the lake (it forks off the trail, Ep2LakeRoad.FORK_S), so the lake's
## own terrain has no cut for it: the hills and the woods close over where it ran. ROAD_CUT_ON keeps the old cut one switch away.
const ROAD_CUT_ON := false

static func road_cut(x: float, z: float) -> float:
	if not ROAD_CUT_ON:
		return 0.0
	var f: Vector2 = road_frame(x, z)
	if f.x < -8.0:
		return 0.0
	return (1.0 - smoothstep(ROAD_FLAT, ROAD_FLAT + ROAD_BANK, absf(f.y))) * smoothstep(-8.0, 0.0, f.x) * smoothstep(1.0, 1.12, lake_radius(x, z))

## THE TRAIL'S CUT (F9, FIX THE SHIT 1, founder 2026-12-06: "the player is actually going through mountains to get there"). The lake's
## own walking corridor (x -14..-0.5) runs straight south from the trail mouth, but the trail that leaves it bends west: from about 45 m out
## it ran 0.2-0.8 m UNDER this ground with 1.5-2 m banks either side - a trench through the hill in the copy of the lake the trail and the
## auction road carry (LakeTrailChamber.preview_lake). The ground now opens along the trail's real centre line (Ep2LakeRoad.route_in_lake):
## flat for TRAIL_CUT_HALF either side, back up to the hill over TRAIL_CUT_BANK. North of the mouth nothing changes.
const TRAIL_CUT_HALF := 5.0
const TRAIL_CUT_BANK := 10.0
const TRAIL_CUT_FROM_Z := -12.0                 # the trail mouth (LogansLakeChamber.SPAWN.z = -13): the cut is only south of it
static var _trail_cx: PackedFloat32Array = PackedFloat32Array()
const _CUT_Z0 := -140.0

## The trail's centre x at z (lake frame), one entry per metre from _CUT_Z0 to the mouth.
static func trail_centre_x(z: float) -> float:
	if _trail_cx.is_empty():
		var route: PackedVector3Array = Ep2LakeRoad.route_in_lake(_CUT_Z0 - 2.0)
		_trail_cx.resize(int(TRAIL_CUT_FROM_Z - _CUT_Z0) + 2)
		for i in _trail_cx.size():
			var zz: float = _CUT_Z0 + float(i)
			var cx: float = route[0].x if route.size() > 0 else -8.0
			for j in range(1, route.size()):
				var a: Vector3 = route[j - 1]
				var b: Vector3 = route[j]
				if (zz <= a.z and zz >= b.z) or (zz >= a.z and zz <= b.z):
					cx = lerpf(a.x, b.x, (zz - a.z) / (b.z - a.z) if absf(b.z - a.z) > 0.0001 else 0.0)
					break
			_trail_cx[i] = cx
	var f: float = clampf(z - _CUT_Z0, 0.0, float(_trail_cx.size() - 1))
	var i0: int = int(floorf(f))
	var i1: int = mini(i0 + 1, _trail_cx.size() - 1)
	return lerpf(_trail_cx[i0], _trail_cx[i1], f - float(i0))

## J13: the trail's centre x for z = TRAIL_CX_Z0 .. TRAIL_CX_Z0 + TRAIL_CX_N - 1 (one per metre, lake frame), for lake_ground.gdshader:
## the lake's drawn path south of its mouth follows the trail he rides, not a straight line off into the grass.
const TRAIL_CX_Z0 := -140.0
const TRAIL_CX_N := 130
static func trail_cx_table() -> PackedFloat32Array:
	var t := PackedFloat32Array()
	t.resize(TRAIL_CX_N)
	for i in TRAIL_CX_N:
		t[i] = trail_centre_x(TRAIL_CX_Z0 + float(i))
	return t

## 1 on the trail's flat, 0 off its banks (and anywhere north of the mouth).
static func trail_cut(x: float, z: float) -> float:
	if z > TRAIL_CUT_FROM_Z:
		return 0.0
	var d: float = absf(x - trail_centre_x(z))
	return (1.0 - smoothstep(TRAIL_CUT_HALF, TRAIL_CUT_HALF + TRAIL_CUT_BANK, d)) * smoothstep(TRAIL_CUT_FROM_Z, TRAIL_CUT_FROM_Z - 2.5, z)

static func cabin_clearance(x: float, z: float) -> bool:
	return x > -31.0 and x < -12.0 and z > 3.0 and z < 23.0

static func terrain_height(x: float, z: float) -> float:
	var base: float = _natural_height(x, z)
	if x >= -14.0: return base
	var wx: float = 1.0 - smoothstep(6.0, 9.0, absf(x + 22.0))
	# north of Logan's cabin the pad carries the neighbour wing (Ep2LoganCabin.NEIGHBOR_BODY, to z 22.2)
	var wz: float = 1.0 - (smoothstep(9.6, 12.0, z - 13.0) if z > 13.0 else smoothstep(6.0, 9.0, 13.0 - z))
	return lerpf(base, 1.0, wx * wz)

static func drawn_height(x: float, z: float) -> float:
	# Match the actual2m triangle grid, not an unrelated smooth height oracle.
	var gx: float = floorf((x + 130.0) / 2.0) * 2.0 - 130.0
	var gz: float = floorf((z + 100.0) / 2.0) * 2.0 - 100.0
	var u: float = (x - gx) * .5
	var v: float = (z - gz) * .5
	var a: float = terrain_height(gx, gz)
	var b: float = terrain_height(gx + 2.0, gz)
	var c: float = terrain_height(gx, gz + 2.0)
	if u + v <= 1.0: return a + (b - a) * u + (c - a) * v
	var d: float = terrain_height(gx + 2.0, gz + 2.0)
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)

static func _natural_height(x: float, z: float) -> float:
	# Keep the existing walkable corridor and all its story marks intact.
	if x > -14.0 and x < -0.5 and z > -150.0 and z < 68.0:
		return path_height(z)
	var cut: float = maxf(road_cut(x, z), trail_cut(x, z))
	if cut > 0.0:
		return lerpf(_hills(x, z), 0.0, cut)
	return _hills(x, z)

static func _hills(x: float, z: float) -> float:
	var r: float = lake_radius(x, z)
	var shore: float = -2.25 + smoothstep(0.77, 1.11, r) * 2.72
	var outside: float = maxf(0.0, r - 1.1)
	var terrain: float = shore + pow(outside, 1.45) * 2.0
	terrain += outside * (0.8 * sin(x * 0.085) * cos(z * 0.10) + 0.5 * sin(z * 0.18 + x * 0.04))
	# Layered ridges enclose the water beyond the wooded shore, not a flat rim.
	var ridge: float = maxf(0.0, absf(x - CENTER_X) - 82.0) * 0.23
	ridge += maxf(0.0, z - 77.0) * 0.095
	terrain += ridge * (0.75 + 0.25 * sin(x * 0.11 + z * 0.04))
	if z > 46.0:
		var d: float = absf(x - flow_center(z))
		var bank: float = -1.9 + smoothstep(flow_width(z) * 0.52, flow_width(z) + 3.0, d) * 2.65
		var channel_blend: float = 1.0 - smoothstep(flow_width(z) + 3.0, flow_width(z) + 12.0, d)
		terrain = lerpf(terrain, minf(terrain, bank), smoothstep(46.0, 54.0, z) * channel_blend)
	# A continuous hillside supports the existing six-metre overlook trail.
	if z > 30.0 and x > -28.0 and x < 8.0:
		var blend: float = 1.0 - smoothstep(3.0, 18.0, absf(x + 8.0))
		terrain = lerpf(terrain, maxf(terrain, path_height(z) - 0.15), blend)
	return terrain*smoothstep(-100.0,-25.0,z)
