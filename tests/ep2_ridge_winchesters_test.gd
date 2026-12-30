extends Node
## H13 (FIX THE SHIT 3, founder 2026-12-12): "some of hammers men on top of the ridge need to have winchesters. i stated this before so if
## it didnt ship make sure!!!" (first asked 2026-12-09, G10).
## G10 shipped Winchester men, but in the rifleman's baked lever rifle: a thin dark stick that reads as a pistol or nothing at range
## (docs/captures/fix-the-shit-3/h13/). A ridge Winchester man now holds the real 1886 model (main pack), set on the baked rifle's line.
## Through the real session (the day-88 ridge as the playtest preset opens it, the room's own step):
##  - six men on the ridge top; at least half carry Winchesters, the rest Sharps;
##  - each Winchester man holds the 1886 model in BOTH poses, 1.1 m long, butt on his butt plate, and the baked stick is cut out;
##  - each Sharps man holds the Sharps; nobody holds both;
##  - a ridge that opens before the rifleman is there gets its men once he is (never a ridge without them);
##  - in a run where he never shoots back (the idle bot), the Winchester men fire on him, and the turns go round: every man within his
##    reach of Lil Blunt gets to fire (before, ridge:0 took every turn by list order and no Winchester man ever fired);
##  - after a gate retry the living Winchester men still hold their Winchesters.
## Run: godot --headless --path . res://tests/ep2_ridge_winchesters_test.tscn  -> "EP2_RIDGE_WINCHESTERS: N checks, 0 FAIL"
const BOT := preload("res://tests/ep2_ridge_bot.gd")
const DT := 1.0 / 30.0

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _frame(s: Ep2SessionRoot) -> void:
	var a: Node = s.get_active()
	if a != null:
		a.set_physics_process(false)
	s.step(DT)
	s.world_routes.tick(s, DT)
	await get_tree().process_frame


func _session() -> Ep2SessionRoot:
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	# a clean armory first: CI runs every gate on one shared save, where an earlier gate had shot all six ridge men (armory.corpses),
	# and the playtest preset keeps what the save holds
	s.armory.restore(Ep2ArmoryState.new().snapshot())
	s.start_playtest(Ep2Playtest.RIDGE)
	return s


## Every held long gun on this man: [name, pose mesh, the gun node] for each pose.
func _held(folk: Ep2TownFolk) -> Array:
	var out: Array = []
	for n in [Ep2HammerLoadout.HELD_WIN, Ep2HammerLoadout.HELD_SHARPS]:
		for node in folk.model.find_children(n, "Node3D", true, false):
			out.append([n, (node as Node3D).get_parent(), node])
	return out


## World length of the held gun along its barrel, and how far its butt sits from the baked butt plate.
func _measure(wrap: Node3D, pose: Node3D) -> Array:
	var lo: float = INF
	var hi: float = -INF
	for m in wrap.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (m as MeshInstance3D).mesh
		for si in mesh.get_surface_count():
			for v in mesh.surface_get_arrays(si)[Mesh.ARRAY_VERTEX]:
				var z: float = wrap.to_local((m as Node3D).to_global(v)).z
				lo = minf(lo, z)
				hi = maxf(hi, z)
	var k: float = wrap.global_transform.basis.get_scale().z
	var line: Array = Ep2HammerLoadout.RIFLE_LINE[String(pose.name).to_lower()]
	var d: Vector3 = (line[1] as Vector3).normalized()
	var butt_plate: Vector3 = pose.to_global((line[0] as Vector3) - d * Ep2HammerLoadout.RIFLE_BACK)
	return [(hi - lo) * k, wrap.to_global(Vector3(0, 0, lo)).distance_to(butt_plate)]


## Triangles of the pose's own mesh still on the baked rifle's line (the stick that used to be his gun).
func _baked_left(pose: MeshInstance3D) -> int:
	var line: Array = Ep2HammerLoadout.RIFLE_LINE[String(pose.name).to_lower()]
	var parts: Array = Ep2HammerLoadout._split(pose.mesh, line[0], (line[1] as Vector3).normalized())
	return 0 if parts.is_empty() else (parts[1] as ArrayMesh).get_faces().size() / 3


