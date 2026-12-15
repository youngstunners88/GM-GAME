extends Node
## H6 (FIX THE SHIT 3, founder 2026-12-12): "I told you that there must be no pause transitions to the fucking and and no changing of
## weaponary. The player has to make that decision on their own!!!"
## He takes up the Remington himself before he sets out, then plays the whole lake -> ridge -> river -> dock -> home -> trail -> auction
## road path through the real session (Ep2SessionRoot, the rooms' own step, Ep2WorldRoutes) and never presses a weapon key:
##  - the gun in his hands is the Remington on every frame (the ridge used to put the Sharps up on arrival);
##  - at every room hand-over his input is never locked for more than one frame;
##  - every other stretch without control on the way (a scripted beat inside a room) is listed, so the report can name it.
## The ridge's ranged fire is off here (debug_no_ranged): this gate is about hands and hand-overs; the fight is H12's gate.
## Run: godot --headless --path . res://tests/ep2_no_forced_swap_test.tscn  -> "EP2_NO_FORCED_SWAP: N checks, 0 FAIL"
const BOT := preload("res://tests/ep2_ridge_bot.gd")
const DT := 1.0 / 30.0
const STEER := 0.09

var failures: int = 0
var checks: int = 0
var _t: float = 0.0
var _held: String = Ep2ArmoryState.REM
var _changes: Array = []             # [t, room, from, to]
var _swaps: Array = []               # [t, from, to, frame index]
var _locks: Array = []               # [start t, frames, room, beat]
var _frame_i: int = 0
var _lock_frames: int = 0
var _lock_t: float = 0.0
var _lock_where: String = ""
var _control_log: Array = []         # per frame: control (bool)


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _room_name(n: Node) -> String:
	return "-" if n == null else str(n.get_script().resource_path.get_file().get_basename())


func _where(s: Ep2SessionRoot) -> String:
	var a: Node = s.get_active()
	return "%s/%s" % [_room_name(a), a.get_beat_name() if a != null and a.has_method("get_beat_name") else "-"]


## One frame of the real game, recorded: the room's own step, the world routes, an engine frame; what changed in his hands, which room
## he is in, and whether he had control.
func _frame(s: Ep2SessionRoot) -> void:
	var a: Node = s.get_active()
	if a != null:
		a.set_physics_process(false)
	var held_before: String = s.armory.equipped
	s.step(DT)
	s.world_routes.tick(s, DT)
	var b: Node = s.get_active()
	if b != null:
		b.set_physics_process(false)
	await get_tree().process_frame
	_t += DT
	_frame_i += 1
	b = s.get_active()
	if b != a:
		_swaps.append([_t, _room_name(a), _room_name(b), _frame_i])
	if s.armory.equipped != held_before:
		_changes.append([_t, _where(s), held_before, s.armory.equipped])
	var control: bool = b != null and b.has_method("has_player_control") and b.has_player_control()
	_control_log.append(control)
	if not control:
		if _lock_frames == 0:
			_lock_t = _t
			_lock_where = _where(s)
		_lock_frames += 1
	elif _lock_frames > 0:
		_locks.append([_lock_t, _lock_frames, _lock_where])
		_lock_frames = 0


func _steer(room: Ep2Interlude, goal: Vector3) -> void:
	var p: Vector3 = room.get_player_position()
	var want: float = atan2(goal.x - p.x, goal.z - p.z)
	room._look_yaw = room._look_yaw + clampf(wrapf(want - room._look_yaw, -PI, PI), -STEER, STEER)
	room._look_pitch = move_toward(room._look_pitch, -0.03, 0.02)
	room.set_move_input(Vector2(0, 1) if Vector2(goal.x - p.x, goal.z - p.z).length() > 0.5 else Vector2.ZERO)


## Walks the active room towards `goal` until `done` says so (or the session moves him on). False on timeout.
func _walk(s: Ep2SessionRoot, goal: Vector3, done: Callable, limit: float) -> bool:
	var t: float = 0.0
	var room: Node = s.get_active()
	while t < limit:
		if done.call():
			return true
		if s.get_active() != room:
			return true
		_steer(room as Ep2Interlude, goal)
		await _frame(s)
		t += DT
	return done.call()


