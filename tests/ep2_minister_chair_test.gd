extends Node
## Mike Dean sits on a chair on his platform behind the counter, stands up the moment he speaks and sits down once he has said it all.
## Read off his drawn bones in the real office: both visits, a word while he is sitting down, the panic run, and the woods' copy of the room.
## Prints EP2_MINISTER_CHAIR: N checks, M FAIL.
const D := 1.0 / 60.0
var _checks := 0
var _fails := 0
var c: GoldTownChamber = null
var tap: Ep2SpatialTap = null
var sk: Skeleton3D = null
var inv: Transform3D
var hips := -1
var worst_step := 0.0
var worst_foot := 0.0
var prev := Vector3.INF


func check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


## One step of the room, then his hips in the office's own frame.
func _step(watch_feet: bool = true) -> Vector3:
	c.step(D)
	await get_tree().process_frame
	var at: Vector3 = inv * tap.world(hips).origin
	if prev.is_finite():
		worst_step = maxf(worst_step, at.distance_to(prev))
	prev = at
	if watch_feet:
		for f in ["Foot.L", "Foot.R", "Foot_L", "Foot_R"]:
			var b: int = sk.find_bone(f)
			if b >= 0:
				worst_foot = maxf(worst_foot, absf((inv * tap.world(b).origin).y - GoldTownChamber.MINISTER_STEP - 0.087))
	return at


func _is_seated(h: Vector3) -> bool:
	return h.y < GoldTownChamber.MINISTER_STEP + 0.68


func _ready() -> void:
	GameManager.personal_armory = {}
	c = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	inv = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Certificates")).affine_inverse()
	var m: Ep2TownFolk = c.get_minister()
	sk = Ep2SpatialFit.skeleton_of(m.model)
	tap = Ep2SpatialFit.attach_tap(m.model)
	hips = sk.find_bone("Hips")
	c.skip_armory_intro()
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Certificates", GoldTownChamber.OFFICE_SPOT)
	c._beat = GoldTownChamber.Beat.STABLES                         # no story beat of its own: only the lines below
	for i in 30: await _step()
	var h: Vector3 = await _step()
	var chair: Node3D = c.find_child("MinisterChair*", true, false) as Node3D
	var step: Node3D = c.find_child("MinisterStep", true, false) as Node3D
	check("a chair stands on his platform, behind him", chair != null and chair.is_visible_in_tree() and absf((inv * chair.global_position).y - GoldTownChamber.MINISTER_STEP) < 0.01
		and (inv * chair.global_position).z < GoldTownChamber.MINISTER_DESK.z - 0.2)
	check("he is sitting before anyone speaks", _is_seated(h), "hips %.2f m over the platform" % (h.y - GoldTownChamber.MINISTER_STEP))
	if chair == null:
		_end()
		return
	var bb := AABB()
	for mi in chair.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (inv * (mi as Node3D).global_transform) * (mi as MeshInstance3D).get_aabb()
		bb = b if bb.size == Vector3.ZERO else bb.merge(b)
	var sb: AABB = (inv * step.global_transform) * (step as MeshInstance3D).get_aabb()
	check("all of the chair is on the platform, and the platform's front edge and height are as they were", bb.position.z >= sb.position.z - 0.005 and bb.end.z <= sb.end.z
		and bb.position.x >= sb.position.x and bb.end.x <= sb.end.x and absf(sb.end.z - (GoldTownChamber.MINISTER_DESK.z + 0.45)) < 0.01 and absf(sb.end.y - 0.5) < 0.005,
		"chair z %.2f..%.2f, platform z %.2f..%.2f" % [bb.position.z, bb.end.z, sb.position.z, sb.end.z])
	var seat_top: float = GoldTownChamber.MINISTER_STEP + Ep2SeatPose.SEAT_TOP
	check("his hips are on the seat", h.y - 0.0266 - seat_top > 0.05 and h.y - 0.0266 - seat_top < 0.13 and h.z < bb.end.z and h.z > bb.position.z, "hip joints %.3f m over the seat" % (h.y - 0.0266 - seat_top))
	var hand_l: Vector3 = inv * tap.world(sk.find_bone("Hand.L") if sk.find_bone("Hand.L") >= 0 else sk.find_bone("Hand_L")).origin
	var hand_r: Vector3 = inv * tap.world(sk.find_bone("Hand.R") if sk.find_bone("Hand.R") >= 0 else sk.find_bone("Hand_R")).origin
	check("his hands are folded in his lap, not held in the air", hand_l.distance_to(hand_r) < 0.20 and maxf(hand_l.y, hand_r.y) - h.y < 0.16 and minf(hand_l.z, hand_r.z) - h.z > 0.12,
		"%.2f m apart, %.2f m over his hips" % [hand_l.distance_to(hand_r), maxf(hand_l.y, hand_r.y) - h.y])
	for visit in [["first", GoldTownChamber.MINISTER1_LINES], ["second", GoldTownChamber.MINISTER2_LINES]]:
		await _visit(visit[0], visit[1])
	check("his feet stay planted on the platform, sitting and rising", worst_foot < 0.02, "%.3f m" % worst_foot)
	check("no jump anywhere in it (hips, a frame)", worst_step < 0.03, "%.3f m" % worst_step)
	# --- a word while he is on his way down turns him round where he is
	worst_step = 0.0
	c._speak("town_cert1_0")
	var low := false
	for i in 60 * 8:
		h = await _step()
		if c._minister_seat.state == Ep2SeatedSpeaker.Seat.LOWERING and c._minister_seat._t > 0.5:
			low = true
			break
	c._speak("town_minister2_11")
	for i in 66: h = await _step()
	check("spoken to on his way down, he comes straight back up", low and not _is_seated(h) and worst_step < 0.03, "%.3f m a frame" % worst_step)
	for i in 60 * 6: h = await _step()
	check("...and sits again after", _is_seated(h))
	# --- the panic run starts from the chair
	c._opp.place(GoldTownChamber.OPP_MARK)
	c._opp.fall_dead()
	c._player_pos = GoldTownChamber.DUEL_MARK
	c._advance_to(GoldTownChamber.Beat.WON)
	var ran_seated := false
	var through := false
	var out := false
	for i in 60 * 14:
		h = await _step(false)
		if m.is_walking() and _is_seated(h) and absf(h.x - GoldTownChamber.MINISTER_DESK.x) < 0.3 and h.z < -5.0: ran_seated = true
		if h.z > -5.0 and h.z < -4.2 and h.x > -1.6 and h.x < 2.75: through = true
		if h.z > 0.5:
			out = true
			break
	check("the shot in the street: he gets up off the chair, then runs out round the counter", out and not ran_seated and not through, "out %s, walked seated %s, through the counter %s" % [out, ran_seated, through])
	# --- the woods' copy of the room shows the same man on the same chair
	var other := Node3D.new()
	add_child(other)
	var copies: Array = GoldTownChamber.build_office_stand_ins(other)
	for i in 4: await get_tree().process_frame
	var twin: Ep2TownFolk = copies[1]
	var tsk: Skeleton3D = Ep2SpatialFit.skeleton_of(twin.model)
	var th: Vector3 = inv * (tsk.global_transform * tsk.get_bone_global_pose(tsk.find_bone("Hips")).origin)
	var tchair: Node3D = other.find_child("OfficeMinisterChair*", true, false) as Node3D
	check("the office seen from the street before the hand-over: he sits on the same chair there", _is_seated(th) and tchair != null and tchair.global_position.distance_to(chair.global_position) < 0.01, str(th))
	_end()


