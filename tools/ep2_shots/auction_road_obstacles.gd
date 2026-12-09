extends Node
## F9 (FIX THE SHIT 1, founder 2026-12-06: "the player is actually going through mountains to get there").
## Builds the auction road room EXACTLY as the session hands it over (the lake trail's visuals adopted at the fork, or Logan's Lake's
## after Day 88) and dumps the footprint of every mesh in the road's world, in the ROAD FRAME (s = metres along the road from the fork,
## d = metres to its right), with its height, as JSON. tools/ep2_map/f9_road_audit.py measures and draws it.
##
## The 2026-12-07 probe only sampled the terrain heightfield and concluded "the road never dips below the ground". That misses every
## SEPARATE mesh standing on the road: desert scatter, mesas, rocks, the lake's hills seen from the road frame. This dumps all of them.
##
##   .godot-cache/Godot_v4.3-stable_linux.x86_64 --headless --path . res://tools/ep2_shots/auction_road_obstacles.tscn -- \
##       route=trail|lake|both out=.farm/f9/obstacles.json
## Every MultiMesh instance is its own record (a mesa is one instance of DesertRocks' "Mesas" MultiMesh). Records whose footprint lies wholly
## beyond MAX_D of the road or past MAX_S are dropped; flat ground planes (height span < FLAT_H) are kept but flagged "flat".

const MAX_S := 520.0                  # PORCH_S is 395: a little past the hall
const MIN_S := -60.0
const MAX_D := 160.0                  # what a rider sees either side; CORRIDOR (where he may roam) is 24
const RIDE_MARGIN := 30.0             # meshes this close to the trail ridden before the fork are kept too
const FLAT_H := 0.6
const HORIZON_H := 12.0               # anything this tall is kept wherever it stands

var _out := ".farm/f9/obstacles.json"
var _route := "both"
var _records: Array = []
var _trees: Array = []
var _ride: Array = []                 # the trail ridden before the fork, road frame (route "trail")


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("route="): _route = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_out.get_base_dir())
	var result := {"road": {}, "routes": {}}
	for route in (["trail", "lake"] if _route == "both" else [_route]):
		var road: AuctionRoadChamber = load("res://src/episode2/chamber/auction_road.tscn").instantiate() as AuctionRoadChamber
		add_child(road)
		road.set_physics_process(false)
		road.setup(0, [], 0)
		road.set_process(false)
		var lender: Node = null
		if route == "trail":
			lender = load("res://src/episode2/chamber/lake_trail.tscn").instantiate()
			add_child(lender)
			lender.set_physics_process(false)
			lender.setup(0, [], 0)
			lender.set_process(false)
			await _lake_preview(lender)
		else:
			lender = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
			lender.set("handoff", {"after_day88": true})
			add_child(lender)
			lender.set_physics_process(false)
			lender.setup(0, [], 0)
			lender.set_process(false)
		await get_tree().process_frame
		# setup() builds the whole room synchronously (_ensure_room), as auction_fork_shot relies on
		if route == "trail": road.adopt_trail(lender)
		else: road.adopt_lake(lender)
		await get_tree().process_frame
		_records = []
		_trees = []
		_ride = _ride_before_fork(road, route, lender)
		_walk(road, road)
		result["road"] = {"yaw": AuctionRoadChamber.ROAD_YAW, "half": AuctionRoadChamber.ROAD_HALF, "corridor": AuctionRoadChamber.CORRIDOR,
			"start_s": AuctionRoadChamber.START_S, "claim_s": AuctionRoadChamber.CLAIM_S, "spook_s": AuctionRoadChamber.SPOOK_S,
			"arrive_s": AuctionRoadChamber.ARRIVE_S, "porch_s": AuctionRoadChamber.PORCH_S,
			"fork_drawn": Ep2LakeRoad.FORK_DRAWN}
		result["routes"][route] = {"meshes": _records, "lod": _trees, "terrain": _terrain_profile(road, route, lender),
			"ride": _ride}
		print("F9_OBSTACLES route=%s meshes=%d lod_nodes=%d" % [route, _records.size(), _trees.size()])
		road.return_lake()
		road.queue_free()
		lender.queue_free()
		await get_tree().process_frame
	var f := FileAccess.open(_out, FileAccess.WRITE)
	f.store_string(JSON.stringify(result))
	f.close()
	print("F9_OBSTACLES_DONE ", _out)
	get_tree().quit()


