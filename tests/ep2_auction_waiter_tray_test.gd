extends Node
## The auction hall's waiters carry the drinks: both who bring a tray walk their round and stand with the guests while the tray is measured
## every step - how level it is (1 = level), whether it rests on the palm, clear of their clothes and of everyone else - then the robbery
## puts the trays on the floor and a retry puts them back.
## Run: godot --headless --path . res://tests/ep2_auction_waiter_tray_test.tscn  ->  EP2_AUCTION_WAITER_TRAY: N checks, 0 FAIL
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const DT := 1.0 / 30.0
const STEPS := 900                                  # 30 s: more than one full round for each
const LEVEL := 0.98
const RIM := 0.212                                  # m, the tray's outer radius
const TALL := 0.17                                  # m, to the top of the glasses
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


## The box, in the tray's own frame, of the surfaces of `tray` dressed in the kit material `mat`.
static func part_box(tray: Node3D, mat: String) -> AABB:
	var out := AABB()
	for mi: MeshInstance3D in tray.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			if mi.mesh.surface_get_material(s) == null or mi.mesh.surface_get_material(s).resource_name != mat:
				continue
			for v: Vector3 in mi.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var p: Vector3 = tray.global_transform.orthonormalized().affine_inverse() * (mi.global_transform * v)
				out = AABB(p, Vector3.ZERO) if out == AABB() else out.expand(p)
	return out


## The body's drawn points that lie in the tray or among its glasses, for the bone poses the last frame was drawn with.
static func cloth_in_tray(folk: Ep2TownFolk, sk: Skeleton3D, poses: Array, tray: Node3D) -> int:
	var hits: int = 0
	var to_tray: Transform3D = tray.global_transform.orthonormalized().affine_inverse() * sk.global_transform
	for mi: MeshInstance3D in folk.model.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or tray.is_ancestor_of(mi):
			continue
		var binds: Array = []
		for b in mi.skin.get_bind_count():
			var bone: int = mi.skin.get_bind_bone(b)
			if bone < 0:
				bone = sk.find_bone(mi.skin.get_bind_name(b))
			binds.append(to_tray * (poses[bone] as Transform3D) * mi.skin.get_bind_pose(b))
		for s in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(s)
			var points: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var per: int = a[Mesh.ARRAY_BONES].size() / points.size()
			for i in points.size():
				var p := Vector3.ZERO
				for k in per:
					var w: float = a[Mesh.ARRAY_WEIGHTS][i * per + k]
					if w > 0.0:
						p += (binds[a[Mesh.ARRAY_BONES][i * per + k]] as Transform3D) * points[i] * w
				if p.y > 0.004 and p.y < TALL and Vector2(p.x, p.z).length() < RIM:
					hits += 1
	return hits


