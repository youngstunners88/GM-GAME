extends Node
## The auction house as it is seen from the street, Dude's yard, the lake trail and the lake: he stands there and looks its true way.
##   xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 --path . res://tools/ep2_shots/auction_sightlines_shot.tscn -- out=<dir> room=<town|trail|lake> zoom=<1..>
var out := "user://sightlines"
var room := "town"
var zoom := 1.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("room="): room = a.substr(5)
		if a.begins_with("zoom="): zoom = float(a.substr(5))
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false       # needs --fixed-fps; the building frames are not drawn
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var session = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	vp.add_child(session)
	session.set_process(false)
	session.armory = Ep2ArmoryState.post_hideout()
	var path: String = {"town": "gold_town", "trail": "lake_trail", "lake": "logans_lake"}[room]
	var c = load("res://src/episode2/chamber/%s.tscn" % path).instantiate()
	session.add_child(c)
	session._active = c
	session._wire_chamber(c)
	c.setup()
	c.set_physics_process(false)
	var porch: Vector3 = AuctionRoadChamber.to_trail(Vector3(sin(AuctionRoadChamber.ROAD_YAW), 0, cos(AuctionRoadChamber.ROAD_YAW)) * AuctionRoadChamber.PORCH_S)
	var spots: Array = []
	if room == "town":
		porch += Ep2LakeRoad.ORIGIN
		spots = [Vector3(0, 0, 1420), Vector3(0, 0, 1380), Vector3(20, 0, 1452), Ep2LakeRoad.ORIGIN + Vector3(8, 0, 6), Vector3(60, 0, 1400)]
	elif room == "trail":
		spots = [Vector3(2, 0, -2), Vector3(73, 0, -22), Vector3(161, 0, -26)]
	else:
		porch = Ep2LakeRoad.lake_xform().affine_inverse() * porch
		spots = [Vector3(-8, 0, -13), Vector3(-4.5, 0, 5), Vector3(-8, 0, -22)]
	var far: Node3D = c._visuals.get_node_or_null("AuctionOnTheSkyline")
	if far != null:
		print("SIGHT node visible %s, hall at %s, porch %s, %d children" % [far.is_visible_in_tree(), str(far.get_node("AuctionHouse").global_position), str(c.to_global(porch)), far.get_child_count()])
	var i := 0
	for at in spots:
		c._player_pos = Vector3(at.x, c._player_pos.y if room != "lake" else at.y, at.z)
		var to: Vector3 = porch - at
		c._look_yaw = atan2(to.x, to.z)
		c._look_pitch = 0.02
		c._update_camera(0)
		c._camera.global_position = c.to_global(at + Vector3(0, 1.7, 0)) if not c._camera.global_position.is_finite() else c._camera.global_position
		c._camera.look_at(porch + Vector3(0, 6, 0))
		c._camera.fov = 68.0 / zoom
		RenderingServer.render_loop_enabled = true
		for f in 5: await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [out, room, i], 0.88)
		RenderingServer.render_loop_enabled = false
		print("SIGHT %s %d at %s, %.0f m from the porch" % [room, i, str(at), to.length()])
		i += 1
	print("SIGHTLINES_DONE")
	get_tree().quit()
