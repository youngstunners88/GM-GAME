extends Node
## Founder prompt PROMPT_BACK_MINERS_2026-11-08: ambient local gold miners at the BACK of town. Checks what a player would see and bump into,
## in the real town chamber: they are there, behind the fronts (not on Main Street, not in a building, not in front of a door, not on a
## horse), solid to Lil Blunt, holding their tools in their hands, the seated one on a crate at his own hip height, and gunfire stops their
## work and turns them toward it before they go back to it.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("-- EP2 BACK-LOT MINERS")
	var town: GoldTownChamber = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	var miners: Ep2BackLotMiners = town._miners
	check("the miners are built with the town", miners != null and miners.miners.size() == Ep2BackLotMiners.MINERS.size(),
		"%d of %d" % [miners.miners.size() if miners else 0, Ep2BackLotMiners.MINERS.size()])
	if miners == null or miners.miners.is_empty():
		_done(town)
		return
	_test_placement(town, miners)
	await _test_hands_and_seat(miners)
	await _test_grip_whole_clip(miners)
	_test_voice_levels(miners)
	await _test_dig_ground(town, miners)
	await _test_talk(miners)
	await _test_danger(miners)
	_done(town)


func _done(town: Node) -> void:
	town.free()
	print("BACK_LOT_MINERS: %s" % ("ALL PASS" if failures == 0 else "%d FAIL" % failures))
	get_tree().quit(1 if failures else 0)


func _test_placement(town: GoldTownChamber, miners: Ep2BackLotMiners) -> void:
	var props: Array = town._town_col.get("props", [])
	for m in miners.miners:
		var p: Vector3 = m.folk.position
		var at := Vector2(p.x, p.z)
		check("%s is behind the fronts, off Main Street" % m.id, absf(p.x) > Ep2GoldTown.STREET_HALF + 8.0, "x=%.1f" % p.x)
		# not inside any building (or its porch)
		var inside: String = ""
		for e in Ep2GoldTown.LAYOUT:
			var piece: String = str(e[0])
			if not Ep2GoldTown.FOOTPRINT.has(piece): continue
			var fp: Array = Ep2GoldTown.FOOTPRINT[piece]
			var l: Vector3 = Ep2GoldTown.building_xform(e).affine_inverse() * p
			if absf(l.x) < float(fp[0]) * 0.5 + 0.6 and l.z > -float(fp[1]) - 0.6 and l.z < Ep2GoldTown.PORCH_DEPTH + 0.6:
				inside = piece
		check("%s stands in the open, not inside a building" % m.id, inside == "", inside)
		# well clear of every door anyone uses
		var near_door: float = INF
		for e in Ep2GoldTown.LAYOUT:
			var piece: String = str(e[0])
			if Ep2GoldTown.FOOTPRINT.has(piece) and float(Ep2GoldTown.FOOTPRINT[piece][2]) > 0.0:
				var d: Vector3 = Ep2GoldTown.door_world(piece, 1.0)
				near_door = minf(near_door, Vector2(d.x - p.x, d.z - p.z).length())
		check("%s is nowhere near a door" % m.id, near_door > 4.0, "%.1f m" % near_door)
		var horse: float = INF
		for h in Ep2TownLife.HORSES:
			horse = minf(horse, Vector2(float(h[0]) - p.x, float(h[1]) - p.z).length())
		check("%s is clear of the horses" % m.id, horse > 3.0, "%.1f m" % horse)
		# solid: the town's collision pushes Lil Blunt out of him
		var pushed: Vector2 = Ep2GoldTown.collide(at, 0.3, town._town_col.get("walls", []), props)
		check("%s is solid to Lil Blunt" % m.id, pushed.distance_to(at) > 0.4, "pushed %.2f m" % pushed.distance_to(at))
	# clusters of 2-4 (the founder's "clusters of 2-4, small radius")
	var lots: Dictionary = {}
	for m in miners.miners:
		var side: String = "L" if m.folk.position.x < 0.0 else "R"
		lots[side] = int(lots.get(side, 0)) + 1
	for side in lots:
		check("lot %s holds a cluster of 2-4" % side, int(lots[side]) >= 2 and int(lots[side]) <= 4, str(lots[side]))


