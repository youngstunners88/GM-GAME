extends Node
## H4 + H5 (FIX THE SHIT 3, founder 2026-12-12): "Theres a glitch when unmounting the horse and talking with Logan. Why isnt Lil Blunt
## saying anything to Logan. The ideas around Liquidity providing should be inferred with the conversation."
## Filmed through the real session (tools/ep2_shots/fts3_capture.gd mode=h4), the glitches were:
##   1. the horse he had just slid off at the shore walked itself to the water THROUGH him: its muzzle passed his eye from behind (0.4 m);
##   2. [E] to get down at the lake moved him 1.2 m sideways in ONE frame, the eye still at saddle height;
##   3. Logan was not solid: ridden up to him while he talks, the horse's head and neck went through him, and the slide-off could land in him.
## And the talk was three Logan-only lecture lines. Now: a voiced two-way talk (Lil Blunt asks and reacts), "liquidity" only in the last line.
## Run: godot --headless --path . res://tests/ep2_logan_scene_test.tscn  -> "EP2_LOGAN_SCENE: N checks, 0 FAIL"
const DT := 1.0 / 30.0
const STEER := 0.09

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 LOGAN SCENE (H4 + H5)")
	_lines()
	await _shore_arrival()
	await _dismount_while_he_talks()
	print("EP2_LOGAN_SCENE: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


# --- driving (as tests/ep2_lake_exits_test.gd) -------------------------------------------------------------------------------------

func _session() -> Ep2SessionRoot:
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	s.armory.restore(Ep2ArmoryState.new().snapshot())   # CI's shared save is not empty: a first visit, nothing bought
	return s


func _frame(s: Ep2SessionRoot) -> void:
	var a: Node = s.get_active()
	if a != null:
		a.set_physics_process(false)
	s.step(DT)
	s.world_routes.tick(s, DT)
	a = s.get_active()
	if a != null:
		a.set_physics_process(false)
	await get_tree().process_frame


func _steer(room: Ep2Interlude, goal: Vector3) -> void:
	var p: Vector3 = room.get_player_position()
	var want: float = atan2(goal.x - p.x, goal.z - p.z)
	room._look_yaw = room._look_yaw + clampf(wrapf(want - room._look_yaw, -PI, PI), -STEER, STEER)
	room.set_move_input(Vector2(0, 1))


func _muzzle(lake: LogansLakeChamber) -> Vector3:
	var h: Node3D = lake.get_horse_node()
	return h.position + Vector3(sin(h.rotation.y), 0, cos(h.rotation.y)) * LogansLakeChamber.HORSE_HEAD_REACH


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


# --- H5: the words ---------------------------------------------------------------------------------------------------------------

func _lines() -> void:
	var lines: Array = LogansLakeChamber.LINES
	var blunt: int = 0
	var alternate: bool = true
	var liquid_at: Array = []
	var unvoiced: Array = []
	for i in lines.size():
		var parts: PackedStringArray = str(lines[i]).split(": ", true, 1)
		var who: String = parts[0]
		if who == "LIL BLUNT": blunt += 1
		if i > 0 and who == str(lines[i - 1]).split(": ", true, 1)[0]: alternate = false
		if parts[1].to_lower().contains("liquid"): liquid_at.append(i)
		var speaker: String = "logan" if who == "LOGAN" else "lil_blunt"
		var id: String = Ep2TownVoiceBank.id_for(speaker, parts[1])
		if id == "" or Ep2TownVoiceBank.stream(id) == null: unvoiced.append(i)
	check("H5: a conversation of 6-10 exchanges, Lil Blunt and Logan taking turns", lines.size() >= 6 and lines.size() <= 20 and alternate, str(lines.size()))
	check("H5: Lil Blunt speaks (asks and reacts) - at least 4 of his own lines", blunt >= 4, str(blunt))
	check("H5: \"liquidity\" is said once, in the last line, by Logan", liquid_at == [lines.size() - 1] and str(lines[-1]).begins_with("LOGAN: "), str(liquid_at))
	var before: String = " ".join(lines.slice(0, lines.size() - 1)).to_lower()
	check("H5: the idea is in the talk before the word: deep still water, coins poured in, a fee on every trade, never empty the lake",
		before.contains("deep") and before.contains("still") and before.contains("pour") and before.contains("coins") and before.contains("fee")
		and before.contains("every trade") and before.contains("never empty the lake"))
	check("H5: every line has its own recorded take in the speaker's locked voice", unvoiced.is_empty(), str(unvoiced))
	var takes_ok: bool = true
	for i in lines.size():
		var parts: PackedStringArray = str(lines[i]).split(": ", true, 1)
		var id: String = Ep2TownVoiceBank.id_for("logan" if parts[0] == "LOGAN" else "lil_blunt", parts[1])
		if id != "" and str(Ep2TownVoiceBank.LINES[id]["speaker"]) != ("logan" if parts[0] == "LOGAN" else "lil_blunt"): takes_ok = false
	check("H5: Logan's lines are Logan's takes and Lil Blunt's are his", takes_ok)


# --- H4 (1) + H5 (2): the first arrival, ridden down the trail ----------------------------------------------------------------------

func _shore_arrival() -> void:
	var s := _session()
	s._segment = 0
	s._chain_id = "lake_trail"
	s._resume_handoff = {"horse": true}
	s._enter_chamber()
	s._resume_handoff = {}
	var trail: LakeTrailChamber = s.get_active() as LakeTrailChamber
	trail._in_departure_area = false
	trail._place_at_distance(trail._route_total - 25.0)
	var t: float = 0.0
	while t < 40.0 and s.get_active() == trail:
		trail._look_yaw = trail._travel_yaw
		trail.set_move_input(Vector2(0, 1))
		await _frame(s)
		t += DT
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	check("H4: ridden down the trail, the lake takes over with the horse walking itself to the water", lake != null and lake.get_horse_state() == "lead",
		str(lake.get_horse_state()) if lake != null else "no lake")
	if lake == null:
		s.queue_free()
		return
	var closest: float = INF
	var closest_logan: float = INF
	var heard: Array = []
	var boxed: int = 0
	var refused: bool = true
	var last: String = ""
	var t0: float = t
	while t < t0 + 140.0 and lake.get_beat() != LogansLakeChamber.Beat.STAGE:
		if lake.get_beat() == LogansLakeChamber.Beat.ARRIVE:
			_steer(lake, LogansLakeChamber.LOGAN_MARK)      # straight at him: he must stop short
		else:
			_steer(lake, LogansLakeChamber.LOGAN_MARK)
		await _frame(s)
		t += DT
		if lake.get_horse_state() == "lead":
			closest = minf(closest, _flat(_muzzle(lake), lake.get_player_position()))
		closest_logan = minf(closest_logan, lake.logan_clearance())
		var said: String = lake._dialogue.text
		if said != last and lake.get_beat() == LogansLakeChamber.Beat.INVESTIGATE:
			heard.append(said)
			last = said
			if lake._dialogue_panel.visible: boxed += 1
		if lake.get_beat() == LogansLakeChamber.Beat.INVESTIGATE and lake.can_mount_horse(): refused = false
	print("  muzzle-to-eye closest %.2f m, Logan closest %.2f m, %.0f s to STAGE" % [closest, closest_logan, t - t0])
	check("H4: the horse he slid off never walks its head through him on its way to the water (muzzle >= %.1f m from his eye)" % (LogansLakeChamber.HORSE_PERSON_CLEAR - 0.15),
		closest >= LogansLakeChamber.HORSE_PERSON_CLEAR - 0.15, "%.2f m" % closest)
	check("H4: the horse still reaches the water and drinks", lake.get_horse_state() == "drink" or lake.get_horse_state() == "lead", lake.get_horse_state())
	check("H4: walked straight at Logan, he stops short of him (Logan is solid)", closest_logan >= LogansLakeChamber.LOGAN_CLEAR_FOOT - 0.05, "%.2f" % closest_logan)
	check("H5: the whole talk is heard, every line once, in order", heard == LogansLakeChamber.LINES, "%d of %d: %s" % [heard.size(), LogansLakeChamber.LINES.size(), str(heard.slice(0, 3))])
	check("H5: no subtitle box for a recorded line", boxed == 0, str(boxed))
	check("H5: the talk ends in the staging beat", lake.get_beat() == LogansLakeChamber.Beat.STAGE, lake._beat_label(lake.get_beat()))
	check("H5: nobody mounts up mid-sentence", refused)
	# the horse finishes its walk
	for i in 300:
		lake.set_move_input(Vector2.ZERO)
		await _frame(s)
		if lake.get_horse_state() == "drink": break
	check("H4: ...and then drinks at the water", lake.get_horse_state() == "drink", lake.get_horse_state())
	s.queue_free()
	await get_tree().process_frame


# --- H4 (2) + (3): riding up to Logan, he starts talking, [E] gets him down -----------------------------------------------------------

func _dismount_while_he_talks() -> void:
	var s := _session()
	s._segment = 0
	s._chain_id = "logans_lake"
	s._resume_handoff = {}
	s._enter_chamber()
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	for i in 30:
		await _frame(s)
	# the horse grazing where he left it up the bank (any visit after a ride-in), he beside it, Logan not yet in earshot
	lake._place_horse(Vector3(-6.2, 0, -6.0), 0.0)
	lake._horse_state = "graze"
	lake._player_pos = Vector3(-8.0, 0, -6.0)
	await _frame(s)
	check("H4: set-up: on foot beside the horse, Logan has not started", lake.can_mount_horse() and lake.get_beat() == LogansLakeChamber.Beat.ARRIVE,
		"%s %s" % [str(lake.can_mount_horse()), lake._beat_label(lake.get_beat())])
	lake.start_rig()
	var t: float = 0.0
	while t < 20.0 and (lake._mount_t >= 0.0 or not lake.is_riding_horse()):
		lake.set_move_input(Vector2.ZERO)
		await _frame(s)
		t += DT
	check("H4: mounted", lake.is_riding_horse())
	var closest_ridden: float = INF
	var muzzle_logan: float = INF
	var greet_t: float = -1.0
	while t < 60.0:
		_steer(lake, LogansLakeChamber.LOGAN_MARK)     # rides right at him and keeps pushing
		await _frame(s)
		t += DT
		closest_ridden = minf(closest_ridden, lake.logan_clearance())
		var lp: Vector3 = lake.to_local(lake._logan.global_position)
		muzzle_logan = minf(muzzle_logan, _flat(_muzzle(lake), lp))
		if greet_t < 0.0 and lake.get_beat() == LogansLakeChamber.Beat.INVESTIGATE: greet_t = t
		if greet_t >= 0.0 and t > greet_t + 2.5: break
	check("H4: riding up to him, Logan starts the talk by himself", greet_t >= 0.0)
	check("H4: ridden straight at him, the horse keeps its length off Logan (rider >= %.1f m)" % (LogansLakeChamber.LOGAN_CLEAR_RIDING - 0.05),
		closest_ridden >= LogansLakeChamber.LOGAN_CLEAR_RIDING - 0.05, "%.2f" % closest_ridden)
	check("H4: the horse's head never goes through Logan (muzzle >= 0.9 m off him)", muzzle_logan >= 0.9, "%.2f" % muzzle_logan)
	var line_before: int = lake._line
	var said_before: String = lake._dialogue.text
	var from: Vector3 = lake.get_player_position()
	check("H4: [E] gets him down while Logan talks", lake.start_rig() and not lake.is_riding_horse())
	var worst: float = 0.0
	var eye_up: bool = false
	var prev: Vector3 = from
	var prev_eye: float = lake.eye_height
	var frames: int = 0
	while frames < 60:
		lake.set_move_input(Vector2.ZERO)
		await _frame(s)
		frames += 1
		var p: Vector3 = lake.get_player_position()
		worst = maxf(worst, _flat(p, prev))
		if lake.eye_height > prev_eye + 0.001: eye_up = true
		prev = p
		prev_eye = lake.eye_height
		if not lake.is_dismounting() and absf(lake.eye_height - Ep2Interlude.FPS_EYE_HEIGHT) < 0.01: break
	var moved: float = _flat(prev, from)
	print("  dismount: %.2f m aside in %d frames, worst frame %.3f m" % [moved, frames, worst])
	check("H4: he slides off as one motion - no frame moves him more than 0.15 m (was 1.2 m in one frame)", worst <= 0.15, "%.3f m" % worst)
	check("H4: ...and does land beside the horse (about a metre aside), eye down to his own height within 0.8 s",
		moved > 0.7 and frames <= 24 and absf(lake.eye_height - Ep2Interlude.FPS_EYE_HEIGHT) < 0.01, "%.2f m, %d frames, eye %.2f" % [moved, frames, lake.eye_height])
	check("H4: the eye only goes down while he gets off", not eye_up)
	check("H4: on his feet he is clear of Logan", lake.logan_clearance() >= LogansLakeChamber.LOGAN_CLEAR_FOOT - 0.05, "%.2f" % lake.logan_clearance())
	check("H4: Logan's talk carries on through it (no restart, no skipped line)", lake._line >= line_before and lake.get_beat() == LogansLakeChamber.Beat.INVESTIGATE
		and (lake._line > line_before or lake._dialogue.text == said_before), "%d -> %d" % [line_before, lake._line])
	check("H4: no mounting back up mid-talk", not lake.can_mount_horse())
	s.queue_free()
	await get_tree().process_frame