func _ready() -> void:
	print("-- EP2 NO FORCED SWAP (H6)")
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	Ep2Playtest.grant(s.armory, Ep2Playtest.PRESET)              # every gun, the Shipment and the Sharps bought, the run not yet begun
	s.armory.select(_held)                                       # HIS choice, made before the path starts: the Remington
	s.armory.step(1.0)
	check("he sets out with the Remington in his hands (his own pick)", s.armory.equipped == _held)
	s._segment = 0
	s._chain_id = "logans_lake"
	s._resume_handoff = {}
	s._enter_chamber()
	s._resume_handoff = {}
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	for i in 30:
		await _frame(s)
	# --- the lake, first visit: Logan, the Shipment down the ramp, up the shore path
	await _walk(s, LogansLakeChamber.LOGAN_MARK + Vector3(-1.4, 0, -1.6), func() -> bool: return lake._beat >= LogansLakeChamber.Beat.INVESTIGATE, 30.0)
	await _walk(s, LogansLakeChamber.LOGAN_MARK + Vector3(-1.4, 0, -1.6), func() -> bool: return lake._beat >= LogansLakeChamber.Beat.STAGE, 60.0)
	check("Logan has had his say (the lake's STAGE beat)", lake._beat >= LogansLakeChamber.Beat.STAGE, lake.get_beat_name())
	await _walk(s, LogansLakeChamber.STAGING_MARK, func() -> bool: return lake._player_pos.distance_to(LogansLakeChamber.STAGING_MARK) < 1.2, 30.0)
	check("E at the slipway sends the Shipment down the ramp", lake.start_rig())
	# H11: he leans in himself (walks toward the water) and his shove sends it down the slipway
	await _walk(s, Vector3(2.0, 0, LogansLakeChamber.CARGO_LOAD.z), func() -> bool: return lake._beat >= LogansLakeChamber.Beat.HANDOFF, 20.0)
	check("the Shipment is on the water (HANDOFF)", lake._beat >= LogansLakeChamber.Beat.HANDOFF, lake.get_beat_name())
	await _walk(s, Vector3(-8.0, 0, 70.0), func() -> bool: return not (s.get_active() is LogansLakeChamber), 60.0)
	var ridge: RiverCoverChamber = s.get_active() as RiverCoverChamber
	check("up the shore path he is on the ridge", ridge != null, _where(s))
	if ridge == null:
		_report()
		return
	# --- the ridge: the marker, the launch, three gates, the dock, the walk home
	ridge.debug_no_ranged = true
	var bot = BOT.new()
	var t: float = 0.0
	while t < 900.0 and s.get_active() == ridge:
		bot.step(ridge, DT)
		await _frame(s)
		t += DT
	var home: LogansLakeChamber = s.get_active() as LogansLakeChamber
	check("the day-88 run played through to the dock and he walked home into the lake (%.0f s, %d shots, gates %d, tips %d, downs %d)" % [t, bot.shots,
		ridge._gates_passed, ridge._losses, ridge._downs], home != null and home.after_day88, _where(s))
	if home == null:
		_report()
		return
	# --- the lake after day-88: mount, ride out, the trail's fork, the auction road
	for i in 20:
		await _frame(s)
	var h: Node3D = home.get_horse_node()
	await _walk(s, Vector3(h.position.x, 0, h.position.z), func() -> bool: return home.can_mount_horse(), 40.0)
	check("at the water he can mount", home.can_mount_horse())
	home.start_rig()
	await _walk(s, home._player_pos, func() -> bool: return home.is_riding_horse() and home._mount_t < 0.0, 20.0)
	await _walk(s, Vector3(-8.0, 0, -24.0), func() -> bool: return false, 60.0)
	var trail: LakeTrailChamber = s.get_active() as LakeTrailChamber
	check("he rides out of the lake onto the trail", trail != null, _where(s))
	if trail != null:
		trail._in_departure_area = false
		trail._place_at_distance(Ep2LakeRoad.FORK_S + 8.0)       # (the ride back to the fork is the trail's own gate; the fork is the hand-over here)
		var ft: float = 0.0
		while ft < 60.0 and s.get_active() == trail:
			trail._look_yaw = wrapf(trail._travel_yaw + PI, -PI, PI)
			trail.set_move_input(Vector2(trail.fork_steer(), 1.0 if trail._route_s > Ep2LakeRoad.FORK_S + 1.5 else 0.0))
			await _frame(s)
			ft += DT
		var road: AuctionRoadChamber = s.get_active() as AuctionRoadChamber
		check("off the fork onto the road to the auction", road != null, _where(s))
		if road != null:
			var rt: float = 0.0
			while rt < 20.0:
				_steer(road, road.at(road.road_s(road._player_pos) + 20.0))
				await _frame(s)
				rt += DT
	_report()


func _report() -> void:
	if _lock_frames > 0:
		_locks.append([_lock_t, _lock_frames, _lock_where])
	print("  hand-overs: ", _swaps.map(func(w: Array) -> String: return "%.1fs %s->%s" % [w[0], w[1], w[2]]))
	print("  stretches without control (> 1 frame): ", _locks.filter(func(l: Array) -> bool: return int(l[1]) > 1)
		.map(func(l: Array) -> String: return "%.1fs %d frames in %s" % [l[0], l[1], l[2]]))
	check("the gun in his hands never changed on its own (%d changes: %s)" % [_changes.size(), str(_changes)], _changes.is_empty())
	var worst: int = 0
	var at: String = ""
	for w in _swaps:
		var i: int = int(w[3]) - 1                             # the frame the hand-over happened on, and the frames either side
		var run: int = 0
		var k: int = i
		while k >= 0 and k < _control_log.size() and not bool(_control_log[k]):
			run += 1
			k -= 1
		k = i + 1
		while k < _control_log.size() and not bool(_control_log[k]):
			run += 1
			k += 1
		if run > worst:
			worst = run
			at = "%s->%s at %.1fs" % [w[1], w[2], w[0]]
	check("at every hand-over his input is locked for at most one frame (worst %d at %s)" % [worst, at], worst <= 1)
	check("the path crossed every hand-over (lake -> ridge -> lake -> trail -> road)", _swaps.size() >= 4, str(_swaps.size()))
	print("EP2_NO_FORCED_SWAP: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
