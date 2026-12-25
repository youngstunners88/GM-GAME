extends Node3D
## Close-ups of every speaker's mouth in the engine, or a film of them saying their own lines.
## Stills: xvfb-run -a godot --path . --rendering-driver opengl3 res://tools/ep2_shots/mouths_shot.tscn -- <out_dir> [model,model]
## Town:   ... -- town <out_dir>   (the real town, people where they stand, from a player's distance)
## Film:   ... --write-movie out.avi --fixed-fps 30 res://tools/ep2_shots/mouths_shot.tscn -- film [model:line,model:line]
## Law:    ... --write-movie out.avi --fixed-fps 24 --resolution 960x540 ...mouths_shot.tscn -- law [train,cow,backshot,patched]   (the Sheriff in the real street, said the way the game says it)
const CELL := 300
const POSES := [Vector2(0, 0), Vector2(1, 0), Vector2(0.5, -1), Vector2(0.4, 1)]
const FILM := "sheriff_walk:vo_sheriff_1,rich_armory2:town_intro_sharps_lines_0,minister_mike_dean:town_cert1_1,inferno_bull_rigged:vo_bull_intro1,dude_stable_owner:dude_ranch_01,logan:logan_talk_02,jack_hammer:hall_jack_stare,hotel_scarlett:hotel_scarlett_hello"
var _cam := Camera3D.new()


func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.36, 0.33, 0.3)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.9, 0.86, 0.8)
	env.environment.ambient_light_energy = 0.75
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, 28, 0)
	sun.light_energy = 0.9
	add_child(sun)
	_cam.fov = 24.0
	_cam.near = 0.02
	add_child(_cam)
	_cam.make_current()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var out: String = args[0] if not args.is_empty() else "user://"
	if out == "town":
		await _town(args[1])
	elif out == "law":
		await _law(args[1] if args.size() > 1 else "train,cow,backshot,patched")
	elif out == "film":
		await _film(args[1] if args.size() > 1 else FILM)
	else:
		await _stills(out, args[1].split(",") if args.size() > 1 else PackedStringArray())
	get_tree().quit(0)


func _path(model: String) -> String:
	for d in ["extras/folk/", "extras/people/", "extras/people/previous_sheriff/", "assets/town/", "assets/", "extras/lake/", "extras/jail/", "extras/road_cart/", "extras/stockpile/crew/"]:
		var p: String = "res://src/episode2/" + d + model + ".glb"
		if ResourceLoader.exists(p):
			return p
	return ""


func _person(model: String) -> Node3D:
	if model == "farmer":                               # he rides on the cart at his own size
		var seat := Node3D.new()
		add_child(seat)
		var man: Node3D = (load(_path(model)) as PackedScene).instantiate()
		seat.add_child(man)
		Ep2Mouth.install(man, "farmer.glb")
		return seat
	if model == "inferno_bull_rigged":
		var b := Ep2Actor.new()
		add_child(b)
		b.setup(_path(model), 2.4, 2.4)
		return b
	var f := Ep2TownFolk.new()
	add_child(f)
	f.setup(_path(model), 1.8)
	if model == "cowboy_duel":
		var skin: Texture2D = load("res://src/episode2/assets/town/cowboy_Color_d9c0533c-027f-4ccc-bfb9-22c47cae0e86.jpg")
		for mi in f.find_children("*", "MeshInstance3D", true, false):
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = skin
			if mi.name != "MouthInside":
				(mi as MeshInstance3D).set_surface_override_material(0, mat)
	return f


