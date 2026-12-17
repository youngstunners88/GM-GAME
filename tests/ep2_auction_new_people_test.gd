extends Node
## EP2 AUCTION NEW PEOPLE gate (founder prompt 2026-12-16, workstream F): the 13 kept founder GLBs (7 created characters held 2026-12-17)
## in the real auction hall, their placement/no-go/spacing audit, their clips/solid/fall, and the autonomous rich-crowd chatter.
## Run: godot --headless --path . res://tests/ep2_auction_new_people_test.tscn  ->  EP2_AUCTION_NEW_PEOPLE: N checks, 0 FAIL
const NEW_PEOPLE := "res://src/episode2/extras/auction/new_people.gd"
const CHATTER := "res://src/episode2/extras/auction/auction_chatter.gd"
const CAST_MD := "res://design/ep2/auction/new-people-20261216/CAST.md"
const TOWN_AUDIO := "res://assets/town-audio.json"
const DT := 1.0 / 30.0
const KNEE := 46.0
const OUT := 2.2
const PLAYER_IN := Vector3(0.4, 0.12, 9.0)
const PREMADE_IDS := ["CwhRBWXzGAHq8TQ4Fs17", "EXAVITQu4vr4xnSDxMaL", "FGY2WhTYpPnrIDTdsKH5", "IKne3meq5aSn9XLyUdCD",
	"JBFqnCBsd6RMkjVDRZzb", "N2lVS1w4EtoT3dr4eOWO", "SAz9YHcvj6GT2YYXdXww", "SOYHLrjzK2X1ezoPC6cr", "TX3LPaxmHKxFdv7VOQHJ",
	"Xb7hH8MSUJpSbSDYk0k2", "XrExE9yKIg1WjnnlVkGX", "bIHbv24MWmeRgasZH58o", "cgSgspJ2msm6clMCkdW9", "cjVigY5qzO86Huf0OWal",
	"hpp4J3VqNfWAUOO0d1Us", "iP95p4xoKVk53GoZ742B", "nPczCjzI2devNBz1zQrb", "onwK4e9ZLuTAKqWW03F9", "pFZP5JQG7iQjIQuC4Bku",
	"pNInz6obpgDQGcFmaJgB", "pqHfZKP75CvOlQylNhV4"]
const EXISTING_FILES := ["auction_band_bass.glb", "auction_band_fiddle.glb", "auction_band_guitar.glb", "auction_band_harmonica.glb",
	"auction_band_lead.glb", "auction_checker_a.glb", "auction_checker_b.glb", "hammer_tommy_a.glb", "hammer_tommy_b.glb",
	"hammer_tommy_gold.glb", "hotel_daisy.glb", "hotel_scarlett.glb", "jack_hammer.glb", "minister_mike_dean.glb",
	"prisoner_accomplice.glb", "shopkeeper_general.glb", "shopkeeper_hotel.glb", "townsboy.glb", "townsgirl_bob.glb",
	"townsgirl_braided.glb", "townsman_bald_worker.glb", "townsman_clerk.glb", "townsman_grandfather.glb", "townsman_oldtimer.glb",
	"townsman_rancher.glb", "townsman_youth.glb", "townswoman_dressmaker.glb", "townswoman_grandma.glb", "townswoman_grandmother.glb",
	"townswoman_lady.glb"]

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", label, "" if ok or detail.is_empty() else "  (" + detail + ")"])
	if not ok:
		failures += 1


static func _bi(sk: Skeleton3D, n: String) -> int:
	var want: String = n.to_lower()
	for i in sk.get_bone_count():
		var have: String = sk.get_bone_name(i).to_lower()
		if have == want or have.ends_with(":" + want) or have.ends_with("_" + want):
			return i
	return -1


