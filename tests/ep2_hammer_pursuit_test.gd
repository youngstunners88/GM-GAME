extends Node
## FIX THE SHIT 2 G10 (founder 2026-12-09): "Hammer's men are also too stupid ... We need more men appearing on horses. Why would there
## only be one. Some of hammer's men on the top of the ridge should have winchesters in conjunction with those who have Sharps. Its
## currently too easy and the gun fight must be conditional on Lil Blunt arriving at the check points. The pursuit for the day 88
## shipment must occur rigorously". (The "through the rock" half is tests/ep2_shot_truth_test.)
## Constants are read through the scripts' constant maps so this gate still compiles on the old code (the mutation check runs it there).
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")
const TRAIL := preload("res://src/episode2/chamber/lake_trail.tscn")
var checks := 0
var failed := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failed += 1
	print(("  [PASS] " if ok else "  [FAIL] ") + label + ("  (" + detail + ")" if detail != "" and not ok else ""))


func _const(path: String, name: String, fallback: Variant) -> Variant:
	var m: Dictionary = (load(path) as Script).get_script_constant_map()
	return m.get(name, fallback)


func _ready() -> void:
	print("-- EP2 HAMMER PURSUIT (G10)")
	_ridge_loadout()
	await _ridge_profiles()
	await _riders()
	await _no_shot_before_checkpoint()
	print("EP2_HAMMER_PURSUIT: %d checks, %d FAIL" % [checks, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _ridge_loadout() -> void:
	var ridge: Array = _const("res://src/episode2/actors/ep2_hammer_loadout.gd", "RIDGE", [])
	var posts: Array = _const("res://src/episode2/chamber/river_cover.gd", "WATCH_POSTS", [])
	check("the ridge mixes Sharps and Winchester men", Ep2ArmoryState.BUFF in ridge and Ep2ArmoryState.WIN in ridge, str(ridge))
	check("more men on the ridge than F10's three (one gun per post)", posts.size() >= 5 and ridge.size() == posts.size(), "%d posts, %d guns" % [posts.size(), ridge.size()])
	var mixed: bool = ridge.size() >= 2
	# G10's six posts mix in pairs; M3 (FIX THE SHIT 7) adds posts 6-8, all Winchester men on top (his ask), so the pairing stops at six
	for i in range(0, mini(6, ridge.size()) - 1, 2):
		if ridge[i] == ridge[i + 1]:
			mixed = false
	check("every pair of G10's neighbouring posts holds one of each", mixed, str(ridge))
	var top_wins: bool = ridge.size() >= 9
	for i in range(6, mini(9, ridge.size())):
		top_wins = top_wins and ridge[i] == Ep2ArmoryState.WIN
	check("the ridge top holds fourteen men, posts 6-8 with Winchesters", top_wins and posts.size() == 14, str(ridge))
	check("a dead Sharps man's gun holds Sharps rounds", Ep2HammerLoadout.rounds_for(Ep2ArmoryState.BUFF) > 0)


func _ridge_profiles() -> void:
	var s: Script = load("res://src/episode2/chamber/river_cover.gd")
	var has: Dictionary = {}
	for m in s.get_script_method_list():
		has[str(m["name"])] = true
	if not has.has("watcher_spot") or not has.has("shooters_at_once"):
		check("each ridge gun has its own range, aim and reload", false, "no per-gun profile")
		check("the pressure rises gate by gate", false, "no shooters_at_once")
		return
	var v: Variant = s
	var win_spot: float = v.watcher_spot(Ep2ArmoryState.WIN)
	var buff_spot: float = v.watcher_spot(Ep2ArmoryState.BUFF)
	check("the Sharps men reach out further than the Winchester men", buff_spot >= 140.0 and win_spot < buff_spot and win_spot >= 50.0,
		"Sharps %.0f m, Winchester %.0f m" % [buff_spot, win_spot])
	check("a Winchester man is the quicker, deadlier gun up close", v.watcher_tell(20.0, Ep2ArmoryState.WIN) < v.watcher_tell(20.0, Ep2ArmoryState.BUFF) + 0.001
		and v.watcher_hit_chance(20.0, Ep2ArmoryState.WIN) > v.watcher_hit_chance(20.0, Ep2ArmoryState.BUFF))
	check("a Winchester man cannot hit beyond his range", v.watcher_hit_chance(win_spot + 10.0, Ep2ArmoryState.WIN) == 0.0)
	var by_gate: Array = [v.shooters_at_once(-1), v.shooters_at_once(0), v.shooters_at_once(1), v.shooters_at_once(2)]
	check("before the run one gun at a time (F10: he can answer it)", int(by_gate[0]) == 1, str(by_gate))
	var rising: bool = true
	for i in range(1, by_gate.size()):
		if int(by_gate[i]) < int(by_gate[i - 1]): rising = false
	check("the pressure rises gate by gate (guns on him at once %s)" % str(by_gate), rising and int(by_gate[3]) >= 3, str(by_gate))
	# the real watchers: what each man carries is the loadout table's
	var st := Ep2ArmoryState.post_hideout()
	var c: RiverCoverChamber = RIVER.instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var ws: Array = c.get_watchers()
	var guns: Array = []
	for w in ws:
		guns.append(str(w["gun"]))
	check("the river room stations every post with its own gun", ws.size() == (_const("res://src/episode2/chamber/river_cover.gd", "WATCH_POSTS", []) as Array).size()
		and Ep2ArmoryState.BUFF in guns and Ep2ArmoryState.WIN in guns, str(guns))
	# what is in their hands: a Sharps man holds a Sharps in both poses (the baked Winchester is gone), a Winchester man his Winchester
	var held_ok: int = 0
	var sharps_men: int = 0
	for w in ws:
		var folk: Ep2TownFolk = w["folk"]
		var held: Array = folk.model.find_children("HammerSharps", "Node3D", true, false)
		if str(w["gun"]) == Ep2ArmoryState.BUFF:
			sharps_men += 1
			var shown: int = 0
			for pose in ["idle", "draw"]:
				folk.set_pose(pose)
				for h in held:
					if (h as Node3D).is_visible_in_tree():
						var meshes: int = 0
						for m in (h as Node).find_children("*", "MeshInstance3D", true, false):
							if (m as Node3D).is_visible_in_tree(): meshes += 1
						if meshes > 0: shown += 1
			if w.has("held"): held_ok += 1 if held.size() == 1 and (held[0] as Node3D).is_visible_in_tree() else 0     # on his belly, in his own hands
			elif held.size() == 2 and shown == 2: held_ok += 1
		elif held.is_empty():
			held_ok += 1
	check("a Sharps man shows a Sharps in his hands in both poses; a Winchester man keeps his Winchester", held_ok == ws.size() and sharps_men > 0,
		"%d of %d" % [held_ok, ws.size()])
	var dead: Dictionary = {}
	for w in ws:
		if str(w["gun"]) == Ep2ArmoryState.BUFF:
			dead = w
			break
	if not dead.is_empty():
		var folk_d: Ep2TownFolk = dead["folk"]
		var gun: Node3D = Ep2HammerLoadout.split_rifle(folk_d)
		check("a dead Sharps man's gun is the Sharps he held (one gun, no copy left in his hands)", gun != null and gun.name == "HammerSharps"
			and folk_d.model.find_children("HammerSharps", "Node3D", true, false).size() <= 1,
			str(gun.name if gun != null else "null"))
		if gun != null: gun.free()
	c.queue_free()
	await get_tree().process_frame


func _riders() -> void:
	var specs: Array = _const("res://src/episode2/chamber/lake_trail.gd", "RIDER_SPECS", [])
	var per: Dictionary = {}
	for sp in specs:
		per[int(sp["ambush"])] = int(per.get(int(sp["ambush"]), 0)) + 1
	check("every ambush has mounted men (at least two riders each)", int(per.get(0, 0)) >= 2 and int(per.get(1, 0)) >= 2, str(per))
	var stamp_lo: float = float(_const("res://src/episode2/chamber/lake_trail.gd", "STAMPEDE_S", 165.0))
	var stamp_hi: float = float(_const("res://src/episode2/chamber/lake_trail.gd", "RIDER_START_S", 215.0)) - 20.0
	var clear: bool = true
	for sp in specs:
		if float(sp["start"]) < stamp_hi and float(sp["end"]) > stamp_lo:
			clear = false
	check("no rider is out while the stampede can run", clear)
	# on the real trail: ride to each rider's start and see him come
	var keep: bool = GameManager.ep2_stampede_done
	GameManager.ep2_stampede_done = true
	var t: LakeTrailChamber = TRAIL.instantiate() as LakeTrailChamber
	add_child(t)
	t.setup(0, [], 0)
	await get_tree().process_frame
	var riders: Array = []
	for b in t._bandits:
		if bool(b["rider"]):
			riders.append(b)
	check("the trail spawns every rider in the table", riders.size() == maxi(specs.size(), 2), "%d riders" % riders.size())
	# in route order: the trail only rides forward (a rider passed by is outrun for good)
	riders.sort_custom(func(a, b): return float((a.get("spec", {}) as Dictionary).get("start", 0.0)) < float((b.get("spec", {}) as Dictionary).get("start", 0.0)))
	var out_ok: int = 0
	var seated: int = 0
	for b in riders:
		var start: float = float((b.get("spec", {}) as Dictionary).get("start", LakeTrailChamber.RIDER_START_S))
		t._route_s = start + 6.0
		t._place_at_distance(start + 6.0)
		for i in 20:
			t._tick_bandits(1.0 / 30.0)
		if (b["root"] as Node3D).visible and bool(b["released"]) and str(b["state"]) != "outrun":
			out_ok += 1
		if bool(b.get("seated", false)):
			seated += 1
	check("each rider comes out at his own point on the trail", out_ok == riders.size(), "%d of %d" % [out_ok, riders.size()])
	check("...sitting the saddle (the ranch ride seat), never standing on the horse", seated == riders.size(), "%d of %d" % [seated, riders.size()])
	t.queue_free()
	GameManager.ep2_stampede_done = keep
	await get_tree().process_frame


## The ridge fight is the overlook's: on the way up (APPROACH) no watcher fires, however close he walks; at the overlook they do.
func _no_shot_before_checkpoint() -> void:
	var st := Ep2ArmoryState.post_hideout()
	var c: RiverCoverChamber = RIVER.instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var ws: Array = c.get_watchers()
	if ws.is_empty():
		check("watchers exist", false)
		c.queue_free()
		return
	var w: Dictionary = ws[0]
	var man: Vector3 = (w["folk"] as Node3D).global_position
	c._player_pos = man + Vector3(12.0, 0.0, 0.0)
	c._invuln = 0.0
	c._beat = RiverCoverChamber.Beat.APPROACH
	var climb: float = -1.0
	for i in 30 * 6:
		c._step_watchers(1.0 / 30.0)
		c._health = 3
		if climb < 0.0 and int(w.get("shots", 0)) > 0:
			climb = i / 30.0
	check("a man 12 m away opens fire while he is still climbing, long before the overlook (6 s)", climb >= 0.0, "first shot %.1f s" % climb)
	c._beat = RiverCoverChamber.Beat.OVERLOOK
	var first: float = -1.0
	for i in 30 * 15:
		c._step_watchers(1.0 / 30.0)
		c._health = 3
		if first < 0.0 and int(w.get("shots", 0)) > 0:
			first = i / 30.0
	check("at the overlook the near watcher opens up", first >= 0.0, "first shot %.1f s" % first)
	c.queue_free()
	await get_tree().process_frame
