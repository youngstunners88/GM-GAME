extends Node
## Lil Blunt walks in at the Armory's door, up the stair, past a display of every weapon Rich sells, back down and out, on his own movement
## input with Rich and Utah at work; then he is pushed at every rail and wall up there. Local frame: x along the front, -z inside.
const DT := 1.0 / 60.0
const UP := 3.8
## [where he walks to, the SHOP weapon he stops to look at ("" = keeps walking), what he looks at]
const ROUTE: Array = [
	[Vector2(0.0, -0.75), 0], [Vector2(3.95, -0.75), 0], [Vector2(3.95, -8.7), 0],
	[Vector2(1.55, -9.95), 1], [Vector2(-0.1, -9.95), 2], [Vector2(-1.75, -9.95), 3], [Vector2(-3.3, -9.95), 4],
	[Vector2(-3.0, -9.8), 5], [Vector2(-3.0, -7.2), 6], [Vector2(-3.0, -5.3), 7], [Vector2(-3.0, -2.1), 8],
	[Vector2(-3.0, -9.5), 0], [Vector2(2.4, -9.6), 0], [Vector2(3.95, -8.7), 0], [Vector2(3.95, -0.8), 0], [Vector2(0.0, -0.8), 0], [Vector2(0.0, 0.2), 0],
]
var fails := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if detail.is_empty() else "  (" + detail + ")")
	if not ok: fails += 1


static func sold() -> Array:
	return Ep2ArmoryState.SHOP.filter(func(row: Dictionary) -> bool: return row.id == "sniper" or Ep2ArmoryState.SHOP_GUNS.has(row.id))


static func open_town(parent: Node) -> GoldTownChamber:
	var c: GoldTownChamber = preload("res://src/episode2/chamber/gold_town.tscn").instantiate()
	parent.add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c._advance_to(GoldTownChamber.Beat.ARMORY)
	c._hold = 0.0
	c._show_active = false
	c._show_blocks_control = false
	c._intro_asked = true
	c.release_look()
	return c


## One step of walking toward `to` (local); true when he is there.
static func stride(c: GoldTownChamber, xf: Transform3D, to: Vector2, run: bool = false) -> bool:
	var d: Vector3 = xf * Vector3(to.x, 0, to.y) - c._player_pos
	d.y = 0.0
	if d.length() < 0.10:
		c.set_move_input(Vector2.ZERO)
		c.step(DT)
		return true
	var way := Vector3(d.x, 0, d.z).normalized()
	var fwd := Vector3(sin(c._look_yaw), 0, cos(c._look_yaw))
	c.set_move_input(Vector2(way.dot(Vector3(-fwd.z, 0, fwd.x)), way.dot(fwd)) * minf(1.0, d.length() / 0.25), run)
	c.step(DT)
	return false


func _ready() -> void:
	var c := open_town(self)
	await get_tree().process_frame
	var xf: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Armory"))
	var inv: Transform3D = xf.affine_inverse()
	c._player_pos = xf * Vector3(0, 0, -0.3)
	c.step(DT)
	var stuck := ""
	var jolt := 0.0
	var off_floor := ""
	var seen: Dictionary = {}
	var rows: Array = sold()
	check("Rich's list has eight weapons", rows.size() == 8, str(rows.size()))
	for leg in ROUTE.size():
		var to: Vector2 = ROUTE[leg][0]
		var arrived := false
		for i in 60 * 14:
			var was: float = c._player_pos.y
			arrived = stride(c, xf, to)
			jolt = maxf(jolt, absf(c._player_pos.y - was))
			if i % 200 == 199: await get_tree().process_frame
			if arrived: break
		var l: Vector3 = inv * c._player_pos
		if not arrived:
			stuck = "leg %d to %s: stopped at %s" % [leg, to, l]
			break
		if leg >= 2 and leg <= 13 and absf(l.y - UP) > 0.02: off_floor = "leg %d at height %.2f" % [leg, l.y]
		if int(ROUTE[leg][1]) > 0: await _look_at_bay(c, xf, rows[int(ROUTE[leg][1]) - 1], seen)
	check("he walks from the door, up the stair, past every display, down and out again without sticking", stuck.is_empty(), stuck)
	check("the upper floor holds him all the way round", off_floor.is_empty(), off_floor)
	check("the stair lifts him smoothly (no jump of more than 6 cm in a frame)", jolt < 0.06, "%.1f cm" % (jolt * 100.0))
	check("he ends on the shop floor", absf(c._player_pos.y) < 0.02, "%.2f m" % c._player_pos.y)
	for row in rows:
		var s: String = seen.get(row.id, "no display")
		check("%s is on show upstairs: at eye height, broadside, in clear view, with the list's name and price" % row.name, s == "ok", s)
	if stuck.is_empty(): await _push_everywhere(c, xf)
	print("EP2_ARMORY_SHOWROOM: ALL PASS" if fails == 0 else "EP2_ARMORY_SHOWROOM: %d FAILED" % fails)
	get_tree().quit(mini(fails, 1))


