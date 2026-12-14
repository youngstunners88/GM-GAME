extends Node
## J10 (FIX THE SHIT 4, founder 2026-12-14): "It needs to be continuous. Right now the bears are activated by the player arriving at the
## check point!!! NO!!!! They and hammer's men need to persist while the shipment moving. Lets actually have it that the rocks that are in
## the river actually block the shipment from flowing so that the player must shoot them to brake them and we can have one point where
## wood has been placed across the river from and needs to be broken by being shot."
## Before: each gate after the first began only when HE stood on its overlook (`_tick_run`: "drop to the next ledge overlook"), and the
## crate waited in an eddy for him. Now the Shipment is the one clock (RiverCoverChamber.GATE_AT, `_gate_start_s`), and the river's blocks
## (OBSTACLES: three boulders and the log jam at the bend) hold it until they are shot apart.
## Through the real session (the day-88 ridge preset, the room's own step), with the player PARKED on the launch overlook after he sends
## the Shipment (he never moves again; his rifle answers whatever is on the crate, as the ridge bot's would, and his hearts are held):
##  - the Shipment goes all the way to the dock: every gate began at the crate's place on the river, with him still on the first overlook;
##  - in every 10 s from the launch to the dock something was attacking him or the Shipment (bears at or on it, hooked rafts, arrows and
##    rounds at him, swipes);
##  - it fetched up against each block and stayed there (20 s on the first, 4 s on the rest) until it broke; breaking it let it go on;
##  - a boulder takes 6 rounds, the jam 8, the Sharps counts 2; the first boulder is shot apart from the overlook through the real
##    shot path (the gun's own spread), and a round into the water beside it does nothing.
## Mutation: put the old overlook trigger back in `_tick_run` -> the parked-player checks fail (the crate sits in the eddy).
## Run: godot --headless --path . res://tests/ep2_river_run_escort_test.tscn -> "EP2_RIVER_RUN_ESCORT: N checks, 0 FAIL"
const BOT := preload("res://tests/ep2_ridge_bot.gd")
const DT := 1.0 / 30.0

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _session() -> Ep2SessionRoot:
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	s.armory.restore(Ep2ArmoryState.new().snapshot())      # CI's shared save is not empty (corpses on the ridge)
	s.start_playtest(Ep2Playtest.RIDGE)
	s.armory.select(Ep2ArmoryState.REM)
	s.armory.step(1.0)
	return s


func _frame(s: Ep2SessionRoot, c: RiverCoverChamber) -> void:
	c.set_physics_process(false)
	s.step(DT)
	s.world_routes.tick(s, DT)


## His rifle answers what is on the Shipment (the ridge bot's first priorities), from where he stands. With the crate at the dock he
## clears the last of the wave (the archers and the men still on the water): Utah does not work the crane under fire.
func _defend(c: RiverCoverChamber, at_dock: bool) -> void:
	for b in c.get_bears():
		if str(b["state"]) == "board" or (at_dock and not bool(b["ridge"]) and str(b["state"]) != "dead"):
			c.damage_bear(b, 99)
	for m in c.get_raiders():
		if str(m["state"]) != "dead" and (at_dock or bool((m.get("raft", {}) as Dictionary).get("hooked", false))):
			c.damage_raider(m)
	c._health = 3


func _block_point(o: Dictionary) -> Vector3:
	var node: Node3D = o["root"]
	return (node.global_transform if node.is_inside_tree() else node.transform) * (o["center"] as Vector3)


## Turn him (the look only) onto `at` from where he stands.
func _look(c: RiverCoverChamber, at: Vector3) -> void:
	var to: Vector3 = at - (c.get_player_position() + Vector3(0, c.eye_height, 0))
	c._look_yaw = atan2(to.x, to.z)
	c._look_pitch = atan2(to.y, Vector2(to.x, to.z).length())


