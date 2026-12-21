extends Node
## Founder prompt STOCKPILE_RESERVE_PROMPT 2026-11-21: the town Stockpile (open depot, workers, wheelbarrows) in the east back lot and
## the Reserve under Fort Knox's hill. Checks, in the real town chamber, what a player would see and bump into: both are drawn off
## Main Street, clear of every building, door and the back-lot miners (who are all still there); the depot's open front is seen from
## the street; every worker stands clear of walls and props; the wheelbarrow loop never touches a wall, a prop or a worker; the barrows
## roll (wheel turning, hands on the grips), load at the ore pile and tip in the yard, stop for Lil Blunt, and gunfire stops everyone;
## the Reserve is its own place, reachable on foot from the drop point, walkable all the way round (C3), its door reads one line, and
## it blocks nothing on the way to
## the river, the railway and Fort Knox's hill.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const FOLK := preload("res://src/episode2/extras/folk_mpfb/mpfb_folk.gd")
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
	var receipt: Node = sp.find_child("ReceivingTray", true, false)
	check("a marked receiving tray replaces the disconnected decorative heap", receipt != null and sp.receiving.get_parent() == receipt
		and sp.find_child("NuggetHeap", true, false) == null)
	var deliveries: Dictionary = {}
	for w in sp.workers:
		if w.load_node != null:
			for batch in w.load_node.get_children():
				deliveries[batch.get_meta("ore_batch")] = ["cart"]
	var jumps: Dictionary = {}
	sp.flow.handoff.connect(func(id: int, stage: String, distance: float) -> void:
		if not deliveries.has(id): deliveries[id] = []
		(deliveries[id] as Array).append(stage)
		jumps[stage] = maxf(jumps.get(stage, 0.), distance))
	sp.set_process(false)                                   # the test steps it, at a fixed 30 fps
	_test_wardrobe_and_clip_seams(sp)
	_test_placement(town)
	_test_clearances(town, sp)
	await _test_barrows(town, sp)
	await _test_work_contact(sp)
	_test_ore_flow(sp, deliveries, jumps)
	await _test_danger(sp)
	_test_reserve(town, sp)
	_test_walk_round(town)
	await _test_auction_clap()
	_done(town)


## These are not variants of the modern suits: each role has the appropriate
## layered silhouette, and all five must still animate on the shared rig.
func _test_wardrobe_and_clip_seams(sp: Node) -> void:
	for w in sp.workers:
		var model: Node3D = w.folk.model
		var hat: Node = model.find_child("Frontier_*_hat", true, false)
		var layer: String = "Collarless_waistcoat*" if w.id == "sp_weigher" else ("Split_work_apron*" if w.id == "sp_fire" else "Buttoned_suspenders*")
		check("%s has frontier workwear by role" % w.id, hat != null and model.find_child(layer, true, false) != null
			and model.find_child("Dusty_leather_work_boots*", true, false) != null and model.find_child("Neckerchief_fold*", true, false) != null)
		var ap: AnimationPlayer = w.folk.anim_player()
		var clip: String = w.folk.walk_clip if w.barrow != null else w.clip
		var anim: Animation = ap.get_animation(clip)
		if anim == null:
			check("%s has its own continuous work loop" % w.id, false)
			continue
		var worst: float = 0.0
		for track in anim.get_track_count():
			var last: int = anim.track_get_key_count(track) - 1
			if last <= 0:
				continue
			if anim.track_get_type(track) == Animation.TYPE_ROTATION_3D:
				var start: Quaternion = anim.track_get_key_value(track, 0)
				worst = maxf(worst, start.angle_to(anim.track_get_key_value(track, last)))
			elif anim.track_get_type(track) == Animation.TYPE_POSITION_3D:
				var start: Vector3 = anim.track_get_key_value(track, 0)
				worst = maxf(worst, start.distance_to(anim.track_get_key_value(track, last)))
		check("%s: animated loop returns to its exact start pose" % w.id, worst < .002 and anim.loop_mode == Animation.LOOP_LINEAR
			and (w.barrow == null or clip == "GroundedWalk"), "%.4f seam" % worst)


