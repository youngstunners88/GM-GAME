extends Node
## J5 board frames: the farmer's donkey at the town trough, from about where the founder stood for j05_donkey_trough.png
## (west of the trough, the donkey on the left facing right, Rich & Utah's behind). Works on the pre-J5 build too (for the "before" row).
## Run: xvfb-run ... --rendering-method gl_compatibility --path . res://tools/ep2_shots/donkey_drink_shot.tscn -- out=<dir>
var out := "user://donkey_drink"
var vp: SubViewport
var town: GoldTownChamber
func shot(label: String,eye: Vector3,target: Vector3) -> void:
	town._player_pos=eye
	var d: Vector3=target-(eye+Vector3.UP*town.eye_height)
	town._look_yaw=atan2(d.x,d.z)
	town._look_pitch=atan2(d.y,Vector2(d.x,d.z).length())
	town._update_camera(0)
	for i in 4:await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out.path_join(label+".png"))
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):out=a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	vp=SubViewport.new()
	vp.size=Vector2i(1200,640)
	vp.own_world_3d=true
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var session:=Ep2SessionRoot.new()
	vp.add_child(session)
	session.set_process(false)
	session.set_physics_process(false)
	session.armory=Ep2ArmoryState.post_hideout()
	GameManager.town_people_state={}
	session._chain_id="gold_town"
	session._enter_chamber_chained(0)
	town=session._active
	town.set_physics_process(false)
	town._advance_to(town.Beat.GEARED)
	town._show_active=false
	town._show_blocks_control=false
	town._hold=0
	town.release_look()
	town._set_eye_view(true)
	var trip: Ep2FarmerTrip=session.farmer_trip
	for i in 6000:
		if trip.phase!="inbound":break
		trip.tick(session,.25)
	var cart: Ep2RoadCart=trip.cart
	var eye:=Vector3(-27.9,0,1457.4)
	var look:=Vector3(-24.9,0.55,1455.4)
	# cycle points: head up (0.0), going down (0.7), drinking (2.6), back up and looking about (7.0)
	for at in [[0.0,"t0_head_up"],[0.7,"t1_going_down"],[2.6,"t2_drinking"],[7.0,"t3_looking"]]:
		var goal: float=ceilf(cart._time/8.5)*8.5+float(at[0])
		while cart._time<goal-.001:trip.tick(session,minf(.1,goal-cart._time))
		await shot(str(at[1]),eye,look)
	print("DONKEY_DRINK_SHOT ",out," park=",cart.position)
	get_tree().quit()
