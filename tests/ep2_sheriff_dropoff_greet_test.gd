extends Node
## R3 (founder 2026-12-17: "Why is the Sheriff delayed again!!!!! I told you about this 100 times"). The doorway greeting lives in the
## town room (GoldTownChamber), but after Inferno's drop-off Lil Blunt stands in the QUAD room's copy of the town, whose office holds
## stand-ins that cannot speak; that room handed over only once Bull was 110 m away (~11 s), and the office door is ~4 s' walk from the
## drop-off. Walking straight there, he stood in front of a mute Sheriff until the cut. ep2_sheriff_greet_test starts in the town room,
## so it never saw this. This gate runs the real drop-off -> office walk across the two rooms:
##   - standing at the drop-off while Bull rides away, the quad room keeps him (nothing changes);
##   - walking up to the office door with Bull still in sight, the quad room asks to hand over BEFORE the doorway;
##   - the hand-over carries Bull's ride-off (from where the quad is) and the town room carries it on: same place, moving, Bull seated;
##   - in the town room, walking on in, the Sheriff's first line starts within 0.5 s of the doorway and control is never taken;
##   - the eye is only turned for a glance, never held for the whole conversation (no fight with the mouse).
var _checks := 0
var _fails := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	GameManager.personal_armory = {}
	var w: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(w)
	w.setup(0, [], 0)
	for i in 5:
		await get_tree().process_frame
	var q: Node3D = w.get_quad_node()
	# the drop-off as _begin_dropoff leaves it: quad in the street at the drop point, Lil Blunt on foot beside it, Bull away up the road
	w._riding = false
	w._beat = WoodsQuadChamber.Beat.DROPOFF
	q.position = Ep2GoldTown.DROP_POINT
	w._quad_yaw = 0.0
	w._player_pos = Ep2GoldTown.DROP_POINT + Vector3(-2.2, 0.0, 0.6)
	w._bull_ride_off()
	w._dropoff_done = true
	w._show_active = false
	w._show_blocks_control = false
	var res: Array = []
	w.chamber_cleared.connect(func(r: Dictionary) -> void: res.append(r))
	for i in 20:
		w._tick_dropoff(1.0 / 60.0)
	check("at the drop-off, with Bull riding away, the quad room keeps him (Bull still in sight)", q.visible and res.is_empty() and not w.heading_for_office())
	# walk to the office door at the town's walking pace
	var door: Vector3 = Ep2GoldTown.door_world("Bldg_Certificates", 0.0)
	var t := 0.0
	var ride: Dictionary = {}
	while t < 8.0 and res.is_empty():
		var d := Vector3(door.x - w._player_pos.x, 0.0, door.z - w._player_pos.z)
		w._player_pos += d.normalized() * minf(3.0 / 60.0, d.length())
		if w.heading_for_office() and ride.is_empty():
			ride = w.bull_rideoff_handoff()
		w._tick_dropoff(1.0 / 60.0)
		t += 1.0 / 60.0
	var inv: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Certificates")).affine_inverse()
	var lz: float = (inv * w._player_pos).z
	check("walking to the office with Bull still in sight, the quad room hands over to the town", res.size() == 1 and str(res[0].get("next_chamber", "")) == "gold_town",
		str(res))
	check("...before he reaches the doorway (the town room is live first)", lz > GoldTownChamber.OFFICE_LOOK_Z, "%.2f m out" % lz)
	check("...within ~2 s of setting off (no wait for Bull to be 110 m away)", t < 2.5, "%.2f s" % t)
	var h: Dictionary = w.get_handoff()
	var r: Dictionary = h.get("bull_rideoff", {})
	var pts: Array = r.get("pts", [])
	check("the hand-over carries Bull's ride-off from where the quad is", pts.size() >= 2 and (pts[0] as Vector3).distance_to(q.position) < 0.05 and float(r.get("v", 0.0)) > 0.0,
		"%d pts, v %.1f" % [pts.size(), float(r.get("v", 0.0))])
	var quad_at: Vector3 = q.position
	var me: Vector3 = w._player_pos
	w.queue_free()
	await get_tree().process_frame
	# the town room takes over with that handoff
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	town.handoff = h
	add_child(town)
	town.setup()
	for i in 3:
		await get_tree().process_frame
	var tq: Node3D = town._quad
	var bull: Ep2Actor = town.get_bull()
	check("the town room carries Bull's ride-off on: the quad where it was, Bull seated on it, riding off", tq != null and tq.visible and tq.position.distance_to(quad_at) < 5.0
		and bull != null and bull.visible and town.bull_task() == "riding_off" and bull.position.distance_to(tq.position) < 2.0,
		"%s vs %s, %s" % [str(tq.position if tq != null else Vector3.INF), str(quad_at), town.bull_task()])
	check("...and Lil Blunt is where he was (one street, one cut)", town.get_player_position().distance_to(Vector3(me.x, 0.0, me.z)) < 0.05)
	var said: Array = []
	town.line_spoken.connect(func(id: String) -> void: said.append(id))
	var goal: Vector3 = Ep2GoldTown.local_to_world("Bldg_Certificates", GoldTownChamber.OFFICE_SPOT)
	var door_t := -1.0
	var voice_t := -1.0
	var lost_control := false
	var look_held := 0.0
	var quad0: Vector3 = tq.position if tq != null else Vector3.ZERO
	t = 0.0
	while t < 12.0:
		var p: Vector3 = town.get_player_position()
		var d := Vector2(goal.x - p.x, goal.z - p.z)
		town.set_move_input(Vector2(0.0, 1.0) if d.length() > 0.5 else Vector2.ZERO)
		if not town.look_goal_on() and d.length() > 0.3:
			town._look_yaw = atan2(d.x, d.y)
		await get_tree().process_frame
		var dt: float = get_process_delta_time()
		t += dt
		var z: float = (inv * town.get_player_position()).z
		# "at the door": within the doorstep's reach of the storefront (1.2 m) and of the door itself (3.6 m either side) - where he
		# stands when he walks over from the drop-off at an angle and slides along the boards into the doorway
		if door_t < 0.0 and z < GoldTownChamber.OFFICE_LOOK_Z and absf((inv * town.get_player_position()).x) < 3.6:
			door_t = t
		if OS.has_environment("GREET_DEBUG") and voice_t < 0.0 and door_t >= 0.0:
			print("DBG x=%.2f t=%.2f z=%.2f beat=%s show=%s hold=%.2f law=%s" % [(inv * town.get_player_position()).x, t, z, town.get_beat_name(), town._show_active, town._hold, str(town._law.suspends_story() if town._law != null else false)])
		if voice_t < 0.0 and said.has("vo_sheriff_1"):
			voice_t = t
		if said.has("vo_sheriff_1") and not town.has_player_control():
			lost_control = true
		if town.look_goal_on():
			look_held += dt
		if voice_t >= 0.0 and t - voice_t > 8.0:
			break
	check("in the town room the Sheriff's first line starts within 0.5 s of the doorway", door_t >= 0.0 and voice_t >= 0.0 and voice_t - door_t <= 0.5,
		"door %.2f s, voice %.2f s" % [door_t, voice_t])
	check("he keeps walking: control is never taken while the Sheriff talks", not lost_control)
	check("the eye is turned for a glance only, never held through the talk (< 3 s held of 8 s)", look_held < 3.0, "%.1f s" % look_held)
	check("meanwhile Bull rode on up the road", tq != null and (not tq.visible or tq.position.distance_to(quad0) > 20.0))
	town.queue_free()
	await get_tree().process_frame
	print("EP2_SHERIFF_DROPOFF_GREET: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
