extends Node
## Founder prompt STOCKPILE_RESERVE_PROMPT 2026-11-21: the town Stockpile (open depot, workers, wheelbarrows) in the east back lot and
## the Reserve under Fort Knox's hill. Checks, in the real town chamber, what a player would see and bump into: both are drawn off
## Main Street, clear of every building, door and the back-lot miners (who are all still there); the depot's open front is seen from
## the street; the five men work one line (break, load, wheel, weigh, bank) in which every piece of ore is tracked from the split to the
## bin and never jumps; nobody walks through a man, the scale or a prop; hands stay on what they hold; the beam swings and is levelled;
## the barrow's wheel turns with the ground and it stops for Lil Blunt; gunfire stops everyone with nothing dropped;
## the Reserve is its own place, reachable on foot from the drop point, walkable all the way round (C3), its door reads one line, and
## it blocks nothing on the way to
## the river, the railway and Fort Knox's hill.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const HZ := 30.0
const SHIFT_S := 150.0                                     # one boulder all the way from the heap to the strong bin, and more
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 STOCKPILE + RESERVE")
	var town: GoldTownChamber = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	if town.get("_stockpile") != null: town.get("_stockpile").hands.rng.seed = 7          # the same day every time
	check("the Stockpile is drawn in the town", SITE.stockpile_drawn and town.find_child("Stockpile", true, false) != null)
	# New Fixes C4 (founder 2026-11-29, image10: "The Stockpile needs serious work"): a working yard round the depot, not one shed in the sand.
	var works: Node = town.find_child("StockpileWorks", true, false)
	var have: Dictionary = {}
	if works != null:
		for c in works.get_children():
			var k: String = String(c.name).rstrip("0123456789")
			k = "Works_Fence" if k.begins_with("Works_Fence") else k
			have[k] = int(have.get(k, 0)) + 1
	var kinds_ok: bool = works != null
	for k in ["Works_Headframe", "Works_OreBin", "Works_Rails", "Works_Sluice", "Works_LeanTo", "Works_Pile_Ore", "Works_Pile_Fines", "Works_Pile_Tailings"]:
		kinds_ok = kinds_ok and int(have.get(k, 0)) >= 1
	check("C4: the workings stand round the depot - headframe over the shaft, ore bin + chute, rails, two carts, sluice, lean-to, three graded piles, a fence",
		kinds_ok and int(have.get("Works_Cart", 0)) >= 2 and int(have.get("Works_Fence", 0)) >= 10, str(have))
	var grounded := true
	if works != null:
		for c in works.get_children():
			grounded = grounded and absf((c as Node3D).position.y) < 0.2       # on the ground (a cart sits on its rails, 0.13 up)
	check("C4: every piece of the workings stands on the ground", grounded)
	check("the Reserve is drawn in the town", SITE.reserve_drawn and town.find_child("Reserve", true, false) != null)
	# founder 2026-11-22 (image2): the door faces the church; RESERVE is a prominent header above the door, not a small side plaque
	var reserve: Node3D = town.find_child("Reserve", true, false) as Node3D
	if reserve != null:
		var door_dir: Vector3 = SITE.reserve_xform().basis * Vector3(0.0, 0.0, 1.0)
		var church: Vector3 = Ep2GoldTown.local_to_world("Church", Vector3.ZERO)
		var to_church: Vector3 = (church - SITE.RESERVE_FRONT) * Vector3(1.0, 0.0, 1.0)
		check("the Reserve's door faces the church", door_dir.dot(to_church.normalized()) > 0.9, "dot %.2f" % door_dir.dot(to_church.normalized()))
		var spot: Vector3 = SITE.reserve_xform() * SITE.RESERVE_INSPECT
		check("...standing at its door, the church is ahead of him (not behind the block)", (church - spot).dot(door_dir) > 20.0)
		check("the small side placard is gone", reserve.find_child("Reserve_Placard", true, false) == null and reserve.find_child("Reserve_Word", true, false) == null)
		var head: Node3D = reserve.find_child("ReserveHeader", true, false) as Node3D
		var board: MeshInstance3D = head.get_node_or_null("Board") as MeshInstance3D if head != null else null
		var word: MeshInstance3D = head.get_node_or_null("Word") as MeshInstance3D if head != null else null
		var bb: AABB = board.get_aabb() if board != null else AABB()
		var board_bottom: float = (board.position.y + bb.position.y) if board != null else 0.0
		check("RESERVE is a header board above the door's lintel and keystone (y > 3.9 m)", board != null and board_bottom >= 3.89, "bottom %.2f" % board_bottom)
		check("...wider than the door surround (3.1 m lintel)", board != null and bb.size.x > 3.6, "%.1f m" % bb.size.x)
		var tm: TextMesh = word.mesh as TextMesh if word != null else null
		check("...in raised gold letters on the board's face", tm != null and tm.text == "RESERVE" and tm.depth > 0.0 and word.position.z > board.position.z + bb.size.z * 0.5)
		check("...letters as tall as a hand-span at least (a high-status sign)", tm != null and word.get_aabb().size.y > 0.25, "%.2f m" % (word.get_aabb().size.y if word else 0.0))
	var sp: Node = town._stockpile
	check("the Stockpile's workers are built", sp != null and sp.workers.size() == 5, "%d" % (sp.workers.size() if sp else 0))
	check("the back-lot miners are all still there", town._miners != null and town._miners.miners.size() == Ep2BackLotMiners.MINERS.size())
	if sp == null or sp.workers.is_empty():
		_done(town)
		return
	sp.set_process(false)                                   # the test steps it, at a fixed 30 fps
	_test_crew(sp)
	_test_placement(town)
	await _test_shift(town, sp)
	_test_in_the_way(town, sp)
	await _test_danger(sp)
	_test_reserve(town, sp)
	_test_walk_round(town)
	await _test_auction_clap()
	_done(town)