## Copied from tests/ep2_hall_people_test.gd: [poses of 12 with an arm out, hand lift, max knee bend] for `clip` on `folk`.
static func clip_arms(folk: Ep2TownFolk, clip: String) -> Array:
	var ap: AnimationPlayer = folk.anim_player()
	var rigs: Array = folk.model.find_children("*", "Skeleton3D", true, false) if folk.model != null else []
	if ap == null or rigs.is_empty():
		return [-1, 0.0, 0.0]
	var name: String = ""
	for a in ap.get_animation_list():
		var an: String = str(a).to_lower()
		if an == clip or an.ends_with("/" + clip) or an.ends_with("|" + clip):
			name = str(a)
			break
	if name == "":
		return [-1, 0.0, 0.0]
	var sk: Skeleton3D = rigs[0]
	var ids := {}
	for n in ["Hips", "LeftArm", "RightArm", "LeftHand", "RightHand"]:
		ids[n] = _bi(sk, n)
	if ids.values().has(-1):
		return [-1, 0.0, 0.0]
	var legs: Array = []
	for side in ["Left", "Right"]:
		legs.append([_bi(sk, side + "UpLeg"), _bi(sk, side + "Leg"), _bi(sk, side + "Foot")])
	var anim: Animation = ap.get_animation(name)
	ap.play(name)
	var bad: int = 0
	var top: float = -9.0
	var knee: float = 0.0
	for k in 12:
		ap.seek(anim.length * (float(k) + 0.5) / 12.0, true)
		sk.force_update_all_bone_transforms()
		var c: Vector3 = sk.get_bone_global_pose(ids["Hips"]).origin
		var l: Vector3 = sk.get_bone_global_pose(ids["LeftArm"]).origin
		var r: Vector3 = sk.get_bone_global_pose(ids["RightArm"]).origin
		var half: float = maxf(Vector2(l.x - r.x, l.z - r.z).length() * 0.5, 0.01)
		var rest_h: float = maxf(absf(l.y - c.y), 0.01)
		var out_any: bool = false
		for side in ["Left", "Right"]:
			var sh: Vector3 = sk.get_bone_global_pose(ids[side + "Arm"]).origin
			var h: Vector3 = sk.get_bone_global_pose(ids[side + "Hand"]).origin
			if absf(h.y - sh.y) < rest_h * 0.45 and Vector2(h.x - c.x, h.z - c.z).length() / half > OUT:
				out_any = true
		bad += 1 if out_any else 0
		top = maxf(top, (sk.get_bone_global_pose(ids["RightHand"]).origin.y - r.y) / rest_h)
		for leg in legs:
			if leg[0] < 0 or leg[1] < 0 or leg[2] < 0:
				continue
			var p1: Vector3 = sk.get_bone_global_pose(leg[0]).origin
			var p2: Vector3 = sk.get_bone_global_pose(leg[1]).origin
			var p3: Vector3 = sk.get_bone_global_pose(leg[2]).origin
			knee = maxf(knee, 180.0 - rad_to_deg((p1 - p2).angle_to(p3 - p2)))
	ap.play("Idle")
	return [bad, top, knee]


func _seg_dist(p: Vector2, a: Vector2, c: Vector2) -> float:
	var ab: Vector2 = c - a
	var u: float = clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return (a + ab * u).distance_to(p)


