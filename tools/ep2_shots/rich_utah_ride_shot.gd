extends "res://tests/ep2_rich_utah_ride_test.gd"
## Pictures of Rich and Utah's ride on a real renderer: `-- only=coats|come|ride|fall out=<folder>`. Saves jpg files.
## Run under xvfb with --fixed-fps 30.
var out: String = "res://.farm/rich_utah/"
var cam: Camera3D


func _ready() -> void:
	var only: String = "coats"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="): only = a.trim_prefix("only=")
		if a.begins_with("out="): out = a.trim_prefix("out=").path_join("")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	match only:
		"coats": await _coats()
		"come": await _come()
		"ride": await _pictures_of_the_ride(false)
		"fall": await _pictures_of_the_ride(true)
	get_tree().quit()


func _snap(label: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + label + ".jpg", 0.92)
	print("SHOT ", label)
	RenderingServer.render_loop_enabled = false


func _look_from(eye: Vector3, at: Vector3, fov: float, label: String) -> void:
	if cam == null:
		cam = Camera3D.new()
		cam.far = 900.0
		add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(house.to_global(eye), house.to_global(at))
	cam.make_current()
	await _snap(label)
	road._camera.make_current()


## All six coats side by side on the road by the rail in the same light, then the two new ones close.
func _coats() -> void:
	await _stage(false)
	road._hud.visible = false
	house.aftermath.getaway.carriages.map(func(c) -> void: c.rig.visible = false)
	road._horse.visible = false
	for who in road.partners().men: road.partners().men[who].pair.visible = false
	var i: int = 0
	for coat in ["brown", "white", "black", "palomino", "raven", "fawn"]:
		var h := Node3D.new()
		house.add_child(h)
		var m := (load(LogansLakeChamber.HORSE_MODEL) as PackedScene).instantiate() as Node3D
		h.add_child(m)
		m.rotation.y = -PI * 0.5
		Ep2HorseCoat.apply(h, coat)
		h.position = Vector3(-1.6 if i < 3 else 1.9, 0, -26.0 - (i % 3) * 3.0)
		h.rotation.y = PI * 0.5
		(m.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer).play("horse_stand")
		await get_tree().process_frame
		for other in house.get_children(): if other.has_meta("coat_shot"): other.visible = false
		h.set_meta("coat_shot", true)
		h.position = Vector3(0, 0, -30.0)
		await _look_from(Vector3(0.1, 1.5, -25.6), Vector3(0.0, 1.05, -30.0), 42.0, "coat_%s_side" % coat)
		if i >= 4:
			await _look_from(Vector3(2.5, 1.55, -29.0), Vector3(1.0, 1.55, -30.0), 42.0, "coat_%s_face" % coat)
			await _look_from(Vector3(3.0, 1.7, -30.0), Vector3(1.0, 1.55, -30.0), 36.0, "coat_%s_front" % coat)
			await _look_from(Vector3(0.9, 0.45, -28.6), Vector3(0.15, 0.10, -30.0), 40.0, "coat_%s_hooves" % coat)
		i += 1


## What he sees as he leaves by the front door, and the talk by the rail.
func _come() -> void:
	_film_over()
	var way: Array = WAYS.front.duplicate()
	var t: float = 0.0
	var next: float = 3.6
	var lines: int = -1
	while t < 60.0 and not road._can_remount():
		_go(way)
		if way.is_empty() or road.partners().part == 2:
			var at: Vector3 = house.to_global(road.partners().men.rich.pair.position.lerp(road.partners().men.utah.pair.position, 0.5)) - road._player_pos
			road._look_yaw = lerp_angle(road._look_yaw, atan2(at.x, at.z), 0.2)
		road.step(DT)
		t += DT
		if int(t * 30) % 6 == 0: await get_tree().process_frame
		if t >= next and lines < 0:
			next += 1.3
			await _snap("come_%04.1f" % t)
		if road.partners()._line != lines:
			lines = road.partners()._line
			for i in 20: road.step(DT)
			t += 20 * DT
			await get_tree().process_frame
			await _snap("talk_%d" % lines)
	await _look_from(Vector3(-4.6, 1.7, -14.0), Vector3(0.4, 1.5, -20.6), 50.0, "talk_wide")


## His view of the ride and a look at the partners from the side; with `shooting` he drops the riders he can see.
func _pictures_of_the_ride(shooting: bool) -> void:
	_mount_up()
	var gang = road._elite
	var two: Node3D = gang.partners
	var ended: Array = [false]
	road.chamber_cleared.connect(func(_r: Dictionary) -> void: ended[0] = true, CONNECT_ONE_SHOT)
	var t: float = 0.0
	var frame: int = 0
	var watch: int = 0
	while not ended[0] and t < 60.0:
		road.step(DT)
		t += DT
		frame += 1
		if frame % 6 == 0: await get_tree().process_frame
		if shooting and watch == 0 and t > 9.0 and gang.down.size() < 3:
			for m in gang.marks():
				var at: Vector3 = house.to_global(m.at) + Vector3.UP * 0.4
				var l: Vector3 = road._camera.to_local(at)
				if l.z < -4.0 and l.z > -16.0 and absf(l.x) < -l.z * 0.7 and not String(m.name).begins_with("Wagon"):
					road._camera.look_at(at)
					road._on_player_shot()
					if not gang._falling.is_empty(): watch = 30
					break
		if watch > 0:
			watch -= 1
			if watch % 6 == 0 and not gang._falling.is_empty():
				var f: Dictionary = gang._falling[-1][2]
				var at: Vector3 = f.hips
				var him: Vector3 = road.to_house(road._player_pos)
				await _look_from(him + Vector3(0, 2.2, 0), at, 50.0, "fall%d_%02d" % [gang.down.size(), 30 - watch])
		elif not shooting and (frame % 30 == 0 and t > 5.0):
			await _snap("ride_%04.1f" % t)
			if frame % 120 == 0 or t > 19.0 and t < 20.0: await _count(t)
			if frame % 90 == 0:
				var him: Vector3 = road.to_house(road._player_pos) * Vector3(1, 0, 1)
				var on: Vector3 = gang._point(gang.along(him).x + 12.0, 1.0)
				await _look_from(on + Vector3(0, 3.4, 0), him + Vector3(0, 1.2, 0), 62.0, "back_%04.1f" % t)
				for who in two.men:
					var p: Transform3D = two.men[who].pair.transform
					await _look_from(p * Vector3(-3.4 if who == "rich" else 3.4, 1.9, 2.6), p * Vector3(0, 1.45, 0.2), 48.0, "close_%s_%04.1f" % [who, t])
	if not shooting:
		await _snap("train_end")
		var him: Vector3 = road.to_house(road._player_pos) * Vector3(1, 0, 1)
		await _look_from(him + Vector3(-9.0, 3.2, 9.0), him + Vector3(-1.5, 1.2, 0.0), 62.0, "train_wide")


func _count(t: float) -> void:
	var men: Array = road.partners().men.values().map(func(m: Dictionary) -> Node3D: return m.pair)
	var was: Array = []
	for on in [true, false]:
		for m in men: m.visible = on
		RenderingServer.render_loop_enabled = true
		for i in 2: await RenderingServer.frame_post_draw
		was.append([int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
	RenderingServer.render_loop_enabled = false
	for m in men: m.visible = true
	print("COST %.1f s: draws %d (%d without the two), triangles %d (%d)" % [t, was[0][0], was[1][0], was[0][1], was[1][1]])
