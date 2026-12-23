extends Node
## The day-88 river's bears come out of the wood; none of them appears in the open or jumps from one place to another.
## Through the real session (the ridge preset), from the launch, with nobody shooting and the run kept alive:
##  - every bear is first in the world under the trees, with crowns between him and the player;
##  - the trees over him shake for at least 2 s before he is out on the bank;
##  - no bear moves further in a frame than a leap would take him;
##  - they run the bank, leap in, swim and take hold of the Shipment; two bears never hold the same place;
##  - a bow bear stands in front of the brush with the arrow pointing at the player when he looses, and shoots from more than one place;
##  - a round cracking past a bow bear moves him.
## Run: godot --headless --path . res://tests/ep2_ridge_emerge_test.tscn -> "EP2_RIDGE_EMERGE: 11 checks, 0 FAIL"
const BOT := preload("res://tests/ep2_ridge_bot.gd")
const DT := 1.0 / 30.0
const RUN_S := 75.0
const TOP_MPS := 9.5                      # over the ground
const TOP_DROP_MPS := 11.0                # up or down: the end of a leap off the bank

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _ready() -> void:
	print("EP2_RIDGE_EMERGE: the bears come out of the wood")
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	s.armory.restore(Ep2ArmoryState.new().snapshot())
	s.start_playtest(Ep2Playtest.RIDGE)
	var c: RiverCoverChamber = s.get_active() as RiverCoverChamber
	var bot = BOT.new()
	var t: float = 0.0
	while t < 120.0 and not c.is_launched():
		bot.step(c, DT)
		await _step(s, c)
		t += DT
	check("the run launches", c.is_launched())
	c.set_move_input(Vector2.ZERO)
	var seen: Dictionary = {}                 # actor id -> {last, first, shaken, out}
	var open_spawns: Array = []
	var jumps: Array = []
	var quiet: Array = []
	var shared: Array = []
	var bad_aim: Array = []
	var gos: Dictionary = {}
	var states: Dictionary = {}
	var posts: Dictionary = {}
	var loosed: int = 0
	var spooked: String = "never tried"
	t = 0.0
	while t < RUN_S:
		var aiming: Array = c.get_bears().filter(func(b: Dictionary) -> bool: return str(b["state"]) == "archer" and float(b["draw"]) >= RiverCoverChamber.ARCHER_DRAW - DT * 1.5)
		var before: int = c._arrows.size()
		if aiming.size() == 1:
			var a0: Ep2Actor = aiming[0]["actor"]
			var bow: Node3D = a0.get_meta("bow")
			var line: Vector3 = (bow.get_node("Grip") as Node3D).global_position - (bow.get_node("Nock") as Node3D).global_position
			var want: Vector3 = c.get_player_position() - a0.global_position
			var off: float = rad_to_deg(Vector2(line.x, line.z).angle_to(Vector2(want.x, want.z)))
			if absf(off) > 20.0:
				bad_aim.append("%s %.0f deg" % [a0.name, off])
		await _step(s, c)
		t += DT
		if c._arrows.size() > before and aiming.size() == 1:
			loosed += 1
			var who: Ep2Actor = aiming[0]["actor"]
			if not posts.has(who.get_instance_id()): posts[who.get_instance_id()] = []
			var fresh: bool = true
			for p in posts[who.get_instance_id()]:
				if (p as Vector3).distance_to(who.position) < 5.0: fresh = false
			if fresh: (posts[who.get_instance_id()] as Array).append(who.position)
		var holds: Array = []
		for b in c.get_bears():
			if not is_instance_valid(b["actor"]) or bool(b["ridge"]):
				continue
			var a: Ep2Actor = b["actor"]
			var id: int = a.get_instance_id()
			var eye: Vector3 = c.get_player_position() + Vector3(0, c.eye_height, 0)
			if not seen.has(id):
				seen[id] = {"last": a.position, "shaken": 0.0, "out": false}
				if c._wood.cover_at(eye, a.position) < 1:
					open_spawns.append("%s at %s" % [a.name, a.position])
			var rec: Dictionary = seen[id]
			var went: Vector3 = a.position - (rec["last"] as Vector3)
			var moved: float = Vector2(went.x, went.z).length()
			if moved > TOP_MPS * DT + 0.02 or absf(went.y) > TOP_DROP_MPS * DT + 0.02:
				jumps.append("%s %s/%s %.2f m" % [a.name, b["state"], b.get("go", ""), went.length()])
			rec["last"] = a.position
			var from_water: float = Vector2(a.position.x, a.position.z).distance_to(Vector2(c.river_point(c.river_s_of(Vector2(a.position.x, a.position.z))).x, c.river_point(c.river_s_of(Vector2(a.position.x, a.position.z))).z))
			if c._wood.stirring(a.position, 3.0) > 0.4 and not bool(rec["out"]):
				rec["shaken"] = float(rec["shaken"]) + DT
			if from_water < Ep2RiverWood.HEDGE.x and not bool(rec["out"]):
				rec["out"] = true
				if float(rec["shaken"]) < 2.0:
					quiet.append("%s %.1f s" % [a.name, rec["shaken"]])
			gos[str(b.get("go", ""))] = true
			states[str(b["state"])] = true
			if str(b["state"]) == "board":
				if int(b["hold"]) in holds: shared.append(a.name)
				holds.append(int(b["hold"]))
			if spooked == "never tried" and t > 30.0 and str(b["state"]) == "archer" and str(b["go"]) == "stand":
				var mark: Vector3 = a.position + Vector3(0, 3.2, 0)
				c._spook_archers(eye, (mark - eye).normalized())
				spooked = str(b["go"])
	print("  %d bears, %d arrows, %s, %s" % [seen.size(), loosed, gos.keys(), states.keys()])
	check("bears came", seen.size() >= 5, str(seen.size()))
	check("every one of them is first in the world under the trees, out of sight", open_spawns.is_empty(), str(open_spawns))
	check("the trees over him shake for 2 s or more before he is out", quiet.is_empty(), str(quiet))
	check("no bear jumps from one place to another", jumps.is_empty(), str(jumps.slice(0, 5)))
	check("they creep, wait, charge and leap", gos.has("lurk") and gos.has("wait") and gos.has("charge") and gos.has("leap"), str(gos.keys()))
	check("one runs the bank to get at the Shipment", gos.has("flank"))
	check("they swim to it and take hold, each in a place of his own", states.has("swim") and states.has("board") and shared.is_empty(), str(shared))
	check("the arrow points at the player when it is loosed", loosed >= 2 and bad_aim.is_empty(), "%d loosed, %s" % [loosed, bad_aim])
	var moves: int = 0
	for id in posts: moves = maxi(moves, (posts[id] as Array).size())
	check("a bow bear shoots from more than one place", moves >= 2, str(moves))
	check("a round cracking past a bow bear moves him", spooked == "shift", spooked)
	print("EP2_RIDGE_EMERGE: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)


func _step(s: Ep2SessionRoot, c: RiverCoverChamber) -> void:
	c.set_physics_process(false)
	c._health = 3
	c._crate_board = minf(c._crate_board, 2.0)
	s.step(DT)
	s.world_routes.tick(s, DT)
	await get_tree().process_frame
