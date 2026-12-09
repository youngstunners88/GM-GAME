extends Node
## F9 (FIX THE SHIT 1): the founder's ride to the auction grounds on the REAL session path - no rooms assembled by hand.
## Ep2SessionRoot runs as in the game (its own _process, world_routes hand-overs, prebuilds, preview_lake / preview_road): Logan's Lake
## after Day 88 (Ep2Playtest.AUCTION) -> mount the horse -> ride out of the lake -> the lake trail (built behind the lake, started at its lake
## end) -> back down the trail to the fork -> steer onto the branch -> the auction road room -> the gate. The probe only presses the stick
## (set_move_input) and turns the head (_look_yaw), as a player does. A frame is saved every STEP metres ridden, in the ride.json format of
## tools/ep2_shots/auction_road_ride.gd, so tools/ep2_map/f9_ride_frames.py reads it unchanged.
##
##   xvfb-run -a -s "-screen 0 1280x720x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility \
##       --fixed-fps 30 --resolution 640x360 --path . res://tools/ep2_shots/f9_session_ride.tscn -- out=.farm/f9/session [step=10]
##       [line=centre|left|right|wander] [scale=3]   (scale = Engine.time_scale: the ride in a third of the frames; software GL is slow)
## line: centre = the road's centre line; left/right = the road corridor's edges (d = -/+ EDGE); wander = weaves edge to edge on the road
## (a player cutting across the open ground towards the hall he can see). On the trail the horse keeps its lane (the trail is a ridden lane).
## The frame name carries the room it was taken in; ride.json rows add "room", "d" and "world" for each frame.

const EDGE := 20.0
const MAX_RIDE_S := 600.0                         # a safety stop: ten minutes of game time

var _out := ".farm/f9/session"
var _step := 10.0
var _line := "centre"
var _s: Ep2SessionRoot
var _phase := "lake_settle"
var _t := 0.0
var _frames := 0
var _rows: Array = []
var _walked := 0.0
var _next_at := 0.0
var _last_pos := Vector3.INF
var _last_room := ""
var _busy := false
var _log: Array = []
## A continuous run rode the trail INTO the lake before Day 88, so its trail carries the copy of the lake (preview_lake, "ActualLogansLake")
## when he rides back out. The AUCTION preset builds the trail fresh at its lake end without it; lakecopy=1 (the default) gives the fresh
## trail the copy from the parked lake, as the continuous run has it. lakecopy=0 rides a run Continued from a save at the lake.
var _lake_copy := true
var _copied := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("step="): _step = float(a.substr(5))
		elif a.begins_with("line="): _line = a.substr(5)
		elif a.begins_with("scale="): Engine.time_scale = float(a.substr(6))
		elif a.begins_with("lakecopy="): _lake_copy = a.substr(9) != "0"
	DirAccess.make_dir_recursive_absolute(_out)
	_s = Ep2SessionRoot.new()
	add_child(_s)
	_s.configure(Episode2Tracks.LEGS, true)
	_s.start_playtest(Ep2Playtest.AUCTION)


func _room() -> Node:
	return _s.get_active()


func _room_id(r: Node) -> String:
	return str(r.call("_chamber_id")) if r != null and r.has_method("_chamber_id") else str(r)


func _note(msg: String) -> void:
	_log.append("%.1f s %s" % [_t, msg])
	print("F9_SESSION ", _log[-1])


## The rider's position in the auction ROAD frame (s along the road from the fork, d to its right), from whichever room he is in.
func _road_frame(r: Node, p: Vector3) -> Vector2:
	var fwd := Vector3(sin(AuctionRoadChamber.ROAD_YAW), 0.0, cos(AuctionRoadChamber.ROAD_YAW))
	var right := Vector3(cos(AuctionRoadChamber.ROAD_YAW), 0.0, -sin(AuctionRoadChamber.ROAD_YAW))
	var q := p
	if r is LakeTrailChamber:
		q = AuctionRoadChamber.from_trail(p)
	elif not (r is AuctionRoadChamber):
		return Vector2(INF, INF)
	return Vector2(q.dot(fwd), q.dot(right))


