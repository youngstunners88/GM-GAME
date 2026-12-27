extends Node
## Hammer's men and the river battle in the real renderer, stepped by a fixed clock so every frame of a motion can be read.
##   godot ... res://tools/ep2_shots/hammer_ridge_river_shot.tscn -- out=<dir> part=<charge|rider|herd|raft|haul|ridge|fight>
const DT := 1.0 / 60.0
var vp: SubViewport
var cam: Camera3D
var out: String = ""
var room: Node3D
var n: int = 0


func _ready() -> void:
	var part: String = "charge"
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
	match part:
		"charge": await _charge()
		"rider": await _rider()
		"herd": await _herd()
		"raft": await _raft()
		"haul": await _haul()
		"ridge": await _ridge()
		"fight": await _fight()
	print("HAMMER_SHOT done ", part, " ", n)
	get_tree().quit()


func _trail() -> LakeTrailChamber:
	GameManager.ep2_stampede_done = true
	var c: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate()
	vp.add_child(c)
	c.set_physics_process(false)
	c.setup(0, [], 0)
	c.debug_invulnerable = true
	room = c
	return c


func _river() -> RiverCoverChamber:
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.mark_day88_outflow_started()
	st.purchase_sniper("btc")
	var c: RiverCoverChamber = load("res://src/episode2/chamber/river_cover.tscn").instantiate()
	vp.add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	room = c
	return c


func _sim(seconds: float) -> void:
	for i in maxi(1, roundi(seconds / DT)):
		room.call("step", DT)
		for p in room.find_children("*", "AnimationPlayer", true, false):
			var ap: AnimationPlayer = p
			ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
			ap.advance(DT)


func _snap(label: String, eye: Vector3, at: Vector3, fov: float = 45.0) -> void:
	cam.current = true
	cam.fov = fov
	cam.look_at_from_position(eye, at, Vector3.UP)
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	for i in 2:
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_jpg(out.path_join("%02d_%s.jpg" % [n, label]), 0.88)
	n += 1


func _eye(c: Node) -> Vector3:
	return (c.get("_player_pos") as Vector3) + Vector3(0, float(c.get("eye_height")), 0)


func _charge() -> void:
	var c: LakeTrailChamber = _trail()
	var b: Dictionary = {}
	for x in c._bandits:
		if str(x["role"]) == "rush" and float(x["s"]) > 60.0:
			b = x
			break
	c._place_at_distance(float(b["s"]) - 34.0)
	c._speed = 0.0
	for k in 7:
		_sim(0.6)
		var at: Vector3 = c._bandit_world_position(b)
		if k % 2 == 0:
			await _snap("player_%s" % b["state"], _eye(c), at + Vector3(0, 1, 0), 40.0)
		var across: Vector3 = (c._player_pos - at).normalized().cross(Vector3.UP)
		await _snap("side_%s_%.0fm" % [b["state"], at.distance_to(c._player_pos)], at + across * 3.4 + Vector3(0, 1.2, 0), at + Vector3(0, 0.95, 0), 42.0)
	var w: Dictionary = {}
	for x in c._bandits:
		if str(x["role"]) == "hold" and str(x["gun_id"]) == Ep2ArmoryState.WIN and float(x["s"]) > 90.0:
			w = x
			break
	c._place_at_distance(float(w["s"]) - 45.0)
	for k in 240:
		_sim(DT)
		if str(w["state"]) == "telegraph" and float(w["tell"]) > 0.5:
			break
	var rock: Vector3 = c._bandit_world_position(w)
	await _snap("winchester_player", _eye(c), rock + Vector3(0, 1.0, 0), 24.0)
	await _snap("winchester_close", rock + (_eye(c) - rock).normalized() * 4.0 + Vector3(1.6, 0.9, 0), rock + Vector3(0, 1.1, 0), 45.0)


