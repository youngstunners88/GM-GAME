extends Node
## FIX THE SHIT 4 J2 gate (founder 2026-12-14: "Inferno is standing in the fire pot when he is about to hop over").
## Plays the hideout's EXIT beat for real and follows Inferno from his rest mark until he lands across the lava:
##   - he never comes within an iron bowl's radius + his body of any brazier (old line: 0.03 m from the bank brazier, i.e. IN it);
##   - he takes off and lands clear of every prop (old landing: 0.17 m into the ingot shelf / crucible);
##   - every brazier is a blocker, so Lil Blunt cannot stand in one either.
## Fails on the pre-fix hop line (x -2.4), passes on BULL_HOP_X.
##   godot --headless --path . res://tests/ep2_fire_bowl_test.tscn
const BODY_R := 0.45         ## Inferno's body radius at the waist
var _fails := 0
var _checks := 0

func _check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok: _fails += 1
	print(("  PASS " if ok else "  FAIL ") + what)

func _ready() -> void:
	await get_tree().process_frame
	var root: Ep2SessionRoot = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(root)
	root.set_process(false)
	root.configure([{"chamber": "smelting_facility", "chamber_z": 5.0}], false)
	root.armory = Ep2ArmoryState.post_hideout()
	var hf: SmeltingFacilityChamber = load("res://src/episode2/chamber/smelting_facility.tscn").instantiate()
	hf.intro_film = false
	root.add_child(hf)
	root._active = hf
	root._wire_chamber(hf)
	hf.setup(0, [], 0)
	hf.set_physics_process(false)
	await get_tree().process_frame
	hf._on_video_film_finished()
	hf._enter_fps()
	hf._player_pos = Vector3(0.0, 0.0, SmeltingFacilityChamber.CHANNEL_Z - 2.5)
	hf._bull.position = SmeltingFacilityChamber.BULL_REST
	hf._beat = SmeltingFacilityChamber.Beat.EXIT
	hf._on_beat_entered(SmeltingFacilityChamber.Beat.EXIT)
	var braziers: Array = (HideoutDressing as Script).get_script_constant_map().get("BRAZIERS", [Vector3(3.6, 0.0, 8.6), Vector3(-2.2, 0.0, 8.4), Vector3(-5.6, 0.0, 1.8)])
	var bowl_r: float = (HideoutDressing as Script).get_script_constant_map().get("BRAZIER_R", 0.42)
	var closest: Array = []
	for b in braziers: closest.append(999.0)
	var hop_from := Vector3.INF
	var landed := Vector3.INF
	for i in 60 * 30:
		hf.step(1.0 / 60.0)
		var p: Vector3 = hf._bull.position
		if hf._bull.is_hopping() and hop_from == Vector3.INF:
			hop_from = p
		for k in braziers.size():
			closest[k] = minf(closest[k], Vector2(p.x - braziers[k].x, p.z - braziers[k].z).length())
		if p.z > SmeltingFacilityChamber.CHANNEL_Z + SmeltingFacilityChamber.LAVA_HALF and not hf._bull.is_hopping():
			landed = p
			break
	_check(landed != Vector3.INF, "Inferno lands across the lava (%s)" % landed)
	_check(hop_from != Vector3.INF, "Inferno hops (from %s)" % hop_from)
	for k in braziers.size():
		_check(closest[k] >= bowl_r + BODY_R, "never in the fire bowl at %s: closest %.2f m (need %.2f)" % [braziers[k], closest[k], bowl_r + BODY_R])
	var removed_box := Vector2(3.2, 6.1)
	var collision_removed: bool = hf._blockers.all(func(b): return (b[0] as Vector2).distance_to(removed_box) > 0.05)
	var box_dressing: Node3D = hf.find_child("HideoutCrates", true, false) as Node3D
	var mesh_removed: bool = box_dressing != null and box_dressing.get_children().all(func(n):
		if not n is Node3D:
			return true
		var p: Vector3 = n.global_position
		return Vector2(p.x, p.z).distance_to(removed_box) > 0.05)
	_check(collision_removed and mesh_removed, "the obstructing bench-side crate is gone in both scenery and collision")
	var boxes: Array = []
	for mi in hf.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if not m.is_visible_in_tree() or m.mesh == null or m.get_parent() is Ep2Actor or "Inferno" in str(m.get_path()): continue
		var bb: AABB = m.global_transform * m.get_aabb()
		if bb.size.x > 3.0 or bb.size.z > 3.0 or bb.position.y > 2.0 or bb.end.y < 0.05: continue
		boxes.append(bb)
	for spot in [hop_from, landed]:
		if spot == Vector3.INF: continue
		var worst := 99.0
		for bb in boxes:
			var cx: float = clampf(spot.x, bb.position.x, bb.end.x)
			var cz: float = clampf(spot.z, bb.position.z, bb.end.z)
			worst = minf(worst, Vector2(spot.x - cx, spot.z - cz).length())
		_check(worst >= BODY_R, "clear of every prop at %s: %.2f m" % [spot, worst])
	var blockers: Array = hf._blockers
	for b in braziers:
		var solid := false
		for bl in blockers:
			if (bl[0] as Vector2).distance_to(Vector2(b.x, b.z)) < 0.05 and float(bl[1]) >= bowl_r: solid = true
		_check(solid, "the brazier at %s is solid to Lil Blunt" % b)
	print("EP2_FIRE_BOWL: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)
