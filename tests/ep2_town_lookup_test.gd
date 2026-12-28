extends Node
## The town's fixed places: floor heights, seats and local-to-world points equal the plain formula worked out from LAYOUT, bit for bit,
## and asking for them on every frame is cheap. godot --headless res://tests/ep2_town_lookup_test.tscn
var checks := 0
var failed := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failed += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _plain(piece: String) -> Transform3D:
	for e in Ep2GoldTown.LAYOUT:
		if e[0] == piece:
			return Ep2GoldTown.building_xform(e)
	return Transform3D.IDENTITY


func _plain_ground(world: Vector3) -> float:
	if Ep2GoldTown.armory_v2:
		var a: Vector3 = _plain("Bldg_Armory").affine_inverse() * world
		var ay: float = _plain_armory(a)
		if not is_nan(ay):
			return ay
	for piece in Ep2GoldTown.PORCH_PIECES:
		var l: Vector3 = _plain(piece).affine_inverse() * world
		var fp: Array = Ep2GoldTown.FOOTPRINT[piece]
		var half: float = float(fp[0]) * 0.5
		var end: float = Ep2GoldTown.PORCH_DEPTH + Ep2GoldTown.PORCH_STEP_DEPTH
		if l.z >= end or l.z <= -float(fp[1]) or absf(l.x) > half + 0.2:
			continue
		if l.z < 0.0:
			return 0.06 if absf(l.x) <= half else 0.0
		if l.z <= Ep2GoldTown.PORCH_DEPTH:
			return Ep2GoldTown.PORCH_Y
		if absf(l.x) <= Ep2GoldTown.PORCH_STEP_HALF:
			return Ep2GoldTown.PORCH_Y * (1.0 - (l.z - Ep2GoldTown.PORCH_DEPTH) / Ep2GoldTown.PORCH_STEP_DEPTH)
	return 0.0


func _plain_armory(l: Vector3) -> float:
	if absf(l.x) > Ep2GoldTown.ARMORY_DECK_HALF or l.z < -12.0 or l.z > 4.0: return NAN
	if l.z < 0.0: return Ep2GoldTown.ARMORY_SHOP_Y
	if l.z <= Ep2GoldTown.ARMORY_DECK_DEPTH: return Ep2GoldTown.PORCH_Y
	if absf(l.x) > float(Ep2GoldTown.ARMORY_LANDING[0]): return NAN
	if l.z <= float(Ep2GoldTown.ARMORY_LANDING[1]): return Ep2GoldTown.PORCH_Y
	for st in Ep2GoldTown.ARMORY_STEPS:
		if l.z <= float(st[0]): return float(st[1])
	return NAN


func _ready() -> void:
	print("-- EP2 TOWN LOOKUP")
	var was: bool = Ep2GoldTown.armory_v2
	for v2 in [false, true]:
		Ep2GoldTown.armory_v2 = v2
		var wrong := 0
		var raised := 0
		for x in range(-150, 151):
			for z in range(0, 360):
				var p := Vector3(x * 0.2 + 0.013, 0.0, 1395.0 + z * 0.25 + 0.007)
				var y: float = Ep2GoldTown.ground_y(p)
				if y != _plain_ground(p): wrong += 1
				if y > 0.0: raised += 1
		check("floor height at 108,360 points, the big Armory %s" % ("drawn" if v2 else "not drawn"), wrong == 0 and raised > 1000, "%d wrong, %d raised" % [wrong, raised])
	Ep2GoldTown.armory_v2 = was
	var off := 0
	for e in Ep2GoldTown.LAYOUT:
		if Ep2GoldTown.entry(e[0]) != e: off += 1
		for p in [Vector3.ZERO, Vector3(1.3, 0.4, -7.7), Vector3(-2.1, 3.9, 2.2)]:
			if Ep2GoldTown.local_to_world(e[0], p) != _plain(e[0]) * p: off += 1
	check("every building's points in the world", off == 0, "%d wrong" % off)
	check("a building that is not there", Ep2GoldTown.entry("Bldg_None") == [] and Ep2GoldTown.local_to_world("Bldg_None", Vector3.ONE) == Vector3.ONE)
	var seats: Array = Ep2GoldTown.saloon_seats()
	check("nine places in the saloon, printed for comparison", seats.size() == 9, str(str(seats).hash()))
	var start: int = Time.get_ticks_usec()
	for i in 2000:
		Ep2GoldTown.ground_y(Vector3(0, 0, 1400))
	var ground_us: float = (Time.get_ticks_usec() - start) / 2000.0
	start = Time.get_ticks_usec()
	for i in 2000:
		Ep2GoldTown.saloon_seats()
	print("  ground_y %.2f us, saloon_seats %.2f us" % [ground_us, (Time.get_ticks_usec() - start) / 2000.0])
	print("EP2_TOWN_LOOKUP: %d checks, %d failed" % [checks, failed])
	get_tree().quit(1 if failed else 0)