func _test_hands_and_seat(miners: Ep2BackLotMiners) -> void:
	for i in 30:
		await get_tree().process_frame
	for m in miners.miners:
		var want: String = str(Ep2BackLotMiners.MINERS.filter(func(r): return r["id"] == m.id)[0]["clip"]).to_lower()
		check("%s is at his work (%s)" % [m.id, want], m.folk.current_clip() == want, m.folk.current_clip())
		if m.tool != null:
			var axis: Vector3 = m.tool.global_transform.basis.y.normalized()
			var base: Vector3 = m.tool.global_transform.origin
			var hands: Array = [m.hand, m.hand_l] if m.two_hands else [m.hand]
			for h in hands:
				# F3 (founder 2026-12-06): the PALM, measured from his own skin, on the handle - not the wrist joint 10-13 cm behind it
				var g: Vector3 = _palm_now(m, h)
				var off: Vector3 = (g - base) - axis * (g - base).dot(axis)
				var along: float = (g - base).dot(axis)
				check("%s's %s palm is on his %s's handle" % [m.id, m.skel.get_bone_name(h), m.tool_kind], off.length() < 0.02 and along > -0.05 and along < float(Ep2BackLotMiners.TOOL_LEN[m.tool_kind]) + 0.02,
					"%.3f m off, %.2f m along" % [off.length(), along])
	# the swing really moves: the pick's head travels over a second of the clip
	var dig = miners.miner("digger")
	if dig != null and dig.tool != null:
		var lo: float = INF
		var hi: float = -INF
		for i in 60:
			await get_tree().process_frame
			var head: Vector3 = dig.tool.global_transform * Vector3(0, 0.95, 0)
			lo = minf(lo, head.y); hi = maxf(hi, head.y)
		check("the digger swings his pick (head rises and falls)", hi - lo > 0.4, "%.2f m of travel" % (hi - lo))
	# now and then the forkman stands his fork up and kneels to pull a rock out of the heap, then goes back to it
	var fork = miners.miner("forkman")
	if fork != null and fork.extra != "":
		fork.extra_t = 0.01
		for i in 4: await get_tree().process_frame
		var up: float = fork.tool.global_transform.basis.y.normalized().y
		check("the forkman kneels to his rock pull, the fork stood up beside him", fork.folk.current_clip() == "lift" and up > 0.95,
			"%s, fork up %.2f" % [fork.folk.current_clip(), up])
		fork.extra_t = -0.01
		for i in 3: await get_tree().process_frame
		check("then he is back on his fork", fork.folk.current_clip() == "observe", fork.folk.current_clip())
	for row in Ep2BackLotMiners.MINERS:
		if not bool(row.get("seat", false)): continue
		var id: String = str(row["id"])
		var m = null
		for x in miners.miners:
			if x.id == id: m = x
		if m == null: continue
		var hips: int = Ep2BackLotMiners._bone(m.skel, ["hips", "pelvis"])
		var hy: float = (m.skel.global_transform * m.skel.get_bone_global_pose(hips)).origin.y
		var seat: float = float(miners.get_meta("seat_top_" + id, -1.0))
		check("%s sits on his crate, not on the air" % id, seat > 0.25 and hy > seat - 0.02 and hy - seat < 0.2, "hips %.2f, crate top %.2f" % [hy, seat])


