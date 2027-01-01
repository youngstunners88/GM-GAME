extends Node
## FIX THE SHIT 4 J4 gate (founder 2026-12-14: "turn the reserve into a hotel" - women at the three circled upper windows who notice
## him and whistle, an open door with a doorman, a receptionist, stairs he can climb, a room at 2 BTC a night). Runs the real town chamber
## and walks Lil Blunt through it with the town's own collision and floor heights:
##   SIGN   - the building beside AUCTIONS carries GRAND HOTEL, not RESERVE
##   PEOPLE - three women stand at the three upper windows (heads above the sills), a doorman on the porch clear of the doorway, a
##            receptionist behind the desk
##   CALLS  - out front and looking at the hotel he gets whistles/waves, spaced (cooldowns), and their heads follow him; looking away,
##            none; never two calls inside the shared gap
##   WALK   - in through the open front door, up the stair (feet rise tread by tread to the upper floor), along the gallery; he cannot
##            step into the stairwell, out through the upstairs front wall, or into Room 2 before paying
##   ROOM   - at the desk with 0 BTC: nothing taken, the door stays shut; with 3 BTC: 2 taken, the door opens, he walks in, [E] at the
##            bed heals him to full; walking in and out without paying costs nothing and nothing holds him
##   BACK   - down the stair to the lobby floor
##   PARLOUR (founder 2026-12-15) - Scarlett and Daisy (his two Tripo models, rigged) in Room 1, its door open; [E] in the doorway: short
##            of 0.5 BTC nothing is taken; with 1 BTC half is paid (half banked as change), the deal is made. Made before Rich's: a gun bought
##            there carries an extra box and Rich tells him as the counter closes. Made after Rich's: the receptionist tells him on his
##            way out and a box arrives for each gun he carries. Once per gun; saved with the armory state.
## Fails on the pre-J4 build (the RESERVE front is shut; there is no hotel). Values are read by name so it never hangs on that build.
##   godot --headless --path . res://tests/ep2_grand_hotel_test.tscn
const DT := 1.0 / 30.0
var failures := 0
var checks := 0
var c: Node = null
var h: Node = null
var door_id := 0                                  # Room 1's leaf as the town loaded it


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	print("EP2_GRAND_HOTEL")
	c = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c._advance_to(c.Beat.GEARED)
	c._show_active = false
	h = c.get("_hotel")
	check("the town builds a hotel in the RESERVE building (Bldg_F)", h != null)
	if h == null:
		_sign()
		return _done()
	h.spawn_all()
	for i in 20:                                     # real frames: the clips pose the skeletons and the head modifiers run
		c.step(DT)
		await get_tree().process_frame
	_parlour_door_stands()
	_sign()
	_people()
	_window_motion()
	await _door_post()
	await _calls()
	await _walk_and_room()
	_mornings_after()
	_parlour()
	_fresh_lines()
	_dialogue_priority()
	_done()


## Room 1's leaf: the same node from load, shown, and (open) on the room side of the wall, clear of every place anyone stands.
func _parlour_door_stands(when: String = "at load") -> void:
	var d: Node3D = h.door_a
	check("%s: the parlour has its door leaf, shown" % when, d != null and d.is_visible_in_tree() and not d.find_children("*", "MeshInstance3D", true, false).is_empty())
	if d == null:
		return
	if door_id == 0:
		door_id = d.get_instance_id()
	check("...the same node as at load", d.get_instance_id() == door_id and h.find_children("RoomDoor_A*", "Node3D", false, false).size() == 1)
	var box := AABB()
	for mi: MeshInstance3D in d.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = h.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
		box = b if box.size == Vector3.ZERO else box.merge(b)
	check("...standing open in the doorway, in front of the wall's face and not inside it", box.end.z <= Ep2GrandHotel.PARTITION_Z - 0.06 + 0.001
		and box.position.x > Ep2GrandHotel.DOOR_A_X and box.position.x < Ep2GrandHotel.DOOR_A_X + Ep2GrandHotel.DOOR_HALF and box.size.z > 0.8, str(box))
	var spots: Array = [Ep2GrandHotel.DAISY_WAKES, Ep2GrandHotel.NIGHT_STAND, Ep2GrandHotel.WAKE_AT, Vector3(-1.9, 0, -6.5)]
	for i in 2:
		spots.append_array([Ep2GrandHotel.PARLOUR_GIRLS[i][3], Ep2GrandHotel.GIRL_STROLL[i][0]])
	var hinge := Vector2(box.get_center().x, box.end.z)
	var tip := Vector2(box.get_center().x, box.position.z)
	var near: float = spots.map(func(q): return Vector2(q.x, q.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), hinge, tip))).min()
	check("...clear of the girls' spots, his spots and the walk in", near > 0.35, "nearest %.2f m" % near)


const NIGHT_WORDS := "(?i)\\b(rest|sleep|nap|night|morning)\\b"


func _night_words(ids: Array) -> Array:
	var re := RegEx.create_from_string(NIGHT_WORDS)
	return ids.filter(func(id): return re.search(str(Ep2TownVoiceBank.LINES[id].text)) != null)


## Three mornings, one, two and three chosen: exactly they go to the bathhouse, wash with untidy hair, and come home tidy.
func _mornings_after() -> void:
	for chosen: Array in [[1], [2, 0], [0, 1, 2]]:
		var tag: String = "%d chosen" % chosen.size()
		var away := Vector3(-3.2, Ep2GrandHotel.FLOOR_UP, -8.2)
		c._player_pos = h.world_of(away)
		for i in 60: c.step(DT)
		check("%s: all three at their windows, hair tidy" % tag, h.guests.all(func(g): return g.is_home() and not g.messy()) and not h.bath.busy())
		h.nights_paid = 1
		GameManager.token_purse["btc"] = 1
		for i in chosen:
			c._player_pos = h.world_of(Vector3(Ep2GrandHotel.WINDOWS[i], Ep2GrandHotel.FLOOR_UP, -0.85))
			c.step(DT)
			h.try_invite(c._player_pos)
		check("...%s: the chosen are asked" % tag, h.invited.size() == chosen.size(), str(h.invited))
		c._player_pos = h.world_of(away)
		var t := 0.0
		while t < 60.0 and not chosen.all(func(i): return h.guests[i].is_seated()):
			c.step(DT)
			t += DT
		var said_from: int = Ep2LbSays.said(c).size()
		c._player_pos = h.world_of(Ep2GrandHotel.BED_SPOT)
		c.step(DT)
		if not c._night.busy(): c._hotel_try()
		check("...the night begins, nobody's hair is untidy yet", c._night.busy() and h.guests.all(func(g): return not g.messy()))
		for k in int(30.0 / DT):
			if not c._night.busy(): break
			c.step(DT)
		var said: Array = Ep2LbSays.said(c).slice(said_from)
		if chosen.size() == 3:
			check("...after all three he says the all-three line", said.has("hotel_lb_all_three") and not said.has("hotel_lb_morning") and not said.has("hotel_lb_morning_2"), str(said))
		else:
			check("...after %d he says a usual line, not the all-three one" % chosen.size(), not said.has("hotel_lb_all_three")
				and (said.has("hotel_lb_morning") or said.has("hotel_lb_morning_2")), str(said))
		c._player_pos = h.world_of(away)
		_follow_wash(chosen, tag)


