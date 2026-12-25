extends Node3D
## Pictures for the 2026-12-24 notes, stepped by hand so they are the same on any machine.
##   xvfb-run -a godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1280x720 --path . \
##       res://tools/ep2_shots/founder_notes_1224_shot.tscn -- out=/abs/dir mode=walls|counter|stand|saddle|crate
var _args := {"out": ".farm/notes1224", "mode": "walls", "size": ""}
var c: GoldTownChamber = null
var cam: Camera3D = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=", true, 1)
		if kv.size() == 2: _args[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(_args.out)
	cam = Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	await call("_mode_" + str(_args.mode))
	get_tree().quit()


func _town() -> void:
	GameManager.personal_armory = {}
	c = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	c.skip_armory_intro()


func _run(seconds: float) -> void:
	RenderingServer.render_loop_enabled = false
	for i in roundi(seconds * 60.0):
		c.step(1.0 / 60.0)
		if i % 6 == 5: await get_tree().process_frame


func _cap(shot: String, at: Vector3, look: Vector3, fov: float = 60.0) -> void:
	cam.fov = fov
	cam.global_position = at
	cam.look_at(look, Vector3.UP)
	cam.make_current()
	await _save(shot)


func _save(shot: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_args.out, shot])
	print("shot ", shot)


func _arm(x: float, y: float, z: float) -> Vector3:
	return Ep2GoldTown.local_to_world("Bldg_Armory", Vector3(x, y, z))


## The Armory's walls: the shop floor all round, then every bay upstairs.
func _mode_walls() -> void:
	await _town()
	for l in c.find_children("*", "CanvasLayer", true, false): l.visible = false
	c._player_pos = _arm(0.0, 0.0, 3.0)
	await _run(0.5)
	await _cap("ground_front", _arm(0.0, 1.6, -0.6), _arm(0.0, 1.6, -9.0), 80.0)
	await _cap("ground_left", _arm(1.5, 1.6, -3.5), _arm(-5.0, 1.6, -5.0), 80.0)
	await _cap("ground_right", _arm(-2.0, 1.6, -2.5), _arm(5.0, 1.6, -6.0), 80.0)
	var i: int = 0
	for id in c._upstairs.shown:
		var bay: Transform3D = (c._upstairs.shown[id] as Node3D).global_transform
		await _cap("bay%d_%s" % [i, id], bay * Vector3(0.0, 1.75, 1.7), bay * Vector3(0.0, 1.75, 0.0), 62.0)
		i += 1


func _mode_counter() -> void:
	GameManager.token_purse = {"eth": 40, "btc": 5, "sol": 0}
	var shop := Ep2ArmoryShop.new()
	shop.purse_of = func(t: String) -> int: return GameManager.purse_balance(t)
	var layer := CanvasLayer.new()
	add_child(layer)
	layer.add_child(shop)
	var st: Ep2ArmoryState = Ep2ArmoryState.post_hideout()
	st.river_gear = true
	st.sniper_owned = true
	st.acquire(Ep2ArmoryState.BUFF)
	shop.open_shop(st, 5)
	shop.index = 9
	for i in 20: await get_tree().process_frame
	await _save("counter" + str(_args.size))


## Inferno on his feet: outside Rich's, talking, and at the body, from Lil Blunt's side.
func _mode_stand() -> void:
	await _town()
	for l in c.find_children("*", "CanvasLayer", true, false): l.visible = false
	var bull: Node3D = c.get_bull()
	bull.visible = true
	c._bull_task = "greeted"
	bull.position = Vector3(0.0, 0.0, 1440.0)
	c._player_pos = bull.position + Vector3(0.0, 0.0, 2.6)
	bull.face_point(c._player_pos)
	c._bull.play(GoldTownChamber.BULL_IDLE, 1.0, 0.0)
	await _run(1.5)
	c._start_show(c._caption_steps(GoldTownChamber.BULL_BACK_LINES), false)
	for i in 8:
		await _run(0.7)
		await _cap("talk_front_%d" % i, bull.position + Vector3(0.2, 1.6, 3.4), bull.position + Vector3(0.0, 1.3, 0.0), 50.0)
	await _cap("talk_side", bull.position + Vector3(3.2, 1.6, 0.8), bull.position + Vector3(0.0, 1.3, 0.0), 50.0)
	await _cap("talk_34", bull.position + Vector3(-2.3, 1.7, 2.3), bull.position + Vector3(0.0, 1.3, 0.0), 50.0)