## Sample the real SkeletonModifier result; get_bone_global_pose outside it
## returns the FK animation and can't tell whether a tool meets the hands.
func _test_work_contact(sp: Node) -> void:
	var readings: Dictionary = {}
	var callbacks: Array = []
	for w in sp.workers:
		if w.barrow != null or w.ik.size() != 2:
			continue
		var data := {"gap": 0.0, "swept": 0.0, "axis": 0.0, "last": Transform3D.IDENTITY, "frames": 0}
		readings[w.id] = data
		var cb := func() -> void:
			if w.work_weight < .999:
				data.last = Transform3D.IDENTITY
				return
			for key in w.ik:
				var ik: Ep2ArmIK = w.ik[key]
				if not ik.reaching:
					continue
				var hand: int = w.hand_l if key == "Left" else w.hand_r
				var palm: Vector3 = w.skel.global_transform * w.skel.get_bone_global_pose(hand) * ik.palm_local
				var miss: float = palm.distance_to(ik.target_world)
				if miss > data.gap:
					data.gap = miss
					data.side = key
					data.phase = w.phase
					data.shortfall = ik.shortfall
			if w.tool != null and data.last != Transform3D.IDENTITY:
				var now: Transform3D = w.tool.global_transform
				var last: Transform3D = data.last
				data.axis = maxf(data.axis, rad_to_deg(now.basis.y.angle_to(last.basis.y)))
				data.swept = maxf(data.swept, now.origin.distance_to(last.origin))
			if w.tool != null:
				data.last = w.tool.global_transform
			data.frames += 1
		(w.ik["Right"] as Ep2ArmIK).modification_processed.connect(cb)
		callbacks.append([w, cb])
	var poses: Array = []
	for pair in callbacks:
		var ap: AnimationPlayer = pair[0].folk.anim_player()
		poses.append([ap, ap.callback_mode_process])
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# Supply one real batch when the cart is still coming around the lane,
	# then sample the whole physical handoff instead of counting idle frames.
	if sp.flow.waiting("receiving") == 0 and sp.flow.can_receive():
		sp.flow.seed(sp.receiving)
	for tick in 1020:
		for pair in poses:
			(pair[0] as AnimationPlayer).advance(1.0 / 60.0)
		sp._process(1.0 / 60.0)
		await get_tree().process_frame
	for pair in poses:
		(pair[0] as AnimationPlayer).callback_mode_process = pair[1]
	for pair in callbacks:
		var w = pair[0]
		(w.ik["Right"] as Ep2ArmIK).modification_processed.disconnect(pair[1])
		var d: Dictionary = readings[w.id]
		check("%s: unbroken smooth work over a full loop" % w.id,
			d.frames > 260 and d.axis < 4.0 and d.swept < .06, "%d frames; max %.1f° and %.1f cm per step" % [d.frames, d.axis, d.swept * 100.])
		check("%s: reaches the work/tool with no big gap" % w.id, d.gap < .095, "max %.1f cm (%s, phase %.2f, %.1f cm short)" % [d.gap * 100., d.get("side", ""), d.get("phase", 0.), d.get("shortfall", 0.) * 100.])


func _test_ore_flow(sp: Node, deliveries: Dictionary, jumps: Dictionary) -> void:
	var full: int = 0
	var repeated: int = 0
	var order: Array = sp.flow.STAGES
	for id in deliveries:
		var steps: Array = deliveries[id]
		if steps == order:
			full += 1
		for i in range(1, steps.size()):
			if order.find(steps[i]) != order.find(steps[i-1]) + 1:
				repeated += 1
	check("the SAME ore batch arrives by cart and goes through tray, shovel, pan and storage", full >= 1 and repeated == 0,
		"%d full cart batches; %d repeated or skipped steps" % [full, repeated])
	check("visible ore takes short, local handoffs", jumps.get("receiving", 9.) < .95 and jumps.get("blade", 9.) < .70
		and jumps.get("pan", 9.) < 1.32 and jumps.get("stored", 9.) < .52, str(jumps))
	check("the storage box visibly contains weighed ore", sp.storage.get_child_count() > 0 and sp.flow.stored >= 1, str(sp.flow.totals))
	check("no ore batch vanishes or duplicates between stations", sp.flow.accounted_for())
	var scale: Node = sp.scale_beam
	check("the balance and its load are physical props, not a UI prompt", scale is Node3D and scale.get_child_count() >= 4)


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


func _test_clearances(town: GoldTownChamber, sp: Node) -> void:
	var moving: Array = []
	for w in sp.workers:
		moving.append(w.circle)
		if not w.barrow_circle.is_empty(): moving.append(w.barrow_circle)
	for w in sp.workers:
		if w.barrow != null: continue
		var p := Vector2(w.folk.position.x, w.folk.position.z)
		check("%s stands clear of walls and props" % w.id, _clear_of(p, 0.38, town, moving + [w.circle]) > -0.02,
			"%.2f m" % _clear_of(p, 0.38, town, moving + [w.circle]))
	# the loop: the pusher (0.42) and his barrow (0.5, 1.8 m ahead) - every 25 cm of it
	var pts: PackedVector3Array = sp.loop_points()
	var worst: float = INF
	var at: Vector2 = Vector2.ZERO
	var stations: Array = []
	for w in sp.workers:
		if w.barrow == null: stations.append(w.circle)
	var static_moving: Array = []
	for m in moving:
		if not (m in stations): static_moving.append(m)
	var n: int = int(sp._loop_len / 0.25)
	for i in n:
		var q: Vector3 = sp._at(float(i) * 0.25)
		var c: float = _clear_of(Vector2(q.x, q.z), 0.5, town, static_moving)
		if c < worst:
			worst = c
			at = Vector2(q.x, q.z)
	check("the wheelbarrow loop touches no wall, prop or worker", worst > 0.0, "tightest %.2f m at (%.1f, %.1f)" % [worst, at.x, at.y])


