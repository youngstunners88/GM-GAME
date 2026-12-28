extends Node
## New Fixes C7 (founder 2026-11-29: "The auction shouldn't all of a sudden appear. Also it is not in the same direction as stated on the
## map"; 2026-12-02: "the map is right, fix the world", option (a): the road forks off the lake trail as the map draws it, and fix the
## town -> lake bearing too).
##   * the world agrees with the region map within a few degrees: Dude's -> lake, town -> lake, the fork -> the hall, lake -> hall,
##     town -> hall (before: Dude's -> lake 40 deg vs the map's 88, lake -> hall 269 vs 198);
##   * the auction road starts AT the trail's fork, on the branch the trail and the town draw;
##   * the fork hands him to the auction only once the lake has sent him on; before that he may turn off and meets the claim men
##     (ep2_one_world_ride_test). It widens on the branch's side only there, and takes him only off the trail's lane;
##   * the lake no longer hands him onto a road (none leaves it) and its terrain has no cut for one;
##   * the grounds are marked from far off: two smoke plumes, four pennant poles, two lamp globes, drawn in the road room (the trail shows
##     them from the fork: LakeTrailChamber.preview_road).
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const TRAIL := preload("res://src/episode2/chamber/lake_trail.tscn")
## The committed region map (src/episode2/ui/region_map.png, full-resolution pixels; north is up, y grows south).
const MAP_DUDE := Vector2(371, 413)
const MAP_LAKE := Vector2(1193, 383)
const MAP_FORK := Vector2(591, 344)
const MAP_HALL := Vector2(1060, 787)
const MAP_TOWN := Vector2(371, 667)
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


static func map_bearing(a: Vector2, b: Vector2) -> float:
	return fposmod(rad_to_deg(atan2(b.x - a.x, -(b.y - a.y))), 360.0)


static func world_bearing(a: Vector3, b: Vector3) -> float:
	return fposmod(rad_to_deg(atan2(b.x - a.x, -(b.z - a.z))), 360.0)


func _bearing_check(label: String, world: float, map: float, tol: float) -> void:
	var off: float = absf(angle_difference(deg_to_rad(world), deg_to_rad(map)))
	check("%s matches the map within %d deg" % [label, int(tol)], rad_to_deg(off) <= tol, "world %.0f, map %.0f" % [world, map])


