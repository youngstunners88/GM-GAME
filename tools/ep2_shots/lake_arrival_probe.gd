extends Node
## FIX THE SHIT 4 J7 (founder 2026-12-14: "The transition at arriving at Logan's lake it glitchy."): the two ways INTO Logan's Lake on the
## REAL session path, measured frame by frame across the hand-over.
##   case=trail  the first ride in: the town hands on to the lake trail (Dude's horse), he rides the last stretch, the shore run hands
##               the lake room over (the session's own chain, the lake built behind the trail);
##   case=ridge  after day-88: the river ridge walks back down to the lake (world_routes.gd travel), as he comes home from the Shipment.
## Every frame records: the live room, his camera in the LAKE's frame (rooms with other axes compared in one frame), the script time spent
## in the frame (Performance TIME_PROCESS + TIME_PHYSICS_PROCESS, ms) and how much of the screen changed against the frame before.
## Prints one line per frame near the hand-over and a summary:
##   LAKE_ARRIVAL <case> swap_frame <n> cam_jump <m> yaw_jump <deg> fov_jump <deg> worst_ms <ms> at <frame> median_ms <ms> screen_jump <0-1>
##   xvfb-run -a -s "-screen 0 1280x720x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility --fixed-fps 30 \
##       --resolution 960x540 --path . res://tools/ep2_shots/lake_arrival_probe.tscn -- case=trail out=.farm/j7/trail
const AROUND := 45                     # frames saved / printed each side of the hand-over
var _out := ".farm/j7"
var _case := "trail"
var s: Ep2SessionRoot
var rows: Array = []
var _prev_img: Image = null
var _lake: Node = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a.begins_with("case="): _case = a.substr(5)
	DirAccess.make_dir_recursive_absolute(_out)
	GameManager.personal_armory = {}
	s = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(s)
	if _case.begins_with("ridge"):
		await _ridge()
	else:
		await _trail()
	_report()
	get_tree().quit()


func _room_id(r: Node) -> String:
	return Ep2WorldRoutes.new().id_of(r) if r != null else "none"


## His camera in the lake's frame.
func _cam(room: Node) -> Transform3D:
	var c: Camera3D = room.get_camera() if room != null and room.has_method("get_camera") else null
	if c == null:
		return Transform3D()
	var xf: Transform3D = c.global_transform
	if room is LakeTrailChamber:
		xf = (room as LakeTrailChamber).lake_transform().affine_inverse() * xf
	elif room is RiverCoverChamber:
		xf.origin -= RiverCoverChamber.LAKE_OFFSET
	return xf


func _fov(room: Node) -> float:
	var c: Camera3D = room.get_camera() if room != null and room.has_method("get_camera") else null
	return c.fov if c != null else 0.0


