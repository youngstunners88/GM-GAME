extends Node
## Lists every drawn thing in the town that Lil Blunt can stand inside: mesh surface between knee and chest height where the room's own
## collision lets his middle be, and from where he can walk away. Plants, tree crowns and the living are left out. Prints one line per object, the biggest first. Needs a renderer (instanced meshes are empty without one).
##   xvfb-run godot --rendering-driver opengl3 --path . res://tools/ep2_shots/walk_through_audit.tscn -- z0=1395 z1=1430 [cells=<file>]
## `cells` writes the open cells; tools/ep2_shots/build_town_solids.sh turns those of the whole town into Ep2TownSolids' boxes.
const LOW := 0.35                       # above the floor he stands on: anything lower he steps over
const HIGH := 1.05
const CELL := 0.1
var box := {"x0": -40.0, "x1": 40.0, "z0": 1212.0, "z1": 1500.0}
var cells_to := ""
static var grounds: Dictionary = {}
## Things that move, open, or are climbed: the room's own code answers for them.
const NOT_FIXED := ["StockpileWorkers", "StairsAndLanding", "JailFlies", "SaloonDarts", "BalconyChair", "BalconyTable", "Range_Swing", "SharpsCase", "Arm2_CaseLid", "BackLotMiners"]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=")
		if kv.size() == 2 and box.has(kv[0]):
			box[kv[0]] = float(kv[1])
		if kv[0] == "cells":
			cells_to = kv[1]
	RenderingServer.render_loop_enabled = false
	var c: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	c._people.people.clear()                                      # only things: the living move out of his way by themselves
	var found: Dictionary = audit(c, box)
	var rows: Array = found.keys()
	rows.sort_custom(func(a: String, b: String) -> bool: return found[a].size() > found[b].size())
	for k in rows:
		print("INSIDE %4d cells  %s  %s" % [found[k].size(), k, str((found[k] as Dictionary).keys().slice(0, 3))])
	if cells_to != "":
		var f := FileAccess.open(cells_to, FileAccess.WRITE)
		for k in rows:
			for cell in found[k]:
				f.store_line("%d %d" % [cell.x, cell.y])
	print("WALK_THROUGH: %d things" % rows.size())
	get_tree().quit()


## {object: {cell: true}} for everything drawn at body height where `c._collide` leaves his middle alone.
static func audit(c: GoldTownChamber, area: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	var pushed: Dictionary = {}
	for n in c._visuals.find_children("*", "GeometryInstance3D", true, false):
		if not (n as Node3D).is_visible_in_tree() or _living(n):
			continue
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			_scan(c, n, (n as MeshInstance3D).mesh, (n as Node3D).global_transform, area, out, pushed)
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				_scan(c, n, mm.mesh, (n as Node3D).global_transform * mm.get_instance_transform(i), area, out, pushed)
	return out


static func _living(n: Node) -> bool:
	var fixed := false
	while n != null:
		var called := str(n.name)
		if n is Ep2TownFolk or n is Ep2Actor or n is Skeleton3D or n is Ep2SwingDoor or n is Ep2RoadCart or called == "RanchCrowns" \
				or called.begins_with("ChillBud") or called.begins_with("DesertScrub") or NOT_FIXED.any(called.begins_with):
			return true
		fixed = fixed or called in ["GoldTown", "GatlingPost"]
		n = n.get_parent()
	return not fixed


static func _scan(c: GoldTownChamber, n: Node, mesh: Mesh, xf: Transform3D, area: Dictionary, out: Dictionary, pushed: Dictionary) -> void:
	var b: AABB = xf * mesh.get_aabb()
	if b.end.y < LOW or b.position.y > 2.2 or b.end.x < area.x0 or b.position.x > area.x1 or b.end.z < area.z0 or b.position.z > area.z1:
		return
	var f: PackedVector3Array = mesh.get_faces()
	for t in range(0, f.size(), 3):
		var p: Array = [xf * f[t], xf * f[t + 1], xf * f[t + 2]]
		if maxf(p[0].y, maxf(p[1].y, p[2].y)) < LOW or minf(p[0].y, minf(p[1].y, p[2].y)) > 1.6:
			continue
		var long: float = maxf(p[0].distance_to(p[1]), maxf(p[1].distance_to(p[2]), p[2].distance_to(p[0])))
		var k: int = clampi(ceili(long / 0.2), 1, 60)
		for i in k + 1:
			for j in k + 1 - i:
				var q: Vector3 = p[0] + (p[1] - p[0]) * (float(i) / k) + (p[2] - p[0]) * (float(j) / k)
				if q.x < area.x0 or q.x > area.x1 or q.z < area.z0 or q.z > area.z1:
					continue
				var cell := Vector2i(floori(q.x / CELL), floori(q.z / CELL))
				if not grounds.has(cell):                     # the highest floor within a step: a sill or a stair is no wall
					var high := 0.0
					for off in [Vector2.ZERO, Vector2(0.4, 0.0), Vector2(-0.4, 0.0), Vector2(0.0, 0.4), Vector2(0.0, -0.4)]:
						high = maxf(high, _floor(c, Vector3(q.x + off.x, 0.0, q.z + off.y)))
					grounds[cell] = high
				var ground: float = grounds[cell]
				if q.y < ground + LOW or q.y > ground + HIGH:
					continue
				if not pushed.has(cell):
					var at := Vector3((cell.x + 0.5) * CELL, 0.0, (cell.y + 0.5) * CELL)
					var to: Vector3 = c._collide(at)
					pushed[cell] = (c._upstairs != null and c._upstairs.owns(at)) or (c._hotel != null and c._hotel.on_stair(at)) \
						or Vector2(to.x - at.x, to.z - at.z).length() > 0.05
				if not pushed[cell] and _way_out(c, cell, pushed):
					var key: String = _name(c, n)
					if not out.has(key):
						out[key] = {}
					out[key][cell] = true


## He can walk out of (so also into) this cell: a straight free way of 1.6 m in one of 8 directions. A closed counter's middle has none.
static func _way_out(c: GoldTownChamber, cell: Vector2i, pushed: Dictionary) -> bool:
	var key := Vector3i(cell.x, cell.y, 1)
	if pushed.has(key):
		return pushed[key]
	pushed[key] = false
	for d in 8:
		var way := Vector2.from_angle(d * TAU / 8.0)
		var free := true
		for k in range(1, 9):
			var at := Vector3((cell.x + 0.5) * CELL + way.x * 0.2 * k, 0.0, (cell.y + 0.5) * CELL + way.y * 0.2 * k)
			var to: Vector3 = c._collide(at)
			if Vector2(to.x - at.x, to.z - at.z).length() > 0.05:
				free = false
				break
		if free:
			pushed[key] = true
			break
	return pushed[key]


## The floor under a point, with the climb of the Armory's and the Grand Hotel's stairs.
static func _floor(c: GoldTownChamber, at: Vector3) -> float:
	var y: float = Ep2GoldTown.ground_y(at)
	if c._upstairs != null and c._upstairs.inside(at):
		y = maxf(y, c._upstairs.floor_y(at))
	if c._hotel != null and (c._hotel.inside(at) or c._hotel.on_stair(at)):
		y = maxf(y, c._hotel.floor_y(at))
	return y


static func _name(c: GoldTownChamber, n: Node) -> String:
	return str(c._visuals.get_path_to(n)).replace("GoldTown/", "").left(110)
