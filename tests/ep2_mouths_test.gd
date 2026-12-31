extends Node
## Every Episode 2 speaker has a mouth that opens, every recorded line has a track for it, and the right person moves.
const FOLK := ["res://src/episode2/extras/folk/", "res://src/episode2/extras/people/", "res://src/episode2/extras/people/previous_sheriff/", "res://src/episode2/assets/town/", "res://src/episode2/assets/",
	"res://src/episode2/extras/lake/", "res://src/episode2/extras/jail/", "res://src/episode2/extras/road_cart/", "res://src/episode2/extras/stockpile/crew/"]
var _pass: int = 0
var _fail: int = 0


func _check(ok: bool, what: String) -> void:
	if ok:
		_pass += 1
		print("[PASS] ", what)
	else:
		_fail += 1
		print("[FAIL] ", what)


func _path(model: String) -> String:
	for d in FOLK:
		if ResourceLoader.exists(d + model + ".glb"):
			return d + model + ".glb"
	return ""


func _ready() -> void:
	_lines()
	await _models()
	await _who_answers()
	print("EP2_MOUTHS: %d passed, %d failed" % [_pass, _fail])
	if _fail == 0:
		print("EP2_MOUTHS: ALL PASS")
	get_tree().quit(1 if _fail > 0 else 0)


func _lines() -> void:
	var no_track: Array = []
	var no_actor: Array = []
	var off_length: Array = []
	var still: Array = []
	for id in Ep2TownVoiceBank.LINES:
		var row: Dictionary = Ep2TownVoiceBank.LINES[id]
		if row["speaker"] == "lil_blunt" or not row["ready"]:
			continue                                    # he is the camera: his own face is never in the picture while he talks
		if not Ep2Mouth.CAST.has(row["speaker"]) and not row["speaker"] in no_actor:
			no_actor.append(row["speaker"])
		var take: AudioStream = Ep2TownVoiceBank.stream(id)
		if take == null:
			continue
		var key: String = take.resource_path.get_file().get_basename()
		if not Ep2LipTracks.LINES.has(key):
			no_track.append(id)
			continue
		var track: String = Ep2LipTracks.track(key)
		if absf(float(track.length()) / 2.0 / Ep2LipTracks.FPS - take.get_length()) > 0.2:
			off_length.append(id)
		var wide: float = 0.0
		var shut: int = 0
		for i in track.length() / 2:
			var p: Vector2 = Ep2Mouth.pose_at(track, float(i) / Ep2LipTracks.FPS)
			wide = maxf(wide, p.x)
			shut += int(p.x < 0.1)
		if wide < 0.5 or shut < 3:
			still.append(id)
	_check(no_actor.is_empty(), "everyone with a recorded voice is in Ep2Mouth.CAST with the model that says it: a new speaker needs lips before he ships %s" % [no_actor])
	_check(Ep2Mouth.CAST.size() >= 50, "the cast list holds the speaking parts (%d)" % Ep2Mouth.CAST.size())
	var played: Dictionary = {"sheriff": GoldTownChamber.SHERIFF_MODEL, "minister": Ep2Extras.MINISTER, "rich": Ep2Extras.RICH, "utah": Ep2Extras.UTAH,
		"prisoner": Ep2Extras.PRISONER, "bam": Ep2TownLaw.BAM_MODEL, "bartender": GoldTownChamber.BARTENDER_MODEL, "stranger": GoldTownChamber.COWBOY_DUEL_MODEL,
		"dude": Ep2StableYard.DUDE, "logan": LogansLakeChamber.LOGAN, "inferno": SmeltingFacilityChamber.BULL_RIG_MODEL, "clerk": Ep2Extras.CHECKER_A,
		"bald_worker": Ep2Extras.CHECKER_B, "rancher": Ep2AuctionHouse.doorman_model(), "jack_hammer": Ep2Extras.JACK_HAMMER, "renegade": Ep2Extras.RENEGADE,
		"storekeeper": Ep2Extras.SHOPKEEPER_GENERAL, "bandit": Ep2HammerLoadout.OUTLAW_MODEL}
	for man in preload("res://src/episode2/extras/stockpile/stockpile_hands.gd").HANDS + preload("res://src/episode2/extras/stockpile/stockpile_workers.gd").CREW:
		played["yard_" + ("boss" if man[0] == "foreman" else str(man[0]))] = man[1]
	var stale: Array = played.keys().filter(func(who: String) -> bool:
		return not str(played[who]).get_file().get_basename() in Ep2Mouth.CAST[who])
	_check(stale.is_empty(), "the cast list names the models the rooms really load %s" % [stale])
	if not no_track.is_empty():
		print("[NOTE] plain talking motion until python3 tools/ep2_lips/tracks.py is run: %s" % [no_track])
	var plain: String = Ep2Mouth.murmur("a_new_line", 4.0)
	var most: float = 0.0
	var closed: int = 0
	for i in plain.length() / 2:
		var p: Vector2 = Ep2Mouth.pose_at(plain, float(i) / Ep2LipTracks.FPS)
		most = maxf(most, p.x)
		closed += int(p.x < 0.1)
	_check(plain.length() == 202 and most > 0.4 and closed >= 8, "a line without a track still gets a talking mouth, as long as its take (open %.2f, shut %d frames)" % [most, closed])
	if not off_length.is_empty():
		print("[NOTE] recorded again since their tracks were made, plain talking motion until tracks.py is run: %s" % [off_length])
	var take_a: AudioStream = Ep2TownVoiceBank.stream("vo_sheriff_1")
	var fits: bool = Ep2Mouth.track_for("vo_sheriff_1", take_a) == Ep2LipTracks.track("vo_sheriff_1")
	var swapped: String = Ep2Mouth.track_for("town_cert1_1", take_a)
	_check(fits and swapped != Ep2LipTracks.track("town_cert1_1") and absf(float(swapped.length()) / 2.0 / Ep2LipTracks.FPS - take_a.get_length()) < 0.2,
		"a take uses its own track; a re-recorded one of another length gets plain talking as long as itself")
	_check(still.is_empty(), "every line opens the mouth and closes it again %s" % [still])


