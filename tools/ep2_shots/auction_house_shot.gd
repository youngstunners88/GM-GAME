extends Node
## Auction House captures from the REAL road room (brief PROMPT_AUCTION_HOUSE_RENEGADE_JACK_HAMMER_2026-11-08): the lake end of the road,
## the dusk approach, the porch, the hall from the floor, Jack by the claim board, Jack running for the side door.
##   godot --path . --rendering-method gl_compatibility res://tools/ep2_shots/auction_house_shot.tscn -- out=<dir>
var _out := ".farm/auction_house"
## U9 (2026-11-29): the shots step game time in 1/30 s ticks without rendering, so a particle burst started by a call kept burning in a shot
## taken many seconds later. Each emitter's age is counted in STEPPED time; a one-shot burst (or a stopped emitter) older than its lifetime
## is cleared before the frame is rendered.
var _p_age: Dictionary = {}                         # particles node -> stepped seconds since it began emitting (or since it stopped)
var _game_t: float = 0.0


func _tick_particles(root: Node, dt: float) -> void:
	for n in root.find_children("*", "CPUParticles3D", true, false) + root.find_children("*", "GPUParticles3D", true, false):
		var on: bool = n.emitting
		var key: String = "%d:%s" % [n.get_instance_id(), "on" if on else "off"]
		var other: String = "%d:%s" % [n.get_instance_id(), "off" if on else "on"]
		_p_age.erase(other)
		_p_age[key] = float(_p_age.get(key, 0.0)) + dt
		var life: float = float(n.lifetime) * (2.0 if n.one_shot else 1.0)
		if (on and n.one_shot and float(_p_age[key]) > life) or (not on and float(_p_age[key]) > life and float(_p_age[key]) - dt <= life):
			n.restart()
			n.emitting = false
			_p_age.erase(key)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	var vp := SubViewport.new()
	vp.size = Vector2i(960, 540)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var road: AuctionRoadChamber = (load("res://src/episode2/chamber/auction_road.tscn") as PackedScene).instantiate()
	road.handoff = {"road_mounted": not OS.get_cmdline_user_args().has("c8")}   # c8: on foot, the guards close up without the horse's head
	vp.add_child(road)
	road.set_physics_process(false)
	road.bind_armory(Ep2ArmoryState.post_hideout())
	road.setup(0, [], 0)
	road._claim_done = true
	road._spooked = true
	var shots := [
		["01_lake_end", road.at(2.0), road.ROAD_YAW, 0.0, 0.2],
		["02_dusk_approach", road.at(road.ARRIVE_S - 25.0), road.ROAD_YAW, 0.05, 0.2],
		["03_grounds_porch", road.from_house(Vector3(1.5, 0, -14.0)), road.ROAD_YAW - 0.08, 0.12, 1.5],
		["04_hall_floor", road.from_house(Vector3(0.4, 0, 9.0)), road.ROAD_YAW, 0.06, 0.5],
		["05_jack_board", road.from_house(Vector3(-3.0, 0, 15.5)), road.ROAD_YAW - 0.95, 0.02, 9.0],
		["06_flee", road.from_house(Vector3(-3.0, 0, 15.5)), road.ROAD_YAW - 1.2, 0.02, 14.4],
	]
	if OS.get_cmdline_user_args().has("probe"):
		shots = [["11_left_seats", road.from_house(Vector3(-2.0, 0, 12.6)), road.ROAD_YAW - 1.45, -0.1, 0.4],
			["12_right_seats", road.from_house(Vector3(2.0, 0, 12.6)), road.ROAD_YAW + 1.45, -0.1, 0.4],
			["13_renegade_close", road.from_house(Vector3(0.4, 0, 21.0)), road.ROAD_YAW, 0.2, 0.4]]
	if OS.get_cmdline_user_args().has("close"):
		shots = [["07_renegade", road.from_house(Vector3(0.6, 0, 20.5)), road.ROAD_YAW, 0.12, 0.4],
			["08_jack", road.from_house(Vector3(-5.6, 0, 17.6)), road.ROAD_YAW - 0.68, 0.0, 0.4],
			["09_floor", road.from_house(Vector3(1.0, 0, 13.4)), road.ROAD_YAW + 0.55, -0.05, 3.0],
			["10_side_windows", road.from_house(Vector3(0.0, 0, 6.0)), road.ROAD_YAW + 1.3, 0.1, 0.3]]
	if OS.get_cmdline_user_args().has("cast"):      # 2026-11-16 cast brief: the band pocket, the porch checker + desk, the tied horses, Renegade's arms
		shots = [["14_band_left", road.from_house(Vector3(-3.4, 0, 18.2)), road.ROAD_YAW - 0.9, -0.02, 0.4],
			["14b_band_close", road.from_house(Vector3(-5.2, 0, 19.0)), road.ROAD_YAW - 0.75, -0.02, 0.4],
			["15_porch_checker", road.from_house(Vector3(2.9, 0, -1.6)), road.ROAD_YAW - 0.1, -0.04, 0.4],
			["16_horses_outside", road.from_house(Vector3(1.5, 0, -15.0)), road.ROAD_YAW - PI * 0.5, 0.0, 0.4],
			["17_renegade_arms", road.from_house(Vector3(0.45, 0, 22.9)), road.ROAD_YAW, 0.06, 0.4],
			["18_wall_trim", road.from_house(Vector3(4.0, 0, 21.0)), road.ROAD_YAW + 1.2, 0.05, 0.4],
			["19_stage_front", road.from_house(Vector3(-3.0, 0, 20.5)), road.ROAD_YAW + 0.5, -0.1, 0.4]]
	if OS.get_cmdline_user_args().has("clerk"):     # the claim wagon's checker, face on from 2.4 m and from the saddle's approach
		var cp: Vector3 = road.at(road.CLAIM_S - 2.6, -2.2)
		var eye: Vector3 = road.at(road.CLAIM_S - 5.0, -2.2)
		shots = [["20_claim_clerk", eye, atan2(cp.x - eye.x, cp.z - eye.z), -0.22, 0.4],
			["21_claim_clerk_talk", road.at(road.CLAIM_S - 6.2, -1.6), atan2(cp.x - road.at(road.CLAIM_S - 6.2, -1.6).x, cp.z - road.at(road.CLAIM_S - 6.2, -1.6).z), -0.16, 0.4]]
	if OS.get_cmdline_user_args().has("bandwide"):      # 2026-11-21 captured band clips: each player's own motion, fiddle at the chin, wrapped hands
		var look := func(eye_l: Vector3, at_l: Vector3) -> float:
			var e: Vector3 = road.from_house(eye_l)
			var t: Vector3 = road.from_house(at_l)
			return atan2(t.x - e.x, t.z - e.z)
		shots = [["27_band_wide", road.from_house(Vector3(-4.6, 0, 17.4)), look.call(Vector3(-4.6, 0, 17.4), Vector3(-7.6, 0, 21.6)), -0.08, 0.4],
			["27b_band_wide_later", road.from_house(Vector3(-4.6, 0, 17.4)), look.call(Vector3(-4.6, 0, 17.4), Vector3(-7.6, 0, 21.6)), -0.08, 0.4, "wait"],
			["28_fiddle_banjo", road.from_house(Vector3(-7.0, 0, 18.9)), look.call(Vector3(-7.0, 0, 18.9), Vector3(-8.9, 0, 21.5)), -0.02, 0.4],
			["29_bass_harmonica", road.from_house(Vector3(-4.2, 0, 19.0)), look.call(Vector3(-4.2, 0, 19.0), Vector3(-5.8, 0, 21.8)), -0.02, 0.4]]
	if OS.get_cmdline_user_args().has("grand"):     # 2026-11-17 grand event: GM logos, braziers, flame jets, gold, the band really playing
		var band_eye: Vector3 = road.from_house(Vector3(-4.6, 0, 17.4))
		var band_at: Vector3 = road.from_house(Vector3(-7.6, 0, 21.6))
		var band_yaw: float = atan2(band_at.x - band_eye.x, band_at.z - band_eye.z)
		shots = [["22_stage_wide", road.from_house(Vector3(0.0, 0, 8.0)), road.ROAD_YAW, 0.08, 0.4],
			["23_flame_jets", road.from_house(Vector3(0.0, 0, 13.0)), road.ROAD_YAW, 0.12, 0.2, "burst"],
			["24_band_playing", band_eye, band_yaw, -0.08, 0.4],
			["24b_band_playing_later", band_eye, band_yaw, -0.08, 0.4, "wait"],
			["25_left_wall_logo", road.from_house(Vector3(-3.0, 0, 15.5)), road.ROAD_YAW - PI * 0.5, 0.12, 0.4],
			["26_gold_shower", road.from_house(Vector3(0.0, 0, 15.0)), road.ROAD_YAW, 0.15, 0.2, "shower"],
			["27_bass_harmonica", road.from_house(Vector3(-4.0, 0, 20.4)), road.ROAD_YAW - 1.25, -0.12, 0.4],
			["28_fiddle_banjo", road.from_house(Vector3(-7.0, 0, 18.4)), road.ROAD_YAW - 0.35, -0.1, 0.4]]
	if OS.get_cmdline_user_args().has("c11"):      # New Fixes C11: the audience on the benches + bleachers, the clerk's desk, the lots upstage
		var aim2 := func(eye_l: Vector3, at_l: Vector3) -> float:
			var e: Vector3 = road.from_house(eye_l)
			var t: Vector3 = road.from_house(at_l)
			return atan2(t.x - e.x, t.z - e.z)
		shots = [["c11_hall_from_door", road.from_house(Vector3(0.0, 0, 3.4)), road.ROAD_YAW, 0.05, 0.4],
			["c11_benches_side", road.from_house(Vector3(-1.2, 0, 21.0)), aim2.call(Vector3(-1.2, 0, 21.0), Vector3(-5.0, 0, 15.5)), -0.12, 0.4],
			["c11_benches_right", road.from_house(Vector3(1.2, 0, 21.0)), aim2.call(Vector3(1.2, 0, 21.0), Vector3(5.0, 0, 15.5)), -0.12, 0.4],
			["c11_bleachers_right", road.from_house(Vector3(2.0, 0, 8.0)), aim2.call(Vector3(2.0, 0, 8.0), Vector3(9.2, 0, 13.0)), -0.05, 0.4],
			["c11_bleachers_left", road.from_house(Vector3(-4.0, 0, 9.0)), aim2.call(Vector3(-4.0, 0, 9.0), Vector3(-9.2, 0, 13.0)), -0.05, 0.4],
			["c11_clerk_desk", road.from_house(Vector3(-6.2, 0, 6.6)), aim2.call(Vector3(-6.2, 0, 6.6), Vector3(-9.6, 0, 4.4)), -0.15, 0.4],
			["c11_lots_upstage", road.from_house(Vector3(-3.0, 0, 20.0)), aim2.call(Vector3(-3.0, 0, 20.0), Vector3(-5.2, 0, 30.5)), 0.12, 0.4],
			["c11_benches_close", road.from_house(Vector3(0.0, 0, 21.5)), aim2.call(Vector3(0.0, 0, 21.5), Vector3(0.0, 0, 15.0)), -0.15, 0.4]]
	if OS.get_cmdline_user_args().has("c8"):       # New Fixes C8: the gate guards at the arch, golden Thompsons at low ready, both hands on
		var gl: Vector3 = road.at(road.GATE_GUARD_S, -3.3)
		var gr: Vector3 = road.at(road.GATE_GUARD_S, 3.3)
		var el: Vector3 = road.at(road.GATE_GUARD_S - 2.3, -2.2)
		var er: Vector3 = road.at(road.GATE_GUARD_S - 2.3, 2.2)
		var eq: Vector3 = road.at(road.GATE_GUARD_S - 1.8, -4.6)
		shots = [["c8_gate_approach", road.at(road.ARRIVE_S - 16.0), road.ROAD_YAW, 0.04, 1.0],
			["c8_guard_left", el, atan2(gl.x - el.x, gl.z - el.z), -0.18, 0.4],
			["c8_guard_right", er, atan2(gr.x - er.x, gr.z - er.z), -0.18, 0.4],
			["c8_guard_left_quarter", eq, atan2(gl.x - eq.x, gl.z - eq.z), -0.2, 0.4]]
	if OS.get_cmdline_user_args().has("c10"):      # New Fixes C10: each player from 1.8 m on the stage boards; Renegade mid-gesture
		shots = []
		for row in Ep2AuctionHouse.BAND:
			var at3 := Vector3(float(row[1]), 0, float(row[2]))
			var dir3: Vector3 = (Vector3(0.0, 0, 20.0) - at3).normalized()
			var eye3: Vector3 = at3 + dir3 * 1.8
			eye3.z = maxf(eye3.z, 24.6)                  # on the deck
			var e3: Vector3 = road.from_house(eye3)
			var t3: Vector3 = road.from_house(at3)
			shots.append(["c10_%s" % (str(row[3]).to_lower() if str(row[3]) != "" else "lead"), e3, atan2(t3.x - e3.x, t3.z - e3.z), -0.12, 0.4])
		var re: Vector3 = road.from_house(Vector3(0.45, 0, 21.4))
		var rt: Vector3 = road.from_house(Vector3(0.45, 0, 25.3))
		for k in [["c10_renegade_greet", 0.4], ["c10_renegade_point", 6.3], ["c10_renegade_cheer", 12.1]]:
			shots.append([k[0], re, atan2(rt.x - re.x, rt.z - re.z), 0.22, k[1]])
	if OS.get_cmdline_user_args().has("c9"):       # New Fixes C9: the band on the stage's right half, the XAUt crate moved to its left
		var aim := func(eye_l: Vector3, at_l: Vector3) -> float:
			var e: Vector3 = road.from_house(eye_l)
			var t: Vector3 = road.from_house(at_l)
			return atan2(t.x - e.x, t.z - e.z)
		shots = [["c9_stage_wide", road.from_house(Vector3(0.0, 0, 9.0)), road.ROAD_YAW, 0.1, 0.4],
			["c9_band_on_stage", road.from_house(Vector3(0.5, 0, 19.0)), aim.call(Vector3(0.5, 0, 19.0), Vector3(3.9, 0, 27.6)), 0.14, 0.4],
			["c9_xaut_left", road.from_house(Vector3(-1.5, 0, 20.5)), aim.call(Vector3(-1.5, 0, 20.5), Vector3(-3.2, 0, 27.2)), 0.16, 0.4],
			["c9_stage_top", road.from_house(Vector3(0.0, 6.5, 20.5)), road.ROAD_YAW, -0.75, 0.4],
			["c9_band_later", road.from_house(Vector3(0.5, 0, 19.0)), aim.call(Vector3(0.5, 0, 19.0), Vector3(3.9, 0, 27.6)), 0.14, 0.4, "wait"]]
	if OS.get_cmdline_user_args().has("band"):      # each player face on from 2.3 m: are both hands on the instrument?
		shots = []
		for row in Ep2AuctionHouse.BAND:
			var at := Vector3(float(row[1]), 0, float(row[2]))
			var eye_l: Vector3 = at + (Ep2AuctionHouse.BAND_FACE - at).normalized() * 2.3
			var eye: Vector3 = road.from_house(eye_l)
			var tgt: Vector3 = road.from_house(at)
			shots.append(["29_%s" % str(row[3]).to_lower(), eye, atan2(tgt.x - eye.x, tgt.z - eye.z), -0.12, 0.4])
	if OS.get_cmdline_user_args().has("visitors"):  # 2026-11-20 visitor carriages: arrival read, each rig side-on for hooves + wheels
		shots = []
		for row in [["30_gate_arrival", Vector3(0.0, 0, -46.0), Vector3(4.0, 0, -10.0), 0.08],
				["31_palace", Vector3(5.0, 0, -18.0), Vector3(17.0, 0, -11.0), 0.25],
				["32_palace_side", Vector3(6.5, 0, -11.0), Vector3(17.0, 0, -11.0), 0.0],
				["33_coach_side", Vector3(3.0, 0, -25.0), Vector3(9.0, 0, -24.5), -0.12],
				["34_pair_side", Vector3(3.0, 0, -35.0), Vector3(9.2, 0, -35.0), -0.12],
				["35_single_left", Vector3(-4.0, 0, -8.5), Vector3(-10.5, 0, -8.0), -0.12],
				["36_single_gate", Vector3(-4.0, 0, -36.0), Vector3(-10.4, 0, -35.5), -0.12],
				["37_porch_back", Vector3(0.0, 0, -2.0), Vector3(2.0, 0, -30.0), 0.0]]:
			var eye_v: Vector3 = road.from_house(row[1])
			var tgt_v: Vector3 = road.from_house(row[2])
			shots.append([row[0], eye_v, atan2(tgt_v.x - eye_v.x, tgt_v.z - eye_v.z), row[3], 0.4])
	if OS.get_cmdline_user_args().has("chariots"):  # 2026-11-23 option-5 rebuild: the sheet's three angles + palace wheel/door, the coach, the buckboard, the teams
		shots = []
		for row in [["50_from_porch", Vector3(3.0, 0, -4.0), Vector3(10.0, 0, -24.0), 0.05],
				["51_from_gate", Vector3(0.0, 0, -46.0), Vector3(6.0, 0, -14.0), 0.06],
				["52_right_side", Vector3(2.5, 0, -21.0), Vector3(14.0, 0, -17.0), 0.1],
				["53_palace_wide", Vector3(6.0, 0, -21.0), Vector3(17.0, 0, -9.0), 0.28],
				["54_palace_wheel", Vector3(13.4, 0, -15.2), Vector3(15.4, 0, -12.9), -0.38],
				["55_palace_door", Vector3(11.6, 0, -9.0), Vector3(16.0, 0, -11.0), 0.08],
				["56_coach", Vector3(5.0, 0, -28.0), Vector3(9.0, 0, -24.0), 0.0],
				["57_buckboard", Vector3(-7.0, 0, -11.2), Vector3(-10.5, 0, -8.0), -0.22],
				["58_pair", Vector3(5.4, 0, -38.5), Vector3(9.2, 0, -34.0), -0.05],
				["59_palace_team", Vector3(9.0, 0, -1.5), Vector3(17.0, 0, -6.0), -0.08]]:
			var eye_h: Vector3 = road.from_house(row[1])
			var tgt_h: Vector3 = road.from_house(row[2])
			shots.append([row[0], eye_h, atan2(tgt_h.x - eye_h.x, tgt_h.z - eye_h.z), row[3], 0.4])
	if OS.get_cmdline_user_args().has("crowd"):     # 2026-11-21 five MPFB2 extras (crowd_extras.gd): where they stand, clapping on a swell
		shots = []
		for row in [["38_extras_from_door", Vector3(0.0, 0, 3.6), Vector3(0.0, 0, 20.0), 0.02],
				["39_extras_right", Vector3(1.6, 0, 12.6), Vector3(6.7, 0, 13.0), -0.04],
				["40_extras_left", Vector3(-1.8, 0, 11.6), Vector3(-6.8, 0, 13.0), -0.04],
				["41_extras_clap", Vector3(-1.8, 0, 11.6), Vector3(-6.8, 0, 13.0), -0.04, "swell"]]:
			var eye_c: Vector3 = road.from_house(row[1])
			var tgt_c: Vector3 = road.from_house(row[2])
			shots.append([row[0], eye_c, atan2(tgt_c.x - eye_c.x, tgt_c.z - eye_c.z), row[3], 0.4] + (["swell"] if row.size() > 4 else []))
		for row in [["42_bidder", Vector2(6.6, 16.8)], ["43_lady", Vector2(-6.8, 17.4)], ["44_youth", Vector2(6.8, 9.8)],
				["45_matron", Vector2(-7.2, 9.0)], ["46_elder", Vector2(-3.0, 7.0)]]:
			var at_c := Vector3(row[1].x, 0, row[1].y)
			var eye_l2: Vector3 = at_c + (Vector3(0, 0, 26.0) - at_c).normalized() * 2.6
			var e2: Vector3 = road.from_house(eye_l2)
			var t2: Vector3 = road.from_house(at_c)
			shots.append([row[0], e2, atan2(t2.x - e2.x, t2.z - e2.z), -0.12, 0.4, "swell"])
	if OS.get_cmdline_user_args().has("heist"):     # 2026-11-29 grand heist: the oaks at the gate, the pot, the grab, out the side door, the surrey away
		var aim := func(eye_l: Vector3, at_l: Vector3) -> Array:
			var e: Vector3 = road.from_house(eye_l)
			var t: Vector3 = road.from_house(at_l)
			var flat: float = Vector2(t.x - e.x, t.z - e.z).length()
			return [e, atan2(t.x - e.x, t.z - e.z), atan2(at_l.y - 1.6, flat)]
		shots = []
		for row in [["60_oaks_approach", Vector3(0.0, 0, -86.0), Vector3(0.0, 5.0, -40.0), 0.4],
				["61_oak_left", Vector3(-4.0, 0, -62.0), Vector3(-18.5, 6.5, -49.0), 0.4],
				["62_oak_right_gate", Vector3(4.0, 0, -50.0), Vector3(19.5, 6.0, -39.5), 0.4],
				["63_pot_on_block", Vector3(-1.2, 0, 19.6), Vector3(-2.9, 1.3, 24.3), 0.6],
				["73_hall_from_door", Vector3(0.0, 0, 3.2), Vector3(0.0, 3.2, 28.0), 0.3],
				["74_hall_floor", Vector3(3.0, 0, 10.5), Vector3(-1.5, 2.2, 27.0), 0.3],
				["75_bleachers_right", Vector3(-1.0, 0, 12.0), Vector3(9.6, 1.8, 12.0), 0.3],
				["76_standing_room", Vector3(0.0, 0, 9.5), Vector3(-4.8, 1.4, 5.2), 0.3],
				["77_porch", Vector3(0.0, 0, -9.0), Vector3(0.0, 2.6, 2.0), 0.3],
				["64_jack_moves", Vector3(1.2, 0, 16.5), Vector3(-4.0, 1.2, 22.0), 29.1],
				["65_the_grab", Vector3(-0.6, 1.1, 26.4), Vector3(-3.0, 1.0, 23.6), 3.2],
				["66_lifted", Vector3(-0.6, 1.1, 26.4), Vector3(-3.2, 1.1, 23.4), 1.0],
				["67_out_the_door", Vector3(-6.0, 0, 16.8), Vector3(-11.0, 1.4, 26.0), 2.4],
				["68_boarding", Vector3(-13.4, 0, 19.0), Vector3(-17.0, 1.7, 25.4), 2.0],
				["69_aboard", Vector3(-13.4, 0, 19.0), Vector3(-17.0, 1.9, 25.6), 1.6],
				["69b_surrey_close", Vector3(-14.2, 0, 27.9), Vector3(-17.0, 1.9, 25.4), 0.2],
				["70_drive_off", Vector3(-13.4, 0, 19.0), Vector3(-18.5, 1.6, 33.0), 2.0],
				["71_away", Vector3(-13.4, 0, 19.0), Vector3(-30.0, 2.0, 54.0), 5.0],
				["72_after", Vector3(0.0, 0, 9.0), Vector3(0.0, 2.0, 24.0), 14.0]]:
			var v: Array = aim.call(row[1], row[2])
			shots.append([row[0], v[0], v[1], v[2], row[3]])
	if OS.get_cmdline_user_args().has("panic"):     # founder 2026-12-03: the robbery panic runs out the BACK door (right of the stage)
		var aim2 := func(eye_l: Vector3, at_l: Vector3) -> Array:
			var e: Vector3 = road.from_house(eye_l)
			var t: Vector3 = road.from_house(at_l)
			var flat: float = Vector2(t.x - e.x, t.z - e.z).length()
			return [e, atan2(t.x - e.x, t.z - e.z), atan2(at_l.y - 1.6, flat)]
		shots = []
		for row in [["90_back_corner_before", Vector3(-1.0, 0, 13.0), Vector3(8.6, 1.3, 27.0), 29.0],
				["91_panic_starts", Vector3(-1.0, 0, 13.0), Vector3(8.6, 1.3, 27.0), 2.0],
				["92_running_back", Vector3(9.6, 0, 18.6), Vector3(9.3, 1.2, 31.9), 0.8],
				["93_at_the_back_door", Vector3(9.6, 0, 18.6), Vector3(9.3, 1.2, 31.9), 1.6],
				["94_out_behind_the_hall", Vector3(13.5, 0, 37.5), Vector3(9.2, 1.4, 32.0), 1.2],
				["95_front_doors_meanwhile", Vector3(0.0, 0, 10.0), Vector3(0.0, 1.6, 0.0), 0.3]]:
			var v: Array = aim2.call(row[1], row[2])
			shots.append([row[0], v[0], v[1], v[2], row[3]])
	if OS.get_cmdline_user_args().has("topdown"):   # floor plan from the rafters: where people stand, the aisle, the exit lane (crowd layout)
		shots = [["80_floor_plan_front", road.from_house(Vector3(0.0, 13.0, 9.0)), road.ROAD_YAW, -1.25, 0.6],
			["81_floor_plan_back", road.from_house(Vector3(0.0, 13.0, 20.0)), road.ROAD_YAW, -1.3, 0.2]]
	if OS.get_cmdline_user_args().has("jitter"):    # New Fixes C10: measure the auctioneer (run headless with --fixed-fps 30)
		await _jitter(road)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("contact"):   # New Fixes C10: the band's wrist-to-grip gaps over 8 s of playing (rendered: skeletons pose)
		road._player_pos = road.from_house(Vector3(0.4, 0, 18.0))
		var gaps := {}
		for i in 240:
			road.step(1.0 / 30.0)
			await get_tree().process_frame
			if i < 20:
				continue
			for bf in road.house()._band:
				var pl: Node = bf.get_node_or_null("Plays")
				if pl == null:
					continue
				var g: Dictionary = pl.contact_gap()
				for sd in g:
					var key: String = "%s/%s" % [bf.name, sd]
					var acc: Array = gaps.get(key, [0.0, 0.0, 0])
					gaps[key] = [maxf(acc[0], g[sd]), acc[1] + g[sd], acc[2] + 1]
		for key in gaps:
			print("CONTACT %s max %.1f cm mean %.1f cm" % [key, gaps[key][0] * 100.0, gaps[key][1] / maxf(1, gaps[key][2]) * 100.0])
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("chase"):      # he mounts up after the gang, the last moment of the episode, and its card
		await _chase(road)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("aftermath"):  # the hall as the heist film leaves it, and the gang leaving in the royal carriages
		await _aftermath(road)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("filmplay"):  # New Fixes C12: the theft film plays in the hall and play resumes on its last frame
		await _film_play(road)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("film"):      # New Fixes C12: clean keyframes for the Seedance theft film + the handoff pose
		await _film_keys(road)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("who"):       # F11: the people the arms probe flags, close up at the moment it flags them (cumulative times)
		var aim3 := func(eye_l: Vector3, at_l: Vector3) -> Array:
			var e: Vector3 = road.from_house(eye_l)
			var t: Vector3 = road.from_house(at_l)
			var flat: float = Vector2(t.x - e.x, t.z - e.z).length()
			return [e, atan2(t.x - e.x, t.z - e.z), atan2(at_l.y - 1.6, flat)]
		shots = []
		for row in [["w1_dressmaker_walk", Vector3(0.0, 0, 3.6), Vector3(-2.5, 1.0, 0.55), 1.0],
				["w2_checker_idle", Vector3(1.0, 0, 4.4), Vector3(2.6, 1.2, 1.3), 1.0],
				["w3_server_walk", Vector3(1.6, 0, 7.4), Vector3(-1.6, 1.1, 4.6), 0.5],
				["w4_crew_idle", Vector3(-2.6, 0, 19.0), Vector3(-4.05, 1.2, 22.85), 1.0],
				["w5_grandfather_idle", Vector3(4.6, 0, 16.0), Vector3(7.0, 1.2, 19.6), 1.0],
				["w6_bidders", Vector3(0.4, 0, 12.4), Vector3(-1.0, 1.3, 17.8), 2.0],
				["w7_jack_mark", Vector3(-5.2, 0, 17.6), Vector3(-8.4, 1.3, 21.4), 4.0],
				["w8_renegade", Vector3(0.45, 0, 20.6), Vector3(0.45, 2.6, 25.3), 4.0],
				["w9_jack_bid", Vector3(-5.2, 0, 17.6), Vector3(-8.4, 1.5, 21.4), 14.8]]:
			var v3: Array = aim3.call(row[1], row[2])
			shots.append([row[0], v3[0], v3[1], v3[2], row[3]])
	if OS.get_cmdline_user_args().has("arms"):      # F11: who in the hall holds his arms out (T-pose, a tray with no tray, a frozen wave)
		await _f11_arms(road)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("f11"):       # FIX THE SHIT F11: the whole auction from the floor, a frame every 1.5 s + a probe line
		await _f11_timeline(road)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("strips"):
		await _strips(road)
		get_tree().quit()
		return
	for s in shots:
		if s.size() > 5 and s[5] == "swell" and road.house() != null:
			road.house()._swell = 1.0
			for i in 12:
				await get_tree().process_frame
		elif s.size() > 5 and road.house() != null and road.house().grand != null:
			var g: Node = road.house().grand
			if s[5] == "burst":
				g._jet_t = 0.0
				g.burst()
			elif s[5] == "shower":
				g._jet_t = 0.0
				g.shower()
			for i in (40 if s[5] != "wait" else 25):
				await get_tree().process_frame
		road._player_pos = s[1]
		var t: float = s[4]
		var k: int = 0
		while t > 0.0:
			road.step(1.0 / 30.0)
			t -= 1.0 / 30.0
			k += 1
			if k % 6 == 0:                          # five times a game second is enough to age the bursts
				_tick_particles(road, 6.0 / 30.0)
		road._look_yaw = s[2]
		road._look_pitch = s[3]
		for i in 6:
			road.step(1.0 / 60.0)
			await get_tree().process_frame
		vp.get_texture().get_image().save_png("%s/%s.png" % [_out, s[0]])
		print("SHOT ", s[0], " beat=", road.get_beat_name(), " phase=", road.house().phase if road.house() != null else "-")
		if OS.get_cmdline_user_args().has("c8"):
			print("  player ", road._player_pos, " cam ", road.get_camera().global_position if road.has_method("get_camera") else Vector3.ZERO,
				" guards ", road.guards.map(func(g): return g.global_position), " said ", road.gate_said)
	get_tree().quit()