func _process(delta: float) -> void:
	_t += delta
	if _busy:
		return
	if _t > MAX_RIDE_S and _phase != "lake_mounting":
		_note("timeout in phase " + _phase)
		_finish(1)
		return
	var r: Node = _room()
	if r == null:
		return
	var id := _room_id(r)
	if id != _last_room:
		_note("room -> " + id + " at " + str(r.get("_player_pos")))
		_last_room = id
		_last_pos = Vector3.INF
	match _phase:
		"lake_settle":
			if r is LogansLakeChamber and _t > 1.5:
				var lake := r as LogansLakeChamber
				lake._player_pos = lake.get_horse_node().position + Vector3(-1.2, 0, 0)
				var ok: bool = lake.start_rig()
				_note("lake start_rig -> %s riding=%s" % [ok, lake.get("_riding")])
				_phase = "lake_mounting"
				_t = 0.0
		"lake_mounting":
			if _t > 2.5:
				_phase = "lake_out"
		"lake_out":
			if r is LogansLakeChamber:
				# out of the lake by its trail mouth (world_routes: p.z < SPAWN.z - 0.7)
				_steer(r, LogansLakeChamber.SPAWN + Vector3(0, 0, -30.0), 1.0, 0.0)
			elif r is LakeTrailChamber:
				_phase = "trail"
		"trail":
			if r is LakeTrailChamber:
				var tr := r as LakeTrailChamber
				if _lake_copy and _copied < 80:
					var lake: Node = _s.world_routes.rooms.get("logans_lake", {}).get("node", null)
					if lake == null or not is_instance_valid(lake):
						lake = _spare_lake()
					tr.preview_lake(lake)
					_copied += 1
					if _copied == 80: _note("lake copy made: %s" % (tr.get("_lake_preview") != null))
				var rs: float = float(tr.get("_route_s"))
				var target: Vector3 = tr._route_sample(maxf(0.0, rs - 12.0))[0]
				var lane_x: float = 0.0
				if absf(rs - Ep2LakeRoad.FORK_S) < 30.0:
					# steer out onto the branch (the fork's side of the lane)
					var side: float = tr._fork_side()
					lane_x = side
				_steer(r, target, 1.0, lane_x)
				if rs < Ep2LakeRoad.FORK_S - 40.0:
					_note("missed the fork at route_s %.1f lane %.2f open=%s" % [rs, tr.get("_lane"), tr.get("auction_fork_open")])
					_finish(1)
					return
			elif r is AuctionRoadChamber:
				_phase = "road"
		"road":
			if r is AuctionRoadChamber:
				var road := r as AuctionRoadChamber
				var p: Vector3 = road.get("_player_pos")
				var s: float = road.road_s(p)
				var d_want: float = 0.0
				if _line == "left": d_want = -EDGE
				elif _line == "right": d_want = EDGE
				elif _line == "wander": d_want = EDGE * sin(s / 45.0)
				if not road.claim_done() and s > AuctionRoadChamber.CLAIM_S - 30.0:
					d_want = 0.0                          # as a rider would: over to the clerk at the wagon to show the papers (the CLAIM beat)
				if road._beat == AuctionRoadChamber.Beat.CLAIM and road._claim_line < 0 and road._can_talk():
					road.start_rig()                  # "Show your papers [E]": the claim clerk's talk; the wagon rolls off the road after it
					_note("papers shown at s %.1f" % s)
				var aim: Vector3 = road.at(s + 14.0, d_want if s > 6.0 else 0.0)
				_steer(r, aim, 1.0, 0.0)
				if s >= AuctionRoadChamber.ARRIVE_S - 2.0 or bool(road.get("_arrived")):
					_note("at the gate s %.1f" % s)
					_finish(0)
					return
	_track(r)


## The session frees the lake it built the trail from (a run loaded at the lake); a continuous run's trail copied the lake it prebuilt on
## the way in. The copy is made from a Logan's Lake built here, hidden, as auction_road_ride.gd does it.
var _lake_spare: Node = null
func _spare_lake() -> Node:
	if _lake_spare == null:
		_lake_spare = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
		var hold := SubViewport.new()                  # its own world: the spare lake's sky and light never touch the ride's frame
		hold.own_world_3d = true
		hold.render_target_update_mode = SubViewport.UPDATE_DISABLED
		hold.size = Vector2i(8, 8)
		add_child(hold)
		hold.add_child(_lake_spare)
		_lake_spare.set_physics_process(false)
		_lake_spare.setup(0, [], 0)
		_lake_spare.set_process(false)
	return _lake_spare


