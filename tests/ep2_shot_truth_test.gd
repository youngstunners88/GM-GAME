extends Node
## SHOT TRUTH (founder 2026-12-09, FIX THE SHIT 2 G8 + the rock half of G10). Skill: ep2-shot-truth.
##   G8  "shooting one of the bears from a distance. It only dies when you get closer ... If a bear is shot it should react period."
##       Cause: a non-lethal wound posed the hit flinch, then the alert pose ("stomp") replaced it on the same frame, and the hurt cry
##       carried 60 m: from 80 m a wounded bear just stood and stomped - a hit that read as a miss until he was close. And bears past
##       150 m slept (hidden, unhittable) inside the rifle's 170 m reach. The river's bears showed nothing at all for a wound.
##   G10 "You shouldnt be able to shoot them through the rock. What would be the point of hiding there." Cause: hits were rays against
##       target capsules only; the ambush rocks were scenery. Now every room's solids sit on one Ep2ShotLine the hit test consults.
## Run: godot --headless --path . res://tests/ep2_shot_truth_test.tscn   -> "EP2_SHOT_TRUTH: N checks, 0 FAIL"
const WOODS := preload("res://src/episode2/chamber/woods_quad.tscn")
const TRAIL := preload("res://src/episode2/chamber/lake_trail.tscn")
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 SHOT TRUTH")
	_test_line_property()
	await _test_woods_far_hit()
	await _test_trail_rocks()
	await _test_river()
	print("EP2_SHOT_TRUTH: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


## 1000 seeded rays at a random squashed, scaled, turned rock: a point fully behind it (on the line through its centre) is always covered,
## a line that passes well clear of it never is.
func _test_line_property() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261209
	var covered_ok: int = 0
	var clear_ok: int = 0
	const N := 1000
	for i in N:
		var line := Ep2ShotLine.new()
		var c := Vector3(rng.randf_range(-50, 50), rng.randf_range(0, 2), rng.randf_range(-50, 50))
		var semi := Vector3(rng.randf_range(0.5, 2.5), rng.randf_range(0.4, 1.5), rng.randf_range(0.5, 2.5))
		var xf := Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(semi), c)
		line.add_ellipsoid(xf, 1.0, "rock")
		var eye := c + Vector3(rng.randf_range(-1, 1), 0.0, rng.randf_range(-1, 1)).normalized() * rng.randf_range(8.0, 120.0) + Vector3(0, 1.6, 0)
		var to_c: Vector3 = (c - eye).normalized()
		var target: Vector3 = c + to_c * (maxf(semi.x, maxf(semi.y, semi.z)) + 0.6)
		var t: float = eye.distance_to(target)
		if line.blocked(eye, (target - eye).normalized(), t):
			covered_ok += 1
		# a line that misses the bounding sphere by a metre
		var side: Vector3 = to_c.cross(Vector3.UP).normalized() * (maxf(semi.x, maxf(semi.y, semi.z)) + 1.0)
		var past: Vector3 = c + side + to_c * 3.0
		if not line.blocked(eye, (past - eye).normalized(), eye.distance_to(past)):
			clear_ok += 1
	check("1000 random rocks: a target behind the rock is never hit through it", covered_ok == N, "%d/%d" % [covered_ok, N])
	check("1000 random rocks: a line clear of the rock is never stopped", clear_ok == N, "%d/%d" % [clear_ok, N])


func _woods() -> WoodsQuadChamber:
	var w: WoodsQuadChamber = WOODS.instantiate() as WoodsQuadChamber
	add_child(w)
	w.setup(0, [], 0)
	return w


