extends Node
## The Stockpile's eleven men shot, in the real town through the real law: wounded, killed, what they held, the arrest and the cell, the
## body on the ground, a man shot half way through an errand, and ten minutes of the yard's work after each of them goes down.
## godot --headless --path . res://tests/ep2_stockpile_wounds_test.tscn [-- only=<hits|jail|held|errand|work|rollback|voice> [part=<i>/<n>]]
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const DT := 0.05
const FAR := Vector3(12.0, 0.0, 1440.0)
const MEN := ["breaker", "loader", "hauler", "weighmaster", "carrier", "foreman", "clerk", "porter", "digger", "barrowman", "stacker"]
var failures: int = 0
var checks: int = 0
var town: GoldTownChamber
var sp: Node
var yard: Node
var law: Ep2TownLaw
var still: Array = []
var base_props: Array = []
var part := Vector2i(0, 1)


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	var only: String = ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.trim_prefix("only=")
		elif a.begins_with("part="):
			var bits: PackedStringArray = a.trim_prefix("part=").split("/")
			part = Vector2i(int(bits[0]), int(bits[1]))
	town = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	town.setup(0, [], 0)
	law = town.get_town_law()
	var old: Array = town.get("_stockpile").circles
	base_props = town._town_col["props"].filter(func(c: Array) -> bool: return not c in old)
	if only in ["", "hits"]: _hits()
	if only in ["", "jail"]: _jail()
	if only in ["", "held"]: _held()
	if only in ["", "errand"]: _errand()
	if only in ["", "work"]: _work()
	if only in ["", "rollback"]: _rollback()
	if only in ["", "voice"]: _voice()
	town.free()
	print("STOCKPILE WOUNDS: %s (%d checks)" % ["ALL PASS" if failures == 0 else "%d FAIL" % failures, checks])
	get_tree().quit(1 if failures else 0)


## A new crew in the same town, the law with nothing on its mind.
func _fresh(day: int = 7) -> void:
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
	still = town._town_col["props"].filter(func(c: Array) -> bool: return not c in sp.circles)


func _job(id: String) -> Object:
	return sp.by_id[id] if sp.by_id.has(id) else yard.by_id[id]


func _body(id: String) -> Node3D:
	return sp.loss.body(_job(id))


func _run(seconds: float, until: Callable = Callable()) -> bool:
	for i in int(seconds / DT):
		if until.is_valid() and until.call():
			return true
		sp.tick(DT)
	return until.is_valid() and bool(until.call())


## A round at `m` from the first side that has a clear line to him. `bone` is what it is aimed at.
func _shoot(m: Node3D, bone: String, gun: String = "rifle") -> Dictionary:
	var at: Vector3 = m._joint(bone) if bone != "Head" else (m._joint("Head") + m._joint("head_end")) * 0.5
	var out: Dictionary = {"kind": "miss"}
	for i in 24:
		var a: float = m.rotation.y + i * TAU / 24.0
		var eye: Vector3 = at + Vector3(sin(a), 0.12, cos(a)) * (1.4 if gun == "pick" else 5.0)
		var dir: Vector3 = (at - eye).normalized()
		var see: Dictionary = law.trace(eye, dir)
		if see.get("folk") != m or see.get("part") == "head" and bone != "Head":      # not through his face when it is his arm that is meant
			continue
		match gun:
			"pick": out = law.melee_swing(eye, dir, 2.2)
			"gatling": law.player_shot(eye, dir); out = law.last_shot
			_: out = law.player_shot(eye, dir)
		return out
	return out


## The cell, without the walk there: long enough for the yard to be put right, then out again.
func _serve() -> void:
	var before: int = sp.loss.tidied
	law._enter_cell()
	for i in int(9.0 / DT):
		law.step(DT)
		sp.tick(DT)
		if sp.loss.tidied > before:
			break
	law._set_state("idle")


