extends Node
## The world as he sees it from the saddle, on the real session path: the dude preset, the horse bought, E at the rail, then the lake trail
## at each station of `at`, and the ride back north into the wood. Frames are saved every `step` degrees at each stop, with a FOREST line
## saying what of the wood is drawn there. resume=1 enters the trail directly, as Continue does. only=branch rides him down the auction
## road before the auction is open, until the claim men stop him and turn him back. only=open: the same road once the river battle is won.
##   xvfb-run -a -s "-screen 0 1280x720x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility --fixed-fps 30 \
##       --resolution 640x360 --path . res://tools/ep2_shots/one_world_trail_shot.tscn -- out=.farm/one_world at=20,110,172,260 only=trail,woods
const DT := 1.0 / 30.0
var _out := ".farm/one_world"
var _at: Array = [20.0, 110.0, 172.0, 260.0]
var _only := "trail,woods"
var _step := 45.0
var _live := false          # live=1: the session drives itself, so rooms build and warm up in the background as they do for a player
var _shots := true          # shots=0: only the FOREST lines (works headless)
var _resume := false
var _dark := false          # the ride down the branch is played undrawn between its pictures
var _s: Ep2SessionRoot


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("only="): _only = a.substr(5)
		elif a.begins_with("step="): _step = float(a.substr(5))
		elif a == "live=1": _live = true
		elif a == "shots=0": _shots = false
		elif a == "resume=1": _resume = true
		elif a.begins_with("at="):
			_at = []
			for v in a.substr(3).split(",", false): _at.append(float(v))
	DirAccess.make_dir_recursive_absolute(_out)
	Ep2LookWarm.forced = _live
	_s = Ep2SessionRoot.new()
	add_child(_s)
	_s.set_process(_live)
	_s.configure(Episode2Tracks.LEGS, true)
	_s.armory.restore(Ep2ArmoryState.new().snapshot())
	if _resume:
		Ep2Playtest.grant(_s.armory)
		_s._segment = 0
		_s._chain_id = "lake_trail"
		_s._enter_chamber()
		await _frames(1500 if _live else 60)
	else:
		await _ride_from_town()
	var trail := _s.get_active() as LakeTrailChamber
	if trail == null:
		print("ONE_WORLD no trail")
		get_tree().quit(1)
		return
	trail.debug_invulnerable = true
	await _frames(60)
	if "trail" in _only:
		for s in _at:
			trail._place_at_distance(s)
			trail._first_ambush_said = true
			await _frames(4)
			_forest_line("trail %d" % int(s))
			await _look_round(trail, "trail_%03d" % int(s))
	if "branch" in _only:
		await _ride_the_branch(trail)
	if "open" in _only:
		await _open_road(trail)
	if "woods" in _only:
		trail._in_departure_area = true
		trail._player_pos = Vector3(15, 0, -70)
		trail._look_yaw = PI
		for i in 300:
			if _s.get_active() != trail: break
			trail.set_move_input(Vector2(0, 1))
			await _frames(1)
		var w: Node = _s.get_active()
		print("ONE_WORLD room ", _s.world_routes.id_of(w), " at ", w.get("_player_pos"))
		await _frames(20)
		for z in [1100.0, 930.0, 800.0, 500.0]:
			var x: float = w.call("_road_x", z) if w.has_method("_road_x") else _road_x(w, z)
			w.set("_player_pos", Vector3(x, 0, z))
			await _frames(6)
			_forest_line("woods %d" % int(z))
			await _look_round(w, "woods_%04d" % int(z))
	get_tree().quit(0)


func _ride_from_town() -> void:
	_s.start_playtest(Ep2Playtest.PRESET)
	await _frames(40)
	var town := _s.get_active() as GoldTownChamber
	await _frames(1500 if _live else 1)
	_forest_line("town")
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