func _ready() -> void:
	print("-- EP2 AUCTION FORK + MAP BEARINGS (C7)")
	var o: Vector3 = Ep2LakeRoad.ORIGIN
	var last: Vector2 = Ep2LakeRoad.POINTS[Ep2LakeRoad.POINTS.size() - 1]
	var lake: Vector3 = o + Vector3(last.x, 0.0, last.y)
	var fork: Vector3 = o + Ep2LakeRoad.fork_point()
	var fwd := Vector3(sin(AuctionRoadChamber.ROAD_YAW), 0.0, cos(AuctionRoadChamber.ROAD_YAW))
	var hall: Vector3 = fork + fwd * AuctionRoadChamber.PORCH_S
	var town := Vector3(0.0, 0.0, 1440.0)
	_bearing_check("Dude's -> Logan's Lake", world_bearing(o, lake), map_bearing(MAP_DUDE, MAP_LAKE), 5.0)
	_bearing_check("town -> Logan's Lake", world_bearing(town, lake), map_bearing(MAP_TOWN, MAP_LAKE), 8.0)
	_bearing_check("the fork -> the auction hall", world_bearing(fork, hall), map_bearing(MAP_FORK, MAP_HALL), 3.0)
	_bearing_check("Logan's Lake -> the auction hall", world_bearing(lake, hall), map_bearing(MAP_LAKE, MAP_HALL), 10.0)
	_bearing_check("town -> the auction hall", world_bearing(town, hall), map_bearing(MAP_TOWN, MAP_HALL), 8.0)
	var frac: float = Ep2LakeRoad.FORK_S / _trail_length()
	var map_frac: float = MAP_DUDE.distance_to(MAP_FORK) / (MAP_DUDE.distance_to(MAP_FORK) + MAP_FORK.distance_to(Vector2(807, 287)) + Vector2(807, 287).distance_to(MAP_LAKE))
	check("the fork sits where the map puts it along the trail (within 0.1 of the way)", absf(frac - map_frac) < 0.1, "%.2f vs map %.2f" % [frac, map_frac])
	# the road room starts at the fork, on the drawn branch
	check("the auction road's s = 0 is the trail's fork point (shared axes, a translation only)",
		AuctionRoadChamber.from_trail(Ep2LakeRoad.fork_point()).length() < 0.01 and absf(AuctionRoadChamber.ROAD_YAW - Ep2LakeRoad.FORK_YAW) < 0.0001)
	var bp: PackedVector3Array = Ep2LakeRoad.branch_points()
	check("the trail and the town draw the branch from the fork along the road's own line", bp.size() > 20 and bp[0].distance_to(Ep2LakeRoad.fork_point()) < 0.01
		and absf((bp[bp.size() - 1] - bp[0]).normalized().dot(fwd) - 1.0) < 0.001)
	# the lake: no road leaves it any more
	check("the lake's terrain has no cut for a road (the auction road forks off the trail)", Ep2LakeLandform.road_cut(LogansLakeChamber.AUCTION_SIGN.x + 6.0, LogansLakeChamber.AUCTION_SIGN.z - 6.0) == 0.0)
	await _fork_mechanics()
	await _far_markers()
	print("EP2_AUCTION_FORK: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _trail_length() -> float:
	var pts: PackedVector3Array = Ep2LakeRoad.smooth(Ep2LakeRoad.POINTS, 1.5)
	var l: float = 0.0
	for i in range(1, pts.size()):
		l += pts[i].distance_to(pts[i - 1])
	return l


func _fork_mechanics() -> void:
	var trail: Node = TRAIL.instantiate()
	add_child(trail)
	trail.set_physics_process(false)
	trail.setup(0, [], 0)
	trail.set_process(false)
	await get_tree().process_frame
	trail._in_departure_area = false
	trail._place_at_distance(Ep2LakeRoad.FORK_S)
	trail.auction_fork_open = false
	trail._lane = trail._fork_side() * (LakeTrailChamber.FORK_TAKE + 0.5)
	check("before the lake sends him on, the fork does not hand him to the auction", not trail.on_auction_fork())
	trail._lane = 0.0
	trail.auction_fork_open = true
	var side: float = trail._fork_side()
	var open: Array = trail._lane_bounds()
	var wide: float = float(open[1]) if side > 0.0 else -float(open[0])
	var other: float = -float(open[0]) if side > 0.0 else float(open[1])
	check("open, the lane widens onto the branch on the branch's side only", wide >= LakeTrailChamber.FORK_LANE - 0.01 and other <= LakeTrailChamber.LANE_LIMIT + 0.01,
		"%s (side %+.0f)" % [str(open), side])
	trail._lane = side * 2.0
	var on_lane: bool = trail.on_auction_fork()
	trail._lane = side * (LakeTrailChamber.FORK_TAKE + 0.5)
	var on_branch: bool = trail.on_auction_fork()
	trail._place_at_distance(Ep2LakeRoad.FORK_S + 40.0)
	trail._lane = side * (LakeTrailChamber.FORK_TAKE + 0.5)
	var away: bool = trail.on_auction_fork()
	check("it takes him only off the lane at the fork (not on the trail's lane, not 40 m past it)", on_branch and not on_lane and not away,
		"branch %s lane %s past %s" % [on_branch, on_lane, away])
	var h: Dictionary = trail.get_handoff()
	check("the hand-over carries where he is and how he rides (the road places him exactly there)", h.has("trail_from") and h.has("road_mounted"))
	trail.queue_free()


func _far_markers() -> void:
	var road: Node = ROAD.instantiate()
	add_child(road)
	road.set_physics_process(false)
	road.setup(0, [], 0)
	road.set_process(false)
	await get_tree().process_frame
	var smoke: int = road.find_children("FarSmoke?", "", true, false).size()
	var flags: int = road.find_children("*FarFlag*", "", true, false).size()
	var lamps: int = road.find_children("*FarLamp*", "", true, false).size()
	check("the grounds are marked from far off: two smoke columns, four pennants, two gate lamps", smoke == 2 and flags == 4 and lamps == 2,
		"smoke %d flags %d lamps %d" % [smoke, flags, lamps])
	var cam: Camera3D = road.get_camera() if road.has_method("get_camera") else null
	var far: float = cam.far if cam != null else 4000.0
	check("...and the camera reaches the hall from the fork (%.0f m ahead)" % AuctionRoadChamber.PORCH_S, far > AuctionRoadChamber.PORCH_S + 60.0, "far %.0f" % far)
	road.queue_free()