func _rider() -> void:
	var c: LakeTrailChamber = _trail()
	var b: Dictionary = {}
	for x in c._bandits:
		if bool(x["rider"]):
			b = x
			break
	c._place_at_distance(float(b["spec"]["start"]) + 1.0)
	c.set_move_input(Vector2(0, -1))
	_sim(5.0)
	var root: Node3D = b["root"]
	for k in 8:
		_sim(0.0675)
		await _snap("gallop_%d_%.1f" % [k, float(b["pace"])], root.position + root.basis.x * 5.0 + Vector3(0, 1.5, 0), root.position + Vector3(0, 1.2, 0), 44.0)
	await _snap("gallop_front", root.position + root.basis.z * 6.0 + root.basis.x * 2.0 + Vector3(0, 1.6, 0), root.position + Vector3(0, 1.3, 0), 44.0)
	for k in 240:
		_sim(DT)
		if str(b["state"]) == "telegraph" and float(b["tell"]) > 0.4:
			break
	await _snap("rider_aims_player", _eye(c), root.position + Vector3(0, 1.6, 0), 40.0)
	await _snap("rider_aims_side", root.position + root.basis.x * 4.4 + root.basis.z * 1.0 + Vector3(0, 1.8, 0), root.position + Vector3(0, 1.4, 0), 44.0)
	c._drop_bandit(c._bandits.find(b), true)
	var folk: Node3D = b["folk"]
	var from: Vector3 = root.position + root.basis.x * 7.0 + Vector3(0, 2.0, 0) + root.basis.z * 3.0
	for k in 14:
		_sim(0.14)
		await _snap("fall_%02d" % k, from, folk.global_position + Vector3(0, 0.6, 0), 50.0)
	_sim(4.0)
	await _snap("lies", folk.global_position + Vector3(2.5, 1.8, 2.0), folk.global_position + Vector3(0, 0.1, 0), 50.0)
	await _snap("horse_after", root.position + root.basis.x * 5.0 + Vector3(0, 1.5, 0), root.position + Vector3(0, 1.0, 0), 50.0)
	print("HAMMER_SHOT horse pace %.2f lane %.2f gap %.1f" % [float(b["pace"]), float(b["lane"]), root.position.distance_to(folk.global_position)])


func _herd() -> void:
	var c: LakeTrailChamber = _trail()
	GameManager.ep2_stampede_done = false
	c._place_at_distance(LakeTrailChamber.STAMPEDE_S + 45.0)
	c._begin_stampede()
	var seen: int = 0
	for k in 60 * 24:
		_sim(DT)
		if c._stampede == null:
			break
		var now: int = c._stampede.trees_broken + c._stampede.trees_damaged
		if now > seen and seen < 3:
			seen = now
			var w: Dictionary = c._fir_wrecks.back()
			var at: Vector3 = (w["node"] as Node3D).position
			for j in 4:
				await _snap("tree%d_%d" % [seen, j], at + Vector3(12.0, 9.0, -9.0), at + Vector3(0, 2.0, 0), 50.0)
				_sim(0.4)
	for i in mini(c._fir_wrecks.size(), 4):                    # the dust has settled
		var left: Vector3 = (c._fir_wrecks[i]["node"] as Node3D).position
		await _snap("after_%s" % ("broken" if bool(c._fir_wrecks[i]["broke"]) else "bent"), left + Vector3(8.0, 3.0, -8.0), left + Vector3(0, 1.2, 0), 60.0)
	print("HAMMER_SHOT herd broke %d bent %d of %d" % [c._stampede.trees_broken if c._stampede else -1, c._stampede.trees_damaged if c._stampede else -1, c._fir_places.size()])


func _launch(c: RiverCoverChamber) -> void:
	c._player_pos = RiverCoverChamber.OVERLOOKS[0]
	_sim(0.3)
	var pool: Vector3 = c.river_point(c.river_s_of(RiverCoverChamber.LAUNCH_POINT))
	var to: Vector3 = (pool - _eye(c)).normalized()
	c._look_yaw = atan2(to.x, to.z)
	c._look_pitch = asin(to.y)
	for k in 300:
		_sim(DT)
		if c.is_launched():
			break


func _raft() -> void:
	var c: RiverCoverChamber = _river()
	_launch(c)
	for gate in [0, 1]:
		if gate == 1:
			c._player_pos = RiverCoverChamber.OVERLOOKS[1]
			c._ground_y = RiverCoverChamber.OVERLOOKS[1].y
			c._begin_gate(1)
			c._crate_s = c._gate_start_s(1)
		var done: Array = []
		for k in 60 * 40:
			_sim(DT)
			c._health = 3
			c._crate_board = 0.0
			for m in c._raiders:
				if str(m["state"]) == "tell" and float(m["tell"]) > 0.5 and not done.has(m):
					done.append(m)
					var f: Node3D = m["folk"]
					var to: Vector3 = (_eye(c) - f.global_position)
					to.y = 0.0
					to = to.normalized()
					var side: Vector3 = to.cross(Vector3.UP)
					await _snap("%s_side_%.0fdeg" % [m["gun"], rad_to_deg(float(m["pitch"]))], f.global_position + side * 3.4 + Vector3(0, 1.4, 0), f.global_position + Vector3(0, 1.1, 0), 45.0)
					await _snap("%s_front" % m["gun"], f.global_position + to * 3.0 + Vector3(0, 2.4, 0) + side, f.global_position + Vector3(0, 1.1, 0), 45.0)
					await _snap("%s_from_ridge" % m["gun"], _eye(c), f.global_position + Vector3(0, 1.0, 0), 9.0)
			if done.size() >= (2 if gate == 0 else 3):
				break