## The five miners: Meshy bodies with their own clips, one job each, standing where their job is.
func _test_crew(sp: Node) -> void:
	for id in ["breaker", "loader", "hauler", "weighmaster", "carrier"]:
		var m = sp.by_id[id].folk
		check("%s: a rigged miner with the crew's working clips" % id, m.skel != null and m.skel.get_bone_count() >= 22
			and m.ap.has_animation("Strain") and m.ap.has_animation("Stoop") and m.ap.has_animation("Sledge"))
		var h: float = m.skel.global_transform.basis.get_scale().y * m.skel.get_bone_global_rest(m.skel.find_bone("Head")).origin.y
		check("%s: a grown man's height" % id, h > 1.4 and h < 1.8, "head joint at %.2f m" % h)


## The moments each man has a thing in his hands: state -> seconds into it from which it counts.
const HOLDING := {"breaker": {"lift": 1.4, "to_block": 0.0, "swing": 0.0}, "loader": {"turn": 0.0}, "hauler": {"push": 0.2, "tip": 0.0, "back": 0.0, "round": 0.0, "home": 0.0},
	"weighmaster": {"weigh": 1.0, "zero": 1.0, "write": 1.2}, "carrier": {"heave": 2.4, "lug": 0.0, "empty": 0.0, "return": 0.0, "square": 0.0}}


