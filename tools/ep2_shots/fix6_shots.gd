extends Node
## FIX THE SHIT 6 (2026-12-17): one frame per item at the founder's framing, for the ep2-reference-match-loop boards.
##   xvfb-run -a -s "-screen 0 1200x632x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility \
##       --resolution 1200x632 --path . res://tools/ep2_shots/fix6_shots.tscn -- out=docs/captures/fix-the-shit-6/raw items=L5,L7,L8,L9,L6
## L5  Logan's Lake on arrival with the trail lent behind him (K8): the shore, the grass, Logan's jetty.
## L7  the claim wagon from the road, mounted, ~12 m short of it.
## L8  the two landmark oaks from the road, ~40 m short of the gate; L8_close / L8_close_b: under each crown (the apples).
## L9  the hall's porch: the gold-Tommy door guard beside the door, from the porch steps.
## L6  Fort Knox on its plateau from the town's south road.
## L2  the drop-off notice board from behind / beside, where the founder stood.
## NOTE: needs a real renderer (xvfb + gl_compatibility); --headless renders nothing.

var _out := "docs/captures/fix-the-shit-6/raw"
var _items: PackedStringArray = ["L5", "L7", "L8", "L9", "L6", "L2"]
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("items="): _items = a.substr(6).split(",")
	DirAccess.make_dir_recursive_absolute(_out)
	for it in _items:
		match it:
			"L5": await _lake()
			"L7": await _road("L7", AuctionRoadChamber.CLAIM_S - 7.0, -1.2, AuctionRoadChamber.CLAIM_S, 0.4, AuctionRoadChamber.MOUNTED_EYE, 1.0)
			"L8": await _road("L8", AuctionRoadChamber.ARRIVE_S - 45.0, 0.0, AuctionRoadChamber.ARRIVE_S + 10.0, 0.0, AuctionRoadChamber.MOUNTED_EYE, 6.0)
			# the apples, closer: riding up beside each oak (house-local trunks (-18.5, -49) and (19.5, -39.5); the gate is at z -44)
			"L8_close": await _road("L8_close_a", AuctionRoadChamber.ARRIVE_S - 9.0, -8.0, AuctionRoadChamber.ARRIVE_S + 1.0, -18.5, 1.7, 4.2)
			"L8_close_b": await _road("L8_close_b", AuctionRoadChamber.ARRIVE_S - 9.0, 8.0, AuctionRoadChamber.ARRIVE_S + 1.0, 18.5, 1.7, 4.2)
			"L9": await _road("L9", AuctionRoadChamber.PORCH_S - 1.4, 0.3, AuctionRoadChamber.PORCH_S + 1.3, -2.6, 1.6, 0.9)
			"L6": await _town("L6", Vector3(-30.0, 1.6, 1500.0), Ep2GoldTown.FORT_POS + Vector3(0, 22, 15))
			"L2": await _town("L2", Ep2TownPosters.BOARD_POS + Vector3(-1.8, 1.6, -4.2), Ep2TownPosters.BOARD_POS + Vector3(0.2, 1.3, 1.5))
	get_tree().quit()


func _camera() -> Camera3D:
	for c in find_children("*", "Camera3D", true, false):
		(c as Camera3D).current = false
	for layer in find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	if _cam == null:
		_cam = Camera3D.new()
		_cam.fov = 75.0
		_cam.far = 4000.0
		add_child(_cam)
	_cam.current = true
	return _cam


func _shot(name: String) -> void:
	for j in 8:
		await RenderingServer.frame_post_draw
	var path := "%s/%s.png" % [_out, name]
	get_viewport().get_texture().get_image().save_png(path)
	print("SHOT ", path)


func _lake() -> void:
	var trail: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate() as LakeTrailChamber
	add_child(trail)
	trail.set_physics_process(false)
	trail.setup(0, [], 0)
	trail.set_process(false)
	var lake: LogansLakeChamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate() as LogansLakeChamber
	add_child(lake)
	lake.set_physics_process(false)
	lake.setup(0, [], 0)
	lake.set_process(false)
	await get_tree().process_frame
	lake.adopt_trail(trail)                     # K8, exactly as Ep2WorldRoutes does on arrival
	var cam := _camera()
	var lf: Transform3D = (lake.get("_visuals") as Node3D).global_transform
	cam.global_position = lf * (LogansLakeChamber.SPAWN + Vector3(0, 1.7, 0))     # his frame: standing at the arrival, Logan ahead
	cam.look_at(lf * (LogansLakeChamber.LOGAN_MARK + Vector3(0, 0.6, 0)), Vector3.UP)
	await _shot("L5_lake_arrival")
	cam.global_position = lf * (LogansLakeChamber.SPAWN + Vector3(0, 2.3, -10.0))  # riding in, the trail behind him lent (K8)
	cam.look_at(lf * (LogansLakeChamber.LOGAN_MARK + Vector3(0, 0.3, 0)), Vector3.UP)
	await _shot("L5_lake_ride_in")
	lake.return_trail()
	lake.queue_free()
	trail.queue_free()
	await get_tree().process_frame


var _road_room: AuctionRoadChamber
func _road(name: String, s: float, d: float, look_s: float, look_d: float, eye_h: float, look_h: float) -> void:
	if _road_room == null:
		_road_room = load("res://src/episode2/chamber/auction_road.tscn").instantiate() as AuctionRoadChamber
		add_child(_road_room)
		_road_room.set_physics_process(false)
		_road_room.setup(0, [], 0)
		for i in 10:                             # the hall's slices (oaks, people) build over a few frames
			if _road_room.has_method("_process"):
				_road_room._process(1.0 / 60.0)
			await get_tree().process_frame
		_road_room.set_process(false)
		if _road_room.guards.is_empty():
			_road_room._build_people()
		for i in 90:
			await get_tree().process_frame
	var cam := _camera()
	var v: Node3D = _road_room.get("_visuals")
	cam.global_position = v.global_transform * (_road_room.at(s, d) + Vector3(0, eye_h, 0))
	cam.look_at(v.global_transform * (_road_room.at(look_s, look_d) + Vector3(0, look_h, 0)), Vector3.UP)
	await _shot(name)


var _town_root: Node3D
func _town(name: String, eye: Vector3, target: Vector3) -> void:
	if _town_root == null:
		var town: Node3D = load("res://src/episode2/chamber/gold_town.tscn").instantiate() as Node3D
		add_child(town)
		town.set_physics_process(false)
		if town.has_method("setup"):
			town.setup(0, [], 0)
		town.set_process(false)
		_town_root = town
		for i in 10:
			await get_tree().process_frame
	var cam := _camera()
	cam.global_position = eye
	cam.look_at(target, Vector3.UP)
	await _shot(name)
