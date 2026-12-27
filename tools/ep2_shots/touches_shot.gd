extends Node
## Real-render views of the "touches" items (rooms stepped by hand, so every picture is the same on any machine).
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --rendering-method gl_compatibility \
##       --resolution 960x540 --path . res://tools/ep2_shots/touches_shot.tscn -- out=.farm/touches mode=drink every=0.2
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
var _args := {"out": ".farm/touches", "mode": "drink", "every": "0.2", "from": "0", "to": "99", "eye": "player"}
var c: GoldTownChamber = null
var cam: Camera3D = null
var _t := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=", true, 1)
		if kv.size() == 2:
			_args[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(_args.out)
	GameManager.personal_armory = {}
	c = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	cam = Camera3D.new()
	cam.fov = 60.0
	add_child(cam)
	await get_tree().process_frame
	await call("_mode_" + str(_args.mode))
	get_tree().quit()


func _saloon(p: Vector3) -> Vector3:
	return Ep2GoldTown.local_to_world("Bldg_Saloon", p)


func _office(p: Vector3) -> Vector3:
	return Ep2GoldTown.local_to_world("Bldg_Certificates", p)


func _run(seconds: float) -> void:
	RenderingServer.render_loop_enabled = false
	for i in roundi(seconds * 60.0):
		c.step(1.0 / 60.0)
		_t += 1.0 / 60.0
		if i % 6 == 5:
			await get_tree().process_frame


## A free camera (building-local by `f`), or the player's own eye when `f` is not given.
func _cap(shot: String, f: Callable = Callable(), at: Vector3 = Vector3.ZERO, look: Vector3 = Vector3.ZERO, fov: float = 60.0) -> void:
	if f.is_valid():
		cam.fov = fov
		cam.global_position = f.call(at)
		cam.look_at(f.call(look), Vector3.UP)
		cam.make_current()
	else:
		c.get_camera().make_current()
	RenderingServer.render_loop_enabled = true
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_args.out, shot])
	print("shot ", shot)


## Inferno and Lil Blunt at the bar, from the moment Inferno reaches it.
func _mode_drink() -> void:
	c.skip_armory_intro()
	c.get_bull().visible = true
	c._minister_task = ""
	c.get_opponent().visible = false
	c._opp.position = Ep2GoldTown.DROP_POINT
	c.get_bull().position = _saloon(Vector3(0.6, 0.0, -5.0))
	c._player_pos = _saloon(GoldTownChamber.BAR_SPOT)
	c._pour_two()
	await _run(11.0)
	c._glass2.visible = false
	c._advance_to(GoldTownChamber.Beat.DRINKS)
	c._bull_route([_saloon(Vector3(1.3, 0.0, -7.8))], 1.4)
	c._bull.position = _saloon(Vector3(0.9, 0.0, -7.0))
	print("bull ", c._bull.visible, " ", c._bull_task, " ", c._bull.position)
	while c._bull_task != "at_bar" and _t < 20.0:
		await _run(0.1)
	_t = 0.0
	print("bull ", c._bull.visible, " ", c._bull_task, " ", c._bull.position, " walls ", c._bull.is_walking(), " t ", _t, " ", c.get_beat_name())
	var step: float = float(_args.every)
	while c.get_beat_name() == "DRINKS" and _t < float(_args.to):
		await _run(step)
		await get_tree().process_frame
		if _t < float(_args.from):
			continue
		var n: String = "%05.2f" % _t
		if _args.eye == "player":
			await _cap("eye_" + n)
		elif _args.eye == "side":
			await _cap("side_" + n, _saloon, Vector3(-1.3, 2.1, -9.6), Vector3(1.1, 1.75, -8.3), 52.0)
		elif _args.eye == "face":
			await _cap("face_" + n, _saloon, Vector3(0.1, 2.3, -9.7), Vector3(1.15, 2.2, -8.25), 42.0)
		elif _args.eye == "front":
			await _cap("front_" + n, _saloon, Vector3(1.6, 2.4, -11.0), Vector3(1.3, 1.7, -8.2), 52.0)


## Rich's welcome: the player turns away while he speaks.
func _mode_look() -> void:
	c.skip_armory_intro()
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	c._advance_to(GoldTownChamber.Beat.ARMORY)
	await _run(1.6)
	await _cap("1_at_rich")
	for i in 30:
		c.look(Vector2(12.0, 0.0))
		await _run(1.0 / 60.0)
	await _cap("2_turned_away")
	await _run(1.5)
	await _cap("3_later")


