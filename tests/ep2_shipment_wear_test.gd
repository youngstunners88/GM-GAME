extends Node
## The Shipment on day 88: its GM flag streams the way the wind blows, every bear that takes hold leaves one more set of claw marks and a
## worse flag, and Rich and Utah take it by bending to it, walk round it, keep their boots planted and get it through the warehouse door.
## Run with --fixed-fps 30: the poses measured are the drawn ones.
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const DOOR_X := -7.8                       # the warehouse front, from DOCK_DECK
const DOOR_Z := Vector2(1.3, 3.68)
const LINTEL := 2.9
const STEP := 1.0 / 30.0
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	await _test_bears_mark_it()
	await _test_dock()
	print("EP2_SHIPMENT_WEAR: %s" % ("ALL PASS" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(0 if failures == 0 else 1)


func _room() -> RiverCoverChamber:
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.mark_day88_outflow_started()
	st.purchase_sniper("btc")
	st.purchase_sniper_ammo(10, "btc")
	var c: RiverCoverChamber = RIVER.instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.debug_no_ranged = true
	c.bind_armory(st)
	c.setup(0, [], 0)
	await get_tree().process_frame
	return c


func _stand(c: RiverCoverChamber, at: Vector3) -> void:
	c._player_pos = at
	c._ground_y = at.y


func _flag_grabs(w: Ep2ShipmentWear) -> float:
	return float((w.flag().material_override as ShaderMaterial).get_shader_parameter("grabs"))


func _test_bears_mark_it() -> void:
	var c: RiverCoverChamber = await _room()
	var w: Ep2ShipmentWear = c.shipment_wear()
	check("a new Shipment has no claw marks and a whole flag", w.grabs == 0 and w.marks().is_empty() and _flag_grabs(w) == 0.0)
	_stand(c, RiverCoverChamber.MARKER + Vector3(0, 0, 1.0))
	for i in 6: c.step(STEP)
	_stand(c, RiverCoverChamber.OVERLOOKS[0])
	var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
	var d: Vector3 = c.river_point(c.river_s_of(RiverCoverChamber.LAUNCH_POINT)) - eye
	c._look_yaw = atan2(d.x, d.z)
	c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	var boarded: int = 0
	var most: int = 0
	var steady: bool = true
	var was: Dictionary = {}
	var downwind_worst: float = 1.0
	var t: float = 0.0
	while t < 60.0 and c.get_losses() == 0:
		c._health = 3
		c.step(STEP)
		t += STEP
		if c.get_losses() > 0:
			break
		for b in c.get_bears():
			var on: bool = str(b["state"]) == "board"
			if on and not bool(was.get(b["actor"], false)):
				boarded += 1
			was[b["actor"]] = on
		most = maxi(most, w.grabs)
		steady = steady and w.grabs == boarded and w.marks().size() == mini(boarded, Ep2ShipmentWear.MOST_MARKS) and _flag_grabs(w) == float(boarded)
		if t > 6.0:
			var air: Vector3 = Ep2ShipmentWear.WIND.normalized()
			downwind_worst = minf(downwind_worst, w.fly().dot(air))
	check("each bear that takes hold leaves one more set of marks and one more grab on the flag", most > 0 and steady, "%d grabs" % most)
	check("...the cloth streams with the wind all the while, never into it", downwind_worst > 0.5, "worst %.2f" % downwind_worst)
	check("...and a gate played again gives back the Shipment he had when it opened", c.get_losses() > 0 and w.grabs == 0 and w.marks().is_empty()
		and _flag_grabs(w) == 0.0, "%d losses, %d grabs" % [c.get_losses(), w.grabs])
	c.queue_free()
	await get_tree().process_frame


func _test_dock() -> void:
	var c: RiverCoverChamber = await _room()
	c._crate_s = c.river_s_of(RiverCoverChamber.DOCK_POINT) - 6.0
	c._gate = 2
	_stand(c, RiverCoverChamber.OVERLOOKS[2])
	c._rich_to_dock()
	for i in 3:
		c.note_grab(RiverCoverChamber.HOLDS[i])
	var men: Array = []
	for folk in [c.get_rich(), c._utah]:
		var sk: Skeleton3D = Ep2SpatialFit.skeleton_of((folk as Ep2TownFolk).model)
		men.append({"folk": folk, "sk": sk, "tap": Ep2SpatialFit.attach_tap((folk as Ep2TownFolk).model), "hips": SOLVE._find(sk, "Hips"),
			"toes": [SOLVE._find(sk, "LeftToeBase"), SOLVE._find(sk, "RightToeBase")], "was": [], "slip": 0.0, "steps": 0, "stand": 0.0, "low": 9.0, "in_crate": 9.0})
	var jamb: float = 9.0
	var lintel: float = 9.0
	var floor_gap: float = 9.0
	var docked := false
	var t: float = 0.0
	while t < 70.0 and c.get_beat_name() != "DONE":
		c.step(STEP)
		await get_tree().process_frame
		t += STEP
		if not docked and t >= 6.0:
			c._advance_to(RiverCoverChamber.Beat.DOCK)
			c._dock_t = 0.0
			c._utah_arrives()
			docked = true
		var crate: Node3D = c.get_crate()
		for m in men:
			var folk: Ep2TownFolk = m["folk"]
			if not folk.visible or (m["tap"] as Ep2SpatialTap).captures <= 0:
				continue
			var hips: float = (m["tap"] as Ep2SpatialTap).world(m["hips"]).origin.y - folk.floor_y()
			if c.rich_state() == "watch": m["stand"] = maxf(m["stand"], hips)
			if c.rich_state() == "lift" and c._carry_lift <= 0.05: m["low"] = minf(m["low"], hips)
			if c.hoist_state() == "done":
				var at: Vector3 = crate.to_local(folk.global_position)
				var half: Vector3 = c._crate_half
				m["in_crate"] = minf(m["in_crate"], maxf(absf(at.x) - half.x, absf(at.z) - half.z))
			var toes: Array = []
			for k in 2: toes.append((m["tap"] as Ep2SpatialTap).world(int(m["toes"][k])).origin)
			if folk.is_walking() and not (m["was"] as Array).is_empty() and absf(folk.rotation.y - float(m.get("yaw", 0.0))) < 0.002:
				# the lower foot is the one he stands on: it stays where it is on the boards
				var low: int = 0 if toes[0].y < toes[1].y else 1
				var go: Vector3 = toes[low] - (m["was"] as Array)[low]
				m["slip"] += Vector2(go.x, go.z).length()
				m["steps"] += 1
			m["was"] = toes
			m["yaw"] = folk.rotation.y
		if c.rich_state() == "carry":
			for x in [-1.0, 1.0]:
				for z in [-1.0, 1.0]:
					var corner: Vector3 = crate.to_global(Vector3(c._crate_half.x * x, 0.0, c._crate_half.z * z))
					var from_deck: Vector3 = corner - RiverCoverChamber.DOCK_DECK
					floor_gap = minf(floor_gap, corner.y - c._dock_floor(corner))
					if absf(from_deck.x - DOOR_X) < 0.25:
						jamb = minf(jamb, minf(from_deck.z - DOOR_Z.x, DOOR_Z.y - from_deck.z))
			var top: Vector3 = crate.to_global(Vector3(Ep2ShipmentWear.STAFF_AT.x, Ep2ShipmentWear.STAFF_TOP, Ep2ShipmentWear.STAFF_AT.y)) - RiverCoverChamber.DOCK_DECK
			if absf(top.x - DOOR_X) < 0.25: lintel = minf(lintel, LINTEL - top.y)
	for k in 2:
		var m: Dictionary = men[k]
		var who: String = ["Rich", "Utah"][k]
		check("%s bends his knees to the bars before it leaves the boards" % who, float(m["stand"]) - float(m["low"]) >= 0.10, "hips %.2f -> %.2f m" % [m["stand"], m["low"]])
		check("...never walks through the Shipment", float(m["in_crate"]) > 0.15, "nearest %.2f m from its side" % m["in_crate"])
		var slip: float = float(m["slip"]) / maxf(1.0, float(m["steps"])) / STEP
		check("...and the boot he stands on stays put as he walks", int(m["steps"]) > 200 and slip < 0.25, "%.2f m/s over %d frames" % [slip, m["steps"]])
	check("the Shipment clears both door posts", jamb < 9.0 and jamb > 0.05, "%.2f m" % jamb)
	check("...its flagstaff clears the lintel", lintel < 9.0 and lintel > 0.03, "%.2f m" % lintel)
	check("...and it is off the boards the whole way", floor_gap > 0.05, "%.2f m" % floor_gap)
	check("it stands on the warehouse floor when they let go, still wearing the marks the river gave it", c.get_crate().visible and c.crate_collected()
		and absf(c.get_crate().position.y - c._dock_floor(c.get_crate().position)) < 0.05 and c.shipment_wear().grabs == 3)
	c.queue_free()
	await get_tree().process_frame
