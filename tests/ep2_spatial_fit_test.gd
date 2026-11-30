extends Node
## EP2 SPATIAL FIT (founder "New Fixes" 2026-11-29, session B; skill .claude/skills/ep2-spatial-fit-proof/SKILL.md).
## Every story beat that places an actor is MEASURED with Ep2SpatialFit (src/debug/ep2_spatial_fit.gd), never eyeballed:
## containment in an enclosure, feet/hooves/torso on the floor, no two bodies inside each other, hands on their grips.
## A failure prints `SPATIAL_FAIL <beat> <actor> <check> <cm>`.
## Run: godot --headless res://tests/ep2_spatial_fit_test.tscn  (CI pins the check count in export-game.yml)
const DT := 1.0 / 60.0

var failures := 0
var checks := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", label, ("  (" + detail + ")") if detail != "" else ""])
	if not ok:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	print("EP2 SPATIAL FIT:")
	# B8 ships first (2026-11-30). The B3/B4 doorway+lift, B5 town-ground and B6 Rich sections join this gate with their fixes
	# (branch new-fixes-b-characters): on master's actors they measure the faults those items repair.
	await _horse_drinks()
	_mutation_self_test()
	print("EP2_SPATIAL_FIT: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


## The probe must be able to FAIL: two capsules on top of each other and a body outside its box are caught.
func _mutation_self_test() -> void:
	var a := Node3D.new()
	var b := Node3D.new()
	add_child(a)
	add_child(b)
	b.position = Vector3(0.1, 0.0, 0.0)
	check("probe self-test: overlapping bodies measure > 0 cm", Ep2SpatialFit.penetration_cm(a, b) > 1.0)
	check("probe self-test: a body outside its box measures > 0 cm",
		Ep2SpatialFit.overflow_cm(AABB(Vector3(1, 0, 0), Vector3.ONE), AABB(Vector3.ZERO, Vector3.ONE)).x > 99.0)
	a.free()
	b.free()


## B8: the horse walks INTO the lake to drink - its forefeet stand on the lake bed under the water (not on the bank), its hind feet on the
## ground behind, its muzzle on the surface, ripples running - and it can still be mounted (E) from the bank.
func _horse_drinks() -> void:
	var c: LogansLakeChamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate() as LogansLakeChamber
	c.handoff = {"arrived_mounted": true}
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(Ep2ArmoryState.post_hideout())
	c.setup(0, [], 0)
	await get_tree().process_frame
	var horse: Node3D = c.get_horse_node()
	Ep2SpatialFit.attach_tap(horse)
	for i in 60 * 14:
		c.step(DT)
		await get_tree().process_frame
		if c.get_horse_state() == "drink" and i > 60 * 4:
			break
	for i in 60 * 3:
		c.step(DT)
		await get_tree().process_frame
	check("B8 the horse is drinking", c.get_horse_state() == "drink" and c.get_horse_clip() == "horse_graze", c.get_horse_state())
	print("  B8 horse at %s rot %s forefeet %s ground there %.3f" % [str(horse.position), str(horse.rotation), str(c.horse_forefeet()), c._hoof_ground(c.horse_forefeet())])
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(horse)
	var water: float = Ep2LoganSkiff.WATER_Y
	var fore_depth: float = INF
	var fore_gap: float = 0.0
	var hind_gap: float = 0.0
	for side in ["FL_ho", "FR_ho", "HL_ho", "HR_ho"]:
		var b: int = sk.find_bone(side)
		if b < 0:
			continue
		var p: Vector3 = Ep2SpatialFit.bone_world(sk, b).origin
		var sole: float = p.y - Ep2SpatialFit.sole_offset(horse)
		var gap: float = (sole - c._hoof_ground(p)) * 100.0
		if side.begins_with("F"):
			fore_depth = minf(fore_depth, (water - c._hoof_ground(p)) * 100.0)
			fore_gap = gap if absf(gap) > absf(fore_gap) else fore_gap
		else:
			hind_gap = gap if absf(gap) > absf(hind_gap) else hind_gap
	check("B8 both forefeet stand IN the water (the bed under them is >= 8 cm below the surface)",
		Ep2SpatialFit.report("lake_drink", "horse", "forefeet_depth", fore_depth, fore_depth >= 8.0), "%.1f cm deep" % fore_depth)
	check("B8 ...on the lake bed, not floating or sunk in it (within 3 cm)",
		Ep2SpatialFit.report("lake_drink", "horse", "forefeet_ground", fore_gap, absf(fore_gap) <= 3.0), "%.1f cm" % fore_gap)
	check("B8 ...hind feet on the ground behind (within 3 cm)",
		Ep2SpatialFit.report("lake_drink", "horse", "hind_ground", hind_gap, absf(hind_gap) <= 3.0), "%.1f cm" % hind_gap)
	var neck: Ep2HorseDrinkNeck = c.get_horse_neck()
	var mz: float = neck.error_m * 100.0 if neck != null else NAN
	check("B8 the muzzle is ON the surface (within 3 cm)",
		Ep2SpatialFit.report("lake_drink", "horse", "muzzle_surface", mz, not is_nan(mz) and absf(mz) <= 3.0), "%.1f cm, neck weight %.2f" % [mz, neck.weight if neck else -1.0])
	var rip: Ep2WaterRipples = c.find_child("HorseRipples", true, false) as Ep2WaterRipples
	check("B8 rings spread where hooves and muzzle meet the water", rip != null and rip.live_count() > 0, str(rip.live_count() if rip else -1))
	# mountable from the bank path's water edge
	c._player_pos = Vector3(-4.1, Ep2LakeLandform.path_height(5.0), 5.0)
	c._beat = LogansLakeChamber.Beat.STAGE if c._beat == LogansLakeChamber.Beat.INVESTIGATE else c._beat
	check("B8 ...and E still mounts him from the bank", c.can_mount_horse(), "dist %.2f" % Vector2(c._player_pos.x - horse.position.x, c._player_pos.z - horse.position.z).length())
	c.queue_free()
	await get_tree().process_frame
