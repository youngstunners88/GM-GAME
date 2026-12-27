extends Node
## Everybody who sits in the town and at the auction sits ON the furniture, and Mike Dean runs ON the boards: measured on drawn meshes.
## Prints EP2_SEAT_FIT: N checks, M FAIL.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
var _checks := 0
var _fails := 0
var c: GoldTownChamber = null


func check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	GameManager.personal_armory = {}
	c = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	_elders()
	_tables()
	_miner_on_crate()
	_minister()
	_auction()
	print("EP2_SEAT_FIT: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails else 0)


## The furniture and the floors: every drawn mesh that is not part of a person.
func _still(box: AABB) -> PackedVector3Array:
	var out := PackedVector3Array()
	for n in c.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n
		if mi.mesh == null or not mi.is_visible_in_tree() or not (mi.global_transform * mi.get_aabb()).intersects(box):
			continue
		var up: Node = mi
		while up != c and not (up is Ep2TownFolk or up is Skeleton3D):
			up = up.get_parent()
		if up == c:
			out.append_array(Ep2SeatFit.near(mi.global_transform * mi.mesh.get_faces(), box))
	return out


func _settle(f: Ep2TownFolk) -> void:
	for k in 45:
		f.step(1.0 / 30.0)
		f.anim_player().advance(1.0 / 30.0)


func _sit_fit(f: Ep2TownFolk, tris: PackedVector3Array) -> Dictionary:
	return Ep2SeatFit.measure(f, tris, Vector3(sin(f.rotation.y), 0.0, cos(f.rotation.y)))


## All four elders on both street benches, and the way the seats must NOT read: the old clip on the old spot.
func _elders() -> void:
	for i in 2:
		var b: Vector2 = Ep2GoldTown.REST_BENCHES[i]
		var tris: PackedVector3Array = _still(AABB(Vector3(b.x, 0.8, b.y), Vector3.ZERO).grow(1.1))
		for id in Ep2TownPeople.REST_SITTERS:
			var p: Ep2TownPeople.Person = c._people.person(id)
			c._people._stop_drinking(p)
			p.folk.use_height = false
			check("%s can sit on bench %d" % [id, i], c._people.sit_now(p, i))
			_settle(p.folk)
			var m: Dictionary = _sit_fit(p.folk, tris)
			check("%s sits ON bench %d" % [id, i], Ep2SeatFit.fits(m), Ep2SeatFit.describe(m))
			if i == 0:
				p.folk.place(Vector3(b.x, 0.0, b.y))
				p.folk.hold_clip("Rest")
				_settle(p.folk)
				var bad: Dictionary = _sit_fit(p.folk, tris)
				check("the measure fails %s seated at the middle of the board" % id, not Ep2SeatFit.fits(bad), Ep2SeatFit.describe(bad))
			c._people._leave_bench(p)


## Everybody of the town in a saloon chair, with a drink.
func _tables() -> void:
	var seat: Dictionary = Ep2GoldTown.saloon_seats()[0]
	var tris: PackedVector3Array = _still(AABB((seat["pos"] as Vector3) + Vector3.UP * 0.6, Vector3.ZERO).grow(0.9))
	var bad: Dictionary = {}
	for p in c._people.people:
		c._people.seat_drinker(p, 0)
		_settle(p.folk)
		var m: Dictionary = _sit_fit(p.folk, tris)
		if not Ep2SeatFit.hips_on(m) or m.back_cm > Ep2SeatFit.BACK_TOL_CM:
			bad[p.id] = Ep2SeatFit.describe(m)
		c._people._stop_drinking(p)
	check("all %d townspeople sit ON a saloon chair" % c._people.people.size(), str(seat["kind"]) == "table" and bad.is_empty(), str(bad))


func _miner_on_crate() -> void:
	for m in c._miners.miners:
		if m.id == "sitter":
			_settle(m.folk)
			var fit: Dictionary = _sit_fit(m.folk, _still(AABB(m.folk.position + Vector3.UP * 0.6, Vector3.ZERO).grow(1.0)))
			check("the back-lot miner sits ON his crate", Ep2SeatFit.hips_on(fit), Ep2SeatFit.describe(fit))


## The auction's audience: benches, bleachers and the clerk's chair.
func _auction() -> void:
	var house := Ep2AuctionHouse.new()
	add_child(house)
	for i in 400:
		if not house.built:
			house.build_next()
	var tris := PackedVector3Array()
	for n in house.find_children("*", "MeshInstance3D", true, false):
		var up: Node = n
		while up != house and not (up is Ep2TownFolk or up is Skeleton3D):
			up = up.get_parent()
		if up == house and (n as MeshInstance3D).mesh != null:
			tris.append_array((n as MeshInstance3D).global_transform * (n as MeshInstance3D).mesh.get_faces())
	var bad: Dictionary = {}
	var seen := 0
	for f in house.find_children("*", "Ep2TownFolk", true, false):
		if not "sit" in (f as Ep2TownFolk).current_clip():
			continue
		seen += 1
		_settle(f)
		var m: Dictionary = _sit_fit(f, tris)
		if not Ep2SeatFit.hips_on(m):
			bad[str(f.name)] = Ep2SeatFit.describe(m)
	check("the auction's %d seated people sit ON their benches" % seen, seen >= 8 and bad.is_empty(), str(bad))
	house.queue_free()


## Mike Dean out of the office at a run and home again: his boots against the boards drawn under him, every step of the way.
func _minister() -> void:
	var m: Ep2TownFolk = c._minister
	var box := AABB(Ep2GoldTown.local_to_world("Bldg_Certificates", Vector3(0, 1, -2)), Vector3.ZERO).grow(9.5)
	var tris: PackedVector3Array = _still(box)
	c._opp.visible = true
	c._minister_runs()
	_walk(m, tris, "out")
	c._minister_task = "kneeling"
	c._minister_goes_home()
	_walk(m, tris, "home")


func _walk(m: Ep2TownFolk, tris: PackedVector3Array, way: String) -> void:
	var low := 9.0
	var high := -9.0
	var at := Vector3.ZERO
	var jump := 0.0
	var steps := 0
	var was: float = m.floor_y()
	while m.is_walking() and steps < 60 * 90:
		m.step(1.0 / 60.0)
		steps += 1
		jump = maxf(jump, absf(m.floor_y() - was))
		was = m.floor_y()
		if steps % 3 != 0:
			continue
		var here := Vector3(m.position.x, m.floor_y() + 0.45, m.position.z)
		var top: float = Ep2SeatFit.surface_under(Ep2SeatFit.near(tris, AABB(here - Vector3(0.05, 1.2, 0.05), Vector3(0.1, 1.2, 0.1))), here)
		if is_nan(top):
			continue
		if m.floor_y() - top < low:
			low = m.floor_y() - top
			at = here
		high = maxf(high, m.floor_y() - top)
	check("Mike Dean's boots stay on top of the boards on the way %s" % way, low > -0.05, "lowest %.3f m at %s, highest %.3f, %d steps" % [low, at, high, steps])
	check("he takes the steps %s without a snap" % way, jump < 0.12, "%.3f m in one frame" % jump)
	check("he gets there (%s)" % way, not m.is_walking() and steps > 60)