func _spot(model: String, at: Vector3) -> Node3D:
	if model == "farmer":                               # he rides on the cart at his own size
		var seat := Node3D.new()
		add_child(seat)
		var man: Node3D = (load(_path(model)) as PackedScene).instantiate()
		seat.add_child(man)
		Ep2Mouth.install(man, "farmer.glb")
		seat.position = at
		return seat
	if model == "inferno_bull_rigged":
		var b := Ep2Actor.new()
		add_child(b)
		b.position = at
		return b if b.setup(_path(model), 2.4, 2.4) else null
	var f := Ep2TownFolk.new()
	add_child(f)
	f.position = at
	return f if f.setup(_path(model), 1.8) else null


func _models() -> void:
	var seen: Dictionary = {}
	for speaker in Ep2Mouth.CAST:
		for model in Ep2Mouth.CAST[speaker]:
			seen[model] = true
	var bad: Array = []
	for model in seen:
		if _path(model) == "":
			bad.append(model + ": no file")
			continue
		var actor: Node3D = _spot(model, Vector3.ZERO)
		var m: Ep2Mouth = Ep2Mouth.of(actor) if actor != null else null
		if m == null:
			bad.append(model + ": no lip bones (run tools/ep2_lips/mouth.py)")
		else:
			var why: String = await _opens(m, actor)
			if why != "":
				bad.append(model + ": " + why)
		if actor != null:
			actor.free()
	_check(bad.is_empty(), "%d models: lips shut at rest, jaw drops, corners draw in for 'oo' and out for 'ee', dark inside %s" % [seen.size(), bad])