## Rich fetches the Sharps: a picture at each of his lines.
func _mode_sharps() -> void:
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	c._advance_to(GoldTownChamber.Beat.ARMORY)
	var intro: Ep2ArmoryIntro = c.get_intro()
	var seen: int = 0
	while intro.stage < Ep2ArmoryIntro.Stage.SHARPS_BACK and _t < 60.0:
		await _run(0.1)
		var s: Vector3 = Ep2GoldTown.local_to_world("Bldg_Armory", Vector3(2.2, 1.2, -5.2)) - c._player_pos
		c._look_yaw = atan2(s.x, s.z)
		if intro.shown_lines.size() > seen:
			seen = intro.shown_lines.size()
			await _run(0.6)
			print("line %d at %.1f lid %.2f stage %s" % [seen - 1, _t, c._case.lid_angle, Ep2ArmoryIntro.Stage.keys()[intro.stage]])
			await _cap("line%d" % (seen - 1), func(p: Vector3) -> Vector3: return Ep2GoldTown.local_to_world("Bldg_Armory", p), Vector3(0.9, 1.75, -3.0), Vector3(2.3, 1.15, -5.3), 55.0)


## Mike Dean behind his counter: a run of his lines from sitting down to sitting down again. eye=player|side|sit; visit=1|2.
func _mode_office() -> void:
	c.skip_armory_intro()
	c._player_pos = _office(GoldTownChamber.OFFICE_SPOT)
	c._look_yaw = atan2((_office(GoldTownChamber.MINISTER_DESK) - c._player_pos).x, (_office(GoldTownChamber.MINISTER_DESK) - c._player_pos).z)
	c._look_pitch = 0.05
	c._beat = GoldTownChamber.Beat.STABLES
	await _run(1.0)
	await _office_cap("000_before")
	_t = 0.0
	var lines: Array = GoldTownChamber.MINISTER1_LINES if str(_args.get("visit", "1")) == "1" else GoldTownChamber.MINISTER2_LINES
	c._start_show(c._minister_steps(lines, GoldTownChamber.MINISTER_WALL_LINE), false)
	while _t < float(_args.to):
		await _run(float(_args.every))
		if _t >= float(_args.from):
			await _office_cap("t%06.2f_%s" % [_t, c.get_minister().current_clip()])


func _office_cap(n: String) -> void:
	if _args.eye == "side":
		await _cap(n, _office, Vector3(-1.75, 1.75, -6.6), Vector3(0.65, 1.15, -5.85), 50.0)
	elif _args.eye == "sit":
		await _cap(n + "_front", _office, Vector3(1.15, 1.75, -4.25), Vector3(0.6, 1.1, -5.95), 44.0)
		await _cap(n + "_side", _office, Vector3(-0.95, 1.45, -6.0), Vector3(0.6, 1.05, -5.95), 48.0)
	else:
		await _cap(n)


## Every gesture of Mike Dean's visit at its height, from Lil Blunt's place at the counter, closer in.
func _mode_gestures() -> void:
	c.skip_armory_intro()
	c._player_pos = _office(GoldTownChamber.OFFICE_SPOT)
	c._beat = GoldTownChamber.Beat.STABLES
	await _run(0.5)
	var g: Ep2NpcGesture = c._gestures["minister"]
	g.set_process(false)
	var n: int = 0
	for ln in (GoldTownChamber.MINISTER1_LINES if str(_args.get("visit", "1")) == "1" else GoldTownChamber.MINISTER2_LINES):
		if ln[0] != "MIKE DEAN":
			continue
		var id: String = Ep2TownVoiceBank.id_for("minister", ln[1])
		c._speak(id)
		var at: float = 0.0
		var last: String = ""
		while at < float(Ep2TownVoiceBank.LINES[id]["seconds"]):
			RenderingServer.render_loop_enabled = false
			for i in 3:
				c.step(1.0 / 60.0)
				g.tick(1.0 / 60.0)
			at += 0.05
			await get_tree().process_frame
			var key: String = "%s%s" % [g.drawn(), str(g._aim)]
			if g.raised() > 0.99 and key != last and g._since > 0.75:
				last = key
				await _cap("%02d_%s_%s" % [n, id.trim_prefix("town_"), g.drawn()], _office, Vector3(1.0, 1.95, -3.5), Vector3(0.62, 1.55, -5.7), 44.0)
				n += 1