# ---------------------------------------------------------------- hits
func _hits() -> void:
	print("-- every man can be wounded and killed")
	_fresh()
	_run(5.0)
	for i in MEN.size():
		var id: String = MEN[i]
		var m: Node3D = _body(id)
		var gun: String = ["rifle", "pick", "gatling"][i % 3]
		var aim: String = ["Spine01", "RightUpLeg", "LeftArm", "Hips"][i % 4]
		_run(12.0, func() -> bool: return sp.fright.acting.is_empty())      # he is back at his work
		law._set_state("idle")
		var marks: int = law.blood_events
		var hit: Dictionary = _shoot(m, aim, gun)
		check("%s is hit by the %s" % [id, gun], hit.get("kind", "") == "hand" and hit.get("folk") == m, str(hit.get("kind")))
		check("...and wounded, not killed", m.down == "hurt", "%s, in the %s" % [m.down, m.wound.get("part", "-")])
		check("...he bleeds where it landed", law.blood_events > marks and not m.wound.is_empty() and m.wound_at().distance_to(hit.point) < 0.16,
			"%.2f m from the round" % (m.wound_at().distance_to(hit.point) if not m.wound.is_empty() else INF))
		check("...he cries out in his own voice", sp.loss.last_cry == "yard_hurt_" + sp.voice.voice_of(m), sp.loss.last_cry)
		check("...the Sheriff comes for Lil Blunt", law.law_state != "idle", law.law_state)
		var state: String = _job(id).state
		_run(6.0)
		check("...he stops work and goes down holding it", _job(id).state == state and m.clip == "Sit" and _joint_h(m, "Hips") < 0.35 and m.held_wound() < 0.28,
			"%s, hips %.2f m, hand %.2f m from it" % [m.clip, _joint_h(m, "Hips"), m.held_wound()])
		law._set_state("idle")
		hit = _shoot(m, "Spine01")
		check("%s: a second round kills him" % id, m.down == "dead", m.down)
		check("...and that is the cell too", law.law_state != "idle")
		check("...he has a dying breath", sp.loss.last_cry == "yard_dying_" + sp.voice.voice_of(m), sp.loss.last_cry)
		_run(6.0)
		_lies(id, m)
	_fresh()
	for id in ["weighmaster", "digger"]:
		law._set_state("idle")
		_shoot(_body(id), "Head")
		check("%s: one round in the head kills" % id, _body(id).down == "dead", _body(id).down)
		_run(5.0)
		_lies(id, _body(id))
	var was: int = sp.loss.dead_count
	law._set_state("idle")
	_shoot(_body("digger"), "Spine01")
	check("a round into a dead man kills nobody and jails nobody", sp.loss.dead_count == was and law.law_state == "idle")
	_fresh()
	for row in [["porter", "Hips"], ["clerk", "Spine01"], ["loader", "LeftForeArm"], ["stacker", "RightLeg"]]:
		law._set_state("idle")
		_shoot(_body(row[0]), row[1])
		var hurt: Node3D = _body(row[0])
		_run(4.0)
		hurt.patch_up(SITE.xform() * Vector3(0.0, 0.0, 12.0), 0.0)
		var band: MeshInstance3D = hurt.find_child("Bandage", true, false) as MeshInstance3D
		var off: float = INF
		if band != null:                                              # in the bone's own frame: the attachment only moves on drawn frames
			off = (hurt.skel.global_transform * hurt.skel.get_bone_global_pose(hurt.skel.find_bone(hurt.wound.bone)) * band.mesh.get_aabb().get_center()).distance_to(hurt.wound_at())
		check("a wound in the %s is bandaged where it is" % hurt.wound.part, off < 0.30, "%.2f m off" % off)
	_fresh()
	_run(1.0)
	var inside: Node3D = _body("porter")
	var chest: Vector3 = inside._joint("Spine01")
	var behind: Vector3 = SITE.xform() * Vector3(-3.0, 1.2, -12.0)
	check("the shed's back wall stops a round", law.trace(behind, (chest - behind).normalized()).get("folk") != inside)