func _road_frame(road: AuctionRoadChamber, p: Vector3) -> Vector2:
	var fw: Vector3 = road.get("_forward")
	var rt: Vector3 = road.get("_right")
	return Vector2(p.dot(fw), p.dot(rt))


func _footprint(road: AuctionRoadChamber, xf: Transform3D, aabb: AABB) -> Dictionary:
	var smin := INF
	var smax := -INF
	var dmin := INF
	var dmax := -INF
	var ymin := INF
	var ymax := -INF
	for i in 8:
		var c: Vector3 = xf * aabb.get_endpoint(i)
		var q := _road_frame(road, c)
		smin = minf(smin, q.x); smax = maxf(smax, q.x)
		dmin = minf(dmin, q.y); dmax = maxf(dmax, q.y)
		ymin = minf(ymin, c.y); ymax = maxf(ymax, c.y)
	return {"s0": smin, "s1": smax, "d0": dmin, "d1": dmax, "y0": ymin, "y1": ymax}


func _keep(fp: Dictionary) -> bool:
	if float(fp["y1"]) - float(fp["y0"]) >= HORIZON_H:
		return true                       # mountains and mesas: kept at any distance (the road may point straight at one)
	if float(fp["s1"]) >= MIN_S and float(fp["s0"]) <= MAX_S and float(fp["d1"]) >= -MAX_D and float(fp["d0"]) <= MAX_D:
		return true
	for q in _ride:                       # beside the trail he rode to get to the fork
		if float(q[0]) >= float(fp["s0"]) - RIDE_MARGIN and float(q[0]) <= float(fp["s1"]) + RIDE_MARGIN \
				and float(q[1]) >= float(fp["d0"]) - RIDE_MARGIN and float(q[1]) <= float(fp["d1"]) + RIDE_MARGIN:
			return true
	return false


func _visible_in_tree(n: Node) -> bool:
	var p: Node = n
	while p != null:
		if p is Node3D and not (p as Node3D).visible: return false
		p = p.get_parent()
	return true


func _walk(road: AuctionRoadChamber, n: Node) -> void:
	for c in n.get_children():
		_walk(road, c)
	if not (n is GeometryInstance3D) or not _visible_in_tree(n):
		return
	var gi := n as GeometryInstance3D
	var path := str(road.get_path_to(n))
	if gi.visibility_range_end > 0.0 or gi.visibility_range_begin > 0.0:
		var g := _footprint(road, gi.global_transform, gi.get_aabb())
		if _keep(g):
			_trees.append({"path": path, "begin": gi.visibility_range_begin, "end": gi.visibility_range_end,
				"begin_margin": gi.visibility_range_begin_margin, "end_margin": gi.visibility_range_end_margin,
				"fade": gi.visibility_range_fade_mode, "s": (float(g["s0"]) + float(g["s1"])) * 0.5, "d": (float(g["d0"]) + float(g["d1"])) * 0.5})
	if n is MultiMeshInstance3D:
		var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null: return
		var maabb: AABB = mm.mesh.get_aabb()
		var count: int = mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count
		for i in count:
			var fp := _footprint(road, gi.global_transform * mm.get_instance_transform(i), maabb)
			if not _keep(fp): continue
			fp["path"] = path
			fp["i"] = i
			fp["kind"] = "multimesh"
			fp["flat"] = float(fp["y1"]) - float(fp["y0"]) < FLAT_H
			_records.append(fp)
	elif n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
		var fp := _footprint(road, gi.global_transform, (n as MeshInstance3D).mesh.get_aabb())
		if not _keep(fp): return
		fp["path"] = path
		fp["kind"] = "mesh"
		fp["flat"] = float(fp["y1"]) - float(fp["y0"]) < FLAT_H
		_records.append(fp)


