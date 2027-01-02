extends Node
## Pictures of GoldMine Station, the carriage road and the cemetery beside it, from the rider's and the visitor's eye.
##   xvfb-run -a -s "-screen 0 960x540x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility \
##       --path . res://tools/ep2_shots/station_shot.tscn -- out=.farm/station [only=name]
## Needs a real renderer (xvfb + gl_compatibility); --headless renders nothing.

var _out := ".farm/station"
var _only := ""
var road: AuctionRoadChamber
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("only="): _only = a.substr(5)
	DirAccess.make_dir_recursive_absolute(_out)
	get_viewport().disable_3d = true
	road = load("res://src/episode2/chamber/auction_road.tscn").instantiate() as AuctionRoadChamber
	add_child(road)
	road.setup(0, [], 0)
	road.step(1.0 / 60.0)
	road.set_process(false)
	road.set_physics_process(false)
	road._hud_layer.visible = false
	for layer in road.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	_cam = Camera3D.new()
	_cam.fov = 58.0
	_cam.far = 3000.0
	add_child(_cam)
	var t0: int = Time.get_ticks_msec()
	while (road.find_child("GoldMineStation", true, false) == null or road.find_child("Cemetery", true, false) == null
			or road.find_child("StationRoadRibbon", true, false) == null) and Time.get_ticks_msec() - t0 < 180000:
		await get_tree().process_frame
	for i in 20:
		await get_tree().process_frame
	print("BUILD DONE in %d ms" % (Time.get_ticks_msec() - t0))
	get_viewport().disable_3d = false
	var house: Transform3D = Ep2BurialDetail.frame_of(road) * Ep2Cemetery.house_xform()
	var yard: Transform3D = house * Ep2Cemetery.yard_xform()
	var st: Transform3D = house * Transform3D(Basis.IDENTITY, Ep2TrainStation.FRAME)
	# [name, eye, look, fov, frame]
	var shots: Array = [
		["approach_road", house * Vector3(98.0, 2.1, 136.0), house * Vector3(146.0, 5.0, 198.0), 56.0, house],
		["approach_cemetery", house * Vector3(92.0, 2.0, 128.0), house * Vector3(95.0, 2.6, 155.0), 58.0, house],
		["cemetery_gate", yard * Vector3(0.0, 1.8, -13.0), yard * Vector3(0.0, 2.6, 9.0), 58.0, yard],
		["cemetery_yard", yard * Vector3(8.5, 2.2, 1.0), yard * Vector3(-5.0, 1.4, 20.0), 62.0, yard],
		["cemetery_back", yard * Vector3(1.4, 1.8, 5.0), yard * Vector3(-2.0, 2.0, 24.0), 62.0, yard],
		["station_forecourt", house * Vector3(135.0, 2.0, 184.0), house * Vector3(149.0, 4.0, 201.0), 60.0, house],
		["station_depot", st * Vector3(1.0, 2.3, 1.0), st * Vector3(-8.75, 3.4, -3.0), 62.0, st],
		["station_platform", st * Vector3(4.0, 2.4, 1.0), st * Vector3(-11.0, 2.8, 3.6), 60.0, st],
		["station_west", st * Vector3(-25.0, 2.4, -9.0), st * Vector3(-8.0, 3.6, -2.0), 60.0, st],
		["station_tower", st * Vector3(2.0, 2.2, -15.0), st * Vector3(16.0, 6.5, -5.0), 62.0, st],
		["station_train", st * Vector3(7.0, 2.4, -12.5), st * Vector3(-11.0, 3.2, 4.0), 58.0, st],
		["station_back", st * Vector3(-19.0, 2.2, -14.0), st * Vector3(-8.75, 3.2, -7.85), 60.0, st],
		["tower_close", st * Vector3(10.5, 5.0, -14.0), st * Vector3(18.4, 8.4, -7.6), 50.0, st],
		["cemetery_cypress", yard * Vector3(4.0, 1.7, 19.0), yard * Vector3(-2.0, 3.6, 31.0), 58.0, yard],
		["from_porch", house * Vector3(0.0, 2.4, -12.0), house * Vector3(150.0, 4.0, 201.0), 36.0, house],
		["station_to_cemetery", st * Vector3(-12.0, 2.4, -10.0), house * Vector3(93.5, 3.0, 158.5), 58.0, house],
	]
	for s in shots:
		if _only != "" and _only != str(s[0]):
			continue
		await _snap(str(s[0]), s[1], s[2], float(s[3]))
	get_tree().quit()


func _snap(name: String, eye: Vector3, look: Vector3, fov: float) -> void:
	_cam.fov = fov
	_cam.look_at_from_position(eye, look, Vector3.UP)
	_cam.make_current()
	road._camera = _cam
	for i in 6:
		await get_tree().process_frame
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("SHOT ", name)
