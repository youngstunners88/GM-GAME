extends Node
## The Shipment on day 88: its GM flag streams the way the wind blows, every bear that takes hold leaves one more set of claw marks and a
## worse flag, and Rich and Utah take it by bending to it, walk round it, keep their boots planted and get it through the warehouse door.
## The dock scene begins with bears of the endless wave alive, one in every state a river bear can be in: not one follows the Shipment onto
## the dock; each lets go, makes for the wood and is gone only behind the trees.
## Run with --fixed-fps 30: the poses measured are the drawn ones.
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const DOOR_X := -7.8                       # the warehouse front, from DOCK_DECK
const DOOR_Z := Vector2(1.3, 3.68)
const LINTEL := 2.9
const STEP := 1.0 / 30.0
const DECK := AABB(Vector3(-20.0, -3.0, 258.0), Vector3(13.2, 6.0, 8.0))      # the boards, over and under
const TOP_MPS := 9.5
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	await _test_bears_mark_it()
	await _test_dock()
	await _test_ashore_waits()
	await _test_raft()
	await _test_they_leave()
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


## The last gate with its own wave down and the Shipment coming in to the dock, still on the run.
func _last_gate() -> RiverCoverChamber:
	var c: RiverCoverChamber = await _room()
	c._gate = 2
	c._player_pos = RiverCoverChamber.OVERLOOKS[2]
	c._ground_y = c._player_pos.y
	c._crate_s = c.river_s_of(RiverCoverChamber.DOCK_POINT)
	c._advance_to(RiverCoverChamber.Beat.RUN)
	c._rich_to_dock()
	return c


## One of the endless wave's bears, `up` metres up the river from the Shipment.
func _bear(c: RiverCoverChamber, label: String, side: float, up: float, archer: bool = false) -> Dictionary:
	var b: Dictionary = c._bear_from_wood(label, side, c.crate_s() - up, archer)
	b["harass"] = true
	return b


func _in_river(c: RiverCoverChamber, b: Dictionary, state: String, across: float, up: float) -> void:
	var a: Ep2Actor = b["actor"]
	a.position = c._off_river(c.crate_s() - up, 1.0, across) + Vector3(0, RiverCoverChamber.SWIM_Y, 0)
	b["state"] = state
	b["go"] = ""
	Ep2BearKit.set_swimming(a, true, RiverCoverChamber.SWIM_SPEED)
	Ep2BearKit.pose(a, "swim")


func _test_ashore_waits() -> void:
	var c: RiverCoverChamber = await _last_gate()
	c._crate_board = RiverCoverChamber.BOARD_TIME * 0.7
	for i in 30: c.step(STEP)
	check("a Shipment the bears have dragged up the far bank is not at the dock: the run goes on", c.crate_ashore() and c.get_beat_name() == "RUN", c.get_beat_name())
	c.queue_free()
	await get_tree().process_frame


## A raft with a man on it holds the dock back; emptied, it lets go and drifts by, clear of the Shipment.
func _test_raft() -> void:
	var c: RiverCoverChamber = await _last_gate()
	c._spawn_raft(2, 0, c.crate_s())
	var raft: Dictionary = c.get_rafts().back()
	raft["s"] = c.crate_s() - 6.0
	for i in 60:
		c._spawn_queue.clear()
		c.step(STEP)
	check("the dock waits while a man on a raft has hold of the Shipment", bool(raft["hooked"]) and c.get_beat_name() == "RUN", c.get_beat_name())
	for m in raft["men"]: c.damage_raider(m)
	var hooked: bool = false
	var nearest: float = INF
	for i in 30 * 20:
		c.step(STEP)
		var at: Vector3 = (raft["node"] as Node3D).position
		hooked = hooked or bool(raft["hooked"])
		nearest = minf(nearest, c._flat(at).distance_to(c._flat(c.get_crate().position)))
	check("...an empty one lets go and drifts by", c.get_beat_name() == "DOCK" and not hooked and nearest > 1.7,
		"%s, hooked %s, nearest %.1f m" % [c.get_beat_name(), hooked, nearest])
	c.queue_free()
	await get_tree().process_frame


