extends Node
## Gate: the Stockpile's men are never left standing like statues while Lil Blunt can see them.
## Practice shots nearby get a glance over the shoulder and the work goes on; shots into the yard stop them for a moment only, however many
## come; a man seen from far off, or through the Sharps' telescope, is still at work.
##   godot --headless --path . res://tests/ep2_stockpile_alive_test.tscn
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const DT := 0.05
const BONES := ["LeftHand", "RightHand", "Head", "LeftFoot"]
var failures: int = 0
var town: GoldTownChamber
var sp: Node


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	town = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	town.setup(0, [], 0)
	sp = town.get("_stockpile")
	sp.set_process(false)
	sp.hands.rng.seed = 7
	town._beat = town.Beat.TO_BAR
	var by: Vector3 = SITE.xform() * Vector3(-4.0, 0.0, 16.0)
	var street: Vector3 = Vector3(0.0, 0.0, 1.0)
	town._player_pos = by
	for i in 200: sp.tick(DT)

	var quiet: Dictionary = _watch(24.0, 0.0, Vector3.ZERO)
	var practice: Dictionary = _watch(24.0, 2.5, street)
	check("practice shots beside the yard do not stop the work", practice.stopped < 0.02, "%.0f%% of the men's time stopped" % (practice.stopped * 100.0))
	check("...and the gold keeps moving", practice.travel > quiet.travel * 0.5, "%.0f m walked, %.0f m with no shots" % [practice.travel, quiet.travel])
	check("...but they hear it: heads turn to the first shot", practice.glanced >= 4, "%d men" % practice.glanced)

	var into: Vector3 = (SITE.xform() * Vector3(-4.0, 1.2, 0.0) - by - Vector3.UP * 1.6).normalized()
	for i in 700: sp.tick(DT)
	var under: Dictionary = _watch(24.0, 2.5, into)
	check("shots into the yard stop them", under.alarmed >= 6, "%d men" % under.alarmed)
	check("...for a moment only, however many come", under.stopped < 0.35, "%.0f%% of the men's time stopped" % (under.stopped * 100.0))
	check("...and a man who has stopped still moves", under.still < 1.0, "longest %.1f s without a move (%s)" % [under.still, under.who])

	for far in [100.0, 150.0, 200.0]:
		town._player_pos = SITE.FRONT + Vector3(-far * 0.35, 0.0, -far * 0.94)
		var seen: Dictionary = _frames(6.0)
		check("from %d m they are still at work" % int(far), seen.moving >= 6, "%d of %d men move" % [seen.moving, seen.men])
	_meet_the_barrow()
	town.free()
	print("STOCKPILE ALIVE: %s" % ("ALL PASS" if failures == 0 else "%d FAIL" % failures))
	get_tree().quit(1 if failures else 0)


## The foreman, off on an errand, and the hauler with his barrow come nose to nose by the gate: one makes room and both go on.
func _meet_the_barrow() -> void:
	town._player_pos = Vector3(12.0, 0.0, 1440.0)
	var f = sp.hands.by_id.foreman
	var w = sp.by_id["hauler"]
	for i in 6000:
		if f.talk == null and f.errand == null and w.talk == null and w.state == "home": break
		sp.tick(DT)
	sp.hands.send(f, "dude")
	f.path = [Vector3(23.5, 0.0, 1450.3), Vector3(24.9, 0.0, 1452.1)] + f.path.slice(1)
	f.m.stand_at(Vector3(23.80257, 0.0, 1453.455), PI)
	w.folk.stand_at(Vector3(24.1064, 0.0, 1452.516), 0.0)
	sp._s = sp._back.get_closest_offset(w.folk.global_position)
	sp._place_barrow(true)
	var a: Vector3 = f.m.global_position
	var b: Vector3 = w.folk.global_position
	var freed := -1.0
	for i in int(40.0 / DT):
		sp.tick(DT)
		if freed < 0.0 and f.m.global_position.distance_to(a) > 3.0 and w.folk.global_position.distance_to(b) > 1.0:
			freed = i * DT
	check("two men who meet nose to nose by the gate get past each other", freed >= 0.0 and freed < 10.0, "after %.1f s (foreman %.1f m, hauler %.1f m on)" % [freed, f.m.global_position.distance_to(a), w.folk.global_position.distance_to(b)])


func _men() -> Array:
	return (sp.workers.map(func(w) -> Node3D: return w.folk) + sp.hands.hands.map(func(h) -> Node3D: return h.m)).filter(func(m) -> bool: return m.down == "")


func _jobs() -> Array:
	return sp.workers + sp.hands.hands


func _pose(m) -> Array:
	return BONES.map(func(b: String) -> Vector3: return m.skel.global_transform * m.skel.get_bone_global_pose(m.skel.find_bone(b)).origin)


## `seconds` of work with a shot every `every` s from where Lil Blunt stands (0: none), fired along `dir`.
func _watch(seconds: float, every: float, dir: Vector3) -> Dictionary:
	var out := {"who": "", "stopped": 0.0, "travel": 0.0, "glanced": 0, "alarmed": 0, "still": 0.0}
	var glanced := {}
	var alarmed := {}
	var was: Dictionary = {}
	var still: Dictionary = {}
	var next: float = 0.0
	var steps: int = int(seconds / DT)
	for i in steps:
		if every > 0.0 and i * DT >= next:
			next += every
			_shoot(dir)
		sp.tick(DT)
		for j in _jobs():
			if j.alert_t > 0.0:
				alarmed[j.id] = true
				out.stopped += 1.0 / (steps * _jobs().size())
		for m in _men():
			if "glance" in m and absf(m.glance) > 0.1:
				glanced[m] = true
			var now: Array = _pose(m) + [m.global_position]
			if was.has(m):
				var moved: float = 0.0
				for k in BONES.size():
					moved = maxf(moved, (now[k] as Vector3).distance_to(was[m][k]))
				still[m] = 0.0 if moved > 0.0004 else still.get(m, 0.0) + DT
				if still[m] > out.still:
					out.still = still[m]
					out.who = m.id
				out.travel += (now[-1] as Vector3).distance_to(was[m][-1])
			was[m] = now
	out.glanced = glanced.size()
	out.alarmed = alarmed.size()
	return out


func _shoot(dir: Vector3) -> void:
	if sp.has_method("hear_shot"):
		sp.hear_shot(town._player_pos + Vector3.UP * 1.6, dir)
	else:
		sp.notify_danger(town._player_pos)


## The yard's own frames, as the game runs them, with Lil Blunt where he stands.
func _frames(seconds: float) -> Dictionary:
	var first := {}
	var moved := {}
	for i in int(seconds * 30.0):
		sp._process(1.0 / 30.0)
		for m in _men():
			var now: Array = _pose(m)
			if not first.has(m):
				first[m] = now
			for k in BONES.size():
				if ((now[k] as Vector3) - m.global_position).distance_to((first[m][k] as Vector3) - m.global_position) > 0.03:
					moved[m] = true
	return {"moving": moved.size(), "men": _men().size()}