func _opens(m: Ep2Mouth, actor: Node3D) -> String:
	var sk: Skeleton3D = m._sk
	var ids: Array = Ep2Mouth.BONES.map(func(b: String) -> int: return sk.find_bone(b))
	if ids.has(-1):
		return "a lip bone is missing"
	if _follows(actor, sk, "LipJaw") < 20:
		return "its lip bones carry no skin: the jaw drops and the face stands still (run tools/ep2_lips/mouth.py again)"
	if m._inside == null:
		return "nothing inside the mouth"
	if m._lips != null or m._inside.visible:
		return "the mouth is drawn while he is silent"
	m._begin(Ep2LipTracks.LINES.keys()[0], null, null)
	m.set_process(false)
	if not m._inside.visible:
		return "an open mouth with nothing in it"
	var chin := {}
	var gap := {}
	for want in [Vector2.ZERO, Vector2(1, 0), Vector2(0.3, -1), Vector2(0.3, 1)]:
		m.opened = want.x
		m.shape = want.y
		var got: Array = []
		var grab := func() -> void:
			got.assign((ids + [sk.get_bone_parent(ids[0])]).map(func(b: int) -> Transform3D: return sk.global_transform * sk.get_bone_global_pose(b)))
		sk.skeleton_updated.connect(grab)
		for i in 3:
			await get_tree().process_frame
		sk.skeleton_updated.disconnect(grab)
		if got.is_empty():
			return "the lips never move"
		var jaw_rest: Transform3D = sk.get_bone_rest(ids[0])
		var lip_in_jaw: Vector3 = jaw_rest.affine_inverse() * sk.get_bone_rest(ids[1]).origin
		var head: Transform3D = got[ids.size()]           # sampled with the lips, after every skeleton modifier
		var up: Vector3 = ((got[1] as Transform3D).basis.y).normalized()
		chin[want] = ((got[0] as Transform3D) * lip_in_jaw - head * sk.get_bone_rest(ids[1]).origin).dot(up)
		gap[want] = (got[2] as Transform3D).origin.distance_to((got[3] as Transform3D).origin)
	m._rest()
	var width: float = gap[Vector2.ZERO]
	if width < 0.02 or width > 0.45:
		return "mouth %.3f m wide" % width
	if absf(chin[Vector2.ZERO]) > 0.002:
		return "the closed lips are %.3f m apart" % absf(chin[Vector2.ZERO])
	if chin[Vector2(1, 0)] > -0.006:
		return "the jaw drops only %.3f m" % -chin[Vector2(1, 0)]
	if gap[Vector2(0.3, -1)] > width * 0.88 or gap[Vector2(0.3, 1)] < width * 1.02:
		return "the corners do not move"
	return ""


## How many of the face's points go with bone `name` (the mouth's own inside left out).
func _follows(actor: Node3D, sk: Skeleton3D, name: String) -> int:
	var n: int = 0
	for node in actor.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.skin == null or mi.mesh == null or mi.name == "MouthInside":
			continue
		var slot: int = -1
		for b in mi.skin.get_bind_count():
			if mi.skin.get_bind_name(b) == name or mi.skin.get_bind_bone(b) == sk.find_bone(name):
				slot = b
		if slot < 0:
			continue
		for s in mi.mesh.get_surface_count():
			var a: Array = mi.mesh.surface_get_arrays(s)
			var bones: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			for i in bones.size():
				if bones[i] == slot and w[i] > 0.2:
					n += 1
	return n


## A browser's player: it plays, but its position stands still.
class WebPlayer extends Node:
	var stream: AudioStream = null
	var playing: bool = true
	func get_playback_position() -> float:
		return 0.0029