func _test_danger(miners: Ep2BackLotMiners) -> void:
	var m = miners.miners[0]
	var shot := Vector3(0.0, 0.0, 1420.0)
	miners.notify_danger(shot)
	await get_tree().create_timer(1.5).timeout
	check("a shot stops the work: he turns to look", m.folk.current_clip() in ["alert", "observe"], m.folk.current_clip())
	var to_shot: Vector3 = Vector3(shot.x - m.folk.position.x, 0.0, shot.z - m.folk.position.z).normalized()
	var fwd: Vector3 = m.folk.global_transform.basis.z.normalized()
	check("he faces the gunfire", fwd.dot(to_shot) > 0.8, "dot %.2f" % fwd.dot(to_shot))
	for x in miners.miners: x.alert_t = 0.01
	for i in 5:
		await get_tree().process_frame
	check("then he goes back to work", m.folk.current_clip() == str(Ep2BackLotMiners.MINERS[0]["clip"]).to_lower(), m.folk.current_clip())


## Founder 2026-11-08: they converse about day 88, the certificates, the auctions and Jack Hammer - voiced, only within earshot.
func _test_talk(miners: Ep2BackLotMiners) -> void:
	for id in ["miners_day88_1", "miners_certs_1", "miners_hammer_5"]:
		check("line %s has its recorded take" % id, Ep2TownVoiceBank.stream(id) != null)
	# Main Street, and the edge of each lot 6 m from the men: nobody talks to someone who is not beside them
	for at in [Vector3(0, 0, 1400), Vector3(-15.0, 0, 1426.0), Vector3(17.0, 0, 1431.0)]:
		miners.player_pos = at
		for lot in miners._lot: miners._lot[lot]["t"] = 0.0
		for i in 5: await get_tree().process_frame
	check("no talk with nobody beside them", miners.talks_done.is_empty(), str(miners.talks_done))
	for lot in ["L", "R"]:
		miners.talks_done.clear()
		var talk: Array = Ep2BackLotMiners.TALKS[lot][int(miners._lot[lot]["talk"])]
		var faced_ok: bool = true
		var voiced: bool = true
		for k in talk.size():
			miners._lot[lot]["t"] = 0.0
			var who = miners.miner(str(talk[k][0]))
			var partner = miners._partner(talk, k)
			miners.player_pos = (who.folk.position + partner.folk.position) * 0.5      # between the two men talking
			for i in 3: await get_tree().process_frame
			voiced = voiced and who.voice.playing
			if k > 0:
				var to = miners.miner(str(talk[k - 1][0]))
				if to != who:
					await get_tree().create_timer(0.6).timeout
					var d: Vector3 = Vector3(to.folk.position.x - who.folk.position.x, 0, to.folk.position.z - who.folk.position.z).normalized()
					faced_ok = faced_ok and who.folk.global_transform.basis.z.normalized().dot(d) > 0.7
		var said: Array = miners.talks_done.map(func(x): return x[1])
		check("lot %s plays a whole talk in order" % lot, said == talk.map(func(x): return x[1]), str(said))
		check("lot %s: every line is heard from the speaker" % lot, voiced)
		check("lot %s: each speaker turns to the man he answers" % lot, faced_ok)
		miners._lot[lot]["t"] = 0.0
		for i in 3: await get_tree().process_frame
		check("lot %s goes back to work after the talk" % lot, miners.miners.filter(func(m): return m.lot == lot and m.talking).is_empty())
	miners.player_pos = Vector3(0, 0, -9999)


# ---- F3 (founder 2026-12-06, image1): grips, voices, dug ground ----------------------------------------------------------------------

## A hand's palm in the world: the centre of the skin its bone carries (Ep2SpatialFit, measured here, not the miners' own cached value).
var _palm_cache: Dictionary = {}
func _palm_now(m, bone: int) -> Vector3:
	var key: String = "%s/%d" % [m.id, bone]
	if not _palm_cache.has(key):
		var pts: PackedVector3Array = Ep2SpatialFit.bone_local_points(m.folk, m.skel.get_bone_name(bone))
		var c := Vector3.ZERO
		for p in pts: c += p
		_palm_cache[key] = c / maxf(pts.size(), 1)
	return (m.skel.global_transform * m.skel.get_bone_global_pose(bone)) * (_palm_cache[key] as Vector3)