func _ready() -> void:
	print("EP2_RIDGE_WINCHESTERS: the ridge-top men's guns, through the real session")
	await _first_visit()
	await _late_rifleman()
	await _idle_run()
	print("EP2_RIDGE_WINCHESTERS: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)


func _first_visit() -> void:
	var s: Ep2SessionRoot = _session()
	var c: RiverCoverChamber = s.get_active() as RiverCoverChamber
	for i in 20:
		await _frame(s)
	var men: Array = c.get_watchers()
	check("fourteen of Hammer's men stand on the ridge top", men.size() == RiverCoverChamber.WATCH_POSTS.size() and men.size() == 14, "%d (rifleman in pack %s, corpses %s)" % [men.size(), Ep2HammerLoadout.rifle_available(), s.armory.corpses.keys()])
	var wins: int = 0
	var sharps: int = 0
	var bad: Array = []
	for w in men:
		var folk: Ep2TownFolk = w["folk"]
		var held: Array = _held(folk)
		var names: Dictionary = {}
		for h in held:
			names[h[0]] = true
		if str(w["gun"]) == Ep2ArmoryState.WIN:
			wins += 1
			if names.keys() != [Ep2HammerLoadout.HELD_WIN] or held.size() != 2:
				bad.append("%s holds %s" % [w["id"], names.keys()])
				continue
			for h in held:
				var gun: Node3D = (h[2] as Node3D).get_child(0) as Node3D
				var src: String = gun.scene_file_path if gun != null else ""
				if src != Ep2HammerLoadout.WIN_MODEL:
					bad.append("%s %s gun is %s" % [w["id"], (h[1] as Node).name, src])
				var m: Array = _measure(h[2], h[1])
				if float(m[0]) < 0.95 or float(m[0]) > 1.2 or float(m[1]) > 0.05:
					bad.append("%s %s length %.2f m, butt %.2f m off the plate" % [w["id"], (h[1] as Node).name, m[0], m[1]])
				if _baked_left(h[1]) > 0:
					bad.append("%s %s still shows the baked stick (%d tris)" % [w["id"], (h[1] as Node).name, _baked_left(h[1])])
		elif str(w["gun"]) == Ep2ArmoryState.BUFF:
			sharps += 1
			if names.keys() != [Ep2HammerLoadout.HELD_SHARPS] or held.size() != (1 if w.has("held") else 2):
				bad.append("%s holds %s" % [w["id"], names.keys()])
	check("at least half of them carry Winchesters, the rest Sharps", wins * 2 >= men.size() and wins + sharps == men.size(),
		"%d Winchester, %d Sharps" % [wins, sharps])
	check("each Winchester man holds the real 1886 (1-1.2 m after his build, butt on his butt plate, no baked stick) in both poses; each Sharps man the Sharps",
		bad.is_empty(), "; ".join(bad))
	var shown: int = 0
	for w in men:
		for h in _held(w["folk"]):
			if (h[1] as Node3D).visible and (h[2] as Node3D).is_visible_in_tree():
				shown += 1
	check("every man shows exactly one gun at a time (the one in the pose he stands in)", shown == men.size(), "%d shown" % shown)
	# M3 (FIX THE SHIT 7, founder 2026-12-18: "holding the rifles upside down"): the held gun's own up (+Y: the Sharps' scope, the 1886's
	# bore above its trigger guard, measured in both GLBs) points to the sky in BOTH baked poses. The old hold frame rolled it 180 deg.
	var flipped: Array = []
	var upright: int = 0
	for w in men:
		for h in _held(w["folk"]):
			var up: float = (h[2] as Node3D).global_transform.basis.y.normalized().dot(Vector3.UP)
			if up > 0.5:
				upright += 1
			else:
				flipped.append("%s %s up %.2f" % [w["id"], (h[1] as Node).name, up])
	check("M3: every held rifle is the right way up, scope / sights on top (gun +Y . world up > 0.5, both poses)",
		flipped.is_empty() and upright == men.reduce(func(n: int, w: Dictionary) -> int: return n + (1 if w.has("held") else 2), 0), "%d upright; %s" % [upright, "; ".join(flipped)])
	s.queue_free()
	await get_tree().process_frame


## A ridge that opened before the streamed rifleman mounted: the room's next step puts the men up.
func _late_rifleman() -> void:
	var s: Ep2SessionRoot = _session()
	var c: RiverCoverChamber = s.get_active() as RiverCoverChamber
	await _frame(s)
	for w in c.get_watchers():
		(w["folk"] as Node).queue_free()
	c._watchers.clear()
	c._watchers_spawned = false                      # as if the rifleman had not been in the pack when the ridge was built
	await _frame(s)
	check("a ridge built before the rifleman was there gets all its men on the next step", c.get_watchers().size() == RiverCoverChamber.WATCH_POSTS.size(),
		"%d" % c.get_watchers().size())
	s.queue_free()
	await get_tree().process_frame


## He never shoots back: the Winchester men fire on him as he walks the run, a lever gun's pace apart. Then a gate retry.
func _idle_run() -> void:
	var s: Ep2SessionRoot = _session()
	var c: RiverCoverChamber = s.get_active() as RiverCoverChamber
	s.armory.select(Ep2ArmoryState.REM)
	var bot = BOT.new()
	bot.idle = true
	var shots: Dictionary = {}                       # watcher id -> [shot times]
	var last_hits: Dictionary = {}
	var reached: Dictionary = {}                     # watcher id -> true once he was in that man's reach during the run
	var t: float = 0.0
	while t < 200.0:
		bot.step(c, DT)
		await _frame(s)
		t += DT
		if s.get_active() != c:
			break
		for w in c.get_watchers():
			if bool(w.get("near", false)) and c._beat == RiverCoverChamber.Beat.RUN:
				reached[w["id"]] = float(reached.get(w["id"], 0.0)) + DT
			var n: int = int(w.get("shots", 0))
			if n != int(last_hits.get(w["id"], 0)):
				last_hits[w["id"]] = n
				if not shots.has(w["id"]):
					shots[w["id"]] = []
				(shots[w["id"]] as Array).append(t)
		if int(t / DT) % 300 == 0:
			var st: Array = []
			for w in c.get_watchers():
				st.append("%s:%s:%s:%.0fm" % [w["id"], str(w["gun"]).left(3), w["state"], (w["folk"] as Node3D).global_position.distance_to(c.get_player_position())])
			print("    t=%.0f beat=%s at=%s hp=%s %s" % [t, c.get_beat_name(), c.get_player_position().snapped(Vector3.ONE), c.get("_hearts"), " ".join(st)])
		var win_shots: int = 0
		for w in c.get_watchers():
			if str(w["gun"]) == Ep2ArmoryState.WIN:
				win_shots += (shots.get(w["id"], []) as Array).size()
		if win_shots >= 4 and t > 150.0:
			break
	var win_ids: Array = []
	var gaps: Array = []
	for w in c.get_watchers():
		if str(w["gun"]) == Ep2ArmoryState.WIN and shots.has(w["id"]):
			win_ids.append(w["id"])
			var ts: Array = shots[w["id"]]
			for i in range(1, ts.size()):
				gaps.append(float(ts[i]) - float(ts[i - 1]))
	print("  Winchester men who fired: %s, shot gaps %s, at t=%.1f s" % [win_ids, gaps, t])
	check("the Winchester men fire on him during the run", not win_ids.is_empty(), "no Winchester shot in %.0f s" % t)
	var silent: Array = []
	for id in reached:
		if float(reached[id]) >= 40.0 and not shots.has(id):
			silent.append("%s (%.0f s in reach)" % [id, reached[id]])
	check("the turns go round: every man who had him in reach for 40 s or more fired", silent.is_empty() and reached.size() >= 2,
		"never fired: %s; in reach: %s" % [silent, reached])
	if s.get_active() == c and c._beat == RiverCoverChamber.Beat.RUN:
		c._retry_gate()
		for i in 10:
			await _frame(s)
	var still: bool = true
	for w in c.get_watchers():
		if str(w["gun"]) == Ep2ArmoryState.WIN and str(w["state"]) != "dead":
			var names: Array = []
			for h in _held(w["folk"]):
				names.append(h[0])
			still = still and names.size() == 2 and names.has(Ep2HammerLoadout.HELD_WIN)
	check("after a gate retry the living Winchester men still hold their Winchesters", still)
	s.queue_free()
	await get_tree().process_frame
