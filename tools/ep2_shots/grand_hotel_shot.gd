extends Node
## J4 board frames: the RESERVE -> GRAND HOTEL (founder 2026-12-14, j04_reserve_to_hotel.png). From his angle in the street (across from
## AUCTIONS, looking up at the front), at the door, in the lobby, up the stair, on the upper floor and in the paid room. Works on the
## pre-J4 build too (only the street and door frames then: the building is shut). Every frame is his own eye (the town's camera).
## Run: xvfb-run ... --rendering-method gl_compatibility --path . res://tools/ep2_shots/grand_hotel_shot.tscn -- out=<dir>
var out := "user://grand_hotel"
var vp: SubViewport
var town: GoldTownChamber
var xf: Transform3D
var h: Node = null
var refit_only := false
var desk_only := false


func shot(label: String, eye_local: Vector3, target_local: Vector3, settle: float = 0.0) -> void:
	var eye: Vector3 = xf * eye_local
	town._player_pos = eye
	if h != null:
		h.level = 1 if eye_local.y > 1.0 else 0
		town._ground_y = eye.y
	var target: Vector3 = xf * target_local
	for i in int(settle * 30.0):
		town.step(1.0 / 30.0)
		town._player_pos = eye
		_aim(eye, target)
		await get_tree().process_frame
	_aim(eye, target)
	town._update_camera(0)
	if refit_only:
		town._vm.set_shown(false)
		town._hud_layer.hide()
	for i in (2 if refit_only else 4):
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(out.path_join(label + ".png"))


