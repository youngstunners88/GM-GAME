extends Node3D
## The day-88 rafts, the prone men on the ridge and the trail board on the dock, through Lil Blunt's own eyes.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --fixed-fps 30 --rendering-driver opengl3 --resolution 1280x720 --path . \
##       res://tools/ep2_shots/day88_fight_and_board_shot.tscn -- out=<dir>
## Drawing is off between pictures: the waits need --fixed-fps, and this must go if the room gets GPU particles.
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")

var out := ".farm/day88"
var c: RiverCoverChamber


func _snap(label: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, label], 0.92)
	RenderingServer.render_loop_enabled = false
	print("SHOT ", label)


func _run(seconds: float) -> void:
	for i in int(seconds * 30.0):
		c._health = 3
		c._crate_board = 0.0
		c.step(1.0 / 30.0)
		if i % 3 == 0:
			await get_tree().process_frame


func _face(at: Vector3) -> void:
	var to: Vector3 = at - c._player_pos - Vector3(0, c.eye_height, 0)
	c._look_yaw = atan2(to.x, to.z)
	c._look_pitch = atan2(to.y, Vector2(to.x, to.z).length())


func _open(g: int) -> void:
	c._beat = RiverCoverChamber.Beat.RUN
	c._player_pos = RiverCoverChamber.OVERLOOKS[g]
	c._ground_y = c._player_pos.y
	c._crate_s = c._gate_start_s(g)
	c._begin_gate(g)


func _zoom(on: Vector3, from: Vector3, fov: float, label: String) -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = fov
	cam.look_at_from_position(from, on)
	cam.current = true
	await _snap(label)
	cam.free()
	c._camera.current = true


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false
	var st := Ep2ArmoryState.post_hideout()
	Ep2Playtest.grant(st, Ep2Playtest.RIDGE)
	c = RIVER.instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	c._camera.current = true
	await _run(1.0)
	var prone: Dictionary = c.get_watchers().filter(func(w: Dictionary) -> bool: return w.has("held"))[0]
	var lies: Vector3 = (prone["folk"] as Node3D).global_position
	await _zoom(lies + Vector3(0, 0.3, 0), lies + Vector3(2.2, 1.6, -2.4), 50.0, "ridge_prone")
	for w in c.get_watchers() + c.get_wood_men():
		c.damage_watcher(w)
	for g in [0, 2]:
		_open(g)
		await _run(9.0)
		var raft: Node3D = c.get_rafts()[0]["node"]
		_face(raft.global_position + Vector3(0, 0.6, 0))
		await _run(0.7)
		await _snap("gate%d_his_eyes" % (g + 1))
		var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
		for i in c.get_rafts().size():
			var r: Node3D = c.get_rafts()[i]["node"]
			await _zoom(r.global_position + Vector3(0, 0.6, 0), eye, 2.0 * rad_to_deg(atan(2.4 / eye.distance_to(r.global_position))), "gate%d_raft%d_scope" % [g + 1, i])
	for m in c.get_raiders():
		c.damage_raider(m)
	c._beat = RiverCoverChamber.Beat.DONE
	c._player_pos = RiverCoverChamber.RIDGE_POINTS[-1]
	c._rich.visible = true
	c._rich.place(c._on_dock(Vector3(-5.2, 0, 2.9)))
	c._utah.visible = true
	c._utah.place(c._on_dock(Vector3(-5.4, 0, 1.6)))
	c._utah_state = "door"
	c._rich_state = "gone"
	await _run(12.0)
	_face(c._ride.board.global_position)
	await _run(0.3)
	await _snap("dock_from_the_ridge")
	c._player_pos = Ep2DockRide.RAMP[1]
	_face(Ep2DockRide.RAMP[2])
	await _run(0.2)
	await _snap("ramp")
	c._player_pos = c._on_dock(Vector3(1.0, 0, -0.9))
	_face(c._ride.board.global_position + Vector3(-0.6, 0.6, 0.4))
	await _run(1.0)
	await _snap("rich_sells")
	var at: Vector3 = c._ride.board.global_position
	await _zoom(at + Vector3(0, 0.15, 0), at + Vector3(1.1, 0.75, 0.9), 45.0, "board_close")
	await _zoom(at + Vector3(0, 0.12, 0), at + Vector3(0.9, 0.3, -1.0), 45.0, "board_low")
	c.start_rig()
	c.start_rig()
	await _run(0.6)
	await _snap("on_the_board")
	c._player_pos = Vector3(-31, 15, 160)
	c._look_yaw = PI
	c._look_pitch = -0.35
	c._move_input = Vector2(0, 1)
	await _run(2.0)
	await _snap("riding")
	get_tree().quit()