## U9 contact strips: the grab, the boarding and the departure as ten real frames each, rendered as they play (run with --fixed-fps 30:
## one game tick per rendered frame, so clips, IK, particles and the beat all keep the same clock). Sheets: tools/ep2_shots/heist_strips.sh.
func _strips(road: Node) -> void:
	var house: Node = road.house()
	var hz: Node = house.heist
	var vp: SubViewport = get_child(0) as SubViewport
	road._player_pos = road.from_house(Vector3(0.4, 0, 9.0))
	for i in 15:
		road.step(1.0 / 30.0)
	if OS.get_cmdline_user_args().has("driver"):     # U8: the driver shot on his box before they get there - Jack drives himself
		house.shot(hz.driver.position + Vector3(0, 6.0, 0), Vector3(0, -1, 0))
	house._steal(false)
	var look := func(eye_l: Vector3, at_l: Vector3) -> void:
		var e: Vector3 = road.from_house(eye_l)
		var t: Vector3 = road.from_house(at_l)
		road._player_pos = e
		road._look_yaw = atan2(t.x - e.x, t.z - e.z)
		road._look_pitch = atan2(at_l.y - 1.6, Vector2(t.x - e.x, t.z - e.z).length())
	# [name, start condition, eye, target (or "rig"), frames between saves]
	var rows: Array = [
		["grab", func() -> bool: return hz._reach.has(house.jack) or hz.contacts.has("gold_box"), Vector3(-0.6, 1.1, 26.4), Vector3(-3.0, 1.0, 23.6), 5],
		["board", func() -> bool: return not hz._climb.is_empty(), Vector3(-13.3, 0, 23.0), Vector3(-16.4, 1.7, 25.4), 6],
		["depart", func() -> bool: return hz.phase == "ride", Vector3(-12.6, 0, 26.6), "rig", 12],
	]
	for row in rows:
		var guard: int = 0
		while not (row[1] as Callable).call() and guard < 30 * 40:
			road.step(1.0 / 30.0)
			guard += 1
			await get_tree().process_frame
		for f in 10:
			for k in int(row[4]):
				var at: Vector3 = (hz.rig.position + Vector3(0, 1.6, 0)) if str(row[3]) == "rig" else row[3]
				look.call(row[2], at)
				road.step(1.0 / 30.0)
				await get_tree().process_frame
			vp.get_texture().get_image().save_png("%s/strip_%s_%02d.png" % [_out, row[0], f])
		print("STRIP ", row[0], " phase=", hz.phase)


