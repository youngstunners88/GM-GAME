extends Node
## F9 (FIX THE SHIT 1): the founder's ride to the auction grounds, frame by frame, from the rider's eye.
## The road room is built and the lake trail adopted at the fork exactly as world_routes does it (adopt_trail), the camera rides the trail
## from its departure end to the fork and then the road to the gate at MOUNTED_EYE, looking where a rider looks (along the way, a little
## down), every STEP metres. Beside each frame it writes the screen rect of every landmark oak's crown (near and far LOD) so
## tools/ep2_map/f9_ride_frames.py can measure "the trees half appear" (crown holes, pop at the LOD hand-over) and flag frames where the
## eye is inside geometry ("riding through a mountain").
##
##   xvfb-run -a -s "-screen 0 1280x720x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility \
##       --fixed-fps 30 --path . res://tools/ep2_shots/auction_road_ride.tscn -- out=.farm/f9/ride [step=10] [from=trail|fork|gate150]
## from=gate150 rides only the last 150 m to the gate (the oak check the brief asks for: every 10 m from 150 m down to the gate).
## NOTE: run with a real renderer (xvfb + gl_compatibility); --headless renders nothing.

var _out := ".farm/f9/ride"
var _step := 10.0
var _from := "trail"
var _rects: Array = []


func _shot(name: String) -> void:
	for j in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name])


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("step="): _step = float(a.substr(5))
		elif a.begins_with("from="): _from = a.substr(5)
	DirAccess.make_dir_recursive_absolute(_out)
	var road: AuctionRoadChamber = load("res://src/episode2/chamber/auction_road.tscn").instantiate() as AuctionRoadChamber
	add_child(road)
	road.set_physics_process(false)
	road.setup(0, [], 0)
	road.set_process(false)
	var trail: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate() as LakeTrailChamber
	add_child(trail)
	trail.set_physics_process(false)
	trail.setup(0, [], 0)
	trail.set_process(false)
	await _lake_preview(trail)
	await get_tree().process_frame
	road.adopt_trail(trail)                        # the session's own hand-over: the trail's visuals stand behind him in the road's world
	for layer in find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	for c in find_children("*", "Camera3D", true, false):
		(c as Camera3D).current = false
	var cam := Camera3D.new()
	cam.fov = 75.0
	cam.far = 3000.0
	road.add_child(cam)
	cam.current = true
	var oaks: Array = road.house().oaks if road.house() != null else []
	# the path: the trail's own centre line to the fork (road frame), then the road to the gate
	var path: Array = []
	if _from == "trail":
		var to_road: Transform3D = AuctionRoadChamber.trail_xform()
		for p in trail.get("_route_pts"):
			var q: Vector3 = to_road * (p as Vector3)
			if road.road_s(q) > AuctionRoadChamber.START_S: break     # past the fork: the road takes over
			path.append(Vector3(q.x, 0, q.z))
	var s0: float = AuctionRoadChamber.START_S if _from != "gate150" else AuctionRoadChamber.ARRIVE_S - 150.0
	var s: float = s0
	while s <= AuctionRoadChamber.ARRIVE_S + 0.1:
		path.append(road.at(s))
		s += 1.0
	var walked: float = 0.0
	var next_at: float = 0.0
	var n: int = 0
	for i in range(1, path.size()):
		var a: Vector3 = path[i - 1]
		var b: Vector3 = path[i]
		walked += a.distance_to(b)
		if walked < next_at: continue
		next_at += _step
		var ahead: Vector3 = path[mini(i + 8, path.size() - 1)]
		if ahead.distance_to(b) < 0.5: ahead = b + (b - a).normalized() * 8.0
		cam.global_position = b + Vector3(0, AuctionRoadChamber.MOUNTED_EYE, 0)
		cam.look_at(Vector3(ahead.x, AuctionRoadChamber.MOUNTED_EYE - 0.6, ahead.z), Vector3.UP)
		var name := "ride_%03d" % n
		await _shot(name)
		var row := {"frame": name + ".png", "walked_m": snappedf(walked, 0.1), "road_s": snappedf(road.road_s(b), 0.1), "oaks": []}
		for oak in oaks:
			var o := oak as Node3D
			row["oaks"].append({"name": o.name, "dist_m": snappedf(o.global_position.distance_to(cam.global_position), 0.1),
				"rect": _screen_rect(cam, o, "OakCrown"), "rect_far": _screen_rect(cam, o, "OakCrownFar")})
		_rects.append(row)
		n += 1
	var f := FileAccess.open(_out + "/ride.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"step": _step, "from": _from, "frames": _rects}))
	f.close()
	print("F9_RIDE_DONE frames=%d out=%s" % [n, _out])
	get_tree().quit()


## The crown's bounding box projected to the screen: [x0, y0, x1, y1] in pixels, or [] if behind the camera.
func _screen_rect(cam: Camera3D, oak: Node3D, child: String) -> Array:
	var mi := oak.get_node_or_null(child) as MeshInstance3D
	if mi == null or mi.mesh == null: return []
	var box: AABB = mi.mesh.get_aabb()
	var x0 := INF
	var y0 := INF
	var x1 := -INF
	var y1 := -INF
	for i in 8:
		var w: Vector3 = mi.global_transform * box.get_endpoint(i)
		if cam.is_position_behind(w): return []
		var p: Vector2 = cam.unproject_position(w)
		x0 = minf(x0, p.x); y0 = minf(y0, p.y); x1 = maxf(x1, p.x); y1 = maxf(y1, p.y)
	return [roundi(x0), roundi(y0), roundi(x1), roundi(y1)]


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