func _test_they_leave() -> void:
	var c: RiverCoverChamber = await _last_gate()
	c._crate_board = RiverCoverChamber.BOARD_TIME * 0.2
	_in_river(c, _bear(c, "Holding", -1.0, 0.0), "board", -4.0, 0.0)
	_in_river(c, _bear(c, "DockSide", -1.0, 4.0), "swim", 2.5, 5.0)
	_in_river(c, _bear(c, "Swimming", -1.0, 8.0), "swim", -3.0, 9.0)
	var leaper: Dictionary = _bear(c, "Leaping", -1.0, 14.0)
	(leaper["actor"] as Ep2Actor).position = c._off_river(c.crate_s() - 14.0, -1.0, RiverCoverChamber.RIVER_HALF + 1.5)
	leaper["go"] = "leap"
	var runner: Dictionary = _bear(c, "OnTheBank", -1.0, 22.0)
	(runner["actor"] as Ep2Actor).position = c._off_river(c.crate_s() - 22.0, -1.0, RiverCoverChamber.RIVER_HALF + 1.5)
	runner["go"] = "charge"
	var near: Dictionary = _bear(c, "RidgeBank", -1.0, 30.0)
	(near["actor"] as Ep2Actor).position = c._off_river(c.crate_s() - 30.0, 1.0, RiverCoverChamber.RIVER_HALF + 1.5)
	near["side"] = 1.0
	near["go"] = "charge"
	_bear(c, "InTheWood", -1.0, 36.0)
	var archer: Dictionary = _bear(c, "Archer", -1.0, 18.0, true)
	(archer["actor"] as Ep2Actor).position = c._off_river(c.crate_s() - 18.0, -1.0, RiverCoverChamber.ARCHER_POST)
	archer["go"] = "stand"
	var shot: Dictionary = _bear(c, "Shot", -1.0, 12.0)
	_in_river(c, shot, "swim", -1.0, 12.0)
	var t: float = 0.0
	while t < 8.0 and c.get_beat_name() == "RUN":
		c._spawn_queue.clear()
		c.step(STEP)
		await get_tree().process_frame
		t += STEP
	var alive: int = c.get_bears().filter(func(b: Dictionary) -> bool: return str(b["state"]) != "dead").size()
	check("the dock scene begins with the endless wave still alive", c.get_beat_name() == "DOCK" and alive >= 8, "%s, %d alive" % [c.get_beat_name(), alive])
	var last: Dictionary = {}                  # name -> the last place he was seen in the world
	for b in c.get_bears(): last[str((b["actor"] as Node).name)] = (b["actor"] as Node3D).position
	var on_deck: Array = []
	var held: Array = []
	var jumps: Array = []
	var in_view: Array = []
	var gone: Array = []
	var nearest: float = INF
	var hooked_at: float = INF
	var killed: bool = false
	var hoist_was: String = ""
	t = 0.0
	while t < 75.0 and c.get_beat_name() == "DOCK":
		if not killed and t > 1.0:
			killed = c.damage_bear(shot, 99)
		c.step(STEP)
		await get_tree().process_frame
		t += STEP
		var hoist: String = c.hoist_state()
		if hoist_was == "" and hoist != "":
			hooked_at = Vector2(c.get_crate().position.x, c.get_crate().position.z).distance_to(RiverCoverChamber.DOCK_POINT)
		hoist_was = hoist
		var here: Dictionary = {}
		for b in c.get_bears():
			if str(b["state"]) == "dead":
				last.erase(str((b["actor"] as Node).name))
				continue
			var a: Ep2Actor = b["actor"]
			var who: String = str(a.name)
			here[who] = a.position
			if str(b["state"]) in ["board"] and not who in held: held.append(who)
			if DECK.has_point(a.position) and not who in on_deck: on_deck.append(who)
			if last.has(who) and Vector2(a.position.x - last[who].x, a.position.z - last[who].z).length() > TOP_MPS * STEP and not who in jumps: jumps.append(who)
			if hoist in ["lift", "traverse", "set", "done"]: nearest = minf(nearest, a.position.distance_to(c.get_crate().position))
		for who in last:
			if here.has(who): continue
			gone.append(who)
			var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
			var off: float = Vector2(last[who].x, last[who].z).distance_to(c._flat(c.river_point(c.river_s_of(c._flat(last[who])))))
			if c._wood.cover_at(eye, last[who]) < 1 or off < RiverCoverChamber.WOOD_EDGE: in_view.append(who)
		last = here
	check("not one has hold of the Shipment", held.is_empty() and c._bears_aboard() == 0, str(held))
	check("not one is on the dock or in its planks", on_deck.is_empty(), str(on_deck))
	check("none is near it once the crane has it", nearest > 4.0, "nearest %.1f m" % nearest)
	check("each goes on his own feet, no jump from one place to another", jumps.is_empty(), str(jumps))
	check("each is gone only behind the trees of the wood", in_view.is_empty(), str(in_view))
	check("...and all of them get there", last.is_empty() and gone.size() >= 7, "gone %s, left %s" % [gone, last])
	check("one going away can still be shot", killed)
	check("the current brings the Shipment back under the boom before the hook takes it", hooked_at < 0.6, "%.2f m off" % hooked_at)
	check("Rich and Utah take it in", c.get_beat_name() == "DONE" and c.crate_collected(), "%s after %.0f s" % [c.get_beat_name(), t])
	c.queue_free()
	await get_tree().process_frame