func _ready() -> void:
	print("EP2_RIVER_RUN_ESCORT: the Day-88 run as one escort, the river's blocks shot apart")
	var s: Ep2SessionRoot = _session()
	var c: RiverCoverChamber = s.get_active() as RiverCoverChamber
	# the blocks themselves
	var obs: Array = c.get_obstacles()
	var rocks: int = 0
	var jams: int = 0
	var ordered: bool = true
	var on_line: bool = true
	for i in obs.size():
		var o: Dictionary = obs[i]
		rocks += 1 if str(o["kind"]) == "rock" else 0
		jams += 1 if str(o["kind"]) == "jam" else 0
		if i > 0 and float(o["s"]) <= float((obs[i - 1] as Dictionary)["s"]):
			ordered = false
		var mid: Vector3 = _block_point(o)
		var on: Vector3 = c.river_point(float(o["s"]))
		if Vector2(mid.x - on.x, mid.z - on.z).length() > 0.3:
			on_line = false
	check("the river has boulders and one log jam on the Shipment's line, in order down the river (%d boulders, %d jam)" % [rocks, jams],
		rocks >= 3 and jams == 1 and ordered and on_line)
	var dock_s: float = c.river_s_of(RiverCoverChamber.DOCK_POINT)
	var all_before_dock: bool = true
	for o in obs:
		all_before_dock = all_before_dock and float(o["stop_s"]) > c.river_s_of(RiverCoverChamber.LAUNCH_POINT) and float(o["s"]) < dock_s - 4.0
	check("...all between the launch pool and the dock", all_before_dock)
	# the bot walks him to the launch overlook and sends the Shipment, then he is parked there for good
	var bot = BOT.new()
	var t: float = 0.0
	while t < 120.0 and not c.is_launched():
		bot.step(c, DT)
		_frame(s, c)
		await get_tree().process_frame
		t += DT
	check("he sends the Shipment from the launch overlook", c.is_launched(), "%.0f s" % t)
	c.set_move_input(Vector2.ZERO)
	c.set_aim(false)
	var parked: Vector3 = c.get_player_position()
	var pinned_at: Dictionary = {}          # obstacle index -> crate_s when it first fetched up
	var held_ok: bool = true
	var overrun: float = -INF
	var broke_by_shot: bool = false
	var real_hits: int = -1
	var miss_did_nothing: bool = false
	var hits_needed: Array = []
	var sharps_ok: bool = false
	var resumed: Array = []
	var run_t: float = 0.0
	while run_t < 900.0 and s.get_active() == c and c._beat == RiverCoverChamber.Beat.RUN:
		_defend(c, c.crate_s() >= dock_s - 0.1)
		for o in obs:
			if not bool(o["broken"]):
				overrun = maxf(overrun, c.crate_s() - float(o["stop_s"]))
		var pin: int = c.pinned_obstacle()
		if pin >= 0:
			if not pinned_at.has(pin):
				pinned_at[pin] = run_t
			var o: Dictionary = obs[pin]
			var hold_for: float = 20.0 if pin == 0 else 4.0
			if run_t - float(pinned_at[pin]) >= hold_for:
				# held all that time against it: the crate never got past while it stood
				if c.crate_s() > float(o["stop_s"]) + 0.05:
					held_ok = false
				if pin == 0:
					# from where he stands, through the real shot path: first a round into the water beside it (nothing), then at it
					var aim_at: Vector3 = _block_point(o)
					var g: Ep2Winchester = c.armory.active_gun()
					var hp0: int = int(o["hp"])
					_look(c, aim_at + c.river_right(float(o["s"])) * 6.5 + Vector3(0, -1.2, 0))
					g._cycle = 0.0
					g.rounds = maxi(g.rounds, 1)
					c._on_player_shot()
					miss_did_nothing = int(o["hp"]) == hp0
					var shots: int = 0
					while not bool(o["broken"]) and shots < 60:
						_look(c, aim_at)
						c._on_player_shot()
						shots += 1
					broke_by_shot = bool(o["broken"])
					real_hits = int(o["hits"])
				elif pin == obs.size() - 1:
					# the Sharps counts two: three rounds break a boulder
					c.armory.select(Ep2ArmoryState.BUFF)
					var n: int = 0
					while not bool(o["broken"]) and n < 10:
						c.damage_obstacle(o, 2)
						n += 1
					sharps_ok = n == 3
					c.armory.select(Ep2ArmoryState.REM)
				else:
					var n2: int = 0
					while not bool(o["broken"]) and n2 < 20:
						c.damage_obstacle(o, 1)
						n2 += 1
					hits_needed.append([str(o["kind"]), n2])
				resumed.append([pin, c.crate_s()])
		_frame(s, c)
		await get_tree().process_frame
		run_t += DT
	var moved: float = c.get_player_position().distance_to(parked)
	print("  parked run: %s after %.0f s, crate s %.1f of dock %.1f, pinned %s, %d tipped, he moved %.2f m" % [c.get_beat_name(), run_t,
		c.crate_s(), dock_s, str(pinned_at), c._losses, moved])
	check("with him parked on the launch overlook, the Shipment goes all the way to the dock (it never waits for him)",
		c._beat in [RiverCoverChamber.Beat.DOCK, RiverCoverChamber.Beat.DONE] and moved < 0.05, "%s after %.0f s, moved %.2f m" % [c.get_beat_name(), run_t, moved])
	var gl: Array = c.gate_log
	var by_crate: bool = gl.size() >= 3
	for e in gl:
		var g2: int = int(e[0])
		by_crate = by_crate and float(e[1]) >= c._gate_start_s(g2) - 0.1 and (e[2] as Vector3).distance_to(parked) < 0.05
	check("each gate began where the CRATE reached its stretch of river, with him still on the first overlook (%d gates)" % gl.size(), by_crate, str(gl))
	var alog: PackedInt32Array = c.attack_log
	var quiet_windows: int = 0
	var worst: int = 0
	var run_zero: int = 0
	for i in alog.size():
		run_zero = run_zero + 1 if alog[i] == 0 else 0
		worst = maxi(worst, run_zero)
		if i >= 9:
			var sum: int = 0
			for k in range(i - 9, i + 1):
				sum += alog[k]
			if sum == 0:
				quiet_windows += 1
	print("  ATTACKS %s" % ",".join(Array(alog).map(func(v): return str(v))))
	check("from the launch to the dock, something attacks him or the Shipment in every 10 s (%d s logged, longest quiet %d s)" % [alog.size(), worst],
		alog.size() > 60 and quiet_windows == 0, "%d quiet windows" % quiet_windows)
	check("the Shipment fetched up against every block (%d of %d) and never got past one still standing (worst %.2f m)" % [pinned_at.size(), obs.size(), maxf(overrun, 0.0)],
		pinned_at.size() == obs.size() and held_ok and overrun <= 0.05)
	var went_on: bool = resumed.size() == obs.size()
	check("...broken, each let it go on down the river", went_on and c.pinned_obstacle() == -1, str(resumed))
	check("the first boulder, shot from the launch overlook through the real shot path, splits (%d hits)" % real_hits, broke_by_shot and real_hits == 6)
	check("...and a round into the water beside it does nothing to it", miss_did_nothing)
	var counts_ok: bool = hits_needed.size() == 2
	for h in hits_needed:
		counts_ok = counts_ok and int(h[1]) == (6 if str(h[0]) == "rock" else 8)
	check("a boulder takes 6 rounds, the jam 8 (%s)" % str(hits_needed), counts_ok)
	check("...the Sharps counts two: three rounds split a boulder", sharps_ok)
	# a retry replays the gate: the blocks below where it began stand again
	var o_last: Dictionary = obs[obs.size() - 1]
	c._restore_obstacles_after(c._gate_start_s(2))
	check("a retry of the last gate stands its boulder up again (a replay, not a free pass)", not bool(o_last["broken"]) and int(o_last["hp"]) == int(o_last["max_hp"])
		and bool((obs[0] as Dictionary)["broken"]))
	s.queue_free()
	await get_tree().process_frame
	print("EP2_RIVER_RUN_ESCORT: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
