extends Node
## Pictures of the undertaker at work and of the cemetery: godot --path . res://tools/ep2_shots/burial_shot.tscn -- <town|road> <folder>

var _active: Node = null
var burials := Ep2BurialDetail.new()
var _out: String = ""
var _cam: Camera3D


func _ready() -> void:
	RenderingServer.render_loop_enabled = false       # only the saved frames are drawn; needs --fixed-fps 60
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[1]
	var road: bool = args[0] == "road"
	_active = load("res://src/episode2/chamber/%s.tscn" % ("auction_road" if road else "gold_town")).instantiate()
	add_child(_active)
	_active.setup(0, [], 0)
	_active.step(1.0 / 60.0)
	_active.set_process(false)
	_active.set_physics_process(false)
	_active._hud_layer.visible = false
	_active.person_died.connect(func(who: String, body: Node3D, laid: bool) -> void: burials.report(who, body, laid, _active))
	_cam = Camera3D.new()
	_cam.fov = 60.0
	_cam.far = 4000.0
	add_child(_cam)
	if road:
		await _road()
	else:
		await _town()
	burials.clear()
	get_tree().quit()


func _snap(label: String, eye: Vector3, to: Vector3, fov: float = 60.0) -> void:
	var xf: Transform3D = Ep2BurialDetail.frame_of(_active)
	_cam.fov = fov
	_cam.look_at_from_position(xf * eye, xf * to)
	_active._camera = _cam
	_cam.make_current()
	for i in 24:
		RenderingServer.render_loop_enabled = i > 20
		burials.tick(self, 1.0 / 60.0)
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, label])
	RenderingServer.render_loop_enabled = false


func _until(cond: Callable, most: float) -> void:
	var n: float = 0.0
	while not cond.call() and n < most:
		burials.advance(0.1)
		n += 0.1


func _town() -> void:
	_active._player_pos = Vector3(3.0, 0.0, 1395.0)
	var law: Ep2TownLaw = _active.get_town_law()
	var p: Ep2TownPeople.Person = _active.get_people().person("rancher")
	p.folk.place(Vector3(2.2, 0.0, 1426.0))
	p.folk.face_yaw(0.6)
	p.folk.rotation.y = 0.6
	law._kill_person({"folk": p.folk, "id": "rancher", "kind": "person", "point": p.folk.position + Vector3.UP * 1.3}, Vector3(0, 0, 1))
	law._set_state("idle")
	for i in 40:
		p.folk.step(0.05)
	var d: Vector3 = p.folk.position
	await _snap("town_0_home", Vector3(-14.0, 3.0, 1480.0), Vector3(-8.0, 0.8, 1490.0))
	await _snap("town_1_body", d + Vector3(-5.0, 1.7, -3.0), d)
	_until(func() -> bool: return burials.phase == "collect", 300.0)
	await _snap("town_2_arrives", d + Vector3(-7.0, 2.0, -5.0), d + Vector3(-1, 0.6, 0))
	_until(func() -> bool: return burials.t > float(burials._steps()[0]) - 1.0, 60.0)
	await _snap("town_3_unload", d + Vector3(-7.0, 2.0, -5.0), d + Vector3(-1, 0.6, 0))
	_until(func() -> bool: return burials.t > float(burials._steps()[1]) + 1.9, 60.0)
	await _snap("town_4_cover", d + Vector3(2.6, 1.7, -2.4), d + Vector3(-0.6, 0.2, 0.0))
	_until(func() -> bool: return burials.t > float(burials._steps()[1]) + 3.9, 60.0)
	await _snap("town_5_wrapped", d + Vector3(2.6, 1.7, -2.4), d + Vector3(-0.6, 0.2, 0.0))
	_until(func() -> bool: return burials.t > float(burials._steps()[2]) + 1.2, 60.0)
	await _snap("town_6_carry", d + Vector3(-7.0, 1.7, -5.0), d + Vector3(-1, 0.6, 0))
	_until(func() -> bool: return burials.phase == "out", 60.0)
	burials._drive(1.5, 400.0)
	await _snap("town_7_leaves", d + Vector3(-7.0, 1.7, -8.0), d + Vector3(-1, 0.6, 0))
	await _snap("town_8_skyline", Vector3(40.0, 1.6, 1395.0), Ep2Cemetery.in_town(Vector3(0, 6, 10)), 30.0)


func _road() -> void:
	_active._player_pos = _active.at(300.0)
	for i in 3:
		burials.ledger.append({"id": "town_%d" % i, "at": Vector3(0, 0, 1420), "yaw": 0.0, "stain": Vector3.ZERO, "stage": ["buried", "aboard", "aboard"][i],
			"age": 20.0, "stop": 100.0, "via": [], "plot": i})
	burials.phase = "out"
	burials.s = burials.length() - 60.0
	var house: Transform3D = Ep2Cemetery.house_xform()
	var yard: Transform3D = house * Ep2Cemetery.yard_xform()
	await _snap("road_0_fork", house * Vector3(-1.0, 2.2, -112.0), house * Vector3(10.0, 1.0, -88.0))
	await _snap("road_1_track", house * Vector3(60.0, 2.2, -15.0), yard * Vector3(0, 2, 0))
	await _snap("road_2_over", yard * Vector3(-16.0, 14.0, -18.0), yard * Vector3(0, 0, 10))
	_until(func() -> bool: return burials.phase == "bury", 300.0)
	await _snap("road_3_gate", yard * Vector3(-1.5, 1.7, -11.0), yard * Vector3(1, 1.6, 8))
	_until(func() -> bool: return burials.t > float(burials._steps()[0]) + 4.0, 100.0)
	await _snap("road_4_carry", yard * Vector3(-3.5, 1.7, 5.0), yard * Vector3(2, 0.6, 8))
	_until(func() -> bool: return burials.t > float(burials._steps()[2]) + 9.0, 100.0)
	await _snap("road_5_dig", yard * Vector3(8.6, 1.7, 8.0), yard * Vector3(5.6, 0.6, 10.4))
	_until(func() -> bool: return burials.t > float(burials._steps()[3]) + 1.5, 100.0)
	await _snap("road_6_lower", yard * Vector3(1.2, 1.7, 5.5), yard * Vector3(4.5, 0.4, 10))
	_until(func() -> bool: return burials.t > float(burials._steps()[5]) + 1.2, 100.0)
	await _snap("road_7_cross", yard * Vector3(1.2, 1.7, 5.5), yard * Vector3(4.5, 0.4, 10))
	_until(func() -> bool: return burials.phase == "turn_far", 400.0)
	_until(func() -> bool: return burials.t > 3.0, 10.0)
	await _snap("road_8_done", yard * Vector3(-4.5, 2.2, -2.5), yard * Vector3(3.5, 0.6, 9))
	await _snap("road_9_hall", yard * Vector3(-8.0, 3.0, 20.0), house * Vector3(0, 3, 10))
