extends Node
## Gate for the cow the UFO takes on his first walk to Dude (founder 2026-12-11; Ep2UfoAbduction, GoldTownChamber._tick_ufo).
## It fires once, only on the way to Dude and only when she is in his camera; she stands on the ground; the beam really carries her
## (always inside the cone, rising, never through the hull); afterwards no cow, saucer, beam or light is left and the flag is saved;
## a second town in the same save has no cow at all. Run with the pinned 4.3 binary:
##   Godot_v4.3 --headless --path . res://tests/ep2_ufo_cow_test.tscn
const UFO = preload("res://src/episode2/actors/ep2_ufo_abduction.gd")
const DT := 1.0 / 60.0
var checks := 0
var failed := 0


func check(label: String, ok: bool, note: String = "") -> void:
	checks += 1
	if not ok:
		failed += 1
	print(("[PASS] " if ok else "[FAIL] ") + label + ("  (" + note + ")" if note != "" else ""))


func _look(town: GoldTownChamber, ground: Vector3, focus: Vector3) -> void:
	town._player_pos = ground
	var d: Vector3 = focus - (ground + Vector3(0.0, town.eye_height, 0.0))
	town._look_yaw = atan2(d.x, d.z)
	town._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	town._update_camera(0.0)


func _visible_meshes(n: Node) -> Array:
	var out: Array = []
	for m in n.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).is_visible_in_tree():
			out.append(m)
	return out


