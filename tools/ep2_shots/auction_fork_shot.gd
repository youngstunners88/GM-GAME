extends Node
## New Fixes C7: the auction from far off. From the lake trail's fork (the trail room, the road ahead copied in as the session does) looking
## down the branch at the grounds' smoke, pennants and lamps; then along the road every 50 m to the gate - the hall is in view from the first
## frame and only grows, never pops in.
##   godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/auction_fork_shot.tscn -- out=<dir>
var _out := ".farm/auction_fork"


func _shot(name: String) -> void:
	for j in 6:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name])


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	var road: AuctionRoadChamber = load("res://src/episode2/chamber/auction_road.tscn").instantiate() as AuctionRoadChamber
	var hold := SubViewport.new()                       # the road room is built off screen, as the session prebuilds it
	hold.own_world_3d = true
	add_child(hold)
	hold.add_child(road)
	road.set_physics_process(false)
	road.setup(0, [], 0)
	road.set_process(false)
	var trail: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate() as LakeTrailChamber
	add_child(trail)
	trail.set_physics_process(false)
	trail.setup(0, [], 0)
	trail.set_process(false)
	await get_tree().process_frame
	for i in 1200: trail.preview_road(road)
	var ra: Node = trail._visuals.get_node_or_null("RoadAhead")
	var fsm: Node3D = ra.find_child("FarSmoke0", true, false) as Node3D if ra != null else null
	for layer in trail.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.far = 2000.0
	add_child(cam)
	cam.current = true
	var f: Vector3 = Ep2LakeRoad.fork_point()
	var d := Vector3(sin(Ep2LakeRoad.FORK_YAW), 0.0, cos(Ep2LakeRoad.FORK_YAW))
	var hall: Vector3 = f + d * AuctionRoadChamber.PORCH_S
	cam.global_position = f - d * 6.0 + Vector3(0.0, AuctionRoadChamber.MOUNTED_EYE, 0.0)
	cam.look_at(hall + Vector3(0.0, 4.0, 0.0), Vector3.UP)
	await _shot("00_from_the_fork")
	if fsm != null:
		cam.global_position = fsm.global_position + Vector3(-30.0, 8.0, -30.0)
		cam.look_at(fsm.global_position + Vector3(0.0, 15.0, 0.0), Vector3.UP)
		await _shot("00d_trail_copy_close")
		cam.global_position = fsm.global_position + Vector3(-140.0, 6.0, -140.0)
		cam.look_at(fsm.global_position + Vector3(0.0, 15.0, 0.0), Vector3.UP)
		await _shot("00e_trail_copy_200m")
	cam.global_position = f + d * 40.0 + Vector3(0.0, 140.0, 0.0)
	cam.look_at(f + d * 40.0, Vector3.FORWARD)
	await _shot("00b_fork_topdown")
	cam.global_position = f + d * 180.0 + Vector3(0.0, 420.0, 0.0)
	cam.look_at(f + d * 180.0, Vector3.FORWARD)
	await _shot("00c_route_topdown")
	var dir: Vector3 = Ep2LakeRoad.at_s(Ep2LakeRoad.FORK_S + 20.0)[1]
	cam.global_position = Ep2LakeRoad.at_s(Ep2LakeRoad.FORK_S + 25.0)[0] + Vector3(0.0, AuctionRoadChamber.MOUNTED_EYE, 0.0)
	cam.look_at(Ep2LakeRoad.fork_point() + d * 12.0 + Vector3(0.0, 1.6, 0.0), Vector3.UP)
	await _shot("01_riding_back_the_signpost")
	trail.queue_free()
	# along the road itself (the road room, its own frame: s from the fork)
	remove_child(cam)
	hold.add_child(cam)
	hold.size = Vector2i(get_viewport().get_visible_rect().size)
	var tex_rect := TextureRect.new()
	tex_rect.texture = hold.get_texture()
	tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(tex_rect)
	cam.current = true
	for s in [0.0, 50.0, 100.0, 150.0, 200.0, 250.0, 300.0, 345.0]:
		cam.global_position = road.at(s) + Vector3(0.0, AuctionRoadChamber.MOUNTED_EYE, 0.0)
		cam.look_at(road.at(AuctionRoadChamber.PORCH_S) + Vector3(0.0, 5.0, 0.0), Vector3.UP)
		await _shot("road_s%03d" % int(s))
	var sm: Vector3 = road.from_house(AuctionRoadChamber.FAR_SMOKE[0])
	cam.global_position = sm + Vector3(-25.0, 6.0, -25.0)
	cam.look_at(sm + Vector3(0.0, 12.0, 0.0), Vector3.UP)
	await _shot("zz_smoke_close")
	print("AUCTION_FORK_SHOT_DONE ", _out)
	get_tree().quit()