func _test_woods_far_hit() -> void:
	check("every bear the rifle can reach is awake to take the round (BEAR_ACTIVE_R > the 170 m reach)",
		WoodsQuadChamber.BEAR_ACTIVE_R > WoodsQuadChamber.SHOT_REACH, "%.0f vs %.0f" % [WoodsQuadChamber.BEAR_ACTIVE_R, WoodsQuadChamber.SHOT_REACH])
	check("a wounded bear's cry carries past the rifle's reach", WoodsQuadChamber.BEAR_CRY_R >= WoodsQuadChamber.SHOT_REACH)
	var w: WoodsQuadChamber = _woods()
	await get_tree().process_frame
	var br: Ep2BearBrain = w.get_bear("Grizz")
	check("the real woods has Grizz (3 hp)", br != null)
	if br == null:
		w.queue_free()
		return
	for o in w.get_bears():
		if o != br:
			(o as Ep2BearBrain).actor.position += Vector3(600.0, 0.0, 0.0)
	w._tree_grid = {}
	w.shot_line.clear()
	var found: int = 0
	var reacted: int = 0
	var bad: Array = []
	var d: float = 5.0
	var rows: int = 0
	while d <= 168.0:
		rows += 1
		br.aware = Ep2BearBrain.Aware.UNAWARE
		br.hp = 3
		br.wounds = 0
		br._hit_t = 0.0
		br._roared = false
		br.actor.stop()
		Ep2BearKit.pose(br.actor, "idle")
		w._player_pos = Vector3(0.0, 0.0, 40.0)
		br.actor.position = w._player_pos + Vector3(0.0, 0.0, d)
		w.step(1.0 / 30.0)                                   # the room's own tick wakes (or sleeps) the bear at this range
		var eye: Vector3 = w._player_pos + Vector3(0.0, w.eye_height, 0.0)
		var aim: Vector3 = (br.actor.position + Vector3(0.0, br.actor.height_m * 0.55, 0.0) - eye).normalized()
		var hit: Dictionary = w._bear_hit_on_ray(eye, aim, WoodsQuadChamber.SHOT_REACH, true)
		if hit.get("bear", null) == br:
			found += 1
			br.take_hit(eye, "player")
			if Ep2BearKit.pose_name(br.actor) == "hit" and br.hp == 2 and br.wounds == 1 and br.is_alert():
				reacted += 1
			else:
				bad.append("%.0f m pose %s" % [d, Ep2BearKit.pose_name(br.actor)])
		else:
			bad.append("%.0f m: not on the ray (visible %s)" % [d, br.actor.visible])
		d += 3.0
	check("a bear on the line is hit at every range from 5 to 168 m", found == rows, "%d/%d %s" % [found, rows, str(bad.slice(0, 4))])
	check("a wounded bear flinches ON THE SAME FRAME at every range (the hit pose, not the stomp)", reacted == rows,
		"%d/%d %s" % [reacted, rows, str(bad.slice(0, 4))])
	# the flinch holds for HIT_FLINCH and then he comes on (alert, charging), not frozen
	for i in 24:
		w.step(1.0 / 30.0)
	check("after the flinch the wounded bear charges", br.is_alert() and Ep2BearKit.pose_name(br.actor) in ["run", "walk", "stomp", "swipe", "bite", "slam"],
		Ep2BearKit.pose_name(br.actor))
	# G10 in the wood: a boulder between him and the bear takes the round
	br.actor.position = w._player_pos + Vector3(0.0, 0.0, 30.0)
	w.shot_line.add_ellipsoid(Transform3D(Basis.from_scale(Vector3(1.2, 1.8, 1.2)), w._player_pos + Vector3(0.0, 0.0, 15.0)), 1.0, "Rock")
	var eye2: Vector3 = w._player_pos + Vector3(0.0, w.eye_height, 0.0)
	var aim2: Vector3 = (br.actor.position + Vector3(0.0, 1.0, 0.0) - eye2).normalized()
	check("a boulder on the line covers the bear behind it", w._bear_hit_on_ray(eye2, aim2, 170.0, true).is_empty())
	w.queue_free()
	await get_tree().process_frame
	var w2: WoodsQuadChamber = _woods()
	check("the real wood registers its boulders and snags on the shot line", w2.shot_line.size() > 10, str(w2.shot_line.size()))
	w2.queue_free()
	await get_tree().process_frame