func _ready() -> void:
	var keep: bool = GameManager.ep2_ufo_cow_done
	GameManager.ep2_ufo_cow_done = false
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(town)
	town.setup()
	town.set_physics_process(false)
	var u: Ep2UfoAbduction = town._ufo
	check("the town builds the cow (Ep2UfoAbduction) on a fresh save", u != null and u.state == "grazing" and u.cow != null)
	if u == null or u.cow == null:
		_end(town, keep)
		return
	u.manual = true
	await get_tree().process_frame
	# --- she stands in a field, on the ground, off the road and out of the yard
	var low: float = 1e9
	var high: float = -1e9
	for m in _visible_meshes(u.cow):
		var box: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		low = minf(low, box.position.y)
		high = maxf(high, box.end.y)
	check("her hooves are on the ground (the desert floor is y 0)", absf(low) < 0.06, "lowest %.3f" % low)
	check("she is cow-sized (1.3 - 1.8 m to the top)", high > 1.3 and high < 1.8, "top %.2f" % high)
	var at: Vector3 = UFO.COW_AT
	check("she grazes well off the ranch road (> 12 m from its line; R2 brought her in from 46 m so the ride in sees her)", absf(at.x) > 12.0)
	# R2 (2026-12-17) moved the pasture in from beyond the walkable room (50 m off the road, behind the pines: a speck from the ride in):
	# she, her friend and the hay are solid instead, so he can never walk into them
	check("...he can never walk into her (solid where she stands)", town._collide(at) != at)
	check("R2: ...nor into her friend or the hay (solid for good)", UFO.pasture_solids().all(func(sd: Array) -> bool:
		var c: Vector2 = sd[0]
		return town._collide(Vector3(c.x, 0.0, c.y)) != Vector3(c.x, 0.0, c.y)))
	check("...and outside Dude's paddock", not Ep2StableYard.PADDOCK.has_point(Vector2(at.x, at.z)))
	var props: Array = town._town_col.get("props", [])
	var solid_found: bool = false
	for pr in props:
		if pr is Array and (pr[0] as Vector2).distance_to(Vector2(at.x, at.z)) < 0.01:
			solid_found = true
	check("she is solid while she stands there (he cannot walk through her)", solid_found)
	# --- she grazes for a while; nothing fires before the Minister sends him to Dude
	for i in 120:
		u.step(DT, town._player_pos)
	check("she grazes (head moves) and stays put", u.state == "grazing" and u.cow.position.distance_to(Vector3.ZERO) < 0.001)
	# --- R2 (founder 2026-12-17): they were always grazing there - on grass, by some hay - before any UFO
	check("R2: before the UFO both Holsteins stand on a patch of grass with hay beside them", _pasture_ok(u) and not GameManager.ep2_ufo_cow_done)
	check("R2: the grass is under both cows", _on_grass(UFO.COW_AT) and _on_grass(UFO.FRIEND_AT))
	check("no hay bale hangs in the air: each rests on the ground or on a bale under its middle", _hay_rests())
	check("R2: the pasture is clear of Dude's paddock and the road (grass edge > 8 m from the road)",
		not Ep2StableYard.PADDOCK.grow(UFO.PASTURE_R).has_point(Vector2(UFO.PASTURE_AT.x, UFO.PASTURE_AT.z)) and absf(UFO.PASTURE_AT.x) - UFO.PASTURE_R > 8.0)
	await _check_ride_in()
	var walk_from := Vector3(-3.0, 0.0, 1322.0)          # down the road from the Certificates office, on the way to the stables
	town._beat = GoldTownChamber.Beat.MINISTER2
	_look(town, walk_from, Vector3(-13.0, 1.5, 1222.0))   # looking where he is going: the stables
	check("walking toward the stables, she is in his camera", town._camera.is_position_in_frustum(town._visuals.global_transform * (at + Vector3(0, 0.8, 0))))
	town._tick_ufo(DT)
	check("before the Minister's referral nothing happens", u.state == "grazing" and not GameManager.ep2_ufo_cow_done)
	town._beat = GoldTownChamber.Beat.STABLES
	_look(town, walk_from, Vector3(-3.0, 1.5, 1500.0))   # looking back up the street, away from her
	town._tick_ufo(DT)
	check("on the way but looking away: it waits for him to see it", u.state == "grazing")
	_look(town, walk_from, Vector3(-13.0, 1.5, 1222.0))
	var d: float = Vector2(walk_from.x - at.x, walk_from.z - at.z).length()
	check("the distance when it fires is a sensible one (22 - 72 m)", d > UFO.SEE_MIN and d < UFO.SEE_MAX, "%.0f m" % d)
	town._tick_ufo(DT)
	check("on the way to Dude, looking ahead: the abduction starts", u.state == "arrive")
	check("the once-per-save flag is written the moment it starts", GameManager.ep2_ufo_cow_done and bool(town.get_tree() != null))
	check("the session save carries the flag", bool(GameManager.session_data().get("ep2_ufo_cow_done", false)))
	var control_before: bool = town.has_player_control()
	var hold_before: float = town._hold
	u.step(DT)
	check("it never takes the player's control or holds the story", town.has_player_control() == control_before and town._hold == hold_before)
	# --- run the show
	var elapsed: float = 0.0
	var max_lift: float = 0.0
	var last_lift: float = 0.0
	var went_down: bool = false
	var outside_beam: Array = []
	var through_hull: bool = false
	var lifted_without_beam: bool = false
	var saw_beam: bool = false
	var saucer_seen: bool = false
	check("K4: she is a black-and-white dairy cow (white hide, black patches in its texture)", _is_holstein(u.cow))
	check("K4: a second cow (her friend) grazes near her", u.friend != null and u.friend.is_visible_in_tree() and u.friend.position.length() > 4.0)
	var friend_head_peak: float = -9.0
	while u.state != "done" and elapsed < 20.0:
		u.step(DT)
		u.step_friend(DT)
		elapsed += DT
		if u.saucer != null and u.saucer.visible:
			saucer_seen = true
		if u.beam.visible:
			saw_beam = true
		if u.cow != null and u.cow.visible:
			var lift: float = u.cow.position.y
			max_lift = maxf(max_lift, lift)
			if lift < last_lift - 0.001:
				went_down = true
			last_lift = lift
			if lift > 0.05:
				if not u.beam.visible:
					lifted_without_beam = true
				# the cone narrows from 3.0 m at the ground to 1.15 m at the belly; her xz never leaves its axis band
				var r: float = lerpf(3.0, 1.15 * UFO.SAUCER_SCALE, clampf(lift / UFO.BELLY_Y, 0.0, 1.0)) * u.beam.scale.x
				var off: float = Vector2(u.cow.position.x, u.cow.position.z).length()
				if off > r * 0.5:
					outside_beam.append("%.1f m at %.1f s" % [off, elapsed])
				var top: float = lift + UFO.COW_TALL * u.cow.scale.y
				if top > UFO.BELLY_Y + 0.05:
					through_hull = true
	check("the saucer comes", saucer_seen)
	check("the tractor beam lights", saw_beam)
	check("she rises all the way to the saucer's belly", max_lift > UFO.BELLY_Y - UFO.COW_TALL - 0.2, "max %.2f m of %.2f" % [max_lift, UFO.BELLY_Y])
	check("she rises steadily, never drops back", not went_down)
	check("she only rises while the beam is on", not lifted_without_beam)
	check("she stays inside the beam the whole way up", outside_beam.is_empty(), str(outside_beam.slice(0, 3)))
	check("she never pokes through the hull (shrinks into the emitter)", not through_hull)
	check("the whole gag lasts 6 - 10 s", elapsed >= 6.0 and elapsed <= 10.0, "%.1f s" % elapsed)
	check("K4: she moos as she is taken - again and again (>= 3 moos)", u.taken_moo_count >= 3, "%d moos" % u.taken_moo_count)
	# the friend: after the saucer goes she stays, head raised to the sky, and keeps calling
	for i in 60 * 25:
		u.step_friend(DT)
	var fr: Ep2CowRig = u.friend_rig
	check("K4: the friend stays and keeps watching the sky (head raised)", u.friend != null and u.friend_state == "watching" and fr != null and fr.head_pitch > 0.4,
		"%s %.2f" % [u.friend_state, fr.head_pitch if fr != null else -9.0])
	check("K4: she calls for her friend to come back (>= 2 calls in 25 s)", u.friend_call_count >= 2, "%d" % u.friend_call_count)
	# --- afterwards: an empty sky and an empty field
	await get_tree().process_frame
	check("it ends", u.state == "done")
	check("no cow left (not hidden: gone)", u.cow == null and u.find_children("RanchCow", "", true, false).filter(func(n: Node) -> bool: return not u.friend.is_ancestor_of(n)).is_empty())
	check("no saucer left in the sky", u.saucer == null and u.find_child("FlyingSaucer", true, false) == null)
	check("no beam, pool or beam light left", not u.beam.visible and not u.ground_glow.visible and not u.beam_light.visible)
	var pasture_node: Node = u.find_child("Pasture", false, false)
	var left: Array = _visible_meshes(u).filter(func(m: Node) -> bool:
		return not u.friend.is_ancestor_of(m) and not (pasture_node != null and pasture_node.is_ancestor_of(m)))
	check("nothing of the gag is drawn any more (only the friend and the pasture stay)", left.is_empty())
	check("R2: the grass and hay stay after the UFO (a pasture, not a prop for the gag)", _pasture_ok(u))
	var solid_left: bool = false
	for pr in town._town_col.get("props", []):
		if pr is Array and (pr[0] as Vector2).distance_to(Vector2(at.x, at.z)) < 0.01:
			solid_left = true
	check("her solid went with her", not solid_left)
	u.begin()
	town._tick_ufo(DT)
	check("it never plays twice", u.state == "done")
	town.free()
	# --- a revisit / reload in the same save: no cow at all
	var again: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(again)
	again.setup()
	again.set_physics_process(false)
	var u2: Ep2UfoAbduction = again._ufo
	check("a second town in the same save has no cow and no saucer", u2 != null and u2.state == "done" and u2.cow == null and u2.saucer == null)
	check("K4: ...but the friend is still there, watching the sky", u2 != null and u2.friend != null and u2.friend_state == "watching")
	check("R2: ...in her own place by the hay, on the grass that is still there", u2 != null and u2.friend != null
		and (u2.global_transform * u2.friend.position).distance_to(again._visuals.global_transform * UFO.FRIEND_AT) < 0.05 and _pasture_ok(u2),
		"%s" % [u2.global_transform * u2.friend.position if u2 != null and u2.friend != null else Vector3.INF])
	_end(again, keep)


