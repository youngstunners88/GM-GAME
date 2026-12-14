extends Node
## J13 (FIX THE SHIT 4, founder 2026-12-14, image j13_after_mount_trail_fork.png): "After mounting this happens: The path is not visible
## and we teleport into the previous way its supposed to be and then Logan is standing when we turn around!!! ... the world is unified
## ... not sectioned off in that everything shift and we are teleported into different realities."
## Skill: ep2-world-is-one-place. Probe: tools/ep2_shots/world_one_place_probe.tscn (frames + HANDOVER lines).
##
## Rides the founder's moment through the real session (Ep2SessionRoot, the rooms' own step, Ep2WorldRoutes.tick): loaded at the lake
## after day-88 (Continue / ?playtest=auction), mount the drinking horse, ride out of the trail mouth. Across EVERY hand-over between the
## lake and the trail it asserts the five invariants:
##   1 no jump: his position and gaze, put into the lake's frame, move no more than one frame of his own pace;
##   2 the path stays: the trail's drawn road is under him on the hand-over frame and for the next 8 s of riding down the trail, and the
##     lake's ground path south of its mouth follows that same centre line;
##   3/5 the place behind him is the place he left: the lake's own visuals stand at the trail's lake end (not nothing, not a copy);
##   4 one Logan: the Logan he can see is the lake's own node, doing what he was doing (fishing in the skiff), never a standing copy;
##   + the story text carries on (no "Bandits!" ride-in objective on the first frame out of the lake).
## Then back into the lake and out again onto the retained trail, which also holds an approach copy (preview_lake), as the normal
## town -> trail -> lake run does.
## Run: godot --headless --path . res://tests/ep2_world_is_one_place_test.tscn  -> "EP2_WORLD_IS_ONE_PLACE: N checks, 0 FAIL"
const DT := 1.0 / 30.0
const STEER := 0.09
const LIMIT := 60.0
const TRAIL_MOUTH := Vector3(-8.0, 0.0, -24.0)
const WATER_SIDE := Vector3(-4.5, 0.0, 5.0)
const ROAD_HALF := 2.9 + 0.6           # the drawn road is 5.8 m wide; a lane at the limit stays on it