func _seg_dist(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
	return p.distance_to(a + ab * t)


## Every drawn frame across a whole pass of each clip, every holding palm within 2 cm of its handle (image1: "a raised tool held by one
## hand with the shaft floating" - the handle trailed the swing by a frame and ran through the wrist joint: 28 cm at worst).
func _test_grip_whole_clip(miners: Ep2BackLotMiners) -> void:
	miners.player_pos = Vector3(0, 0, -9999)
	var worst: Dictionary = {}
	var clip_s: float = 0.0
	for m in miners.miners:
		if m.tool != null:
			var ap: AnimationPlayer = m.folk.anim_player()
			clip_s = maxf(clip_s, (ap.current_animation_length if ap != null else 2.0) + 0.2)
	var frames: int = 0
	var t: float = 0.0
	while t < clip_s:                                   # a whole pass of the longest clip, whatever the frame rate (CI runs unpinned)
		await get_tree().process_frame
		t += get_process_delta_time()
		frames += 1
		for m in miners.miners:
			if m.tool == null or m.talking or m.alert_t > 0.0 or (m.extra != "" and m.extra_t < 0.0): continue
			var a: Vector3 = m.tool.global_transform.origin
			var b: Vector3 = m.tool.global_transform * Vector3(0, float(Ep2BackLotMiners.TOOL_LEN[m.tool_kind]), 0)
			for h in ([m.hand, m.hand_l] if m.two_hands else [m.hand]):
				var k: String = "%s %s" % [m.id, m.skel.get_bone_name(h)]
				worst[k] = maxf(float(worst.get(k, 0.0)), _seg_dist(_palm_now(m, h), a, b) * 100.0)
	for k in worst:
		check("%s palm stays on the handle through the whole clip (%d frames)" % [k, frames], float(worst[k]) < 2.0, "worst %.2f cm" % float(worst[k]))
	# talking: one hand on it, the working end planted - that hand still holds it
	for m in miners.miners:
		if m.tool != null: m.talking = true
	var worst_t: float = 0.0
	for f in 20:
		await get_tree().process_frame
		for m in miners.miners:
			if m.tool == null: continue
			var a: Vector3 = m.tool.global_transform.origin
			var b: Vector3 = m.tool.global_transform * Vector3(0, float(Ep2BackLotMiners.TOOL_LEN[m.tool_kind]), 0)
			worst_t = maxf(worst_t, _seg_dist(_palm_now(m, m.hand), a, b) * 100.0)
	check("talking, each tool man's right palm holds his planted tool", worst_t < 2.0, "worst %.2f cm" % worst_t)
	for m in miners.miners:
		m.talking = false


## The talk must sit over the music wherever they talk (TALK_REACH): the duck reaches that far, and speech beats music by >= 6 dB there
## and well past it, at 6, 12 and 16 m (from the measured takes and theme through Godot's inverse-distance law with the players' REAL settings).
func _test_voice_levels(miners: Ep2BackLotMiners) -> void:
	var m = miners.miner("talker_a")
	if m == null: return
	var v: AudioStreamPlayer3D = m.voice
	check("the miners' voices use inverse-distance falloff", v.attenuation_model == AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE)
	for d in [6.0, 12.0, 16.0]:
		var before: float = Ep2BackLotMiners.speech_over_music_db(d, 6.0, -3.0, 3.0, -12.0 if d <= 12.0 else 0.0)
		var now: float = Ep2BackLotMiners.speech_over_music_db(d, v.unit_size, v.volume_db, v.max_db, Ep2BackLotMiners.DUCK_DB)
		print("  speech over music at %2d m: before %+.1f dB, now %+.1f dB" % [int(d), before, now])
		check("at %d m their talk is %.1f dB over the music (>= +6)" % [int(d), now], now >= 6.0)
	# the loudest take (-2.9 dBTP) never clips at the max_db cap
	check("their loudest take stays under 0 dBTP", -2.9 + v.volume_db + v.max_db < 0.0, "%+.1f dBTP" % (-2.9 + v.volume_db + v.max_db))
	# the duck reaches TALK_REACH: a line said at the edge of it dips the music to DUCK_DB
	var am: Node = get_node_or_null("/root/AudioManager")
	var take: AudioStream = Ep2TownVoiceBank.stream("miners_certs_1")
	if am != null and take != null:
		var mouth := AudioStreamPlayer3D.new()
		add_child(mouth)
		var ducked: bool = Ep2Speech.play_3d(mouth, take, Ep2BackLotMiners.TALK_REACH - 0.1, Ep2BackLotMiners.TALK_REACH, Ep2BackLotMiners.DUCK_DB)
		check("a miner's line at the edge of TALK_REACH ducks the music", ducked and am.is_speech_ducking()
			and is_equal_approx(am._duck_target_db, Ep2BackLotMiners.DUCK_DB), "target %.1f dB" % am._duck_target_db)
		check("...eased in, not dropped", am._talk_duck_eased)
		mouth.stop()
		mouth.queue_free()
		am._restore_after_voice(am._voice_gen)


## Digging marks the ground: the heap is a real pile (not a flat disc), each pick strike puffs dust, throws clods onto it and grows it,
## and a checkpoint rollback puts it back as it was.
func _test_dig_ground(town: GoldTownChamber, miners: Ep2BackLotMiners) -> void:
	miners.player_pos = Vector3(0, 0, -9999)
	for m in miners.miners:
		if m.heap == null: continue
		var box := AABB()
		var first: bool = true
		for mi in m.heap.find_children("*", "MeshInstance3D", true, false):
			var bb: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			box = bb if first else box.merge(bb)
			first = false
		var g: float = Ep2GoldTown.ground_y(m.heap.global_position)
		var rise: float = box.end.y - g
		check("%s's heap is a pile, not a flat disc" % m.id, rise > 0.18, "%.2f m high" % rise)
	var dig = miners.miner("digger")
	if dig == null or dig.heap == null:
		check("the digger has a heap to dig", false)
		return
	var pile: Node3D = dig.heap.get_node("Pile")
	var s0: Vector3 = pile.scale
	var n0: int = dig.strikes
	var puffs: int = 0
	var was: bool = false
	var t: float = 0.0
	while t < 5.0:                                      # 5 s of digging, whatever the frame rate
		await get_tree().process_frame
		t += get_process_delta_time()
		if dig.puff.emitting and not was: puffs += 1
		was = dig.puff.emitting
	var n: int = dig.strikes - n0
	check("the digger's pick strikes the ground over 5 s", n >= 2, "%d strikes" % n)
	check("each strike puffs dust where it bit", puffs >= 1 and dig.puff.global_position.distance_to(dig.heap.global_position) < 2.0,
		"%d puffs, %.2f m from the heap" % [puffs, dig.puff.global_position.distance_to(dig.heap.global_position)])
	check("the heap grows as he digs", pile.scale.y > s0.y + 0.03, "%.2f -> %.2f" % [s0.y, pile.scale.y])
	check("thrown clods land on it", miners._clods.size() >= 3, "%d clods" % miners._clods.size())
	check("a pit opens where the pick bites", dig.pit != null and dig.pit.global_position.distance_to(dig.puff.global_position) < 0.6)
	# one strike per swing, not a wobble at the bottom of it: 5 s of a 1.42 s swing
	var swing: float = dig.folk.anim_player().current_animation_length
	check("one strike per swing", n <= int(ceil(5.0 / swing)) + 1, "%d strikes in 5 s, swing %.2f s" % [n, swing])
	town.clear_attempt_fx()                     # what a checkpoint rollback calls
	await get_tree().process_frame
	check("a checkpoint rollback puts the dug ground back", pile.scale.is_equal_approx(Vector3.ONE) and miners._clods.is_empty() and dig.strikes == 0
		and dig.pit == null,
		"scale %s, %d clods" % [pile.scale, miners._clods.size()])
