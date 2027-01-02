extends Node
## Struck bodies, trees and panes, and men in the saddle, in the real renderer, stepped by a fixed clock. Nothing is drawn between pictures.
##   godot --fixed-fps 60 ... res://tools/ep2_shots/struck_bodies_shot.tscn -- out=<dir> part=<rider|horse|men|bear|tree|window>
const DT := 1.0 / 60.0
var vp: SubViewport
var cam: Camera3D
var out: String = ""
var room: Node3D
var n: int = 0


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	var part: String = "rider"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("part="):
			part = a.substr(5)
	DirAccess.make_dir_recursive_absolute(out)
	vp = SubViewport.new()
	vp.size = Vector2i(960, 540)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	cam = Camera3D.new()
	cam.far = 900.0
	vp.add_child(cam)
	await call("_" + part)
	print("STRUCK_SHOT done ", part, " ", n)
	get_tree().quit()


func _sim(seconds: float) -> void:
	for i in maxi(1, roundi(seconds / DT)):
		if room.has_method("step"):
			room.call("step", DT)
		for p in room.find_children("*", "AnimationPlayer", true, false):
			var ap: AnimationPlayer = p
			ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			ap.advance(DT)
		for pain in room.find_children("HorsePain", "", true, false):
			pain.set_process(false)
			pain.step(DT)
		for layer in room.find_children("ImpactPose", "", true, false):
			layer.set_process(false)
			layer.step(DT)
			layer.active = layer.is_moving()


func _snap(label: String, eye: Vector3, at: Vector3, fov: float = 45.0) -> void:
	for layer in room.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false
	cam.current = true
	cam.fov = fov
	cam.look_at_from_position(eye, at, Vector3.UP)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_jpg(out.path_join("%02d_%s.jpg" % [n, label]), 0.9)
	RenderingServer.render_loop_enabled = false
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	n += 1


## What flew has landed: only the marks are left.
func _settle() -> void:
	for n in room.find_children("*", "CPUParticles3D", true, false):
		if str(n.name).begins_with("Splinters") or str(n.name).begins_with("ImpactPuff") or str(n.name).begins_with("GlassBurst") or n.get_parent().name.begins_with("BloodSpurt"):
			n.visible = false


func _trail() -> LakeTrailChamber:
	GameManager.ep2_stampede_done = true
	var c: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate()
	vp.add_child(c)
	c.set_physics_process(false)
	c.setup(0, [], 0)
	c.debug_invulnerable = true
	room = c
	return c


func _rider_out(c: LakeTrailChamber) -> Dictionary:
	for x in c._bandits:
		if bool(x["rider"]):
			for o in c._bandits:
				if not is_same(o, x):
					(o["root"] as Node3D).visible = false
			c._place_at_distance(float(x["spec"]["start"]) + 1.0)
			c.set_move_input(Vector2(0, -1))
			_sim(5.0)
			return x
	return {}


func _rider() -> void:
	var c: LakeTrailChamber = _trail()
	var b: Dictionary = _rider_out(c)
	var root: Node3D = b["root"]
	for k in 3:
		_sim(0.13)
		await _snap("gallop_%d" % k, root.position + root.basis.x * 4.2 + Vector3(0, 1.5, 0), root.position + Vector3(0, 1.35, 0), 42.0)
	await _snap("front", root.position + root.basis.z * 4.6 + root.basis.x * 0.9 + Vector3(0, 1.7, 0), root.position + Vector3(0, 1.4, 0), 42.0)
	await _snap("behind", root.position - root.basis.z * 4.2 - root.basis.x * 1.4 + Vector3(0, 2.0, 0), root.position + Vector3(0, 1.3, 0), 42.0)
	for k in 240:
		_sim(DT)
		if str(b["state"]) == "telegraph" and float(b["tell"]) > 0.4:
			break
	await _snap("aims", root.position + root.basis.x * 3.6 + root.basis.z * 2.0 + Vector3(0, 1.8, 0), root.position + Vector3(0, 1.45, 0), 42.0)