func _follow_wash(chosen: Array, tag: String) -> void:
	check("...%s: untidy hair in the morning on the chosen only" % tag, h.guests.all(func(g): return g.messy() == chosen.has(g.window)))
	var basins: Dictionary = {}
	var at_bath: Dictionary = {}
	var hair_ok := true
	var washed: Dictionary = {}
	var stayed := true
	var closest := INF
	var step_max := 0.0
	var was: Dictionary = {}
	var t := 0.0
	while t < 420.0 and (t < 1.0 or h.bath.busy()):
		c.step(DT)
		t += DT
		for g in h.guests:
			var f: Ep2TownFolk = g.folk
			if not chosen.has(g.window):
				stayed = stayed and g.is_home() and not h.bath.has(f) and f.position.distance_to(g.home()) < 0.05
				continue
			if was.has(g.window): step_max = maxf(step_max, Vector2(f.position.x - was[g.window].x, f.position.z - was[g.window].z).length())
			was[g.window] = f.position
			var w: Dictionary = h.bath.member(f)
			if not w.is_empty() and w.leg == Ep2BathTrip.Leg.WASH and f.current_clip() == "washface":
				basins[g.window] = int(w.spot)
				at_bath[g.window] = f.global_position.distance_to(Ep2ShopFit.world("Bldg_B", Ep2ShopFit.WASH_SPOTS[w.spot]))
			if not w.is_empty() and w.get("sent", false): washed[g.window] = true
			hair_ok = hair_ok and g.messy() == (not washed.has(g.window))
		for a in chosen:
			for b in chosen:
				var wa: Dictionary = h.bath.member(h.guests[a].folk)
				var wb: Dictionary = h.bath.member(h.guests[b].folk)
				if a < b and not wa.is_empty() and not wb.is_empty() and wa.leg in [Ep2BathTrip.Leg.OUT, Ep2BathTrip.Leg.BACK] and wb.leg in [Ep2BathTrip.Leg.OUT, Ep2BathTrip.Leg.BACK]:
					closest = minf(closest, h.guests[a].folk.position.distance_to(h.guests[b].folk.position))
	check("...each chosen one washes her face at a basin of her own", at_bath.size() == chosen.size() and at_bath.values().all(func(d): return d < 0.4)
		and basins.values().size() == chosen.size() and chosen.all(func(i): return basins.values().count(basins.get(i)) == 1), "%s %s" % [basins, at_bath])
	check("...her hair is untidy until she has washed, tidy after", hair_ok and washed.size() == chosen.size() and h.guests.all(func(g): return not g.messy()))
	check("...walking every metre, never through one another", step_max < 0.08 and closest > 0.55, "step %.3f m, closest %.2f m" % [step_max, closest])
	check("...and each is back at her own window", not h.bath.busy() and chosen.all(func(i): return h.guests[i].is_home() and h.guests[i].folk.position.distance_to(h.guests[i].home()) < 0.15),
		"%.0f s, stages %s at %s" % [t, h.guests.map(func(g): return g.stage), h.guests.map(func(g): return g.folk.position)])
	check("...the others never left theirs", stayed)