var failures: int = 0
var checks: int = 0
var _lake: LogansLakeChamber


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 WORLD IS ONE PLACE (J13)")
	await _lake_mount_and_ride_out()
	print("EP2_WORLD_IS_ONE_PLACE: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


# --- measuring -------------------------------------------------------------------------------------------------------------------

## His position and gaze in the LAKE's frame (the trail is turned against the lake: Ep2LakeRoad.lake_xform()).
func _in_lake_frame(room: Node) -> Array:
	var p: Vector3 = room.get_player_position()
	var yaw: float = float(room._look_yaw)
	if room is AuctionRoadChamber:
		# the road stands on the trail's frame (AuctionRoadChamber.trail_xform), and the trail on the lake's
		var road_from_trail: Transform3D = AuctionRoadChamber.trail_xform()     # road = trail_xform * trail (AuctionRoadChamber.from_trail)
		p = road_from_trail.affine_inverse() * p
		yaw = wrapf(yaw - road_from_trail.basis.get_euler().y, -PI, PI)
		var inv2: Transform3D = Ep2LakeRoad.lake_xform().affine_inverse()
		p = inv2 * p
		yaw = wrapf(yaw - Ep2LakeRoad.lake_xform().basis.get_euler().y, -PI, PI)
	if room is LakeTrailChamber:
		var inv: Transform3D = (room as LakeTrailChamber).lake_transform().affine_inverse()
		p = inv * p
		yaw = wrapf(yaw - (room as LakeTrailChamber).lake_transform().basis.get_euler().y, -PI, PI)
	return [Vector3(p.x, 0.0, p.z), yaw]


## Every visible Logan in the live room: "REAL-<pose>" for the lake's own node, "COPY-standing" for anything else.
func _logans(room: Node) -> Array:
	var found: Array = []
	var stack: Array = [room]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		# the lake names its Logan "Logan"; an approach copy (duplicate(0), no script) keeps the name and the skinned body
		if str(n.name) == "Logan" and n is Node3D and (n as Node3D).is_visible_in_tree() \
				and not n.find_children("*", "Skeleton3D", true, false).is_empty():
			found.append(("REAL-" + _pose()) if n == _lake._logan else "COPY-standing")
	return found


func _pose() -> String:
	if _lake._skiff != null and _lake._skiff.is_fishing_settled():
		return "fishing"
	return "standing"


## Distance (XZ) from him to the trail's drawn road (the LakeTrail ribbon's vertices).
func _off_road(trail: LakeTrailChamber) -> float:
	var road: MeshInstance3D = trail._road_survey.get_node_or_null("LakeTrail") as MeshInstance3D if trail._road_survey != null else null
	if road == null or road.mesh == null:
		return INF
	var p: Vector3 = trail.get_player_position()
	var verts: PackedVector3Array = road.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var best: float = INF
	for i in range(0, verts.size(), 2):
		var a: Vector3 = road.transform * verts[i]
		var b: Vector3 = road.transform * verts[mini(i + 1, verts.size() - 1)]
		var centre: Vector3 = (a + b) * 0.5
		best = minf(best, Vector2(centre.x - p.x, centre.z - p.z).length())
	return best


# --- driving ---------------------------------------------------------------------------------------------------------------------

func _session() -> Ep2SessionRoot:
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	return s


func _frame(s: Ep2SessionRoot) -> void:
	var a: Node = s.get_active()
	if a != null:
		a.set_physics_process(false)
	s.step(DT)
	s.world_routes.tick(s, DT)
	a = s.get_active()
	if a != null:
		a.set_physics_process(false)
	await get_tree().process_frame


func _mount(s: Ep2SessionRoot) -> bool:
	var h: Node3D = _lake.get_horse_node()
	for dz in [0.0, -2.0, 2.0, -3.0, 3.0]:
		_lake._player_pos = _lake._collide(Vector3(h.position.x - 1.4, _lake._player_pos.y, h.position.z + dz))
		if _lake._player_pos.distance_to(LogansLakeChamber.LOGAN_MARK) > 3.4:
			break
	await _frame(s)
	var asked: bool = _lake.start_rig()
	var t: float = 0.0
	while t < 20.0 and (_lake._mount_t >= 0.0 or not _lake.is_riding_horse()):
		await _frame(s)
		t += DT
	var ok: bool = asked and _lake.is_riding_horse()
	check("E mounts the drinking horse at the water (%.1f s)" % t, ok)
	return ok


## Drives one room with `drive` until the session hands him on, then checks the invariants on the hand-over frame.
func _across(s: Ep2SessionRoot, room: Node, drive: Callable, label: String, story: bool = true) -> Node:
	var t: float = 0.0
	while t < LIMIT:
		drive.call(room)
		var before: Array = _in_lake_frame(room)
		var logans_before: Array = _logans(room)
		var objective_before: String = room._hud.objective if room._hud != null else ""
		var pace: float = room._current_speed() if room.has_method("_current_speed") else 7.0
		await _frame(s)
		t += DT
		var now: Node = s.get_active()
		if now == room:
			continue
		var after: Array = _in_lake_frame(now)
		var jump: float = (after[0] as Vector3).distance_to(before[0])
		var turn: float = rad_to_deg(absf(wrapf(float(after[1]) - float(before[1]), -PI, PI)))
		check("%s: handed on in %.1f s (into %s)" % [label, t, now.name], true)
		check("%s: no teleport - he moves %.2f m across the line (one frame of his pace is %.2f m)" % [label, jump, pace * DT],
			jump <= maxf(7.0, pace) * DT * 1.6 + 0.05, "lake frame %s -> %s" % [str(before[0]), str(after[0])])
		check("%s: his gaze does not turn across the line (%.1f deg)" % [label, turn], turn < 2.0)
		var logans_after: Array = _logans(now)
		check("%s: one Logan, the lake's own, doing what he was doing (before %s, after %s)" % [label, str(logans_before), str(logans_after)],
			logans_before.size() == 1 and str(logans_before[0]).begins_with("REAL-") and logans_after == logans_before)
		if not story:
			return now
		var objective_after: String = now._hud.objective if now._hud != null else ""
		check("%s: the story text carries on (\"%s\")" % [label, objective_after], objective_after == objective_before
			and not objective_after.contains("Bandits"), "was \"%s\"" % objective_before)
		return now
	check("%s: handed on within %.0f s" % [label, LIMIT], false, "still in %s at %s" % [room.name, str(room.get_player_position())])
	return s.get_active()


func _steer_to(goal: Vector3) -> Callable:
	return func(room: Node) -> void:
		var p: Vector3 = room.get_player_position()
		var want: float = atan2(goal.x - p.x, goal.z - p.z)
		room._look_yaw = room._look_yaw + clampf(wrapf(want - room._look_yaw, -PI, PI), -STEER, STEER)
		room.set_move_input(Vector2(0, 1))


func _ride_trail(to_lake: bool) -> Callable:
	return func(room: Node) -> void:
		room._look_yaw = room._travel_yaw if to_lake else wrapf(room._travel_yaw + PI, -PI, PI)
		room.set_move_input(Vector2(0, 1))


## On the trail, ride down it (away from the lake) for `seconds`: the road is under him every frame and the lake he left stays behind him.
func _down_the_trail(s: Ep2SessionRoot, trail: LakeTrailChamber, seconds: float, label: String) -> void:
	var worst: float = _off_road(trail)
	check("%s: the drawn road is under him on the first trail frame (%.2f m from its centre)" % [label, worst], worst <= ROAD_HALF)
	check("%s: the lake he rode out of stands at the trail's end - its own visuals, not nothing" % label,
		trail.is_ancestor_of(_lake._visuals) and _lake._visuals.is_visible_in_tree())
	var lake_turned: Array = _logans(trail)
	check("%s: turning round he sees the one Logan, the lake's own, still %s (%s)" % [label, _pose(), str(lake_turned)],
		lake_turned.size() == 1 and str(lake_turned[0]).begins_with("REAL-"))
	var t: float = 0.0
	var worst_at: float = trail._route_s
	while t < seconds:
		_ride_trail(false).call(trail)
		await _frame(s)
		t += DT
		var d: float = _off_road(trail)
		if d > worst:
			worst = d
			worst_at = trail._route_s
	check("%s: the road stays under him riding %.0f s down the trail (worst %.2f m off its centre at s %.0f)" % [label, seconds, worst, worst_at],
		worst <= ROAD_HALF)


func _lake_path_follows_trail() -> void:
	var ground: MeshInstance3D = _lake._visuals.find_child("ShoreAndMountain", true, false) as MeshInstance3D
	var mat: ShaderMaterial = ground.material_override as ShaderMaterial if ground != null else null
	var table: Variant = mat.get_shader_parameter("trail_cx") if mat != null else null
	var worst: float = INF if table == null else 0.0
	if table != null:
		var arr: PackedFloat32Array = PackedFloat32Array(table)
		for z in [-30.0, -60.0, -90.0]:
			var i: int = int(z + 140.0)          # the table starts at z = -140 (Ep2LakeLandform.trail_cx_table)
			worst = maxf(worst, absf(arr[i] - Ep2LakeLandform.trail_centre_x(z)) if i < arr.size() else INF)
	check("the lake's own ground path south of its mouth follows the trail's centre line (worst %.2f m)" % worst, worst < 0.3)


# --- the founder's moment ----------------------------------------------------------------------------------------------------------

func _lake_mount_and_ride_out() -> void:
	print("- loaded at the lake after day-88: mount, ride out of the trail mouth")
	var s := _session()
	s.start_playtest(Ep2Playtest.AUCTION)
	_lake = s.get_active() as LogansLakeChamber
	for i in 30:
		await _frame(s)
	check("after day-88 Logan is out fishing in his skiff (%s)" % str(_logans(_lake)), _logans(_lake) == ["REAL-fishing"])
	_lake._player_pos = _lake._collide(WATER_SIDE)
	if not await _mount(s):
		s.queue_free()
		return
	_lake_path_follows_trail()
	var trail: LakeTrailChamber = await _across(s, _lake, _steer_to(TRAIL_MOUTH), "mounted, lake -> trail") as LakeTrailChamber
	if trail == null:
		check("he rides on up the trail", false)
		s.queue_free()
		return
	await _down_the_trail(s, trail, 8.0, "fresh trail")
	# back into the same lake: the lake's visuals go home, Logan with them
	var back: Node = await _across(s, trail, _ride_trail(true), "mounted, trail -> lake")
	check("back in the same lake, its visuals home under it", back == _lake and _lake._visuals.get_parent() == _lake)
	# the retained trail also holds an approach copy of the lake (the town -> trail -> lake run takes one riding in)
	for i in 80:
		trail.preview_lake(_lake)
	var again: Node = await _across(s, _lake, _steer_to(TRAIL_MOUTH), "mounted again, lake -> retained trail")
	check("out onto the same trail instance", again == trail)
	if again == trail:
		await _down_the_trail(s, trail, 4.0, "retained trail")
		await _fork_both_ways(s, trail)
	s.queue_free()


## Off the trail at its fork onto the auction road and back: the same five invariants (the objective may change: a new road, a new task).
func _fork_both_ways(s: Ep2SessionRoot, trail: LakeTrailChamber) -> void:
	trail._in_departure_area = false
	trail._place_at_distance(Ep2LakeRoad.FORK_S + 8.0)
	trail._lane = 0.0
	trail._sync_route_pose(0.0)
	var into_fork := func(room: Node) -> void:
		room._look_yaw = wrapf(room._travel_yaw + PI, -PI, PI)
		room.set_move_input(Vector2(room._fork_side(), 1.0 if room._route_s > Ep2LakeRoad.FORK_S + 1.5 else 0.0))
	var road: Node = await _across(s, trail, into_fork, "trail -> auction road at the fork", false)
	if not (road is AuctionRoadChamber):
		check("off the fork onto the auction road", false)
		return
	var goal: Vector3 = (road as AuctionRoadChamber).at(AuctionRoadChamber.TRAIL_BACK_S - 8.0)
	var back: Node = await _across(s, road, _steer_to(goal), "auction road -> trail at the fork", false)
	check("back onto the same trail", back == trail)
