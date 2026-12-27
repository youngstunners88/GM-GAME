extends Node
## EP2 TOWN SOLIDS: Lil Blunt cannot stand inside the town's fixed things, and nothing he could reach is shut off by that.
##   godot --headless --path . res://tests/ep2_town_solids_test.tscn   -> EP2_TOWN_SOLIDS: N checks, 0 FAIL
const AUDIT := preload("res://tools/ep2_shots/walk_through_audit.gd")
const STEP := 0.25
## Straight walks that end at something really standing there: the barrels beside one porch, the hitching rail beside another.
const IN_THE_WAY := {"Bldg_B": 9, "Bldg_C": 10}
const FROM := Vector2(0.0, 1420.0)
var n := 0
var bad := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	n += 1
	bad += 0 if ok else 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, "" if ok else detail])


func _ready() -> void:
	var c: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	c._people.people.clear()
	check("the streamed town kit is in, so the drawn town is the one measured", Ep2GoldTown.kit_v2)
	# --- the drawn things (instanced posts are read from their places: a headless run has no instance data)
	for part in [["the south street and its rooms", 1395.0, 1430.0], ["the north street and its rooms", 1430.0, 1462.0], ["the Armory yard", 1462.0, 1500.0],
			["the stables", 1205.0, 1260.0]]:
		var found: Dictionary = AUDIT.audit(c, {"x0": -40.0, "x1": 40.0, "z0": part[1], "z1": part[2]})
		check("nothing solid can be walked into: %s" % part[0], found.is_empty(), str(found.keys().slice(0, 6)))
	var open := 0
	var posts: Array = Ep2GoldTown.trim_placed.get("PostAnchor", [])
	for xf: Transform3D in posts:
		var at := Vector3(xf.origin.x, 0.0, xf.origin.z)
		if xf.origin.y < 1.0 and c._collide(at).distance_to(at) < 0.1:
			open += 1
	check("every porch post stops him (%d posts)" % posts.size(), posts.size() > 10 and open == 0, "%d open" % open)
	var trough := Vector3(Ep2GoldTown.DONKEY_TROUGH.x, 0.0, Ep2GoldTown.DONKEY_TROUGH.z)
	for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var inside := false
		var p: Vector3 = trough - way * 2.4
		for i in 100:
			p = c._collide(p + way * 0.05)
			c._player_pos = p
			inside = inside or (absf(p.x - trough.x) < 1.1 and absf(p.z - trough.z) < 0.35)
		check("walking %s at the donkey's trough, he never enters it" % way, not inside)
	# --- what he could reach, he still reaches
	var before: Dictionary = _reach(c.collide_walker)
	var now: Dictionary = _reach(c._collide)
	var spots := {"the bar": ["Bldg_Saloon", GoldTownChamber.BAR_SPOT], "the dart line": ["Bldg_Saloon", Vector3(Ep2SaloonDarts.WALL_AT.x - Ep2SaloonDarts.OCHE, 0.0, -5.0)],
		"Mike Dean's counter": ["Bldg_Certificates", GoldTownChamber.OFFICE_SPOT], "Rich's counter": ["Bldg_Armory", GoldTownChamber.ARMORY_SPOT]}
	for piece in ["Bldg_A", "Bldg_B", "Bldg_C"]:
		spots["the counter in " + piece] = [piece, Ep2GoldTown.WALKIN_SHOPS[piece][1] + Vector3(0.0, 0.0, 1.2)]
	for k in spots:
		var w: Vector3 = Ep2GoldTown.local_to_world(spots[k][0], spots[k][1])
		check("he can walk to %s" % k, _near(now, Vector2(w.x, w.z), 0.4))
	var gat: Vector3 = c.get_gatling().stand_position()
	check("he can walk to the Gatling", _near(now, Vector2(gat.x, gat.z), 1.0))
	var lost: Array = _cut_off(before, now, c)
	check("no floor is shut off (the biggest piece lost is under 1.5 square metres)", lost.is_empty(), str(lost))
	# --- he slides past what he brushes: walking straight at a door from the street before it, he gets there as he did without the solids
	for piece in ["Bldg_Certificates", "Bldg_Saloon", "Bldg_Armory", "Bldg_A", "Bldg_B", "Bldg_C"]:
		var stuck: Array = []
		for k in 40:
			var from: Vector3 = Ep2GoldTown.local_to_world(piece, Vector3(-4.5 + 9.0 * (k % 20) / 19.0, 0.0, 6.0 if k < 20 else 3.4))
			from.y = 0.0
			from = c.collide_walker(from)
			if c._collide(from).distance_to(from) > 0.05:
				continue
			if _walk(c, c.collide_walker, from, piece) and not _walk(c, c._collide, from, piece):
				stuck.append(from)
		check("%s: nobody who could walk in is caught on the way" % piece, stuck.size() <= int(IN_THE_WAY.get(piece, 0)), "%d of 40: %s" % [stuck.size(), stuck.slice(0, 4)])
	print("EP2_TOWN_SOLIDS: %d checks, %d FAIL" % [n, bad])
	get_tree().quit(1 if bad else 0)


