extends Node
## Close side-camera frames of Logan at the lake, laid out on one sheet.
##   xvfb-run -a <godot> --rendering-driver opengl3 --resolution 960x540 --path . res://tools/ep2_shots/logan_routine_shot.tscn -- out=<png> mode=board|cast|reel|gag|walk|horse|lead|float [eye=1] [own=1] [cols=4] [from=s to=s n=12]
##   Singing as a film with sound: the same command with mode=sing [seconds=14] (close to the boat, then from the shore path)
##   Rowing as a film: ... --write-movie <avi> --fixed-fps 15 ... -- mode=row [seconds=24]   (from the shore, the camera follows him)
const DT := 1.0 / 30.0
var c: LogansLakeChamber
var b: Ep2LoganSkiff
var cam: Camera3D
var arg := {"out": "user://sheet.png", "mode": "board", "cols": "4", "n": "12"}
var frames: Array[Image] = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.contains("="): arg[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var mode: String = arg["mode"]
	c = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
	var after: bool = mode in ["gag"]
	c.handoff = {"after_day88": after, "arrived_mounted": mode in ["lead", "horse"]}
	add_child(c)
	c.set_physics_process(false)
	var st := Ep2ArmoryState.post_hideout()
	if mode in ["lead", "horse"]: st.wound_horse()
	GameManager.token_purse["btc"] = 3
	c.bind_armory(st)
	c.setup(0, [], 0)
	for i in 6: await get_tree().process_frame
	b = c._skiff
	cam = Camera3D.new()
	cam.fov = 42.0
	add_child(cam)
	for layer in c.find_children("*", "CanvasLayer", true, false): layer.hide()
	match mode:
		"walk", "board", "settle", "cast", "reel": await _routine(mode)
		"row": await _row_film()
		"float": await _float_from_the_bank()
		"sing": await _sing_film()
		"gag": await _gag()
		"lead", "horse": await _horse(mode)
	_sheet()
	get_tree().quit()


func _step() -> void:
	c.step(DT)
	if b.actor.anim_player().callback_mode_process == AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE: b.actor.anim_player().advance(DT)
	if c._horse_anim != null: c._horse_anim.advance(DT)


func _look(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at, Vector3.UP)
	cam.make_current()


func _routine(mode: String) -> void:
	c._staged = true
	c._player_pos = Vector3(-9, 0, 30)
	var want: Array = {"walk": [b.State.WALK_TO_BOAT, 0.6, 5.6], "board": [b.State.BOARD, 0.2, 5.5], "settle": [b.State.SETTLE, 0.3, 5.1],
		"cast": [b.State.FISH, 0.2, 3.2], "reel": [b.State.FISH, 15.0, 21.0]}[mode]
	var from: float = float(arg.get("from", want[1]))
	var to: float = float(arg.get("to", want[2]))
	var n: int = int(arg["n"])
	var guard := 0
	while b.state != int(want[0]) and guard < 3000: _step(); guard += 1
	if mode == "reel" and arg.has("second"):
		while b.casts < 2 and guard < 6000: _step(); guard += 1
	var t := 0.0
	if mode in ["cast", "reel"]: t = b._fish_c
	var shot := 0
	while shot < n and guard < 9000:
		var due: float = lerpf(from, to, float(shot) / maxf(1.0, n - 1))
		while t < due and guard < 9000:
			_step(); guard += 1
			t = b._fish_c if mode in ["cast", "reel"] else t + DT
		if mode == "walk":
			var at: Vector3 = b.actor.global_position
			_look(at + Vector3(1.6, 1.3, 3.6), at + Vector3(0, .95, 0))
		elif mode == "board":
			_look(Vector3(5.6, 1.9, 13.6), Vector3(2.2, .45, 12.0))
		else:
			var bt: Transform3D = b.boat.global_transform
			var wide: bool = arg.has("wide")
			_look(bt * (Vector3(5.8, 1.9, -3.4) if wide else Vector3(2.5, 1.15, -1.9)), bt * (Vector3(0, .7, -2.4) if wide else Vector3(0, .55, -.35)))
		await _grab()
		shot += 1


## From the bank by the campfire: rowing, the first cast, the second cast, and the room set up again.
func _float_from_the_bank() -> void:
	c._staged = true
	c._player_pos = Vector3(-9, 0, 30)
	cam.fov = 40.0
	for stop in [func() -> bool: return b.state == b.State.ROW and b._rowing_t > 9.0, func() -> bool: return b.casts == 1 and b.is_fishing_settled(),
			func() -> bool: return b.casts == 2 and b.is_fishing_settled(), func() -> bool: return b.state == b.State.ROW and b._rowing_t > 4.0 and b.casts == 2]:
		var guard := 0
		while not stop.call() and guard < 4000: _step(); guard += 1
		_look(Vector3(-3.4, 1.65, 7.0), Vector3(4.5, .2, 15.0))
		print("FLOAT to tip %.2f m, at %s, boat %s, state %d" % [b.bobber_world().distance_to(b.rod_tip_world()), b.bobber_world(), b.boat.global_position, b.state])
		await _grab()


func _row_film() -> void:
	c._staged = true
	c._player_pos = Vector3(-9, 0, 30)
	var guard := 0
	while b.state != b.State.ROW and guard < 3000: _step(); guard += 1
	cam.fov = 34.0
	for i in int(float(arg.get("seconds", "24")) * 15.0):
		for k in 2: _step()
		_look(b.boat.global_position.lerp(Vector3(4, 0, 16), .5) + Vector3(-1.5, 4.2, 10.5), b.boat.global_position + Vector3(0, .3, 0))
		await get_tree().process_frame


## Close beside him for the first two lines, then a step back to see the oars, then the shore path.
func _sing_film() -> void:
	c._staged = true
	c._player_pos = Vector3(-9, 0, 30)
	var guard := 0
	while guard < 3000 and not (b.state == b.State.ROW and b._time > 1.4): _step(); guard += 1
	var fps: float = 30.0
	var total: float = float(arg.get("seconds", "14"))
	for i in int(total * fps):
		var t: float = i / fps
		_step()
		var bt: Transform3D = b.boat.global_transform
		var head: Vector3 = bt * b.head_local()
		if t < 6.6:
			cam.fov = 30.0
			_look(head + bt.basis * Vector3(.95, .06, -1.75), head + Vector3(0, -.06, 0))
		elif t < 11.0:
			cam.fov = 42.0
			_look(bt * Vector3(2.6, 1.35, -3.1), bt * Vector3(0, .6, -.2))
		else:
			cam.fov = 40.0
			_look(Vector3(-2.0, 1.65, 19.0), b.boat.global_position + Vector3(0, .8, 0))
		await get_tree().process_frame


func _gag() -> void:
	c._player_pos = Vector3(-4.2, 0, 23.0)
	var n: int = int(arg["n"])
	var shot := 0
	var t := 0.0
	var guard := 0
	while shot < n and guard < 600:
		var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
		var to: Vector3 = b.boat.global_position + Vector3(0, 1.0, 0) - eye
		c._look_yaw = atan2(to.x, to.z)
		c._look_pitch = atan2(to.y, Vector2(to.x, to.z).length())
		_step(); guard += 1
		if c.fish_gag_fired: t += DT
		if t >= lerpf(float(arg.get("from", .6)), float(arg.get("to", 2.8)), float(shot) / maxf(1.0, n - 1)) and c.fish_gag_fired:
			var bt: Transform3D = b.boat.global_transform
			if arg.has("eye"): cam.fov = 40.0; _look(eye, eye + to)
			else: _look(bt * Vector3(1.6, 1.5, -7.2), bt * Vector3(0, 1.2, 0))
			await _grab()
			shot += 1


func _horse(mode: String) -> void:
	var n: int = int(arg["n"])
	var goal := Vector3(-5.2, 0, 8.6)
	var guard := 0
	var shot := 0
	var t := 0.0
	while guard < 3000:
		var to: Vector3 = goal - c._player_pos
		c._look_yaw = atan2(to.x, to.z)
		c.set_move_input(Vector2(0, 1) if Vector2(to.x, to.z).length() > .3 else Vector2.ZERO)
		_step(); guard += 1; t += DT
		if mode == "lead" and t > 1.0 + shot * 9.0 / n and shot < n:
			var h: Vector3 = c._horse.global_position
			if arg.has("own"):
				c._camera.make_current()                     # what he sees himself, hands and all
			elif arg.has("eye"):
				var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
				_look(eye, h + Vector3(0, 1.2, 0))
			else: _look(h + Vector3(4.6, 1.8, 2.6), h + Vector3(0, 1.0, 1.0))
			await _grab(); shot += 1
		if Vector2(to.x, to.z).length() <= .3: break
	if mode == "lead": return
	c.set_move_input(Vector2.ZERO)
	for i in 60: _step()
	if arg.has("wound"):
		for i in 2:
			var h0: Vector3 = c._horse.global_position
			var near: float = 1.5 if i == 0 else 3.4
			_look(h0 + c._horse.global_basis.x * near + Vector3(0, 1.35, 0), h0 + Vector3(0, 1.15, 0))
			await _grab()
		c.start_rig()
		var done := 0
		while c._horse_state == "patch" and done < 1500: _step(); done += 1
		for i in 2:
			for k in (20 if i == 0 else 40): _step()
			var h1: Vector3 = c._horse.global_position
			_look(h1 + c._horse.global_basis.x * (2.6 if i == 0 else 3.0) + Vector3(0, 1.45, 0), h1 + Vector3(0, 1.15, 0))
			await _grab()
		return
	print("AT LOGAN offer=", c._can_offer_salve(), " horse=", c._horse.position, " logan=", c._logan.position, " state=", c._horse_state)
	c.start_rig()
	t = 0.0
	guard = 0
	var p: Ep2HorsePatch = c.get_horse_patch()
	while shot < n and guard < 1500:
		_step(); guard += 1
		if p.phase == p.Phase.WORK: t += DT
		if (p.phase == p.Phase.WORK or t > 0.0) and t >= lerpf(float(arg.get("from", .1)), float(arg.get("to", 9.0)), float(shot) / maxf(1.0, n - 1)):
			var h: Vector3 = c._horse.global_position
			var side: Vector3 = c._horse.global_basis.x
			_look(h + side * 2.7 + c._horse.global_basis.z * (2.2 if not arg.has("back") else -2.2) + Vector3(0, 1.75, 0), h + side * .4 + Vector3(0, 1.05, 0))
			if arg.has("eye"): _look(c._player_pos + Vector3(0, c.eye_height, 0), p.wound_point())
			if t > 0.0: print("PATCH t=%.2f gaps L %.3f R %.3f" % [t, p.palm_gap("Left"), p.palm_gap("Right")])
			await _grab(); shot += 1


func _grab() -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(480, 270, Image.INTERPOLATE_LANCZOS) if not arg.has("big") else img
	frames.append(img)


func _sheet() -> void:
	if frames.is_empty(): return
	var cols: int = int(arg["cols"])
	var w: int = frames[0].get_width()
	var h: int = frames[0].get_height()
	var sheet := Image.create(w * cols, h * int(ceil(float(frames.size()) / cols)), false, Image.FORMAT_RGB8)
	for i in frames.size(): sheet.blit_rect(frames[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	sheet.save_png(str(arg["out"]))
	print("SHEET ", arg["out"], " ", frames.size())
