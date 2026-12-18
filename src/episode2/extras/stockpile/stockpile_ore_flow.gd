extends Node3D
## Each little batch has one owner. Its meshes follow the blade or pan while
## held, and travel to the next container instead of appearing there by timer.
const PER_BATCH := 8
const CAPACITY := 3
const POSITIONS := [Vector3(-.09, .046, -.025), Vector3(.031, .048, -.053),
	Vector3(.081, .042, .037), Vector3(-.023, .040, .046), Vector3(.014, .083, .008),
	Vector3(.095, .038, -.041), Vector3(-.111, .046, .049), Vector3(-.052, .044, -.073)]
signal handoff(id: int, stage: String, distance: float)
const STAGES := ["cart", "receiving", "blade", "pan", "stored"]
var pockets: Dictionary = {}
var moving: Array = []
var totals: Dictionary = {"cart": 0, "receiving": 0, "blade": 0, "pan": 0, "stored": 0}
var delivered: int = 0
var stored: int = 0
var _next: int = 0
var _carts: Dictionary = {}
var _stone: Array[Mesh] = []

func make_pocket(label: String, parent: Node3D, at: Vector3) -> Node3D:
	var p := Node3D.new()
	p.name = label
	parent.add_child(p)
	p.position = at
	return p

func seed(receiving: Node3D) -> void:
	# One real batch is already on the tray when the player enters town.
	var k: Node3D = _batch("receiving")
	_land(k, receiving, "receiving", 0)
	totals.receiving += 1

func can_receive() -> bool:
	return waiting("receiving") + inbound("receiving") < CAPACITY

func accounted_for() -> bool:
	# Storage retires its oldest visual group after it fills, not its record.
	return _next == stored + _carts.size() + moving.size() + waiting("receiving") + waiting("blade") + waiting("pan")

func waiting(stage: String) -> int:
	return (pockets.get(stage, []) as Array).size()

func inbound(stage: String) -> int:
	var n: int = 0
	for row in moving:
		if row.into == stage:
			n += 1
	return n

func load_cart(pocket: Node3D) -> void:
	if _carts.has(pocket):
		return
	var k: Node3D = _batch("cart")
	k.reparent(pocket)
	k.transform = Transform3D.IDENTITY
	_carts[pocket] = k
	totals.cart += 1
	handoff.emit(k.get_meta("ore_batch"), "cart", 0.)

func cart_to_tray(pocket: Node3D, lip: Transform3D, receiving: Node3D) -> bool:
	if not can_receive() or not _carts.has(pocket):
		return false
	var k: Node3D = _carts[pocket]
	_carts.erase(pocket)
	delivered += 1
	_transfer(k, "receiving", receiving, .69, .13, lip)
	return true

func pickup(blade: Node3D) -> bool:
	if waiting("receiving") == 0 or waiting("blade") != 0:
		return false
	var k: Node3D = _take("receiving")
	# The shovel is already in the pile at this contact frame.
	var travel: float = k.global_position.distance_to(blade.global_position)
	_land(k, blade, "blade")
	totals.blade += 1
	handoff.emit(k.get_meta("ore_batch"), "blade", travel)
	return true

func to_pan(pan: Node3D) -> bool:
	if waiting("blade") == 0 or waiting("pan") != 0 or inbound("pan") != 0:
		return false
	_transfer(_take("blade"), "pan", pan, .50, .33)
	return true

func to_storage(crate: Node3D) -> bool:
	if waiting("pan") == 0:
		return false
	_transfer(_take("pan"), "stored", crate, .40, .09)
	return true

func step(delta: float) -> void:
	for i in range(moving.size() - 1, -1, -1):
		var r: Dictionary = moving[i]
		r.t += delta / float(r.duration)
		var t: float = minf(r.t, 1.)
		var to: Transform3D = r.target.global_transform * Transform3D(Basis.IDENTITY, r.offset)
		var at: Transform3D
		var arc_t: float = t
		if r.into == "receiving":
			if t < .37:
				r.batch.global_transform = (r.from as Transform3D).interpolate_with(r.lip, t / .37)
				continue
			arc_t = (t - .37) / .63
		var start: Transform3D = r.lip if r.into == "receiving" else r.from
		at = start.interpolate_with(to, arc_t)
		at.origin.y += 4. * arc_t * (1. - arc_t) * float(r.arc)
		r.batch.global_transform = at
		if t < 1.:
			continue
		var stage: String = r.into
		_land(r.batch, r.target, stage, r.slot)
		totals[stage] += 1
		var launch: Transform3D = r.lip if stage == "receiving" else r.from
		handoff.emit(r.batch.get_meta("ore_batch"), stage, launch.origin.distance_to(to.origin))
		if stage == "stored":
			stored += 1
			var stock: Array = pockets.get("stored", [])
			if stock.size() > 5:
				(stock.pop_front() as Node3D).queue_free()
			_reseat("stored", r.target)
		moving.remove_at(i)

func _transfer(k: Node3D, stage: String, to: Node3D, seconds: float, arc: float, lip: Transform3D = Transform3D.IDENTITY) -> void:
	var from: Transform3D = k.global_transform
	k.reparent(self)
	var slot: int = waiting(stage) + inbound(stage)
	moving.append({"batch": k, "into": stage, "target": to, "from": from, "slot": slot,
		"offset": _slot(stage, slot), "t": 0., "duration": seconds, "arc": arc, "lip": lip})

func _take(stage: String) -> Node3D:
	var q: Array = pockets[stage]
	var b: Node3D = q.pop_front()
	var parent: Node3D = b.get_parent() as Node3D
	_reseat(stage, parent)
	return b

func _land(k: Node3D, target: Node3D, stage: String, slot: int = 0) -> void:
	k.reparent(target)
	k.transform = Transform3D(Basis.IDENTITY, _slot(stage, slot))
	if not pockets.has(stage):
		pockets[stage] = []
	(pockets[stage] as Array).append(k)

func _reseat(stage: String, target: Node3D) -> void:
	var q: Array = pockets[stage]
	for i in q.size():
		var b: Node3D = q[i]
		if b.get_parent() == target:
			b.position = _slot(stage, i)

func _slot(stage: String, i: int) -> Vector3:
	match stage:
		"receiving": return Vector3((float(i) - 1.) * .15, 0., 0.)
		"stored": return Vector3(float(i % 3 - 1) * .14, floorf(float(i) / 3.) * .055, .06 - .11 * (i % 2))
	return Vector3.ZERO

func _batch(stage: String) -> Node3D:
	if _stone.is_empty():
		for hex in ["#b58b43", "#c69b52", "#93713b"]:
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(hex)
			mat.roughness = .78
			var mesh := SphereMesh.new()
			mesh.radial_segments = 5
			mesh.rings = 2
			mesh.radius = .041
			mesh.height = .063
			mesh.material = mat
			_stone.append(mesh)
	var k := Node3D.new()
	k.name = "Batch_%d" % _next
	k.set_meta("ore_batch", _next)
	k.set_meta("source", stage)
	_next += 1
	add_child(k)
	for i in PER_BATCH:
		var chip := MeshInstance3D.new()
		chip.mesh = _stone[i % _stone.size()]
		k.add_child(chip)
		chip.position = POSITIONS[i]
		chip.rotation = Vector3(.24 * i, .74 * i, .36 * i)
	return k