func _joint_h(m: Node3D, bone: String) -> float:
	return m._joint(bone).y - SITE.ground(m.global_position)


func _lies(id: String, m: Node3D) -> void:
	var low: float = INF
	var high: float = -INF
	for p in Ep2SpatialFit.skinned_points(m, 5):
		var g: float = SITE.ground(p)
		low = minf(low, p.y - g)
		high = maxf(high, p.y - g)
	check("%s lies on the ground" % id, m.landed and absf(low) < 0.06 and high < 0.62, "from %.2f to %.2f m above it" % [low, high])
	var worst: float = 0.0
	for p in m.body_points():
		var q := Vector2(p.x, p.z)
		worst = maxf(worst, Ep2GoldTown.collide(q, 0.1, town._town_col["walls"], still).distance_to(q))
	check("...not in a wall or a post", worst < 0.03, "%.2f m in" % worst)
	check("...in his own blood", sp.loss._pooled.has(m))
	var at: Vector3 = m._joint("Hips")
	_run(1.0)
	check("...and does not stir", at.distance_to(m._joint("Hips")) < 0.001)


# ---------------------------------------------------------------- the arrest, all of it
func _jail() -> void:
	for how in ["hurt", "dead"]:
		print("-- %s: the walk to the cell and back" % how)
		_fresh()
		_run(3.0)
		var m: Node3D = _body("loader")
		town._player_pos = m.global_position + Vector3(-5.0, 0.0, 0.0)
		var free_before: int = law.release_count
		_shoot(m, "Head" if how == "dead" else "RightUpLeg")
		check("he is %s" % how, m.down == how, m.down)
		var got: bool = _town(150.0, func() -> bool: return law.is_in_cell())
		check("the Sheriff walks him to the cell", got and law.player_in_cell(), law.law_state)
		check("...his irons are taken", town.armory.firearms_confiscated)
		_town(12.0, func() -> bool: return false)
		check("the yard is put right while he sits there", sp.loss.tidied == 1)
		if how == "dead":
			check("the dead man has been carried off", m.gone and not m.visible)
		else:
			check("the wounded man sits by the shed with a bandage on", m.resting and m.visible and m.find_child("Bandage", true, false) != null and m.clip == "Sit")
			var q := Vector2(m.global_position.x, m.global_position.z)
			check("...in nobody's way", Ep2GoldTown.collide(q, 0.12, town._town_col["walls"], still).distance_to(q) < 0.03)
		check("somebody else has his job", _body("loader") != m and _body("loader").down == "")
		check("he serves the time and is let go", _town(200.0, func() -> bool: return law.release_count > free_before and law.law_state == "idle"), law.law_state)
		var there: Vector3 = m.global_position
		_run(60.0)
		check("...and nothing about the man has changed", m.down == how and m.global_position.distance_to(there) < 0.01 and sp.loss.tidied == 1,
			"%s, %.2f m, put right %d times" % [m.down, m.global_position.distance_to(there), sp.loss.tidied])


func _town(seconds: float, until: Callable) -> bool:
	for i in int(seconds / DT):
		if until.call():
			return true
		town.step(DT)
		sp.tick(DT)
	return bool(until.call())