## Press forward, turn the head toward `target` (the room's own frame), x = the stick's sideways push.
func _steer(r: Node, target: Vector3, fwd: float, x: float) -> void:
	var p: Vector3 = r.get("_player_pos")
	var to := target - p
	if Vector2(to.x, to.z).length() > 0.3:
		r.set("_look_yaw", atan2(to.x, to.z))
	r.set("_look_pitch", -0.08)
	r.call("set_move_input", Vector2(x, fwd), false)


func _track(r: Node) -> void:
	if r is LogansLakeChamber:
		return
	var p: Vector3 = r.get("_player_pos")
	if _last_pos != Vector3.INF:
		_walked += Vector2(p.x - _last_pos.x, p.z - _last_pos.z).length()
	_last_pos = p
	if _walked >= _next_at:
		_next_at += _step
		_shot(r, p)


func _shot(r: Node, p: Vector3) -> void:
	_busy = true
	var name := "ride_%03d" % _frames
	_frames += 1
	var sd := _road_frame(r, p)
	for j in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	var row := {"frame": name + ".png", "walked_m": snappedf(_walked, 0.1), "road_s": snappedf(sd.x, 0.1), "d": snappedf(sd.y, 0.1),
		"room": _room_id(r), "world": [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)], "oaks": []}
	var road: AuctionRoadChamber = _s.world_routes.rooms.get("auction_road", {}).get("node", null) as AuctionRoadChamber
	if road == null and _s.get("_pb_node") is AuctionRoadChamber: road = _s.get("_pb_node")
	if r is AuctionRoadChamber: road = r
	var cam: Camera3D = r.get("_camera")
	if cam != null:
		var vs: Vector2 = cam.get_viewport().get_visible_rect().size      # the crown boxes are in the camera's viewport; the PNG is the window's
		row["view"] = [roundi(vs.x), roundi(vs.y)]
	if road != null and road.house() != null and cam != null:
		for oak in road.house().oaks:
			var o := oak as Node3D
			# the oak where this room draws it: in the trail that is its RoadAhead copy, at the same place in the world
			var at_room: Vector3 = _room_xf(r, road) * road.global_transform.affine_inverse() * o.global_position
			row["oaks"].append({"name": o.name, "dist_m": snappedf(at_room.distance_to(cam.global_position), 0.1),
				"rect": _rect(cam, o, "OakCrown", r, road), "rect_far": _rect(cam, o, "OakCrownFar", r, road)})
	_rows.append(row)
	_busy = false


## The crown's box on screen from the room's camera (the oak is mapped into the room's frame when the room is the trail).
func _rect(cam: Camera3D, oak: Node3D, child: String, r: Node, road: Node3D) -> Array:
	var mi := oak.get_node_or_null(child) as MeshInstance3D
	if mi == null or mi.mesh == null: return []
	var box: AABB = mi.mesh.get_aabb()
	var x0 := INF
	var y0 := INF
	var x1 := -INF
	var y1 := -INF
	var xf: Transform3D = _room_xf(r, road) * road.global_transform.affine_inverse() * mi.global_transform
	for i in 8:
		var w: Vector3 = xf * box.get_endpoint(i)
		if cam.is_position_behind(w): return []
		var q: Vector2 = cam.unproject_position(w)
		x0 = minf(x0, q.x); y0 = minf(y0, q.y); x1 = maxf(x1, q.x); y1 = maxf(y1, q.y)
	return [roundi(x0), roundi(y0), roundi(x1), roundi(y1)]


## Road-room local -> the room's global frame (the trail draws the road at trail_xform's inverse: its RoadAhead copy).
func _room_xf(r: Node, _road: Node3D) -> Transform3D:
	var xf: Transform3D = (r as Node3D).global_transform
	if r is LakeTrailChamber:
		xf = xf * AuctionRoadChamber.trail_xform().affine_inverse()
	return xf


## The oak's LOD hand-over distance as the streamed script declares it (0 = one tree at every distance).
func _lod_far() -> float:
	var path := "res://src/episode2/extras/auction/oak/auction_oak.gd"
	var sc: Script = load(path) if ResourceLoader.exists(path) else null
	return float(sc.get_script_constant_map().get("LOD_FAR", 60.0)) if sc != null else 60.0


func _finish(code: int) -> void:
	set_process(false)
	var f := FileAccess.open(_out + "/ride.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"step": _step, "from": "session", "line": _line, "frames": _rows, "log": _log,
		"lod_far": _lod_far()}, "  "))
	f.close()
	print("F9_SESSION_RIDE_DONE frames=%d code=%d out=%s" % [_frames, code, _out])
	get_tree().quit(code)