## A whole shift, stepped at 30 Hz with every frame's solved arms read back.
func _test_shift(town: GoldTownChamber, sp: Node) -> void:
	town._player_pos = Vector3(0.0, 0.0, 1405.0)
	var steps: Dictionary = {}                               # ore id -> stages in order
	sp.ore.handoff.connect(func(id: int, stage: String) -> void:
		if not steps.has(id): steps[id] = []
		(steps[id] as Array).append(stage))
	var gap: Dictionary = {}
	var gap_at: Dictionary = {}
	var cbs: Array = []
	var grip: Dictionary = {}                                # worker -> [furthest finger off the handle, thumb's angle to it], every reading
	for w in sp.workers:
		gap[w.id] = 0.0
		gap_at[w.id] = ""
		var cb := func() -> void:
			for side in w.folk.ik:
				var k: Ep2ArmIK = w.folk.ik[side]
				if k.reach_weight < 0.999 or w.t < float((HOLDING[w.id] as Dictionary).get(w.state, 999.0)): continue
				var sk: Skeleton3D = w.folk.skel
				var palm: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(side + "Hand")) * k.palm_local
				var d: float = palm.distance_to(k.target_world)
				if d > gap[w.id]:
					gap[w.id] = d
					gap_at[w.id] = "%s %s %.1fs" % [side, w.state, w.t]
				if k.grip_axis != Vector3.ZERO:
					_read_grip(grip, w, side, k, sk)
		(w.folk.ik["Right"] as Ep2ArmIK).modification_processed.connect(cb)
		cbs.append([w, cb])
	var last: Dictionary = {}
	var jump := 0.0
	var jump_at := ""
	var man_jump := 0.0
	var axle_jump := 0.0
	var axle_at := ""
	var man_turn := 0.0
	var close := INF
	var close_at := ""
	var solid := INF
	var solid_at := ""
	var slip := 0.0
	var rolled := 0.0
	var swung := 0.0
	var weighings := 0
	var level_at_write := 0.0
	var was: Dictionary = {}
	var jobs: Dictionary = {}
	var vanished := false
	var bodies: Array = [sp.box, sp.barrow, sp.sledge]
	var axle: Vector3 = sp.barrow.position
	var spin: float = sp._spin
	for i in int(SHIFT_S * HZ):
		sp.tick(1.0 / HZ)
		await get_tree().process_frame
		vanished = vanished or not sp.ore.accounted_for()
		for p in sp.ore.pieces:
			var at: Vector3 = p.node.global_position
			if last.has(p.id) and at.distance_to(last[p.id]) > jump:
				jump = at.distance_to(last[p.id])
				jump_at = "ore %d into %s" % [p.id, p.stage]
			last[p.id] = at
		for n in bodies:
			if last.has(n) and n.global_position.distance_to(last[n]) > jump:
				jump = n.global_position.distance_to(last[n])
				jump_at = "%s (%s)" % [n.name, sp.by_id["breaker"].state if n == sp.sledge else sp.by_id["carrier"].state]
			last[n] = n.global_position
		for w in sp.workers:
			var q := Vector2(w.folk.position.x, w.folk.position.z)
			jobs[w.id + ":" + w.state] = true
			if last.has(w.id):
				man_jump = maxf(man_jump, q.distance_to(last[w.id][0]))
				man_turn = maxf(man_turn, absf(wrapf(w.folk.rotation.y - last[w.id][1], -PI, PI)))
			last[w.id] = [q, w.folk.rotation.y]
			for o in sp.workers:
				if o != w and q.distance_to(Vector2(o.folk.position.x, o.folk.position.z)) < close:
					close = q.distance_to(Vector2(o.folk.position.x, o.folk.position.z))
					close_at = "%s (%s) and %s (%s)" % [w.id, w.state, o.id, o.state]
			var c: float = _clear_of(q, 0.0, town, sp.circles)
			if c < solid:
				solid = c
				solid_at = "%s (%s)" % [w.id, w.state]
		var fwd: float = (sp.barrow.position - axle).dot(sp.barrow.global_basis.z)
		if sp.by_id["hauler"].state in ["push", "home"]:
			slip = maxf(slip, absf((spin - sp._spin) * sp.WHEEL_R - fwd))
			rolled += absf(fwd)
		if sp.barrow.position.distance_to(axle) > axle_jump:
			axle_jump = sp.barrow.position.distance_to(axle)
			axle_at = "%s %.2fs" % [sp.by_id["hauler"].state, sp.by_id["hauler"].t]
		axle = sp.barrow.position
		spin = sp._spin
		swung = maxf(swung, absf(sp.tilt))
		var now: String = sp.by_id["weighmaster"].state
		if now == "to_book" and was.get("w", "") == "weigh":
			weighings += 1
			level_at_write = maxf(level_at_write, absf(sp.tilt))
		was["w"] = now
	for c in cbs:
		(c[0].folk.ik["Right"] as Ep2ArmIK).modification_processed.disconnect(c[1])
	var order: Array = sp.ore.STAGES
	var full := 0
	var broken := 0
	for id in steps:
		if steps[id] == order: full += 1
		for k in range(1, (steps[id] as Array).size()):
			if order.find(steps[id][k]) != order.find(steps[id][k - 1]) + 1: broken += 1
	check("the same ore goes ground, hands, barrow, scale box, strong bin - in that order, no step skipped", full >= 2 and broken == 0, "%d pieces all the way, %d out of order" % [full, broken])
	check("no piece of ore appears or vanishes", not vanished, "%d split, %d on show, %d settled in the bin" % [sp.ore.made, sp.ore.pieces.size(), sp.ore.settled])
	check("ore, box, barrow and sledge never jump (furthest in 1/30 s)", jump < 0.30, "%.2f m, %s" % [jump, jump_at])
	check("...nor does the wheel", axle_jump < 0.09, "%.2f m, %s" % [axle_jump, axle_at])
	check("no man slides or snaps round", man_jump < 0.05 and man_turn < 0.13, "%.3f m, %.1f deg a step" % [man_jump, rad_to_deg(man_turn)])
	check("no man walks through another", close > 0.62, "closest %.2f m: %s" % [close, close_at])
	check("no man stands in the scale, a prop or a wall", solid > 0.12, "tightest %.2f m: %s" % [solid, solid_at])
	for id in gap:
		check("%s: his hands are on what he holds" % id, gap[id] < 0.12, "worst %.3f m, %s" % [gap[id], gap_at[id]])
	for w in sp.workers:
		check("%s has finger bones" % w.id, w.folk.skel.find_bone("LeftHandIndex1") >= 0 and w.folk.skel.find_bone("RightHandPinky3") >= 0)
	for id in ["breaker", "hauler", "carrier"]:
		var g: Array = grip.get(id, [[INF], [INF]])
		for v in g: v.sort()
		check("%s: his fingers stay closed round the handle" % id, _pct(g[0], 0.5) < 0.075 and _pct(g[0], 0.95) < 0.10,
			"%d readings, furthest finger %.3f m off its middle (95th %.3f)" % [g[0].size(), _pct(g[0], 0.5), _pct(g[0], 0.95)])
		check("%s: the handle runs across his palm" % id, _pct(g[1], 0.5) < 30.0 and _pct(g[1], 0.95) < 45.0, "%.0f deg (95th %.0f)" % [_pct(g[1], 0.5), _pct(g[1], 0.95)])
	for j in ["breaker:lift", "breaker:swing", "loader:pick", "loader:drop", "hauler:push", "hauler:tip", "weighmaster:weigh", "weighmaster:write", "carrier:heave", "carrier:lug", "carrier:empty"]:
		check("the work is seen: %s" % j, jobs.has(j))
	check("the beam swings under the load and is level when the weight is written", swung > 0.05 and weighings >= 1 and level_at_write < 0.02,
		"swing %.3f rad, %d weighings, %.3f rad at the book" % [swung, weighings, level_at_write])
	check("the barrow rolls and its wheel turns with the ground", rolled > 12.0 and slip < 0.05, "%.1f m, slip %.3f m a step" % [rolled, slip])


