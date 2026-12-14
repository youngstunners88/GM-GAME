extends Node
## FIX THE SHIT 4 J3 (founder 2026-12-14: "Meeting the Sheriff in his office is delayed. It takes long for the Sheriff to ACKNOWLEDGE Lil
## Blunt"): the real session path (the town as the session enters it), Lil Blunt walking from the street in through the CERTIFICATES
## door at the town's own walking pace, frame by frame. Prints, from the frame he crosses the doorway (office local z = 0):
##   SHERIFF_GREET door_t 0 office_beat <s> facing <s> (the Sheriff's front within 20 deg of him) voice <s> (the first line playing)
##   godot --headless --fixed-fps 30 --path . res://tools/ep2_shots/sheriff_greet_probe.tscn [-- shots=.farm/j3/after]
var s: Ep2SessionRoot
var _shots := ""
var _stop_z := -99.0                # stop=<local z>: he walks in and stops there (the doorway: -0.3)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("shots="): _shots = a.substr(6)
		if a.begins_with("stop="): _stop_z = float(a.substr(5))
	if _shots != "":
		DirAccess.make_dir_recursive_absolute(_shots)
	GameManager.personal_armory = {}
	s = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(s)
	s.configure([{"chamber": "gold_town"}, {"chamber": "miner_shaft"}], false)
	s._enter_chamber()
	var town: GoldTownChamber = s.get_active() as GoldTownChamber
	for i in 30:
		await get_tree().process_frame
	print("start beat ", town.get_beat_name())
	var said: Array = []
	town.line_spoken.connect(func(id: String) -> void: said.append([id, Time.get_ticks_msec()]))
	town._player_pos = Ep2GoldTown.door_world("Bldg_Certificates", 6.0)
	var goal: Vector3 = Ep2GoldTown.local_to_world("Bldg_Certificates", GoldTownChamber.OFFICE_SPOT)
	var inv: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Certificates")).affine_inverse()
	var t := 0.0
	var door_t := -1.0
	var beat_t := -1.0
	var face_t := -1.0
	var voice_t := -1.0
	var voice_id := ""
	var frame := 0
	var shot_i := 0
	while t < 10.0:
		var me: Vector3 = town.get_player_position()
		var d := Vector2(goal.x - me.x, goal.z - me.z)
		town._look_yaw = atan2(d.x, d.y) if d.length() > 0.3 else town._look_yaw
		var lz_now: float = (inv * me).z
		town.set_move_input(Vector2(0.0, 1.0) if d.length() > 0.5 and lz_now > _stop_z else Vector2.ZERO)
		var t0 := Time.get_ticks_msec()
		await get_tree().process_frame
		var ms := Time.get_ticks_msec() - t0
		t += 1.0 / 30.0
		frame += 1
		var lz: float = (inv * town.get_player_position()).z
		if door_t < 0.0 and lz < 0.0:
			door_t = t
		if beat_t < 0.0 and town.get_beat_name() == "OFFICE":
			beat_t = t
		var sh: Ep2TownFolk = town.get_sheriff()
		var fwd := Vector3(sin(sh.global_rotation.y), 0, cos(sh.global_rotation.y))
		var to_me: Vector3 = (town.get_player_position() - sh.global_position) * Vector3(1, 0, 1)
		var ang: float = rad_to_deg(fwd.angle_to(to_me.normalized()))
		if door_t >= 0.0 and face_t < 0.0 and ang < 20.0:
			face_t = t
		if voice_t < 0.0 and not said.is_empty():
			voice_t = t
			voice_id = str(said[0][0])
		if door_t >= 0.0 and t - door_t < 3.0 and frame % 3 == 0:
			print("  t %+.2f lz %+.2f beat %s sheriff_angle %.0f said %s frame_ms %d" % [t - door_t, lz, town.get_beat_name(), ang, said.map(func(x): return x[0]), ms])
		if _shots != "" and door_t >= 0.0 and t - door_t <= 2.5 and frame % 6 == 0:
			get_viewport().get_texture().get_image().save_jpg("%s/g%02d_%+.1fs.jpg" % [_shots, shot_i, t - door_t], 0.85)
			shot_i += 1
		if voice_t >= 0.0 and face_t >= 0.0 and t - door_t > 2.6:
			break
	print("SHERIFF_GREET stop %.2f door_t 0 office_beat %+.2f facing %+.2f voice %+.2f (%s) start_dist %.1f" % [_stop_z, beat_t - door_t, face_t - door_t, voice_t - door_t, voice_id, 6.0])
	get_tree().quit()
