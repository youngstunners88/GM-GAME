extends Node
## Talking gestures of the Sheriff, Mike Dean and Dude (prompt 2026-12-22): on the right words, at the right place, both hands to the
## head before the prayer, arms back down after, nothing held up.
var checks := 0
var failures := 0
const D := 1.0 / 30.0
const SPEAKERS := ["sheriff", "minister", "dude"]

func check(label: String, ok: bool, note: String = "") -> void:
	checks += 1
	if not ok: failures += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, note])

func _ready() -> void:
	var c: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	var yard: Ep2StableYard = c._stable_yard
	var rigs: Dictionary = {"sheriff": c._gestures.get("sheriff"), "minister": c._gestures.get("minister"), "dude": yard._dude_gesture}
	check("all three have the gesture layer", not rigs.values().has(null))
	if rigs.values().has(null):
		_finish()
		return
	for g in rigs.values(): (g as Node).set_process(false)
	var bad: Array = []
	for id in Ep2NpcGesture.CUES:
		var row: Dictionary = Ep2TownVoiceBank.LINES.get(id, {})
		for cue in Ep2NpcGesture.CUES[id]:
			if not str(cue[2]) in str(row.get("text", "")) or str(row.get("speaker", "")) not in SPEAKERS: bad.append([id, cue[2]])
			elif cue[1] not in ["", "Fallen"] and not is_instance_valid(rigs[row["speaker"]].aims.get(cue[1])): bad.append([id, cue[1]])
	check("every gesture lands on words its line really says, at a place that exists", bad.is_empty(), str(bad))
	var armory: Node3D = rigs.sheriff.aims["Armory"]
	check("the Armory aim is the Armory's own door, off Main Street", armory.global_position.distance_to(Ep2GoldTown.door_world("Bldg_Armory", 0.0)) < 2.0 and absf(armory.global_position.x) > Ep2GoldTown.STREET_HALF)

	var stuck: float = _body_share_of_hands(rigs.sheriff)
	check("the Sheriff's hands and cuffs belong to his arms, not to his coat", stuck < 0.02, "(%.2f)" % stuck)
	stuck = _body_share_of_hands(rigs.minister)
	check("so do Mike Dean's", stuck < 0.02, "(%.2f)" % stuck)

	# every pointing line, spoken where it is spoken in the story
	for id in Ep2NpcGesture.CUES:
		if id == "town_panic_00": continue
		var speaker: String = Ep2TownVoiceBank.LINES[id]["speaker"]
		var g: Ep2NpcGesture = rigs[speaker]
		var who: Ep2TownFolk = g.folk
		var home: Vector3 = who.position
		var to: Vector3 = Ep2GoldTown.local_to_world("Bldg_Certificates", GoldTownChamber.OFFICE_SPOT)
		if id == "town_job_02":
			who.place(Vector3(0.0, 0.0, 1426.0))
			to = Vector3(0.0, 0.0, 1424.0)
		elif id == "town_job_03":
			who.place(c._jail_spot("sheriff"))
			to = c._jail_spot("visit")
		elif speaker == "dude": to = home + Vector3(2.4, 0.0, 0.5)
		if speaker == "minister": who.hold_clip("Idle")         # on his feet (Ep2SeatedSpeaker has him up by then; ep2_minister_chair_test)
		who.face_point(to)
		who.rotation.y = who.facing
		await _run(who, g, 0.2)
		g.play_line(id)
		var t: float = 0.0
		var worst: float = 0.0
		var up: float = 1.0
		for cue in Ep2NpcGesture.CUES[id]:
			var peak: float = Ep2NpcGesture.said_at(id, cue[2]) + 0.6
			await _run(who, g, maxf(D, peak - t))
			t = maxf(t, peak)
			up = minf(up, g.raised() if g.drawn() == cue[0] else 0.0)
			if cue[1] != "": worst = maxf(worst, await _off(who, g))
		check("%s: the arm is up on its words and on its mark" % id, up > 0.95 and worst < 12.0, "(up %.2f, off %.1f deg)" % [up, worst])
		await _run(who, g, float(Ep2TownVoiceBank.LINES[id]["seconds"]) + 1.0 - t)
		check("%s: arm down and facing him again" % id, g.raised() == 0.0 and absf(wrapf(who.rotation.y - who.facing, -PI, PI)) < 0.05)
		who.place(home)

	rigs.minister.folk.hold_clip("SitIdle")
	_variety("first", GoldTownChamber.MINISTER1_LINES)
	_variety("second", GoldTownChamber.MINISTER2_LINES)

	# setting off drops the arm
	var sg: Ep2NpcGesture = rigs.sheriff
	sg.play_gesture("point", armory, 5.0)
	await _run(sg.folk, sg, 0.6)
	var was_up: bool = sg.raised() > 0.95
	sg.folk.walk_to(sg.folk.position + Vector3(2.0, 0.0, 0.0))
	await _run(sg.folk, sg, 0.25)
	check("walking off drops the arm at once", was_up and sg.raised() == 0.0 and is_nan(sg.folk.gesture_yaw))
	sg.folk.stop()

	# the real beat: out of the office, hands to his head, then the prayer
	var m: Ep2NpcGesture = rigs.minister
	c._player_pos = GoldTownChamber.DUEL_MARK
	c._opp.place(GoldTownChamber.OPP_MARK)
	c._opp.fall_dead()
	c._advance_to(GoldTownChamber.Beat.WON)
	var spoken: Array = []
	c.line_spoken.connect(func(id: String) -> void: spoken.append(id))
	var shock_at: float = -1.0
	var kneel_at: float = -1.0
	var hand_gap: float = 9.0
	var on_line: bool = false
	var ran_with_hands: bool = false
	var blocked: bool = false
	var now: float = 0.0
	while now < 60.0 and kneel_at < 0.0:
		c.step(D)
		for g in rigs.values(): g.tick(D)
		now += D
		if m.drawn() == "head" and m.raised() > 0.98:
			if shock_at < 0.0: shock_at = now
			if "town_panic_00" in spoken and not on_line:
				on_line = true
				hand_gap = await _hands_from_head(m)
			blocked = blocked or c._show_blocks_control
		ran_with_hands = ran_with_hands or (m.folk.is_walking() and m.raised() > 0.98)
		if c._minister_task == "kneeling": kneel_at = now
		if c._minister_task == "to_body" and m.folk.is_walking() and int(now / D) % 10 == 0: await get_tree().process_frame
	check("out of the office he puts both hands to his head", shock_at > 0.0, "(%.1f s)" % shock_at)
	check("they are there while he cries out, at his head", on_line and hand_gap < 0.34, "(wrist %.2f m from the head joint)" % hand_gap)
	check("then he prays, arms his own again", kneel_at > shock_at and shock_at > 0.0 and m.raised() < 0.05, "(%.1f s)" % kneel_at)
	for i in 90:
		c.step(D)
		m.tick(D)
	var palms: Array = await _bones(m, [m._rig.left.h, m._rig.right.h])
	check("his hands are joined in the prayer", palms.size() == 2 and palms[0].distance_to(palms[1]) < 0.12, "(%.2f m)" % (palms[0].distance_to(palms[1]) if palms.size() == 2 else 9.0))
	check("he never runs with his hands up, and Lil Blunt is never held", not ran_with_hands and not blocked)
	_finish()