# ---------------------------------------------------------------- what he was holding
func _held() -> void:
	print("-- nothing vanishes or hangs in the air")
	var rows: Array = [
		["digger", "his shovel", func() -> bool: return yard.shovels.digger.held > 0.9 and yard.shovels.digger.t > 1.2, func() -> Node3D: return yard.shovels.digger.node],
		["stacker", "his pickaxe", func() -> bool: return yard.shovels.stacker.held > 0.9, func() -> Node3D: return yard.shovels.stacker.node],
		["barrowman", "the dirt barrow", func() -> bool: return yard.by_id.barrowman.state == "push" and yard.barrow.s > 3.0, func() -> Node3D: return yard.barrow.node],
		["hauler", "the ore barrow", func() -> bool: return sp.by_id["hauler"].state == "push" and sp._s > 1.5, func() -> Node3D: return sp.barrow],
		["porter", "the gold bar", func() -> bool: return not yard._held.is_empty() and yard.by_id.porter.path.size() > 0, func() -> Node3D: return yard._held.node],
		["carrier", "the ore box", func() -> bool: return sp.by_id["carrier"].state == "lug" and sp.by_id["carrier"].n >= 1, func() -> Node3D: return sp.box],
		["breaker", "the boulder", func() -> bool: return sp.by_id["breaker"].state == "to_block", func() -> Node3D: return sp.boulder],
		["breaker", "the sledge", func() -> bool: return sp.by_id["breaker"].state == "swing" and sp.by_id["breaker"].n >= 1, func() -> Node3D: return sp.sledge],
		["loader", "his piece of ore", func() -> bool: return sp.by_id["loader"].state == "turn", func() -> Node3D: return sp.ore.at_stage("hands")[0].node],
		["clerk", "the tally sheet", func() -> bool: return yard.by_id.clerk.errand != null and yard.by_id.clerk.m.speed > 0.8, func() -> Node3D: return yard._paper],
		["foreman", "the spare hammer", func() -> bool: return yard.by_id.foreman.errand != null and yard.by_id.foreman.m.speed > 0.8, func() -> Node3D: return yard._spare]]
	for i in rows.size():
		var row: Array = rows[i]
		_fresh(11 + i)
		if row[0] == "clerk":
			_run(6.0)
			yard._paper.show()
			yard.send(yard.by_id.clerk, "minister")
		elif row[0] == "foreman":
			yard._spare_held = 1.0
			yard.by_id.foreman.node = "post_right"
			yard.by_id.foreman.m.stand_at(yard._w(yard.NODES.post_right), 0.0)
			yard.send(yard.by_id.foreman, "rich")
		var got: bool = _run(400.0, row[2])
		var thing: Node3D = (row[3] as Callable).call() if got else null
		check("%s has hold of %s" % [row[0], row[1]], got)
		if not got:
			continue
		var m: Node3D = _body(row[0])
		_shoot(m, "Spine01")
		var made: int = sp.ore.made
		_run(4.0)
		var low: float = _lowest(thing) - SITE.ground(thing.global_position)
		check("...it is on the ground by him when he is shot", m.down == "hurt" and thing.is_visible_in_tree() and absf(low) < 0.09 and thing.global_position.distance_to(m.global_position) < 2.2,
			"%s, %.2f m off the ground, %.1f m from him" % [m.down, low, thing.global_position.distance_to(m.global_position)])
		var rest: Vector3 = thing.global_position
		_run(2.0)
		check("...and lies still", rest.distance_to(thing.global_position) < 0.002)
		_all_there(made)
		_serve()
		check("...the yard has it back in its place", sp.loss.loose.is_empty() and yard._held.is_empty() and yard._spare_held <= 0.0 and not yard._paper.visible and sp._box_on)
		_all_there(sp.ore.made)


func _all_there(_made: int) -> void:
	var bars: int = yard._pile_bars(0).size() + yard._pile_bars(1).size() + int(not yard.on_plate.is_empty()) + int(not yard._held.is_empty())
	check("...every bar and every piece of ore is somewhere", bars == yard.BARS and sp.ore.accounted_for(), "%d bars" % bars)


func _lowest(n: Node3D) -> float:
	var low: float = INF
	for mi: MeshInstance3D in ([n] if n is MeshInstance3D else []) + n.find_children("*", "MeshInstance3D", true, false):
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		for v in mi.mesh.get_faces():
			low = minf(low, (mi.global_transform * v).y)
	return low


