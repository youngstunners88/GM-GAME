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
	check("she grazes well off the ranch road (> 20 m from its line)", absf(at.x) > 20.0)
	check("...beyond the walkable room (he can never walk into her)", town._collide(at) != at)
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
	var fh: Node3D = u.friend.find_child("Head", true, false) as Node3D if u.friend != null else null
	check("K4: the friend stays and keeps watching the sky (head raised)", u.friend != null and u.friend_state == "watching" and fh != null and fh.rotation.z > 0.4,
		"%s %.2f" % [u.friend_state, fh.rotation.z if fh != null else -9.0])
	check("K4: she calls for her friend to come back (>= 2 calls in 25 s)", u.friend_call_count >= 2, "%d" % u.friend_call_count)
	# --- afterwards: an empty sky and an empty field
	await get_tree().process_frame
	check("it ends", u.state == "done")
	check("no cow left (not hidden: gone)", u.cow == null and u.find_children("RanchCow", "", true, false).filter(func(n: Node) -> bool: return not u.friend.is_ancestor_of(n)).is_empty())
	check("no saucer left in the sky", u.saucer == null and u.find_child("FlyingSaucer", true, false) == null)
	check("no beam, pool or beam light left", not u.beam.visible and not u.ground_glow.visible and not u.beam_light.visible)
	var left: Array = _visible_meshes(u).filter(func(m: Node) -> bool: return not u.friend.is_ancestor_of(m))
	check("nothing of the gag is drawn any more (only the friend stays)", left.is_empty())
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
	_end(again, keep)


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
