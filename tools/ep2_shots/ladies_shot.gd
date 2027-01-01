extends Node
## The bathhouse, the Assay Office's giant, the woman on the bed and the night, through Lil Blunt's eyes.
## xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . res://tools/ep2_shots/ladies_shot.tscn -- out=<dir> only=<bath|soak|assay|bed|night|wash|shove>
const DT := 1.0 / 30.0
var out := "user://ladies"
var only := ""
var town: GoldTownChamber


func _ready() -> void:
	RenderingServer.render_loop_enabled = false       # only the kept frames are drawn; needs --fixed-fps
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("only="): only = a.substr(5)
	DirAccess.make_dir_recursive_absolute(out)
	town = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(town)
	town.setup(0, [], 0)
	town.set_process(false)
	town.set_physics_process(false)
	town._advance_to(town.Beat.GEARED)
	town._show_active = false
	call("_" + only)


func _in(piece: String, p: Vector3) -> Vector3:
	return Ep2GoldTown.local_to_world(piece, p)


func _stand(at: Vector3, look: Vector3, y: float = 0.0) -> void:
	town._player_pos = Vector3(at.x, y, at.z)
	town._ground_y = y
	var d: Vector3 = look - (town._player_pos + Vector3.UP * town.eye_height)
	town._look_yaw = atan2(d.x, d.z)
	town._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	town._update_camera(0)


func _play(secs: float, hold: Callable = Callable()) -> void:
	for i in int(roundf(secs / DT)):
		if hold.is_valid(): hold.call()
		town.step(DT)
		await get_tree().process_frame


func _shot(label: String, hud: bool = false) -> void:
	town._vm.set_shown(false)
	town._hud_layer.visible = hud
	town._update_camera(0)
	RenderingServer.render_loop_enabled = true
	for i in 4: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join(label + ".jpg"), 0.9)
	RenderingServer.render_loop_enabled = false


func _done() -> void:
	get_tree().quit()


func _bath() -> void:
	for v in [["front", Vector3(0.6, 0, 8.5), Vector3(0.0, 3.2, 0.0)], ["porch", Vector3(0.3, 0, 4.6), Vector3(2.6, 1.2, 0.6)], ["door", Vector3(-0.2, 0, -0.5), Vector3(0.9, 1.0, -6.0)],
			["tubs", Vector3(0.4, 0, -1.5), Vector3(3.0, 0.6, -4.2)], ["basins", Vector3(-0.6, 0, -4.0), Vector3(-3.6, 1.1, -2.0)]]:
		_stand(_in("Bldg_B", v[1]), _in("Bldg_B", v[2]))
		await _play(0.1)
		_stand(_in("Bldg_B", v[1]), _in("Bldg_B", v[2]))
		await _shot("bath_" + v[0])
	_done()


