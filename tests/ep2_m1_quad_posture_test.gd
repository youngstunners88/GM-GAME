extends Node
## FIX THE SHIT 7 M1 (founder 2026-12-18: "I dont like the way Inferno is so crouched when he's on the bike. I understand when he's
## driving through the forest with the bears but afterwards he should relax"). Ep2TownQuad.QuadPosture, owned by the woods ride
## (WoodsQuadChamber.quad_posture); the town always rides CRUISE. Measured on the FINAL pose (after every skeleton modifier: the
## bars hold leans his spine to reach the grips) through real frames:
##   1 woods ride, bears on the road: ALERT, folded low (torso >= 35 deg off upright)
##   2 past the clear mark: CRUISE, sat up (torso <= 25 deg), head above both shoulders, palms still on the grips, no snap
##   3 past the clear mark with an alert road bear on the quad: stays ALERT
##   4 the town ride (the founder's picture): sat up, head above both shoulders, palms on the grips
## Old code (the fold frozen at 4.0 s everywhere) fails 2 and 4.
const DT := 1.0 / 60.0
var _checks: int = 0
var _fails: int = 0
var _pitch: float = NAN
var _head_up: float = NAN


func check(name: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["[PASS]" if ok else "[FAIL]", name, detail])


## Torso pitch (Hips -> Head against up, in his own frame) and head-above-shoulders margin, read after the modifiers ran.
func _watch(b: Ep2Actor) -> void:
	var sk: Skeleton3D = b.skeleton
	sk.skeleton_updated.connect(func():
		var ib: Transform3D = b.global_transform.affine_inverse()
		var g: Transform3D = sk.global_transform
		var hp: Vector3 = ib * (g * sk.get_bone_global_pose(sk.find_bone("Hips")).origin)
		var hd: Vector3 = ib * (g * sk.get_bone_global_pose(sk.find_bone("Head")).origin)
		var t: Vector3 = hd - hp
		_pitch = rad_to_deg(atan2(t.z, t.y))
		var hw: float = (g * sk.get_bone_global_pose(sk.find_bone("Head")).origin).y
		var ls: float = (g * sk.get_bone_global_pose(sk.find_bone("LeftArm")).origin).y
		var rs: float = (g * sk.get_bone_global_pose(sk.find_bone("RightArm")).origin).y
		_head_up = hw - maxf(ls, rs))


func _palms(b: Ep2Actor) -> float:
	var h: Ep2BullHipFire = Ep2BullHipFire.of(b)
	if h == null or is_nan(h.left_error) or is_nan(h.right_error):
		return INF
	return maxf(h.left_error, h.right_error)


func _ready() -> void:
	await _woods()
	await _town()
	print("EP2_M1_QUAD_POSTURE: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _woods() -> void:
	var w: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.set_physics_process(false)
	w.debug_invulnerable = true
	await get_tree().process_frame
	w._beat = w.Beat.RIDE
	w._begin_ride()
	_watch(w._bull)
	for i in 60:
		w.step(DT)
		await get_tree().process_frame
	check("M1 woods ride with bears on the road: Inferno rides ALERT", w.quad_posture == Ep2TownQuad.QuadPosture.ALERT, "posture %d" % w.quad_posture)
	check("M1 woods ride ALERT: folded low behind the bars (torso %.0f deg >= 35)" % _pitch, _pitch >= 35.0)
	# the road clear: just past Inferno's own "clear" mark
	w._ride_s = 0.87 * WoodsQuadChamber.PICKET_ROAD_LEN + 75.0
	var worst_step: float = 0.0
	var prev: float = _pitch
	var worst_palm: float = 0.0
	for i in 150:
		w.step(DT)
		await get_tree().process_frame
		worst_step = maxf(worst_step, absf(_pitch - prev))
		prev = _pitch
		if i > 90:
			worst_palm = maxf(worst_palm, _palms(w._bull))
	check("M1 past the clear mark: Inferno rides CRUISE", w.quad_posture == Ep2TownQuad.QuadPosture.CRUISE, "posture %d" % w.quad_posture)
	check("M1 CRUISE in the woods: sat up (torso %.0f deg <= 25)" % _pitch, _pitch <= 25.0)
	check("M1 CRUISE in the woods: head above both shoulders (%.2f m)" % _head_up, _head_up > 0.05)
	check("M1 CRUISE in the woods: palms stay on the grips (worst %.1f cm)" % (worst_palm * 100.0), worst_palm < 0.05)
	check("M1 sitting up is the clip's own motion, not a snap (worst %.1f deg in one frame)" % worst_step, worst_step < 8.0)
	# a bear on the quad past the mark keeps him down
	w._begin_ride()
	check("M1 a restarted ride begins ALERT again", w.quad_posture == Ep2TownQuad.QuadPosture.ALERT)
	w._ride_s = 0.87 * WoodsQuadChamber.PICKET_ROAD_LEN + 75.0
	var bear: Ep2BearBrain = null
	for b in w._bears:
		var br: Ep2BearBrain = b
		if not br.is_dead() and str(br.get_meta("group", "")) == "road":
			bear = br
			break
	check("M1 the woods have a live road bear to test with", bear != null)
	if bear != null:
		var q0: Vector3 = w._ride_sample(w._ride_s)[0]
		bear.actor.position = q0 + Vector3(6.0, 0.0, 6.0)
		bear.alarm(q0)
		for i in 30:
			bear.actor.position = w._quad.position + Vector3(6.0, 0.0, 6.0)
			bear.alarm(w._quad.position)
			w.step(DT)
			await get_tree().process_frame
		check("M1 an alert road bear on the quad past the mark: Inferno stays ALERT", w.quad_posture == Ep2TownQuad.QuadPosture.ALERT,
			"posture %d alert %s" % [w.quad_posture, bear.is_alert()])
	w.queue_free()
	await get_tree().process_frame


func _town() -> void:
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	await get_tree().process_frame
	town._quad_comes_back()
	_pitch = NAN
	_watch(town._bull)
	var worst_pitch: float = -INF
	var worst_head: float = INF
	var worst_palm: float = 0.0
	var n: int = 0
	for i in 60 * 6:
		if town._bull_task != "riding":
			break
		town._tick_bull_back(DT)
		await get_tree().process_frame
		if i > 20 and town._bull_task == "riding" and not is_nan(_pitch):
			n += 1
			worst_pitch = maxf(worst_pitch, _pitch)
			worst_head = minf(worst_head, _head_up)
			worst_palm = maxf(worst_palm, _palms(town._bull))
	check("M1 town ride measured (%d frames)" % n, n > 60)
	check("M1 town ride (his picture): sat up the whole ride (worst torso %.0f deg <= 25)" % worst_pitch, worst_pitch <= 25.0)
	check("M1 town ride: head above both shoulders (worst %.2f m)" % worst_head, worst_head > 0.05)
	check("M1 town ride: palms on the grips (worst %.1f cm)" % (worst_palm * 100.0), worst_palm < 0.05)
	town.queue_free()
	await get_tree().process_frame
