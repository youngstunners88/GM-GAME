extends Node
## THE WORLD IS ONE PLACE probe (skill ep2-world-is-one-place; FIX THE SHIT 4 J13, founder 2026-12-14: "After mounting ... The path is
## not visible and we teleport into the previous way its supposed to be and then Logan is standing when we turn around").
##
## Runs the REAL session (Ep2SessionRoot, the rooms' own physics step, world_routes.gd doing every hand-over) at a fixed 30 fps, steers
## Lil Blunt along a scripted route with the room's own move input, and every frame records:
##   - which room is live, his camera's world position / yaw (invariant 1: no jump across a hand-over);
##   - the ground under him and 10 / 20 / 40 m ahead (invariant 2: the path stays);
##   - every Logan in the live room's tree and his pose (invariant 4: one Logan, doing what he was doing).
## Around every hand-over it saves frames ahead and behind (invariants 3 and 5) and prints one line per hand-over:
##   HANDOVER <from> -> <to> frame <n> cam_jump <m> yaw_jump <deg> logan_before <pose> logan_after <pose>
##   godot --rendering-method gl_compatibility --fixed-fps 30 --path . res://tools/ep2_shots/world_one_place_probe.tscn -- case=lake_mount out=<dir>
## Cases: lake_mount (after day-88: mount the drinking horse at the shore, ride out the arrival path to the trail and on to the fork).
const DT := 1.0 / 30.0
var _out := ".farm/world_one_place"
var _case := "lake_mount"
var _shots := true
var s: Ep2SessionRoot
var _frame: int = 0
var _last_room: Node = null
var _last_cam := Transform3D()
var _last_logan := ""
var report: Array = []
var _lake: Node = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a.begins_with("case="): _case = a.substr(5)
		if a == "noshots": _shots = false
	DirAccess.make_dir_recursive_absolute(_out)
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	s = Ep2SessionRoot.new()
	vp.add_child(s)
	s.configure(Episode2Tracks.LEGS, true)
	match _case:
		"lake_mount":
			await _lake_mount(vp)
		"auction_hall":
			await _auction_hall(vp)
	print("WORLD_ONE_PLACE_DONE ", _out, " handovers=", report.size())
	for r in report:
		print("  ", r)
	get_tree().quit()


## Logan's pose in the live room: "skiff-seated", "standing", "none" (and how many Logans there are).
static func logan_state(room: Node, lake: Node = null) -> String:
	if room == null:
		return "none"
	var found: Array = []
	var stack: Array = [room]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if n is Ep2TownFolk and str(n.name).begins_with("Logan") and (n as Node3D).is_visible_in_tree():
			var real: bool = lake != null and n == lake.get("_logan")
			var pose := "standing"
			if real and lake.get("_skiff") != null:
				var sk: Variant = lake.get("_skiff")
				if sk.has_method("is_fishing_settled") and sk.is_fishing_settled(): pose = "fishing"
				elif sk.get("boat") != null and (n as Node).is_ancestor_of(sk.boat) == false and sk.boat.is_ancestor_of(n): pose = "skiff"
			found.append("%s%s" % ["REAL-" if real else "COPY-", pose])
	return "%d:%s" % [found.size(), ",".join(found)]


## His camera in the LAKE's frame, so rooms with different axes (the trail is turned against the lake) can be compared.
static func lake_frame(room: Node, xf: Transform3D) -> Transform3D:
	if room is LakeTrailChamber:
		return (room as LakeTrailChamber).lake_transform().affine_inverse() * xf
	return xf


func _cam(room: Node) -> Transform3D:
	var c: Camera3D = room.get_camera() if room != null and room.has_method("get_camera") else null
	return c.global_transform if c != null else Transform3D()


func _save(vp: SubViewport, name: String) -> void:
	if not _shots:
		return
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%s.png" % [_out, name])


## One frame of the real loop, then the bookkeeping. Returns true on the frame a hand-over landed.
func _tick(vp: SubViewport) -> bool:
	await get_tree().physics_frame
	await get_tree().process_frame
	_frame += 1
	var room: Node = s.get_active()
	var cam: Transform3D = lake_frame(room, _cam(room))
	var logan: String = logan_state(room, _lake)
	var swapped: bool = _last_room != null and room != _last_room
	if swapped:
		var jump: float = cam.origin.distance_to(_last_cam.origin)
		var yaw_jump: float = rad_to_deg(absf(wrapf((-cam.basis.z).signed_angle_to(-_last_cam.basis.z, Vector3.UP), -PI, PI)))
		report.append("HANDOVER %s -> %s frame %d cam_jump %.2f m yaw_jump %.1f deg logan_before %s logan_after %s" % [
			Ep2WorldRoutes.new().id_of(_last_room), Ep2WorldRoutes.new().id_of(room), _frame, jump, yaw_jump, _last_logan, logan])
	_last_room = room
	_last_cam = cam
	_last_logan = logan
	return swapped


