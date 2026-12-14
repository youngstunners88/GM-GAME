extends Node
## FIX THE SHIT 4 J10 (founder 2026-12-14): the Day-88 run as one escort, the river's blocks. Through the real session (the day-88 ridge
## preset; the ridge bot sends the Shipment from the launch overlook), his own camera:
##   01  the crate against the first boulder, from the launch overlook (Sharps-scope field of view)
##   02  three rounds in: the boulder cracked and chipped
##   03  shot apart: the halves and the rubble rolling under, the crate moving on
##   04  the log jam across the bend's head, the crate hung up on it, from the bend overlook
##   05  the jam shot through: the timbers swinging round with the current
##   06  a ridge man drawing on him mid-run (the glint)
## With `before` (run on the old river_cover.gd): 01 is the same view with no boulder (the crate does not stop), 04 the crate waiting in
## the eddy before the bend for him to come down to the next overlook.
##   xvfb-run -a -s "-screen 0 1280x720x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility \
##       --resolution 1280x720 --path . res://tools/ep2_shots/j10_river_blocks_shot.tscn -- out=.farm/j10/after
const BOT := preload("res://tests/ep2_ridge_bot.gd")
const DT := 1.0 / 30.0
var _out := ".farm/j10/after"
var s: Ep2SessionRoot
var c: RiverCoverChamber


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	s = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	s.armory.restore(Ep2ArmoryState.new().snapshot())
	s.start_playtest(Ep2Playtest.RIDGE)
	s.armory.select(Ep2ArmoryState.REM)
	c = s.get_active() as RiverCoverChamber
	var blocks: bool = c.has_method("get_obstacles")
	get_viewport().disable_3d = true
	var bot = BOT.new()
	var t := 0.0
	while t < 120.0 and not c.is_launched():
		bot.step(c, DT)
		await _step()
		t += DT
	c.set_move_input(Vector2.ZERO)
	var o0: Vector3 = RiverCoverChamber.OVERLOOKS[0]
	var o1: Vector3 = RiverCoverChamber.OVERLOOKS[1]
	if blocks:
		await _until(func() -> bool: return c.pinned_obstacle() == 0, 120.0)
		var rock: Dictionary = c.get_obstacles()[0]
		var lip0: Vector3 = _lip(_mid(rock))
		await _shot("01_crate_against_the_boulder", lip0, _mid(rock), 34.0)
		for i in 3: c.damage_obstacle(rock, 1)
		await _shot("02_boulder_cracked", lip0, _mid(rock), 34.0)
		while not bool(rock["broken"]): c.damage_obstacle(rock, 1)
		for i in 30: await _step()
		await _shot("03_boulder_split_crate_moving", lip0, _mid(rock), 34.0)
		await _until(func() -> bool: return c.pinned_obstacle() == 1, 240.0)
		var jam: Dictionary = c.get_obstacles()[1]
		var lip1: Vector3 = _lip(_mid(jam))
		await _shot("04_log_jam_holds_the_crate", lip1, _mid(jam), 40.0)
		while not bool(jam["broken"]): c.damage_obstacle(jam, 1)
		for i in 75: await _step()
		await _shot("05_jam_shot_through", lip1, _mid(jam) + Vector3(0, 0, 3), 40.0)
	else:
		var rock_at: Vector3 = c.river_point(c.river_s_of(Vector2(c._river_x(50.0), 50.0))) + Vector3(0, 1.0, 0)
		await _until(func() -> bool: return c.crate_s() >= c.river_s_of(Vector2(c._river_x(46.0), 46.0)), 120.0)
		await _shot("01_crate_against_the_boulder", _lip(rock_at), rock_at, 34.0)
		await _until(func() -> bool: return c.crate_s() >= c.river_s_of(RiverCoverChamber.EDDY_1) - 0.1, 300.0)
		var jam_at: Vector3 = c.river_point(c.river_s_of(Vector2(c._river_x(107.0), 107.0))) + Vector3(0, 0.6, 0)
		await _shot("04_log_jam_holds_the_crate", _lip(jam_at), jam_at, 40.0)
	# a ridge man drawing on him mid-run
	for i in 30 * 40:
		var drawing: Dictionary = {}
		for w in c.get_watchers():
			if str(w["state"]) == "tell":
				drawing = w
		if not drawing.is_empty():
			var at: Vector3 = (drawing["folk"] as Node3D).global_position + Vector3(0, 1.3, 0)
			await _shot("06_ridge_man_drawing_mid_run", c.get_player_position(), at, 30.0)
			break
		c._health = 3
		await _step()
	print("J10_SHOT done ", _out)
	get_tree().quit()


## The ridge path's lip level with `p` (on the river side of the path, where a man stands to look down at the water).
func _lip(p: Vector3) -> Vector3:
	var near: Array = c.ridge_nearest(p)
	return c._collide((near[0] as Vector3) - (near[2] as Vector3) * 1.6)


func _mid(o: Dictionary) -> Vector3:
	var node: Node3D = o["root"]
	return node.global_transform * (o["center"] as Vector3)


func _until(cond: Callable, limit: float) -> void:
	var t := 0.0
	while t < limit and not cond.call():
		for b in c.get_bears():
			if str(b["state"]) == "board": c.damage_bear(b, 99)
		for m in c.get_raiders():
			if str(m["state"]) != "dead" and bool((m.get("raft", {}) as Dictionary).get("hooked", false)): c.damage_raider(m)
		c._health = 3
		await _step()
		t += DT


func _shot(label: String, from: Vector3, at: Vector3, fov: float) -> void:
	c._player_pos = from
	c._ground_y = from.y
	var eye: Vector3 = from + Vector3(0, c.eye_height, 0)
	var to: Vector3 = at - eye
	c._look_yaw = atan2(to.x, to.z)
	c._look_pitch = atan2(to.y, Vector2(to.x, to.z).length())
	get_viewport().disable_3d = false
	for i in 4:
		await _step()
		var cam: Camera3D = c.get_camera()
		if cam != null: cam.fov = fov
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_out, label], 0.88)
	get_viewport().disable_3d = true
	print("J10_SHOT ", label)


func _step() -> void:
	c.set_physics_process(false)
	s.step(DT)
	s.world_routes.tick(s, DT)
	await get_tree().process_frame