## Walks straight at the middle of the shop's door, then in. True when he is inside within 12 s.
func _walk(c: GoldTownChamber, way: Callable, from: Vector3, piece: String) -> bool:
	var inv: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry(piece)).affine_inverse()
	var goal: Vector3 = Ep2GoldTown.local_to_world(piece, Vector3(0.0, 0.0, -1.0))
	var p := from
	for i in 360:
		c._player_pos = p
		var d := Vector3(goal.x - p.x, 0.0, goal.z - p.z)
		p = way.call(p + d.normalized() * 0.1)
		if (inv * p).z < -0.4:
			return true
	return false


func _at(cell: Vector2i) -> Vector3:
	return Vector3(cell.x * STEP, 0.0, FROM.y + cell.y * STEP)


## Every cell he can walk to from the street, by `way` (Vector3 -> Vector3, the room's collision).
func _reach(way: Callable) -> Dictionary:
	var seen := {Vector2i.ZERO: true}
	var next: Array = [Vector2i.ZERO]
	while not next.is_empty():
		var cell: Vector2i = next.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var to: Vector2i = cell + d
			if seen.has(to) or absi(to.x) > 158 or to.y < -110 or to.y > 330:
				continue
			var at: Vector3 = _at(to)
			if (way.call(at) as Vector3).distance_to(at) < 0.12:
				seen[to] = true
				next.append(to)
	return seen


func _near(seen: Dictionary, p: Vector2, r: float) -> bool:
	for cell in seen:
		var at: Vector3 = _at(cell)
		if Vector2(at.x, at.z).distance_to(p) < r:
			return true
	return false


## Free floor he used to reach and no longer does, in pieces: [square metres, a point].
func _cut_off(before: Dictionary, now: Dictionary, c: GoldTownChamber) -> Array:
	var left := {}
	for cell in before:
		if not now.has(cell) and c._collide(_at(cell)).distance_to(_at(cell)) < 0.12:
			left[cell] = true
	var out: Array = []
	while not left.is_empty():
		var first: Vector2i = left.keys()[0]
		var next: Array = [first]
		left.erase(first)
		var size := 1
		while not next.is_empty():
			var cell: Vector2i = next.pop_back()
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if left.erase(cell + d):
					next.append(cell + d)
					size += 1
		var bar: Vector3 = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Saloon")).affine_inverse() * _at(first)
		if absf(bar.x) < 6.0 and bar.z < -8.5 and bar.z > -12.0:
			continue                                          # the barman's side of the bar
		var assay: Vector3 = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_C")).affine_inverse() * _at(first)
		if absf(assay.x) < 3.0 and assay.z < Ep2ShopFit.COUNTER.z + 0.4 and assay.z > -8.0:
			continue                                          # the giant's side of his counter, shut to everybody else
		if size * STEP * STEP > 1.5:
			out.append([size * STEP * STEP, _at(first)])
	return out