func _pct(sorted: Array, q: float) -> float:
	return sorted[int((sorted.size() - 1) * q)]


## The end joints of the four fingers against the handle's line (the furthest one), and the thumb's line against it.
func _read_grip(grip: Dictionary, w, side: String, k: Ep2ArmIK, sk: Skeleton3D) -> void:
	if not grip.has(w.id): grip[w.id] = [[], []]
	var axis: Vector3 = k.grip_axis.normalized()
	var far := 0.0
	for f in ["Index", "Middle", "Ring", "Pinky"]:
		var at: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(side + "Hand" + f + "3")).origin
		far = maxf(far, (at - k.target_world).slide(axis).length())
	var hand: Basis = (sk.global_transform.basis * sk.get_bone_global_pose(sk.find_bone(side + "Hand")).basis).orthonormalized()
	grip[w.id][0].append(far)
	grip[w.id][1].append(rad_to_deg((hand * k.palm_thumb).angle_to(axis)))


## Lil Blunt in front of the wheel: the hauler holds the load where it is until he moves.
func _test_in_the_way(town: GoldTownChamber, sp: Node) -> void:
	var w = sp.by_id["hauler"]
	for i in int(120 * HZ):
		if w.state == "push" and sp._s > 0.6: break
		sp.tick(1.0 / HZ)
	check("the hauler is on his way with a load", w.state == "push")
	for i in 90:
		town._player_pos = w.folk.global_position + w.folk.global_basis.z * 2.6
		sp.tick(1.0 / HZ)
	var held: float = sp._s
	for i in 30: sp.tick(1.0 / HZ)
	check("a barrow stops for Lil Blunt in its way", absf(sp._s - held) < 0.02, "moved %.2f m" % absf(sp._s - held))
	town._player_pos = Vector3(0.0, 0.0, 1405.0)
	for i in 60: sp.tick(1.0 / HZ)
	check("...and goes on when he has moved", sp._s > held + 0.3, "%.2f m, %s, men near: %s" % [sp._s - held, w.state,
		sp.hands.hands.filter(func(h) -> bool: return h.m.position.distance_to(w.folk.position) < 4.0).map(func(h) -> String: return "%s %s" % [h.id, SITE.xform().affine_inverse() * h.m.position])])


