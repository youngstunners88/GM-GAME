extends Node
## The Stockpile's rows and errands in the real town, stepped at 30 Hz and captured.
## xvfb-run -a godot --path . --rendering-driver opengl3 res://tools/ep2_shots/stockpile_life_shot.tscn -- <out_dir> <row|minister|rich|dude|deal|street> [seed]
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const DT := 1.0 / 30.0
var town: GoldTownChamber
var sp: Node
var yard: Node
var cam: Camera3D
var out: String = ""


func _ready() -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	out = a[0]
	town = TOWN.instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.set_process(false)
	town.setup(0, [], 0)
	sp = town.get("_stockpile")
	sp.set_process(false)
	yard = sp.hands
	yard.rng.seed = int(a[2]) if a.size() > 2 else 7
	town._beat = town.Beat.TO_BAR
	town._player_pos = Vector3(12.0, 0.0, 1440.0)
	if town._hud != null: town._hud.hide()
	if town._vm != null: town._vm.queue_free()
	cam = Camera3D.new()
	cam.fov = 58.0
	add_child(cam)
	if a[1] == "row":
		await _rows()
	elif a[1] == "deal":
		await _deal()
	else:
		await _errand(a[1])
	get_tree().quit()


func _step() -> void:
	sp.tick(DT)
	town._tick_people(DT)
	town._tick_minister(DT)
	town._stable_yard.step(DT, town._player_pos)


func _shoot(name_: String, eye: Vector3, at: Vector3) -> void:
	for i in 14:
		_step()
		await get_tree().process_frame
	cam.global_position = eye
	cam.look_at(at)
	cam.make_current()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join(name_ + ".jpg"), 0.88)
	print("SHOT ", name_)


func _rows() -> void:
	var seen: Dictionary = {}
	for i in 30 * 700:
		_step()
		for s in yard.talks:
			if s.t > 2.0 and not seen.has(s.topic):
				seen[s.topic] = true
				var mid: Vector3 = (s.men[0].global_position + s.men[1].global_position) * 0.5
				var across: Vector3 = (s.men[0].global_position - s.men[1].global_position).normalized().cross(Vector3.UP)
				if across.x > 0.0: across = -across                       # from the street side
				for k in 3:
					await _shoot("row_%s_%d" % [s.topic, k], mid + across * 3.2 + Vector3.UP * 1.7, mid + Vector3.UP * 1.05)
		if seen.size() >= 5: break


func _errand(to: String) -> void:
	var who: String = "clerk" if to in ["minister", "street"] else "foreman"
	var h = yard.by_id[who]
	if who == "clerk": yard._paper.show()
	if to == "rich": yard._spare_held = 1.0
	yard.send(h, "minister" if to == "street" else to)
	var e = h.errand
	if to == "street":
		for i in 30 * 200:
			_step()
			if h.m.position.x < 3.0 and h.m.position.z < 1440.0: break
		for k in 3:
			var f: Vector3 = h.m.global_basis.z.normalized()
			await _shoot("street_%d" % k, h.m.position + f * 3.4 + h.m.global_basis.x.normalized() * 1.2 + Vector3.UP * 1.6, h.m.position + Vector3.UP * 1.0)
		return
	for i in 30 * 420:
		_step()
		if e.phase == "talk" and e.said > 1.0: break
	var man: Node3D = e.host()
	if to == "dude": town._player_pos = Vector3(0.0, 0.0, 1245.0)
	for k in 3:
		await _views(to + "_talk_%d" % k, h, man)
		for i in 60: _step()
	town._player_pos = e.at(e.WHO[to].counter) if to != "dude" else man.position + Vector3(1.8, 0.0, -0.8)
	for i in 30 * 6: _step()
	await _views(to + "_aside", h, man)


## The foreman gets his horse, seen by Lil Blunt from the yard: words, the rope, the hand-over, the road, the rail.
func _deal() -> void:
	var h = yard.by_id.foreman
	yard.send(h, "dude")
	var e = h.errand
	var w: Ep2WorkHorse = town._stable_yard.work
	var dude: Node3D = e.host()
	var eye := Vector3(-10.9, 1.62, 1218.9)
	for i in 30 * 420:
		sp.tick(DT)
		if i % 4 == 0: town._stable_yard.step(DT * 4.0, town._player_pos)
		if e.phase == "talk": break
	town._player_pos = Vector3(eye.x, 0.0, eye.z)
	var wants: Array = [["1_dude_answers", func() -> bool: return e.deal.i == 1, 50], ["2_dude_listens", func() -> bool: return e.deal.i == 2, 20],
		["3_points", func() -> bool: return e.deal.i == 3, 15], ["4_his_price", func() -> bool: return e.deal.i == 5, 100],
		["5_takes_the_bit", func() -> bool: return w._catch > 0.5, 0], ["6_leads", func() -> bool: return w.at == "bring", 110],
		["7_holds_it_out", func() -> bool: return w.offered > 0.9, 0], ["8_last_word", func() -> bool: return e.deal.i == 7, 40],
		["9_leaves", func() -> bool: return e.leading(h.m) and h.m.position.x > -8.5, 0]]
	for row in wants:
		for i in 30 * 80:
			if row[1].call(): break
			_step()
		for i in row[2]: _step()
		var mid: Vector3 = (h.m.position + dude.position) * 0.5
		var at: Vector3 = w.body().position.lerp(mid, 0.3) if row[0][0] in ["5", "6", "9"] else mid
		await _shoot(row[0], {"5": Vector3(-8.2, 1.62, 1228.4), "9": Vector3(-5.2, 1.62, 1219.4)}.get(row[0][0], eye), at + Vector3.UP * 1.1)
	for i in 30 * 300:
		_step_far()
		if w.at == "hitched" and e.t > 0.6: break
	await _shoot("10_the_rail", Vector3(10.4, 1.62, 1461.0), w.HITCH_AT + Vector3(0.6, 1.1, 0.0))


func _step_far() -> void:
	sp.tick(DT)
	town._stable_yard.step(DT, town._player_pos)


func _views(name_: String, h, man: Node3D) -> void:
	var mid: Vector3 = (h.m.global_position + man.global_position) * 0.5
	var back: Vector3 = ((h.m.global_position - man.global_position) * Vector3(1, 0, 1)).normalized()
	var side: Vector3 = back.cross(Vector3.UP)
	await _shoot(name_, mid + back * 2.6 + side * 1.5 + Vector3.UP * 1.75, mid + Vector3.UP * 1.1)