## New Fixes C10 probe: 40 s of the hall at 30 fps, Renegade's root, yaw and head/hands sampled every frame. Prints every frame where his head
## or a hand jumps faster than a person moves, with the clip playing, so the cause (a clip swap, a facing snap, the arm override) is named.
func _jitter(road: Node) -> void:
	var house: Node = road.house()
	road._player_pos = road.from_house(Vector3(0.4, 0, 18.0))
	var ren: Ep2TownFolk = house.renegade
	var sk: Skeleton3D = ren.model.find_children("*", "Skeleton3D", true, false)[0]
	var bones := {"Head": sk.find_bone("Head"), "RightHand": sk.find_bone("RightHand"), "LeftHand": sk.find_bone("LeftHand"), "Hips": sk.find_bone("Hips")}
	var prev := {}
	var prev_yaw: float = ren.global_rotation.y
	var events: Array = []
	var worst := {}
	var dt: float = 1.0 / 30.0
	for i in 1200:
		road.step(dt)
		await get_tree().process_frame
		var yaw: float = ren.global_rotation.y
		var yaw_rate: float = absf(angle_difference(prev_yaw, yaw)) / dt
		prev_yaw = yaw
		var clip: String = ren._clip
		var ap: AnimationPlayer = ren.anim_player()
		for b in bones:
			var p: Vector3 = (sk.global_transform * sk.get_bone_global_pose(int(bones[b]))).origin
			if prev.has(b) and i > 3:
				var v: float = p.distance_to(prev[b]) / dt
				worst[b] = maxf(float(worst.get(b, 0.0)), v)
				var limit: float = 1.4 if b == "Head" or b == "Hips" else 3.0
				if v > limit:
					events.append("t=%.2f %s %.2f m/s clip=%s ap=%s@%.2f yaw_rate=%.1f phase=%s" % [i * dt, b, v, clip,
						ap.current_animation if ap else "-", ap.current_animation_position if ap and ap.current_animation != "" else -1.0, yaw_rate, house.phase])
			prev[b] = p
		var rel_head: Vector3 = sk.get_bone_global_pose(int(bones["Head"])).origin
		var rel_hand: Vector3 = sk.get_bone_global_pose(int(bones["RightHand"])).origin
		if prev.has("rh") and i > 3:
			var unit_s: float = sk.global_transform.basis.get_scale().y
			var vr: float = rel_hand.distance_to(prev["rh"]) * unit_s / dt
			var vh: float = rel_head.distance_to(prev["rhd"]) * unit_s / dt
			worst["rel_hand"] = maxf(float(worst.get("rel_hand", 0.0)), vr)
			worst["rel_head"] = maxf(float(worst.get("rel_head", 0.0)), vh)
			if vr > 2.5 or vh > 0.8:
				events.append("t=%.2f REL hand %.2f head %.2f m/s clip=%s ap=%s@%.2f" % [i * dt, vr, vh, clip, ap.current_animation if ap else "-",
					ap.current_animation_position if ap and ap.current_animation != "" else -1.0])
		prev["rh"] = rel_hand
		prev["rhd"] = rel_head
		if clip != str(prev.get("clip", "")):
			events.append("t=%.2f CLIP %s -> %s (ap %s) pos=%s" % [i * dt, prev.get("clip", ""), clip, ap.current_animation if ap else "-", ren.position])
			prev["clip"] = clip
		if yaw_rate > 3.0 and i > 3:
			events.append("t=%.2f YAW %.1f rad/s clip=%s" % [i * dt, yaw_rate, clip])
	print("JITTER worst m/s: ", worst)
	print("JITTER events: ", events.size())
	for e in events.slice(0, 60):
		print("  ", e)