## One real frame (the session's own _process / _physics_process), then the record.
## Frames far from the hand-over are not drawn (software GL is slow; the script time is what the stall measure reads).
func _frame(save: bool) -> Dictionary:
	get_viewport().disable_3d = not save
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var room: Node = s.get_active()
	var ms: float = (Performance.get_monitor(Performance.TIME_PROCESS) + Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0
	var img: Image = null
	var change: float = 0.0
	if save:
		img = get_viewport().get_texture().get_image()
		if _prev_img != null and img.get_size() == _prev_img.get_size():
			change = _screen_change(_prev_img, img)
	_prev_img = img
	var row := {"room": _room_id(room), "cam": _cam(room), "fov": _fov(room), "ms": ms, "change": change, "img": img}
	rows.append(row)
	if save and img != null:
		img.save_jpg("%s/f%04d_%s.jpg" % [_out, rows.size() - 1, row.room], 0.8)
	return row


## Mean absolute luminance change over a coarse grid (0 = identical, 1 = black to white everywhere).
static func _screen_change(a: Image, b: Image) -> float:
	var sum := 0.0
	var n := 0
	var w: int = a.get_width()
	var h: int = a.get_height()
	for gy in range(8, h - 8, 12):
		for gx in range(8, w - 8, 12):
			sum += absf(a.get_pixel(gx, gy).get_luminance() - b.get_pixel(gx, gy).get_luminance())
			n += 1
	return sum / maxf(1.0, float(n))


func _trail() -> void:
	s.configure([{"chamber": "gold_town"}, {"chamber": "miner_shaft"}], false)
	s._enter_chamber()
	var town: Node = s.get_active()
	town._horse_bought = true
	town._advance_to(town.Beat.DONE)
	var trail: LakeTrailChamber = s.get_active() as LakeTrailChamber
	if trail == null:
		print("LAKE_ARRIVAL trail: no trail after the town (", _room_id(s.get_active()), ")")
		return
	for i in 20:
		await _frame(false)
	# the lake is built behind the trail while he rides the long road (minutes in a real run): let the session finish it, then the last stretch
	for i in 30 * 120:
		if s.is_prebuilt("logans_lake"): break
		await _frame(false)
	print("lake prebuilt before the shore: ", s.is_prebuilt("logans_lake"), " after ", rows.size(), " frames")
	# (the bandits' own gates cover the fight: this probe measures the arrival, so the last stretch is ridden clear of them)
	for b in trail._bandits:
		b["state"] = "dead"
		(b["root"] as Node3D).visible = false
	trail._invuln = 1.0e6
	trail._in_departure_area = false
	trail._place_at_distance(trail.get_route_length() - 170.0)   # before the desert grade's post pass goes off (J7)
	trail._speed = trail.CRUISE_SPEED
	var swap := -1
	for i in 30 * 120:
		var room: Node = s.get_active()
		if room is LakeTrailChamber:
			room._look_yaw = room._travel_yaw      # he looks where he rides (W only drives the horse the way he faces)
			room.set_move_input(Vector2(0, 1))
		elif room != null and room.has_method("set_move_input"):
			room.set_move_input(Vector2.ZERO)
		var near: bool = room is LakeTrailChamber and room.get_route_distance() > room.get_route_length() - 40.0
		if room is LakeTrailChamber:
			var bl: float = smoothstep(200.0, room.get_route_length(), room.get_route_distance())
			near = near or absf(bl - LakeTrailChamber.GRADE_OFF_AT) < 0.015
		if i % 150 == 0 and room is LakeTrailChamber:
			print("  trail s %.1f / %.1f beat %s mounted %s speed %.2f control %s ending %s failing %s unhorse %s hp %s" % [room.get_route_distance(), room.get_route_length(), room._beat, room._mounted, room._speed, room.has_player_control(), room._ending, room._failing, room._unhorse_active, room._horse_hp])
		var r: Dictionary = await _frame(near or (swap >= 0))
		if swap < 0 and rows.size() > 1 and rows[-2].room == "lake_trail" and r.room == "logans_lake":
			swap = rows.size() - 1
			_env_diff(_last_trail, s.get_active())
		if room is LakeTrailChamber:
			_last_trail = room
		if swap >= 0 and rows.size() - 1 - swap >= AROUND:
			break
	_summary(swap)


func _ridge() -> void:
	var ridge: RiverCoverChamber = null
	if _case == "ridge_preset":
		s.configure(Episode2Tracks.LEGS, true)
		s.start_playtest(Ep2Playtest.RIDGE)
		for i in 10:
			await _frame(false)
		ridge = s.get_active() as RiverCoverChamber
	else:
		# the story: first visit at the lake (town -> trail -> shore), the Shipment staged, up the overlook path onto the ridge
		s.configure([{"chamber": "gold_town"}, {"chamber": "miner_shaft"}], false)
		s._enter_chamber()
		var town: Node = s.get_active()
		town._horse_bought = true
		town._advance_to(town.Beat.DONE)
		var trail: LakeTrailChamber = s.get_active() as LakeTrailChamber
		trail._resolve({"next_chamber": "logans_lake", "arrived_mounted": true, "trail_seconds": 60.0, "bandits_down": 0, "companion": ""})
		var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
		if lake == null:
			print("LAKE_ARRIVAL ridge: no lake after the trail")
			return
		Ep2Playtest.grant(lake.armory, Ep2Playtest.RIDGE)
		for i in 30:
			await _frame(false)
		lake._staged = true
		lake._advance_to(LogansLakeChamber.Beat.OVERLOOK)
		for i in 30 * 40:
			lake._player_pos = lake._collide(Vector3(-8.0, 0.0, LogansLakeChamber.WALK_ON_Z + 0.4))
			await _frame(false)
			if s.get_active() is RiverCoverChamber: break
		ridge = s.get_active() as RiverCoverChamber
		print("story: on the ridge ", ridge != null, " lake behind it ", ridge != null and ridge.find_child("LakeBehind", true, false) != null)
	if ridge == null:
		print("LAKE_ARRIVAL ridge: not on the ridge (", _room_id(s.get_active()), ")")
		return
	for i in 10:
		await _frame(false)
	# day-88 played out (its own gates cover the run): the dock's own ending - DONE, and the lake built off screen during the walk home
	ridge._show_blocks_control = false
	ridge._advance_to(RiverCoverChamber.Beat.DONE)
	ridge.prebuild_requested.emit("logans_lake")
	var home: Vector3 = RiverCoverChamber.RIDGE_POINTS[0]
	ridge._player_pos = ridge._collide(RiverCoverChamber.RIDGE_POINTS[2])
	var swap := -1
	for i in 30 * 90:
		var room: Node = s.get_active()
		if room is RiverCoverChamber:
			var d: Vector3 = home - room.get_player_position()
			room._look_yaw = atan2(d.x, d.z)
			room.set_move_input(Vector2(0, 1))
		elif room != null and room.has_method("set_move_input"):
			room.set_move_input(Vector2(0, 1) if rows.size() - swap < 20 else Vector2.ZERO)
		var close: bool = room is RiverCoverChamber and room.ridge_s(room.get_player_position()) < 30.0
		var r: Dictionary = await _frame(close or swap >= 0)
		if swap < 0 and rows.size() > 1 and rows[-2].room == "river_cover" and r.room == "logans_lake":
			swap = rows.size() - 1
		if swap >= 0 and rows.size() - 1 - swap >= AROUND:
			break
	_summary(swap)


var _last_trail: Node = null


## Every environment, sky, camera-attribute and sun setting that differs between the two rooms at the hand-over.
func _env_diff(a: Node, b: Node) -> void:
	if a == null or b == null:
		return
	var ea: Environment = a._env_node.environment
	var eb: Environment = b._env_node.environment
	print("ENV_DIFF trail env ", ea, " lake env ", eb, " same object: ", ea == eb)
	for objs in [[ea, eb, "env"], [ea.sky.sky_material if ea.sky else null, eb.sky.sky_material if eb.sky else null, "sky"],
			[a._sun, b._sun, "sun"], [a.get_camera().attributes, b.get_camera().attributes, "camattr"],
			[a._env_node.camera_attributes if "camera_attributes" in a._env_node else null, b._env_node.camera_attributes if "camera_attributes" in b._env_node else null, "envattr"]]:
		var x: Object = objs[0]
		var y: Object = objs[1]
		if x == null or y == null:
			print("ENV_DIFF ", objs[2], " a ", x, " b ", y)
			continue
		for pr in x.get_property_list():
			var n: String = pr.name
			if not (pr.usage & PROPERTY_USAGE_STORAGE) or n in ["resource_name", "resource_path", "script", "transform", "global_transform", "position", "rotation", "quaternion", "basis"]:
				continue
			var va: Variant = x.get(n)
			var vb: Variant = y.get(n)
			if typeof(va) in [TYPE_OBJECT] :
				continue
			if str(va) != str(vb):
				print("ENV_DIFF %s.%s trail %s lake %s" % [objs[2], n, va, vb])
	print("ENV_DIFF sun dir trail ", -a._sun.global_transform.basis.z, " lake(in trail frame) ", (a.lake_transform().basis * -b._sun.global_transform.basis.z))
	print("ENV_DIFF viewport trail cam ", a.get_camera().get_viewport() , " lake cam ", b.get_camera().get_viewport())


var _sum := ""
func _summary(swap: int) -> void:
	if swap < 0:
		_sum = "LAKE_ARRIVAL %s NO_SWAP frames %d last_room %s" % [_case, rows.size(), rows[-1].room if not rows.is_empty() else "none"]
		return
	var a: Dictionary = rows[swap - 1]
	var b: Dictionary = rows[swap]
	var jump: float = (b.cam as Transform3D).origin.distance_to((a.cam as Transform3D).origin)
	var yaw: float = rad_to_deg(absf(wrapf((-(b.cam as Transform3D).basis.z).signed_angle_to(-(a.cam as Transform3D).basis.z, Vector3.UP), -PI, PI)))
	var pitch_a: float = asin(clampf(-(a.cam as Transform3D).basis.z.y, -1.0, 1.0))
	var pitch_b: float = asin(clampf(-(b.cam as Transform3D).basis.z.y, -1.0, 1.0))
	var ms: Array = []
	var worst := 0.0
	var worst_at := -1
	for i in range(maxi(0, swap - AROUND), mini(rows.size(), swap + AROUND)):
		ms.append(rows[i].ms)
		if rows[i].ms > worst:
			worst = rows[i].ms
			worst_at = i - swap
	ms.sort()
	var steps: Array = []
	for i in range(maxi(1, swap - AROUND), mini(rows.size(), swap + AROUND)):
		steps.append((rows[i].cam as Transform3D).origin.distance_to((rows[i - 1].cam as Transform3D).origin))
	steps.sort()
	_sum = "LAKE_ARRIVAL %s swap_frame %d cam_jump %.2f m (median step %.2f) yaw_jump %.1f deg pitch_jump %.1f deg fov %.1f->%.1f worst_ms %.1f at %+d median_ms %.1f screen_jump %.3f (median %.3f)" % [
		_case, swap, jump, steps[steps.size() / 2], yaw, rad_to_deg(absf(pitch_b - pitch_a)), a.fov, b.fov, worst, worst_at, ms[ms.size() / 2],
		b.change, _median_change(swap)]
	for i in range(maxi(1, swap - 8), mini(rows.size(), swap + 12)):
		var r: Dictionary = rows[i]
		print("  f%+03d %-12s ms %6.1f step %.2f yaw %7.1f change %.3f" % [i - swap, r.room, r.ms,
			(r.cam as Transform3D).origin.distance_to((rows[i - 1].cam as Transform3D).origin),
			rad_to_deg(atan2(-(r.cam as Transform3D).basis.z.x, -(r.cam as Transform3D).basis.z.z)), r.change])


func _median_change(swap: int) -> float:
	var c: Array = []
	for i in range(maxi(1, swap - AROUND), mini(rows.size(), swap + AROUND)):
		c.append(rows[i].change)
	c.sort()
	return c[c.size() / 2]


func _report() -> void:
	print(_sum)
	var f := FileAccess.open("%s/summary.txt" % _out, FileAccess.WRITE)
	if f != null:
		f.store_line(_sum)
