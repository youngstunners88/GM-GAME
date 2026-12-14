extends Node
## J5 (founder 2026-12-14, image j05_donkey_trough.png): "The donkey should keep dunking its head in the trough to drink."
## The farmer's cart parks at the town trough below Rich & Utah's; the donkey stood there with its head up, still, forever.
## This gate drives the real trip to the trough and skins the donkey's real head and neck vertices on the CPU (linear blend
## of the live bone poses), so "the muzzle is in the water" and "the jaw does not go through the planks" are measured on
## the mesh, not on a bone.
var checks := 0
var failed := 0
func check(label: String, ok: bool) -> void:
	checks += 1
	if not ok: failed += 1
	print("[PASS] " + label if ok else "[FAIL] " + label)

var _sk: Skeleton3D
var _mi: MeshInstance3D
var _verts: PackedVector3Array
var _bones: PackedInt32Array
var _wts: PackedFloat32Array
var _bpv: int
var _head_ids: PackedInt32Array = PackedInt32Array()

## World positions of the head/neck vertices under the current pose (linear blend skinning).
func _skinned(ids: PackedInt32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var to_sk: Transform3D = _sk.global_transform.affine_inverse() * _mi.global_transform
	for i in ids:
		var v_sk: Vector3 = to_sk * _verts[i]
		var acc := Vector3.ZERO
		var wsum: float = 0.0
		for k in _bpv:
			var w: float = _wts[i * _bpv + k]
			if w <= 0.0: continue
			var b: int = _bones[i * _bpv + k]
			acc += w * (_sk.get_bone_global_pose(b) * (_sk.get_bone_global_rest(b).affine_inverse() * v_sk))
			wsum += w
		out.append(_sk.global_transform * (acc / maxf(wsum, 0.0001)))
	return out

## The pre-J5 cart has no drink curve: read it softly so this gate fails cleanly on that build instead of stopping.
func _dw(cart: Ep2RoadCart) -> float:
	return float(cart.call("drink_weight")) if cart.has_method("drink_weight") else 0.0

func _ready() -> void:
	var save_guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameManager.town_people_state = {}
	var session := Ep2SessionRoot.new()
	add_child(session)
	session.set_process(false)
	session.set_physics_process(false)
	var woods: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	session.add_child(woods)
	woods.setup()
	woods.set_physics_process(false)
	woods._cart_state = 3
	woods._tick_cart(.25)
	session._active = woods
	session._mode = session.Mode.CHAMBER
	session._chain_id = "gold_town"
	session._enter_chamber_chained(0)
	session.set_process(false)
	session.set_physics_process(false)
	var town: GoldTownChamber = session._active
	town.set_physics_process(false)
	var trip: Ep2FarmerTrip = session.farmer_trip
	var cart: Ep2RoadCart = trip.cart
	_sk = cart._donkey_skeleton
	_mi = cart._donkey.find_children("*", "MeshInstance3D", true, false)[0]
	var arr: Array = _mi.mesh.surface_get_arrays(0)
	_verts = arr[Mesh.ARRAY_VERTEX]
	_bones = arr[Mesh.ARRAY_BONES]
	_wts = arr[Mesh.ARRAY_WEIGHTS]
	_bpv = _bones.size() / _verts.size()
	var head_b: int = _sk.find_bone("head")
	var neck_b: int = _sk.find_bone("neck")
	var tip: int = 0
	for i in _verts.size():
		var dom: int = _bones[i * _bpv]
		if dom == head_b or dom == neck_b: _head_ids.append(i)
		if _verts[i].z > _verts[tip].z: tip = i
	var tip_ids := PackedInt32Array([tip])

	# While he is still on the road the donkey walks with its head up: no drinking in the shafts.
	var walking_low: float = INF
	for i in 40:
		trip.tick(session, .25)
		if trip.phase == "inbound": walking_low = minf(walking_low, _skinned(tip_ids)[0].y)
	check("on the road in, the walking donkey never puts its head down to drink", walking_low > 0.75 and not (cart.get("drink_at_trough") == true))

	# Arrive at the trough (the real route, at the real cart speed).
	for i in 4000:
		if trip.phase != "inbound": break
		trip.tick(session, .25)
	check("the cart reaches its stop at the trough", trip.phase != "inbound" and cart.position.distance_to(Ep2FarmerTrip.PARK) < .01 and (cart.get("drink_at_trough") == true))
	var trough: Vector3 = Ep2GoldTown.DONKEY_TROUGH
	# Trough kit piece (build_town_kit.py "Trough", yaw 0): water 2.1 x 0.6 at y 0.66; plank walls 0.06 thick, top 0.775.
	var water_y: float = 0.66
	var hooves0: Array[Vector3] = cart.hoof_positions()
	var low_tip: float = INF
	var high_tip: float = -INF
	var dips: int = 0
	var was_in: bool = false
	var in_water_inside: bool = true
	var rim_hits: int = 0
	var hooves_moved: float = 0.0
	var cart_pos: Vector3 = cart.position
	var head_up_frames: int = 0
	var t: float = 0.0
	while t < 26.0:
		trip.tick(session, .1)
		t += .1
		var p: Vector3 = _skinned(tip_ids)[0]
		low_tip = minf(low_tip, p.y)
		high_tip = maxf(high_tip, p.y)
		var now_in: bool = p.y < water_y - 0.02
		if now_in and not was_in:
			dips += 1
			if absf(p.x - trough.x) > 1.0 or p.z < trough.z - 0.28 or p.z > trough.z + 0.28: in_water_inside = false
		if not now_in and p.y > 0.8: head_up_frames += 1
		was_in = now_in
		var hv: Array[Vector3] = cart.hoof_positions()
		for k in hv.size(): hooves_moved = maxf(hooves_moved, hv[k].distance_to(hooves0[k]))
		# the near (south) plank wall: z trough-0.35 +-0.03, y 0.22..0.775, x within the 2.2 m length
		for v in _skinned(_head_ids):
			if absf(v.x - trough.x) < 1.1 and absf(v.z - (trough.z - 0.35)) < 0.03 and v.y < 0.775 and v.y > 0.22:
				rim_hits += 1
				if rim_hits < 4: print("RIM ", v, " w=", _dw(cart))
	print("DONKEY_DRINK low=%.3f high=%.3f dips=%d head_up_frames=%d rim_hits=%d hooves_moved=%.3f" % [low_tip, high_tip, dips, head_up_frames, rim_hits, hooves_moved])
	check("parked at the trough, the donkey puts its muzzle in the water (below the surface at y 0.66)", low_tip < water_y - 0.05)
	check("...inside the trough, past the near rim, not in the dirt beside it", in_water_inside and dips > 0)
	check("it keeps dunking: at least 3 separate dips in 26 s", dips >= 3)
	check("...and lifts its head right up between drinks (muzzle above 0.8 m for over 2 s)", high_tip > 0.8 and head_up_frames >= 20)
	check("no head or neck vertex goes through the trough's near plank wall", rim_hits == 0)
	check("the donkey drinks where it stands: hooves fixed, cart still", hooves_moved < 0.01 and cart.position.distance_to(cart_pos) < 0.001)

	# Pause freezes it like everything else on the cart clock.
	var w0: float = _dw(cart)
	var c0: float = cart._time
	get_tree().paused = true
	trip.tick(session, 1.0)
	get_tree().paused = false
	check("pause freezes the drink cycle", is_equal_approx(cart._time, c0) and is_equal_approx(_dw(cart), w0))

	# A round at the donkey still makes it throw its head up, mid-drink.
	for i in 120:
		if _dw(cart) >= 0.99: break
		trip.tick(session, .1)
	cart.startle()
	for i in 6: trip.tick(session, .1)
	check("shot at mid-drink, it throws its head up out of the water", _skinned(tip_ids)[0].y > 0.8)

	# A saved game from before the stop moved: parked at the old spot, it is found at the water and drinks.
	var saved: Dictionary = trip.snapshot()
	var old_path: Array = (saved.path as Array).duplicate()
	old_path[-1] = [-25.5, 0.0, 1452.6]
	saved.path = old_path
	var restored := Ep2FarmerTrip.new()
	restored.enter_town(town, null, saved)
	check("an old save (stopped 1.3 m short) restores at the new stop, drinking", restored.cart.position.distance_to(Ep2FarmerTrip.PARK) < .01 and (restored.cart.get("drink_at_trough") == true))
	restored.cart.free()

	print("EP2_DONKEY_DRINKS: %d checks, %d failed" % [checks, failed])
	get_tree().quit(1 if failed > 0 else 0)