## Every raised bale has a bale top at its underside, reaching to within 5 cm of its centre line on each side.
func _hay_rests() -> bool:
	for b in UFO.HAY_BALES:
		var at: Vector3 = b[0]
		if at.y < 0.01:
			continue
		var sides := {}
		for under in UFO.HAY_BALES:
			var u: Vector3 = under[0]
			if absf(u.y + 0.66 - at.y) > 0.01:
				continue
			var off: Vector3 = (u - at).rotated(Vector3.UP, -float(b[1]))
			if absf(off.x) < 0.55 and absf(off.z) - 0.31 < 0.05:
				sides[signf(off.z)] = true
		if sides.size() < 2:
			return false
	return true


## R2: the patch of grass (>= 300 tufts over the turf) and the hay (>= 2 bales + the heap) under this node.
func _pasture_ok(u: Ep2UfoAbduction) -> bool:
	var p: Node3D = u.find_child("Pasture", false, false) as Node3D
	if p == null or not p.is_visible_in_tree():
		return false
	var g: MultiMeshInstance3D = p.find_child("Grass", false, false) as MultiMeshInstance3D
	var bales: int = p.find_children("HayBale*", "Node3D", false, false).size()
	return g != null and g.multimesh != null and g.multimesh.instance_count >= 600 and bales >= 2 \
		and p.find_child("HayHeap", false, false) != null and p.find_children("Turf*", "MeshInstance3D", false, false).size() >= 1