func _done() -> void:
	print("EP2_GRAND_HOTEL: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _bldg_f() -> Node3D:
	var want: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_F"))
	for n in c.find_children("Bldg_F*", "Node3D", true, false):
		if (n as Node3D).global_transform.origin.distance_to(want.origin) < 0.01:
			return n as Node3D
	return null


func _sign() -> void:
	var b: Node3D = _bldg_f()
	var grand: bool = b != null and b.find_child("Sign_GRANDHOTEL", true, false) != null
	var reserve: bool = b != null and b.find_child("SignAnchor_RESERVE", true, false) != null
	check("the board beside AUCTIONS reads GRAND HOTEL (painted board hung)", grand and not reserve, "grand=%s reserve=%s" % [grand, reserve])


func _people() -> void:
	var ws: Array = h.women
	check("three women, one at each circled upper window", ws.size() == 3)
	var cast_paths: Array = ws.map(func(w): return w.asset)
	check("all three distinct Meshy models are loaded with their window animation rigs",
		h.window_cast_ready and cast_paths == Ep2GrandHotel.WINDOW_CAST and ws.all(func(w):
			var actor: Ep2TownFolk = w.folk
			return actor.has_clips() and actor._anim.has_animation("Idle") and actor._anim.has_animation("Greet")),
		str(cast_paths))
	var at_windows := 0
	var heads_up := 0
	var hys: Array = []
	for wm in ws:
		var f: Node3D = wm.folk
		var l: Vector3 = h.local_of(f.global_position)
		if absf(l.x - float(Ep2GrandHotel.WINDOWS[int(wm.window)])) < 0.3 and absf(l.y - Ep2GrandHotel.FLOOR_UP - Ep2GrandHotel.WINDOW_STEP) < 0.1 and l.z < 0.0 and l.z > -0.8:
			at_windows += 1
		var hy: float = _bone_y(f, "Head")
		hys.append(snappedf(hy - h.global_position.y, 0.01))
		if hy - h.global_position.y > Ep2GrandHotel.SILL_Y + 0.4 and hy - h.global_position.y < 6.3:
			heads_up += 1
	check("each stands on the upper floor just inside her window", at_windows == 3, "%d/3" % at_windows)
	check("each one's head shows above the sill (seen from the street)", heads_up == 3, "%d/3, heads at %s m (sill %.3f)" % [heads_up, str(hys), Ep2GrandHotel.SILL_Y])
	var dm: Node3D = h.doorman
	var dl: Vector3 = h.local_of(dm.global_position) if dm != null else Vector3(99, 0, 0)
	check("a doorman on the porch beside the open door, clear of the doorway", dm != null and dl.z > 0.2 and dl.z < Ep2GoldTown.PORCH_DEPTH and absf(dl.x) - 0.36 > 0.75, str(dl))
	var cl: Node3D = h.clerk
	var ll: Vector3 = h.local_of(cl.global_position) if cl != null else Vector3(99, 0, 0)
	check("a receptionist behind the desk", cl != null and ll.z < Ep2GrandHotel.DESK_AT.z - 0.4 and absf(ll.x - Ep2GrandHotel.DESK_AT.x) < 1.2, str(ll))
	check("she is her own Meshy model, seen nowhere else in town, with planted gestures", cl != null
		and str((cl as Ep2TownFolk).model.scene_file_path).ends_with(Ep2GrandHotel.CLERK_MODEL + ".glb") and (cl as Ep2TownFolk)._anim.has_animation("window/SillTalk"),
		str((cl as Ep2TownFolk).model.scene_file_path) if cl != null and (cl as Ep2TownFolk).model != null else "no model")


func _window_motion() -> void:
	for w in h.women:
		var f: Ep2TownFolk = w.folk
		var sk: Skeleton3D = f.find_child("Skeleton3D", true, false) as Skeleton3D
		var a: AnimationPlayer = f.anim_player()
		var clip := "Greet"
		if sk == null or a == null or not a.has_animation(clip):
			check("sill host %s has a live skeleton and wave" % w.asset, false)
			continue
		var foot: int = sk.find_bone("RightFoot")
		var hand: int = sk.find_bone("RightHand")
		var left: int = sk.find_bone("LeftHand")
		if mini(foot, mini(hand, left)) < 0:
			check("sill host %s has feet and wrist joints" % w.asset, false)
			continue
		a.play(clip, 0.0)
		a.advance(0.0)
		a.seek(0.0, true)
		sk.force_update_all_bone_transforms()
		var base_foot: Vector3 = sk.to_global(sk.get_bone_global_pose(foot).origin)
		var base_hand: Vector3 = sk.to_global(sk.get_bone_global_pose(hand).origin)
		var base_left: Vector3 = sk.to_global(sk.get_bone_global_pose(left).origin)
		var drift := 0.0
		var reach := 0.0
		var jump := 0.0
		var jump_sample := 0
		var last_hand: Vector3 = base_hand
		var last_left: Vector3 = base_left
		for sample in range(1, 33):
			a.seek(a.current_animation_length * float(sample) / 33.0, true)
			sk.force_update_all_bone_transforms()
			var next_hand: Vector3 = sk.to_global(sk.get_bone_global_pose(hand).origin)
			var next_left: Vector3 = sk.to_global(sk.get_bone_global_pose(left).origin)
			drift = maxf(drift, base_foot.distance_to(sk.to_global(sk.get_bone_global_pose(foot).origin)))
			reach = maxf(reach, maxf(base_hand.distance_to(next_hand), base_left.distance_to(next_left)))
			var step_size: float = maxf(last_hand.distance_to(next_hand), last_left.distance_to(next_left))
			if step_size > jump:
				jump = step_size
				jump_sample = sample
			last_hand = next_hand
			last_left = next_left
		check("%s waves with planted feet and bounded arm motion" % w.asset, drift < 0.01 and reach > 0.04 and reach < 0.65 and jump < 0.18,
			"foot drift %.3f m, arm travel %.3f m, biggest step %.3f m (sample %d)" % [drift, reach, jump, jump_sample])
		f._clip = ""
		f.play_clip("Idle")


func _dialogue_priority() -> void:
	var lot: Ep2BackLotMiners = c.get("_miners")
	var sitter: Ep2BackLotMiners.Miner = lot.miner("sitter")
	var street: Vector3 = h.world_of(Vector3(0.0, 0.0, 9.0))
	var front: Vector3 = h.world_of(Vector3(0.0, Ep2GrandHotel.WINDOW_Y, 0.0))
	var status: Dictionary = lot._lot["R"]
	c._hold = 0.0
	c._show_active = false
	h.level = 0
	h._any_call = 0.0
	h._call_voice_left = 0.0
	h._audio.stop()
	for w in h.women:
		w.cd = 0.0
		w.said = 0
	lot.set_foreground_speech(false)
	lot.player_pos = sitter.folk.position
	status["talk"] = 2
	status["line"] = -1
	status["t"] = 0.0
	lot._step_talk("R", DT)
	check("the Jack Hammer take is playing before the hotel intercepts it", sitter.voice.playing and status["line"] == 0)
	_face(street, front)
	c.step(DT)
	check("a recorded window line immediately stops the active Jack Hammer take", h._call_voice_left > 0.0
		and h._audio.playing and lot._foreground_speech and not sitter.voice.playing and status["line"] == -1)
	var count: int = lot.talks_done.size()
	lot._step_talk("R", 12.0)
	check("the miners cannot start another line while the hotel is speaking", lot.talks_done.size() == count)
	c._player_pos = h.world_of(Ep2GrandHotel.COMPANY_SPOT)
	h.level = 1
	h._say_queue.clear()
	h._say_t = 0.0
	h._girl_says("Scarlett", Ep2GrandHotel.SCARLETT_OFFER)
	c.step(DT)
	var scarlett: AudioStreamPlayer3D = h._girl("Scarlett").voice
	check("Scarlett's real 0.5 BTC offer takes priority over the window and outdoor voices",
		scarlett.playing and h.lines_said.back() == Ep2GrandHotel.SCARLETT_OFFER and not h._audio.playing and not sitter.voice.playing)
	c._player_pos = sitter.folk.position
	c.step(Ep2GrandHotel.ANY_CALL_GAP + 8.0)
	check("walking away silences the parlour and returns the floor to the miners", not scarlett.playing and not lot._foreground_speech)
	lot.player_pos = sitter.folk.position
	lot._step_talk("R", 0.5)
	check("the miners retry the interrupted Jack Hammer line when Lil Blunt is back in earshot",
		sitter.voice.playing and status["line"] == 0 and lot.talks_done.back()[1] == "miners_hammer_1")
	c._advance_to(c.Beat.MINISTER2)
	c._minister2_said = false
	c._show_active = false
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Certificates", Vector3(0.0, 0.0, -2.0))
	c.step(DT)
	check("Mike Dean starts the second Claims Office scene without the active street line",
		c._minister2_said and c._show_active and c._at_claim_office() and lot._foreground_speech and not sitter.voice.playing)
	count = lot.talks_done.size()
	lot._step_talk("R", 12.0)
	check("outdoor speech stays suspended between Mike Dean's lines", lot.talks_done.size() == count)
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Certificates", Vector3(0.0, 0.0, -10.0))
	check("behind the office isn't treated as indoors", not c._at_claim_office())


func _door_post() -> void:
	var poster := h.get_node_or_null("LexyRates") as MeshInstance3D
	var mat := poster.material_override as StandardMaterial3D if poster else null
	var page := poster.mesh as QuadMesh if poster else null
	check("Lexy artwork includes both prices without overlay labels",
		mat != null and mat.albedo_texture != null and mat.albedo_texture.resource_path == Ep2GrandHotel.POSTER_ART
		and page != null and is_equal_approx(page.size.aspect(), mat.albedo_texture.get_size().aspect())
		and poster.get_child_count() == 0 and Ep2ArmoryState.COMPANY_BTC == 0.5 and Ep2GrandHotel.ROOM_BTC == 2)
	var f: Ep2TownFolk = h.doorman
	var settled := Vector2(f.position.x, f.position.z)
	var library: AnimationLibrary = f._anim.get_animation_library("hotel") if f._anim != null and f._anim.has_animation_library("hotel") else null
	var anchored := 0
	if library != null:
		for title in library.get_animation_list():
			var anim: Animation = library.get_animation(title)
			for t in anim.get_track_count():
				if "foot" in str(anim.track_get_path(t)).to_lower() and anim.track_get_key_count(t) == 1:
					anchored += 1
	check("doorman uses dedicated grounded idle and greeting, with planted foot tracks", anchored >= 4, "%d fixed foot tracks" % anchored)
	var samples: Array = [Vector3(2.4, 0, 2.5), Vector3(0, 0, 2.3), Vector3(0, 0, 0.2), Vector3(0, 0, -0.6), Vector3(0, 0, -2), Vector3(0, 0, 0.05), Vector3(0, 0, 0.9), Vector3(0, 0, 2.1)]
	var arrivals: int = h.door_arrivals
	var exits: int = h.door_departures
	var drift := 0.0
	for sample in samples:
		var before := Vector2(f.position.x, f.position.z)
		for i in 32:
			h.tick(DT, h.world_of(sample), 0.0)
			if f._anim != null:
				f._anim.advance(DT)
			drift = maxf(drift, before.distance_to(Vector2(f.position.x, f.position.z)))
	check("one welcome and one send-off, no repeats while a guest lingers", h.door_arrivals == arrivals + 1 and h.door_departures == exits + 1,
		"%d arrivals, %d send-offs" % [h.door_arrivals - arrivals, h.door_departures - exits])
	check("the doorman never leaves his post", drift < 0.001 and Vector2(f.position.x, f.position.z) == settled and not f.is_walking(), "%.3f m drift" % drift)
	_house_voices()
	var leave: Vector3 = h.world_of(Vector3(4, 0, 3))
	h.tick(DT, leave, 0.0)
	await get_tree().process_frame


## Hold him at `at` (the hotel's frame) for `secs`; the lines said meanwhile.
func _stand(at: Vector3, secs: float) -> Array:
	var from: int = h.lines_said.size()
	for i in int(secs / DT):
		h.tick(DT, h.world_of(at), 0.0)
	return h.lines_said.slice(from)


## A visit from start to finish: the doorman's welcome on the porch, the receptionist after him, the send-off on the way out, and the
## music down under every one of them. He comes from the side of the porch, not down the middle of the doorway.
func _house_voices() -> void:
	_stand(Vector3(0, 0, 9), 12.0)
	h._clerk_greeted = false
	AudioManager._voice_ducking = false
	AudioManager._duck_target_db = 0.0
	var said: Array = _stand(Vector3(3.6, 0, 6.5), 2.0)
	check("passing by in the street is no visit: the doorman stays silent", said.filter(func(id): return str(id).begins_with("hotel_doorman")).is_empty(), str(said))
	var welcome: Array = _stand(Vector3(-1.2, 0, 1.2), 0.5)
	check("the doorman speaks as the guest steps onto the porch", welcome.size() == 1 and welcome[0] in Ep2GrandHotel.DOOR_WELCOMES, str(welcome))
	check("the music is down for the doorman", AudioManager.is_speech_ducking() and AudioManager._duck_target_db <= AudioManager.VOICE_DUCK_DB)
	var early: Array = _stand(Vector3(0, 0, -2.0), 1.5)
	check("the receptionist lets him finish", early.is_empty(), str(early))
	AudioManager._voice_ducking = false
	AudioManager._duck_target_db = 0.0
	var desk: Array = _stand(Vector3(0, 0, -3.0), 4.5)
	check("then she welcomes the guest, once", desk == [Ep2GrandHotel.CLERK_GREET], str(desk))
	check("the music is down for the receptionist", AudioManager.is_speech_ducking() and AudioManager._duck_target_db <= AudioManager.VOICE_DUCK_DB)
	check("her voice reaches the front door at full level", Ep2GrandHotel.HOUSE_VOICE_UNIT >= Ep2GrandHotel.CLERK_AT.length()
		and h._desk_voice.max_db <= Ep2GrandHotel.HOUSE_VOICE_MAX_DB)
	_stand(Vector3(0, 0, -3.0), 5.0)
	var bye: Array = _stand(Vector3(0, 0, 1.2), 1.0)
	check("he sends the guest off with a spoken line", bye.size() == 1 and bye[0] in Ep2GrandHotel.DOOR_FAREWELLS, str(bye))
	var linger: Array = _stand(Vector3(0.4, 0, 1.6), 9.0)
	check("lingering on the porch brings no second greeting", linger.filter(func(id): return str(id).begins_with("hotel_doorman")).is_empty(), str(linger))


func _bone_y(f: Node3D, bone: String) -> float:
	for sk in f.find_children("*", "Skeleton3D", true, false):
		var s: Skeleton3D = sk
		var b: int = s.find_bone(bone)
		if b >= 0:
			return (s.global_transform * s.get_bone_global_pose(b).origin).y
	return -1.0


func _face(at: Vector3, look_at: Vector3) -> void:
	c._player_pos = at
	c._look_yaw = atan2(look_at.x - at.x, look_at.z - at.z)


func _calls() -> void:
	var street: Vector3 = h.world_of(Vector3(-6.0, 0.0, 12.0))
	var front: Vector3 = h.world_of(Vector3(0.0, Ep2GrandHotel.WINDOW_Y, 0.0))
	# looking away (back up the street): nobody calls
	_face(street, street + (street - front))
	var before: int = h.calls_made
	for i in 30 * 8:
		c.step(DT)
		_face(street, street + (street - front))
	check("looking away from the hotel, no woman calls to him", h.calls_made == before, "%d calls" % (h.calls_made - before))
	# looking at it from the street: calls come, spaced, and their heads follow him
	before = h.calls_made
	var times: Array = []
	var last: int = h.calls_made
	for i in 30 * 24:
		c.step(DT)
		_face(street, front)
		await get_tree().process_frame
		if h.calls_made != last:
			times.append(float(i) * DT)
			last = h.calls_made
	var n: int = h.calls_made - before
	var min_gap := 99.0
	for k in range(1, times.size()):
		min_gap = minf(min_gap, float(times[k]) - float(times[k - 1]))
	check("out front, looking up at the hotel, the women call to him (wave / whistle / kiss)", n >= 3, "%d calls in 24 s" % n)
	check("...spaced, never a stream (at most one per woman per 9 s, a gap between any two)", n <= 3 * 4 and min_gap >= Ep2GrandHotel.ANY_CALL_GAP - DT, "%d calls, closest %.1f s apart" % [n, min_gap])
	var turned := 0
	for wm in h.women:
		if wm.look.tracking and absf(wm.look.yaw_drawn) > 0.12:
			turned += 1
	check("their heads turn to follow him (he stands off to one side)", turned == 3, "%d/3 heads turned" % turned)
	var whistle: AudioStreamPlayer3D = h._audio
	check("the calls are heard (a whistle or kiss stream is loaded)", whistle != null and whistle.stream != null)
	# 2026-12-15: the women, the receptionist and the doorman speak (ElevenLabs takes in the town voice bank)
	var ids: Array = [Ep2GrandHotel.CLERK_GREET, Ep2GrandHotel.CLERK_PAID, Ep2GrandHotel.CLERK_SHORT, Ep2GrandHotel.CLERK_SECRET]
	ids.append_array(Ep2GrandHotel.DOOR_WELCOMES)
	ids.append_array(Ep2GrandHotel.DOOR_FAREWELLS)
	ids.append_array(Ep2GrandHotel.WOMAN_PAID_LINES)
	ids.append_array(Ep2GrandHotel.CLERK_GREETS)
	for pool in Ep2GrandHotel.WOMAN_LINES + Ep2GrandHotel.WOMAN_UP_LINES + [Ep2GrandHotel.SCARLETT_HELLOS, Ep2GrandHotel.DAISY_HELLOS,
			Ep2GrandHotel.SCARLETT_OFFERS, Ep2GrandHotel.SCARLETT_AFTERS]:
		ids.append_array(pool)
	var missing: Array = ids.filter(func(id): return not _voice_planned(id))
	check("every hotel line is in the town voice bank or waiting to be recorded", missing.is_empty(), str(missing))
	var unready: Array = ids.filter(func(id): return Ep2TownVoiceBank.stream(id) == null)
	if unready.is_empty():
		var spoke: Array = h.lines_said.filter(func(id): return str(id).begins_with("hotel_w"))
		check("each woman's first call is a spoken line (her own voice)", spoke.size() >= 3, str(spoke))
	else:
		print("  [WAIT] %d hotel takes not recorded yet (run scripts/generate-town-audio.mjs --generate): %s" % [unready.size(), str(unready)])


## Walk him toward a point in the hotel's frame with the town's collision (and floor) - 2 m/s, at most `secs`. Returns the largest
## single-frame rise of his feet.
func _walk(to_local: Vector3, secs: float = 8.0) -> float:
	var max_rise := 0.0
	for i in int(secs * 30.0):
		var p: Vector3 = c._player_pos
		var goal: Vector3 = h.world_of(to_local)
		var d := Vector3(goal.x - p.x, 0.0, goal.z - p.z)
		if d.length() < 0.05:
			break
		var nxt: Vector3 = p + d.normalized() * minf(d.length(), 2.0 * DT)
		c._look_yaw = atan2(d.x, d.z)
		var y0: float = c._player_pos.y
		c._player_pos = c._collide(Vector3(nxt.x, p.y, nxt.z))
		c.step(DT)
		max_rise = maxf(max_rise, c._player_pos.y - y0)
	return max_rise


func _loc() -> Vector3:
	return h.local_of(c._player_pos)


func _walk_and_room() -> void:
	GameManager.token_purse["btc"] = 0
	# in through the front door
	c._player_pos = h.world_of(Vector3(0.0, 0.0, 4.5))
	_walk(Vector3(0.0, 0.0, 1.0))
	_walk(Vector3(0.0, 0.0, -3.0))
	check("he walks in through the open front door into the lobby", _loc().z < -2.6, str(_loc()))
	# the desk with no BTC: she says no, nothing is taken, the door stays shut
	_walk(Ep2GrandHotel.CUSTOMER)
	check("at the desk he is offered a room at 2 BTC a night", h.prompt(c._player_pos).contains("2 BTC"), h.prompt(c._player_pos))
	var ok_short: bool = c._hotel_try()
	check("with 0 BTC [E] takes nothing and the room stays shut", ok_short and GameManager.purse_btc_balance() == 0.0 and h.nights_paid == 0)
	# declining is free: with 5 BTC he walks up, stands at the desk, walks away
	GameManager.token_purse["btc"] = 5
	_walk(Ep2GrandHotel.CUSTOMER + Vector3(0, 0, 0.1))
	for i in 60:
		c.step(DT)
	_walk(Vector3(-0.5, 0.0, -3.5))
	check("standing at the desk and walking away costs nothing and nothing holds him", GameManager.purse_btc_balance() == 5.0 and h.nights_paid == 0 and c.has_player_control(), "%s BTC" % GameManager.purse_btc_balance())
	# up the stair
	_walk(Vector3(2.95, 0.0, -0.4))
	var rise: float = _walk(Vector3(2.95, 0.0, -5.6), 10.0)
	check("the staircase meets a full landing before both room doors", Ep2GrandHotel.STAIR_Z.x - Ep2GrandHotel.PARTITION_Z >= 1.1 		and absf(Ep2GrandHotel.stair_y(Ep2GrandHotel.STAIR_Z.x) - Ep2GrandHotel.FLOOR_UP) < 0.001 		and h.find_child("GHotel_Stairs", true, false) != null)
	check("he climbs the stair to the upper floor", absf(c._player_pos.y - h.global_position.y - Ep2GrandHotel.FLOOR_UP) < 0.05 and h.upstairs(), "feet at %.2f m" % (c._player_pos.y - h.global_position.y))
	check("...tread by tread (no frame lifts him more than a step)", rise < 0.26, "%.2f m in one frame" % rise)
	# the gallery: the stairwell is railed, the front wall is a wall
	_walk(Vector3(1.0, 0.0, -5.4))
	_walk(Vector3(1.2, 0.0, -3.4))
	_walk(Vector3(3.4, 0.0, -3.4), 3.0)
	check("he cannot step off the gallery into the stairwell", _loc().x < Ep2GrandHotel.STAIR_X.x - 0.25 and h.upstairs(), str(_loc()))
	_walk(Vector3(0.6, 0.0, 1.0), 4.0)
	check("the upstairs front wall holds him (no stepping out over the porch)", _loc().z < -0.3 and h.upstairs(), str(_loc()))
	_walk(Vector3(0, 0, -1.42))
	_walk(Vector3(2.95, 0, -1.42))
	check("the right window is above the stairs and reachable on foot", _loc().x > 2.7 and h.upstairs() and absf(_loc().y - Ep2GrandHotel.FLOOR_UP) < 0.05, str(_loc()))
	GameManager.token_purse["btc"] = 1
	check("no booking, no invitation or charge", h.prompt(c._player_pos).contains("downstairs") and c._hotel_try() and h.invited.is_empty() and GameManager.purse_btc_balance() == 1.0)
	_walk(Vector3(0, 0, -1.42))
	_walk(Vector3(0, 0, -5.4))
	# Room 2 before paying: shut
	_walk(Vector3(2.95, 0.0, -5.6))
	_walk(Vector3(2.95, 0.0, -7.2), 3.0)
	check("Room 2's door is shut before he pays", _loc().z > Ep2GrandHotel.PARTITION_Z, str(_loc()))
	# back down and pay
	_walk(Vector3(2.95, 0.0, -5.6))
	_walk(Vector3(2.95, 0.0, -0.4), 10.0)
	check("he walks back down the stair to the lobby floor", absf(c._player_pos.y - h.global_position.y) < 0.02 and not h.upstairs(), "feet at %.2f m" % (c._player_pos.y - h.global_position.y))
	GameManager.token_purse["btc"] = 3
	_walk(Vector3(1.6, 0.0, -0.5))
	_walk(Ep2GrandHotel.CUSTOMER)
	var paid: bool = c._hotel_try()
	check("with 3 BTC [E] at the desk pays 2 BTC for the night", paid and GameManager.purse_btc_balance() == 1.0 and h.nights_paid == 1, "%s BTC left" % GameManager.purse_btc_balance())
	_walk(Vector3(2.95, 0.0, -0.4))
	_walk(Vector3(2.95, 0.0, -5.6), 10.0)
	check("Room 2's door has swung open", h.door_b_open() > 0.95, "%.2f" % h.door_b_open())
	_walk(Vector3(0, 0, -5.4))
	_walk(Vector3(0, 0, -1.42))
	GameManager.token_purse["btc"] = 0
	check("insufficient BTC leaves the booking untouched", c._hotel_try() and h.invited.is_empty() and h.nights_paid == 1)
	GameManager.token_purse["btc"] = 1
	check("invite Peacock alone for 1 BTC", h.prompt(c._player_pos).contains("Peacock") and c._hotel_try() and h.guest_names() == "Peacock" and GameManager.purse_btc_balance() == 0.0)
	await _handover()
	_walk(Vector3(0, 0, -2.85))
	for frame in 90:
		h.tick(DT, c._player_pos, c._look_yaw)
	check("each host at her window turns toward Lil Blunt", h.women.size() == 3 and h.women.all(func(wm):
		if not h.guests[wm.window].is_home(): return true
		var host := wm.folk as Node3D
		var toward: Vector3 = c._player_pos - host.global_position
		toward.y = 0.0
		return host.global_basis.z.normalized().dot(toward.normalized()) > 0.98))
	check("extend the invite to all three for the same fee", h.prompt(c._player_pos).contains("all three") and c._hotel_try() and c._hotel_try() and h.invited.size() == 3 and GameManager.purse_btc_balance() == 0.0)
	_company_walks()
	_walk(Vector3(0, 0, -5.4))
	_walk(Vector3(2.95, 0, -5.4))
	_walk(Vector3(2.95, 0.0, -6.45), 3.0)
	await _night_with_company()
	_walk(Vector3(2.95, 0.0, -5.6), 3.0)
	check("he walks back out of the room (never shut in)", _loc().z > Ep2GrandHotel.PARTITION_Z, str(_loc()))
	_walk(Vector3(-1.2, 0.0, -5.5), 5.0)
	var left := 420.0
	while left > 0.0 and not h.guests.all(func(g): return g.is_home()):
		c.step(DT)
		left -= DT
	check("the night over, all three get up, wash, and go back to their windows", h.guests.all(func(g): return g.is_home() and g.folk.position.distance_to(g.home()) < 0.15), "%.0f s" % (420.0 - left))


## The one he chose is handed the Bitcoin: it leaves his hand, lies in hers, goes into her blouse, and only then does she walk.
func _handover() -> void:
	var g: Ep2HotelGuest = h.guests[1]
	var coin: Node3D = h.find_child("HandedBitcoin", false, false)
	check("the Bitcoin leaves his hand for hers", g.has_coin and coin != null and coin.position.distance_to(h.local_of(c._player_pos) + Vector3(0, 1.3, 0)) < 0.8)
	check("she thanks him for it", h.lines_said.back() == Ep2GrandHotel.WOMAN_PAID_LINES[1], str(h.lines_said.back()))
	var in_hand := 9.0
	var at_breast := 9.0
	var walked_early := false
	var t := 0.0
	while t < 4.0 and not g.tucked:
		c.step(DT)
		g._hand.tick(DT)
		await get_tree().process_frame                # the arm is posed on a drawn frame
		t += DT
		if is_instance_valid(coin) and not coin.is_queued_for_deletion():
			in_hand = minf(in_hand, coin.position.distance_to(g._palm()))
			at_breast = coin.position.distance_to(g.folk.position + Vector3(0, g.folk.height_m * 0.74, 0))
		walked_early = walked_early or g.folk.is_walking()
	check("it lies in her palm, then goes to her blouse and out of sight", g.tucked and in_hand < 0.02 and at_breast < 0.3 and (not is_instance_valid(coin) or coin.is_queued_for_deletion()),
		"%.3f m from her palm, last seen %.2f m from her breast" % [in_hand, at_breast])
	check("she does not walk off before it is put away", not walked_early)


## Every woman he invited goes to Room 2 on her own feet, round the walls, and sits; the coin-taker on the bed.
## They sit on the bed, not in it; the first pats it and tells him not to be shy; he comes to the bed and the rest is dark and sound.
func _night_with_company() -> void:
	var over: Array = []
	for i in 40:
		await get_tree().process_frame
	for g in h.guests:
		var hips: float = _bone_y(g.folk, "LeftUpLeg") - h.global_position.y - Ep2GrandHotel.FLOOR_UP
		over.append(snappedf(hips - Ep2GrandHotel.QUILT_TOP, 0.01))
	check("they sit on the quilt, not through it (hip joints over its top)", over.all(func(d): return d > 0.06 and d < 0.17), str(over))
	check("...with their skirts laid over the bed's edge", h.guests.all(func(g): return not g._cloth.is_empty() and g._cloth.all(func(r): return r[3].get_shader_parameter("on") > 0.99)))
	check("...clear of the foot rail and the pillows", h.guests.all(func(g): return g.folk.position.z > -8.35 and g.folk.position.z < -6.95))
	GameManager.player_health = 1
	var first: Ep2HotelGuest = h.guests[h.invited[0]]
	var i := 0
	var clip := ""
	while i < 150:                                   # he stands just inside the door and is asked in
		c.step(DT)
		if first.folk.current_clip() == "patbed": clip = "patbed"
		i += 1
	check("nothing happens to him while he keeps to the door", not c._night.busy() and c.has_player_control(), str(_loc()))
	check("the first of them pats the bed beside her", first.pats >= 1 and clip == "patbed", "%d pats" % first.pats)
	check("...and tells him not to be shy", h.lines_said.any(func(id): return id in Ep2GrandHotel.WOMAN_PAT_LINES), str(h.lines_said.slice(-3)))
	check("...and he has an answer", Ep2LbSays.said(c).has("hotel_lb_shy"), str(Ep2LbSays.said(c)))
	for k in 90:
		if c._night.busy(): break
		_walk(Vector3(1.45, 0.0, -6.45) if k < 45 else Ep2GrandHotel.BED_SPOT, DT * 1.5)
	check("he comes to the bed: the night begins by itself", c._night.busy() and not c.has_player_control(), str(_loc()))
	_night_in_order("Room 2", func() -> float: return 1.0 - h.door_b_open(), 2)
	check("...the night is used, his health is full", h.invited.is_empty() and GameManager.player_health == GameManager.max_health and h.nights_slept == 1 and h.nights_paid == 0,
		"health %d/%d" % [GameManager.player_health, GameManager.max_health])
	check("then the light and his legs come back by themselves", c._night.shade() == 0.0 and c.has_player_control())
	check("...and after all three he says so", Ep2LbSays.said(c).has("hotel_lb_all_three"), str(Ep2LbSays.said(c).slice(-3)))
	check("their own clothes are back on their own materials", h.guests.all(func(g): return g._cloth.is_empty() or g.stage in [Ep2HotelGuest.Stage.RISE]))


## One night stepped through to the light: the last word is over before the door moves, the door is shut before the lamps go, the lamps are
## out before it is black, and no two sounds of it are heard together.
func _night_in_order(where: String, shut: Callable, lamps: int) -> void:
	var n: Ep2HotelNight = c._night
	var spoke_over := false
	var dark_early: Array = []
	var black := 0.0
	var early := false
	for k in int(30.0 / DT):
		if not n.busy(): break
		c.step(DT)
		var lit: int = h._lamp_nodes.filter(func(r): return (r[0] as OmniLight3D).light_energy > 0.01).size()
		if n.part >= Ep2HotelNight.Part.YELL and n.part <= Ep2HotelNight.Part.HUSH:
			spoke_over = spoke_over or h._voice_left > 0.0
		if n.shade() > 0.01 and n.part < Ep2HotelNight.Part.DAWN and float(shut.call()) < 0.999: dark_early.append("door %.2f" % float(shut.call()))
		if n.shade() > Ep2HotelNight.DIM_ROOM + 0.01 and n.part < Ep2HotelNight.Part.DAWN and lit > 0: dark_early.append("%d lamps lit" % lit)
		if n.shade() > 0.99: black += DT
		if n.part == Ep2HotelNight.Part.WAIT and n.shade() > 0.0: early = true
	check("%s has its lamps, and they are lit again" % where, h._lamp_nodes.size() >= lamps and h._lamp_nodes.all(func(r): return (r[0] as OmniLight3D).light_energy > 0.5), "%d" % h._lamp_nodes.size())
	check("%s: the door shuts, the lamps go out, and only then is it black" % where, not early and dark_early.is_empty() and black > 6.0, "%.1f s black %s" % [black, str(dark_early.slice(0, 3))])
	var names: Array = n.heard.map(func(r): return r[0])
	check("...door, lamp, his yell, the bed springs, in that order and each a real sound", names == ["Door", "Lamp", "Yell", "Springs"]
		and names.all(func(w): return (n.get_node(w) as AudioStreamPlayer).stream != null), str(n.heard))
	var apart := true
	for i in range(1, n.heard.size()):
		apart = apart and float(n.heard[i][1]) >= float(n.heard[i - 1][2]) - 0.001
	check("...one at a time, never one over another", apart, str(n.heard))
	check("...and nobody speaks over his yell or the springs", not spoke_over)


## After the moment: his word first, hers when he has finished.
func _moment_in_turn() -> void:
	var his: String = str(Ep2LbSays.said(c).back())
	check("after the moment he speaks first: alive and ready", his == "hotel_lb_alive" and h.lines_said.back() != Ep2GrandHotel.DAISY_AFTER, his)
	var his_end: float = c.MORNING_BREATH + Ep2TownVoiceBank.stream(his).get_length()
	var hers := -1.0
	var t := 0.0
	while t < 12.0 and hers < 0.0:
		c.step(DT)
		t += DT
		if h.lines_said.back() == Ep2GrandHotel.DAISY_AFTER: hers = t
	check("...and Daisy waits until he is done", hers >= his_end, "his line ends at %.1f s, hers begins at %.1f s" % [his_end, hers])


## Then Scarlett and Daisy both walk to the bathhouse, wash at a basin each, and come back.
func _girls_wash() -> void:
	var both: Array = [h._girl("Scarlett"), h._girl("Daisy")]
	check("Scarlett and Daisy both set off for the bathhouse", both.all(func(g): return h.bath.has(g.folk)))
	c._player_pos = h.world_of(Vector3(-3.0, 0.0, -4.4)) + Vector3.UP * Ep2GrandHotel.FLOOR_UP
	var step_max := 0.0
	var closest := INF
	var was: Dictionary = {}
	var washed_at: Dictionary = {}
	var i := 0
	while h.bath.busy() and i < 12000:
		h.bath.step(DT, h.local_of(c._player_pos))
		for g in both:
			var f: Ep2TownFolk = g.folk
			f.step(DT)
			if was.has(g.name): step_max = maxf(step_max, Vector2(f.position.x - was[g.name].x, f.position.z - was[g.name].z).length())
			was[g.name] = f.position
			var w: Dictionary = h.bath.member(f)
			if not w.is_empty() and w.leg == Ep2BathTrip.Leg.WASH and f.current_clip() == "washface":
				washed_at[g.name] = [int(w.spot), f.global_position.distance_to(Ep2ShopFit.world("Bldg_B", Ep2ShopFit.WASH_SPOTS[w.spot]))]
		if both.all(func(g): return h.bath.leg_of(g.folk) in [Ep2BathTrip.Leg.OUT, Ep2BathTrip.Leg.BACK]):
			closest = minf(closest, both[0].folk.position.distance_to(both[1].folk.position))
		i += 1
	check("...each washes her face at her own basin", washed_at.size() == 2 and washed_at.Scarlett[0] != washed_at.Daisy[0] and washed_at.values().all(func(r): return r[1] < 0.4), str(washed_at))
	check("...walking every metre, one behind the other", step_max < 0.08 and closest > 0.55, "longest step %.3f m, closest %.2f m" % [step_max, closest])
	check("...and both are back at their parlour spots", not h.bath.busy() and both.all(func(g): return g.folk.position.distance_to(g.spots[0]) < 0.2),
		"%s after %.0f s" % [both.map(func(g): return g.folk.position), i * DT])


func _company_walks() -> void:
	_walk(Vector3(0.9, 0, -3.4))
	var in_wall := 0.0
	var wall_at := Vector3.ZERO
	var step_max := 0.0
	var was: Dictionary = {}
	var left := 60.0
	while left > 0.0 and not h.guests.all(func(g): return g.is_seated()):
		c.step(DT)
		left -= DT
		for g in h.guests:
			var p: Vector3 = g.folk.position
			if was.has(g.window): step_max = maxf(step_max, Vector2(p.x - was[g.window].x, p.z - was[g.window].z).length())
			was[g.window] = p
			if g.stage == Ep2HotelGuest.Stage.WALK and p.z < -1.0:
				var walls: Array = h._upper_walls.duplicate()
				var w: Vector3 = h.world_of(p)
				var out: Vector2 = Ep2GoldTown.collide(Vector2(w.x, w.z), 0.2, walls, [])
				if out.distance_to(Vector2(w.x, w.z)) > in_wall:
					in_wall = out.distance_to(Vector2(w.x, w.z))
					wall_at = p
	check("all three walk to Room 2 and sit down", h.guests.all(func(g): return g.is_seated()), "%.0f s, stages %s at %s, he is at %s" % [60.0 - left, str(h.guests.map(func(g): return g.stage)), str(h.guests.map(func(g): return g.folk.position)), str(_loc())])
	var first: Ep2HotelGuest = h.guests[1]
	var bed: Vector3 = Ep2GrandHotel.ROOM_PROPS[0][1]
	check("the one he chose sits on the bed", first.folk.position.z < Ep2GrandHotel.PARTITION_Z and absf(first.folk.position.x - bed.x) < 1.1
		and absf(first.folk.position.z - bed.z) < 1.0 and first.folk.current_clip() == "sitidle", "%s %s" % [str(first.folk.position), first.folk.current_clip()])
	check("nobody walks through a wall or jumps", in_wall < 0.02 and step_max < 0.08, "%.3f m into a wall at %s, longest step %.3f m" % [in_wall, str(wall_at), step_max])
	check("no two of them share a place", h.guests.all(func(a): return h.guests.all(func(b): return a == b or a.folk.position.distance_to(b.folk.position) > 0.55)))


## He goes up, down and up again: nobody says the same thing twice until she has said everything she has.
func _fresh_lines() -> void:
	c.armory.hotel_heard.clear()
	for pool in Ep2GrandHotel.WOMAN_UP_LINES + [Ep2GrandHotel.SCARLETT_HELLOS, Ep2GrandHotel.DAISY_HELLOS, Ep2GrandHotel.SCARLETT_OFFERS, Ep2GrandHotel.CLERK_GREETS]:
		var said: Array = []
		for visit in pool.size(): said.append(h._fresh(pool))
		check("%s: %d visits, %d different lines" % [pool[0], pool.size(), pool.size()], said == pool, str(said))
	var copy: Ep2ArmoryState = c.armory.detached_copy()
	check("what he has heard is saved with the run", copy.hotel_heard == c.armory.hotel_heard and not copy.hotel_heard.is_empty(), str(copy.hotel_heard.size()))


func _parlour() -> void:
	var a: Ep2ArmoryState = c.armory
	check("all five women have their own moves (Ep2LadyMoves)", (h.girls + h.women).size() == 5 and (h.girls + h.women).all(func(w): return (w.folk as Node).has_meta("lady_way")))
	check("Scarlett and Daisy are in the parlour (Room 1), rigged and animated", h.girls.size() == 2 and h.girls.all(func(g): return (g.folk as Ep2TownFolk).has_clips()),
		str(h.girls.map(func(g): return g.name)))
	var inside_r1: bool = h.girls.all(func(g):
		var l: Vector3 = h.local_of((g.folk as Node3D).global_position)
		return l.x < -0.2 and l.x > -Ep2GrandHotel.IW and l.z < Ep2GrandHotel.PARTITION_Z and absf(l.y - Ep2GrandHotel.FLOOR_UP) < 0.1)
	check("...standing on Room 1's floor, inside its walls", inside_r1, str(h.girls.map(func(g): return h.local_of((g.folk as Node3D).global_position))))
	var hb: Dictionary = {}
	for g in h.girls:
		var f: Ep2TownFolk = g.folk
		for sk in f.find_children("*", "Skeleton3D", true, false):
			var bi: int = (sk as Skeleton3D).find_bone("Head")
			hb[g.name] = ((sk as Skeleton3D).global_transform * (sk as Skeleton3D).get_bone_global_pose(bi)).origin.y - f.global_position.y
	check("...standing upright (head bone 1.25-1.75 m over her feet)", hb.size() == 2 and hb.values().all(func(y): return y > 1.25 and y < 1.75), str(hb))
	# walk up to the parlour door
	GameManager.token_purse["btc"] = 0
	a.btc_half_change = false
	c._armory_visited = false
	_walk(Vector3(2.95, 0.0, -5.6), 4.0)
	_walk(Vector3(-1.9, 0.0, -5.6), 5.0)
	_walk(Vector3(-1.9, 0.0, -6.5), 3.0)
	check("Room 1's door stands open: he steps into the parlour's doorway", h.at_parlour(c._player_pos) and _loc().z < Ep2GrandHotel.PARTITION_Z, str(_loc()))
	check("...and is offered their company for 0.5 BTC", h.prompt(c._player_pos).contains("0.5 BTC"), h.prompt(c._player_pos))
	var said_hello: bool = h._say_queue.size() + h.lines_said.size() > 0 or h._parlour_hello
	check("...they notice him and speak (hello / the offer queued)", said_hello and h._offer_said)
	_parlour_motion()
	var t_short: bool = c._hotel_try()
	check("with 0 BTC [E]: nothing taken, no deal", t_short and not a.company_deal and GameManager.purse_btc_balance() == 0.0)
	GameManager.token_purse["btc"] = 1
	var paid: bool = c._hotel_try()
	check("with 1 BTC [E] pays half: the deal is made, half a BTC banked as change", paid and a.company_deal and not a.company_after_rich and a.btc_half_change and GameManager.purse_btc_balance() == 0.0)
	check("...the door begins to shut", c._night.busy())
	var said_from: int = Ep2LbSays.said(c).size()
	_night_in_order("the parlour", func() -> float: return h._parlour_shut, 2)
	_moment_in_turn()
	check("...and he has his legs back in the parlour", c.has_player_control() and h.in_parlour(c._player_pos), str(_loc()))
	_girls_wash()
	var after: Array = Ep2LbSays.said(c).slice(said_from)
	check("...not a word from him about rest, sleep, a nap, the night or the morning", after.has("hotel_lb_alive") and _night_words(after + ["hotel_lb_yahoo"]).is_empty(), str(after))
	for i in 40: c.step(DT)
	_parlour_door_stands("after it has shut and opened again")
	_walk(Vector3(-1.9, 0.0, -6.5), 4.0)
	check("...and nothing is revealed yet", not a.company_revealed)
	# before Rich: a gun bought at the counter carries the girls' extra box, and Rich tells him as the counter closes
	var shot: String = Ep2ArmoryState.SHOT
	var had: bool = a.owns(shot)
	var before: int = a.firearm(shot).reserve
	var bought: bool = a.purchase_firearm(shot, "btc")
	var got: int = a.firearm(shot).reserve - before
	var box: int = int(Ep2ArmoryState.START_RESERVE[shot])
	check("before Rich's: the gun he buys comes with an extra box", bought and got >= box + (0 if had else box) - (before if not had else 0) and a.company_given.has(shot), "+%d reserve (box %d)" % [got, box])
	c._note(shot, true)
	c._shop_open = true
	c._close_shop()
	check("...Rich lets him in on it as the counter closes (once)", a.company_revealed and _voice_planned(c.RICH_COMPANY_LINE))
	var again: int = a.firearm(shot).reserve
	a.purchase_firearm(shot, "btc")
	check("...once per gun, never twice", a.firearm(shot).reserve == again)
	var snap: Dictionary = a.snapshot()
	var copy: Ep2ArmoryState = a.detached_copy()
	check("the deal is saved with the armory state", copy.company_deal and copy.company_revealed and copy.company_given.has(shot) and snap.has("company"))
	# after Rich: a fresh state, he has been to Rich's, makes the deal, and is told on his way out
	var fresh := Ep2ArmoryState.post_hideout()
	c.armory = fresh
	c._armory_visited = true
	c._tick_hotel(DT)
	GameManager.token_purse["btc"] = 1
	fresh.btc_half_change = false
	h._was_upstairs_after_deal = false
	_walk(Vector3(-1.9, 0.0, -6.5), 3.0)
	var paid2: String = h.try_company(c._player_pos, c._armory_visited)
	check("after Rich's: the deal is made and nothing is said yet", paid2 == "paid" and fresh.company_after_rich and not fresh.company_revealed)
	var win_before: int = fresh.firearm(Ep2ArmoryState.WIN).reserve
	var revealed := [-1]
	h.company_revealed_here.connect(func(r): revealed[0] = r, CONNECT_ONE_SHOT)
	_walk(Vector3(-1.9, 0.0, -5.6), 3.0)
	_walk(Vector3(2.95, 0.0, -5.6), 5.0)
	_walk(Vector3(2.95, 0.0, -0.4), 10.0)
	_walk(Vector3(0.0, 0.0, -2.0), 4.0)
	for i in 60:                                      # her line is queued as he crosses the lobby; give the desk's voice two seconds
		c.step(DT)
	check("...the receptionist tells him on his way out across the lobby (her recorded line)", fresh.company_revealed and revealed[0] > 0 and h.lines_said.has(Ep2GrandHotel.CLERK_SECRET),
		"revealed %s, +%d rounds" % [fresh.company_revealed, revealed[0]])
	check("...and the guns he carries got their box", fresh.firearm(Ep2ArmoryState.WIN).reserve > win_before, "%d -> %d" % [win_before, fresh.firearm(Ep2ArmoryState.WIN).reserve])
	var ids: Array = [Ep2GrandHotel.SCARLETT_HELLO, Ep2GrandHotel.DAISY_HELLO, Ep2GrandHotel.SCARLETT_OFFER, Ep2GrandHotel.SCARLETT_SHORT,
		Ep2GrandHotel.DAISY_PAID, Ep2GrandHotel.DAISY_AFTER, Ep2GrandHotel.SCARLETT_AFTER, Ep2GrandHotel.CLERK_SECRET, c.RICH_COMPANY_LINE]
	var missing: Array = ids.filter(func(id): return not _voice_planned(id))
	check("every parlour / reveal line is in the town voice bank or waiting to be recorded", missing.is_empty(), str(missing))


## 40 s of the parlour with him in its doorway: how the two really move, frame by frame.
func _parlour_motion() -> void:
	var dt: float = 1.0 / 30.0
	for g in h.girls:
		var clips: PackedStringArray = (g.folk as Ep2TownFolk).anim_player().get_animation_list()
		check("%s has her own idle, shift of stand, talk, greeting and walk" % g.name, ["Idle", "Shift", "Talk", "Greet", "Walk"].all(func(n): return clips.has(n)), str(clips))
	var seen: Dictionary = {}
	var was: Dictionary = {}
	var worst_turn: float = 0.0
	var worst_step: float = 0.0
	var slides: int = 0
	var out: int = 0
	var closest: float = INF
	var faced: Dictionary = {}
	var stood: Vector3 = c._player_pos
	c._player_pos = h.world_of(Vector3(-1.7, Ep2GrandHotel.FLOOR_UP, -6.2))      # in the doorway, clear of both girls' strolls
	for i in 1200:
		h.tick(dt, c._player_pos, 0.0)
		var l: Vector3 = h.local_of(c._player_pos)
		for g in h.girls:
			var f: Ep2TownFolk = g.folk
			(seen.get_or_add(g.name, {}) as Dictionary)[f.current_clip()] = true
			var flat := Vector2(f.position.x, f.position.z)
			if was.has(g.name):
				var moved: float = flat.distance_to(was[g.name][0])
				worst_step = maxf(worst_step, moved)
				worst_turn = maxf(worst_turn, absf(rad_to_deg(wrapf(f.rotation.y - float(was[g.name][1]), -PI, PI))) / dt)
				if moved > 0.002 and f.current_clip() != "groundedwalk":
					slides += 1
			was[g.name] = [flat, f.rotation.y]
			if flat.x > -0.3 or flat.x < -Ep2GrandHotel.IW or flat.y > Ep2GrandHotel.PARTITION_Z:
				out += 1
			var off: float = absf(wrapf(atan2(l.x - flat.x, l.z - flat.y) - f.rotation.y, -PI, PI))
			if not f.is_walking() and off < deg_to_rad(45.0):
				faced[g.name] = int(faced.get(g.name, 0)) + 1
		var a2: Vector3 = (h.girls[0].folk as Node3D).position
		var b2: Vector3 = (h.girls[1].folk as Node3D).position
		closest = minf(closest, Vector2(a2.x - b2.x, a2.z - b2.z).length())
	c._player_pos = stood
	check("...both stroll and vary their stand", seen.values().all(func(s): return s.has("groundedwalk") and s.has("shift") and s.has("idle")), str(seen))
	check("...they never glide: every move is a walk, at a walking pace", slides == 0 and worst_step < 0.05, "%d slides, %.3f m a frame" % [slides, worst_step])
	check("...no snapping round (under 110 degrees a second standing)", worst_turn < 110.0, "%.0f" % worst_turn)
	check("...they stay in the room and never walk through each other", out == 0 and closest > 0.55, "%d out, %.2f m" % [out, closest])
	check("...and mostly face him", faced.size() == 2 and faced.values().all(func(n): return n > 800), str(faced))


## In the bank (recorded) or in assets/town-audio.json lines_pending_rerecord (waiting for the ElevenLabs run).
func _voice_planned(id: String) -> bool:
	if Ep2TownVoiceBank.LINES.has(id):
		return true
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/town-audio.json"))
	if not d is Dictionary:
		return false
	for r in d.get("lines_pending_rerecord", []):
		if str(r.get("id", "")) == id:
			return true
	return false
