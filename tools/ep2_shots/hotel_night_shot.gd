extends Node
## A hotel night from Lil Blunt's eye, one picture per part: the parlour ("a") or Room 2 ("b").
## Run: xvfb-run ... --path . res://tools/ep2_shots/hotel_night_shot.tscn -- <dir> a|b
var out := "user://hotel_night"


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	out = args[0]
	var room: String = args[1]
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
	h.level = 1
	RenderingServer.render_loop_enabled = false        # needs --fixed-fps; pictures are drawn by _shot alone
	town._ground_y = eye.y
	town._player_pos = eye
	var d: Vector3 = target - (eye + Vector3.UP * town.eye_height)
	town._look_yaw = atan2(d.x, d.z)
	town._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	if room == "b":
		town._player_pos = xf * Ep2GrandHotel.BED_SPOT
		h._door_open = 1.0
		h.nights_paid = 1
	for i in 30: town.step(1.0 / 30.0)
	town._night.start(h.night_room(room.to_upper()), func() -> void: pass, func() -> void: h.night_over())
	var taken := {}
	while town._night.busy():
		town.step(1.0 / 30.0)
		var n: Ep2HotelNight = town._night
		var name := "%d_%s" % [n.part, Ep2HotelNight.Part.keys()[n.part]]
		if taken.has(name) or n.part == Ep2HotelNight.Part.DOOR and n.t < 0.55 or n.part == Ep2HotelNight.Part.LAMPS and n.t < 0.5 or n.part == Ep2HotelNight.Part.DAWN and n.t < 1.2: continue
		taken[name] = true
		await _shot(vp, name)
		if n.part == Ep2HotelNight.Part.DOOR:
			while n.t < 1.2: town.step(1.0 / 30.0)
			await _shot(vp, name + "_shut")
	print("HOTEL_NIGHT_SHOT ", taken.keys())
	get_tree().quit()


func _shot(vp: SubViewport, name: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2:
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
	RenderingServer.render_loop_enabled = false
	vp.get_texture().get_image().save_jpg(out.path_join(name + ".jpg"), 0.9)