func _test_danger(sp: Node) -> void:
	var shot: Vector3 = SITE.xform() * Vector3(0.0, 0.0, 14.0)
	var ore_before: int = sp.ore.at_stage("barrow").size()
	sp.notify_danger(shot)
	for i in int(2.6 * HZ):
		sp.tick(1.0 / HZ)
		await get_tree().process_frame
	var facing := 1.0
	var stopped := true
	for w in sp.workers:
		stopped = stopped and w.alert_t > 0.0
		var to: Vector3 = (Vector3(shot.x - w.folk.position.x, 0.0, shot.z - w.folk.position.z)).normalized()
		facing = minf(facing, w.folk.global_basis.z.dot(to))
	check("a shot stops every worker", stopped)
	check("they all turn toward the gunfire", facing > 0.7, "worst dot %.2f" % facing)
	check("the hauler sets the barrow on its legs and lets go, load and all", sp.lift < 0.02 and sp.by_id["hauler"].folk.held() < 0.05
		and sp.ore.at_stage("barrow").size() == ore_before)
	var tray: Vector3 = sp.barrow.global_position
	for i in int(20 * HZ): sp.tick(1.0 / HZ)
	check("...and takes the same barrow on afterwards", sp.barrow.global_position.distance_to(tray) > 0.5)


## New Fixes C3 (founder 2026-11-29: "We need to be able to walk around the entire Reserve building"). Lil Blunt walks a closed loop
## 1 m off the plinth on all four sides, through the town's own collision (_collide: walls, props, people and the room's edges), and
## must reach every corner with no stuck frames. Before the fix the room's east edge (x 40) cut through the plinth (x 34.1..41.9), so
## the back of the Reserve was outside the walkable world.
func _test_walk_round(town: GoldTownChamber) -> void:
	var xf: Transform3D = SITE.reserve_xform()
	var pts: Array = _corners(xf, -SITE.RESERVE_HALF.x, SITE.RESERVE_HALF.x, -SITE.RESERVE_HALF.y, 0.4)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in pts:
		lo = Vector2(minf(lo.x, (q as Vector3).x), minf(lo.y, (q as Vector3).z))
		hi = Vector2(maxf(hi.x, (q as Vector3).x), maxf(hi.y, (q as Vector3).z))
	const OFF := 1.0
	var door: Vector3 = xf * SITE.RESERVE_INSPECT
	var loop: Array = [Vector3(lo.x - OFF, 0, lo.y - OFF), Vector3(hi.x + OFF, 0, lo.y - OFF), Vector3(hi.x + OFF, 0, hi.y + OFF),
		Vector3(lo.x - OFF, 0, hi.y + OFF), door]
	var p: Vector3 = door
	var stuck: int = 0
	var worst: float = 0.0
	var east: float = -INF
	for target in loop:
		for i in 600:
			var d: Vector3 = (target as Vector3) - p
			d.y = 0.0
			if d.length() < 0.05: break
			var want: Vector3 = p + d.normalized() * minf(0.15, d.length())
			var got: Vector3 = town._collide(want)
			if Vector2(got.x - p.x, got.z - p.z).length() < 0.02:
				stuck += 1
			p = got
			east = maxf(east, p.x)
		var miss: float = Vector2(p.x - (target as Vector3).x, p.z - (target as Vector3).z).length()
		worst = maxf(worst, miss)
		print("    walk-round leg to %s ended at %s (%.2f m off)" % [target, p, miss])
	check("C3: he walks all the way round the Reserve (every corner reached, 1 m off the plinth)", worst < 0.3, "worst %.2f m off" % worst)
	check("C3: ...with no stuck frames on the loop", stuck == 0, "%d stuck" % stuck)
	check("C3: ...and he really stood behind it (past its back wall)", east > hi.x + 0.5, "max x %.1f, back wall x %.1f" % [east, hi.x])


func _done(town: Node) -> void:
	town.free()
	print("STOCKPILE: %s" % ("ALL PASS" if failures == 0 else "%d FAIL" % failures))
	get_tree().quit(1 if failures else 0)


