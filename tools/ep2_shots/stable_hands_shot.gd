extends Node3D
## The stable yard alone (sun, sky, ground), so its people can be looked at in seconds instead of building the whole town.
##   xvfb-run -a -s "-screen 0 1280x720x24" <godot> --rendering-method gl_compatibility --resolution 960x540 --path . \
##     res://tools/ep2_shots/stable_hands_shot.tscn -- out=.farm/y mode=<probe|behind|mount|ride|hand|close|rider|town|trough|sale>
var yard: Ep2StableYard
var cam: Camera3D
var out := ".farm/y"
var mode := "behind"
const FAR := Vector3(8, 0, 1222)

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="): out = arg.substr(4)
		if arg.begins_with("mode="): mode = arg.substr(5)
	DirAccess.make_dir_recursive_absolute(out)
	if mode == "town":
		_mode_town()
		return
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 60, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.95, 0.88, 0.8)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(160, 160)
	ground.mesh = plane
	ground.position = Vector3(-16, 0, 1222)
	ground.material_override = Ep2GoldTown._tex_mat("tex_desert.jpg", Color(1, 0.95, 0.88), 0.25)
	add_child(ground)
	yard = Ep2StableYard.build(self, [], [])
	cam = Camera3D.new()
	cam.fov = 55
	add_child(cam)
	cam.current = true
	call("_mode_" + mode)

func _run(seconds: float, player: Vector3 = FAR, dt: float = 1.0 / 30.0) -> void:
	for i in int(round(seconds / dt)): yard.step(dt, player)

func _shot(label: String, from: Vector3, to: Vector3, fov: float = 55.0) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, to)
	for i in 2: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, mode, label], 0.88)

func _mode_behind() -> void:
	_run(0.5)
	await _shot("road", Vector3(-1, 1.7, 1221), Vector3(-16, 2.5, 1222), 75)
	await _shot("back", Vector3(-29, 1.7, 1212), Vector3(-19, 2.5, 1222), 75)
	await _shot("side", Vector3(-18, 1.7, 1207), Vector3(-19, 2.5, 1222), 75)
	await _shot("top", Vector3(-20, 34, 1221), Vector3(-20.1, 0, 1222), 60)
	get_tree().quit()