func _test_barrows(town: GoldTownChamber, sp: Node) -> void:
	town._player_pos = Vector3(0.0, 0.0, 1405.0)
	var w = null
	for o in sp.workers:
		if o.barrow != null:
			w = o
			break
	check("a wheelbarrow is pushed", w != null)
	if w == null: return
	var start: Vector3 = w.barrow.position
	var spin0: float = w.spin
	var rolled: float = 0.0
	var last: Vector3 = start
	var saw_loaded: bool = false
	var saw_empty: bool = false
	var max_tip: float = 0.0
	var moving_turn: float = 0.0
	var prior_yaw: float = w.folk.rotation.y
	var prior_spin: float = w.spin
	var prior_s: float = w.s
	var roll_error: float = 0.0
	var grip_gap: float = 0.0
	var sk: Skeleton3D = w.skel
	var gaps: Array = []
	var fold := {}                                          # per pusher: min forearm gap, max midline cross, frames, wrong-side frames
	var probe := func() -> void:
		if w.hold <= 0.0 and w.alert_t <= 0.0 and (w.ik["Right"] as Ep2ArmIK).influence > 0.95:
			var r: Vector3 = (sk.global_transform * sk.get_bone_global_pose(w.hand_r)).origin
			gaps.append(r.distance_to((sp._grips_by_side(w)["Right"] as Node3D).global_position))
			if gaps.size() == 20:
				var sh: Vector3 = (sk.global_transform * sk.get_bone_global_pose(FOLK_RA(w))).origin
				print("    DBG feet %s hand %s shoulder %s grip %s axle %s skel_scale %s" % [w.folk.global_position, r, sh, (w.grips[1] as Node3D).global_position, w.barrow.global_position, sk.global_transform.basis.get_scale()])
	(w.ik["Right"] as Ep2ArmIK).modification_processed.connect(probe)
	var folds: Array = []                                   # [worker, Callable] for both pushers (arm-fold pin, 2026-11-25)
	for o in sp.workers:
		if o.barrow != null and o.ik.size() == 2:
			fold[o.id] = {"ff": INF, "cross": 0.0, "frames": 0, "wrong": 0, "reaching": 0}
			var cb := func() -> void: _arm_fold(o, sp, fold[o.id])
			(o.ik["Right"] as Ep2ArmIK).modification_processed.connect(cb)
			folds.append([o, cb])
	for i in 1200:
		sp._process(1.0 / 30.0)
		await get_tree().process_frame
		if w.hold > 0.0 and w.unloading:
			max_tip = maxf(max_tip, w.lift - sp._lift_for(w))
		moving_turn = maxf(moving_turn, absf(rad_to_deg(wrapf(w.folk.rotation.y - prior_yaw, -PI, PI))))
		var ground_step: float = fposmod(w.s - prior_s, sp._loop_len)
		roll_error = maxf(roll_error, absf((prior_spin - w.spin) * sp.WHEEL_R - ground_step))
		prior_s = w.s
		prior_spin = w.spin
		prior_yaw = w.folk.rotation.y
		rolled += w.barrow.position.distance_to(last)
		last = w.barrow.position
		saw_loaded = saw_loaded or w.load_node.visible
		saw_empty = saw_empty or not w.load_node.visible
	(w.ik["Right"] as Ep2ArmIK).modification_processed.disconnect(probe)
	for r in folds:
		(r[0].ik["Right"] as Ep2ArmIK).modification_processed.disconnect(r[1])
	# THE ARM FOLD (founder 2026-11-25): each hand took the grip named for the other side, the forearms crossed over his belly
	# (before: hands 7 cm apart, a forearm 9 cm through the other, 393 of 451 frames). Every frame of the 40 s loop, both pushers:
	for id in fold:
		var f: Dictionary = fold[id]
		check("%s: each hand reaches for the grip on its own side, every frame he holds the barrow (%d frames)" % [id, f["reaching"]],
			f["reaching"] > 300 and f["wrong"] == 0, "%d wrong" % f["wrong"])
		check("%s: no arm through arm - forearms (elbow to 70%% of the wrist) always > 4 cm apart (min %.3f m)" % [id, f["ff"]], f["ff"] > 0.04)
		check("%s: no hand crosses his midline by more than 6 cm (max %.3f m)" % [id, f["cross"]], f["cross"] < 0.06)
	gaps.sort()
	grip_gap = gaps[gaps.size() / 2] if not gaps.is_empty() else 9.0
	check("it rolls along its loop", rolled > 16.0, "%.1f m in 40 s" % rolled)
	check("the wheel turns with the distance", absf(w.spin - spin0) > 20.0, "%.1f rad" % absf(w.spin - spin0))
	check("it is loaded at the ore pile and tips its ore in the yard", saw_loaded and saw_empty and max_tip > .08, "peak tip +%.1f°" % rad_to_deg(max_tip))
	check("the wheel stops turning whenever the cart stops", roll_error < .001, "max step error %.4f m" % roll_error)
	check("the worker eases through the yard turns", moving_turn <= 5.6, "max %.1f° / 30 Hz step" % moving_turn)
	check("his right hand is on the grip", grip_gap < 0.12, "%.2f m (IK shortfall %.2f)" % [grip_gap, (w.ik["Right"] as Ep2ArmIK).shortfall])
	# Lil Blunt steps in front of the wheel: the barrow stops
	var s_before: float = w.s
	w.hold = 0.0
	town._player_pos = sp._at(w.s + 2.7)
	for i in 30:
		sp._process(1.0 / 30.0)
	check("a barrow stops for Lil Blunt in its way", absf(w.s - s_before) < 0.05, "moved %.2f m" % absf(w.s - s_before))
	town._player_pos = Vector3(0.0, 0.0, 1405.0)