# ---------------------------------------------------------------- shot on an errand
func _errand() -> void:
	for row in [["clerk", "minister", "talk"], ["foreman", "rich", "talk"], ["foreman", "dude", "talk"], ["clerk", "minister", "out"]]:
		print("-- the %s is shot on his way to the %s (%s)" % row)
		_fresh()
		_run(6.0)
		var h = yard.by_id[row[0]]
		if row[0] == "clerk": yard._paper.show()
		if row[1] == "rich": yard._spare_held = 1.0
		yard.send(h, row[1])
		var e = h.errand
		var there: bool = false
		for i in int(420.0 / DT):
			there = e.phase == "talk" and e.said > 3.0 if row[2] == "talk" else h.m.position.x < 4.0
			if there: break
			sp.tick(DT)
			town._tick_minister(DT)
		check("he gets that far", there, "%s %s" % [e.phase, h.m.position])
		var m: Node3D = h.m
		var hit: Dictionary = _shoot(m, "Spine01")
		check("he can be hit there", hit.get("kind", "") == "hand" and m.down == "hurt", str(hit.get("kind")))
		check("...his errand is over", h.errand == null and h.path.is_empty())
		if row[1] == "minister": check("...and Mike Dean is free of him", town.minister_caller == Vector3.INF)
		if row[1] == "dude": check("...and Dude is free of him", town._stable_yard.caller == Vector3.INF)
		check("...the Sheriff comes", law.law_state != "idle")
		law._set_state("idle")
		_run(4.0)
		_shoot(m, "Spine01")
		_run(5.0)
		check("...killed where he sits", m.down == "dead" and m.landed, m.down)
		if town._people != null and m.position.x < 18.0:
			check("...and the town walks round him", town._people.keep_clear.has("yard_" + row[0]) and not yard.out_and_about().is_empty())
		_serve()
		check("...gone when Lil Blunt is let out", m.gone and not town._people.keep_clear.has("yard_" + row[0]))
		var bad: Array = _busy(120.0)
		check("...and the yard works on", bad.is_empty(), str(bad))


# ---------------------------------------------------------------- the work goes on
## Runs the yard and names every man who stands stuck, walks into somebody or into a wall.
func _busy(seconds: float) -> Array:
	var bad: Dictionary = {}
	var same: Dictionary = {}
	var stuck: Dictionary = {}
	for i in int(seconds / DT):
		sp.tick(DT)
		if i % 4 != 0:
			continue
		var up: Array = sp.loss.jobs().filter(func(j) -> bool: return sp.loss.body(j).down == "")
		for k in up.size():
			var j: Object = up[k]
			var m: Node3D = sp.loss.body(j)
			var sign: String = "%s %s %s %s" % [j.state, j.get("node"), j.talk != null, Vector2(snappedf(m.position.x, 0.3), snappedf(m.position.z, 0.3))]
			if same.get(j.id, ["", 0.0])[0] != sign:
				same[j.id] = [sign, 0.0]
			same[j.id][1] += DT * 4.0
			if same[j.id][1] > 75.0:
				bad["%s stands in '%s'" % [j.id, j.state]] = i * DT
			if j.get("errand") != null and yard.ERRAND.hushed(town):
				continue                                                  # he keeps out of the street while the Sheriff is at it
			var held_up: bool = m.speed < 0.02 and (j.state in ["push", "home", "round"] or "path" in j and not j.path.is_empty())
			stuck[j.id] = float(stuck.get(j.id, 0.0)) + DT * 4.0 if held_up else 0.0
			if stuck[j.id] > 15.0:
				bad["%s is held up in '%s'" % [j.id, j.state]] = i * DT
			var q := Vector2(m.position.x, m.position.z)
			if Ep2GoldTown.collide(q, 0.24, town._town_col["walls"], still).distance_to(q) > (0.05 if "path" in j else 0.25):      # the ore line works bent over its block and scale
				bad["%s is in a wall in '%s'" % [j.id, j.state]] = i * DT
			for o in range(k + 1, up.size()):
				if m.position.distance_to(sp.loss.body(up[o]).position) < 0.45:
					bad["%s walks into %s" % [j.id, up[o].id]] = i * DT
			for r in sp.loss.jobs():
				var rm: Node3D = sp.loss.body(r)
				if rm.resting and m.position.distance_to(rm.position) < 0.4:
					bad["%s treads on a wounded man" % j.id] = i * DT
	return bad.keys()


