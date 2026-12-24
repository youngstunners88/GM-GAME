extends Node
## New Fixes C5 (founder 2026-11-29: "Inferno arrives through the Reserve. What the fuck he must drive around it ... He must drive over a
## bridge that crosses the river and railway"). Both of Inferno's quad legs - the drop-off ride-off (Ep2TownBridge.ROAD_OUT, woods room)
## and the ride back in (GoldTownChamber.QUAD_RETURN + the park outside Rich's) - are traced every 0.5 m with the quad's own footprint:
##   * no building, porch, the Reserve's plinth, the Stockpile or Fort Knox's hill under the quad, anywhere on either leg;
##   * the road crosses the river and the railway ON the bridge: every sample over z 1497..1597 at the crossing is at the deck's height,
##     a drawn deck bay carries it (the planks under the wheels), and the deck clears the train over the rails;
##   * the bridge is drawn in the town (the streamed kit).
## Before the fix the ride back in ran (70, 1500) -> (16, 1478) straight across the Reserve. (Inferno rides the ramps tilted with the
## quad - Ep2TownQuad.seat_position uses its pitch - so B2's palms-on-grips check in ep2_spatial_fit_test holds over the bridge too.)
const TOWN := preload("res://src/episode2/chamber/gold_town.gd")
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const QUAD_HALF := Vector2(1.15, 1.9)          # the modelled quad's box (2.3 x 3.75 m), half extents across / along
const MARGIN := 0.25                           # real clearance round every obstacle (the lane turn by Bldg_E clears its porch by 0.35 m)
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 QUAD ROUTE + BRIDGE (C5)")
	var park: Vector3 = Ep2GoldTown.local_to_world("Bldg_Armory", TOWN.QUAD_PARK_LOCAL)
	var legs: Dictionary = {"ride back in (QUAD_RETURN)": TOWN.QUAD_RETURN + [park], "ride-off to Blondie's (ROAD_OUT)": Ep2TownBridge.ROAD_OUT}
	var boxes: Array = _obstacles()
	for leg in legs:
		var pts: Array = legs[leg]
		var hits: Array = []
		var off_deck: float = 0.0
		var on_bridge: int = 0
		for s in _samples(pts, 0.5):
			var p: Vector3 = s[0]
			var dir: Vector3 = s[1]
			for b in boxes:
				if _quad_hits(p, dir, b[1]) and not hits.has(b[0]):
					hits.append(b[0])
			if absf(p.x - Ep2TownBridge.X) < 0.5 and p.z > Ep2TownBridge.Z_NORTH and p.z < Ep2TownBridge.Z_SOUTH:
				on_bridge += 1
				off_deck = maxf(off_deck, absf(p.y - Ep2TownBridge.deck_y(p.z)))
		check("%s: drives round every building, the Reserve, the Stockpile and the hill" % leg, hits.is_empty(), "hits: %s" % ", ".join(hits))
		check("%s: crosses the river and the railway on the bridge, wheels at the deck's height" % leg,
			on_bridge > 150 and off_deck < 0.05, "%d samples on the bridge, worst %.3f m off the deck" % [on_bridge, off_deck])
	var room: float = Ep2TownBridge.deck_y(Ep2GoldTown.TRACK_Z) - Ep2TownBridge.GIRDER_DROP - Ep2TownLife.RAIL_TOP - 0.08
	for day in Ep2GoldTrain.DAYS:
		var train: Ep2GoldTrain = Ep2GoldTrain.make(day)
		add_child(train)
		var top: float = 0.0
		for m in train.find_children("*", "MeshInstance3D", true, false):
			var box: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			top = maxf(top, box.end.y)
		check("the DAY %d train clears the girders" % day, top > 4.0 and top + 0.1 <= room, "%.2f m tall, %.2f m of room" % [top, room])
		train.free()
	check("the crossing spans the river and the track", Ep2TownBridge.Z_NORTH < Ep2GoldTown.RIVER_Z - Ep2GoldTown.RIVER_W * 0.5 - 4.0
		and Ep2TownBridge.Z_SOUTH > Ep2GoldTown.TRACK_Z + 10.0)
	# the real quad (Ep2TownQuad) driven along the ride back in: its wheels ride the deck over the river and the rails, not the ground
	# under it (drive() used to drop the points' y and ran the quad along the track UNDER the bridge)
	var quad := Ep2TownQuad.new()
	add_child(quad)
	quad.drive(TOWN.QUAD_RETURN)
	var worst_q: float = 0.0
	var on_deck: int = 0
	for i in 3000:
		quad.step(1.0 / 30.0)
		var qp: Vector3 = quad.position
		if absf(qp.x - Ep2TownBridge.X) < 0.5 and qp.z > Ep2TownBridge.Z_NORTH and qp.z < Ep2TownBridge.Z_SOUTH:
			on_deck += 1
			worst_q = maxf(worst_q, absf(qp.y - Ep2TownBridge.deck_y(qp.z)))
		if quad.is_parked:
			break
	check("the quad itself rides the deck over the river and the rails (not the ground under it)", on_deck > 50 and worst_q < 0.05,
		"%d frames on the bridge, worst %.2f m off the deck" % [on_deck, worst_q])
	quad.free()
	# the bridge drawn in the town, and a deck bay under every metre of the crossing
	var root := Node3D.new()
	add_child(root)
	Ep2GoldTown.build(root, false)
	var bridge: Node3D = root.find_child("InfernoBridge", true, false) as Node3D
	check("the bridge is drawn in the town (streamed kit)", Ep2TownBridge.drawn and bridge != null)
	var bays: Array = []
	if bridge != null:
		for c in bridge.get_children():
			if String(c.name).begins_with("Bridge_Deck"):
				bays.append((c as Node3D).transform)
	var uncovered: int = 0
	var worst: float = 0.0
	var z: float = Ep2TownBridge.Z_NORTH + 0.25
	while z < Ep2TownBridge.Z_SOUTH - 0.25:
		var best: float = INF
		for xf in bays:
			var t: Transform3D = xf
			var a: Vector3 = t.origin
			var e: Vector3 = t * Vector3(0.0, 0.0, Ep2TownBridge.BAY)
			if z >= a.z - 0.01 and z <= e.z + 0.01:
				best = minf(best, absf(lerpf(a.y, e.y, (z - a.z) / maxf(e.z - a.z, 0.001)) - Ep2TownBridge.deck_y(z)))
		if best == INF:
			uncovered += 1
		else:
			worst = maxf(worst, best)
		z += 1.0
	check("a deck bay carries every metre of the crossing, planks at the road's height", bays.size() >= 20 and uncovered == 0 and worst < 0.05,
		"%d bays, %d m uncovered, worst %.3f m" % [bays.size(), uncovered, worst])
	root.free()
	print("EP2_QUAD_ROUTE: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


## [name, [centre Vector2, half Vector2, yaw]] for every solid thing a quad must not drive through (oriented rectangles, x/z).
func _obstacles() -> Array:
	var out: Array = []
	for e in Ep2GoldTown.LAYOUT:
		var piece: String = str(e[0])
		if not Ep2GoldTown.FOOTPRINT.has(piece):
			continue
		var fp: Array = Ep2GoldTown.FOOTPRINT[piece]
		var xf: Transform3D = Ep2GoldTown.building_xform(e)
		var z0: float = -float(fp[1])
		var z1: float = Ep2GoldTown.PORCH_DEPTH
		var c: Vector3 = xf * Vector3(0.0, 0.0, (z0 + z1) * 0.5)
		out.append([piece, [Vector2(c.x, c.z), Vector2(float(fp[0]) * 0.5, (z1 - z0) * 0.5), xf.basis.get_euler().y]])
	var r: Transform3D = SITE.reserve_xform()
	var rc: Vector3 = r * Vector3(0.0, 0.0, -(SITE.RESERVE_HALF.y - 0.4) * 0.5)
	out.append(["the Reserve", [Vector2(rc.x, rc.z), Vector2(SITE.RESERVE_HALF.x, (SITE.RESERVE_HALF.y + 0.4) * 0.5), r.basis.get_euler().y]])
	var sp: Transform3D = SITE.xform()
	var sc: Vector3 = sp * Vector3(0.0, 0.0, (6.8 - SITE.DEPTH) * 0.5)
	out.append(["the Stockpile and its yard", [Vector2(sc.x, sc.z), Vector2(SITE.HALF_W, (6.8 + SITE.DEPTH) * 0.5), sp.basis.get_euler().y]])
	var hill := Vector2(Ep2GoldTown.FORT_POS.x, Ep2GoldTown.FORT_POS.z - 6.0)
	out.append(["Fort Knox's hill", [hill, Vector2(46.0, 46.0), 0.0]])
	return out


## Points every `step` metres along a polyline, each with the direction of travel.
func _samples(pts: Array, step: float) -> Array:
	var out: Array = []
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var n: int = maxi(1, int(a.distance_to(b) / step))
		var d: Vector3 = (b - a).normalized()
		for k in n:
			out.append([a.lerp(b, float(k) / float(n)), d])
	return out


## Does the quad's box at p (facing dir) overlap the obstacle rectangle (grown by MARGIN)? Separating-axis test on the two rectangles.
func _quad_hits(p: Vector3, dir: Vector3, rect: Array) -> bool:
	var fwd := Vector2(dir.x, dir.z).normalized()
	if fwd == Vector2.ZERO:
		return false
	var q_axes: Array = [Vector2(fwd.y, -fwd.x), fwd]
	var q_half: Array = [QUAD_HALF.x, QUAD_HALF.y]
	var rc: Vector2 = rect[0]
	var rh: Vector2 = rect[1] + Vector2(MARGIN, MARGIN)
	var yaw: float = rect[2]
	if rh.x == rh.y and yaw == 0.0 and rect[1].x == 46.0:
		return Vector2(p.x, p.z).distance_to(rc) < 46.0 + 1.9           # the hill is round
	var r_axes: Array = [Vector2(cos(yaw), -sin(yaw)), Vector2(sin(yaw), cos(yaw))]
	var r_half: Array = [rh.x, rh.y]
	var d: Vector2 = Vector2(p.x, p.z) - rc
	for ax in q_axes + r_axes:
		var a: Vector2 = ax
		var proj_q: float = absf(q_axes[0].dot(a)) * q_half[0] + absf(q_axes[1].dot(a)) * q_half[1]
		var proj_r: float = absf(r_axes[0].dot(a)) * r_half[0] + absf(r_axes[1].dot(a)) * r_half[1]
		if absf(d.dot(a)) > proj_q + proj_r:
			return false
	return true