## Dude in the saddle: each gesture he makes while he talks.
func _mode_saddle() -> void:
	await _town()
	for l in c.find_children("*", "CanvasLayer", true, false): l.visible = false
	var yard: Ep2StableYard = c._stable_yard
	yard._ride_next = 0.0
	c._player_pos = Vector3(6.0, 0.0, 1222.0)
	for i in 6000:
		yard.step(1.0 / 30.0, c._player_pos)
		if yard._ride_state == "ride" and yard._ride_along > 4.0: break
	yard._dude_gesture.set_process(false)
	c._player_pos = yard.horses[0].position + Vector3(3.6, 0.0, 1.0)
	yard._begin_conversation(["01", "02", "03", "06", "11", "13"].map(func(n: String) -> Dictionary: return yard._line("dude_ranch_" + n)))
	var last: String = ""
	var t: float = 0.0
	RenderingServer.render_loop_enabled = false
	while yard.conversation_active() and t < 60.0:
		yard.step(1.0 / 60.0, c._player_pos)
		yard._dude_gesture.tick(1.0 / 60.0)
		t += 1.0 / 60.0
		var now: String = yard._dude_gesture.drawn() if yard._dude_gesture.raised() > 0.97 else ""
		if now != last and now != "":
			var d: Vector3 = yard.actors[0].position
			await get_tree().process_frame
			await _cap("saddle_%05.2f_%s" % [t, now], c._player_pos + Vector3(0.3, 1.5, 0.6), d + Vector3(0.0, 1.0, 0.0), 48.0)
			RenderingServer.render_loop_enabled = false
		last = now


## The Shipment as a card picture.
func _mode_crate() -> void:
	get_window().size = Vector2i(640, 320)
	get_viewport().transparent_bg = true
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.85, 0.78)
	env.environment.ambient_light_energy = 0.9
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0.0)
	sun.light_energy = 1.5
	add_child(sun)
	var crate: Node3D = Ep2ShipmentCrate.model(1.0)
	add_child(crate)
	await _cap("shipment_icon", _middle(crate) + Vector3(2.0, 0.9, 2.5), _middle(crate), 24.0)


## His raised sleeve at the bar, seen from where Lil Blunt stands: one black sleeve, no bright patch.
func _mode_sleeve() -> void:
	await _town()
	for l in c.find_children("*", "CanvasLayer", true, false): l.visible = false
	var at := func(p: Vector3) -> Vector3: return Ep2GoldTown.local_to_world("Bldg_Saloon", p)
	var bull: Ep2Actor = c.get_bull()
	bull.visible = true
	bull.position = at.call(GoldTownChamber.BULL_AT_BAR)
	c._player_pos = at.call(GoldTownChamber.BAR_SPOT)
	bull.facing = atan2((c._bull_bar_front() - bull.position).x, (c._bull_bar_front() - bull.position).z)
	bull.rotation.y = bull.facing
	await _run(1.0)
	var bar: Ep2BullBar = c._bull_bar()
	bar.lay(bar.rest_on(at.call(GoldTownChamber.BULL_RIFLE_ON_BAR), (c._bull_bar_front() - bull.position).normalized()))
	c._bull_task = "at_bar"
	c._bull_laid = true
	c._bull_drank = true
	await _run(1.0)
	var eye: Vector3 = c._player_pos + Vector3(0.0, 1.55, 0.0)
	var to: Vector3 = bull.position + Vector3(0.0, 1.9, 0.0)
	await _cap("sleeve_plain", eye, to, 40.0)


func _middle(n: Node3D) -> Vector3:
	return Ep2ArmoryShop._bounds(n).get_center() + n.position