## The scene's voices go to the person who is saying them.
func _who_answers() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.6, 0)
	cam.current = true
	var sheriff: Node3D = _spot("sheriff_walk", Vector3(-2, 0, -3))
	var rich: Node3D = _spot("rich_armory2", Vector3(2, 0, -3))
	var far: Node3D = _spot("townsman_rancher", Vector3(0, 0, -20))
	var near: Node3D = _spot("townsman_rancher", Vector3(0, 0, -5))
	var bull: Node3D = _spot("inferno_bull_rigged", Vector3(4, 0, -5))
	var am: Node = get_node("/root/AudioManager")
	am.play_voice("vo_sheriff_1", Ep2TownVoiceBank.stream("vo_sheriff_1"))
	_check(_talking() == ["sheriff_walk"], "the Sheriff's line moves the Sheriff's mouth and nobody else's %s" % [_talking()])
	var top: float = 0.0
	for i in 90:
		await get_tree().create_timer(0.02).timeout
		top = maxf(top, Ep2Mouth.of(sheriff).opened)
	_check(top > 0.3, "his mouth opens while the take plays (%.2f)" % top)
	am.play_voice("vo_bull_lift1")
	await get_tree().create_timer(0.35).timeout
	_check(_talking() == ["inferno_bull_rigged"], "a new line hands over: Inferno talks, the Sheriff has shut his mouth %s" % [_talking()])
	_check(Ep2Mouth.of(sheriff)._lips == null, "a silent speaker costs nothing: his lip modifier is gone")
	var greet: String = "town_greet_rancher_0"
	am.play_voice(greet, Ep2TownVoiceBank.stream(greet))
	_check(Ep2Mouth.of(near).is_talking() and not Ep2Mouth.of(far).is_talking(), "two men share a model: the nearer one is the one talking")
	near.visible = false
	am.play_voice(greet, Ep2TownVoiceBank.stream(greet))
	_check(Ep2Mouth.of(far).is_talking(), "a hidden actor never takes the line")
	var voice := AudioStreamPlayer3D.new()
	rich.add_child(voice)
	Ep2Speech.play_3d(voice, Ep2TownVoiceBank.stream("town_intro_sharps_lines_0"), 1.0)
	_check(Ep2Mouth.of(rich).line == "town_intro_sharps_lines_0", "a voice on the man himself moves that man's mouth")
	await get_tree().create_timer(0.4).timeout
	voice.stop()
	await get_tree().create_timer(0.4).timeout
	_check(not Ep2Mouth.of(rich).is_talking() and Ep2Mouth.of(rich).opened == 0.0, "a line cut short shuts his mouth")
	var web := WebPlayer.new()
	add_child(web)
	web.stream = Ep2TownVoiceBank.stream("town_intro_sharps_lines_0")
	var m: Ep2Mouth = Ep2Mouth.of(rich)
	m._begin("town_intro_sharps_lines_0", web, web.stream)
	m.set_process(false)
	var moved: float = 0.0
	for i in 60:
		m.tick(1.0 / 30.0)
		moved = maxf(moved, m.opened)
	_check(m._clock > 1.9 and moved > 0.3, "in a browser (position frozen, still playing) the mouth keeps its own time (%.2f s, open %.2f)" % [m._clock, moved])
	web.playing = false
	for i in 20:
		m.tick(1.0 / 30.0)
	_check(not m.is_talking() and m.opened == 0.0, "and shuts when the browser says the take is over")
	web.free()
	var parked := SubViewport.new()                     # another room kept behind this one, with its own Inferno right at its own camera
	parked.own_world_3d = true
	add_child(parked)
	var its_cam := Camera3D.new()
	parked.add_child(its_cam)
	var copy := Ep2Actor.new()
	parked.add_child(copy)
	copy.setup(_path("inferno_bull_rigged"), 2.4, 2.4)
	copy.position = Vector3(0, 0, -1)
	am.play_voice("vo_bull_lift1")
	_check(Ep2Mouth.of(bull).is_talking() and not Ep2Mouth.of(copy).is_talking(), "a copy of him in a room behind this one never takes his line")
	Ep2Mouth.pass_on(bull, copy)
	parked.remove_child(copy)
	add_child(copy)
	await get_tree().create_timer(0.2).timeout
	_check(Ep2Mouth.of(copy).line == "vo_bull_lift1" and Ep2Mouth.of(copy)._clock > 0.1, "the next room's copy says the rest of the line, also after its room has moved")
	copy.free()
	parked.free()
	am.play_voice("trail_lb_start", Ep2TownVoiceBank.stream("trail_lb_start"))
	await get_tree().create_timer(0.35).timeout
	_check(_talking().is_empty(), "Lil Blunt's own line moves nobody's mouth %s" % [_talking()])
	for n in [sheriff, rich, far, near, bull]:
		n.free()
	_check(Ep2Mouth._all.is_empty(), "nobody is left behind when the scene goes")


func _talking() -> Array:
	return Ep2Mouth._all.filter(func(m: Ep2Mouth) -> bool: return m.is_talking()).map(func(m: Ep2Mouth) -> String: return m.who)