func _work() -> void:
	print("-- ten minutes after each man goes down")
	for i in MEN.size():
		if i % part.y != part.x:
			continue
		var id: String = MEN[i]
		_fresh(20 + i)
		_run(20.0 + 13.0 * i)
		var kill: bool = i % 2 == 0
		var m: Node3D = _body(id)
		law._set_state("idle")
		_shoot(m, "Head" if kill else "LeftUpLeg")
		check("%s goes down (%s)" % [id, m.down], m.down == ("dead" if kill else "hurt"))
		var held: Array = _busy(60.0)
		check("...the others look, and get on without him", held.is_empty(), str(held))
		_serve()
		var ore: int = sp.ore.made
		var sheets: int = yard.sheets * yard.BARS + yard.page
		var dirt: int = yard.stacked
		held = _busy(600.0)
		check("...ten minutes with nobody stuck", held.is_empty(), str(held))
		check("...ore is broken, bars are weighed and rock is picked clean", sp.ore.made - ore >= 8 and yard.sheets * yard.BARS + yard.page - sheets >= 4 and yard.stacked - dirt >= 10,
			"%d pieces, %d bars, %d blows of the pick" % [sp.ore.made - ore, yard.sheets * yard.BARS + yard.page - sheets, yard.stacked - dirt])
	if part.x == 0:
		print("-- one after another until nobody is left")
		_fresh(3)
		for i in MEN.size():
			law._set_state("idle")
			var up: Array = sp.loss.men_up()
			var m: Node3D = sp.loss.body(up[(i * 5) % up.size()])
			var id: String = up[(i * 5) % up.size()].id
			_shoot(m, "Head" if i % 2 == 0 else "Hips")
			_run(3.0)
			_serve()
			var held: Array = _busy(90.0)
			check("%d men left (the %s went): nobody is stuck" % [sp.loss.men_up().size(), id], m.down != "" and held.is_empty(), str(held))


func _rollback() -> void:
	print("-- a lost fight in town is started again")
	_fresh()
	_run(300.0, func() -> bool: return sp.by_id["carrier"].state == "lug")
	var m: Node3D = _body("carrier")
	_shoot(m, "Spine01")
	_run(0.2)
	town.clear_attempt_fx()
	check("nobody is left half way down and nothing hangs in the air", m.resting and sp.loss.loose.is_empty() and sp._box_on and not sp.loss.waiting)
	check("...and the shot is not forgotten", m.down == "hurt")
	var bad: Array = _busy(120.0)
	check("...the yard works on", bad.is_empty(), str(bad))