func _mode_probe() -> void:
	for folk in yard.actors:
		var rig := Ep2ContactRig.of(folk)
		folk.place(Vector3(0, 0, 0)); folk.rotation.y = 0; folk.facing = 0
		var ap: AnimationPlayer = folk.anim_player()
		folk.hold_clip("idle"); folk.clip_blend = 0; folk.play_clip("walk"); folk.play_clip("idle"); ap.advance(1.0)
		rig.begin()
		print(folk.name, " unit ", rig.unit, " sole ", folk._sole_height())
		for b in ["Hips", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightFoot", "RightToeBase", "LeftArm", "LeftForeArm", "LeftHand", "LeftHandMiddle1", "RightHand", "Spine2", "Neck", "Head"]:
			print("   ", b, " ", rig.at(b))
		print("   thigh ", rig.at("LeftUpLeg").distance_to(rig.at("LeftLeg")), " shin ", rig.at("LeftLeg").distance_to(rig.at("LeftFoot")), " uarm ", rig.at("LeftArm").distance_to(rig.at("LeftForeArm")), " farm ", rig.at("LeftForeArm").distance_to(rig.at("LeftHand")), " palmL ", rig.palm_normal("Left"), " palmR ", rig.palm_normal("Right"))
		folk.play_clip("walk"); ap.speed_scale = 1.0
		ap.advance(0.0)
		var clip: String = ap.current_animation
		var L: float = ap.get_animation(clip).length
		var vs: Array = []
		var was: Dictionary = {}
		for i in 121:
			ap.seek(L * float(i) / 120.0, true); rig.begin()
			var low: String = "Left" if rig.at("LeftToeBase").y + rig.at("LeftFoot").y < rig.at("RightToeBase").y + rig.at("RightFoot").y else "Right"
			var p: Vector3 = rig.at(low + "Foot")
			if was.has("s") and was.s == low: vs.append(-(p.z - was.p.z) / (L / 120.0))
			was = {"s": low, "p": p}
		vs.sort()
		var sum := 0.0
		for v in vs: sum += v
		print("   walk len ", L, " stance speed mean ", sum / vs.size(), " median ", vs[vs.size() / 2])
	var horse: Node3D = yard.horses[0]
	var sk: Skeleton3D = horse.find_children("*", "Skeleton3D", true, false)[0]
	var rel: Transform3D = horse.global_transform.affine_inverse() * sk.global_transform
	print("horse rel ", rel)
	for i in sk.get_bone_count(): print("  ", sk.get_bone_name(i), " ", (rel * sk.get_bone_global_rest(i)).origin)
	var hap: AnimationPlayer = yard._horse_anims[0]
	hap.play("horse_walk"); hap.speed_scale = 1
	var HL: float = hap.current_animation_length
	for foot in range(sk.get_bone_count()):
		var n: String = sk.get_bone_name(foot)
		if (rel * sk.get_bone_global_rest(foot)).origin.y > 0.16: continue
		var vs: Array = []
		var prev := Vector3.INF
		for i in 121:
			hap.seek(HL * i / 120.0, true)
			var p: Vector3 = (rel * sk.get_bone_global_pose(foot)).origin
			if prev != Vector3.INF and p.x < prev.x: vs.append((prev.x - p.x) / (HL / 120.0))
			prev = p
		vs.sort()
		print("  hoof ", n, " len ", HL, " backward frames ", vs.size(), " median ", vs[vs.size() / 2])
	get_tree().quit()

## Dude tightens the cinch, mounts, rides and gets down, from the side he mounts on and from behind.
func _mode_mount() -> void:
	yard.hand.step(0.0, FAR, false, false)
	yard.actors[0].place(yard.rider.stand() + Vector3(0.1, 0, 0.3))
	yard._ride_next = 0.0
	yard._begin_mount()
	var h: Vector3 = Ep2StableYard.HORSES[0][0]
	var clock := 0.0
	var last := -9.0
	for want in [-2.2, -1.65, -1.25, -0.8, 0.0, 0.5, 0.8, 1.1, 1.35, 1.7, 1.95, 2.2, 2.45, 2.7, 2.95, 3.29]:
		while yard._ride_mount_t < want - 0.001 and yard._ride_state == "mount": yard.step(1.0 / 60.0, FAR)
		await _shot("a%05.2f" % (want + 3.0), h + Vector3(1.4, 1.75, 2.9), h + Vector3(0.1, 1.15, 0.2), 48)
		await _shot("b%05.2f" % (want + 3.0), h + Vector3(3.3, 1.75, 0.9), h + Vector3(0.0, 1.2, 0.2), 48)
	get_tree().quit()

func _mode_ride() -> void:
	yard.actors[0].place(yard.rider.stand())
	yard._begin_mount()
	while yard._ride_state == "mount": yard.step(1.0 / 30.0, FAR)
	var i := 0
	var t := 0.0
	while yard._ride_state == "ride" and t < 90.0:
		if i % 105 == 30:
			var h: Vector3 = yard.horses[0].position
			var b := Basis(Vector3.UP, yard.horses[0].rotation.y)
			await _shot("%02d" % int(i / 105), h + b * Vector3(2.6 if i % 210 < 105 else 0.2, 1.7, -2.6), h + Vector3(0, 1.45, 0), 50)
		yard.step(1.0 / 30.0, FAR)
		i += 1
		t += 1.0 / 30.0
	print("ride seconds ", t, " distance ", yard._ride_distance, " state ", yard._ride_state)
	get_tree().quit()

## The helper: `lift` / `set` / `carry` / `brush` close up.
func _mode_hand() -> void:
	yard._ride_next = 9999.0
	yard.hand.round_no = 1
	var folk: Ep2TownFolk = yard.actors[1]
	var done: Dictionary = {}
	var t := 0.0
	while t < 170.0:
		yard.step(1.0 / 30.0, FAR)
		t += 1.0 / 30.0
		var h: Ep2StableHand = yard.hand
		var key := ""
		if h.task in ["lift", "set"]: key = "%s_%s_%.1f" % [h.task, h.goal["place"], snappedf(h.clock, 0.55)]
		elif h.task == "walk" and h.carrying and h.clock == 0.0 and folk.is_walking() and h._to_go() > 1.0: key = "walk_carry_%d" % (int(t * 1.5) % 3)
		elif h.task == "brush": key = "brush_%d_%d_%04.1f" % [h.goal["horse"], h.goal["side"], snappedf(h.clock, 1.7)]
		if key == "" or done.has(key) or done.size() > 60: continue
		done[key] = true
		var b := Basis(Vector3.UP, folk.rotation.y)
		await _shot("%02d_%s" % [done.size(), key], folk.position + b * Vector3(2.0, 1.5, 0.35 if h.task != "brush" else -1.4), folk.position + b * Vector3(0, 0.9, 0.35), 52)
	print("hand: stack ", yard.hand.stack, " store ", yard.hand.store, " manger ", yard.hand.manger, " strokes ", yard.brush_strokes, " bales ", yard.hay_bales_moved)
	get_tree().quit()

## Hands, feet and brush from close by.
func _mode_close() -> void:
	yard.actors[0].place(yard.rider.stand())
	yard._begin_mount()
	for want in [-1.25, 0.6, 1.2, 2.0, 2.75, 3.29]:
		while yard._ride_mount_t < want - 0.001 and yard._ride_state == "mount": yard.step(1.0 / 60.0, FAR)
		var o: Transform3D = yard.rider.frame.on("spine")
		await _shot("m%05.2f_hands" % (want + 3.0), o * Vector3(-0.9, 2.15, -1.1), o * Vector3(-0.15, 1.6, -0.1), 45)
		await _shot("m%05.2f_foot" % (want + 3.0), o * Vector3(0.5, 1.1, -1.3), o * Vector3(-0.15, 0.95, -0.3), 45)
	while yard._ride_distance < 6.0: yard.step(1.0 / 60.0, FAR)
	var o: Transform3D = yard.rider.frame.on("spine")
	await _shot("r_left", o * Vector3(0.6, 1.5, -1.6), o * Vector3(0.0, 1.4, -0.1), 60)
	await _shot("r_right", o * Vector3(0.6, 1.5, 1.7), o * Vector3(0.0, 1.4, 0.1), 60)
	await _shot("r_front", o * Vector3(2.6, 2.1, -0.3), o * Vector3(0.0, 1.6, 0.05), 45)
	await _shot("r_back", o * Vector3(-2.6, 2.1, 0.4), o * Vector3(0.0, 1.5, 0.05), 45)
	yard.hand._go({"do": "brush", "horse": 2, "side": -1.0, "both": true})
	yard.actors[1].place(yard.hand.post(yard.hand.goal)[0])
	for side in 2:
		while yard.hand.task != "brush": yard.step(1.0 / 60.0, FAR)
		for want in [0.7, 1.3, 1.9, 5.6, 8.0]:
			while yard.hand.clock < want: yard.step(1.0 / 60.0, FAR)
			var b := yard.actors[1].basis.orthonormalized()
			var at: Vector3 = yard.actors[1].position
			await _shot("b%d_%.1f_side" % [side, want], at + b * Vector3(-1.3, 1.5, 0.15), at + b * Vector3(0, 1.15, 0.35), 50)
			await _shot("b%d_%.1f_other" % [side, want], at + b * Vector3(1.3, 1.6, 0.0), at + b * Vector3(0, 1.15, 0.35), 50)
		while yard.hand.task == "brush": yard.step(1.0 / 60.0, FAR)
	get_tree().quit()

## Numbers for the rider's hands and feet, in the horse's rest space.
func _mode_rider() -> void:
	yard.actors[0].place(yard.rider.stand())
	yard._begin_mount()
	var r: Ep2DudeRider = yard.rider
	for want in [0.6, 1.2, 2.0, 3.29, 9.0]:
		while yard._ride_mount_t < want - 0.001 and yard._ride_state == "mount": yard.step(1.0 / 60.0, FAR)
		if want > 5.0:
			while yard._ride_distance < 6.0: yard.step(1.0 / 60.0, FAR)
		r.rig.begin()
		var inv: Transform3D = r.frame.on("spine").affine_inverse()
		print("clock ", want, " hips ", (inv * r.rig.at("Hips")).snapped(Vector3.ONE * 0.001))
		for side in ["Left", "Right"]:
			var p: Array = []
			for b in ["UpLeg", "Leg", "Foot", "ToeBase", "Hand", "HandMiddle1", "HandMiddle3", "HandMiddle4"]: p.append([b, (inv * r.rig.at(side + b)).snapped(Vector3.ONE * 0.001)] if r.rig._b.has(side + b) else [b, "none"])
			print("  ", side, " ", p, " palm ", (inv.basis * r.rig.palm_normal(side)).snapped(Vector3.ONE * 0.01))
	get_tree().quit()

## The same people in the real town, under its own sun and sky.
func _mode_town() -> void:
	var c: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	await get_tree().process_frame
	for layer in c.find_children("*", "CanvasLayer", true, false): (layer as CanvasLayer).visible = false
	yard = c._stable_yard
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	c.get_camera().current = false
	_run(0.3)
	cam.current = true
	await _shot("00_road", Vector3(-1, 1.7, 1221), Vector3(-16, 3.0, 1222), 62)
	await _shot("01_shelter", Vector3(-22.6, 1.7, 1211.5), Vector3(-29, 3.2, 1222), 72)
	await _shot("02_shelter_front", Vector3(-24.3, 1.6, 1229.5), Vector3(-29, 3.3, 1221.5), 78)
	var dude: Ep2TownFolk = yard.actors[0]
	var b := dude.basis.orthonormalized()
	await _shot("03_face", dude.position + b * Vector3(0.12, 1.62, 1.0), dude.position + Vector3(0, 1.58, 0), 40)
	dude.place(yard.rider.stand())
	yard._begin_mount()
	var h: Vector3 = Ep2StableYard.HORSES[0][0]
	for want in [-1.25, 0.8, 1.7, 2.3, 2.8, 3.29]:
		while yard._ride_mount_t < want - 0.001 and yard._ride_state == "mount": _run(1.0 / 60.0, FAR, 1.0 / 60.0)
		await _shot("04_mount%.2f" % (want + 3.0), h + Vector3(2.0, 1.75, 2.6), h + Vector3(0.1, 1.2, 0.2), 46)
	for stop in [3.0, 9.0, 16.0, 24.0]:
		while yard._ride_distance < stop and yard._ride_state in ["mount", "ride"]: _run(1.0 / 30.0)
		var o: Transform3D = yard.horses[0].transform
		await _shot("05_ride%04.1f" % stop, o * Vector3(2.4, 1.6, -2.4), o * Vector3(0.1, 1.4, 0), 50)
	var hand: Ep2StableHand = yard.hand
	hand._go({"do": "brush", "horse": 6, "side": -1.0, "both": true})
	yard.actors[1].place(hand.post(hand.goal)[0])
	for want in [1.3, 1.8, 6.4, 12.0]:
		while hand.task != "brush" or hand.clock < want: _run(1.0 / 60.0, FAR, 1.0 / 60.0)
		var p: Transform3D = yard.actors[1].transform
		await _shot("06_brush%04.1f" % want, p * Vector3(-1.9, 1.5, -0.5), p * Vector3(0, 1.1, 0.35), 52)
	hand._go({"do": "lift", "place": "stack", "slot": hand.stack - 1, "then": "manger", "into": 1})
	yard.actors[1].place(hand.post(hand.goal)[0])
	for want in [0.9, 1.6, 2.5]:
		while hand.task != "lift" or hand.clock < want: _run(1.0 / 60.0, FAR, 1.0 / 60.0)
		var p: Transform3D = yard.actors[1].transform
		await _shot("07_lift%.1f" % want, p * Vector3(2.0, 1.4, 0.6), p * Vector3(0, 0.9, 0.35), 52)
	while hand.task == "lift": _run(1.0 / 30.0)
	_run(3.0)
	var q: Transform3D = yard.actors[1].transform
	await _shot("08_carry", q * Vector3(1.6, 1.5, 1.7), q * Vector3(0, 1.0, 0.2), 52)
	for want in [1.5, 2.6]:
		while hand.task != "set" or hand.clock < want: _run(1.0 / 60.0, FAR, 1.0 / 60.0)
		q = yard.actors[1].transform
		await _shot("09_set%.1f" % want, q * Vector3(2.0, 1.5, 0.4), q * Vector3(0, 0.9, 0.4), 52)
	get_tree().quit()

## The two horses at the water trough: heads up, then each one's turn, from both sides, close and from above.
func _mode_trough() -> void:
	var t: Vector3 = Ep2StableYard.TROUGH_POS
	yard._drink_next = 9999.0
	_run(0.5)
	await _shot("up", t + Vector3(4.0, 1.9, -4.2), t + Vector3(0, 0.9, -0.3), 50)
	for n in 2:
		yard._drink_next = 0.0
		_run(1.0)
		var who: int = yard._drink_horse
		await _shot("half%d" % who, t + Vector3(2.6, 1.7, -4.2), t + Vector3(0, 0.9, -0.3), 45)
		_run(3.0)
		await _shot("drink%d" % who, t + Vector3(2.6, 1.7, -4.2), t + Vector3(0, 0.9, -0.3), 45)
		await _shot("close%d" % who, t + Vector3(0.2, 1.8, -2.8), t + Vector3(0, 0.7, -0.4), 45)
		await _shot("over%d" % who, t + Vector3(0.05, 5.0, 0), t, 50)
		_run(7.0)
	get_tree().quit()


## The sale of the saddle: from Lil Blunt's eye (e_) and from beside (s_): Dude fetches it, holds it out, hands it over, it goes on the horse.
func _mode_sale() -> void:
	var side := Camera3D.new()
	side.fov = 48
	add_child(side)
	yard._ride_next = 9999.0
	yard.set_referred(true)
	yard._greeted = true
	var me := Vector3(-11.2, 0, 1221.6)
	_sale_eye(me, yard.actors[0].position + Vector3.UP * 1.3)
	yard.try_talk(me, 9.0)
	var t := 0.0
	var seen: Dictionary = {}
	while t < 60.0 and seen.size() < 7:
		var d: Vector3 = yard.actors[0].position
		_sale_eye(me, d + Vector3.UP * 1.2)
		yard.sale.step_his(1.0 / 30.0)
		yard.step(1.0 / 30.0, me)
		t += 1.0 / 30.0
		var s: Ep2SaddleSale = yard.sale
		var tag := ""
		if s.lift > 0.5 and s.lift < 0.65: tag = "1_grasp"
		elif s.lift >= 1.5 and s.offer == 0.0 and yard.actors[0].is_walking(): tag = "2_carry"
		elif s.offer >= 1.0 and s.take < 0.0: tag = "3_offer"
		elif s.take > 0.3 and s.owner_now == "dude": tag = "4_take"
		elif s.owner_now == "blunt" and s.take < 0.7: tag = "5_settle"
		elif s.owner_now == "blunt" and s.take > 0.9: tag = "6_carried"
		if tag != "" and not seen.has(tag):
			seen[tag] = t
			print(tag, " %.2f line %s" % [t, yard._conv_current.get("id", "")])
			await _sale_pair(side, tag, d + Vector3(1.6, 1.7, -2.6), (d + me) * 0.5 + Vector3.UP * 1.1 if s.offer > 0.0 else d + Vector3.UP * 1.1)
		if tag == "6_carried": break
	var horse: Node3D = yard.horses[3]
	me = horse.transform * Vector3(0.5, 0.0, -1.3)
	_sale_eye(me, horse.position + Vector3.UP * 1.3)
	for i in 3: yard.step(1.0 / 30.0, me)
	yard.sale.lay()
	yard.sale.throw_on(horse)
	me = yard.sale.stand_by(horse)
	for want in [0.3, 0.65, 0.9, 1.2, 1.5, 1.85, 2.6]:
		while yard.sale.throw_t < want:
			_sale_eye(me, horse.position + Vector3.UP * 1.25)
			yard.sale.step_his(1.0 / 30.0)
			yard.step(1.0 / 30.0, me, true)
		for ap in yard._horse_anims: ap.advance(0.01)
		await _sale_pair(side, "7_throw%.2f" % want, me + horse.basis.x * 2.4 - horse.basis.z * 1.2 + Vector3.UP * 1.8, horse.position + Vector3.UP * 1.2)
	get_tree().quit()


func _sale_eye(me: Vector3, to: Vector3) -> void:
	cam.fov = 78
	cam.look_at_from_position(me + Vector3.UP * 1.55, to)


func _sale_pair(side: Camera3D, tag: String, from: Vector3, to: Vector3) -> void:
	for view in ["e", "s"]:
		yard.sale.set_process(view == "e")
		if view == "s":
			side.look_at_from_position(from, to)
			side.current = true
		for i in 3: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, tag, view], 0.88)
	yard.sale.set_process(true)
	cam.current = true