## The most any hand vertex is held by a bone that is not in the arm.
func _body_share_of_hands(g: Ep2NpcGesture) -> float:
	var sk: Skeleton3D = g.get_skeleton()
	var worst: float = 0.0
	var seen: int = 0
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.skin == null or m.name == "MouthInside": continue
		for s in m.mesh.get_surface_count():
			var a: Array = m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var per: int = a[Mesh.ARRAY_BONES].size() / maxi(1, v.size())
			var wide: float = 0.0
			for p in v: wide = maxf(wide, absf(p.x))
			for i in v.size():
				if absf(v[i].x) < wide * 0.8: continue
				seen += 1
				var body: float = 0.0
				for k in per:
					var bi: int = a[Mesh.ARRAY_BONES][i * per + k]
					var bone: String = m.skin.get_bind_name(bi)
					if bone == "": bone = sk.get_bone_name(m.skin.get_bind_bone(bi))
					if not ("arm" in bone.to_lower() or "Hand" in bone): body += a[Mesh.ARRAY_WEIGHTS][i * per + k]
				worst = maxf(worst, body)
	return worst if seen > 50 else 1.0

## Mike Dean's hands over one office visit: every line has its own, five kinds or more, never the same twice running, with still moments.
func _variety(visit: String, lines: Array) -> void:
	var run: Array = []
	var bare: Array = []
	var busy: float = 0.0
	var talk: float = 0.0
	for ln in lines:
		if ln[0] != "MIKE DEAN": continue
		var id: String = Ep2TownVoiceBank.id_for("minister", ln[1])
		talk += float(Ep2TownVoiceBank.LINES[id]["seconds"])
		if not Ep2NpcGesture.CUES.has(id): bare.append(id)
		for cue in Ep2NpcGesture.CUES.get(id, []):
			busy += float(cue[3]) + Ep2NpcGesture.EASE_IN * 0.5 + Ep2NpcGesture.EASE_OUT * 0.5
			run.append(cue)
	var kinds: Dictionary = {}
	var twice: Array = []
	for i in run.size():
		var on_wall: bool = run[i][0] == "present"
		kinds[run[i][0]] = int(kinds.get(run[i][0], 0)) + 1
		if i > 0 and run[i][0] == run[i - 1][0] and not on_wall: twice.append(run[i])
	var most: int = 0
	for k in kinds:
		if k != "present": most = maxi(most, kinds[k])
	check("Mike Dean's %s visit: every line of his has a gesture" % visit, bare.is_empty(), str(bare))
	check("...five kinds or more, none twice running, none but the wall more than twice", kinds.size() >= 5 and twice.is_empty() and most <= 2, str(kinds))
	check("...and his hands rest between them (40-60 % of his talk)", busy / talk > 0.38 and busy / talk < 0.62, "(%.0f %%)" % (100.0 * busy / talk))

