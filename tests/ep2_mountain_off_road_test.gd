extends Node
## FIX THE SHIT 4 J14 (founder 2026-12-14): "I told you not to put the fucking mountain in the road and if you do make it a tunnel".
## The desert's mesas (Ep2GoldTown.build_desert, the same layout in the woods, the town, the lake trail that carries the town's visuals,
## and the auction road that carries the trail's) never stand on a road he rides: the woods ride, the lake trail, the auction road from
## the fork to the porch, or the 24 m either side of the auction road he may roam. Placement is tested through Ep2GoldTown.mesa_transforms
## (the function build_desert draws), never through MultiMesh instance transforms: the headless dummy renderer returns identity for those.
## The renderer-side check of the same thing in a continuous run (town -> trail -> fork -> road) is tools/ep2_shots/j14_mesa_road_shot.
var _checks := 0
var _fails := 0


func check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s" % ["PASS" if ok else "FAIL", label])


func _ready() -> void:
	var meshes: Array = Ep2GoldTown.desert_meshes()
	var rock: Mesh = meshes[1]
	check("the desert's rock mesh loads", rock != null)
	if rock == null:
		_done()
		return
	var box: AABB = rock.get_aabb()
	var mesas: Array = Ep2GoldTown.mesa_transforms(box)
	check("22 mesas on the horizon (16 flanking, 6 closing the far end): %d" % mesas.size(), mesas.size() == 22)
	var roads: Array = Ep2GoldTown.town_frame_roads()
	var names := ["the woods ride into town", "the lake trail from Dude's", "the auction road, fork to porch"]
	# 1. no mesa's footprint within 6 m of any road's edge (3 m half width), on every road
	for r in roads.size():
		var worst := INF
		var worst_i := -1
		for i in mesas.size():
			var d: float = _clearance(mesas[i], box, roads[r])
			if d < worst:
				worst = d
				worst_i = i
		check("%s: every mesa's footprint clear of the road by >= 9 m (nearest: mesa %d, %.1f m)" % [names[r], worst_i, worst], worst >= 9.0)
	# 2. the auction road: he roams 24 m either side (AuctionRoadChamber.CORRIDOR); no mesa inside that corridor either
	var corridor: float = _min_clear(mesas, box, roads[2])
	check("the auction road's 24 m roaming corridor holds no mesa (nearest footprint %.1f m from the centre line)" % corridor,
		corridor >= AuctionRoadChamber.CORRIDOR + 3.0)
	# 3. his view: from the saddle (2.5 m) every 10 m along the auction road, nothing of a mesa within 30 m of his eye
	var eye_near := INF
	for q in roads[2]:
		for xf in mesas:
			eye_near = minf(eye_near, _box_distance(xf, box, q))
	check("from the saddle on the auction road the nearest mesa face is >= 30 m away (%.1f m)" % eye_near, eye_near >= 30.0)
	# 4. the moved mesas are still mesas on the horizon, not dragged into the town or off the map
	var far := 0
	for xf in mesas:
		if absf((xf as Transform3D).origin.x) > 120.0 or (xf as Transform3D).origin.z > 1950.0:
			far += 1
	check("every mesa still stands out in the desert, away from the streets (%d / %d)" % [far, mesas.size()], far == mesas.size())
	# 5. deterministic: two rooms building it get the very same desert
	var again: Array = Ep2GoldTown.mesa_transforms(box)
	var same := true
	for i in mesas.size():
		same = same and (mesas[i] as Transform3D).is_equal_approx(again[i])
	check("the layout is deterministic (the town and the woods draw one desert)", same)
	_done()


## Metres from the road line to the mesa's footprint (its rotated, scaled rock box on the ground), minus the road's 3 m half width.
func _clearance(xf: Transform3D, box: AABB, line: Array) -> float:
	var best := INF
	for q in line:
		best = minf(best, _box_distance(xf, box, q) - 3.0)
	return best


func _min_clear(mesas: Array, box: AABB, line: Array) -> float:
	var best := INF
	for xf in mesas:
		for q in line:
			best = minf(best, _box_distance(xf, box, q))
	return best


## Ground distance from a point (x, z) to the mesa's box footprint, in world metres (0 inside).
func _box_distance(xf: Transform3D, box: AABB, q: Vector2) -> float:
	var local: Vector3 = xf.affine_inverse() * Vector3(q.x, 0.0, q.y)
	var c := Vector3(clampf(local.x, box.position.x, box.end.x), 0.0, clampf(local.z, box.position.z, box.end.z))
	var w_local: Vector3 = xf * Vector3(c.x, 0.0, c.z)
	var w_q := Vector3(q.x, 0.0, q.y)
	var inside: bool = local.x >= box.position.x and local.x <= box.end.x and local.z >= box.position.z and local.z <= box.end.z
	return 0.0 if inside else Vector2(w_local.x - w_q.x, w_local.z - w_q.z).length()


func _done() -> void:
	print("EP2_MOUNTAIN_OFF_ROAD: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