func _ready() -> void:
	var road: AuctionRoadChamber = ROAD.instantiate() as AuctionRoadChamber
	road.handoff = {"road_mounted": false}
	add_child(road)
	road.set_physics_process(false)
	road.bind_armory(Ep2ArmoryState.post_hideout())
	road.setup(0, [], 0)
	road._claim_done = true
	road._spooked = true
	var house: Ep2AuctionHouse = road.house()
	if house == null or not house.built:
		check("the hall is built (streamed people in the pack)", false)
		_done()
		return
	house.film_owed = true                           # the auction waits, so the round is not cut short
	house.anim_lod = false
	road._player_pos = road.from_house(Vector3(8.6, 0, 8.0))
	var rows: Array = []
	for s in house._servers:
		var f: Ep2TownFolk = s[0]
		if f.held_prop("Auc_Tray") == null:
			continue
		var sk: Skeleton3D = f.held_prop("Auc_Tray").get_parent().get_parent()
		f.anim_player().callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
		var row := {"f": f, "sk": sk, "poses": [], "walk": 1.0, "stand": 1.0, "walked": 0, "stood": 0, "palm": Vector2(INF, -INF), "off": 0.0,
			"cloth": 0, "near": INF, "who": ""}
		sk.skeleton_updated.connect(func() -> void:
			row.poses = range(sk.get_bone_count()).map(func(b: int) -> Transform3D: return sk.get_bone_global_pose(b)))
		rows.append(row)
	check("two waiters bring drinks", rows.size() == 2, str(rows.size()))
	for i in STEPS:
		road.step(DT)
		for row in rows:
			(row.f as Ep2TownFolk).anim_player().advance(DT)
		await get_tree().process_frame
		if i < 3:
			continue
		for row in rows:
			var f: Ep2TownFolk = row.f
			var tray: Node3D = f.held_prop("Auc_Tray")
			var level: float = tray.global_basis.y.normalized().y
			var gait: String = "walk" if f.is_walking() else "stand"
			row[gait] = minf(row[gait], level)
			row["walked" if f.is_walking() else "stood"] += 1
			var hand: Vector3 = tray.global_transform.orthonormalized().affine_inverse() * (tray.get_parent() as Node3D).global_position
			row.palm = Vector2(minf(row.palm.x, -hand.y), maxf(row.palm.y, -hand.y))
			row.off = maxf(row.off, Vector2(hand.x, hand.z).length())
			if i % 45 == 5:
				row.cloth = maxi(row.cloth, cloth_in_tray(f, row.sk, row.poses, tray))
			for o: Ep2TownFolk in house._folk:
				if o == null or o == f or o.dead or not o.visible or absf(o.global_position.y - f.global_position.y) > 0.6:
					continue
				var d: float = Vector2(o.global_position.x - tray.global_position.x, o.global_position.z - tray.global_position.z).length() - RIM
				if d < row.near:
					row.near = d
					row.who = "%s at %.1v, %s" % [o.model.scene_file_path.get_file(), house.to_local(o.global_position), gait]
	for i in rows.size():
		var row: Dictionary = rows[i]
		var tray: Node3D = (row.f as Ep2TownFolk).held_prop("Auc_Tray")
		check("waiter %d: the tray is level walking (least %.3f over %d steps)" % [i, row.walk, row.walked], row.walked > 60 and row.walk > LEVEL)
		check("waiter %d: the tray is level standing (least %.3f over %d steps)" % [i, row.stand, row.stood], row.stood > 60 and row.stand > LEVEL)
		check("waiter %d: it rests on the hand (wrist %.3f to %.3f m under it, %.3f m from its middle)" % [i, row.palm.x, row.palm.y, row.off],
			row.palm.x > 0.01 and row.palm.y < 0.05 and row.off < 0.12)
		check("waiter %d: no clothes or skin in the tray (%d points)" % [i, row.cloth], row.cloth == 0)
		check("waiter %d: the tray's rim keeps off everyone (nearest %.2f m from the middle of %s)" % [i, row.near, row.who], row.near > 0.16)
		var tin: AABB = part_box(tray, "Tin")
		var glass: AABB = part_box(tray, "ClearGlass")
		var drink: AABB = part_box(tray, "Whiskey")
		check("waiter %d: plate and rim are one flat tray (%.3f m tall, %.3f m wide)" % [i, tin.size.y, tin.size.x], tin.size.y < 0.04 and tin.size.x > 0.4)
		check("waiter %d: the glasses stand on the plate with the drink inside them" % i, absf(glass.position.y - 0.015) < 0.003
			and drink.position.y > glass.position.y and drink.end.y < glass.end.y and drink.size.y < 0.03, "%s %s" % [glass, drink])
	# the robbery and a retry
	var held: Array = rows.map(func(r: Dictionary) -> Transform3D: return (r.f as Ep2TownFolk).held_prop("Auc_Tray").transform)
	house._panic()
	var flat: bool = house._trays.size() == 2
	for t in house._trays:
		var tray: Node3D = t[0]
		flat = flat and tray.global_basis.y.normalized().y > LEVEL and house.to_local(tray.global_position).y < 0.2
	check("the robbery: both trays lie flat on the floor", flat, str(house._trays.size()))
	for i in 30:
		await get_tree().process_frame
		for row in rows:
			var hand: Node = (row.sk as Skeleton3D).get_node_or_null("TrayHand")
			if hand != null: hand.call("step", DT)
	check("the robbery: the empty hands come down", rows.all(func(r: Dictionary) -> bool:
		var hand: Node = (r.sk as Skeleton3D).get_node_or_null("TrayHand")
		return hand != null and float(hand.get("amount")) < 0.01))
	house.reset()
	for i in 30:
		await get_tree().process_frame
		for row in rows:
			var hand: Node = (row.sk as Skeleton3D).get_node_or_null("TrayHand")
			if hand != null: hand.call("step", DT)
	var back: bool = true
	for i in rows.size():
		var tray: Node3D = (rows[i].f as Ep2TownFolk).held_prop("Auc_Tray")
		back = back and tray != null and tray.transform.is_equal_approx(held[i]) and tray.global_basis.y.normalized().y > LEVEL
	check("a retry: both trays are back on the hands, level", back)
	road.queue_free()
	_done()


func _done() -> void:
	print("EP2_AUCTION_WAITER_TRAY: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
