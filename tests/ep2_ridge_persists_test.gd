extends Node
## H12 (FIX THE SHIT 3, founder 2026-12-12): "the fight at the ridge is to cyclic. It needs to persist throughout. Its too easy for them
## to only occur at the checkpoints."
## Between the gates' waves nothing came (round 1's bot log: 30 s and 45 s with no live threat). RiverCoverChamber._tick_director now sends
## a bear for the crate or an archer to the far bank whenever nothing has been after him or the Shipment for DIRECTOR_GAP seconds; a gate
## still clears on its own wave. Utah's rounds at each overlook now cover the gun in his hands too.
## Through the real session (the day-88 ridge preset, the room's own step, the ridge fire on), a clean armory, the Remington in his hands:
##  - the scripted shooter (tests/ep2_ridge_bot.gd) brings the Shipment to the dock: the run stays winnable;
##  - from the launch to the dock, never more than 8 s in a row with no live threat, and never more than 8 s of it in any 60 s window;
##  - the director really fires between the waves, and its dead are let go once out of sight (a run sends ~100);
##  - the idle player (same walk, never a shot) loses the Shipment or goes down.
## The per-second series of live threats is written to user://ridge_threats.csv (the plot is docs/captures/fix-the-shit-3/h12/).
## Run: godot --headless --path . res://tests/ep2_ridge_persists_test.tscn -> "EP2_RIDGE_PERSISTS: N checks, 0 FAIL"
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


## Run the ridge with the bot until the dock, a time limit or the room changes. Returns [beat name, seconds, losses, downs].
func _run(s: Ep2SessionRoot, bot, limit: float) -> Array:
	var c: RiverCoverChamber = s.get_active() as RiverCoverChamber
	var t: float = 0.0
	while t < limit and s.get_active() == c and c._beat not in [RiverCoverChamber.Beat.DOCK, RiverCoverChamber.Beat.DONE]:
		bot.step(c, DT)
		c.set_physics_process(false)
		s.step(DT)
		s.world_routes.tick(s, DT)
		await get_tree().process_frame
		t += DT
		if bot.idle and (c._losses > 0 or c._downs > 0):
			break
	return [c.get_beat_name(), t, c._losses, c._downs]


func _ready() -> void:
	print("EP2_RIDGE_PERSISTS: the ridge fight from the launch to the dock")
	var s: Ep2SessionRoot = _session()
	var c: RiverCoverChamber = s.get_active() as RiverCoverChamber
	var bot = BOT.new()
	var r: Array = await _run(s, bot, 600.0)
	var log: PackedInt32Array = c.threat_log
	print("  scripted run: %s after %.0f s, %d tipped, %d down, %d shots, %d sent by the director, %d s logged" % [r[0], r[1], r[2], r[3], bot.shots, c._director_n, log.size()])
	check("the scripted shooter brings the Shipment to the dock (the run stays winnable)", str(r[0]) in ["DOCK", "DONE"], "%s after %.0f s" % [r[0], r[1]])
	var run_zero: int = 0
	var worst_run: int = 0
	var worst_window: int = 0
	for i in log.size():
		run_zero = run_zero + 1 if log[i] == 0 else 0
		worst_run = maxi(worst_run, run_zero)
		if i >= 59:
			var z: int = 0
			for k in range(i - 59, i + 1):
				if log[k] == 0: z += 1
			worst_window = maxi(worst_window, z)
	if log.size() < 60:
		var z2: int = 0
		for v in log:
			if v == 0: z2 += 1
		worst_window = z2
	check("from the launch to the dock never more than 8 s in a row with nothing after him or the Shipment", worst_run <= 8 and log.size() > 30,
		"%d s in a row, %d s logged" % [worst_run, log.size()])
	check("...and never more than 8 s of quiet in any 60 s window", worst_window <= 8, "%d s" % worst_window)
	check("the director keeps the pressure on between the waves", c._director_n >= 2, "%d sent" % c._director_n)
	var kept: int = 0
	for b in c._bears:
		if bool(b.get("harass", false)):
			kept += 1
	check("...and its dead do not pile up in the room (only the recent ones near him are kept)", kept <= 24, "%d of %d still held" % [kept, c._director_n])
	var f := FileAccess.open("user://ridge_threats.csv", FileAccess.WRITE)
	if f != null:
		f.store_line("second,live_threats")
		for i in log.size():
			f.store_line("%d,%d" % [i, log[i]])
		f.close()
	print("  THREATS %s" % ",".join(Array(log).map(func(v): return str(v))))
	s.queue_free()
	await get_tree().process_frame
	var s2: Ep2SessionRoot = _session()
	var idle = BOT.new()
	idle.idle = true
	var r2: Array = await _run(s2, idle, 400.0)
	print("  idle run: %s after %.0f s, %d tipped, %d down" % [r2[0], r2[1], r2[2], r2[3]])
	check("the idle player (never a shot) loses: the Shipment tips or he goes down", int(r2[2]) > 0 or int(r2[3]) > 0, "%s after %.0f s" % [r2[0], r2[1]])
	s2.queue_free()
	print("EP2_RIDGE_PERSISTS: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