func _horse() -> void:
	var c: LakeTrailChamber = _trail()
	var b: Dictionary = _rider_out(c)
	var horse: Node3D = b["horse"]
	var root: Node3D = b["root"]
	var flank: Vector3 = horse.to_global(Vector3(0.33, 1.05, 0.45))
	var dir: Vector3 = (-horse.global_basis.x - horse.global_basis.z * 0.2).normalized()
	c._hit_creature({"kind": "bandit_horse", "t": 4.0, "node": horse}, flank - dir * 4.0, dir)
	for s in [0.12, 0.2, 0.45]:
		_sim(s)
		await _snap("struck", root.position + root.basis.x * 4.2 + root.basis.z * 1.0 + Vector3(0, 1.5, 0), root.position + Vector3(0, 1.3, 0), 44.0)
	c._drop_bandit(c._bandits.find(b), true)
	_sim(3.2)
	for k in 3:
		_sim(0.2)
		await _snap("lame_%.1f" % float(b["pace"]), root.position + root.basis.x * 4.0 + Vector3(0, 1.3, 0), root.position + Vector3(0, 1.1, 0), 44.0)
	_sim(5.0)
	await _snap("stands", root.position + root.basis.x * 3.6 + root.basis.z * 1.2 + Vector3(0, 1.3, 0), root.position + Vector3(0, 1.0, 0), 44.0)


func _stage() -> Node3D:
	var s := Node3D.new()
	vp.add_child(s)
	room = s
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.7, 0)
	sun.light_energy = 1.3
	s.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.66, 0.68)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment.ambient_light_energy = 0.6
	s.add_child(env)
	return s


## Three men struck from the front, side and behind: the moment after, and how each falls. The last is struck with the pick.
func _men() -> void:
	var s: Node3D = _stage()
	var men: Array = []
	for i in 4:
		var f := Ep2TownFolk.new()
		s.add_child(f)
		f.setup(Ep2HammerLoadout.OUTLAW_MODEL, 1.82)
		f.place(Vector3(float(i) * 1.5, 0, 0))
		f.play_clip("Idle")
		men.append(f)
	_sim(0.3)
	var at := Vector3(2.25, 1.0, 0)
	await _snap("before", at + Vector3(0.6, 0.5, 5.4), at, 50.0)
	var blows: Array = [[Vector3(-0.17, 1.42, 0), Vector3(0, 0, -1), "round"], [Vector3(0, 1.25, 0), Vector3(1, 0, 0), "round"], [Vector3(0, 1.3, 0), Vector3(0, 0, 1), "heavy"],
		[Vector3(0.2, 1.4, 0), Vector3(-0.75, -0.3, -0.6), "axe"]]
	for i in 4:
		Ep2BloodFx.wound(s, men[i], men[i].position + blows[i][0], blows[i][1], 1.0, blows[i][2])
	_sim(0.1)
	await _snap("struck", at + Vector3(0.6, 0.5, 5.4), at, 50.0)
	_settle()
	await _snap("axe_wound", men[3].position + Vector3(0.3, 1.6, 1.5), men[3].position + Vector3(0.05, 1.35, 0), 40.0)
	_sim(0.8)
	await _snap("after", at + Vector3(0.6, 0.5, 5.4), at, 50.0)
	for i in 4:
		men[i].struck(blows[i][1])
		men[i].fall_dead()
	for k in 90:
		for m in men:
			m.step(DT)
		_sim(DT)
	await _snap("down", at + Vector3(0.6, 2.6, 5.4), at + Vector3(0, -0.9, 0), 55.0)