## New Fixes C12: the theft film's keyframes, rendered from the real hall as the heist plays (no HUD, no gun in his hands: the film is
## the room's own picture), and the HANDOFF: the frame and pose where the crew bursts out of the side door, where play resumes.
## Writes <out>/kf_*.png and <out>/handoff.json. Run with --fixed-fps 30.
func _film_keys(road: Node) -> void:
	var house: Node = road.house()
	var hz: Node = house.heist
	var vp: SubViewport = get_child(0) as SubViewport
	vp.size = Vector2i(1280, 720)
	var held: Array = []
	for vi in road.find_children("*", "VisualInstance3D", true, false):
		if int((vi as VisualInstance3D).layers) & Ep2Viewmodel.VM_LIGHT_LAYER:
			held.append(vi)                             # the gun and gloves in his hands (lit on the viewmodel's own light layer)
	var hide := func() -> void:
		if road._hud_layer != null:
			road._hud_layer.visible = false
		for vi in held:
			if is_instance_valid(vi):
				(vi as VisualInstance3D).visible = false
	var look := func(eye_l: Vector3, at_l: Vector3) -> void:
		var e: Vector3 = road.from_house(eye_l)
		var t: Vector3 = road.from_house(at_l)
		road._player_pos = e
		road._look_yaw = atan2(t.x - e.x, t.z - e.z)
		road._look_pitch = atan2(at_l.y - 1.6, Vector2(t.x - e.x, t.z - e.z).length())
	var settle := func(frames: int, eye_l: Vector3, at_l: Vector3) -> void:
		for k in frames:
			look.call(eye_l, at_l)
			hide.call()
			road.step(1.0 / 30.0)
			await get_tree().process_frame
	var save := func(name: String) -> void:
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
		print("KEY ", name, " phase=", house.phase, "/", hz.phase)
	road._player_pos = road.from_house(Vector3(1.5, 0, 12.0))
	for i in 90:                                         # into the hall: the calls begin, the band plays
		road.step(1.0 / 30.0)
		await get_tree().process_frame
	# 1: the hall at its height - band on the stage, the pot on the block, Renegade calling, the crew among the crowd
	await settle.call(20, Vector3(1.6, 0, 11.5), Vector3(-1.0, 2.0, 25.5))
	await save.call("kf1_hall")
	house._steal(false)
	var guard: int = 0
	while not (hz._reach.has(house.jack) or hz.contacts.has("gold_box")) and guard < 30 * 30:
		await settle.call(1, Vector3(1.3, 0, 20.4), Vector3(-2.6, 1.2, 23.2))
		guard += 1
	# 2: Hammer's hands on the week's pot at the stage's lip
	await settle.call(6, Vector3(1.3, 0, 20.4), Vector3(-2.6, 1.2, 23.2))
	await save.call("kf2_pot")
	# 3: Renegade at the block, pointing, shouting
	await settle.call(20, Vector3(2.4, 0, 20.4), Vector3(0.45, 2.7, 25.3))
	await save.call("kf3_renegade")
	guard = 0
	while hz.phase != "out" and guard < 30 * 40:
		await settle.call(1, Vector3(-1.2, 0, 18.6), Vector3(-8.0, 1.3, 24.4))
		guard += 1
	# 4: the crew carries it off along the stage front, the floor ducking
	await settle.call(24, Vector3(-1.2, 0, 18.6), Vector3(-8.0, 1.3, 24.4))
	await save.call("kf4_carry")
	# 5 (HANDOFF): the first crewman reaches the side door - the frame play resumes on
	var eye := Vector3(-6.4, 0, 21.4)
	var at := Vector3(-11.0, 1.6, 25.9)
	guard = 0
	var lead: Node3D = null
	while guard < 30 * 40:
		lead = null
		for c in house.find_children("HammerCrew*", "", true, false):
			if lead == null or (c as Node3D).position.x < lead.position.x:
				lead = c
		if lead != null and lead.position.x < -10.4:
			break
		await settle.call(1, eye, at)
		guard += 1
	await settle.call(2, eye, at)
	await save.call("kf5_handoff")
	var crew: Array = []
	for c in house.find_children("HammerCrew*", "", true, false):
		crew.append([c.name, (c as Node3D).position])
	var f := FileAccess.open("%s/handoff.json" % _out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"eye_house": [eye.x, eye.y, eye.z], "at_house": [at.x, at.y, at.z], "house_phase": house.phase,
		"heist_phase": hz.phase, "frames_after_steal": guard, "crew": str(crew)}, " "))
	f.close()