## One bath from her counter to the street side of the curtain, then the shut bay from the doorway, the porch window and inside.
func _soak() -> void:
	GameManager.token_purse["btc"] = 1
	var b: RefCounted = town._bath
	_stand(_in("Bldg_B", Vector3(-1.2, 0, -4.0)), _in("Bldg_B", Vector3(-1.4, 1.5, -6.2)))
	await _play(1.0)
	_stand(_in("Bldg_B", Vector3(-1.2, 0, -4.2)), _in("Bldg_B", Vector3(-1.4, 1.5, -6.2)))
	await _shot("soak_hello", true)
	var face: Vector3 = b.keeper.global_position + Vector3.UP * 1.52
	for i in 3:
		_stand(_in("Bldg_B", Vector3(-1.4, 0, -5.45)), face)
		town._camera.position = face + (town._camera.position - face).normalized() * 0.55
		town._vm.set_shown(false)
		town._hud_layer.visible = false
		RenderingServer.render_loop_enabled = true
		for k in 4: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join("soak_face%d.jpg" % i), 0.9)
		RenderingServer.render_loop_enabled = false
		print("mouth %.2f" % Ep2Mouth.of(b.keeper).opened)
		_stand(_in("Bldg_B", Vector3(-1.2, 0, -4.2)), _in("Bldg_B", Vector3(-1.4, 1.5, -6.2)))
		await _play(0.27)
	await _play(4.0)
	await _shot("soak_explain", true)
	town.start_rig()
	var seen := {}
	while b.busy():
		await _play(0.1)
		var key: String = "%d_%d" % [b.part, int(b.t / 5.0)]
		if not seen.has(key) and (b.t > 0.55 or b.part != 2):
			seen[key] = true
			await _shot("soak_part" + key, b.part == 4)
	for v in [["door", Vector3(0.0, 0, -0.5), Vector3(2.6, 1.0, -4.2)], ["room", Vector3(-0.4, 0, -2.6), Vector3(2.6, 1.0, -4.2)], ["window", Vector3(2.0, 0, 1.4), Vector3(2.7, 1.1, -2.0)],
			["boiler", Vector3(0.4, 0, -7.2), Vector3(2.6, 1.0, -4.2)]]:
		for i in 3: b.hold(i, "guest")
		for k in 2:
			_stand(_in("Bldg_B", v[1]), _in("Bldg_B", v[2]))
			await _play(1.3)
		_stand(_in("Bldg_B", v[1]), _in("Bldg_B", v[2]))
		await _shot("shut_" + v[0])
	_done()


func _assay() -> void:
	_stand(_in("Bldg_C", Vector3(0.4, 0, 7.0)), _in("Bldg_C", Vector3(0.0, 2.2, 0.0)))
	await _play(0.4)
	await _shot("assay_front")
	var hold := func() -> void: _stand(_in("Bldg_C", Vector3(0.1, 0, -0.75)), _in("Bldg_C", Vector3(0.0, 1.65, -4.6)))
	var t := 0.0
	for at in [1.0, 2.4, 6.0, 11.5, 14.5, 17.0, 23.0, 30.5]:
		await _play(at - t, hold)
		t = at
		await _shot("assay_t%04.1f" % at)
		print("%.1f %s %s" % [at, town._assay._line, town._assay._arms.drawn()])
	_stand(_in("Bldg_C", Vector3(1.0, 0, -2.3)), _in("Bldg_C", Vector3(-2.9, 2.0, -1.9)))
	await _shot("assay_left_wall")
	_stand(_in("Bldg_C", Vector3(-1.0, 0, -2.3)), _in("Bldg_C", Vector3(2.9, 2.0, -1.9)))
	await _shot("assay_right_wall")
	_done()


func _bed() -> void:
	var h: Ep2GrandHotel = town._hotel
	h.nights_paid = 1
	GameManager.token_purse["btc"] = 5
	var up := func(p: Vector3, look: Vector3) -> void:
		h.level = 1
		_stand(h.world_of(p), h.world_of(look), h.world_of(p).y)
	up.call(Vector3(0.0, 3.6, -2.85), Vector3(0, 4.8, -0.4))
	await _play(0.3)
	town._hotel_try()
	var n := 0
	while not h.guests.all(func(g): return g.is_seated()) and n < 1500:
		h.level = 1
		town._player_pos = h.world_of(Vector3(-3.0, 3.6, -4.4))
		town.step(DT)
		n += 1
		if n % 10 == 0: await get_tree().process_frame
	print("seated after %.0f s" % (n * DT))
	var see := func() -> void: up.call(Vector3(0.75, 3.6, -6.45), Vector3(2.0, 4.35, -7.7))
	await _play(0.5, see)
	await _shot("bed_three")
	for i in 5:
		await _play(0.33, see)
		await _shot("bed_pat_%d" % i)
	up.call(Vector3(1.2, 3.6, -8.0), Vector3(1.9, 4.2, -7.6))
	await _shot("bed_close")
	up.call(Vector3(0.9, 3.0, -7.1), Vector3(1.9, 3.95, -7.6))
	await _shot("bed_low")
	print("said ", h.lines_said, Ep2LbSays.said(town))
	_done()