func _finish() -> void:
	print("EP2_NPC_GESTURE: %d checks, %d failed" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)

func _run(who: Ep2TownFolk, g: Ep2NpcGesture, seconds: float) -> void:
	for i in maxi(1, int(round(seconds / D))):
		who.step(D)
		g.tick(D)
	await get_tree().process_frame

func _bones(g: Ep2NpcGesture, bones: Array) -> Array:
	var sk: Skeleton3D = g.get_skeleton()
	var got: Array = []
	var read := func() -> void:
		got.clear()
		for b in bones: got.append(sk.global_transform * sk.get_bone_global_pose(b).origin)
	g.modification_processed.connect(read)
	for i in 4:
		g.folk.anim_player().advance(0.001)
		await get_tree().process_frame
		if not got.is_empty(): break
	g.modification_processed.disconnect(read)
	return got

## Degrees (level) between the drawn shoulder-to-wrist line and the line to the place.
func _off(_who: Ep2TownFolk, g: Ep2NpcGesture) -> float:
	var arm: Dictionary = g._rig["left" if g._left else "right"]
	var p: Array = await _bones(g, [arm.a, arm.h])
	if p.size() < 2: return 180.0
	var d: Vector3 = p[1] - p[0]
	var w: Vector3 = g._aim_point(g._aim) - p[0]
	return absf(rad_to_deg(Vector2(d.x, d.z).angle_to(Vector2(w.x, w.z))))

func _hands_from_head(g: Ep2NpcGesture) -> float:
	var p: Array = await _bones(g, [g._rig.head, g._rig.left.h, g._rig.right.h])
	return maxf(p[0].distance_to(p[1]), p[0].distance_to(p[2])) if p.size() == 3 else 9.0