func _test_trail_rocks() -> void:
	var c: LakeTrailChamber = TRAIL.instantiate() as LakeTrailChamber
	add_child(c)
	c.set_physics_process(false)
	c.setup(0, [], 0)
	await get_tree().process_frame
	check("the trail's ambush rocks and ledges are on the shot line", c.shot_line.size() >= LakeTrailChamber.BANDIT_SPECS.size(), str(c.shot_line.size()))
	var holdouts: int = 0
	var covered: int = 0
	var exposed_hit: int = 0
	var notes: Array = []
	for i in c._bandits.size():
		var b: Dictionary = c._bandits[i]
		if bool(b.get("rider", false)):
			continue                       # G10: the riders (index 18+) have no rock; the slot rule is the 18 men's
		if not LakeTrailChamber.RUSHER_SLOTS.has(i % 5):
			holdouts += 1
			var root: Node3D = b["root"]
			var home: Vector3 = b["home"]
			var sample: Array = c._route_sample(float(b["s"]))
			var eye: Vector3 = (sample[0] as Vector3) + Vector3(0.0, LakeTrailChamber.MOUNTED_EYE, 0.0)
			root.visible = true
			# crouched behind his rock: aim at the middle of his body
			root.position.y = home.y - LakeTrailChamber.HOLDOUT_HIDE
			b["state"] = "cover"
			var base: Vector3 = c._bandit_world_position(b)
			var chest: Vector3 = base + Vector3(0.0, float(b["height"]) * 0.5, 0.0)
			c._hit_along(eye, (chest - eye).normalized())
			if str(b["state"]) != "dead":
				covered += 1
			else:
				notes.append("#%d hit through rock" % i)
			# risen to fire: his head and shoulders clear the crest and take the round
			root.position.y = home.y
			b["state"] = "telegraph"
			var head: Vector3 = c._bandit_world_position(b) + Vector3(0.0, float(b["height"]) - 0.18, 0.0)
			c._hit_along(eye, (head - eye).normalized())
			if str(b["state"]) == "dead":
				exposed_hit += 1
			else:
				notes.append("#%d risen, not hit" % i)
	check("every crouched holdout is covered by his rock (no round through it)", covered == holdouts, "%d/%d %s" % [covered, holdouts, str(notes.slice(0, 4))])
	check("every risen holdout's head over the crest still takes the round", exposed_hit == holdouts, "%d/%d %s" % [exposed_hit, holdouts, str(notes.slice(0, 4))])
	check("the HUD sight does not turn red on a man behind his rock", _sight_through_rock(c) == 0)
	c.queue_free()
	await get_tree().process_frame


func _sight_through_rock(c: LakeTrailChamber) -> int:
	var reds: int = 0
	for i in c._bandits.size():
		var b: Dictionary = c._bandits[i]
		if LakeTrailChamber.RUSHER_SLOTS.has(i % 5) or bool(b.get("rider", false)):
			continue
		(b["root"] as Node3D).position.y = (b["home"] as Vector3).y - LakeTrailChamber.HOLDOUT_HIDE
		b["state"] = "cover"
		var eye: Vector3 = (c._route_sample(float(b["s"]))[0] as Vector3) + Vector3(0.0, LakeTrailChamber.MOUNTED_EYE, 0.0)
		var chest: Vector3 = c._bandit_world_position(b) + Vector3(0.0, float(b["height"]) * 0.5, 0.0)
		if c.aim_on_target(eye, (chest - eye).normalized()):
			reds += 1
	return reds


func _test_river() -> void:
	var c: RiverCoverChamber = RIVER.instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.debug_no_ranged = true
	c.setup(0, [], 0)
	await get_tree().process_frame
	check("the river valley's rocks are on the shot line", c.shot_line.size() > 20, str(c.shot_line.size()))
	# a bear wounded but not killed reacts on the same frame (G8 on the river)
	var a: Ep2Actor = Ep2BearKit.make_bear(c._visuals, Vector3(0, 0, 60))
	Ep2BearKit.pose(a, "walk")
	var b: Dictionary = {"actor": a, "state": "bank", "hp": 3, "side": 1.0, "lateral": 0.0, "board": 0.0, "swipe_t": 0.0, "ridge": false, "s": 10.0}
	c._bears.append(b)
	var killed: bool = c.damage_bear(b, 1)
	check("a river bear wounded (not killed) flinches on the same frame", not killed and Ep2BearKit.pose_name(a) == "hit"
		and float(b.get("flinch", 0.0)) > 0.0 and int(b.get("wounds", 0)) == 1, Ep2BearKit.pose_name(a))
	for i in 20:
		c.step(1.0 / 30.0)
	check("after the flinch he carries on with what he was doing", Ep2BearKit.pose_name(a) != "hit", Ep2BearKit.pose_name(a))
	c._bears.erase(b)
	a.queue_free()
	c.queue_free()
	await get_tree().process_frame
