extends Node
## Inferno's walk to the saloon bar stays on the boards and clear of people and horses, the drinkers leave his place free, and
## Rich and Utah hold their heads level.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const DT := 1.0 / 30.0
const FOLK := "res://src/episode2/extras/folk/"
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	_fail += int(not ok)
	print("[PASS] " if ok else "[FAIL] ", what)


func _ready() -> void:
	GameManager.reset_session()
	GameManager.personal_armory = {}
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	var bull: Ep2Actor = c.get_bull()
	bull.visible = true
	bull.position = Ep2GoldTown.door_world("Bldg_Armory", 6.0)
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Saloon", GoldTownChamber.BAR_SPOT)
	c._show_active = false
	c._advance_to(GoldTownChamber.Beat.DRINKS)
	var sole: float = 0.0
	var sole_at := Vector3.ZERO
	var folk_gap: float = INF
	var folk_who: String = ""
	var horse_gap: float = INF
	var bar_frames: int = 0
	for i in int(150.0 / DT):
		c.step(DT)
		c._tick_bull_route()
		await get_tree().process_frame
		var p: Vector3 = bull.position
		if i % 3 != 0 or i < 30:
			continue
		var sk: Skeleton3D = bull.skeleton
		var low: float = INF
		for foot in ["LeftToeBase", "RightToeBase"]:
			var b: int = sk.find_bone(foot)
			if b >= 0:
				low = minf(low, (sk.global_transform * sk.get_bone_global_pose(b)).origin.y)
		var under: float = Ep2GoldTown.ground_y(p) - (p.y if low == INF else low - 0.05)
		if under > sole:
			sole = under
			sole_at = Ep2GoldTown.world_to_local("Bldg_Saloon", p)
		for q in c._people.people:
			if q.folk == null or not q.folk.visible or absf(q.folk.position.y - p.y) > 1.5:
				continue
			var d: float = Vector2(q.folk.position.x - p.x, q.folk.position.z - p.z).length()
			if d < folk_gap:
				folk_gap = d
				folk_who = "%s at saloon %s" % [q.id, str(Ep2GoldTown.world_to_local("Bldg_Saloon", q.folk.position).snapped(Vector3.ONE * 0.1))]
		for h in c.find_children("Horse*", "Node3D", true, false):
			if h.name == "HorseRoaming" or not (h as Node3D).is_visible_in_tree() or not h.get_parent() is Ep2TownLife:
				continue
			# a horse is a body from rump to nose along its own +x
			var at := Vector2((h as Node3D).global_position.x, (h as Node3D).global_position.z)
			var ax: Vector3 = (h as Node3D).global_basis.x
			var along := Vector2(ax.x, ax.z).normalized() * 1.1
			var near: Vector2 = Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), at - along, at + along)
			horse_gap = minf(horse_gap, near.distance_to(Vector2(p.x, p.z)))
		if c._bull_task == "at_bar":
			bar_frames += 1
			if bar_frames > 300:
				break
	var tag: String = "worst %.2f m under, at saloon %s" % [sole, str(sole_at.snapped(Vector3.ONE * 0.1))]
	_check(c._bull_task == "at_bar", "Inferno reaches the bar (%s)" % c._bull_task)
	_check(sole <= 0.12, "his soles stay on the boards, " + tag)
	_check(folk_gap >= 0.6, "he walks through nobody (closest %.2f m, %s)" % [folk_gap, folk_who])
	_check(horse_gap >= 0.5, "he walks through no horse (closest %.2f m)" % horse_gap)
	var near: float = INF
	for bx in Ep2GoldTown.BAR_SPOTS:
		near = minf(near, minf(absf(float(bx) - GoldTownChamber.BAR_SPOT.x), absf(float(bx) - 1.3)))
	_check(near >= 1.0, "no drinker's place is within a metre of Lil Blunt's or Inferno's (nearest %.2f m)" % near)
	c.free()
	await _heads()
	print("EP2_FIXES_1230: ", "ALL PASS" if _fail == 0 else "%d FAIL" % _fail)
	get_tree().quit(1 if _fail > 0 else 0)


func _heads() -> void:
	for model in ["rich_armory2", "utah_armory2"]:
		var man := Ep2TownFolk.new()
		add_child(man)
		man.setup(FOLK + model + ".glb", 1.8)
		var sk: Skeleton3D = man.find_children("*", "Skeleton3D", true, false)[0]
		var head: int = -1
		for b in sk.get_bone_count():
			if sk.get_bone_name(b).ends_with("Head"):
				head = b
		var chest: int = sk.get_bone_parent(sk.get_bone_parent(head))
		var worst: Array = [0.0]
		var grab := func() -> void:
			var off := func(b: int) -> Basis:
				return sk.get_bone_global_pose(b).basis.orthonormalized() * sk.get_bone_global_rest(b).basis.orthonormalized().inverse()
			var rel: Basis = (off.call(chest) as Basis).inverse() * (off.call(head) as Basis)
			worst[0] = maxf(worst[0], absf(rel.orthonormalized().get_euler().z))
		sk.skeleton_updated.connect(grab)
		for i in 180:
			await get_tree().process_frame
		_check(worst[0] <= 0.12, "%s: head never tips more than %.0f deg to one side" % [model, rad_to_deg(worst[0])])
		man.free()
