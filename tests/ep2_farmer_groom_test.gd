extends Node
## The farmer at the trough: he climbs down off his cart, walks round to his donkey, brushes her on the hide, not in it or in the air, turns to
## Lil Blunt who comes near and says a word, goes back to the brush, and is on his seat again when the cart leaves. Run headless.

const DT := 1.0 / 30.0
var checks := 0
var failures := 0


func check(what: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failures += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", what, detail])


func _ready() -> void:
	var cart := Ep2RoadCart.new()
	add_child(cart)
	await cart.build("", 1.0)
	cart.advance_motion(DT, 0.05)
	check("driving, he sits on the seat", not cart.on_foot() and cart._farmer.position.is_equal_approx(Ep2RoadCart.SEAT))
	cart.drink_at_trough = true
	cart.set_parked(true)
	var g: Ep2FarmerGroom = cart.groom
	var last: Dictionary = {}
	var jump := 0.0
	var under := INF
	var planted := 0.0
	var pinned: Dictionary = {}
	while g.clock < Ep2FarmerGroom.settled():
		cart.advance_motion(DT, 0.0)
		var now: Dictionary = _where(cart)
		for k in now:
			if last.has(k): jump = maxf(jump, now[k].distance_to(last[k]) / DT)
		for s in ["foot_l", "foot_r"]:
			under = minf(under, now[s].y)
			if now[s].y < Ep2FarmerGroom.ANKLE + 0.004 and last.has(s) and last[s].y < Ep2FarmerGroom.ANKLE + 0.004:
				var slid: float = now[s].distance_to(last[s]) / DT
				planted = maxf(planted, slid)
		last = now
	check("nothing of him jumps on the way down and round to her", jump < 4.0, "%.1f m/s at most" % jump)
	check("his boots never go into the ground", under > Ep2FarmerGroom.ANKLE - 0.02, "%.3f m" % under)
	check("a boot on the ground stays there while the other goes", planted < 0.35, "%.2f m/s" % planted)
	check("he stands on the ground at her side", g.is_brushing() and absf(cart._farmer.position.y - Ep2FarmerGroom.HIPS) < 0.05 and g.spot().distance_to(Ep2FarmerGroom.BY_HER) < 0.08)
	var hide := Vector2(INF, -INF)
	var stroke := Vector2(INF, -INF)
	for k in int(Ep2RoadCart.DRINK_CYCLE / DT):
		cart.advance_motion(DT, 0.0)
		var b: Vector3 = g._brush.position + g._brush.basis.y * 0.032          # the bristles' ends
		hide = Vector2(minf(hide.x, b.x), maxf(hide.y, b.x))
		stroke = Vector2(minf(stroke.x, b.y), maxf(stroke.y, b.y))
	check("the brush goes over her shoulder in long strokes while she drinks", g._brush.visible and stroke.y - stroke.x > 0.2 and hide.x > 0.10 and hide.y < 0.36, "x %s, y %s" % [str(hide), str(stroke)])
	check("the reins are hitched to the seat, not in the air", cart.to_global(cart._rein_end(0)).y < 1.3)
	var him := Vector3(2.6, 0.0, 3.4)
	var looked := 0
	for k in 90:
		looked += int(cart.attend(DT, him))
		cart.advance_motion(DT, 0.0)
	var to: Vector3 = (him - cart._farmer.position) * Vector3(1, 0, 1)
	check("Lil Blunt comes up: he looks up once and turns to him", looked == 1 and cart._farmer.basis.z.angle_to(to.normalized()) < 0.15, "%d, %.2f rad" % [looked, cart._farmer.basis.z.angle_to(to.normalized())])
	for k in 180:
		cart.attend(DT, Vector3(9.0, 0.0, 9.0))
		cart.advance_motion(DT, 0.0)
	check("he goes back to brushing when Lil Blunt has gone", g.is_brushing() and cart._farmer.basis.z.angle_to(Vector3.LEFT) < 0.1)
	cart.reset_seat()
	cart.drink_at_trough = false
	cart.set_parked(false)
	cart.advance_motion(DT, 0.05)
	check("leaving, he is on his seat with the reins, the brush put away", cart._farmer.position.is_equal_approx(Ep2RoadCart.SEAT) and not g._brush.visible and not cart.on_foot())
	await _in_town()
	print("EP2_FARMER_GROOM: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _where(cart: Ep2RoadCart) -> Dictionary:
	var sk: Skeleton3D = cart._farmer_skeleton
	var idx: Dictionary = cart.groom._idx
	var out: Dictionary = {}
	for b in ["foot_l", "foot_r", "hand_l", "hand_r", "head", "hips"]:
		out[b] = cart.to_local(sk.global_transform * sk.get_bone_global_pose(idx[b]).origin)
	return out


## In the real town: Lil Blunt walks up, the farmer says a word, he cannot walk through him, and a save finds him at her side.
func _in_town() -> void:
	var save_guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	GameManager.town_people_state = {}
	var session := Ep2SessionRoot.new()
	add_child(session)
	session.set_process(false)
	session.set_physics_process(false)
	session._chain_id = "gold_town"
	session._enter_chamber_chained(0)
	var town: GoldTownChamber = session._active
	town.set_physics_process(false)
	var trip: Ep2FarmerTrip = session.farmer_trip
	for i in 3000:
		trip.tick(session, 0.5 if trip.phase == "inbound" else 0.1)
		if trip.cart.on_foot() and trip.cart.groom.is_brushing(): break
	check("in town he drives in, climbs down and brushes her at the trough", trip.cart.groom.is_brushing(), trip.phase)
	town._player_pos = trip.cart.to_global(Vector3(6.0, 0.0, 3.0))
	trip.tick(session, 0.1)
	var spot: Vector3 = trip.cart.to_global(trip.cart.groom.spot())
	check("Lil Blunt cannot walk through him", Ep2GoldTown.collide(Vector2(spot.x, spot.z), 0.3, [], town._town_col.props).distance_to(Vector2(spot.x, spot.z)) > 0.2)
	town._advance_to(town.Beat.GEARED)
	town._show_active = false
	town._show_blocks_control = false
	town._hold = 0
	town._player_pos = trip.cart.to_global(Vector3(2.6, 0.0, 3.4))
	for i in 5: trip.tick(session, 0.1)
	var am: Node = get_node("/root/AudioManager")
	if am.is_voice_playing():
		check("he does not talk over somebody else", trip._word_due and not is_instance_valid(trip._said))
		if am._voice_player != null: am._voice_player.stop()
	else:
		check("he does not talk over somebody else", true)
	trip.tick(session, 0.1)
	check("near him, the farmer speaks", trip._met == 1 and is_instance_valid(trip._said) and trip._said.stream != null, "control %s" % town.has_player_control())
	var mouth: Ep2Mouth = Ep2Mouth.of(trip.cart._farmer)
	check("his own mouth says that he knows him, with the lips of those words", mouth != null and mouth.is_talking() and mouth.line == Ep2FarmerTrip.REMEMBERS and Ep2LipTracks.LINES.has(mouth.line), mouth.line if mouth != null else "no mouth")
	var saved: Dictionary = trip.snapshot()
	check("a save keeps him on his feet and remembers they have met", float(saved.on_foot) > Ep2FarmerGroom.settled() and int(saved.met) == 1)
	var left: Ep2RoadCart = trip.leave_for_auction()
	check("the cart leaves town with him on the seat", left != null and left._farmer.position.is_equal_approx(Ep2RoadCart.SEAT))
	if left != null: left.free()
	session.queue_free()
	await get_tree().process_frame
	save_guard.restore()