func _night() -> void:
	var h: Ep2GrandHotel = town._hotel
	GameManager.token_purse["btc"] = 5
	h.level = 1
	var p: Vector3 = h.world_of(Vector3(-1.9, 3.6, -6.4))
	_stand(p, h.world_of(Vector3(-2.2, 4.9, -7.4)), p.y)
	await _play(0.3)
	town._hotel_try()
	var t := 0.0
	for at in [0.3, 1.5, 6.6, 7.6, 11.0, 15.0]:
		await _play(at - t)
		t = at
		await _shot("night_t%04.1f" % at)
		print("%.1f shade %.2f daisy %s" % [at, town._night.shade(), h.bath.leg])
	_done()


func _wash() -> void:
	var h: Ep2GrandHotel = town._hotel
	var g: Dictionary = h._girl("Daisy")
	h.bath.start(h, g, town._street_way)
	var f: Ep2TownFolk = g.folk
	town._player_pos = Vector3(0.0, 0.0, 1405.0)
	var marks := {"stairs": false, "street": false, "cross": false}
	for i in 4000:
		town._player_pos = Vector3(0.0, 0.0, 1405.0)
		h.bath.step(DT, h.local_of(town._player_pos))
		f.step(DT)
		var l: Vector3 = f.position
		var w: Vector3 = h.world_of(l)
		if i % 6 == 0: await get_tree().process_frame
		if not marks.stairs and l.y < 2.2:
			marks.stairs = true
			_stand(h.world_of(Vector3(0.6, 0, -0.9)), f.global_position + Vector3.UP * 1.0)
			await _shot("wash_1_stairs")
		if not marks.street and l.z > 3.0:
			marks.street = true
			_stand(w + Vector3(-3.2, 0, -2.6), f.global_position + Vector3.UP * 0.9)
			await _shot("wash_2_out")
		if not marks.cross and w.x < -2.0:
			marks.cross = true
			_stand(w + Vector3(5.0, 0, 2.6), f.global_position + Vector3.UP * 1.6)
			await _shot("wash_3_street")
		if h.bath.leg == Ep2BathTrip.Leg.WASH and h.bath._t > 1.4: break
	print("at the basin, leg ", h.bath.leg)
	for k in 4:
		for i in 16:
			h.bath.step(DT, Vector3(99, 0, 0))
			f.step(DT)
			await get_tree().process_frame
		_stand(_in("Bldg_B", Vector3(-1.5, 0, -3.0)), f.global_position + Vector3.UP * 1.1)
		await _shot("wash_4_basin_%d" % k)
	_done()


func _shove() -> void:
	var sp: Node = town.get("_stockpile")
	sp.set_process(false)
	const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
	var at: Vector3 = town._collide(SITE.to_world(Vector3(-4.95, 0.0, 3.0)))
	sp.hands._errand_t = INF
	town._player_pos = at
	var f: Node3D = sp.hands.by_id.foreman.m
	for i in 2400:
		if sp.way._shove_t < 0.0: town._player_pos = at
		sp.tick(DT)
		if i % 8 == 0 or sp.way._shove_t >= 0.0 or sp.way._boss_t > 6.0: await get_tree().process_frame
		if sp.way._shove_t >= 0.0: break
	for k in 7:
		for i in 4:
			sp.tick(DT)
			await get_tree().process_frame
		_stand(town._player_pos, f.global_position + Vector3.UP * 1.25)
		await _shot("shove_%d" % k)
		var side: Vector3 = f.global_position + (f.global_basis.x * 2.4 + f.global_basis.z * 0.9)
		var was: Vector3 = town._player_pos
		_stand(side, f.global_position + f.global_basis.z * 0.4 + Vector3.UP * 0.95)
		await _shot("shove_side_%d" % k)
		town._player_pos = was
	_done()