## One frame of a pusher's arms AFTER his arm IK ran (the Right solver is added last, so both have run).
func _arm_fold(o, sp: Node, f: Dictionary) -> void:
	var sk: Skeleton3D = o.skel
	var folk_s = load("res://src/episode2/extras/folk_mpfb/mpfb_folk.gd")
	var P := func(part: String) -> Vector3: return (sk.global_transform * sk.get_bone_global_pose(folk_s.bone(o.folk, part))).origin
	var sl: Vector3 = P.call("LeftArm")
	var sr: Vector3 = P.call("RightArm")
	var el: Vector3 = P.call("LeftForeArm")
	var er: Vector3 = P.call("RightForeArm")
	var hl: Vector3 = P.call("LeftHand")
	var hr: Vector3 = P.call("RightHand")
	var c: PackedVector3Array = Geometry3D.get_closest_points_between_segments(el, el.lerp(hl, 0.7), er, er.lerp(hr, 0.7))
	f["ff"] = minf(f["ff"], c[0].distance_to(c[1]) - 0.09)
	var across: Vector3 = folk_s.across(o.folk)
	var mid: Vector3 = (sl + sr) * 0.5
	f["cross"] = maxf(f["cross"], maxf(-(hl - mid).dot(across), (hr - mid).dot(across)))
	f["frames"] += 1
	if (o.ik["Left"] as Ep2ArmIK).reaching:
		f["reaching"] += 1
		var tl: Vector3 = (o.ik["Left"] as Ep2ArmIK).target_world
		var tr: Vector3 = (o.ik["Right"] as Ep2ArmIK).target_world
		if (tl - tr).dot(across) <= 0.0:
			f["wrong"] += 1


func FOLK_RA(w) -> int:
	return load("res://src/episode2/extras/folk_mpfb/mpfb_folk.gd").bone(w.folk, "RightArm")


func _test_danger(sp: Node) -> void:
	var shot: Vector3 = SITE.xform() * Vector3(0.0, 0.0, 12.0)
	sp.notify_danger(shot)
	for i in 42:
		sp._process(1.0 / 30.0)
		await get_tree().process_frame
	var all_stopped: bool = true
	var facing: float = 1.0
	for w in sp.workers:
		all_stopped = all_stopped and w.alert_t > 0.0
		var to_shot: Vector3 = Vector3(shot.x - w.folk.position.x, 0.0, shot.z - w.folk.position.z).normalized()
		facing = minf(facing, Vector3(sin(w.folk.rotation.y), 0.0, cos(w.folk.rotation.y)).dot(to_shot))
		if w.barrow != null:
			for side in w.ik:
				check("%s lets go of the barrow on a shot" % w.id, (w.ik[side] as Ep2ArmIK).influence < 0.1)
	check("a shot stops every worker", all_stopped)
	check("they all turn toward the gunfire", facing > 0.7, "worst dot %.2f" % facing)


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