func _bear() -> void:
	var s: Node3D = _stage()
	var bears: Array = []
	for i in 3:
		var a: Ep2Actor = Ep2BearKit.make_bear(s, Vector3(float(i) * 2.2, 0, 0), 2.3)
		a.face_yaw(0.0)
		a.facing = 0.0
		bears.append(Ep2BearBrain.new(a, {"hp": 4, "routine": "watch"}, i))
	var step := func(t: float) -> void:
		for k in roundi(t / DT):
			for b in bears:
				b._cool = 9.0
				b.step(DT, Vector3(b.actor.position.x, 0, 30.0))
			_sim(DT)
	step.call(0.5)
	var at := Vector3(2.2, 1.2, 0)
	await _snap("before", at + Vector3(0.0, 0.6, 6.4), at, 50.0)
	var blows: Array = [[Vector3(-0.35, 1.55, 0), Vector3(0, 0, -1), "round"], [Vector3(0, 1.4, 0), Vector3(1, 0, -0.3).normalized(), "heavy"], [Vector3(0.25, 1.6, 0), Vector3(-0.8, -0.2, -0.55).normalized(), "axe"]]
	for i in 3:
		Ep2BloodFx.wound(s, bears[i].actor, bears[i].actor.position + blows[i][0], blows[i][1], 1.25, blows[i][2])
		bears[i].struck(blows[i][1], blows[i][2])
		bears[i].take_hit(Vector3(0, 0, 8.0), "player")
	for t in [0.1, 0.15, 0.3]:
		step.call(t)
		await _snap("struck", at + Vector3(0.0, 0.6, 6.4), at, 50.0)
	_settle()
	for i in 3:
		await _snap("wound_%d" % i, bears[i].actor.position + Vector3(-0.9 + 0.9 * i, 1.7, 2.6), bears[i].actor.position + Vector3(0, 1.35, 0), 48.0)


func _tree() -> void:
	var w: Node3D = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	vp.add_child(w)
	w.set_physics_process(false)
	w.setup(0, [], 0)
	room = w
	_sim(0.05)
	var best: Vector2 = Vector2.ZERO
	var near: float = 1e9
	for e in w._trees:
		var d: float = (e[0] as Vector2).distance_to(Vector2(4.0, 60.0))
		if float(e[1]) > 1.0 and d < near:
			near = d
			best = e[0]
	var eye := Vector3(best.x + 1.2, 1.7, best.y + 2.6)
	var hit := Vector3(best.x, 1.5, best.y)
	await _snap("before", eye, hit, 50.0)
	for off in [Vector3(-0.25, 0.25, 0), Vector3(0.2, 0.05, 0), Vector3(0.0, -0.45, 0)]:
		w._mark_floor(eye, (hit + off - eye).normalized(), 100.0)
	_sim(0.05)
	_settle()
	await _snap("rounds", eye, hit, 50.0)
	w._melee = true
	for k in 3:
		w._vm.pick_combo = k
		w._mark_floor(eye, (hit + Vector3(-0.15 + 0.2 * k, -0.1 + 0.15 * k, 0) - eye).normalized(), 100.0)
	await _snap("axe", eye, hit, 50.0)
	_settle()
	await _snap("close", eye.lerp(hit, 0.45), hit, 50.0)