# ---------------------------------------------------------------- what they say
func _voice() -> void:
	print("-- the rows and errands are heard")
	_fresh()
	var ids: Array = Ep2TownVoiceBank.LINES.keys().filter(func(k: String) -> bool: return k.begins_with("yard_"))
	var mute: Array = ids.filter(func(k: String) -> bool: return Ep2TownVoiceBank.stream(k) == null)
	check("every line is recorded", ids.size() == 191 and mute.is_empty(), "%d lines, without a take: %s" % [ids.size(), mute])
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/town-audio.json"))
	var own: Dictionary = {}
	for who in d.voices:
		if who.begins_with("yard_"): own[d.voices[who].voice_id] = who
	var shared: Array = d.voices.keys().filter(func(k: String) -> bool: return not k.begins_with("yard_") and own.has(d.voices[k].voice_id))
	check("eleven men, eleven voices, none of them anybody else's", own.size() == 11 and shared.is_empty(), str(shared))
	var man := {"chase_digger": ["foreman", "digger"], "chase_stacker": ["foreman", "stacker"], "chase_breaker": ["foreman", "breaker"], "row_scale": ["foreman", "weighmaster"],
		"light_bar": ["clerk", "porter"], "book": ["foreman", "clerk"], "chat_dirt": ["digger", "barrowman"]}
	for topic in man:
		var men: Array = man[topic].map(_body)
		town._player_pos = men[0].global_position + Vector3(0.0, 0.0, 3.0)
		var takes: Array = []
		var steady: bool = true
		var whole: bool = true
		for n in 4:
			sp.voice.log.clear()
			yard._open_talk(men, topic, men[0].global_position + Vector3.UP, true)
			var talk = yard.talks[-1]
			var due: float = 0.0
			for id in talk.lines: due += Ep2TownVoiceBank.stream(id).get_length() + Ep2Speech.GAP
			var t: float = 0.0
			while not talk.over and t < 40.0:
				talk.step(DT)
				t += DT
			steady = steady and absf(t - due) < DT * 5.0
			whole = whole and talk.lines.size() >= 3 and sp.voice.log == talk.lines
			takes.append(talk.lines[0])
			yard.talks.clear()
		check("%s: every line is heard, in turn" % topic, whole)
		check("...each man has the floor for as long as his line lasts", steady)
		check("...and no row is the same as the last", range(1, takes.size()).all(func(i: int) -> bool: return takes[i] != takes[i - 1]), str(takes))
	var two: Array = [_body("foreman"), _body("digger")]
	var heard := func() -> int:
		sp.voice.log.clear()
		yard._open_talk(two, "chase_digger", two[0].global_position, true)
		yard.talks[-1].step(DT)
		yard.talks.clear()
		return sp.voice.log.size()
	town._player_pos = two[0].global_position + Vector3(0.0, 0.0, 40.0)
	check("nothing is heard from forty metres off", heard.call() == 0)
	town._player_pos = two[0].global_position + Vector3(0.0, 0.0, 3.0)
	sp.voice.quiet = true
	check("...nor over a scene of the story", heard.call() == 0)
	sp.voice.quiet = false
	town._beat = town.Beat.DRAW
	check("...nor over the draw", heard.call() == 0)
	town._beat = town.Beat.TO_BAR
	check("...and is heard again afterwards", heard.call() == 1)
	yard._open_talk(two, "chase_digger", two[0].global_position, true)
	sp.voice.quiet = true
	sp.voice.step()
	check("a scene that begins cuts him short", not sp.voice._mouths[two[0]].playing)
	sp.voice.quiet = false
	yard.talks[-1].close()
	yard.talks.clear()
	two[0].id = "breaker"
	check("a man in another's job does not speak with his voice", heard.call() == 0)
	two[0].id = "foreman"
	for row in [["clerk", "minister"], ["foreman", "rich"], ["foreman", "dude"]]:
		_fresh()
		_run(6.0)
		var h = yard.by_id[row[0]]
		yard.send(h, row[1])
		var e = h.errand
		for i in int(420.0 / DT):
			if e.phase == "leave" or h.errand == null: break
			if e.phase == "talk": town._player_pos = h.m.global_position + Vector3(0.0, 0.0, 7.0) if row[1] != "minister" else h.m.global_position + Vector3(8.0, 0.0, 0.0)
			sp.tick(DT)
			town._tick_minister(DT)
			if row[1] == "dude": town._stable_yard.step(DT, town._player_pos)
		var his: Array = e.lines if e.deal == null else e.deal.lines
		var spoken: Array = sp.voice.log.filter(func(id: String) -> bool: return id.begins_with("yard_errand_"))
		if e.deal != null: check("...and Dude answers every one of them", sp.voice.log.slice(-6) == [his[0], "dude_ranch_02", his[1], his[2], "dude_ranch_10", "dude_ranch_11"], str(sp.voice.log.slice(-7)))
		check("the %s has his say to the %s" % [row[0], row[1]], his.size() == 3 and spoken.slice(-3) == his and e.met, "%s, heard %s" % [e.phase, sp.voice.log])
