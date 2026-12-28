extends Node
## The bathhouse that was the second hotel, and the Assay Office with its giant: what stands there, that nobody walks behind the assay
## counter, what the giant says and does, and that it stops when the story speaks.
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
	print("EP2_ASSAY_BATH: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


func _count(prefix: String) -> int:
	return c._visuals.find_children(prefix + "*", "Node3D", true, false).filter(func(n: Node) -> bool: return not n.name.ends_with("_geo")).size()


func _bath() -> void:
	check("the board over the old second hotel reads BATHHOUSE", c._visuals.find_child("Sign_BATHHOUSE", true, false) != null and c._visuals.find_child("Sign_HOTEL", true, false) == null)
	check("the Grand Hotel keeps its board", c._visuals.find_child("Sign_GRANDHOTEL", true, false) != null)
	check("three tubs, two screens, the boiler, the basins, towels indoors and out", _count("Shp_BathTub") == 3 and _count("Shp_BathScreen") == 2 and _count("Shp_BathBoiler") == 1
		and _count("Shp_WashBench") == 1 and _count("Shp_TowelShelf") == 1 and _count("Shp_TowelLine") == 1, "%d tubs" % _count("Shp_BathTub"))
	check("no hotel desk or stair is left in it", c._visuals.find_child("Hotel_Desk_Bldg_B", true, false) == null and c._visuals.find_child("Hotel_Stairs_Bldg_B", true, false) == null)
	check("steam rises", _count("Steam") >= 4)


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