func _corners(xf: Transform3D, x0: float, x1: float, z0: float, z1: float) -> Array:
	return [xf * Vector3(x0, 0, z0), xf * Vector3(x1, 0, z0), xf * Vector3(x1, 0, z1), xf * Vector3(x0, 0, z1)]


func _overlaps_building(pts: Array, pad: float) -> String:
	for e in Ep2GoldTown.LAYOUT:
		var piece: String = str(e[0])
		if not Ep2GoldTown.FOOTPRINT.has(piece): continue
		var fp: Array = Ep2GoldTown.FOOTPRINT[piece]
		var inv: Transform3D = Ep2GoldTown.building_xform(e).affine_inverse()
		for p in pts:
			var l: Vector3 = inv * (p as Vector3)
			if absf(l.x) < float(fp[0]) * 0.5 + pad and l.z > -float(fp[1]) - pad and l.z < Ep2GoldTown.PORCH_DEPTH + pad:
				return piece
	return ""


func _test_placement(town: GoldTownChamber) -> void:
	var lot: Array = _corners(SITE.xform(), -8.3, 6.9, -SITE.DEPTH, 6.8)
	var res: Array = _corners(SITE.reserve_xform(), -SITE.RESERVE_HALF.x, SITE.RESERVE_HALF.x, -SITE.RESERVE_HALF.y, 0.4)
	var min_x: float = INF
	for p in lot: min_x = minf(min_x, absf((p as Vector3).x))
	check("the Stockpile's lot is off Main Street (behind the fronts)", min_x > Ep2GoldTown.STREET_HALF + 9.0, "nearest |x| %.1f" % min_x)
	check("the Stockpile's lot overlaps no building", _overlaps_building(lot, 1.5) == "", _overlaps_building(lot, 1.5))
	check("the Reserve overlaps no building", _overlaps_building(res, 1.5) == "", _overlaps_building(res, 1.5))
	var near_door: float = INF
	for e in Ep2GoldTown.LAYOUT:
		var d: Vector3 = Ep2GoldTown.door_world(str(e[0]), 1.0)
		for p in lot + res:
			near_door = minf(near_door, Vector2(d.x - p.x, d.z - p.z).length())
	check("neither stands in front of a door", near_door > 6.0, "nearest door %.1f m" % near_door)
	var near_miner: float = INF
	for m in town._miners.miners:
		var q := Vector2(m.folk.position.x, m.folk.position.z)
		for p in lot:
			near_miner = minf(near_miner, q.distance_to(Vector2(p.x, p.z)))
	check("the miners keep their lot (Stockpile 8+ m away)", near_miner > 8.0, "%.1f m" % near_miner)
	var sc: Vector3 = SITE.xform().origin
	var rc: Vector3 = SITE.reserve_xform().origin
	check("the Reserve is its own place, not attached to the Stockpile", Vector2(sc.x - rc.x, sc.z - rc.z).length() > 25.0,
		"%.1f m apart" % Vector2(sc.x - rc.x, sc.z - rc.z).length())
	# THE SIGHTLINE: from the street in the gap past Bldg_F, at eye height, the open front's middle is in plain view (no wall between)
	var eye := Vector2(6.0, 1458.0)
	var front: Vector3 = SITE.xform() * Vector3(0.0, 0.0, 0.5)
	var hit: int = 0
	var own: int = 0
	for s in town._town_col["walls"]:
		if _seg_hit(eye, Vector2(front.x, front.z), s[0], s[1]):
			if (s[0] as Vector2).x > 20.0 and (s[1] as Vector2).x > 20.0:
				own += 1                                    # the depot's own yard props are in front of its open front
			else:
				hit += 1
	check("the depot's open front is seen from the street gap past Bldg_F", hit == 0, "%d town walls across the line" % hit)
	# the Reserve sits short of the river (and so of the railway and Fort Knox's hill): it blocks nothing beyond the town
	var far_z: float = -INF
	for p in res: far_z = maxf(far_z, (p as Vector3).z)
	check("the Reserve stands short of the river", far_z < Ep2GoldTown.RIVER_Z - Ep2GoldTown.RIVER_W * 0.5 - 8.0, "front z %.1f" % far_z)
	var hill: Vector3 = Ep2GoldTown.FORT_POS + Vector3(0.0, 0.0, -6.0)
	var hill_d: float = INF
	for p in res: hill_d = minf(hill_d, Vector2(p.x - hill.x, p.z - hill.z).length())
	check("the Reserve stands short of Fort Knox's hill", hill_d > 46.0 + 20.0, "%.1f m from the hill's centre" % hill_d)