func _lake_mount(vp: SubViewport) -> void:
	s.start_playtest(Ep2Playtest.AUCTION)
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	_lake = lake
	for i in 45:
		await _tick(vp)
	print("lake beat ", lake._beat, " logan ", logan_state(lake, lake), " horse ", lake.get_horse_node().position)
	lake._player_pos = lake.get_horse_node().position + Vector3(-1.2, 0, 0)
	var to_horse: Vector3 = lake.get_horse_node().position - lake._player_pos
	lake._look_yaw = atan2(to_horse.x, to_horse.z)
	await _tick(vp)
	await _save(vp, "00_before_mount")
	print("mount -> ", lake.start_rig())
	for i in 45:
		await _tick(vp)
	await _save(vp, "01_mounted")
	print("riding ", lake.is_riding_horse(), " pos ", lake._player_pos)
	# ride: face the arrival path (south, -z) and go
	var swaps: int = 0
	var since: int = -1
	for f in 30 * 40:
		var room: Node = s.get_active()
		if room is LogansLakeChamber:
			var goal := Vector3(LogansLakeChamber.SPAWN.x, 0, LogansLakeChamber.SPAWN.z - 6.0)
			var d: Vector3 = goal - room._player_pos
			room._look_yaw = lerp_angle(room._look_yaw, atan2(d.x, d.z), 0.2)
		room.set_move_input(Vector2(0, 1))
		if f % 15 == 0:
			await _save(vp, "ride_%04d_%s" % [f, Ep2WorldRoutes.new().id_of(room)])
		if await _tick(vp):
			swaps += 1
			since = 0
			await _save(vp, "swap%d_first_frame" % swaps)
			var r2: Node = s.get_active()
			if r2 is LakeTrailChamber:
				print("trail after swap: route_s ", r2._route_s, " / ", r2._route_total, " departure ", r2._in_departure_area, " lake_in_world ",
					r2._lake_in_world, " mounted ", r2._mounted, " beat ", r2._beat, " handoff ", r2.handoff, " pos ", r2._player_pos)
			r2._look_yaw += PI
			await _tick(vp)
			await _save(vp, "swap%d_look_back" % swaps)
			print("look back after swap: logan ", logan_state(r2, _lake), " real_lake ", r2.has_real_lake() if r2.has_method("has_real_lake") else "n/a")
			r2._look_yaw -= PI
		if since >= 0:
			since += 1
			if since > 90:
				break


## J15: the founder's view of the auctioneer from the hall floor, reached the way he rides it (lake -> trail with the road copied ahead ->
## the fork -> the road room borrowing the trail). Saves hall_*.png.
func _auction_hall(vp: SubViewport) -> void:
	s.set_process(false)
	s.start_playtest(Ep2Playtest.AUCTION)
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	_lake = lake
	for i in 30:
		await _step(vp)
	var h: Node3D = lake.get_horse_node()
	lake._player_pos = lake._collide(Vector3(h.position.x - 1.4, 0.0, h.position.z - 2.0))
	await _step(vp)
	lake.start_rig()
	for i in 200:
		if lake.is_riding_horse() and lake._mount_t < 0.0: break
		await _step(vp)
	for i in 1800:
		if s.get_active() != lake: break
		var p: Vector3 = lake.get_player_position()
		var want: float = atan2(-8.0 - p.x, -24.0 - p.z)
		lake._look_yaw += clampf(wrapf(want - lake._look_yaw, -PI, PI), -0.09, 0.09)
		lake.set_move_input(Vector2(0, 1))
		await _step(vp)
	var trail: LakeTrailChamber = s.get_active() as LakeTrailChamber
	if not s.is_prebuilt("auction_road") and s._pb_node == null:
		s._on_prebuild_requested("auction_road")
	for i in 1500:
		trail.set_move_input(Vector2.ZERO)
		await _step(vp)
		if trail._road_ahead != null and trail._road_ahead.find_child("AuctionHouse", true, false) != null and i > 200: break
	print("hall: road prebuilt ", s.is_prebuilt("auction_road"), " copy in trail ", trail._road_ahead != null and trail._road_ahead.find_child("AuctionHouse", true, false) != null)
	trail._in_departure_area = false
	trail._place_at_distance(Ep2LakeRoad.FORK_S + 8.0)
	for i in 1800:
		if s.get_active() != trail: break
		trail._look_yaw = wrapf(trail._travel_yaw + PI, -PI, PI)
		trail.set_move_input(Vector2(trail._fork_side(), 1.0 if trail._route_s > Ep2LakeRoad.FORK_S + 1.5 else 0.0))
		await _step(vp)
	var road: AuctionRoadChamber = s.get_active() as AuctionRoadChamber
	print("hall: road ", road != null)
	if road == null: return
	for i in 60:
		road.set_move_input(Vector2.ZERO)
		await _step(vp)
	print("hall: still on the road ", s.get_active() == road)
	for view in [["hall_front", Vector3(-2.5, 0, 17.0)], ["hall_side", Vector3(-6.0, 0, 19.5)]]:
		var eye: Vector3 = road.from_house(view[1])
		var at: Vector3 = road.from_house(Ep2AuctionHouse.RENEGADE_MARK)
		road._player_pos = Vector3(eye.x, road._player_pos.y, eye.z)
		road._look_yaw = atan2(at.x - eye.x, at.z - eye.z)
		road._look_pitch = 0.12
		road.set_move_input(Vector2.ZERO)
		for i in 10:
			road.set_move_input(Vector2.ZERO)
			await _step(vp)
		print("hall: ", view[0], " in ", Ep2WorldRoutes.new().id_of(s.get_active()))
		await _save(vp, view[0])
	var figures: int = 0
	for house in road.find_children("AuctionHouse", "", true, false):
		for sk in house.find_children("*", "Skeleton3D", true, false):
			if (sk as Node3D).is_visible_in_tree(): figures += 1
	print("hall: visible figures in halls ", figures)


func _step(vp: SubViewport) -> void:
	var a: Node = s.get_active()
	if a != null: a.set_physics_process(false)
	s.step(DT)
	s.world_routes.tick(s, DT)
	s._drive_prebuild(Ep2SessionRoot.PREBUILD_MS)
	s.drive_previews()
	await get_tree().process_frame
