extends Node
## The auction road's horizon all round, at stations of the road. route=lake: the hand-over from Logan's Lake. route=trail: ridden from the
## town down the lake trail and off at the fork. route=alone: the road entered by itself, as Continue does. Prints what mesas are drawn.
##   godot --rendering-method gl_compatibility --fixed-fps 30 --path . res://tools/ep2_shots/horizon_1230_shot.tscn -- out=<dir> route=trail
const DT := 1.0 / 30.0
var _out := ".farm/horizon_1230"
var _route := "trail"
var _at: Array = [40.0, 150.0, 300.0]
var _s: Ep2SessionRoot
var _dark := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("route="): _route = a.substr(6)
		elif a.begins_with("at="):
			_at = []
			for v in a.substr(3).split(",", false): _at.append(float(v))
	DirAccess.make_dir_recursive_absolute(_out)
	_s = Ep2SessionRoot.new()
	add_child(_s)
	_s.set_process(false)
	_s.configure(Episode2Tracks.LEGS, true)
	var road: AuctionRoadChamber = null
	match _route:
		"trail": road = await _from_town()
		"lake": road = await _from_lake()
		"alone":
			_s.armory.restore(Ep2ArmoryState.new().snapshot())
			Ep2Playtest.grant(_s.armory)
			_s._segment = 0
			_s._chain_id = "auction_road"
			_s._enter_chamber()
			await _frames(90)
			road = _s.get_active() as AuctionRoadChamber
	if road == null:
		print("HORIZON no road ", _s.get_active())
		get_tree().quit(1)
		return
	road.set("debug_invulnerable", true)
	for s in _at:
		road._player_pos = road.at(s)
		await _frames(8)
		_report(road, "s=%d" % int(s))
		var deg := 0.0
		while deg < 359.0:
			road._look_yaw = wrapf(AuctionRoadChamber.ROAD_YAW + deg_to_rad(deg), -PI, PI)
			road._look_pitch = 0.0
			road._update_camera(0.0)
			for j in 3: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/road_%03d_%03d.png" % [_out, int(s), int(deg)])
			deg += 45.0
	get_tree().quit(0)


func _report(road: Node, tag: String) -> void:
	for m in road.find_children("Mesas", "MultiMeshInstance3D", true, false):
		print("HORIZON ", tag, " ", road.get_path_to(m), " drawn=", (m as Node3D).is_visible_in_tree())


func _from_lake() -> AuctionRoadChamber:
	_s.start_playtest(Ep2Playtest.AUCTION)
	var lake := _s.get_active() as LogansLakeChamber
	lake.set_physics_process(false)
	for i in 30: lake.step(DT)
	lake._player_pos = lake.get_horse_node().position + Vector3(-1.2, 0, 0)
	lake.start_rig()
	print("HORIZON riding")
	for i in 60: lake.step(DT)
	_s._drive_prebuild(1.0e9)
	for i in 60: lake.preview_road(_s._pb_node)
	lake._player_pos = LogansLakeChamber.AUCTION_SIGN + Vector3(-1.4, 0, 1.4)
	lake._look_yaw = Ep2LakeLandform.ROAD_YAW
	lake.step(DT)
	for j in 10: await RenderingServer.frame_post_draw
	lake._player_pos = LogansLakeChamber.AUCTION_SIGN + Vector3(0.2, 0, -0.2)
	_dark = true
	lake._riding = true
	lake._leave_for_auction()
	for i in 1500:
		if _s.get_active() is AuctionRoadChamber: break
		_s.step(DT)
		await get_tree().process_frame
	_dark = false
	print("HORIZON lake handed to ", _s.get_active(), " beat ", lake._beat, " built ", _s.is_prebuilt("auction_road"))
	return _s.get_active() as AuctionRoadChamber


func _from_town() -> AuctionRoadChamber:
	_s.armory.restore(Ep2ArmoryState.new().snapshot())
	_s.start_playtest(Ep2Playtest.PRESET)
	await _frames(40)
	var town := _s.get_active() as GoldTownChamber
	town._horse_bought = true
	town._advance_to(GoldTownChamber.Beat.GEARED)
	await _frames(60)
	for i in 3600:
		if not town._stable_yard.conversation_active(): break
		town._stable_yard._tick_conversation(DT, false)
	var p: Vector3 = Ep2ShotLine.relative(town._stable_yard.horses[Ep2StableYard.RAIL], town).origin
	town._player_pos = Vector3(p.x + 1.4, 0, p.z)
	await _frames(2)
	town.start_rig()
	for i in 900:
		if _s.get_active() != town: break
		await _frames(1)
	var trail := _s.get_active() as LakeTrailChamber
	if trail == null: return null
	trail.debug_invulnerable = true
	await _frames(60)
	trail.set("river_done", true)
	_report(trail, "trail")
	trail._place_at_distance(Ep2LakeRoad.FORK_S - 5.0)
	trail._in_departure_area = false
	for i in 2400:
		if _s.get_active() != trail: break
		if trail.get("_on_branch") == true:
			trail._look_yaw = AuctionRoadChamber.ROAD_YAW
			trail.set_move_input(Vector2(0, 1))
		else:
			trail.set_move_input(Vector2(trail.fork_steer(), 0.4))
		await _frames(1)
	return _s.get_active() as AuctionRoadChamber


func _frames(n: int) -> void:
	for i in n:
		RenderingServer.render_loop_enabled = i >= n - 4 and not _dark
		var a: Node = _s.get_active()
		a.set_physics_process(false)
		_s.step(DT)
		_s.world_routes.tick(_s, DT)
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