func _on_grass(at: Vector3) -> bool:
	return Vector2(at.x - UFO.PASTURE_AT.x, at.z - UFO.PASTURE_AT.z).length() < UFO.PASTURE_R - 1.5


## R2: the ride into town with Inferno (the woods/quad room) draws the same two cows grazing on the same grass by the same hay, before
## the UFO; that copy never starts the abduction or writes the flag; once the town's copy has played it, she is gone from it too.
func _check_ride_in() -> void:
	var src: String = FileAccess.get_file_as_string("res://src/episode2/chamber/woods_quad.gd")
	var set_fn: String = src.get_slice("func _build_town_set()", 1).get_slice("\nfunc ", 0)
	check("R2: the ride-in room builds the grazing cows with its town", set_fn.contains("_build_grazing_cows()"))
	var woods: Node = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	var vis := Node3D.new()
	add_child(vis)
	woods.set("_visuals", vis)
	woods.call("_build_grazing_cows")
	var g: Ep2UfoAbduction = woods.get("_grazing_cows") as Ep2UfoAbduction
	check("R2: on the ride in, she grazes in her place (same spot as the town's cow)", g != null and g.preview and g.state == "grazing" and g.cow != null
		and g.position.distance_to(UFO.COW_AT) < 0.01)
	check("R2: ...and so does her friend, beside her", g != null and g.friend != null and (g.position + g.friend.position).distance_to(UFO.FRIEND_AT) < 0.01)
	check("R2: ...a Holstein, not a longhorn", g != null and g.cow != null and _is_holstein(g.cow))
	check("R2: ...on the grass, by the hay", g != null and _pasture_ok(g))
	var road_d: float = 1e9
	var tr: Array = WoodsQuadChamber.RIDE_TRAIL
	for k in tr.size() - 1:
		var c2 := Vector2(UFO.COW_AT.x, UFO.COW_AT.z)
		road_d = minf(road_d, c2.distance_to(Geometry2D.get_closest_point_to_segment(c2, tr[k], tr[k + 1])))
	check("R2: the ride's road passes them close, in plain view (< 30 m)", road_d < 30.0, "%.0f m" % road_d)
	var rig: Ep2CowRig = g._rig if g != null else null
	var h0: float = rig.head_pitch if rig != null else 0.0
	for i in 30:
		await get_tree().process_frame
	check("R2: the ride-in copy grazes on its own (head cropping; nothing drives it but itself)", rig != null and absf(rig.head_pitch - h0) > 0.001 and rig.head_pitch < -0.3,
		"%.3f -> %.3f" % [h0, rig.head_pitch if rig != null else 0.0])
	g.begin()
	check("R2: the ride-in copy never starts the UFO nor writes the flag", g.state == "grazing" and g.saucer == null and not GameManager.ep2_ufo_cow_done)
	GameManager.ep2_ufo_cow_done = true
	await get_tree().process_frame
	await get_tree().process_frame
	check("R2: once the town's copy has played it, she is gone from the ride-in copy and her friend watches the sky",
		g.cow == null and g.friend != null and g.friend_state == "watching" and _pasture_ok(g))
	GameManager.ep2_ufo_cow_done = false
	woods.free()
	vis.queue_free()
	await get_tree().process_frame


## The hide texture is mostly white with large black areas (not a Hereford's red-brown).
func _is_holstein(cow: Node3D) -> bool:
	for m in cow.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.name != "Body" and not str(mi.name).begins_with("Body"):
			continue
		var mat: BaseMaterial3D = mi.get_active_material(0) as BaseMaterial3D
		if mat == null or mat.albedo_texture == null:
			return false
		var img: Image = mat.albedo_texture.get_image()
		if img == null:
			return false
		if img.is_compressed():
			img.decompress()
		var white: int = 0
		var black: int = 0
		var n: int = 0
		for y in range(0, img.get_height(), 8):
			for x in range(0, img.get_width(), 8):
				var c: Color = img.get_pixel(x, y)
				n += 1
				if c.v > 0.75 and c.s < 0.15: white += 1
				elif c.v < 0.15: black += 1
		return n > 0 and float(white) / n > 0.45 and float(black) / n > 0.12
	return false


func _end(town: Node, keep: bool) -> void:
	if town != null and is_instance_valid(town):
		town.free()
	GameManager.ep2_ufo_cow_done = keep
	print("EP2_UFO_COW: %d checks, %d failed" % [checks, failed])
	if failed == 0:
		print("ALL PASS")
	get_tree().quit(failed)