func _aim_at_crate(c: RiverCoverChamber) -> void:
	var to: Vector3 = (c._crate.position - _eye(c)).normalized()
	c._look_yaw = atan2(to.x, to.z)
	c._look_pitch = asin(to.y)


func _ahead(c: RiverCoverChamber) -> Vector3:
	return _eye(c) + c._look_dir() * 20.0


func _haul() -> void:
	var c: RiverCoverChamber = _river()
	_launch(c)
	var o: Vector3 = c._player_pos
	var barrack: Array = c._barracks[0]
	var stand: Vector3 = (barrack[0] as Vector3) + (barrack[2] as Vector3) * 2.3 + Vector3(0, 1.6, 0)
	await _snap("barrack_outside", stand - (barrack[2] as Vector3) * 6.0 - (barrack[1] as Vector3) * 5.0 + Vector3(0, 1.5, 0), stand, 55.0)
	await _snap("barrack_view", stand, stand + (barrack[2] as Vector3) * 10.0 - Vector3(0, 3.0, 0), 70.0)
	await _snap("barrack_wing", stand - (barrack[1] as Vector3) * 0.6, stand + (barrack[1] as Vector3) * 3.0 - Vector3(0, 0.6, 0), 70.0)
	await _snap("coil", c._rope_coils[0].global_position + (c._barracks[0][1] as Vector3) * -1.5 + Vector3(0, 0.3, 0), c._rope_coils[0].global_position + Vector3(0, -0.15, 0), 45.0)
	var marks: Array = [0.15, 0.38, 0.62]
	for k in 60 * 70:
		_sim(DT)
		c._health = 3
		var share: float = c._crate_board / RiverCoverChamber.BOARD_TIME
		if not marks.is_empty() and share >= float(marks[0]):
			marks.pop_front()
			await _snap("haul_%.0f_close" % (share * 100.0), c._crate.position + Vector3(7, 4, 8), c._crate.position + Vector3(0, 0.5, 0), 50.0)
			await _snap("haul_%.0f_ridge" % (share * 100.0), _eye(c), c._crate.position, 30.0)
		if marks.is_empty():
			break
	print("HAMMER_SHOT can throw ", c.can_throw_rope(), " dist ", c._player_pos.distance_to(c._crate.position), " barrack ", c.barrack_index())
	print("HAMMER_SHOT threw ", c.start_rig())
	_aim_at_crate(c)
	_sim(0.6)
	await _snap("rope_swing_pov", _eye(c), _ahead(c), 75.0)
	c.shoot()
	_sim(0.15)
	await _snap("rope_cast_pov", _eye(c), _ahead(c), 75.0)
	_sim(0.35)
	await _snap("rope_flying_pov", _eye(c), _ahead(c), 75.0)
	await _snap("rope_flying", o + Vector3(-1.5, 2.2, -1.5), c._crate.position, 60.0)
	_sim(1.6)
	await _snap("rope_fast_pov", _eye(c), _ahead(c), 75.0)
	await _snap("rope_fast_ridge", _eye(c), c._crate.position, 45.0)
	await _snap("rope_fast_close", c._crate.position + Vector3(5, 3, 6), c._crate.position + Vector3(0, 0.6, 0), 50.0)
	for b in c._bears:
		if str(b["state"]) == "board":
			c.damage_bear(b, 99)
	for h in 12:
		c.start_rig()
		_sim(0.25)
		_aim_at_crate(c)
		if h == 1 or h == 2:
			await _snap("heave_pov_%d" % h, _eye(c), _ahead(c), 75.0)
		if h == 2:
			await _snap("heave_ridge", _eye(c), c._crate.position, 45.0)
		_sim(0.25)
	await _snap("back_on_water", _eye(c), c._crate.position, 30.0)
	print("HAMMER_SHOT board ", c._crate_board, " saves ", c.rope_saves)


