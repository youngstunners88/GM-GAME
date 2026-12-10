extends Node
## FIX THE SHIT 2 / G9 (founder 2026-12-09): "bears should be alerted by the noise in the grass, be more vicious, and move better".
## Drives Ep2BearBrain directly (the same brain every woods/river bear runs) and pins the numbers:
##   - a rustle in grass/fern he can hear puts him in ALERT on that tick (0 s react), facing the sound;
##   - asleep he gets one wake beat (Ep2BearKit.WAKE_TIME) and comes up ALERT, never INVESTIGATE;
##   - the old soft sounds (a footstep) still only make him suspicious - he has to hear the grass;
##   - he charges faster than his personality's run and swipes again sooner (was 1.0..1.6 s cool);
##   - a rustle out of earshot does nothing.
var failures: int = 0
var checks: int = 0
const DT := 1.0 / 30.0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _bear(world: Node3D, pos: Vector3, routine: String, seed_value: int) -> Ep2BearBrain:
	var a := Ep2BearKit.make_bear(world, pos)
	return Ep2BearBrain.new(a, {"hp": 3, "routine": routine, "role": "brawler", "react": 1.2, "run": 3.6, "walk": 1.1}, seed_value)


func _yaw_err(br: Ep2BearBrain, at: Vector3) -> float:
	var want: Vector3 = at - br.actor.position
	want.y = 0.0
	var g: float = float(br.actor.get("_face_goal"))                      # the yaw he is turning to this tick
	var fwd: Vector3 = Vector3(sin(g), 0.0, cos(g))
	return rad_to_deg(fwd.angle_to(want.normalized()))


