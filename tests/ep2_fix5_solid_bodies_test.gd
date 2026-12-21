extends Node
## FIX THE SHIT 5 K2 (founder 2026-12-15, image1): "Now Inferno walks through the fucking box. I also noticed that he walked
## through the horse. Set the fucking convention that none of the characters can walk through each other ... the bears walked
## through Lil Blunt when attacking him." Gates the Ep2Actor solid-body convention:
##   1. a walking actor never ends a frame inside an obstacle or a body (unit, open floor);
##   2. walking TO someone he stops at contact (the bear rule);
##   3. the real hideout: Inferno's EXIT walk from his rest mark to the door never enters his seat crate or any room blocker.
## Run: godot --headless res://tests/ep2_fix5_solid_bodies_test.tscn
const SMELT := preload("res://src/episode2/chamber/smelting_facility.tscn")
var failures := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail if not ok else ""])
	if not ok:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	print("EP2 FIX5 SOLID BODIES:")
	# --- 1 + 2: a bare actor on open floor -----------------------------------------------------------------------
	var a := Ep2Actor.new()
	add_child(a)
	a.body_radius = 0.5
	a.position = Vector3(0.0, 0.0, 0.0)
	a.obstacles = [[Vector2(0.0, 4.0), 0.8]]                 # a crate dead ahead on the line to the goal
	a.walk_to(Vector3(0.0, 0.0, 8.0), 2.5)
	var worst: float = 0.0
	for i in 60 * 8:
		a.step(1.0 / 60.0)
		worst = maxf(worst, (0.8 + 0.5) - Vector2(a.position.x, a.position.z).distance_to(Vector2(0.0, 4.0)))
	check("walking past a crate on its line he goes ROUND it (never inside)", worst <= 0.02, "deepest %.2f m" % worst)
	check("and still reaches the far side", a.position.z > 7.0, str(a.position))
	var bear := Ep2Actor.new()
	add_child(bear)
	bear.body_radius = 0.75
	bear.position = Vector3(10.0, 0.0, 0.0)
	var hero := Vector2(10.0, 6.0)
	bear.bodies = [[hero, 0.35]]
	bear.walk_to(Vector3(hero.x, 0.0, hero.y), 6.0)            # a charge straight at Lil Blunt
	var closest: float = 99.0
	for i in 60 * 3:
		bear.step(1.0 / 60.0)
		closest = minf(closest, Vector2(bear.position.x, bear.position.z).distance_to(hero))
	check("a charging bear stops at contact - he never walks through Lil Blunt", closest >= 0.35 + 0.75 - 0.03, "closest %.2f m" % closest)
	check("and he does get there (contact, not a stand-off)", closest <= 0.35 + 0.75 + 0.2, "closest %.2f m" % closest)

	# --- 3: the real hideout ------------------------------------------------------------------------------------
	var c = SMELT.instantiate()
	add_child(c)
	c.intro_film = false
	c.setup(0, [], 0)
	await get_tree().process_frame
	for i in 60 * 2:
		c.step(1.0 / 60.0)
	check("his seat crate is a solid of the room", c._seat_blocker_i >= 0 and (c._blockers[c._seat_blocker_i][0] as Vector2).distance_to(c.SEAT_CENTRE) < 0.01)
	c._ensure_room()
	c._stand_t = 99.0
	c._bull.position = c.BULL_REST
	c._enter_fps()
	c._player_pos = Vector3(0.0, 0.0, 2.0)
	c._beat = c.Beat.EXIT
	c._hold = 0.0
	var start: Vector3 = c._bull.position
	var deepest: float = 0.0
	var where: String = ""
	var seat_in: float = 0.0
	# His rest mark stands him against the crate by his bench (he leans on it): that start contact is the dressing, not a walk.
	# What is gated is the WALK: no blocker is ever entered deeper than it was touched at the start.
	var start_pen: Dictionary = {}
	for j in c._blockers.size():
		var o0: Array = c._blockers[j]
		start_pen[j] = maxf(0.0, (float(o0[1]) + c._bull.body_radius) - Vector2(start.x, start.z).distance_to(o0[0]))
	for i in 60 * 10:
		c._follow_player_in_fps(1.0 / 60.0)
		c._blockers[c._bull_blocker_i] = [Vector2(c._bull.position.x, c._bull.position.z), 1.5]
		c._bull.step(1.0 / 60.0)
		var bp := Vector2(c._bull.position.x, c._bull.position.z)
		seat_in = maxf(seat_in, c.SEAT_R + 0.3 - bp.distance_to(c.SEAT_CENTRE))
		for j in c._blockers.size():
			if j == c._bull_blocker_i:
				continue
			var o: Array = c._blockers[j]
			var pen: float = (float(o[1]) + c._bull.body_radius) - bp.distance_to(o[0]) - float(start_pen[j])
			if pen > deepest:
				deepest = pen
				where = "%s r%.2f" % [str(o[0]), float(o[1])]
	print("    Inferno %s -> %s" % [str(start), str(c._bull.position)])
	check("Inferno's walk to the door never puts his legs into his seat crate", seat_in <= 0.0, "%.2f m into it" % seat_in)
	check("nor into any crate, fire bowl, bear, cart or gold stack (<= 5 cm)", deepest <= 0.05, "%.2f m into %s" % [deepest, where])
	check("and he still gets to the door", c._bull.position.z > 13.0, str(c._bull.position))
	check("the hideout rifle is in the MAIN pack, not the streamed extras", not c.RIFLE_MODEL.contains("/extras/") and ResourceLoader.exists(c.RIFLE_MODEL), c.RIFLE_MODEL)
	print("EP2 FIX5 SOLID BODIES: %s (%d failed)" % ["ALL PASS" if failures == 0 else "FAILED", failures])
	get_tree().quit(1 if failures else 0)