func _ridge() -> void:
	var c: RiverCoverChamber = _river()
	c._player_pos = RiverCoverChamber.OVERLOOKS[0]
	c._ground_y = c._player_pos.y
	print("HAMMER_SHOT watchers ", c._watchers.size())
	var done: Array = []
	for k in 60 * 30:
		_sim(DT)
		c._health = 3
		for w in c._watchers:
			if str(w["state"]) == "tell" and float(w["tell"]) > 0.4 and not done.has(w):
				done.append(w)
				var f: Node3D = w["folk"]
				var to: Vector3 = (_eye(c) - f.global_position).normalized()
				await _snap("watcher_%s_player" % w["gun"], _eye(c), f.global_position + Vector3(0, 1.0, 0), 14.0)
				await _snap("watcher_%s_side" % w["gun"], f.global_position + to.cross(Vector3.UP) * 3.2 + Vector3(0, 1.4, 0), f.global_position + Vector3(0, 1.1, 0), 45.0)
				var eye: Vector3 = _eye(c)
				var look: Vector3 = (f.global_position + Vector3(0, 1.0, 0) - eye).normalized()
				print("HAMMER_SHOT %s at %.0f m: hip line clear %s" % [w["gun"], eye.distance_to(f.global_position), c._hip_line(eye, look) != Vector3.ZERO])
		if done.size() >= 4:
			break


## His own view: a ridge man from the climb, the pickaxe on him (two blows), a man in the far wood stepping out to fire, and blood on a raft
## and in the water.
func _fight() -> void:
	var c: RiverCoverChamber = _river()
	var eye: Camera3D = c.get_camera()
	eye.current = true
	await _his_eye(c, "00_arrives")
	var man: Dictionary = c._watchers[1]
	var at: Vector3 = (man["folk"] as Node3D).global_position
	c._player_pos = at + Vector3(0.0, 0.0, -30.0)
	c._player_pos.y = c.ground_at(c._player_pos)
	_face(c, at + Vector3(0, 1.1, 0))
	for i in 5:
		_run_on(c, 0.4)
		_face(c, (man["folk"] as Node3D).global_position + Vector3(0, 1.1, 0))
		await _his_eye(c, "01_seen_%d" % i)
	c.armory.equipped = Ep2ArmoryState.PICK
	c._player_pos = (man["folk"] as Node3D).global_position + Vector3(0.0, 0.0, -1.7)
	_run_on(c, 0.6)
	for k in 2:
		_face(c, (man["folk"] as Node3D).global_position + Vector3(0, 1.2, 0))
		c._on_pickaxe_hit()
		for j in 3:
			_run_on(c, 0.15)
			await _his_eye(c, "02_pick%d_%d" % [k, j])
	_run_on(c, 1.2)
	await _his_eye(c, "02_pick_down")
	c.armory.equipped = Ep2ArmoryState.WIN
	var wood: Dictionary = c._wood_men[2]
	c._player_pos = RiverCoverChamber.OVERLOOKS[1]
	wood = c._wood_men[3]
	for i in 6:
		c._health = 3
		_run_on(c, 0.7)
		_face(c, (wood["folk"] as Node3D).global_position + Vector3(0, 1.0, 0))
		await _from(c, (wood["folk"] as Node3D).global_position + c.river_right(c.river_s_of(Vector2(0.0, 112.0))) * 9.0 + Vector3(0.0, 2.2, 0.0), (wood["folk"] as Node3D).global_position + Vector3(0, 1.0, 0), "03_wood_%d" % i)


func _run_on(c: Node3D, seconds: float) -> void:
	for i in roundi(seconds / DT):
		c.call("step", DT)
		for p in c.find_children("*", "AnimationPlayer", true, false):
			var ap: AnimationPlayer = p
			if ap.is_playing():
				ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
				ap.advance(DT)


func _face(c: Node3D, at: Vector3) -> void:
	var d: Vector3 = at - (c._player_pos + Vector3(0.0, c.eye_height, 0.0))
	c._look_yaw = atan2(d.x, d.z)
	c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	c._update_camera(0.0)


func _his_eye(c: Node3D, label: String) -> void:
	c.get_camera().current = true
	await _shoot(label)


func _from(_c: Node3D, eye: Vector3, at: Vector3, label: String) -> void:
	cam.look_at_from_position(eye, at)
	cam.current = true
	await _shoot(label)


func _shoot(label: String) -> void:
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for i in 3:
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_jpg("%s/%s.jpg" % [out, label], 0.9)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	n += 1