## The heist film as the player meets it: a shot fired at the grounds, then he walks in through the doors. The film's picture a few
## seconds in, then the hall it hands back.
func _film_play(road: Node) -> void:
	var house: Node = road.house()
	var vp: SubViewport = get_child(0) as SubViewport
	vp.size = Vector2i(1280, 720)
	road._player_pos = road.from_house(Vector3(1.5, 0, -2.0))
	for i in 5:
		road.step(1.0 / 30.0)
	road._on_player_shot()
	print("FILMPLAY shot fired, phase='", house.phase, "' film owed=", house.film_owed)
	var z: float = -2.0
	while z < 6.0 and road._film == null:
		z += 0.11
		road._player_pos = road.from_house(Vector3(1.5, 0, z))
		road.step(1.0 / 30.0)
		await get_tree().process_frame
	print("FILMPLAY started=", road._film != null, " z=", z, " phase=", house.phase)
	if road._film == null:
		return
	for at in [4.0, 12.0]:
		var t0: int = Time.get_ticks_msec()
		while road._film != null and road._film._video.stream_position < at and Time.get_ticks_msec() - t0 < 40000:
			await get_tree().process_frame
		if road._film == null:
			break
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/fp_film_%ds.png" % [_out, int(at)])
		print("FILMPLAY picture at ", road._film._video.stream_position)
	if road._film != null:
		road._film.skip()
	for k in 40:                                        # the black fades (0.8 s)
		road.step(1.0 / 30.0)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/fp_resume.png" % _out)
	print("FILMPLAY resumed phase=", house.phase)