func _ride_the_branch(trail: LakeTrailChamber) -> void:
	trail._place_at_distance(Ep2LakeRoad.FORK_S - 5.0)
	trail._in_departure_area = false
	var early: Object = trail.get("early")
	var shot: Array = []
	for i in 2400:
		if trail.get("_on_branch") == true:
			trail._look_yaw = trail._look_yaw if early.call("turns_him") else AuctionRoadChamber.ROAD_YAW
			trail.set_move_input(Vector2(0, 1))
		else:
			trail.set_move_input(Vector2(trail.fork_steer(), 0.4))
		_dark = true
		await _frames(1)
		_dark = false
		var tag: String = ""
		if trail.get("_on_branch") == true and shot.is_empty(): tag = "1_turned_off"
		elif early != null and early.call("holds_him") and shot.size() == 1: tag = "2_stopped"
		elif early != null and early.call("turns_him") and shot.size() == 2: tag = "3_brought_round"
		elif early != null and shot.size() == 3 and not early.call("turns_him"): tag = "4_led_back"
		if tag != "":
			shot.append(tag)
			await _frames(24 if tag != "1_turned_off" else 8)
			RenderingServer.render_loop_enabled = true
			for j in 2: await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/branch_%s.png" % [_out, tag])
			if shot.size() == 4: return


## The river battle won and the road room not built: what stands at the claim office, from down the road and from the saddle in front of it.
func _open_road(trail: LakeTrailChamber) -> void:
	_s.armory.mark_river_won()
	trail._place_at_distance(Ep2LakeRoad.FORK_S - 5.0)
	trail._in_departure_area = false
	await _frames(4)
	trail._turn_off_to_auction()
	for at in [30.0, Ep2AuctionEarly.STOP_S - 25.0, Ep2AuctionEarly.STOP_S - 4.0]:
		trail._player_pos = Ep2AuctionEarly.to_trail(Vector2(at, 0.0))
		trail._look_yaw = AuctionRoadChamber.ROAD_YAW
		trail._travel_yaw = AuctionRoadChamber.ROAD_YAW
		trail._look_pitch = -0.05
		_dark = true
		await _frames(6)
		_dark = false
		print("ONE_WORLD open at %.0f: on the branch %s, room %s" % [trail.branch_s(), trail._on_branch, _s.get_active().name])
		RenderingServer.render_loop_enabled = true
		for j in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/open_%03d.png" % [_out, int(at)])


func _road_x(w: Node, z: float) -> float:
	var best := 0.0
	var d := INF
	for q in w.get("_ride_pts"):
		if absf(q.z - z) < d:
			d = absf(q.z - z)
			best = q.x
	return best


func _frames(n: int) -> void:
	for i in n:
		RenderingServer.render_loop_enabled = (i >= n - 6 or i % 15 == 0) and not _dark      # waiting frames are not drawn: only the warm-up's and the shot's
		if _live:
			await get_tree().process_frame
			continue
		var a: Node = _s.get_active()
		a.set_physics_process(false)
		_s.step(DT)
		_s.world_routes.tick(_s, DT)
		await get_tree().process_frame


func _forest_line(tag: String) -> void:
	for id in _s.world_routes.rooms.keys() + ["ACTIVE"]:
		var room: Node = _s.get_active() if id == "ACTIVE" else _s.world_routes.rooms[id].node
		var n := {}
		for c in room.find_children("*", "MultiMeshInstance3D", true, false):
			var k: String = str(c.name).get_slice("_", 0)
			if k == "" or k.begins_with("@"): k = "unnamed"
			k = str(c.get_parent().name) + "/" + k
			var g := c as MultiMeshInstance3D
			var e: Array = n.get_or_add(k, [0, 0, 0, {}])
			e[0] += 1
			e[1] += 1 if g.is_visible_in_tree() else 0
			e[2] += g.multimesh.instance_count
			e[3][g.layers] = int(e[3].get(g.layers, 0)) + 1
		var out := {}
		for k in n:
			if "Forest" in k or "Ranch" in k or k == "Visuals/unnamed" or n[k][3].has(Ep2LookWarm.HIDDEN_LAYER): out[k] = n[k]
		print("FOREST ", tag, " ", id, " ", room.name, " [slices, drawn, instances, layers] ", out)


func _look_round(r: Node, tag: String) -> void:
	if not _shots: return
	RenderingServer.render_loop_enabled = true
	var y: float = r.get("_look_yaw")
	var deg := 0.0
	while deg < 359.0:
		r.set("_look_yaw", wrapf(deg_to_rad(deg), -PI, PI))
		r.set("_look_pitch", 0.0)
		if r.has_method("_update_camera"): r.call("_update_camera", 0.0)
		for j in 2: await RenderingServer.frame_post_draw
		if OS.has_feature("web"):                    # the page driving the browser takes the picture when it reads this line
			print("SHOT %s_%03d" % [tag, int(deg)])
			await get_tree().create_timer(3.0).timeout
			deg += _step
			continue
		get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [_out, tag, int(deg)])
		deg += _step
	r.set("_look_yaw", y)
