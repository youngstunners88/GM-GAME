extends Node
## The Grand Hotel parlour from Lil Blunt's eye: Scarlett and Daisy greeting, talking, idling and strolling, one PNG per film frame.
## Run: xvfb-run ... --rendering-method gl_compatibility --path . res://tools/ep2_shots/hotel_girls_film.tscn -- out=<dir> secs=20 from=0
const FPS := 15
var out := "user://hotel_girls"
var secs := 20.0
var skip := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("secs="):
			secs = float(a.substr(5))
		elif a.begins_with("from="):
			skip = float(a.substr(5))
	DirAccess.make_dir_recursive_absolute(out)
	var vp := SubViewport.new()
	vp.size = Vector2i(960, 540)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var session := Ep2SessionRoot.new()
	vp.add_child(session)
	session.set_process(false)
	session.set_physics_process(false)
	session.armory = Ep2ArmoryState.post_hideout()
	GameManager.town_people_state = {}
	session._chain_id = "gold_town"
	session._enter_chamber_chained(0)
	var town: GoldTownChamber = session._active
	town.set_physics_process(false)
	town._advance_to(town.Beat.GEARED)
	town._show_active = false
	town._show_blocks_control = false
	town._hold = 0
	town.release_look()
	town._set_eye_view(true)
	var xf: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_F"))
	var h: Ep2GrandHotel = town.get("_hotel")
	h.spawn_all()
	h._rng.seed = 7
	var up: float = Ep2GrandHotel.FLOOR_UP
	var eye: Vector3 = xf * Vector3(-1.75, up, -5.9)
	var target: Vector3 = xf * Vector3(-2.1, up + 1.05, -7.6)
	town._vm.set_shown(false)
	town._hud_layer.hide()
	h.level = 1
	town._ground_y = eye.y
	town._player_pos = eye
	var d: Vector3 = target - (eye + Vector3.UP * town.eye_height)
	town._look_yaw = atan2(d.x, d.z)
	town._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	for g in h.girls:
		(g.folk as Ep2TownFolk).anim_player().callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var n: int = 0
	for i in int((skip + secs) * FPS):
		for sub in 2:
			h.tick(0.5 / FPS, eye, 0.0)
			for g in h.girls:
				(g.folk as Ep2TownFolk).anim_player().advance(0.5 / FPS)
		if float(i) / FPS < skip:
			continue
		town._update_camera(0)
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_jpg(out.path_join("%04d.jpg" % n), 0.92)
		n += 1
	print("HOTEL_GIRLS_FILM ", out, " frames=", n)
	get_tree().quit()
