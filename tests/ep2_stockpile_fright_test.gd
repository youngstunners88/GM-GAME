extends "res://tests/ep2_stockpile_wounds_test.gd"
## A man of the Stockpile is shot: the men beside him react, not all alike, without walking into anything, and go back to their places.
## godot --headless --path . res://tests/ep2_stockpile_fright_test.tscn
const BESIDE := 6.0
const VICTIMS := ["loader", "weighmaster", "digger", "clerk"]


func _ready() -> void:
	town = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	town.setup(0, [], 0)
	law = town.get_town_law()
	var old: Array = town.get("_stockpile").circles
	base_props = town._town_col["props"].filter(func(c: Array) -> bool: return not c in old)
	var total: int = 0
	var reacted: int = 0
	var kinds: Dictionary = {}
	for victim in VICTIMS:
		var r: Array = _one(victim)
		total += r[0]
		reacted += r[1]
		kinds.merge(r[2])
	check("men beside a shot man react within 3 s", total > 0 and reacted == total, "%d of %d" % [reacted, total])
	check("they do not all do the same", kinds.size() >= 3, str(kinds.keys()))
	town.free()
	print("STOCKPILE FRIGHT: %s (%d checks)" % ["ALL PASS" if failures == 0 else "%d FAIL" % failures, checks])
	get_tree().quit(1 if failures else 0)


func _head(m: Node3D) -> float:
	return m._joint("Head").y - m.global_position.y


func _hand(m: Node3D) -> float:
	return maxf(m._joint("LeftHand").y, m._joint("RightHand").y) - m.global_position.y


func _gap(a: Node3D, b: Node3D) -> float:
	return Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()


## How deep he stands in the town's walls.
func _in_wall(m: Node3D) -> float:
	var q := Vector2(m.global_position.x, m.global_position.z)
	return Ep2GoldTown.collide(q, 0.2, town._town_col["walls"], []).distance_to(q)


func _one(id: String) -> Array:
	print("-- the %s is shot" % id)
	_fresh()
	_run(3.0)
	for i in 80:                                                      # measured from a man on his feet, not one bent over his pick
		if yard.shovels.stacker.t <= 0.1: break
		sp.tick(DT)
	var v: Node3D = _body(id)
	var seen: Dictionary = {}
	for other in MEN:
		var m: Node3D = _body(other)
		if other != id and _gap(m, v) < BESIDE:
			seen[other] = {"at": m.global_position, "head": _head(m), "hand": _hand(m), "far": _gap(m, v), "move": 0.0, "duck": 0.0,
				"raise": 0.0, "near": 0.0, "wall": _in_wall(m), "back_at": Vector3.INF}
	var pairs: Dictionary = {}
	for a in seen:
		for b in seen:
			if a < b:
				pairs[[a, b]] = _gap(_body(a), _body(b))
	var hit: Dictionary = _shoot(v, "Spine01")
	check("the round lands on the %s" % id, hit.get("folk") == v)
	var crowded: String = ""
	var walled: String = ""
	for i in int(20.0 / DT):
		sp.tick(DT)
		for other in seen:
			var m: Node3D = _body(other)
			var s: Dictionary = seen[other]
			if i * DT < 3.0:
				s.move = maxf(s.move, Vector2(m.global_position.x - s.at.x, m.global_position.z - s.at.z).length())
				s.duck = maxf(s.duck, s.head - _head(m))
				s.raise = maxf(s.raise, _hand(m) - s.hand)
				if absf(_gap(m, v) - s.far) > absf(s.near):
					s.near = _gap(m, v) - s.far
			if _job(other).alert_t > 0.0:
				if _in_wall(m) > s.wall + 0.05:
					walled = other
			elif s.back_at == Vector3.INF:
				s.back_at = m.global_position
		for p in pairs:
			if _job(p[0]).alert_t > 0.0 and _job(p[1]).alert_t > 0.0 and _gap(_body(p[0]), _body(p[1])) < minf(0.35, float(pairs[p]) - 0.05):
				crowded = "%s and %s" % p
	var reacted: int = 0
	var kinds: Dictionary = {}
	var lost: Array = []
	for other in seen:
		var s: Dictionary = seen[other]
		var kind: String = "stands"
		if s.near > 0.4:
			kind = "backs off"
		elif s.near < -0.3:
			kind = "comes to him"
		elif s.duck > 0.35:
			kind = "ducks"
		elif s.raise > 0.3 or s.duck > 0.08:
			kind = "starts"
		if kind != "stands":
			reacted += 1
			kinds[kind] = true
		print("     %-12s %.1f m away: %-13s moved %.2f m, head down %.2f m, hands up %.2f m" % [other, s.far, kind, s.move, s.duck, s.raise])
		if s.back_at == Vector3.INF or Vector2(s.back_at.x - s.at.x, s.back_at.z - s.at.z).length() > 0.25:
			lost.append(other)
	check("nobody walks into a wall or a man", walled == "" and crowded == "", walled + crowded)
	check("each is back in his place before he takes up work", lost.is_empty(), str(lost))
	return [seen.size(), reacted, kinds]
