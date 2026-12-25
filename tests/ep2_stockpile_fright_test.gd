extends Node
## A man of the Stockpile is shot beside the others, in the real town: every man near him has started within a second and a half, not all at
## once and not all alike; one comes to him, others get away from the gun; nobody walks through anybody; and they all go back to work.
## godot --headless --path . res://tests/ep2_stockpile_fright_test.tscn [-- only=<loader|weighmaster|...>]
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const DT := 0.05
const FAR := Vector3(12.0, 0.0, 1440.0)
const NEAR := 6.0                        # m from the shot man
const IN_TIME := 1.5                     # s after the shot
const BACK_BY := 20.0
## [who, bone, where Lil Blunt stands (world), s of work before it]
const SHOTS := [["loader", "Spine01", Vector3(23.0, 0.0, 1456.0), 2.0], ["loader", "Head", Vector3(23.0, 0.0, 1456.0), 31.0],
	["weighmaster", "Hips", Vector3(22.0, 0.0, 1461.5), 17.0], ["hauler", "LeftUpLeg", Vector3(20.5, 0.0, 1452.0), 44.0],
	["breaker", "Head", Vector3(22.0, 0.0, 1455.0), 23.0], ["clerk", "Spine01", Vector3(26.0, 0.0, 1459.0), 38.0],
	["porter", "RightLeg", Vector3(26.0, 0.0, 1459.0), 52.0], ["digger", "Spine01", Vector3(21.5, 0.0, 1465.0), 12.0],
	["carrier", "Head", Vector3(22.0, 0.0, 1461.5), 66.0], ["stacker", "LeftArm", Vector3(21.0, 0.0, 1450.5), 75.0]]
var failures: int = 0
var town: GoldTownChamber
var sp: Node
var yard: Node
var law: Ep2TownLaw
var still: Array = []
var base_props: Array = []
var came: int = 0
var fled: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	var only: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="): only = a.trim_prefix("only=")
	town = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	town.setup(0, [], 0)
	law = town.get_town_law()
	var old: Array = town.get("_stockpile").circles
	base_props = town._town_col["props"].filter(func(c: Array) -> bool: return not c in old)
	for i in SHOTS.size():
		if only in ["", SHOTS[i][0]]:
			_shot(SHOTS[i], 7 + i)
	if only == "":
		check("in most of these shootings somebody comes to him", came >= 6, "%d of %d" % [came, SHOTS.size()])
		check("...and somebody gets away from the gun", fled >= 6, "%d of %d" % [fled, SHOTS.size()])
	town.free()
	print("STOCKPILE FRIGHT: %s" % ("ALL PASS" if failures == 0 else "%d FAIL" % failures))
	get_tree().quit(1 if failures else 0)


func _fresh(day: int) -> void:
	law._set_state("idle")
	law._sentenced = false
	law.retaliation.reset()
	town.return_firearms()
	town._beat = town.Beat.TO_BAR
	town._player_pos = FAR
	var was: Node = town.get("_stockpile")
	was.get_parent().remove_child(was)
	was.free()
	(town._town_col["props"] as Array).assign(base_props)
	sp = load(Ep2Extras.STOCKPILE_WORKERS).new()
	sp.name = "StockpileWorkers"
	town._visuals.add_child(sp)
	town.set("_stockpile", sp)
	sp.set_process(false)
	sp.build(town._town_col["props"], town)
	yard = sp.hands
	yard.rng.seed = day
	sp._rng.seed = day
	yard._errand_t = INF
	still = town._town_col["props"].filter(func(c: Array) -> bool: return not c in sp.circles)


func _fire(m: Node3D, bone: String) -> void:
	var at: Vector3 = m._joint(bone) if bone != "Head" else (m._joint("Head") + m._joint("head_end")) * 0.5
	var from: Vector3 = town._player_pos + Vector3.UP * 1.5
	for i in 25:                                                      # his own line first, else the first that is clear
		var a: float = i * TAU / 24.0
		var eye: Vector3 = from if i == 0 else at + Vector3(sin(a), 0.1, cos(a)) * 3.0
		var dir: Vector3 = (at - eye).normalized()
		if law.trace(eye, dir).get("folk") == m:
			sp.notify_danger(town._player_pos)
			law.player_shot(eye, dir)
			law._set_state("idle")
			return