## The lent room's own ground, sampled on a grid in the ROAD frame: [s, d, height] where the lent terrain mesh exists. The road itself is
## flat at y ~0.02 (AuctionRoad strip), so height > 0.3 on |d| <= ROAD_HALF means the road is buried, and height on the corridor's edges is
## the "mountain" a rider sees either side. The lake's ShoreAndMountain mesh is Ep2LakeLandform.drawn_height over x -130..170, z -100..210.
const T_STEP := 2.0
func _terrain_profile(road: AuctionRoadChamber, route: String, lender: Node) -> Array:
	var out: Array = []
	var to_lent: Transform3D
	if route == "lake":
		to_lent = AuctionRoadChamber.lake_xform().affine_inverse()
	else:
		return out          # the lake trail draws no heightfield (a flat desert floor + scatter): its obstacles are all in "meshes"
	var s: float = MIN_S
	while s <= MAX_S:
		var d: float = -60.0
		while d <= 60.0:
			var l: Vector3 = to_lent * road.at(s, d)
			if l.x >= -130.0 and l.x <= 168.0 and l.z >= -100.0 and l.z <= 208.0:
				out.append([s, d, snappedf(Ep2LakeLandform.drawn_height(l.x, l.z), 0.01)])
			d += T_STEP
		s += T_STEP
	return out


## The ride BEFORE the road room, in the road frame: the lake trail's own centre line from the departure yard to the fork (route
## "trail"), so the audit checks the whole way to the grounds, not only the 395 m from the fork. The founder said "going through
## mountains to get there": that may be the trail, not the branch. [[s, d], ...] every ~4 m.
func _ride_before_fork(road: AuctionRoadChamber, route: String, lender: Node) -> Array:
	var out: Array = []
	if route != "trail": return out
	var pts = lender.get("_route_pts")
	if pts == null: return out
	var to_road: Transform3D = AuctionRoadChamber.trail_xform()
	var last := Vector3(INF, 0, INF)
	for p in pts:
		var q: Vector3 = to_road * (p as Vector3)
		if q.distance_to(last) < 4.0: continue
		last = q
		var f := _road_frame(road, q)
		# the copied lake's ground under this trail point (ActualLogansLake at lake_transform in the trail): a hill he rides through
		# shows as lake ground standing above the trail's own floor (y ~0); -999 off the lake's grid
		var l: Vector3 = (lender.call("lake_transform") as Transform3D).affine_inverse() * (p as Vector3)
		var h: float = -999.0
		if l.x >= -130.0 and l.x <= 168.0 and l.z >= -100.0 and l.z <= 208.0:
			h = Ep2LakeLandform.drawn_height(l.x, l.z)
		out.append([snappedf(f.x, 0.1), snappedf(f.y, 0.1), snappedf(h, 0.01), snappedf((p as Vector3).y, 0.01)])
	return out


## The session prebuilds Logan's Lake behind the trail and copies its visuals into the trail one root per frame (LakeTrailChamber.preview_lake,
## "ActualLogansLake" at lake_transform): the lake's hills (ShoreAndMountain, up to ~50 m) ride along when the road adopts the trail.
## Without this the probe sees a trail with no lake in it and misses them.
func _lake_preview(trail: Node) -> void:
	var lake: Node = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
	var hold := Node3D.new()
	hold.visible = false
	add_child(hold)
	hold.add_child(lake)
	lake.set_physics_process(false)
	lake.setup(0, [], 0)
	lake.set_process(false)
	await get_tree().process_frame
	var roots: int = (lake.get("_visuals") as Node).get_child_count()
	for i in roots + 8:
		trail.call("preview_lake", lake)
		await get_tree().process_frame
	print("F9 lake preview copied: ", trail.get("_lake_preview") != null)