## FIX THE SHIT F11 (founder 2026-12-06: "Jack Hammer is just standing there"): the whole visit as the player sees it from the floor, a
## frame every 1.5 game seconds from the door to the room letting go, and one probe line per frame: phase, Jack (where, which clip, moving),
## the auctioneer's clip, the crew's clips. f11 shots: <out>/f11_NN.png. Run with --fixed-fps 30.
func _f11_timeline(road: Node) -> void:
	var vp: SubViewport = get_child(0) as SubViewport
	var house: Node = road.house()
	var eye_l := Vector3(0.6, 0, 12.6)
	var at_l := Vector3(-3.4, 1.5, 23.5)
	var e: Vector3 = road.from_house(eye_l)
	var t: Vector3 = road.from_house(at_l)
	var still: Vector3 = house.jack.position
	var jack_moved: float = 0.0
	var last: Vector3 = still
	for n in 44:
		for i in 45:
			road._player_pos = e
			road._look_yaw = atan2(t.x - e.x, t.z - e.z)
			road._look_pitch = -0.02
			road.step(1.0 / 30.0)
			await get_tree().process_frame
			jack_moved += house.jack.position.distance_to(last)
			last = house.jack.position
		vp.get_texture().get_image().save_png("%s/f11_%02d.png" % [_out, n])
		var crew: Array = []
		if house.heist != null:
			for c in house.heist.crew:
				crew.append("%s%s" % [c.current_clip(), "*" if c.is_walking() else ""])
		print("F11 %02d t=%.1f phase=%s jack=(%.1f,%.1f) clip=%s%s moved=%.1f ren=%s crew=%s band=%s" % [n, (n + 1) * 1.5, house.phase,
			house.jack.position.x, house.jack.position.z, house.jack.current_clip(), "*" if house.jack.is_walking() else "", jack_moved,
			house.renegade.current_clip(), crew, house.band_playing()])


