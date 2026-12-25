extends Node
## The road to the auction from the rider's own camera, with the room running: the claim wagon's two certificate men and their trees,
## the papers shown at the wagon, the road's dressing and the left-hand skyline. One PNG per shot.
##
##   xvfb-run -a -s "-screen 0 1280x720x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility \
##       --path . res://tools/ep2_shots/auction_road_dress_shot.tscn -- out=.farm/road_dress [only=claim|road|skyline|door] [at=220:110,110:-62]
## NOTE: needs a real renderer (xvfb + gl_compatibility); --headless renders nothing.

var _out := ".farm/road_dress"
var _only := ""
var _at: Array = [[5.0, 0.0], [5.0, 62.0], [5.0, -62.0], [110.0, 85.0], [110.0, -62.0], [220.0, 110.0], [220.0, 0.0], [290.0, 0.0], [318.0, 22.0]]   # skyline views: [road s, yaw off the road]
var road: AuctionRoadChamber


func _shot(name: String) -> void:
	for j in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("SHOT ", name)


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()


func _place(s: float, d: float, yaw_off_deg: float, pitch: float = -0.05) -> void:
	road.set("_player_pos", road.at(s, d))
	road.set("_look_yaw", AuctionRoadChamber.ROAD_YAW + deg_to_rad(yaw_off_deg))
	road.set("_look_pitch", pitch)
	var mine: Camera3D = road.get("_camera")
	for c in get_tree().root.find_children("*", "Camera3D", true, false):
		if c != mine:
			(c as Camera3D).current = false
	mine.current = true


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("only="): _only = a.substr(5)
		elif a.begins_with("at="):
			_at = []
			for v in a.substr(3).split(","): _at.append([float(v.get_slice(":", 0)), float(v.get_slice(":", 1))])
	DirAccess.make_dir_recursive_absolute(_out)
	get_viewport().disable_3d = true                  # nothing is drawn while the rooms build: a software renderer spends seconds a frame
	road = load("res://src/episode2/chamber/auction_road.tscn").instantiate() as AuctionRoadChamber
	add_child(road)
	road.setup(0, [], 0)
	var trail: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate() as LakeTrailChamber
	add_child(trail)
	trail.set_physics_process(false)
	trail.setup(0, [], 0)
	trail.set_process(false)
	await _lake_preview(trail)
	await get_tree().process_frame
	road.adopt_trail(trail)
	for layer in trail.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	for c in trail.find_children("*", "Camera3D", true, false):
		(c as Camera3D).current = false
	if _only == "probe":
		var pts: Array = trail.get("_route_pts")
		for i in range(0, pts.size(), maxi(1, pts.size() / 12)):
			var q: Vector3 = AuctionRoadChamber.trail_xform() * (pts[i] as Vector3)
			print("TRAIL_PT s=%.0f d=%.0f" % [road.road_s(q), q.dot(Vector3(cos(AuctionRoadChamber.ROAD_YAW), 0, -sin(AuctionRoadChamber.ROAD_YAW)))])
		for n in trail.find_children("*", "Node3D", false, false):
			pass
		var vis: Node = trail.get("_visuals")
		for c in vis.get_children():
			if c is Node3D:
				var q2: Vector3 = AuctionRoadChamber.trail_xform() * (c as Node3D).global_position
				print("TRAIL_NODE %s s=%.0f d=%.0f" % [c.name, road.road_s(q2), q2.dot(Vector3(cos(AuctionRoadChamber.ROAD_YAW), 0, -sin(AuctionRoadChamber.ROAD_YAW)))])
		var rgt := Vector3(cos(AuctionRoadChamber.ROAD_YAW), 0, -sin(AuctionRoadChamber.ROAD_YAW))
		for gi in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			var g: GeometryInstance3D = gi
			var box: AABB = g.get_aabb()
			var c: Vector3 = AuctionRoadChamber.trail_xform() * (g.global_transform * box.get_center()) if trail.is_ancestor_of(g) else g.global_transform * box.get_center()
			var dd: float = c.dot(rgt)
			if dd < -250.0 and box.size.length() > 1.0:
				print("LEFT_GEOM %s s=%.0f d=%.0f size=%.0f path=%s" % [g.name, road.road_s(c), dd, (g.global_transform.basis * box.size).length(), get_path_to(g)])
		get_tree().quit()
		return
	# let the room finish its build slices and stream its people in
	await _wait(6.0)
	road.set("walk_speed", 0.0)
	get_viewport().disable_3d = false
	if _only == "" or _only == "road":
		for row in [[20.0, 0.0, 0.0, "road_020"], [60.0, 0.0, 0.0, "road_060"], [60.0, 0.0, 70.0, "road_060_left"], [60.0, 0.0, -70.0, "road_060_right"],
				[200.0, 0.0, 0.0, "road_200"], [200.0, 0.0, 70.0, "road_200_left"], [200.0, 0.0, -70.0, "road_200_right"], [120.0, 0.0, 35.0, "road_120_halfleft"], [290.0, 0.0, 0.0, "road_290"],
				[330.0, 0.0, 0.0, "road_330"]]:
			_place(row[0], row[1], row[2])
			await _wait(0.6)
			await _shot(row[3])
	# the mountains that stand beside the road and the grounds' oaks, from the saddle: ahead, left (the lake's hills), right (the town's mesas)
	if _only == "skyline":
		for row in _at:
			_place(row[0], 0.0, row[1], 0.06)
			await _wait(0.4)
			await _shot("sky_%03d_%+04d" % [int(row[0]), int(row[1])])
	if _only == "" or _only == "claim":
		_place(AuctionRoadChamber.CLAIM_S - 22.0, 0.0, 0.0)
		await _wait(1.0)
		await _shot("claim_far")
		_place(AuctionRoadChamber.CLAIM_S - 5.0, 0.0, 0.0, -0.08)
		await _wait(1.5)
		await _shot("claim_near_idle")
		road.call("start_rig")
		for i in 10:
			await _wait(1.6)
			await _shot("claim_talk_%02d" % i)
	if _only == "" or _only == "door":
		_place(AuctionRoadChamber.PORCH_S - 12.0, 0.0, 0.0)
		await _wait(1.5)
		var house: Ep2AuctionHouse = road.house()
		var t := 0.0
		while (house == null or not house.built) and t < 30.0:
			await _wait(0.5)
			t += 0.5
			house = road.house()
		await _shot("door_far")
		_place(AuctionRoadChamber.PORCH_S - 1.6, 0.9, 33.0, -0.02)
		for i in 7:
			await _wait(0.7)
			await _shot("door_%02d" % i)
	print("ROAD_DRESS_DONE out=", _out)
	get_tree().quit()


## The session copies Logan's Lake (its hills included) into the trail one root per frame; the road carries it on at the fork.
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
	for layer in lake.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	lake.process_mode = Node.PROCESS_MODE_DISABLED