func _window() -> void:
	var t: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	vp.add_child(t)
	t.set_physics_process(false)
	t.setup(0, [], 0)
	room = t
	t.step(DT)
	var law: Ep2TownLaw = t.get_town_law()
	var piece: String = "Bldg_A"
	for p in ["Bldg_Certificates", "Bldg_A", "Bldg_B", "Bldg_C", "Bldg_D", "Bldg_E", "Bldg_F"]:
		if law.window_count(p) >= 2:
			piece = p
			break
	var out_of: Vector3 = law.front_normal(piece)
	var along: Vector3 = Vector3.UP.cross(out_of)
	var a: Vector3 = law.window_target(piece, 0)
	var b: Vector3 = law.window_target(piece, 1)
	var mid: Vector3 = (a + b) * 0.5
	var back: float = clampf(a.distance_to(b) * 0.9, 2.2, 6.0)
	await _snap("before", mid + out_of * back, mid, 60.0)
	law.player_shot(a + out_of * 3.0, -out_of)
	law.player_shot(b + along * 0.16 + Vector3(0, 0.3, 0) + out_of * 3.0, -out_of)
	for k in 90:
		t.step(DT)
	_settle()
	await _snap("two_places", mid + out_of * back, mid, 60.0)
	await _snap("middle", a + out_of * 1.7, a, 50.0)
	await _snap("corner", b + out_of * 1.7, b, 50.0)
	law.player_shot(a + along * -0.2 - Vector3(0, 0.3, 0) + out_of * 3.0, -out_of)
	for k in 90:
		t.step(DT)
	_settle()
	await _snap("middle_twice", a + out_of * 1.7, a, 50.0)
	t._melee = true
	var wall: Vector3 = law.facade_target(piece)
	for k in 3:
		t._vm.pick_combo = k
		law.melee_swing(wall + along * (0.25 * k) + out_of * 1.2, -out_of, 3.0)
	t._melee = false
	law.player_shot(wall + Vector3(0, 0.35, 0) + out_of * 3.0, -out_of)
	t.step(DT)
	_settle()
	await _snap("timber", wall + along * 0.2 + out_of * 1.5, wall + along * 0.2, 50.0)


## A bear shot dead from behind, in the blow's own time.
func _bearfall() -> void:
	var s: Node3D = _stage()
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30, 30)
	floor_mesh.mesh = plane
	var earth := StandardMaterial3D.new()
	earth.albedo_color = Color(0.42, 0.36, 0.28)
	floor_mesh.material_override = earth
	s.add_child(floor_mesh)
	var a: Ep2Actor = Ep2BearKit.make_bear(s, Vector3.ZERO, 2.3)
	a.facing = 0.9
	a.rotation.y = 0.9
	var br := Ep2BearBrain.new(a, {"hp": 1, "routine": "watch"}, 3)
	_sim(0.3)
	var dir := Vector3(sin(0.9), 0, cos(0.9))
	Ep2BloodFx.wound(s, a, a.position + Vector3(0, 1.5, 0), dir, 1.25, "heavy")
	br.struck(dir, "heavy")
	br.take_hit(-dir * 8.0, "player")
	for t in [0.12, 0.2, 0.2, 0.2, 0.2, 1.2]:
		for k in roundi(t / DT):
			br.step(DT, Vector3(0, 0, 30))
			_sim(DT)
		_settle()
		await _snap("fall", Vector3(4.6, 1.9, -0.6), Vector3(0.7, 0.7, 0.5), 50.0)


## His own horse shot in the rump and the shoulder, and Logan seeing to both.
func _mend() -> void:
	GameManager.token_purse["btc"] = 2
	var st := Ep2ArmoryState.post_hideout()
	st.wound_horse([-0.70, 1.15, -1.0])
	st.wound_horse([0.20, 1.02, -1.0])
	var c: LogansLakeChamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
	c.handoff = {"arrived_mounted": true}
	vp.add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	room = c
	c.step(DT)
	c._place_horse(Vector3(-6.0, 0, 9.5), 0.0)
	c._player_pos = Vector3(-4.6, 0, 11.2)
	c._beat = c.Beat.ARRIVE
	_sim(0.3)
	var horse: Node3D = c._horse
	var side: Callable = func() -> Vector3: return horse.global_position + horse.global_basis.x * 3.4 + horse.global_basis.z * 0.9 + Vector3(0, 1.5, 0)
	await _snap("shot", side.call(), horse.global_position + Vector3(0, 1.1, 0), 45.0)
	c._buy_salve()
	var p: Ep2HorsePatch = c.get_horse_patch()
	var run := func(seconds: float) -> void:             # Logan's own hands move him: only the horse's clip is stepped here
		for k in roundi(seconds / DT):
			c.step(DT)
			c._horse_anim.advance(DT)
	for k in 60 * 20:
		run.call(DT)
		if p.phase == p.Phase.WORK: break
	for t in [3.9, 3.0, 4.6, 4.0]:
		run.call(t)
		await _snap("logan_%s" % p.site(), side.call(), horse.global_position + Vector3(0, 1.1, 0), 45.0)
	run.call(9.0)
	await _snap("dressed", side.call(), horse.global_position + Vector3(0, 1.1, 0), 45.0)