## F11 arms probe (headless, --fixed-fps 30): 40 s of the visit, every 0.5 s, each person's worse hand: its height above the shoulder and
## its flat distance out from the body axis, in shoulder half-widths. "Out" = a hand within 25 cm of shoulder height and more than 2.2
## half-widths out (a T-pose or a flat wave). Prints the worst sample per person and the clip he was playing.
func _f11_arms(road: Node) -> void:
	var house: Node = road.house()
	road._player_pos = road.from_house(Vector3(0.6, 0, 12.6))
	var worst: Dictionary = {}
	var knees: Dictionary = {}
	var t: float = 0.0
	var secs: float = 40.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("secs="):
			secs = float(a.substr(5))
	while t < secs:
		for i in 15:
			road.step(1.0 / 30.0)
			await get_tree().process_frame
		t += 0.5
		var people: Array = house._folk + [house.jack]
		for f in people:
			var folk: Ep2TownFolk = f
			if folk == null or not folk.visible or folk.model == null:
				continue
			var rigs: Array = folk.model.find_children("*", "Skeleton3D", true, false)
			if rigs.is_empty():
				continue
			var sk: Skeleton3D = rigs[0]
			var g: Transform3D = sk.global_transform
			var hips: int = _bi(sk, "Hips")
			if hips < 0:
				continue
			var centre: Vector3 = (g * sk.get_bone_global_pose(hips)).origin
			for side in ["Left", "Right"]:
				var a: int = _bi(sk, side + "Arm")
				var h: int = _bi(sk, side + "Hand")
				var o: int = _bi(sk, ("Right" if side == "Left" else "Left") + "Arm")
				if a < 0 or h < 0 or o < 0:
					continue
				var sh: Vector3 = (g * sk.get_bone_global_pose(a)).origin
				var other: Vector3 = (g * sk.get_bone_global_pose(o)).origin
				var hand: Vector3 = (g * sk.get_bone_global_pose(h)).origin
				var half: float = maxf(Vector2(sh.x - other.x, sh.z - other.z).length() * 0.5, 0.05)
				var outw: float = Vector2(hand.x - centre.x, hand.z - centre.z).length() / half
				var dy: float = hand.y - sh.y
				var score: float = outw if absf(dy) < 0.25 else 0.0
				var key: String = "%s(%s)" % [folk.name, _model_name(folk)]
				if score > float(worst.get(key, [0.0])[0]):
					worst[key] = [score, folk.current_clip(), side, snappedf(t, 0.5), house.phase, Vector2(folk.position.x, folk.position.z)]
			# the knees: a man standing (not walking, not seated) with a knee bent past 35 deg reads as a crouch
			if not folk.is_walking() and not str(folk.current_clip()).contains("sit") and not str(folk.current_clip()).contains("bench"):
				for side in ["Left", "Right"]:
					var up: int = _bi(sk, side + "UpLeg")
					var kn: int = _bi(sk, side + "Leg")
					var an: int = _bi(sk, side + "Foot")
					if up < 0 or kn < 0 or an < 0:
						continue
					var a1: Vector3 = (g * sk.get_bone_global_pose(up)).origin
					var a2: Vector3 = (g * sk.get_bone_global_pose(kn)).origin
					var a3: Vector3 = (g * sk.get_bone_global_pose(an)).origin
					var bend: float = 180.0 - rad_to_deg((a1 - a2).angle_to(a3 - a2))
					var kk: String = "%s(%s)" % [folk.name, _model_name(folk)]
					if bend > float(knees.get(kk, [0.0])[0]):
						knees[kk] = [bend, folk.current_clip(), snappedf(t, 0.5)]
	var keys: Array = worst.keys()
	keys.sort_custom(func(x, y): return float(worst[x][0]) > float(worst[y][0]))
	for k in keys:
		var w: Array = worst[k]
		print("ARMS %-42s out=%.2f clip=%s %s t=%.1f phase=%s at=%s%s" % [k, w[0], w[1], w[2], w[3], w[4], w[5], "  <-- OUT" if float(w[0]) > 2.2 else ""])
	var kkeys: Array = knees.keys()
	kkeys.sort_custom(func(x, y): return float(knees[x][0]) > float(knees[y][0]))
	for k in kkeys:
		print("KNEE %-42s bend=%.0f clip=%s t=%.1f%s" % [k, knees[k][0], knees[k][1], knees[k][2], "  <-- CROUCH" if float(knees[k][0]) > 35.0 else ""])


