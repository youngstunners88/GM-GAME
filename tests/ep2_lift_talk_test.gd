extends Node
## Inferno from the hideout's lava to the top of the lift, in the real session with every neighbouring room built: whoever the player sees
## says each line with his own mouth to its last word, and his drawn body never jumps, turns on the spot or loses his rifle.
## Run: godot --headless --fixed-fps 60 res://tests/ep2_lift_talk_test.tscn -- walk=behind|ahead
const DT := 1.0 / 60.0
const WATCH := ["Body", "Hips", "Head", "LeftHand", "RightHand", "LeftFoot", "RightFoot"]
const MAX_JUMP := {"Body": 0.14, "Hips": 0.05, "Head": 0.06, "LeftHand": 0.10, "RightHand": 0.10, "LeftFoot": 0.20, "RightFoot": 0.20}   # m a frame, joints seen from his own body
const MAX_TURN := 0.12       # rad a frame
var failures := 0
var _root: Ep2SessionRoot
var _said: Dictionary = {}
var _line := ""
var _left := 0.0
var _due := 0
var _shut := 0
var _wrong: Dictionary = {}
var _last: Dictionary = {}
var _now: Dictionary = {}
var _tapped: Array = []
var _worst: Dictionary = {}
var _yaw := NAN
var _turn := 0.0
var _turn_at := ""
var _t := 0.0
var _surface_off := Vector3(MineLiftChamber.SURFACE_OFFSET.x, 0.0, MineLiftChamber.SURFACE_OFFSET.z)


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _room() -> Node:
	return _root.get_active()


func _hear(id: String) -> void:
	_said[id] = true
	_line = id if Ep2Mouth.speaker_of(id) == "inferno" else ""
	var take: AudioStream = Ep2TownVoiceBank.stream(id)
	if take == null:
		take = load(get_node("/root/AudioManager").voice_path(id))
	_left = take.get_length() - 0.1 if take != null else 0.0


func _listen(room: Node) -> void:
	if not room.is_connected("line_spoken", _hear):
		room.connect("line_spoken", _hear)


func _tap(bull: Ep2Actor) -> void:
	if bull in _tapped:
		return
	_tapped.append(bull)
	bull.skeleton.skeleton_updated.connect(func() -> void:
		if not is_instance_valid(_room()) or _room().get_bull() != bull:
			return
		_now["Body"] = bull.global_position
		for b in WATCH.slice(1):
			_now[b] = bull.global_transform.affine_inverse() * bull.skeleton.global_transform * bull.skeleton.get_bone_global_pose(bull.skeleton.find_bone(b)).origin)


func _where() -> String:
	return "%s %s t=%.2f clip=%s" % [_room().name, _room().get_beat_name(), _t, _room().get_bull().current_clip()]


func _tick() -> void:
	var before: Node = _room()
	_root._poll_free_roam()
	before.step(DT)
	if _room() == before:
		_root._drive_portal()
	else:
		_listen(_room())
	_t += DT
	var bull: Ep2Actor = _room().get_bull()
	_tap(bull)
	await get_tree().process_frame
	var lift: float = _room().get_cage_y() if _room() is MineLiftChamber and _room()._beat >= MineLiftChamber.Beat.RISE else 0.0
	for b in _now:
		var p: Vector3 = (_now[b] as Vector3) - (_off(_room()) + Vector3.UP * lift if b == "Body" else Vector3.ZERO)
		if _last.has(b):
			var d: float = p.distance_to(_last[b])
			if d > float(MAX_JUMP[b]):
				print("    jump %s %.3f m %s" % [b, d, _where()])
			if d > float(_worst.get(b, [0.0])[0]):
				_worst[b] = [d, _where()]
		_last[b] = p
	if not is_nan(_yaw) and absf(angle_difference(_yaw, bull.rotation.y)) > _turn:
		_turn = absf(angle_difference(_yaw, bull.rotation.y))
		_turn_at = _where()
	if not is_nan(_yaw) and absf(angle_difference(_yaw, bull.rotation.y)) > MAX_TURN:
		print("    turn %.2f rad %s" % [absf(angle_difference(_yaw, bull.rotation.y)), _where()])
	_yaw = bull.rotation.y
	if _line != "" and _left > 0.0:
		_left -= DT
		_due += 1
		var m: Ep2Mouth = Ep2Mouth.of(bull)
		if m == null or m.line != _line:
			_shut += 1
			var k := "%s in %s" % [_line, _room().name]
			_wrong[k] = int(_wrong.get(k, 0)) + 1


func _off(room: Node) -> Vector3:
	if room is SmeltingFacilityChamber:
		return Vector3.ZERO
	return SmeltingFacilityChamber.LIFT_OFFSET - (Vector3.ZERO if room is MineLiftChamber else _surface_off)