func _look_at_bay(c: GoldTownChamber, xf: Transform3D, row: Dictionary, seen: Dictionary) -> void:
	var bay: Node3D = c.find_child("Bay_" + str(row.id), true, false) as Node3D
	if bay == null: return
	var gun: Node3D = bay.get_node_or_null("Gun")
	if gun == null:
		seen[row.id] = "no gun in its bay"
		return
	var box: AABB = gun.transform * Ep2ArmoryShop._bounds(gun)
	var mid: Vector3 = bay.global_transform * box.get_center()
	var eye: Vector3 = c._player_pos + Vector3(0, 1.55, 0)
	var d: Vector3 = mid - eye
	c._look_yaw = atan2(d.x, d.z)
	c._look_pitch = 0.0
	c.step(DT)
	await get_tree().process_frame
	var words := ""
	var out: Array = []
	for l in bay.find_children("*", "Label3D", true, false):
		words += (l as Label3D).text + "|"
		if (l as Label3D).global_position.y < eye.y: out.append("its plate hangs behind his own gun")
	if not gun.is_visible_in_tree(): out.append("hidden")
	if absf(d.y) > 0.35: out.append("%.2f m off eye height" % d.y)
	if Vector2(d.x, d.z).length() > 2.4: out.append("%.1f m away" % Vector2(d.x, d.z).length())
	if maxf(box.size.x, box.size.y) < 0.5: out.append("only %.2f m long" % maxf(box.size.x, box.size.y))
	if box.size.z > maxf(box.size.x, box.size.y) * 0.6: out.append("not broadside: %s" % box.size)
	if absf(box.get_center().x) + box.size.x * 0.5 > 0.72: out.append("overhangs its bay")
	if d.normalized().dot(bay.global_basis.z.normalized()) > -0.8: out.append("seen from the side")
	var owned_id: String = Ep2ArmoryState.BUFF if row.id == Ep2ArmoryState.SHARPS_ITEM else str(row.id)
	var says: String = Ep2ArmoryUpstairs.YOURS if c.armory.owns(owned_id) and not c.armory.is_held(owned_id) else "%d BTC" % int(row.price)
	if not (str(row.name) + "|" in words and says in words): out.append("plate says " + words)
	seen[row.id] = "ok" if out.is_empty() else ", ".join(out)


## Run at every rail, wall and corner upstairs, and at the stair from both sides: he never drops, leaves the building or is held fast.
func _push_everywhere(c: GoldTownChamber, xf: Transform3D) -> void:
	var inv: Transform3D = xf.affine_inverse()
	for p in [Vector2(3.95, -0.75), Vector2(3.95, -8.7)]:
		for i in 60 * 10:
			if stride(c, xf, p, true): break
	var bad := ""
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var still := 0.0
	var held := 0.0
	var where := Vector2(4, -8.7)
	for k in 260:
		var yaw: float = rng.randf() * TAU
		var before: Vector3 = c._player_pos
		c._look_yaw = yaw
		for i in 14:
			c.set_move_input(Vector2(0, 1), true)
			c.step(DT)
			var l: Vector3 = inv * c._player_pos
			where = Vector2(l.x, l.z)
			var on_stair: bool = l.x > 3.15 and l.z > -8.0
			if not on_stair and l.y > 1.0 and absf(l.y - UP) > 0.02: bad = "height %.2f at %s" % [l.y, where]
			if not on_stair and l.y > 1.0 and l.x > -2.6 and l.z > -8.0: bad = "over the open shop at %s" % where
			if absf(l.x) > 4.9 or l.z < -11.9: bad = "through a wall at %s" % where
		still = still + 1.0 if c._player_pos.distance_to(before) < 0.02 else 0.0
		held = maxf(held, still)
		if inv.basis.get_scale().x > 0.0 and (inv * c._player_pos).y < 1.0:           # he ran down the stair: back up and carry on
			for p in [Vector2(0.4, -0.75), Vector2(3.95, -0.75), Vector2(3.95, -8.7)]:
				for i in 60 * 12:
					if stride(c, xf, p, true): break
		if k % 20 == 19: await get_tree().process_frame
	check("running at every rail and wall upstairs never drops him or lets him through", bad.is_empty(), bad)
	check("nothing up there holds him fast", held < 12.0, "%d pushes in a row" % int(held))
	c._player_pos = xf * Vector3(3.95, 0, -1.4)          # down the stair, then round to its far end
	c.step(DT)
	c._player_pos = xf * Vector3(2.6, 0, -7.4)
	c.step(DT)
	for i in 90:
		stride(c, xf, Vector2(4.2, -6.0))
	var l2: Vector3 = inv * c._player_pos
	check("from the shop floor he cannot walk in under the stair or pop up onto it", l2.x < 3.0 and absf(l2.y) < 0.02, str(l2))