## The barman at his bar: wipe, lean, pour, slide, close up on his hands. view=founder|close|hands.
func _mode_barman() -> void:
	c.skip_armory_intro()
	c.get_opponent().visible = false
	c._player_pos = _saloon(Vector3(1.2, 0.0, -7.4))
	c._beat = GoldTownChamber.Beat.STABLES
	await _run(2.0)
	var marks: Array = [["1_wipe", 0.0], ["2_lean", 6.5], ["3_rim", 1.1], ["4_pour", 1.2], ["5_slide", 1.7]]
	for m in marks:
		if m[0] == "3_rim":
			c._serve(c._glass, _saloon(Vector3(-0.6, 1.2, -8.7)))
		await _run(float(m[1]))
		if _args.get("view", "close") == "founder":
			await _cap(m[0], _saloon, Vector3(1.25, 1.62, -7.35), Vector3(-0.55, 1.12, -9.25), 50.0)
		elif _args.get("view", "close") == "hands":
			await _cap(m[0], _saloon, Vector3(-0.55, 1.75, -8.55), Vector3(-0.78, 1.2, -9.35), 50.0)
		else:
			await _cap(m[0], _saloon, Vector3(-0.35, 1.75, -8.1), Vector3(-0.78, 1.3, -9.45), 46.0)


## The barman shot at: the Remington in his hand.
func _mode_barman_gun() -> void:
	c.skip_armory_intro()
	c.get_opponent().visible = false
	c._player_pos = _saloon(Vector3(-0.6, 0.0, -6.9))
	c._beat = GoldTownChamber.Beat.STABLES
	await _run(1.0)
	c._law.retaliation.begin(c, "bartender", c._bartender)
	for i in 40:
		c._law.retaliation.step(1.0 / 60.0)
		c._bartender.step(1.0 / 60.0)
		await get_tree().process_frame
	await _cap("gun", _saloon, Vector3(-1.55, 1.75, -8.6), Vector3(-0.95, 1.4, -9.35), 45.0)


## Each elder on the south street bench, from the side and from the front (old=1: the clip and the spot of a build without Ep2SeatPose).
func _mode_bench() -> void:
	var b: Vector2 = Ep2GoldTown.REST_BENCHES[0]
	var town := func(p: Vector3) -> Vector3: return Vector3(b.x, 0.0, b.y) + p
	for p in c._people.people:
		p.folk.visible = false
		if p.id in Ep2TownPeople.REST_SITTERS:
			c._people._stop_drinking(p)
	for id in Ep2TownPeople.REST_SITTERS:
		var f: Ep2TownFolk = c._people.person(id).folk
		f.visible = true
		if _args.get("old", "0") == "1":
			f.place(Vector3(b.x, 0.0, b.y))
			f.face_yaw(PI * 0.5)
			f.rotation.y = f.facing
			f.hold_clip("Rest")
		else:
			c._people.sit_now(c._people.person(id), 0)
		for i in 60:
			f.step(1.0 / 60.0)
			f.anim_player().advance(1.0 / 60.0)
			if i % 6 == 5:
				await get_tree().process_frame
		await _cap("bench_%s_side" % id, town, Vector3(0.5, 0.9, -2.3), Vector3(0.1, 0.6, 0.0), 45.0)
		await _cap("bench_%s_front" % id, town, Vector3(2.3, 1.3, 0.9), Vector3(0.0, 0.6, 0.0), 45.0)
		f.visible = false


## A saloon table's drinker and the back-lot miner on his crate, from the side.
func _mode_seats() -> void:
	var world := func(p: Vector3) -> Vector3: return p
	c._people.seat_drinker(c._people.person("grandmother"), 0)
	var crate_man: Ep2TownFolk = null
	for m in c._miners.miners:
		if m.id == "sitter":
			crate_man = m.folk
	for row in [["table", c._people.person("grandmother").folk], ["crate", crate_man]]:
		var f: Ep2TownFolk = row[1]
		for i in 60:
			f.step(1.0 / 60.0)
			if i % 6 == 5:
				await get_tree().process_frame
		var side: Vector3 = f.global_basis.x
		await _cap("seat_%s" % row[0], world, f.global_position + side * 1.7 + Vector3.UP * 1.0, f.global_position + Vector3.UP * 0.6, 50.0)


## Mike Dean's run out over the porch, from the street side (old=1: without a floor to stand on).
func _mode_minister() -> void:
	c._opp.visible = true
	if _args.get("old", "0") == "1":
		c._minister.ground_fn = Callable()
	c._minister_runs()
	var n := 0
	for i in 60 * 12:
		c._minister.step(1.0 / 60.0)
		if i % 6 == 5:
			await get_tree().process_frame
		var l: Vector3 = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Certificates")).affine_inverse() * c._minister.position
		if n < 3 and l.z > [0.5, 1.3, 2.0][n]:
			await _cap("minister_%d" % n, _office, Vector3(-2.4, 1.3, 3.4), Vector3(0.0, 0.7, 1.2), 55.0)
			n += 1