func _v2(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _load_json(path: String) -> Dictionary:
	var txt: String = FileAccess.get_file_as_string(path)
	var j: Variant = JSON.parse_string(txt)
	return j if j is Dictionary else {}


func _ready() -> void:
	print("-- EP2 AUCTION NEW PEOPLE (2026-12-16)")
	var house := Ep2AuctionHouse.new()
	add_child(house)
	var calls: int = 0
	while not house.built and calls < 200:
		house.build_next()
		calls += 1
	check("the real auction hall builds inside BUILD_CALLS (%d of %d)" % [calls, Ep2AuctionHouse.BUILD_CALLS],
		house.built and calls <= Ep2AuctionHouse.BUILD_CALLS)
	if not house.built:
		_done()
		return
	var np: GDScript = load(NEW_PEOPLE)
	var rows: Array = np.get_script_constant_map().get("PEOPLE", [])
	var new_folk: Array = []
	for f in house._folk:
		if str((f as Node).name).begins_with("AuctionCrowd"):
			new_folk.append(f)
	check("all %d new people are built in the room (rows %d)" % [new_folk.size(), rows.size()], new_folk.size() == rows.size() and rows.size() == 13)
	var cast_txt: String = FileAccess.get_file_as_string(CAST_MD) if FileAccess.file_exists(CAST_MD) else ""
	var cast_missing: Array = []
	for row in rows:
		var id: String = str(row[0]).get_file().get_basename()
		if not cast_txt.contains(id):
			cast_missing.append(id)
	check("CAST.md lists every new model id (13)", cast_missing.is_empty(), str(cast_missing))

	# --- paths / no duplicates ---
	var new_paths: Array = []
	var row_paths: Array = []
	for row in rows:
		row_paths.append(str(row[0]))
	var seen_paths: Dictionary = {}
	var missing_files: Array = []
	for f in new_folk:
		var fp: String = ""
		if (f as Ep2TownFolk).model != null:
			fp = (f as Ep2TownFolk).model.scene_file_path
		if fp == "" or not FileAccess.file_exists(fp):
			missing_files.append(str((f as Node).name))
		new_paths.append(fp)
		seen_paths[fp] = true
	var unique_new: bool = seen_paths.size() == new_paths.size() and new_paths.size() == 13
	var in_cast: bool = new_paths.all(func(p: String) -> bool: return row_paths.has(p))
	check("every new person is a distinct new GLB (13 unique, all in the cast list, all present on disk)", unique_new and in_cast and missing_files.is_empty(), str(missing_files))
	# no new model path equals any existing hall model path
	var existing_hall: Dictionary = {}
	for f in house._folk + [house.jack, house.renegade]:
		if f == null or new_folk.has(f):
			continue
		var fp2: String = (f as Ep2TownFolk).model.scene_file_path if (f as Ep2TownFolk).model != null else ""
		if fp2 != "":
			existing_hall[fp2] = true
	var clash: Array = []
	for fp3 in new_paths:
		if existing_hall.has(fp3):
			clash.append(fp3)
	check("no new model path equals any existing hall model path (%d existing hall paths)" % existing_hall.size(), clash.is_empty(), str(clash))
	# no new GLB file path equals any existing extras people GLB
	var clash_files: Array = []
	for fp4 in new_paths:
		if EXISTING_FILES.has(fp4.get_file()):
			clash_files.append(fp4.get_file())
	check("no new GLB file name equals an existing extras people GLB (%d existing)" % EXISTING_FILES.size(), clash_files.is_empty(), str(clash_files))
	var not_in_cast: Array = []
	for fp5 in new_paths:
		if not Ep2Extras.AUCTION_CAST.has(fp5):
			not_in_cast.append(fp5)
	check("ep2_extras.gd AUCTION_CAST names all 13 files", not_in_cast.is_empty() and Ep2Extras.AUCTION_CAST.size() == 13, str(not_in_cast))
	var crowd: Array = house._crowd
	var folk: Array = house._folk
	var mem_bad: Array = []
	for f2 in new_folk:
		if not crowd.has(f2) or not folk.has(f2):
			mem_bad.append(str((f2 as Node).name))
	check("every new person is in _crowd and _folk", mem_bad.is_empty(), str(mem_bad))

	# --- spacing / no-go audit ---
	var marks: Dictionary = {}
	for f3 in new_folk:
		marks[f3] = (f3 as Node3D).position
	var no_go: Array = []
	var server_routes: Array = house.SERVERS
	for f4 in new_folk:
		var p: Vector3 = marks[f4]
		var p2: Vector2 = _v2(p)
		var who: String = str((f4 as Node).name)
		if not house.inside(p) or p.z >= Ep2AuctionHouse.STAGE_Z0 - 0.1:
			no_go.append("%s outside floor" % who)
		if absf(p.x) < 1.4 and p.z > 2.0 and p.z < 23.5:
			no_go.append("%s in centre aisle" % who)
		for sv in server_routes:
			var route: Array = sv[1]
			for i in route.size():
				if _seg_dist(p2, _v2(route[i]), _v2(route[(i + 1) % route.size()])) < 0.55:
					no_go.append("%s near server %s" % [who, str(sv[0])])
		var landmarks: Dictionary = {"JACK_MARK": Ep2AuctionHouse.JACK_MARK, "RENEGADE_MARK": Ep2AuctionHouse.RENEGADE_MARK,
			"POT_AT": Ep2AuctionHouse.POT_AT, "DESK": Ep2AuctionHouse.DESK, "XAUT_CRATE_POS": Ep2AuctionHouse.XAUT_CRATE_POS}
		for nm in landmarks:
			if p2.distance_to(_v2(landmarks[nm] as Vector3)) < 0.55:
				no_go.append("%s near %s" % [who, nm])
		if house._doorman != null and p2.distance_to(_v2(house._doorman.position)) < 0.55:
			no_go.append("%s near doorman" % who)
		var way_in: Array = Ep2AuctionHouse.JACK_WAY_IN
		for i in way_in.size() - 1:
			if _seg_dist(p2, _v2(way_in[i]), _v2(way_in[i + 1])) < 0.55:
				no_go.append("%s near JACK_WAY_IN" % who)
		# heist crew marks + JACK_WAY / OUT_WAY
		if Ep2Extras.has(Ep2AuctionHouse.HEIST):
			var hc: Dictionary = (load(Ep2AuctionHouse.HEIST) as Script).get_script_constant_map()
			for row in hc.get("CREW", []):
				if p2.distance_to(_v2(row[1] as Vector3)) < 0.55:
					no_go.append("%s near heist crew" % who)
			for way in [hc.get("JACK_WAY", []), hc.get("OUT_WAY", [])]:
				for i in (way as Array).size() - 1:
					if _seg_dist(p2, _v2(way[i]), _v2(way[i + 1])) < 0.55:
						no_go.append("%s near heist way" % who)
		# runner lanes / corridor (only meaningful at the right half; checked everywhere as the prompt asks)
		for lz in Ep2AuctionHouse.RUN_LANES:
			if _seg_dist(p2, Vector2(0.5, float(lz)), Vector2(9.7, float(lz))) < 0.55:
				no_go.append("%s near RUN_LANE %s" % [who, str(lz)])
		for cx in Ep2AuctionHouse.RUN_CORRIDOR:
			if _seg_dist(p2, Vector2(float(cx), float(Ep2AuctionHouse.RUN_LANES[0])), Vector2(float(cx), float(Ep2AuctionHouse.Z1))) < 0.55:
				no_go.append("%s near RUN_CORRIDOR %s" % [who, str(cx)])
	check("every new mark is inside the hall, off the centre aisle and clear of every no-go zone", no_go.is_empty(), str(no_go))
	# >= 0.55 m from every other person's mark
	var near: Array = []
	var all_people: Array = house._folk.duplicate()
	if house.jack != null:
		all_people.append(house.jack)
	for f5 in new_folk:
		var a: Node3D = f5
		for o in all_people:
			if o == f5 or o == null or not is_instance_valid(o):
				continue
			if (o as Ep2TownFolk).dead or (o as Ep2TownFolk).is_walking():
				continue
			var b: Node3D = o
			if absf(a.position.y - b.position.y) > 0.6:
				continue
			var d: float = _v2(a.position).distance_to(_v2(b.position))
			if d < 0.55:
				near.append("%s/%s %.2f" % [a.name, b.name, d])
			if d < 3.0 and (a as Ep2TownFolk).model != null and (b as Ep2TownFolk).model != null and a.model.scene_file_path == b.model.scene_file_path:
				near.append("twin %s/%s" % [a.name, b.name])
	check("every new mark is at least 0.55 m from every other standing person and no twin stands within 3 m", near.is_empty(), str(near))

	# --- solid, clips, gestures, audit ---
	var solid_bad: Array = []
	var clip_bad: Array = []
	var gesture_bad: Array = []
	for f6 in new_folk:
		var p3: Vector3 = (f6 as Node3D).position
		var has_rect: bool = house._rects.any(func(r: Rect2) -> bool:
			return absf(r.position.x - (p3.x - 0.28)) < 0.002 and absf(r.position.y - (p3.z - 0.28)) < 0.002 and absf(r.size.x - 0.56) < 0.002 and absf(r.size.y - 0.56) < 0.002)
		if not has_rect:
			solid_bad.append(str((f6 as Node).name))
		var r: Array = clip_arms(f6 as Ep2TownFolk, "idle")
		if int(r[0]) < 0 or int(r[0]) > 1 or float(r[2]) > KNEE:
			clip_bad.append("%s[%s] arms %d knee %.0f top %.2f" % [str((f6 as Node).name), str((f6 as Ep2TownFolk).model.scene_file_path.get_file()) if (f6 as Ep2TownFolk).model != null else "?", int(r[0]), float(r[2]), float(r[1])])
		if not (f6 as Ep2TownFolk).gesture("Clap") or not (f6 as Ep2TownFolk).gesture("Cheer"):
			gesture_bad.append(str((f6 as Node).name))
		(f6 as Ep2TownFolk).hold_clip("Idle")
		var ap: AnimationPlayer = (f6 as Ep2TownFolk).anim_player()
		if ap == null or not ap.has_animation("Idle"):
			clip_bad.append("%s no Idle" % str((f6 as Node).name))
	check("every new person has a _solid blocker (0.28 half-extent)", solid_bad.is_empty(), str(solid_bad))
	check("every new person's Idle is clean (arms-out <= 1/12, knee <= %d deg)" % int(KNEE), clip_bad.is_empty(), str(clip_bad))
	var clip_names_bad: Array = []
	for f7 in new_folk:
		var ap2: AnimationPlayer = (f7 as Ep2TownFolk).anim_player()
		for want in ["Idle", "Walk", "Talk", "Greet", "Observe", "Rest", "Alert", "Cheer", "Clap"]:
			if ap2 == null or not ap2.has_animation(want):
				clip_names_bad.append("%s:%s" % [str((f7 as Node).name), want])
	check("every new person carries all 9 required clips on the shared skeleton", clip_names_bad.is_empty(), str(clip_names_bad))
	check("every new person reacts: gesture(Clap) and gesture(Cheer) resolve", gesture_bad.is_empty(), str(gesture_bad))

	# --- chatter ---
	var chat: Node3D = house.get("_chatter")
	check("the chatter node is attached to the hall", chat != null and chat.get_parent() == house and chat is Node3D)
	if chat == null:
		_done()
		return
	var chat_src: String = FileAccess.get_file_as_string(CHATTER)
	check("chatter never uses the scripted speech API (no _say(, Ep2Speech.line_id, hud.speech)",
		not chat_src.contains("_say(") and not chat_src.contains("Ep2Speech.line_id") and not chat_src.contains("hud.speech"))
	var players: Array = chat.call("chatter_players")
	var players_ok: bool = players.size() == new_folk.size()
	var bus_bad: Array = []
	for pl in players:
		var pp: AudioStreamPlayer3D = pl
		if pp == null or not is_instance_valid(pp) or pp.bus != "SFX" or pp.max_distance < 16.0 or pp.get_parent() == chat:
			bus_bad.append(str(pp))
	if bus_bad.size() > 0:
		players_ok = false
	check("one positional AudioStreamPlayer3D exists per new person (bus SFX, reach >= 16 m, MAX_VOICES 1)", players_ok and int(chat.get("MAX_VOICES")) == 1, str(bus_bad))
	var audio_cfg: Dictionary = _load_json(TOWN_AUDIO)
	var voices: Dictionary = audio_cfg.get("voices", {})
	var slots: Array = chat.call("active_slots")
	var slot_bad: Array = []
	var slot_ids: Dictionary = {}
	var premade: Array = PREMADE_IDS
	for slot in slots:
		var v: Dictionary = voices.get(slot, {})
		var vid: String = str(v.get("voice_id", ""))
		if vid == "" or not premade.has(vid) or slot_ids.has(vid):
			slot_bad.append(slot)
		slot_ids[vid] = true
		var has_line: bool = false
		var lines_d: Dictionary = chat.get_script().get_script_constant_map()["LINES"].get(slot, {})
		for b in ["generic", "goldmine"]:
			for id in lines_d.get(b, []):
				if Ep2TownVoiceBank.stream(str(id)) != null:
					has_line = true
		if not has_line:
			slot_bad.append(slot + ":no-ready-line")
	check("all %d active speaker slots have a premade voice_id in town-audio.json, distinct among the new slots, with ready takes" % slots.size(),
		slots.size() == 7 and slot_bad.is_empty(), str(slot_bad))
	# kill one new person: dead speakers must never talk
	var dead_folk: Ep2TownFolk = new_folk[new_folk.size() - 1]
	var dead_name: String = str(dead_folk.name)
	dead_folk.fall_dead()
	var alive_names: Dictionary = {}
	for f8 in new_folk:
		if not (f8 as Ep2TownFolk).dead:
			alive_names[str((f8 as Node).name)] = true
	# simulate 45 s with the player inside mid-hall; calls run
	var spoke: Array = []
	house.say = func(text: String, _secs: float) -> void: spoke.append(text)
	var steps: int = int(45.0 / DT)
	for i in steps:
		house.tick(DT, PLAYER_IN, Vector3(0.0, 0.0, 1.0))
	var log_entries: Array = (chat.get("chatter_log") as Array).duplicate(true)
	var ids_bad: Array = []
	var ready_bad: Array = []
	var overlap_bad: Array = []
	var repeat_bad: Array = []
	var gm_bad: Array = []
	var under_bad: Array = []
	var speaker_bad: Array = []
	var dead_bad: Array = []
	var caption_bad: Array = []
	var gm_n: int = 0
	var prev_entry: Dictionary = {}
	var prev_len: float = 0.0
	var first_at: float = float(log_entries[0]["at"]) if not log_entries.is_empty() else 0.0
	var exchanges_30: Dictionary = {}
	var lines_30: int = 0
	for e in log_entries:
		var id: String = str(e.get("id", ""))
		var take: AudioStream = Ep2TownVoiceBank.stream(id)
		if take == null:
			ready_bad.append(id)
		elif not Ep2TownVoiceBank.LINES.has(id):
			ids_bad.append(id)
		if not alive_names.has(str(e.get("who", ""))):
			speaker_bad.append(str(e.get("who", "")))
		if str(e.get("who", "")) == dead_name:
			dead_bad.append(id)
		if e.has("text") or e.has("caption"):
			caption_bad.append(id)
		if not prev_entry.is_empty():
			if float(e["at"]) < float(prev_entry["at"]) + prev_len + Ep2Speech.GAP - 0.001:
				overlap_bad.append("%s -> %s" % [str(prev_entry["id"]), id])
				repeat_bad.append("overlap")
			if id == str(prev_entry["id"]):
				repeat_bad.append(id)
			if str(e["bucket"]) == "goldmine" and str(prev_entry["bucket"]) == "goldmine":
				gm_bad.append(id)
		if not str(e["bucket"]) in ["generic", "goldmine"]:
			gm_bad.append(id)
		if str(e["bucket"]) == "goldmine":
			gm_n += 1
		var tl: float = float(e.get("talk_left", 0.0))
		var who_folk: Ep2TownFolk = null
		for f9 in new_folk:
			if str((f9 as Node).name) == str(e.get("who", "")):
				who_folk = f9
				break
		var p_who: Vector3 = who_folk.position if who_folk != null else Vector3.ZERO
		if tl > 0.05:
			if not bool(e.get("ducked", false)) or float(e.get("volume_db", 0.0)) > -5.5 or who_folk == null or not _stage_far(p_who):
				under_bad.append("%s tl=%.2f" % [id, tl])
		elif bool(e.get("ducked", false)):
			under_bad.append("%s ducked_without_talk" % id)
		prev_entry = e
		prev_len = take.get_length() if take != null else 0.0
		if float(e["at"]) - first_at <= 30.0:
			lines_30 += 1
			exchanges_30[int(e.get("exchange", 0))] = true
	check("chatter ran in the calls phase: %d ambient lines" % log_entries.size(), log_entries.size() >= 9)
	check("rate target: at least 3 exchanges and 6 lines in the first 30 s inside the hall (%d exchanges, %d lines)" % [exchanges_30.size(), lines_30],
		exchanges_30.size() >= 3 and lines_30 >= 6)
	check("only ready takes from Ep2TownVoiceBank are chosen, all ids in the bank", ready_bad.is_empty() and ids_bad.is_empty(), str(ready_bad) + str(ids_bad))
	check("one ambient line at a time (no overlap: next start >= previous take + GAP)", overlap_bad.is_empty(), str(overlap_bad))
	check("no take repeats immediately and no Goldmine line follows another", repeat_bad.is_empty() and gm_bad.is_empty(), str(repeat_bad) + str(gm_bad))
	var share: float = float(gm_n) / maxf(1.0, float(log_entries.size()))
	check("Goldmine share is 15-40%% (%d of %d = %.0f%%)" % [gm_n, log_entries.size(), share * 100.0], share >= 0.15 and share <= 0.40)
	check("every line during a scripted line is ducked at -6 dB and from a speaker > 6 m from the stage", under_bad.is_empty(), str(under_bad))
	check("no dead speaker talks, no captions/subtitles in chatter", dead_bad.is_empty() and caption_bad.is_empty() and speaker_bad.is_empty(), str(dead_bad) + str(caption_bad) + str(speaker_bad))
	# every take id in LINES is ready
	var lines_bad: Array = []
	var L: Dictionary = chat.get_script().get_script_constant_map()["LINES"]
	for slot in L:
		for b in ["generic", "goldmine"]:
			for id in L[slot][b]:
				if Ep2TownVoiceBank.stream(str(id)) == null:
					lines_bad.append(str(id))
	check("all 56 chatter takes are recorded and ready in the bank", lines_bad.is_empty(), str(lines_bad))
	# determinism with a fixed seed (a lightweight house keeps the clock static)
	var fake := FakeHouse.new()
	add_child(fake)
	var chat2: Node3D = load(CHATTER).new()
	fake.add_child(chat2)
	chat2.call("setup", new_folk, 777)
	var run_a: Array = []
	for i in int(16.0 / DT):
		chat2.call("tick", DT, PLAYER_IN)
	run_a = (chat2.get("chatter_log") as Array).duplicate(true)
	chat2.call("setup", new_folk, 777)
	for i in int(16.0 / DT):
		chat2.call("tick", DT, PLAYER_IN)
	var run_b: Array = (chat2.get("chatter_log") as Array).duplicate(true)
	var same: bool = run_a.size() == run_b.size() and run_a.size() > 0
	if same:
		for i in run_a.size():
			if str(run_a[i]["id"]) != str(run_b[i]["id"]) or absf(float(run_a[i]["at"]) - float(run_b[i]["at"])) > 0.001 \
					or int(run_a[i]["exchange"]) != int(run_b[i]["exchange"]):
				same = false
				break
	check("fixed-seed run is deterministic (%d lines repeated identically)" % run_a.size(), same)
	# every new person falls when shot / killed
	var fall_bad: Array = []
	for f10 in new_folk:
		if not (f10 as Ep2TownFolk).dead:
			(f10 as Ep2TownFolk).fall_dead()
		if not (f10 as Ep2TownFolk).dead:
			fall_bad.append(str((f10 as Node).name))
	check("every new person falls dead (fall_dead)", fall_bad.is_empty(), str(fall_bad))
	_done()


func _stage_far(p: Vector3) -> bool:
	var x0: float = -Ep2AuctionHouse.STAGE_X
	var x1: float = Ep2AuctionHouse.STAGE_X
	var z0: float = Ep2AuctionHouse.STAGE_Z0
	var z1: float = Ep2AuctionHouse.STAGE_Z1
	var dx: float = maxf(maxf(x0 - p.x, p.x - x1), 0.0)
	var dz: float = maxf(maxf(z0 - p.z, p.z - z1), 0.0)
	return sqrt(dx * dx + dz * dz) > 6.0


func _done() -> void:
	print("EP2_AUCTION_NEW_PEOPLE: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


class FakeHouse extends Node3D:
	var phase: String = "calls"
	var _talk_left: float = 0.0
	func inside(_p: Vector3) -> bool:
		return true