func _bi(sk: Skeleton3D, n: String) -> int:
	var want: String = n.to_lower()
	for i in sk.get_bone_count():
		var have: String = sk.get_bone_name(i).to_lower()
		if have == want or have.ends_with(":" + want) or have.ends_with("_" + want):
			return i
	return -1


func _model_name(folk: Node) -> String:
	var m: Node = folk.get("model")
	return str(m.scene_file_path.get_file().get_basename()) if m != null and m.scene_file_path != "" else str(m.name if m != null else "-")


## The heist film's last frame in the engine: the hall from the floor (before and after), Renegade's wounds, the crowd down, the shot-up
## stage and back wall, then the gang's two royal carriages pulling out, seen from the porch and from the yard.
func _aftermath(road: Node) -> void:
	var house: Node = road.house()
	var vp: SubViewport = get_child(0) as SubViewport
	var look := func(eye_l: Vector3, at_l: Vector3) -> void:
		var e: Vector3 = road.from_house(eye_l)
		var t: Vector3 = road.from_house(at_l)
		road._player_pos = e
		road._look_yaw = atan2(t.x - e.x, t.z - e.z)
		road._look_pitch = atan2(at_l.y - eye_l.y - 1.6, Vector2(t.x - e.x, t.z - e.z).length())
	var snap := func(shot_name: String) -> void:
		for i in 6:
			road.step(1.0 / 60.0)
			await get_tree().process_frame
		vp.get_texture().get_image().save_png("%s/%s.png" % [_out, shot_name])
		print("SHOT ", shot_name, " phase=", house.phase)
	road._player_pos = road.from_house(Vector3(0.0, 0, -2.0))
	for i in 20:
		road.step(1.0 / 30.0)
	road.film_played = true                              # the "before" frames: the hall as it stands, no film
	for row in [["a00_hall_before", Vector3(0.0, 0, 3.4), Vector3(0.0, 2.6, 26.0)], ["a01_seats_before", Vector3(-1.2, 0, 21.0), Vector3(-5.0, 0.8, 13.0)],
			["a01b_stage_before", Vector3(0.0, 0, 16.0), Vector3(0.0, 2.6, 28.0)],
			["a01c_pews", Vector3(-1.2, 0, 13.0), Vector3(-5.0, 0.5, 16.0)],
			["a01d_window_lamps", Vector3(2.0, 0, 11.0), Vector3(10.8, 3.8, 14.0)],
			["a01e_proscenium", Vector3(-3.0, 0, 18.5), Vector3(-6.6, 5.6, 23.8)],
			["a01f_bleachers", Vector3(2.0, 0, 9.0), Vector3(9.2, 1.0, 12.5)]]:
		look.call(row[1], row[2])
		await snap.call(row[0])
	house.reset()
	road.film_played = false
	look.call(Vector3(0.0, 0, -1.0), Vector3(0.0, 1.6, 10.0))
	for i in 10:
		road.step(1.0 / 30.0)
	look.call(Vector3(0.0, 0, Ep2AuctionHouse.Z0 + 1.0), Vector3(0.0, 1.6, 12.0))
	road.step(1.0 / 30.0)
	await snap.call("a02_film_on_first_step")
	if house.phase == "":
		house.film_heist(road.hammer_men())
	road._on_heist_film_done()
	for i in 45:
		road.step(1.0 / 30.0)
		await get_tree().process_frame
	var ren_at: Vector3 = Ep2AuctionHouse.RENEGADE_MARK
	for row in [["a03_resume_view", Ep2HeistAftermath.RESUME_EYE * Vector3(1, 0, 1), ren_at + Vector3(0, 1.45, 0)],
			["a04_renegade_wounds", ren_at + Vector3(0.1, 0.3, -1.25), ren_at + Vector3(0, 1.3, 0)],
			["a05_crowd_down_left", Vector3(-0.6, 0, 20.5), Vector3(-5.0, 0.6, 13.0)],
			["a06_crowd_down_right", Vector3(0.6, 0, 20.5), Vector3(5.0, 0.6, 13.0)],
			["a07_band_down", Vector3(1.0, 0, 21.5), Vector3(4.2, 1.2, 27.4)],
			["a08_shot_up_stage", Vector3(0.0, 0, 16.0), Vector3(0.0, 2.6, 28.0)]]:
		look.call(row[1], row[2])
		await snap.call(row[0])
	var getaway: Ep2HeistGetaway = house.aftermath.getaway
	var t: float = 0.0
	for row in [[0.4, "a09_boarding_porch", Vector3(3.0, 0, -1.0), Vector3(14.0, 1.6, -14.0)],
			[3.5, "a10_palace_pulls_out", Vector3(5.0, 0, -3.0), "palace"],
			[7.0, "a11_past_the_hall", Vector3(8.0, 0, -1.5), "palace"],
			[11.0, "a12_coach_follows", Vector3(5.0, 0, -6.0), "coach"],
			[16.0, "a13_both_away", Vector3(13.0, 0, -8.0), "coach"],
			[24.0, "a14_off_down_the_road", Vector3(26.0, 0, 22.0), "palace"]]:
		while t < float(row[0]):
			road._player_pos = road.from_house(row[2])
			road.step(1.0 / 30.0)
			t += 1.0 / 30.0
		var at = row[3]
		if at is String:
			var rig: Node3D = getaway.carriages[0 if at == "palace" else 1].rig
			at = road.to_house(rig.global_position) + Vector3(0, 1.6, 0)
		look.call(row[2], at)
		await snap.call(row[1])


func _chase(road: AuctionRoadChamber) -> void:
	var house: Node = road.house()
	var vp: SubViewport = get_child(0) as SubViewport
	road._player_pos = road.from_house(Vector3(0.0, 0, -2.0))
	road.film_played = true
	while not house.built:
		road.step(1.0 / 30.0)
	house.film_heist(road.hammer_men())
	road._on_heist_film_done()
	road._hitched = true
	road._mounted = false
	for i in 420:
		road._player_pos = road.from_house(Vector3(-6.5, 0, -14.0))
		road.step(1.0 / 30.0)
	road._horse.position = road._player_pos + Vector3(1.0, 0, 0)
	var at: Vector3 = house.aftermath.getaway.carriages[0].rig.global_position - road._player_pos
	road._look_yaw = atan2(at.x, at.z)
	road._look_pitch = 0.0
	road.start_rig()
	for i in 66:
		road.step(1.0 / 30.0)
		await get_tree().process_frame
		if i % 16 == 15:
			vp.get_texture().get_image().save_png("%s/b00_ride_%d.png" % [_out, i])
	vp.get_texture().get_image().save_png("%s/b01_mounted.png" % _out)
	var entry: Node = (load("res://src/episode2/ep2_entry.gd") as GDScript).new()
	vp.add_child(entry)
	if entry._gate != null:
		entry._gate.hide()
	entry._chase_begun = true
	entry._on_session_complete()
	for i in 4:
		await get_tree().process_frame
	vp.get_texture().get_image().save_png("%s/b02_ending_card.png" % _out)
