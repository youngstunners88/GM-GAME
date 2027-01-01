extends Node
## The bathhouse that was the second hotel, and the Assay Office with its giant: what stands there, that a drawn curtain hides the bather,
## what a bath costs and does, that nobody walks behind the assay counter, what the giant says and does, and that it stops when the story speaks.
## godot --headless --path . res://tests/ep2_assay_bath_test.tscn   -> EP2_ASSAY_BATH: N checks, 0 failed
const DT := 1.0 / 30.0
var checks := 0
var failures := 0
var c: GoldTownChamber


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	failures += 0 if ok else 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _ready() -> void:
	print("EP2_ASSAY_BATH")
	c = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_process(false)
	c.set_physics_process(false)
	c._advance_to(c.Beat.GEARED)
	c._show_active = false
	_bath()
	_closed()
	await _giant()
	_curtains()
	await _attendant()
	await _service()
	print("EP2_ASSAY_BATH: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _count(prefix: String) -> int:
	return c._visuals.find_children(prefix + "*", "Node3D", true, false).filter(func(n: Node) -> bool: return not n.name.ends_with("_geo")).size()


func _bath() -> void:
	check("the board over the old second hotel reads BATHHOUSE", c._visuals.find_child("Sign_BATHHOUSE", true, false) != null and c._visuals.find_child("Sign_HOTEL", true, false) == null)
	check("the Grand Hotel keeps its board", c._visuals.find_child("Sign_GRANDHOTEL", true, false) != null)
	check("three tubs in curtained bays, the boiler, the basins, towels indoors and out", _count("Shp_BathTub") == 3 and _count("Shp_BathBays") == 1 and _count("BathCurtain") == 3 and _count("Shp_BathBoiler") == 1
		and _count("Shp_WashBench") == 1 and _count("Shp_TowelShelf") == 1 and _count("Shp_TowelLine") == 1, "%d tubs" % _count("Shp_BathTub"))
	check("no hotel desk or stair is left in it", c._visuals.find_child("Hotel_Desk_Bldg_B", true, false) == null and c._visuals.find_child("Hotel_Stairs_Bldg_B", true, false) == null)
	check("steam rises", _count("Steam") >= 4)


const BATH := preload("res://src/episode2/chamber/ep2_bath_house.gd")


## Triangles of everything that is cloth between the public and the tubs, in the building's frame.
func _cloth(root: Node, names: Array) -> Array:
	var inv: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_B")).affine_inverse()
	var out: Array = []
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var path: String = str(m.get_path())
		if not names.any(func(n: String) -> bool: return path.contains(n)): continue
		var xf: Transform3D = inv * m.global_transform
		for v in m.mesh.get_surface_count():
			var f: PackedVector3Array = xf * _faces(m.mesh, v)
			var box := AABB(f[0], Vector3.ZERO)
			for p in f: box = box.expand(p)
			out.append([box.grow(0.001), f])
	return out


func _faces(mesh: Mesh, surface: int) -> PackedVector3Array:
	var a: Array = mesh.surface_get_arrays(surface)
	var pts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	if a[Mesh.ARRAY_INDEX] == null: return pts
	var out := PackedVector3Array()
	for i in a[Mesh.ARRAY_INDEX]: out.append(pts[i])
	return out


## How many looks from the doorway, the room, the porch windows, the back window and the next bays reach a body in tub `i`.
func _looks_in(i: int, cloth: Array) -> int:
	var eyes: Array = []
	for y in [1.0, 1.55, 1.9]:
		for p in [Vector2(-0.6, 0.0), Vector2(0.0, -0.4), Vector2(0.6, 0.0), Vector2(0.0, 2.5), Vector2(2.1, 0.6), Vector2(3.3, 0.6), Vector2(2.7, 4.0), Vector2(2.7, -9.6), Vector2(1.3, -0.6),
				Vector2(1.3, -2.4), Vector2(1.3, -4.2), Vector2(1.3, -6.0), Vector2(1.2, -7.6), Vector2(-1.4, -4.4), Vector2(-1.4, -6.2), Vector2(-3.0, -3.6), Vector2(-3.0, -8.2)]:
			eyes.append(Vector3(p.x, y, p.y))
		for j in 3:
			if j != i: eyes.append(Vector3(2.4, y, BATH.BAYS[j].step))
	var seen := 0
	for eye: Vector3 in eyes:
		for x in [2.05, 2.6, 3.2]:
			for to in [Vector3(x, 0.6, BATH.BAYS[i].tub), Vector3(x, 1.3, BATH.BAYS[i].tub)]:
				if not _hidden(eye, to, cloth): seen += 1
	return seen


func _hidden(eye: Vector3, to: Vector3, cloth: Array) -> bool:
	for part in cloth:
		if (part[0] as AABB).intersects_segment(eye, to) == null: continue
		var f: PackedVector3Array = part[1]
		for k in range(0, f.size(), 3):
			if Geometry3D.segment_intersects_triangle(eye, to, f[k], f[k + 1], f[k + 2]) != null: return true
	return false


func _curtains() -> void:
	var b: RefCounted = c._bath
	var names := ["Shp_BathBays", "BathCurtain"]
	check("pushed open, a bay can be looked into", _looks_in(1, _cloth(c._visuals, names)) > 60)
	for i in 3: b.hold(i, "guest")
	check("somebody else's bay is not given away", not b.hold(1, BATH.ME) and b.free_bay() == -1)
	for i in 60: b.tick(DT, false, true)
	var cloth: Array = _cloth(c._visuals, names)
	var looks: Array = [0, 1, 2].map(func(i: int) -> int: return _looks_in(i, cloth))
	check("drawn, nobody sees a bather: not from the door, the room, the windows or the next tub", looks == [0, 0, 0], str(looks))
	var line: Vector3 = Ep2GoldTown.local_to_world("Bldg_B", Vector3(1.0, 0.0, -4.95))
	c._player_pos = line
	for i in 30: c._player_pos = c._collide(c._player_pos + Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_B")).basis.x * 0.08)
	check("...and nobody walks through it", Ep2GoldTown.world_to_local("Bldg_B", c._player_pos).x < BATH.RAIL.x, str(Ep2GoldTown.world_to_local("Bldg_B", c._player_pos)))
	for i in 3: b.release(i, "guest")
	for i in 60: b.tick(DT, false, true)
	c._player_pos = line
	for i in 30: c._player_pos = c._collide(c._player_pos + Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_B")).basis.x * 0.08)
	check("open again, he can walk in to the tub", b.shut == [0.0, 0.0, 0.0] and Ep2GoldTown.world_to_local("Bldg_B", c._player_pos).x > BATH.RAIL.x + 0.4)
	# a kit without the CAD curtains
	var root := Node3D.new()
	add_child(root)
	Ep2KitProps.force_fallback = true
	var plain: RefCounted = BATH.new()
	plain.setup(c, b.keeper, root)
	Ep2KitProps.force_fallback = false
	plain.shut = [1.0, 1.0, 1.0]
	for i in 3: plain._hang(i)
	var stand_in: Array = _cloth(root, ["BathPlainSide", "BathCurtain"])
	check("the plain curtains hide him as well", [0, 1, 2].all(func(i: int) -> bool: return _looks_in(i, stand_in) == 0) and stand_in.size() == 7, str(stand_in.size()))
	plain.voice.free()
	plain.song.free()
	plain._shade.get_parent().free()
	root.free()


func _go(at: Vector3, steps: int = 3) -> void:
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_B", at)
	c._player_pos.y = Ep2GoldTown.ground_y(c._player_pos)
	for i in steps: c.step(DT)


func _attendant() -> void:
	var b: RefCounted = c._bath
	var mouth: Ep2Mouth = Ep2Mouth.of(b.keeper)
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/town-audio.json"))
	var planned: Array = (file["lines_pending_rerecord"] as Array).map(func(r: Dictionary) -> String: return str(r["id"]))
	check("her three lines are recorded or waiting to be", [BATH.HELLO, BATH.EXPLAIN, BATH.BYE].all(func(id: String) -> bool: return Ep2TownVoiceBank.LINES.has(id) or id in planned))
	check("she says nothing to an empty room", b.said.is_empty() and mouth != null and not mouth.is_talking())
	_go(Vector3(0.0, 0.0, -1.2))
	check("she greets him with the price, and her lips go with it", b.said == [BATH.HELLO] and mouth.line == BATH.HELLO and c._hud.toast_text.contains("1/88 BTC"), "%s %s" % [b.said, c._hud.toast_text])
	check("nobody else has the floor", c._people.hold_remarks)
	var wide := 0.0
	for i in 60:
		mouth.tick(DT)
		wide = maxf(wide, mouth.opened)
	check("her mouth really opens", wide > 0.35, "%.2f" % wide)
	_go(Vector3(0.0, 0.0, 6.0))
	check("he walks out on her: she stops and will tell it again", b.said.is_empty() and not b.voice.playing)
	_go(Vector3(-1.2, 0.0, -4.0), 1 + int(BATH.NOTE_S / DT) + 4)
	check("at her counter she explains the curtain", b.said == [BATH.HELLO, BATH.EXPLAIN], str(b.said))
	await get_tree().process_frame


func _in_bay(i: int) -> bool:
	return BATH.volume(i).has_point(Ep2GoldTown.world_to_local("Bldg_B", c._player_pos) + Vector3.UP * 0.5)


## A whole bath: [the curtain was shut while he sat in the tub, the gun was down, she was quiet, song starts, seconds of song].
func _whole_bath() -> Dictionary:
	var b: RefCounted = c._bath
	var r := {"private": true, "gun_down": true, "quiet": true, "soaked": 0.0, "sang": 0.0, "low": 9.0}
	var n := 0
	while b.busy() and n < 2400:
		c.start_rig()                                 # he keeps pressing
		c.step(DT)
		n += 1
		r.gun_down = r.gun_down and (not b.busy() or c._viewmodel_lowered() and not c.has_player_control())
		if b.part == BATH.Part.SOAK:
			r.soaked += DT
			r.low = minf(r.low, c.eye_height)
			r.private = r.private and b.shut[b.bay] == 1.0 and _in_bay(b.bay)
			if b.song.playing:
				r.sang += DT
				r.quiet = r.quiet and not b.voice.playing and not AudioManager.is_voice_playing() and not Ep2LbSays.busy(c)
		if n % 20 == 0: await get_tree().process_frame
	return r


## Stepped faster than sound: lines of the scenes before this one would still be playing.
func _quiet() -> void:
	if AudioManager.is_voice_playing(): AudioManager._voice_player.stop()
	var mouth: AudioStreamPlayer = c.get_node_or_null(Ep2LbSays.MOUTH)
	if mouth != null: mouth.stop()


func _service() -> void:
	var b: RefCounted = c._bath
	var price: float = 1.0 / 88.0
	var purse: Dictionary = GameManager.token_purse.duplicate()
	var saved: String = FileAccess.get_file_as_string(GameManager.SAVE_PATH) if FileAccess.file_exists(GameManager.SAVE_PATH) else ""
	var counter := Vector3(-1.2, 0.0, -4.0)
	var away := Vector3(0.0, 0.0, -1.2)
	GameManager.token_purse["btc"] = price - 1e-8
	_go(away)
	check("away from her counter nothing is offered", not b.prompt and not b.try_buy())
	_go(counter)
	for i in 300:                                     # a call from a hotel window may still be ending
		if b.prompt: break
		c.step(DT)
	check("at the counter the prompt gives the fraction and the rounded sum", c._hud._search.text.contains("1/88 BTC (~0.0114 BTC)"), c._hud._search.text)
	check("a purse a hair short buys nothing and keeps no bay", c.start_rig() and not b.busy() and b.holders == ["", "", ""] and GameManager.purse_btc_balance() == price - 1e-8)
	_go(away)
	check("no thanks costs nothing and clears the prompt", GameManager.purse_btc_balance() == price - 1e-8 and c._hud._search.text == "")
	GameManager.token_purse["btc"] = price
	for i in 3: b.hold(i, "guest")
	_go(counter)
	check("every tub taken: he is told, and not charged", c.start_rig() and not b.busy() and c._hud.toast_text.contains("TAKEN") and GameManager.purse_btc_balance() == price)
	for i in 3: b.release(i, "guest")
	var block: String = GameManager.SAVE_PATH + ".tmp"
	DirAccess.make_dir_absolute(block)
	check("a save that fails gives the money back and runs no bath", c.start_rig() and not b.busy() and b.holders == ["", "", ""] and GameManager.purse_btc_balance() == price and c.has_player_control())
	DirAccess.remove_absolute(block)
	# exact funds, with somebody standing in the bay he would get
	var guest := Ep2TownFolk.new()
	c._visuals.add_child(guest)
	guest.global_position = Ep2GoldTown.local_to_world("Bldg_B", Vector3(2.4, 0.0, BATH.BAYS[1].step))
	check("exact funds buy it, in a bay with nobody in it", c.start_rig() and b.busy() and b.bay == 0 and GameManager.purse_btc_balance() == 0.0, "bay %d" % b.bay)
	guest.free()
	_quiet()
	var songs: int = b.songs
	var r: Dictionary = await _whole_bath()
	check("the curtain is shut all the while he is in the tub (%.1f s), and he sits low in it" % r.soaked, r.private and r.soaked > 15.0 and r.low < 1.1)
	check("he sings the chorus once, and it stops (%.1f s)" % r.sang, b.songs == songs + 1 and absf(r.sang - (BATH.CHORUS_TO - BATH.CHORUS_FROM)) < 0.3 and not b.song.playing)
	check("nobody talks over the song", r.quiet)
	check("his gun is down and his hands are busy until he is out", r.gun_down)
	check("afterwards: outside an open bay, on his feet, gun up, controls back", not _in_bay(0) and b.shut[0] == 0.0 and b.holders == ["", "", ""] and c.eye_height == c.FPS_EYE_HEIGHT
		and not c._viewmodel_lowered() and c.has_player_control() and not b._shade.visible and c._hud.show_crosshair)
	c.step(DT)
	check("she sees him off", b.said.back() == BATH.BYE, str(b.said))
	c._hotel._call_voice_left = 0.0
	# the story breaks a bath off
	GameManager.token_purse["btc"] = 1.0
	_go(counter, 1 + int(BATH.NOTE_S / DT))
	c.start_rig()
	for i in 300:
		if b.song.playing: break
		c.step(DT)
	c._hotel._call_voice_left = 3.0
	c.step(DT)
	c._hotel._call_voice_left = 0.0
	check("with a whole BTC the second bath begins, and a voice from the hotel does not end it", b.part == BATH.Part.SOAK and b.song.playing and absf(1.0 - GameManager.purse_btc_balance() - price) < 1e-12)
	c._show_active = true
	c.step(DT)
	c._show_active = false
	check("the story calls: the song stops, he stands outside the bay, eyes, curtain and hands as before", not b.busy() and not b.song.playing and not _in_bay(1) and c.eye_height == c.FPS_EYE_HEIGHT
		and b.holders == ["", "", ""] and not b._shade.visible and c.has_player_control())
	_go(counter, 4)
	check("the bath he paid for is still his", b.prompt and c._hud._search.text.contains("paid for"), c._hud._search.text)
	b.song_path = "res://no_such_song.mp3"
	c.start_rig()
	songs = b.songs
	r = await _whole_bath()
	check("without the recording he soaks in silence and is charged nothing more", b.song_missing and b.songs == songs and not b.busy() and r.private and r.soaked > 5.0 and absf(1.0 - GameManager.purse_btc_balance() - price) < 1e-12)
	b.song_path = BATH.SONG
	GameManager.token_purse["btc"] = 5
	check("after a reload the fraction is still spent", GameManager.load_session() and absf(1.0 - GameManager.purse_btc_balance() - price) < 1e-12, "%.15f" % GameManager.purse_btc_balance())
	GameManager.token_purse = purse
	if saved != "":
		var f := FileAccess.open(GameManager.SAVE_PATH, FileAccess.WRITE)
		f.store_string(saved)
		f.close()
	else:
		DirAccess.remove_absolute(GameManager.SAVE_PATH)


## He walks at every part of the counter line from the shop's side: nobody gets behind it.
func _closed() -> void:
	var inv: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_C")).affine_inverse()
	var deepest := 0.0
	var at := 0.0
	for k in 23:
		var x: float = -2.6 + 5.2 * k / 22.0
		for slant in [0.0, 0.7, -0.7]:
			var p: Vector3 = Ep2GoldTown.local_to_world("Bldg_C", Vector3(x, 0.0, -2.2))
			var way: Vector3 = (Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_C")).basis * Vector3(slant, 0.0, -1.0)).normalized()
			for i in 90:
				p = c._collide(p + way * 0.06)
			if (inv * p).z < deepest:
				deepest = (inv * p).z
				at = x
	check("nobody walks behind the assay counter", deepest > Ep2ShopFit.COUNTER.z, "deepest z %.2f from x %.1f" % [deepest, at])
	for row in Ep2ShopFit.PICTURES:
		check("the picture %s hangs in the office" % row[0], c._visuals.find_child("Picture_" + str(row[0]), true, false) != null)
	_board_reads()


## From where a customer stands the Bond Factory's board is big, and nothing is between him and it: not the giant, the cage or the ceiling.
func _board_reads() -> void:
	var q: MeshInstance3D = c._visuals.find_child("Picture_bond_factory", true, false).get_child(0)
	var size: Vector2 = (q.mesh as QuadMesh).size
	var eye: Vector3 = Ep2GoldTown.local_to_world("Bldg_C", Vector3(0.0, 1.6, -2.3))
	var l: Vector3 = q.global_transform * Vector3(-size.x * 0.5, 0.0, 0.0) - eye
	var r: Vector3 = q.global_transform * Vector3(size.x * 0.5, 0.0, 0.0) - eye
	check("the Bond Factory's board fills his view", rad_to_deg(l.angle_to(r)) > 35.0, "%.0f degrees wide" % rad_to_deg(l.angle_to(r)))
	var shut: Array = []
	var giant: Vector3 = c._assay.folk.global_position
	var solid: Array = []
	for m in c._visuals.find_children("*", "MeshInstance3D", true, false):
		if m == q or q.get_parent().is_ancestor_of(m) or not m.is_visible_in_tree() or c._assay.is_ancestor_of(m) or m.mesh == null: continue
		var box: AABB = m.global_transform * m.get_aabb()
		if box.intersects(AABB(eye, Vector3.ZERO).expand(q.global_transform * Vector3(-size.x * 0.5, -size.y * 0.5, 0.0)).expand(q.global_transform * Vector3(size.x * 0.5, size.y * 0.5, 0.0))):
			solid.append([m, m.mesh.get_faces()])
	for i in 9:
		for j in 5:
			var to: Vector3 = q.global_transform * Vector3((float(i) / 8.0 - 0.5) * size.x * 0.96, (float(j) / 4.0 - 0.5) * size.y * 0.96, 0.02)
			var by: String = ""
			var near: Vector3 = Geometry3D.get_closest_points_between_segments(eye, to, giant, giant + Vector3.UP * 2.45)[0]
			if Vector2(near.x - giant.x, near.z - giant.z).length() < 0.42: by = "the giant"
			for s in solid:
				var inv: Transform3D = (s[0] as MeshInstance3D).global_transform.affine_inverse()
				var a: Vector3 = inv * eye
				var b: Vector3 = inv * to
				var f: PackedVector3Array = s[1]
				for k in range(0, f.size(), 3):
					if Geometry3D.segment_intersects_triangle(a, b, f[k], f[k + 1], f[k + 2]) != null:
						by = str(s[0].name)
						break
			if by != "": shut.append([i, j, by])
	check("...and nothing stands in front of it", shut.size() <= 2, "%d of 45 points hidden %s" % [shut.size(), shut.slice(0, 6)])


func _visit(seconds: float, at: Vector3) -> void:
	for i in int(seconds / DT):
		c._player_pos = Ep2GoldTown.local_to_world("Bldg_C", at)
		c._assay.tick(DT, c._player_pos, c._in_room("Bldg_C", -0.4), false)
		if i % 15 == 0: await get_tree().process_frame


func _giant() -> void:
	var a: Ep2AssayOffice = c._assay
	check("the giant is at his counter", a != null and a.folk.has_clips())
	if a == null: return
	check("his gestures are laid out by Ep2TalkArms", a.folk.has_meta("talk_arms"))
	check("he is a giant: a head and more over anybody in town", a.folk.height_m >= 2.4)
	check("...and stands behind the counter", a.folk.position.z < Ep2ShopFit.COUNTER.z - 0.6 and absf(a.folk.position.x) < 1.5)
	var clips := {}
	var arms := {}
	if AudioManager.is_voice_playing(): AudioManager._voice_player.stop()       # stepped faster than sound: a story line would never end
	for i in int(75.0 / DT):
		c._player_pos = Ep2GoldTown.local_to_world("Bldg_C", Vector3(0.0, 0.0, -2.6))
		a.tick(DT, c._player_pos, true, false)
		a._arms.tick(DT)
		clips[a.folk.current_clip()] = true
		if a._arms.drawn() != "": arms[a._arms.drawn()] = true
	check("he welcomes him, then tells him about Gold Bonds in order", a.said == [Ep2AssayOffice.GREET] + Ep2AssayOffice.BONDS, str(a.said))
	check("...with his whole body", clips.has("laugh") and clips.has("talk") and arms.has("point") and arms.has("pound") and arms.size() >= 5, "%s %s" % [clips.keys(), arms.keys()])
	check("Lil Blunt has something to say about it", Ep2LbSays.said(c).any(func(id: String) -> bool: return id.begins_with("assay_lb_")), str(Ep2LbSays.said(c)))
	var words: String = " ".join(Ep2AssayOffice.BONDS.map(func(id: String) -> String: return Ep2TownVoiceBank.LINES[id].text)).to_lower()
	check("he promises no return", words.contains("nobody here promises you a number") and not words.contains("guarantee") and not words.contains("%"))
	await _visit(2.5, Vector3(2.3, 0.0, -3.1))
	check("at the staff gate he is told to stay out", a.said.has(Ep2AssayOffice.BACK), str(a.said))
	await _visit(8.0, Vector3(0.0, 0.0, 5.0))
	check("he is called after as he leaves", a.said.has(Ep2AssayOffice.BYE))
	var x := {}
	for i in int(40.0 / DT):
		a.tick(DT, Vector3(0.0, 0.0, 1405.0), false, false)
		x[snappedf(a.folk.position.x, 0.25)] = true
	check("alone, he paces and works", x.size() >= 3, str(x.keys()))
	var before: int = a.said.size()
	for i in int(4.0 / DT):
		a.tick(DT, Ep2GoldTown.local_to_world("Bldg_C", Vector3(0.0, 0.0, -2.6)), true, true)
	check("he keeps quiet while the story speaks", a.said.size() == before and not a.speaking())