func _seg_hit(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> bool:
	return Geometry2D.segment_intersects_segment(a, b, c, d) != null


func _clear_of(p: Vector2, r: float, town: GoldTownChamber, skip: Array) -> float:
	var worst: float = INF
	for s in town._town_col["walls"]:
		var c: Vector2 = Geometry2D.get_closest_point_to_segment(p, s[0], s[1])
		worst = minf(worst, p.distance_to(c) - r)
	for pr in town._town_col["props"]:
		if pr in skip or (pr as Array).is_empty(): continue
		worst = minf(worst, p.distance_to(pr[0]) - float(pr[1]) - r)
	return worst


func _test_reserve(town: GoldTownChamber, sp: Node) -> void:
	# walk from the drop point to the Reserve's door the way Lil Blunt would (the town's own collision), past the church
	var spot: Vector3 = SITE.reserve_xform() * SITE.RESERVE_INSPECT
	var p: Vector3 = Ep2GoldTown.DROP_POINT
	var route: Array = [Vector3(2.0, 0, 1446.0), Vector3(2.0, 0, 1458.0), Vector3(6.0, 0, 1462.0), Vector3(7.0, 0, 1476.0), Vector3(14.0, 0, 1482.0), Vector3(30.0, 0, 1486.0), Vector3(31.5, 0, 1491.5), spot]
	for target in route:
		for i in 400:
			var d: Vector3 = (target as Vector3) - p
			d.y = 0.0
			if d.length() < 0.3: break
			p += d.normalized() * minf(0.15, d.length())
			p = town._collide(p)
		print("    walk leg to %s ended at %s" % [target, p])
	check("the Reserve's door is reached on foot from the drop point", Vector2(p.x - spot.x, p.z - spot.z).length() < 0.6,
		"ended %.1f m short" % Vector2(p.x - spot.x, p.z - spot.z).length())
	town._player_pos = spot
	sp._step_reserve()
	var prompt: String = town._hud._search.text if town._hud != null and town._hud._search != null else "?"
	check("at its door the placard can be read", prompt.begins_with("Read the placard"), prompt)
	var before: int = sp.inspected
	sp.inspect()
	check("reading it gives its one line", sp.inspected == before + 1 and not sp.RESERVE_LINE.contains("%") and not sp.RESERVE_LINE.contains("$"))
	town._player_pos = Vector3(0.0, 0.0, 1405.0)
	sp._step_reserve()
	check("the prompt goes when he walks away", town._hud == null or town._hud._search.text == "")


## The auction hall's clappers: an arm-IK clapper's hands land on their own sides in a hall turned like the road's (not along +z);
## a Meshy guest cheers with its own Cheer clip.
func _test_auction_clap() -> void:
	var hall := Node3D.new()
	hall.name = "HallStub"
	hall.rotation.y = 2.2                                  # ~ the road's yaw: any turn that is not a multiple of 2 PI shows the bug
	add_child(hall)
	var crowd: Node = load("res://src/episode2/extras/auction/crowd_extras.gd").new()
	hall.add_child(crowd)
	await get_tree().process_frame
	crowd.set_process(false)
	var folk_s = load("res://src/episode2/extras/folk_mpfb/mpfb_folk.gd")
	var clappers: int = 0
	var cheerers: int = 0
	var wrong: int = 0
	for e in crowd.extras:
		if e.meshy and e.on_swell == "clap":
			if e.folk.play_clip("Cheer"):
				cheerers += 1
			continue
		if e.ik.is_empty():
			continue
		clappers += 1
		e.clap = 1.0
		for k in 12:
			e.phase = k * 0.5
			crowd._clap(e)
			var d: Vector3 = (e.ik["Left"] as Ep2ArmIK).target_world - (e.ik["Right"] as Ep2ArmIK).target_world
			if d.dot(folk_s.across(e.folk)) <= 0.0:
				wrong += 1
	check("the auction's clappers clap with each hand on its own side, in a hall turned to the road (%d IK clappers, %d cheering guests)" % [clappers, cheerers],
		clappers + cheerers >= 3 and wrong == 0, "%d wrong of %d" % [wrong, clappers * 12])
	hall.free()