func _shot(row: Array, day: int) -> void:
	_fresh(day)
	for i in int(float(row[3]) / DT): sp.tick(DT)
	var job: Object = sp.by_id[row[0]] if sp.by_id.has(row[0]) else yard.by_id[row[0]]
	var hurt: Node3D = sp.loss.body(job)
	town._player_pos = row[2]
	var gun: Vector3 = row[2]
	_fire(hurt, row[1])
	print("-- the %s is shot (%s)" % [row[0], hurt.down])
	check("the round lands", hurt.down != "")
	var men: Array = sp.loss.jobs().filter(func(j) -> bool: return sp.loss.body(j).down == "")
	var was: Dictionary = {}
	for j in men:
		var m: Node3D = sp.loss.body(j)
		m.skel.force_update_all_bone_transforms()
		was[j.id] = {"p": m.global_position, "h": m._joint("Head").y, "near": m.global_position.distance_to(hurt.global_position), "gun": m.global_position.distance_to(gun),
			"first": INF, "most": 0.0, "closest": INF, "away": 0.0}
	var tight: float = INF
	var tight_at: String = ""
	var trod: float = INF
	var trod_at: String = ""
	var wall: String = ""
	var back: float = INF
	for i in int(40.0 / DT):
		sp.tick(DT)
		var t: float = (i + 1) * DT
		for a in men.size():
			var j: Object = men[a]
			var m: Node3D = sp.loss.body(j)
			var w: Dictionary = was[j.id]
			var d: float = m.global_position.distance_to(hurt.global_position)
			if t <= BACK_BY:
				m.skel.force_update_all_bone_transforms()
				var moved: float = maxf(absf(m._joint("Head").y - w.h), m.global_position.distance_to(w.p) * 0.4)
				if t <= IN_TIME: w.most = maxf(w.most, moved)
				if moved > 0.04 and w.first == INF: w.first = t
				w.closest = minf(w.closest, d)
				if t < 5.0: w.away = maxf(w.away, m.global_position.distance_to(gun) - w.gun)
			for q in hurt.body_points():
				if m.global_position.distance_to(q) < trod and w.near > 0.6:
					trod = m.global_position.distance_to(q)
					trod_at = "%s in '%s' at %.1f s" % [j.id, j.state, t]
			var p := Vector2(m.position.x, m.position.z)
			var out: float = Ep2GoldTown.collide(p, 0.24, town._town_col["walls"], still).distance_to(p)
			if out > (0.05 if "path" in j else 0.25): wall = "%s in '%s' at %.1f s, %.2f m" % [j.id, j.state, t, out]
			for b in range(a + 1, men.size()):
				var gap: float = m.global_position.distance_to(sp.loss.body(men[b]).global_position)
				if gap < tight:
					tight = gap
					tight_at = "%s and %s at %.1f s" % [j.id, men[b].id, t]
		if back == INF and t > IN_TIME and men.all(func(j) -> bool: return j.alert_t <= 0.0): back = t
	var close: Array = men.filter(func(j) -> bool: return was[j.id].near < NEAR)
	for j in close:
		check("the %s, %.1f m off, has started in time" % [j.id, was[j.id].near], was[j.id].most >= 0.10, "%.2f m, from %.2f s" % [was[j.id].most, was[j.id].first])
	var firsts: Dictionary = {}
	for j in close: firsts[snappedf(was[j.id].first, 0.01)] = true
	check("they do not all start together", close.size() < 2 or firsts.size() >= 2, str(firsts.keys()))
	if men.any(func(j) -> bool: return was[j.id].near > 1.6 and was[j.id].closest < 1.6): came += 1
	if men.any(func(j) -> bool: return was[j.id].away > 0.6): fled += 1
	check("nobody walks through anybody", tight > 0.45, "%.2f m, %s" % [tight, tight_at])
	check("...nor over the man on the ground", trod > 0.40, "%.2f m, %s" % [trod, trod_at])
	check("...nor into a wall", wall == "", wall)
	check("they go back to work", back <= BACK_BY, "%.1f s" % back)
	var last: Dictionary = {}
	for j in men: last[j.id] = [j.state, j.t, sp.loss.body(j).global_position]
	town._player_pos = FAR
	var idle: Array = men.map(func(j) -> String: return j.id)
	for i in int(75.0 / DT):
		sp.tick(DT)
		if i % 10 == 0:
			idle = idle.filter(func(id: String) -> bool:
				var j: Object = sp.by_id[id] if sp.by_id.has(id) else yard.by_id[id]
				return j.state == last[id][0] and sp.loss.body(j).global_position.distance_to(last[id][2]) < 0.05 and j.t >= last[id][1])
	var held: Array = idle.filter(func(id: String) -> bool:
		var j: Object = yard.by_id.get(id)
		return j != null and not j.path.is_empty() or (sp.by_id[id] if j == null else j).alert_t > 0.0)
	check("nobody is stuck on his way or in his fright a minute later", held.is_empty(), "%s (waiting for work: %s)" % [held, idle])
