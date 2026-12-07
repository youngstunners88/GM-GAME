extends Node
## F10 proof (founder 2026-12-06): the GM logo flag on the Shipment seen through the Sharps scope from the first overlook and up close,
## and a ridge watcher firing at Lil Blunt from 120 m (muzzle smoke at his rifle). Real chamber, real renderer:
##   SHOT_OUT=<dir> xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --resolution 1280x720 \
##     --path . res://tools/ep2_shots/day88_range_shot.tscn
var c: RiverCoverChamber
var vp: SubViewport
var out: String


func _ready() -> void:
	out = OS.get_environment("SHOT_OUT")
	if out.is_empty(): out = OS.get_user_data_dir().path_join("day88_range_shot")
	DirAccess.make_dir_recursive_absolute(out)
	vp = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.mark_day88_outflow_started()
	st.purchase_sniper("btc")
	st.purchase_sniper_ammo(10, "btc")
	c = load("res://src/episode2/chamber/river_cover.tscn").instantiate() as RiverCoverChamber
	vp.add_child(c)
	c.set_physics_process(false)
	c.debug_no_ranged = true
	c.bind_armory(st)
	c.setup(0, [], 0)
	for i in 10: c.step(1.0 / 30.0)
	if c._hud != null: c._hud.visible = false
	var o: Vector3 = RiverCoverChamber.OVERLOOKS[0]
	var crate: Vector3 = c._crate.global_position + Vector3(0, 2.6, 0)
	# up close, from the bank
	await _still("f10_flag_close", crate + Vector3(-4.5, 0.4, 2.0), crate, 50.0)
	# from the overlook, through the Sharps scope
	c.armory.select(Ep2ArmoryState.BUFF)
	c._vm.gun = c.armory.firearm(Ep2ArmoryState.BUFF)
	c._player_pos = o
	c._ground_y = o.y
	_aim(crate)
	c.set_aim(true)
	for i in 30: c.step(1.0 / 30.0)
	_aim(crate)
	c._update_camera(0)
	c._sync_visuals()
	await _frames("f10_flag_through_sharps_scope")
	c.set_aim(false)
	# a watcher fires from 120 m: the smoke at his muzzle, seen through the scope
	# the ridge path point nearest 120 m from one of the watchers: where Lil Blunt really walks
	var w: Dictionary = {}
	var at: Vector3 = Vector3.ZERO
	var best: float = INF
	for cand in c.get_watchers():
		var m: Vector3 = (cand["folk"] as Node3D).global_position
		for p in RiverCoverChamber.RIDGE_POINTS:
			var q: Vector3 = c.ridge_nearest(p)[0]
			var e: float = absf(q.distance_to(m) - 120.0)
			if e < best:
				best = e
				w = cand
				at = q
	var man: Vector3 = (w["folk"] as Node3D).global_position
	c._player_pos = at
	c._ground_y = at.y
	c.debug_no_ranged = false
	c._beat = RiverCoverChamber.Beat.OVERLOOK
	var shots0: int = int(w.get("shots", 0))
	var g: int = 0
	while int(w.get("shots", 0)) == shots0 and g < 600:
		c._step_watchers(1.0 / 30.0)
		c._health = 3
		g += 1
	for i in 6: c._step_watchers(1.0 / 30.0)
	c.set_aim(true)
	for i in 20: c.step(1.0 / 30.0)
	_aim(man + Vector3(0, 1.4, 0))
	c._update_camera(0)
	c._sync_visuals()
	await _frames("f10_watcher_fires_at_120m_scope")
	print("DAY88_SHOT done ", out, " shots ", w.get("shots", 0), " d ", snappedf(at.distance_to(man), 0.1))
	get_tree().quit(0)


func _aim(focus: Vector3) -> void:
	var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
	var d: Vector3 = focus - eye
	c._look_yaw = atan2(d.x, d.z)
	c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())


func _still(label: String, eye: Vector3, focus: Vector3, fov: float) -> void:
	c._update_camera(0)
	c._sync_visuals()
	c._camera.global_position = eye
	c._camera.look_at(focus, Vector3.UP)
	c._camera.fov = fov
	await _frames(label)


func _frames(label: String) -> void:
	for frame in 5: await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_jpg(out.path_join(label + ".jpg"), 0.88)