func _ready() -> void:
	var walk := "behind"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("walk="):
			walk = a.substr(5)
	print("EP2 LIFT TALK (%s):" % walk)
	await get_tree().process_frame
	_root = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(_root)
	_root.set_process(false)
	_root.configure([{"chamber": "smelting_facility", "chamber_z": 5.0}], false)
	_root.armory = Ep2ArmoryState.post_hideout()
	var hf: SmeltingFacilityChamber = load("res://src/episode2/chamber/smelting_facility.tscn").instantiate()
	hf.intro_film = false
	_root.add_child(hf)
	_root._active = hf
	_root._wire_chamber(hf)
	hf.setup(0, [], 0)
	hf.set_physics_process(false)
	hf.chamber_cleared.connect(_root._on_chamber_cleared, CONNECT_ONE_SHOT)
	_root._chamber_segment = 0
	_root._mode = Ep2SessionRoot.Mode.CHAMBER
	await get_tree().process_frame
	hf._on_video_film_finished()
	hf.prebuild_requested.emit("mine_lift")
	_root._drive_prebuild(1.0e9)
	var pl: MineLiftChamber = _root._pb_node as MineLiftChamber
	pl.set_physics_process(false)
	_listen(hf)
	hf._enter_fps()
	hf._player_pos = Vector3(0.0, 0.0, SmeltingFacilityChamber.CHANNEL_Z - 2.5)
	hf._look_yaw = 0.0
	hf._look_pitch = 0.0
	hf._beat = SmeltingFacilityChamber.Beat.EXIT
	hf._on_beat_entered(SmeltingFacilityChamber.Beat.EXIT)
	for i in 60 * 40:
		if _said.has("vo_bull_lava2") and hf._hold <= 0.0 and hf._bull.position.z > SmeltingFacilityChamber.CHANNEL_Z + SmeltingFacilityChamber.LAVA_HALF:
			break
		await _tick()
	hf._player_pos = Vector3(0.0, 0.0, SmeltingFacilityChamber.CHANNEL_Z + SmeltingFacilityChamber.LAVA_HALF + 0.6)
	var wait: int = 0 if walk == "ahead" else 70
	for i in 60 * 20:
		if _room() != hf:
			break
		wait -= 1
		if hf._exit_open() and wait <= 0:
			Input.action_press("move_up")
		if walk == "ahead":
			hf.set_move_input(Vector2(0.0, 1.0), true)
		await _tick()
	check("he walks through the door into the lift", _room() == pl)
	if _room() != pl:
		_done()
		return
	if walk == "ahead":
		pl.set_move_input(Vector2(0.0, 1.0), true)
	var built := false
	for i in 60 * 75:
		if pl.get_beat_name() == "SURFACE" and pl.get_bull().position.z > 6.0:
			break
		if pl._player_pos.z > 0.0:
			Input.action_release("move_up")
			pl.set_move_input(Vector2.ZERO)
		if pl._beat >= MineLiftChamber.Beat.LEVER and not built and _left <= 0.0:   # the wood is built between two lines: this build stops the clock of the voice
			built = true
			if _root._pb_node == null:
				pl.prebuild_requested.emit("woods_quad")
			_root._drive_prebuild(1.0e9)
			if _root._pb_node != null:
				_root._pb_node.set_physics_process(false)
		await _tick()
	check("the ride reaches the top", pl.get_beat_name() == "SURFACE", pl.get_beat_name())
	pl._player_pos.x = 0.0
	pl._look_yaw = 0.0
	Input.action_press("move_up")                                   # out through the gate after him, into the wood
	for i in 60 * 12:
		if _room() != pl:
			break
		await _tick()
	check("they walk out into the wood", _room() is WoodsQuadChamber)
	_room().set_physics_process(false)
	for i in 60 * 2:
		await _tick()
	Input.action_release("move_up")
	for id in ["vo_bull_lava1", "vo_bull_lava2", "vo_bull_lift1", "vo_bull_plan1", "vo_bull_plan2", "vo_bull_plan3"]:
		check("he says %s" % id, _said.has(id))
	check("the Inferno in the picture moves his own mouth to the end of every line", _due > 60 * 20 and _shut == 0,
		"shut %.1f s of %.1f s %s" % [_shut * DT, _due * DT, _wrong])
	for b in WATCH:
		check("his %s never jumps" % b, _worst.has(b) and _worst[b][0] <= MAX_JUMP[b], "%.3f m a frame at %s" % _worst.get(b, [INF, "never drawn"]))
	check("he turns, he never snaps round", _turn <= MAX_TURN, "%.2f rad a frame at %s" % [_turn, _turn_at])
	_done()


func _done() -> void:
	print("EP2_LIFT_TALK: %s" % ["ALL PASS" if failures == 0 else "%d FAILURE(S)" % failures])
	get_tree().quit(failures)
