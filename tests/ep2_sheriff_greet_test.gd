extends Node
## FIX THE SHIT 4 J3 (founder 2026-12-14: "Meeting the Sheriff in his office is delayed. It takes long for the Sheriff to ACKNOWLEDGE Lil
## Blunt"). Measured on the real session path (tools/ep2_shots/sheriff_greet_probe.gd): the greeting waited until he was 1.4 m inside the
## CERTIFICATES office, so stopping in the doorway got no reaction at all. This gate walks him in from the street, at the town's own
## walking pace, two ways - straight in to the counter, and stopping just over the sill - and checks, from the frame he reaches the greeting radius:
##   - the Sheriff faces him (within 20 deg) within 0.5 s - he looks up as Lil Blunt fills the doorway, before he is through it;
##   - the office beat and the Sheriff's first line start within 0.5 s;
##   - standing on the doorstep (outside, in the door) the Sheriff is already turned to him.
var _checks := 0
var _fails := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	_checks += 1
	if not ok:
		_fails += 1
	print("%s %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	var walk_in: Dictionary = await _run(-99.0)
	_report("walking straight in", walk_in)
	var doorway: Dictionary = await _run(-0.3)
	_report("stopping in the doorway", doorway)
	check("K4: walking in, the Sheriff's first line starts while Lil Blunt is still in the doorway (no wait for the sill)", bool(walk_in.spoke_outside))
	check("on the doorstep (outside, in the door) the Sheriff has already turned to him", float(walk_in.doorstep_angle) < 30.0,
		"%.0f deg" % float(walk_in.doorstep_angle))
	print("EP2_SHERIFF_GREET: %d checks, %d FAIL" % [_checks, _fails])
	get_tree().quit(1 if _fails > 0 else 0)


func _report(how: String, r: Dictionary) -> void:
	check("%s: the Sheriff faces him within 0.5 s of the doorway" % how, float(r.face) >= 0.0 and float(r.face) <= 0.5, "%.2f s" % float(r.face))
	check("%s: the Sheriff speaks within 0.5 s of the doorway (%s)" % [how, r.voice_id], float(r.voice) >= 0.0 and float(r.voice) <= 0.5 and str(r.voice_id) == "vo_sheriff_1",
		"%.2f s" % float(r.voice))


func _run(stop_z: float) -> Dictionary:
	GameManager.personal_armory = {}
	var s: Ep2SessionRoot = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(s)
	s.configure([{"chamber": "gold_town"}, {"chamber": "miner_shaft"}], false)
	s._enter_chamber()
	var town: GoldTownChamber = s.get_active() as GoldTownChamber
	for i in 30:
		await get_tree().process_frame
	var said: Array = []
	town.line_spoken.connect(func(id: String) -> void: said.append(id))
	town._player_pos = Ep2GoldTown.door_world("Bldg_Certificates", 6.0)
	var goal: Vector3 = Ep2GoldTown.local_to_world("Bldg_Certificates", GoldTownChamber.OFFICE_SPOT)
	var inv: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Certificates")).affine_inverse()
	var out := {"face": -1.0, "voice": -1.0, "voice_id": "", "doorstep_angle": 180.0, "spoke_outside": false}
	var t := 0.0
	var door_t := -1.0
	while t < 10.0:
		var me: Vector3 = town.get_player_position()
		var d := Vector2(goal.x - me.x, goal.z - me.z)
		if d.length() > 0.3:
			town._look_yaw = atan2(d.x, d.y)
		var lz_now: float = (inv * me).z
		town.set_move_input(Vector2(0.0, 1.0) if d.length() > 0.5 and lz_now > stop_z else Vector2.ZERO)
		await get_tree().process_frame
		t += get_process_delta_time()
		var lz: float = (inv * town.get_player_position()).z
		var sh: Ep2TownFolk = town.get_sheriff()
		var fwd := Vector3(sin(sh.global_rotation.y), 0, cos(sh.global_rotation.y))
		var to_me: Vector3 = (town.get_player_position() - sh.global_position) * Vector3(1, 0, 1)
		var ang: float = rad_to_deg(fwd.angle_to(to_me.normalized()))
		if lz > 0.05 and lz < GoldTownChamber.OFFICE_LOOK_Z:
			out.doorstep_angle = ang
		if lz > 0.0 and not said.is_empty():
			out.spoke_outside = true                 # K4: he speaks as Lil Blunt fills the doorway, before the sill
		if door_t < 0.0 and lz < GoldTownChamber.OFFICE_LOOK_Z:
			door_t = t
		if door_t >= 0.0 and float(out.face) < 0.0 and ang < 20.0:
			out.face = t - door_t
		if door_t >= 0.0 and float(out.voice) < 0.0 and not said.is_empty():
			out.voice = t - door_t
			out.voice_id = str(said[0])
		if door_t >= 0.0 and t - door_t > 2.0:
			break
	s.queue_free()
	await get_tree().process_frame
	return out