func _aim(eye: Vector3, target: Vector3) -> void:
	var d: Vector3 = target - (eye + Vector3.UP * town.eye_height)
	town._look_yaw = atan2(d.x, d.z)
	town._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		refit_only = refit_only or a == "refit"
		desk_only = desk_only or a == "desk"
	DirAccess.make_dir_recursive_absolute(out)
	vp = SubViewport.new()
	vp.size = Vector2i(1000, 560) if refit_only else Vector2i(1200, 640)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var session := Ep2SessionRoot.new()
	vp.add_child(session)
	session.set_process(false)
	session.set_physics_process(false)
	session.armory = Ep2ArmoryState.post_hideout()
	GameManager.town_people_state = {}
	session._chain_id = "gold_town"
	session._enter_chamber_chained(0)
	town = session._active
	town.set_physics_process(false)
	town._advance_to(town.Beat.GEARED)
	town._show_active = false
	town._show_blocks_control = false
	town._hold = 0
	town.release_look()
	town._set_eye_view(true)
	xf = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_F"))
	h = town.get("_hotel")
	if h != null:
		h.spawn_all()
	if desk_only and h != null:
		await shot("desk_welcome", Vector3(-1.0, 0, -4.9), Vector3(-1.0, 1.45, -7.3), 0.6)
		await shot("desk_talk", Vector3(-1.0, 0, -5.6), Vector3(-1.0, 1.45, -7.3), 2.2)
		await shot("desk_side", Vector3(0.4, 0, -5.8), Vector3(-1.0, 1.4, -7.3), 1.6)
		await shot("desk_idle", Vector3(-1.0, 0, -5.6), Vector3(-1.0, 1.45, -7.3), 6.0)
		await shot("porch_welcome", Vector3(-0.9, 0.44, 1.7), Vector3(1.3, 1.9, 0.75), 0.7)
		print("GRAND_HOTEL_DESK shots: ", out)
		get_tree().quit()
		return
	if refit_only and h != null:
		# Hinge-side view with the real camera. Step through both sides of the doorway before the first two shots.
		h.tick(1.0 / 30.0, h.world_of(Vector3(0, 0.44, 1.3)), 0.0)
		h.tick(1.0 / 30.0, h.world_of(Vector3(0, 0, -0.35)), 0.0)
		if h.doorman != null and h.doorman._anim != null:
			h.doorman._anim.advance(0.42)
		await shot("01_welcome", Vector3(-0.50, 0.44, 1.75), Vector3(0.95, 1.92, 0.32), 0.16)
		await shot("02_stairs_from_lobby", Vector3(0.1, 0, -0.36), Vector3(2.63, 1.57, -3.15))
		await shot("03_lexy_by_the_desk", Vector3(0.78, 0, -6.86), Vector3(0.91, 1.83, -8.80))
		await shot("04_both_rooms_from_landing", Vector3(0.48, Ep2GrandHotel.FLOOR_UP, -2.65), Vector3(0.48, Ep2GrandHotel.FLOOR_UP + 1.36, -6.0))
		await shot("05_stairs_looking_down", Vector3(2.96, Ep2GrandHotel.FLOOR_UP, -5.35), Vector3(2.9, 0.57, -1.05))
		await shot("06_window_cast_from_street", Vector3(-0.2, 0, 7.9), Vector3(0.0, Ep2GrandHotel.WINDOW_Y, 0.0))
		await shot("07_window_cast_at_gallery", Vector3(0.0, Ep2GrandHotel.FLOOR_UP, -3.18), Vector3(0.0, Ep2GrandHotel.FLOOR_UP + 1.25, -0.38), 2.8)
		print("GRAND_HOTEL_REFIT shots: ", out)
		get_tree().quit()
		return
	# which way along the front is AUCTIONS (Bldg_D): his picture has it on the left of the RESERVE
	var d_local: Vector3 = xf.affine_inverse() * Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_D")).origin
	var s: float = signf(d_local.x)
	await shot("a_street_his_angle", Vector3(s * 5.0, 0, 9.5), Vector3(s * 0.8, 5.6, 0.0), 6.0)
	await shot("b_women_close", Vector3(s * 1.0, 0, 7.0), Vector3(0.0, 5.1, 0.0), 3.0)
	await shot("c_door_doorman", Vector3(-s * 0.4, 0, 5.2), Vector3(0.3, 1.5, -2.0), 1.0)
	if h == null:
		print("GRAND_HOTEL_SHOT ", out, " (no hotel on this build)")
		get_tree().quit()
		return
	await shot("d_lobby_desk", Vector3(1.2, 0, -1.6), Ep2GrandHotel.DESK_AT + Vector3(0, 1.2, 0), 1.0)
	await shot("e_stairs", Vector3(1.6, 0, -0.5), Vector3(2.95, 2.4, -4.6), 0.3)
	await shot("f_upstairs_women", Vector3(-0.6, Ep2GrandHotel.FLOOR_UP, -4.6), Vector3(0.0, Ep2GrandHotel.FLOOR_UP + 1.2, 0.0), 2.0)
	await shot("g_room2_door_shut", Vector3(1.4, Ep2GrandHotel.FLOOR_UP, -4.2), Vector3(2.95, Ep2GrandHotel.FLOOR_UP + 1.1, -6.0), 0.3)
	GameManager.token_purse["btc"] = 3
	town._player_pos = xf * Ep2GrandHotel.CUSTOMER
	h.level = 0
	h.try_rent(xf * Ep2GrandHotel.CUSTOMER)
	await shot("h_room2_door_open", Vector3(1.4, Ep2GrandHotel.FLOOR_UP, -4.2), Vector3(2.95, Ep2GrandHotel.FLOOR_UP + 1.1, -6.0), 1.5)
	await shot("i_room2", Vector3(1.6, Ep2GrandHotel.FLOOR_UP, -6.35), Vector3(2.4, Ep2GrandHotel.FLOOR_UP + 0.5, -8.6), 0.3)
	await shot("j_room2_back", Vector3(2.4, Ep2GrandHotel.FLOOR_UP, -8.2), Vector3(0.6, Ep2GrandHotel.FLOOR_UP + 0.7, -6.6), 0.3)
	# the parlour (founder 2026-12-15): Room 1's open door from the corridor, Scarlett and Daisy inside, close on each face
	var F: float = Ep2GrandHotel.FLOOR_UP
	await shot("k_parlour_door", Vector3(-1.9, F, -3.4), Vector3(-1.9, F + 1.1, -7.4), 2.0)
	await shot("l_parlour_in", Vector3(-1.9, F, -6.3), Vector3(-2.2, F + 1.0, -8.0), 1.5)
	await shot("m_scarlett_close", Vector3(-1.9, F, -6.4), Vector3(-1.55, F + 1.35, -7.45), 1.0)
	await shot("n_daisy_close", Vector3(-1.9, F, -6.4), Vector3(-3.1, F + 1.3, -7.25), 1.0)
	print("GRAND_HOTEL_SHOT ", out, " calls=", h.calls_made)
	get_tree().quit()
