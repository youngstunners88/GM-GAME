extends Node
## The hidden quad and Inferno uncovering it, in the real woods chamber: the approach along the trail, an orbit of the hide, then the
## whole REVEAL -> RIDE through the player's own eyes (p_*) and from the side (s_*).
##   xvfb-run -a <godot> --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1280x720 --path . \
##     res://tools/ep2_shots/quad_leaves_shot.tscn -- out=<dir> [every=0.4] [only=hide|reveal]
var _out := ".farm/quad_leaves"
var _every := 0.4
var _only := ""
var _wood: WoodsQuadChamber
var _cam: Camera3D


func _snap(label: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, label])


func _from(eye: Vector3, at: Vector3, label: String) -> void:
	var own: Camera3D = _wood.get_camera()
	_cam.global_position = eye
	_cam.look_at(at, Vector3.UP)
	_cam.make_current()
	await _snap(label)
	own.make_current()


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a.begins_with("every="): _every = float(a.substr(6))
		if a.begins_with("only="): _only = a.substr(5)
	DirAccess.make_dir_recursive_absolute(_out)
	_wood = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(_wood)
	_wood.setup()
	_wood.debug_invulnerable = true
	await get_tree().process_frame
	_wood.set_process(false)
	_wood.set_physics_process(false)
	_cam = Camera3D.new()
	_cam.fov = 55.0
	_cam.far = 400.0
	add_child(_cam)
	var q: Vector3 = WoodsQuadChamber.QUAD_POS
	var at: Vector3 = q + Vector3(0.0, 1.1, 0.0)
	_wood._bull.position = Vector3(-6.4, 0.0, 212.6)
	if _only != "reveal":
		await _from(Vector3(-6.5, 1.55, 200.0), at, "hide_far")
		await _from(Vector3(-6.0, 1.55, 209.0), at, "hide_trail")
		for v in [["front", Vector3(0.0, 1.8, 7.0)], ["left", Vector3(-7.0, 1.8, 0.0)], ["back", Vector3(0.0, 1.8, -7.0)], ["right", Vector3(7.0, 1.8, 0.0)], ["top", Vector3(3.0, 7.0, -4.0)], ["low", Vector3(4.5, 0.35, -4.0)]]:
			await _from(q + (v[1] as Vector3), at, "hide_" + str(v[0]))
	if _only == "hide":
		get_tree().quit()
		return
	_wood._player_pos = Vector3(-6.0, 0.0, 210.2)
	_wood._look_yaw = atan2(q.x + 6.0, q.z - 210.2)
	_wood._bull.position = Vector3(-7.0, 0.0, 213.6)
	_wood._hold = 0.0
	_wood._advance_to(WoodsQuadChamber.Beat.REVEAL)
	var step_n: int = maxi(1, int(_every * 60.0))
	var i: int = 0
	while _wood.get_beat_name() != "RIDE" and i < 60 * 40:
		_wood.step(1.0 / 60.0)
		if i % step_n == 0:
			var k: String = "%03d" % int(float(i) / 6.0)
			await _snap("p_" + k)
			await _from(q + Vector3(5.2, 2.3, -5.4), q + Vector3(0.9, 0.9, -0.3), "s_" + k)
			print("@@ t=%.1f %s bull %s fist_err %.3f" % [i / 60.0, _wood.get_beat_name(), str((_wood._bull.position - q).snapped(Vector3.ONE * 0.01)), _wood.net_contact_error()])
		i += 1
	print("@@ ride at t=%.1f" % (i / 60.0))
	get_tree().quit()