## In front of the lips, `reach` times the mouth's own size away; `level` = at the height of the lips, as someone facing him sees it.
func _face(m: Ep2Mouth, reach: float, level: bool = false) -> void:
	var sk: Skeleton3D = m._sk
	var lip: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LipTop"))
	var size: float = lip.origin.distance_to((sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LipLeft"))).origin)
	var out: Vector3 = lip.basis.z.normalized()
	if level:
		out = Vector3(out.x, 0.08, out.z).normalized()
	_cam.global_position = lip.origin + out * clampf(size * reach, 0.3, 2.6)
	_cam.look_at(lip.origin + Vector3.UP * size * 0.3)


func _stills(out: String, only: PackedStringArray) -> void:
	get_window().size = Vector2i(CELL, CELL)
	var models: Array = []
	for speaker in Ep2Mouth.CAST:
		for model in Ep2Mouth.CAST[speaker]:
			if not model in models and (only.is_empty() or model in only):
				models.append(model)
	for model in models:
		var who: Node3D = _person(model)
		var m: Ep2Mouth = Ep2Mouth.of(who)
		if m == null:
			print("NO MOUTH ", model)
			who.free()
			continue
		var strip := Image.create(CELL * POSES.size(), CELL, false, Image.FORMAT_RGB8)
		m._begin("vo_sheriff_1", null, null)
		m.set_process(false)
		for i in POSES.size():
			m.opened = POSES[i].x
			m.shape = POSES[i].y
			for k in 4:
				_face(m, 13.0)
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im: Image = get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			strip.blit_rect(im, Rect2i(0, 0, CELL, CELL), Vector2i(CELL * i, 0))
		strip.save_png(out.path_join(model + ".png"))
		who.free()
	print("SHOTS ", models.size())


func _film(cues: String) -> void:
	for cue in cues.split(","):
		var parts: PackedStringArray = cue.split(":")
		var who: Node3D = _person(parts[0])
		if who is Ep2TownFolk:
			(who as Ep2TownFolk).hold_clip("Idle")
		var m: Ep2Mouth = Ep2Mouth.of(who)
		for i in 12:
			_face(m, 26.0, true)
			await get_tree().process_frame
		var take: AudioStream = Ep2TownVoiceBank.stream(parts[1])
		if take == null:
			take = load("res://src/assets/sounds/voice/%s.mp3" % parts[1])
		get_node("/root/AudioManager").play_voice(parts[1], take)
		var t: float = 0.0
		while t < take.get_length() + 0.35:
			var was: Transform3D = _cam.global_transform
			_face(m, 26.0, true)
			_cam.global_transform = was.interpolate_with(_cam.global_transform, 0.05)
			await get_tree().process_frame
			t += get_process_delta_time()
		who.free()


func _town(out: String) -> void:
	get_window().size = Vector2i(1280, 720)
	for n in get_children():
		if n is WorldEnvironment or n is DirectionalLight3D:
			n.free()
	var town: GoldTownChamber = (load("res://src/episode2/chamber/gold_town.tscn") as PackedScene).instantiate()
	add_child(town)
	town.setup(0, [], 0)
	for i in 60:
		await get_tree().process_frame
	town.set_physics_process(false)
	_cam.fov = 50.0
	for cue in [["sheriff_walk", "vo_sheriff_1"], ["minister_mike_dean", "town_cert1_1"], ["dude_stable_owner", "dude_ranch_01"], ["bartender", "town_drinks_00"]]:
		var m: Ep2Mouth = null
		for k in Ep2Mouth._all:
			if k.who == cue[0]:
				m = k
		if m == null:
			print("NOT IN TOWN ", cue[0])
			continue
		var sk: Skeleton3D = m._sk
		_cam.make_current()
		for shot in 2:
			var lip: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LipTop"))
			var ahead := Vector3(lip.basis.z.x, 0.0, lip.basis.z.z).normalized()
			_cam.global_position = lip.origin + ahead * 1.25 + Vector3.UP * 0.05
			_cam.look_at(lip.origin)
			if shot == 1:
				get_node("/root/AudioManager").play_voice(cue[1], Ep2TownVoiceBank.stream(cue[1]))
				for i in 400:
					await get_tree().process_frame
					if m.opened > 0.6:
						break
				print("TOWN ", cue[0], " says ", m.line, " open ", snappedf(m.opened, 0.01))
			else:
				for i in 6:
					await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(out.path_join("town_%s_%d.png" % [cue[0], shot]))


## The Sheriff's law lines in the street: seen from across it, then close.
func _law(which: String) -> void:
	for n in get_children():
		if n is WorldEnvironment or n is DirectionalLight3D:
			n.free()
	var town: GoldTownChamber = (load("res://src/episode2/chamber/gold_town.tscn") as PackedScene).instantiate()
	add_child(town)
	town.setup(0, [], 0)
	town.set_physics_process(false)
	for layer in town.find_children("*", "CanvasLayer", true, false):
		layer.hide()
	var lines := {"train": Ep2TownLaw.TRAIN_LINE, "cow": Ep2TownLaw.COW_LINE, "backshot": Ep2TownLaw.BACKSHOT_LINE, "patched": Ep2TownLaw.PATCHED_LINE}
	var sheriff: Ep2TownFolk = town.get_sheriff()
	var stand: Vector3 = Ep2GoldTown.door_world("Bldg_Certificates", 3.2)
	var eye: Vector3 = stand + Vector3(1.2, 0.0, 0.0) + (Ep2GoldTown.door_world("Bldg_Certificates", 9.5) - stand)
	town._player_pos = eye
	sheriff.place(stand)
	sheriff.face_point(eye)
	_cam.fov = 45.0
	_cam.make_current()
	var m: Ep2Mouth = Ep2Mouth.of(sheriff)
	for i in 40:
		town._tick_people(1.0 / 24.0)
		_cam.look_at_from_position(eye + Vector3.UP * 1.55, stand + Vector3.UP * 1.3)
		await get_tree().process_frame
	for key in which.split(","):
		town._caption_line("SHERIFF", lines[key])
		var take: AudioStream = Ep2TownVoiceBank.stream(Ep2TownVoiceBank.id_for("sheriff", lines[key]))
		var t: float = 0.0
		var widest: float = 0.0
		var others: int = 0
		while t < take.get_length() + 0.5:
			var delta: float = get_process_delta_time()
			town._tick_people(delta)
			var sk: Skeleton3D = m._sk
			var lip: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("LipTop"))
			var ahead := Vector3(lip.basis.z.x, 0.0, lip.basis.z.z).normalized()
			var near: float = smoothstep(1.2, 2.6, t)
			var from: Vector3 = (eye + Vector3.UP * 1.55).lerp(lip.origin + ahead * 1.15 + Vector3.UP * 0.04, near)
			var at: Transform3D = Transform3D(Basis.IDENTITY, from).looking_at((stand + Vector3.UP * 1.3).lerp(lip.origin, near))
			_cam.global_transform = at if t < 1.2 else _cam.global_transform.interpolate_with(at, 0.25)
			widest = maxf(widest, m.opened)
			for k in Ep2Mouth._all:
				if k != m and k.is_talking():
					others += 1
			await get_tree().process_frame
			t += delta
		print("LAW %s: sheriff opens %.2f, other mouths moving %d frames, eye to him %.1f m" % [key, widest, others, eye.distance_to(stand)])
