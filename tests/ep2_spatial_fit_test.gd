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
	# B8 shipped first (2026-11-30), then B5. The B3/B4 doorway+lift and B6 Rich sections join this gate with their fixes
	# (branch new-fixes-b-characters): on master's actors they measure the faults those items repair.
	await _town_ground()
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


## B5: every townsperson's lowest sole is on the floor under him (street, porch boards, steps) at every sample, walking or
## standing, and every body lying in the street has its torso on the ground. Floor = Ep2GoldTown.ground_y (the town's
## walkable function; folk on an authored height route use their own floor_y()).
const TOWN_SIM_S := 60.0
const TOWN_STEP := 1.0 / 30.0
func _town_ground() -> void:
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	await get_tree().process_frame
	var worst: Dictionary = {}        # id -> [cm, detail]
	var samples: int = 0
	var t: float = 0.0
	var next: float = 1.0
	var tapped: Dictionary = {}
	while t < TOWN_SIM_S:
		town._tick_people(TOWN_STEP)
		t += TOWN_STEP
		await get_tree().process_frame
		if t < next:
			continue
		next += 0.5
		for p in town._people.people:
			var f: Ep2TownFolk = p.folk
			if not is_instance_valid(f) or not f.is_visible_in_tree() or f.dead:
				continue
			if not tapped.has(f):
				Ep2SpatialFit.attach_tap(f)
				tapped[f] = true
				continue
			var clip: String = f.current_clip().to_lower()
			if "sit" in clip or "play" in clip or "ride" in clip:
				continue
			var fy: float = f.floor_y() if f.use_height else Ep2GoldTown.ground_y(f.position)
			var gap: float = Ep2SpatialFit.ground_gap_cm(f, func(_q): return fy)
			if is_nan(gap):
				continue
			samples += 1
			var key: String = str(p.id)
			if not worst.has(key) or absf(gap) > absf(float(worst[key][0])):
				worst[key] = [gap, "%s %s at %s floor %.2f" % [clip, "walking" if f.is_walking() else "standing", str(f.position), fy]]
	var bad: Array = []
	for k in worst:
		if not Ep2SpatialFit.report("town", k, "ground_contact", worst[k][0], Ep2SpatialFit.ok_ground(worst[k][0])):
			bad.append("%s %.1fcm %s" % [k, worst[k][0], worst[k][1]])
	check("B5 town: every townsperson's lowest sole within 3 cm of the floor (%d samples, %d people)" % [samples, worst.size()],
		samples > 0 and bad.is_empty(), "%d off: %s" % [bad.size(), str(bad.slice(0, 6))])
	# a body in the street: flat on his back, the back of the torso on the ground (not hanging over it)
	var victim: Ep2TownFolk = null
	for p in town._people.people:
		if is_instance_valid(p.folk) and p.folk.is_visible_in_tree() and not p.folk.use_height:
			victim = p.folk
			break
	if victim != null:
		victim.fall_dead()
		for i in 60:
			victim.step(TOWN_STEP)
			await get_tree().process_frame
		var low: float = _lowest_mesh_y(victim)
		var fy2: float = Ep2GoldTown.ground_y(victim.position)
		var gap2: float = (low - fy2) * 100.0
		check("B5 a body lies ON the street: its lowest point within 3 cm of the ground",
			Ep2SpatialFit.report("town_body", str(victim.name), "torso_contact", gap2, absf(gap2) <= 3.0), "%.1f cm" % gap2)
		var hip_gap: float = Ep2SpatialFit.torso_gap_cm(victim, 0.0, func(_q): return fy2)
		check("B5 ...lying flat: hips no higher than a body's depth over the ground (< 40 cm)", hip_gap < 40.0, "%.1f cm" % hip_gap)
	town.queue_free()
	await get_tree().process_frame


## Lowest point of an actor's meshes in world space, from its skinned bones (bone cloud) and unskinned mesh boxes.
func _lowest_mesh_y(actor: Node3D) -> float:
	var low: float = INF
	for mi in actor.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		if m.skin == null:
			low = minf(low, (m.global_transform * m.mesh.get_aabb()).position.y)
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(actor)
	if sk != null:
		# skinned: the mesh box at bind pose rotated with the model (headless does not deform skins)
		for mi in sk.find_children("*", "MeshInstance3D", true, false):
			var m2: MeshInstance3D = mi
			if m2.mesh != null:
				low = minf(low, (m2.global_transform * m2.mesh.get_aabb()).position.y)
	return low


## The skinned vertex with the smallest x, with its dominant bone (diagnosis for a containment failure).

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
