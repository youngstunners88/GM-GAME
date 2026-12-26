extends RefCounted
## The rock at the foot of the heap: gold ore caked in dirt and dead stone. The pick knocks the crust off a lump at a time; when it is
## clean the breaker carries it to the block and the next one rolls down.

const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
## Where the crust sits: directions from the rock's middle.
const LUMPS := [Vector3(0.9, 0.05, 0.3), Vector3(-0.9, 0.05, 0.35), Vector3(0.1, 0.0, 1.0), Vector3(-0.35, 0.15, -0.9), Vector3(0.65, 0.65, -0.35),
	Vector3(-0.6, 0.7, -0.1), Vector3(0.45, 0.7, 0.55), Vector3(-0.15, 0.95, 0.4)]
const OUT := 0.105                       # m from the middle to a lump's own middle
const LIES_FOR := 5.0                    # s a lump lies on the ground before it has crumbled away
const ROLL_MPS := 0.36

var node: Node3D = null
var crust: Array = []
var fallen: Array = []                   # {node, from, to, t}
var home := Vector3.ZERO
var _kit: Node3D = null
var _parent: Node3D = null


func setup(p_node: Node3D, kit: Node3D, parent: Node3D, at: Vector3) -> void:
	node = p_node
	_kit = kit
	_parent = parent
	home = at


## A new one comes down off the heap from `from`.
func roll_in(from: Vector3, caked: bool) -> void:
	node.visible = true
	node.global_position = from
	for c in crust:
		c.queue_free()
	crust.clear()
	if not caked:
		return
	for i in LUMPS.size():
		var d: Vector3 = (LUMPS[i] as Vector3).normalized()
		var c: Node3D = SITE.take(_kit, "Chunk%d" % (i % 3), node)
		c.name = "Crust%d" % i
		SITE.crust_dirt(c)
		c.transform = Transform3D(Basis(d.cross(Vector3(0.3, 0.2, 0.9)).normalized(), i * 1.7) * Basis.from_scale(Vector3(0.95, 0.80, 0.95)), d * OUT)
		crust.append(c)


func step(delta: float) -> void:
	if node.visible and node.global_position != home:
		var from: Vector3 = node.global_position
		node.global_position = from.move_toward(home, ROLL_MPS * delta)
		var d: Vector3 = node.global_position - from
		var axis: Vector3 = Vector3.UP.cross(d)
		if axis.length() > 0.0001:
			node.global_basis = Basis(axis.normalized(), Vector2(d.x, d.z).length() / 0.19) * node.global_basis
	for f in fallen.duplicate():
		f.t += delta
		var k: float = clampf(f.t / 0.42, 0.0, 1.0)
		var at: Vector3 = (f.from as Transform3D).origin.lerp(f.to, k) + Vector3.UP * 0.55 * k * (1.0 - k)
		var gone: float = smoothstep(LIES_FOR * 0.6, LIES_FOR, f.t)
		f.node.global_transform = Transform3D((f.from as Transform3D).basis.rotated(f.axis, 5.0 * k) * (1.0 - 0.7 * gone), at - Vector3.UP * 0.10 * gone)
		if f.t >= LIES_FOR:
			fallen.erase(f)
			f.node.queue_free()


## In its place, whatever is still on it.
func here() -> bool:
	return node.visible and node.global_position.distance_to(home) < 0.005


func clean() -> bool:
	return here() and crust.is_empty()


## The top of it, where the pick lands.
func crown() -> Vector3:
	return home + Vector3.UP * (0.23 if not crust.is_empty() else 0.14)


## One lump comes off and tumbles out on the side away from `striker`. Returns where it was.
func chip(striker: Vector3) -> Vector3:
	if crust.is_empty():
		return crown()
	var c: Node3D = crust.reduce(func(a: Node3D, b: Node3D) -> Node3D: return a if a.global_position.y > b.global_position.y else b)
	crust.erase(c)
	var from: Transform3D = c.global_transform
	node.remove_child(c)
	_parent.add_child(c)
	c.global_transform = from
	var off: Vector3 = (from.origin - node.global_position) * Vector3(1, 0, 1)
	var away: Vector3 = ((node.global_position - striker) * Vector3(1, 0, 1)).normalized()
	var d: Vector3 = (off.normalized() + away * 0.5).normalized() if off.length() > 0.02 else away
	var to: Vector3 = node.global_position + d * (0.36 + 0.05 * (crust.size() % 4))
	to.y = SITE.ground(to) + 0.05
	fallen.append({"node": c, "from": from, "to": to, "t": 0.0, "axis": Vector3.UP.cross(d).normalized()})
	return from.origin


func clear() -> void:
	for f in fallen:
		f.node.queue_free()
	fallen.clear()