func _ready() -> void:
	var world := Node3D.new()
	add_child(world)
	await get_tree().process_frame
	var player := Vector3(0.0, 0.0, 0.0)

	# 1. awake bear, rustle 12 m away: ALERT the same tick, facing the sound
	var b1: Ep2BearBrain = _bear(world, Vector3(12.0, 0.0, 0.0), "watch", 11)
	b1.actor.facing = 0.0
	b1.hear(player, 17.0, "rustle")
	check("a rustle he can hear puts him in ALERT on that tick (0 s react)", b1.is_alert(), str(b1.aware))
	var ye: float = _yaw_err(b1, player)
	check("...and he turns to the sound on that tick", ye < 10.0, "%.0f deg" % ye)

	# 2. a footstep (not grass) still only makes him suspicious
	var b2: Ep2BearBrain = _bear(world, Vector3(-12.0, 0.0, 0.0), "watch", 12)
	b2.hear(player, 17.0, "step")
	check("a plain footstep is still only suspicion (he has to hear the grass)", b2.aware == Ep2BearBrain.Aware.SUSPICIOUS, str(b2.aware))

	# 3. out of earshot: nothing
	var b3: Ep2BearBrain = _bear(world, Vector3(0.0, 0.0, 60.0), "watch", 13)
	b3.hear(player, 6.0, "rustle")
	check("a rustle out of earshot does nothing", b3.aware == Ep2BearBrain.Aware.UNAWARE, str(b3.aware))

	# 4. asleep: one wake beat then ALERT (never INVESTIGATE)
	var b4: Ep2BearBrain = _bear(world, Vector3(0.0, 0.0, -4.0), "sleep", 14)   # a sleeper hears at 0.35x: a running rustle (17 m) wakes him inside 6 m
	for i in 3:
		b4.step(DT, Vector3(0, 0, 200))
	var slept: bool = Ep2BearKit.pose_name(b4.actor) == "sleep"
	b4.hear(player, 17.0, "rustle")
	check("the sleeper hears the rustle at 4 m", b4.aware != Ep2BearBrain.Aware.UNAWARE, str(b4.aware))
	var t: float = 0.0
	var saw_investigate: bool = false
	while t < Ep2BearKit.WAKE_TIME + 1.0 and not b4.is_alert():
		b4.step(DT, Vector3(0, 0, 200))
		t += DT
		if b4.aware == Ep2BearBrain.Aware.INVESTIGATE:
			saw_investigate = true
	check("a sleeping bear (%s) is up and ALERT within one wake beat (%.2f s)" % ["asleep" if slept else "not asleep?", Ep2BearKit.WAKE_TIME],
		b4.is_alert() and t <= Ep2BearKit.WAKE_TIME + 0.1 and not saw_investigate, "%.2f s, investigate=%s" % [t, saw_investigate])

	# 5. charge speed: an alert bear 30 m out closes faster than his personality's run
	var b5: Ep2BearBrain = _bear(world, Vector3(30.0, 0.0, 40.0), "watch", 15)
	var pl5 := Vector3(0.0, 0.0, 40.0)
	b5.hear(pl5, 40.0, "rustle")
	for i in 30:
		b5.step(DT, pl5)
	var d0: float = b5.actor.position.distance_to(pl5)
	for i in 30:
		b5.step(DT, pl5)
	var speed: float = (d0 - b5.actor.position.distance_to(pl5)) / 1.0
	check("he charges faster than his personality's run (3.6 m/s)", speed > 3.6 * 1.1, "%.2f m/s" % speed)

	# 6. viciousness: swipes in 10 s held at contact
	var b6: Ep2BearBrain = _bear(world, Vector3(1.2, 0.0, 80.0), "watch", 16)
	var pl6 := Vector3(0.0, 0.0, 80.0)
	b6.hear(pl6, 20.0, "rustle")
	var swings: Array = [0]
	b6.swing_started.connect(func(_b): swings[0] += 1)
	var first: float = -1.0
	for i in 300:
		b6.actor.position = Vector3(1.2, 0.0, 80.0)
		b6.step(DT, pl6)
		if first < 0.0 and swings[0] > 0:
			first = i * DT
	check("first swipe within 1.3 s of the alert at arm's reach", first >= 0.0 and first <= 1.3, "%.2f s" % first)
	check("he keeps swinging: at least 5 swipes in 10 s at contact (old cool 1.0..1.6 s gave 4)", swings[0] >= 5, str(swings[0]))
	check("he does not give up the hunt inside 15 s", Ep2BearBrain.CHASE_FORGET_S >= 15.0)

	# 7. G9 round 2 ("their movements are trash"): the charge does not skate. The first Bear_Run's planted foot swept back at 1.4 m/s while the
	# actor played it for 3.9 m/s: every charging bear slid 2.4-4.7 m/s on its planted hind feet, ankles 14-20 cm off the ground
	# (tools/ep2_shots/bear_charge_frames). Hind feet only: a frame where a foot is within 4 cm of its lowest point on both ends is planted.
	var b7: Ep2BearBrain = _bear(world, Vector3(0.0, 0.0, 120.0), "watch", 17)
	var pl7 := Vector3(0.0, 0.0, 200.0)
	b7.hear(pl7, 90.0, "rustle")
	var sk7: Skeleton3D = b7.actor.skeleton
	var feet: Dictionary = {}
	for fname in ["LeftFoot", "RightFoot"]:
		feet[fname] = []
	for i in 120:
		b7.step(DT, pl7)
		await get_tree().process_frame
		if i < 30 or sk7 == null:
			continue
		for fname in feet:
			(feet[fname] as Array).append(sk7.global_transform * sk7.get_bone_global_pose(sk7.find_bone(fname)).origin)
	var slide_med: float = 0.0
	var low: float = 0.0
	for fname in feet:
		var ps: Array = feet[fname]
		if ps.is_empty():
			continue
		var lo: float = 1e9
		for q in ps: lo = minf(lo, (q as Vector3).y)
		low = maxf(low, lo - b7.actor.global_position.y)
		var sl: Array = []
		for k in range(1, ps.size()):
			var a: Vector3 = ps[k - 1]
			var b: Vector3 = ps[k]
			if a.y - lo < 0.04 and b.y - lo < 0.04:
				sl.append(Vector2(b.x - a.x, b.z - a.z).length() / DT)
		sl.sort()
		if not sl.is_empty():
			slide_med = maxf(slide_med, float(sl[sl.size() / 2]))
	check("a charging bear's planted hind feet stay put (median slide <= 0.6 m/s; was 2.4-4.7)", slide_med > 0.0 and slide_med <= 0.6, "%.2f m/s" % slide_med)
	check("...and they reach the ground (ankle <= 10 cm at its lowest; was 14-20 cm)", low <= 0.10, "%.2f m" % low)

	print("EP2_VICIOUS_BEARS: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