## The saloon shot up: the back bar, a lamp, a chair and the table with its drinks.
func _goods() -> void:
	var t: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	vp.add_child(t)
	t.set_physics_process(false)
	t.setup(0, [], 0)
	room = t
	t.step(DT)
	var law: Ep2TownLaw = t.get_town_law()
	var goods: Node3D = law.goods
	goods._bodies = Callable()
	for p in t.get_people().people:
		(p.folk as Node3D).visible = false
	var fx: Node3D = t.attempt_fx_root()
	var thing := func(what: String, near: Vector3) -> Dictionary:
		var best: Dictionary = {}
		for x in goods.things:
			if str((x["mi"] as Node).name).begins_with(what) and not x["down"] and (best.is_empty() or (x["box"] as AABB).get_center().distance_to(near) < (best["box"] as AABB).get_center().distance_to(near)):
				best = x
		return best
	var saloon := Vector3(13.6, 0.5, 1411.0)
	var bar: Dictionary = thing.call("Twn_BackBar", saloon)
	var shelf: Vector3 = (bar["box"] as AABB).get_center()
	var eye := Vector3(shelf.x - 3.6, 1.7, shelf.z + 0.4)
	await _snap("bar_before", eye, shelf + Vector3(0, 0.1, 0), 50.0)
	for k in 9:
		var aim: Vector3 = (shelf + (Vector3(0, 0.75, -0.5) if k == 0 else Vector3(0, 0.28, 1.3 + 0.16 * k)) - eye).normalized()
		var hit: Dictionary = goods.trace(eye, aim, 8.0)
		if not hit.is_empty(): goods.strike(hit, aim, "round", fx, 0.0)
	_settle()
	await _snap("bar_shot", eye, shelf + Vector3(0, 0.1, 0), 50.0)
	var table: Dictionary = thing.call("Twn_Table_geo", saloon)
	var mid: Vector3 = (table["box"] as AABB).get_center()
	var from: Vector3 = mid + Vector3(-2.3, 1.3, 2.1)
	await _snap("table_before", from, mid, 55.0)
	var chair: Dictionary = thing.call("Twn_Chair_geo", mid)
	var run := func(s: float) -> void:
		for k in roundi(s / DT): goods.step(DT)
	for k in 2:
		var c: Vector3 = (chair["box"] as AABB).get_center() + Vector3(0, 0.1 - 0.25 * k, 0)
		var aim: Vector3 = (c - from).normalized()
		var hit: Dictionary = goods.trace(from, aim, 8.0)
		if not hit.is_empty(): goods.strike(hit, aim, "round", fx, 0.0)
	run.call(0.12)
	await _snap("chair_hit", from, mid, 55.0)
	table["left"] = 1
	var down: Vector3 = (mid + Vector3(0, 0.2, 0) - from).normalized()
	var on: Dictionary = {"kind": "goods", "t": 2.0, "point": mid + Vector3(0, 0.2, 0.3), "normal": -down, "thing": table, "piece": 0}
	for i in (goods.PIECES.of(table["mesh"])["pieces"] as Array).size():
		if goods.PIECES.of(table["mesh"])["pieces"][i]["name"] == "DarkWood": on["piece"] = i
	goods.strike(on, down, "axe", fx, 0.0)
	run.call(0.14)
	await _snap("table_axed", from, mid, 55.0)
	run.call(4.0)
	_settle()
	await _snap("table_lies", from, mid - Vector3(0, 0.3, 0), 55.0)