func _visit(which: String, lines: Array) -> void:
	var seat: Ep2SeatedSpeaker = c._minister_seat
	var rises: int = seat.rises
	var sits: int = seat.sits
	c._start_show(c._minister_steps(lines, GoldTownChamber.MINISTER_WALL_LINE), false)
	var up_at := -1.0
	var bobbed := false
	var ended := -1.0
	var down_at := -1.0
	var early := false
	var t := 0.0
	while t < 90.0 and down_at < 0.0:
		var h: Vector3 = await _step()
		t += D
		var g: Ep2NpcGesture = c._gestures["minister"]
		if up_at < 0.0 and h.y > GoldTownChamber.MINISTER_STEP + 0.82: up_at = t
		if _is_seated(h) and g.raised() > 0.05: early = true
		if up_at >= 0.0 and c._show_active and seat._talk > Ep2SeatedSpeaker.QUIET_S and _is_seated(h): bobbed = true
		if ended < 0.0 and up_at > 0.0 and seat._talk <= Ep2SeatedSpeaker.QUIET_S and seat._talk > 0.0 and not c._show_active: ended = t
		if up_at > 0.0 and _is_seated(h) and not c._show_active: down_at = t
	check("the %s visit: on his feet within 1.3 s of his first word" % which, up_at > 0.0 and up_at <= 1.3, "%.2f s" % up_at)
	check("...one rise and one sit for all his lines, no bobbing between them", seat.rises == rises + 1 and seat.sits == sits + 1 and not bobbed, "%d up, %d down" % [seat.rises - rises, seat.sits - sits])
	check("...back on his chair after the last line", down_at > 0.0, "%.1f s" % down_at)
	check("...and he never gestures from the chair", not early)
	for i in 60: await _step()


func _end() -> void:
	print("EP2_MINISTER_CHAIR: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
