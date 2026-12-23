extends Node
## Inferno's rifle hold and front delts from the founder's two viewpoints (the hideout after the film; the lift cage) plus the sides, and
## his one- and two-handed shots from the quad.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --resolution 900x900 --path . \
##       res://tools/ep2_shots/inferno_grip_shot.tscn -- out=<dir> [scene=hideout|lift|ride]
var _out := ".farm/inferno_grip"
var _scene := "hideout"
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a.begins_with("scene="): _scene = a.substr(6)
	DirAccess.make_dir_recursive_absolute(_out)
	_cam = Camera3D.new()
	_cam.near = 0.05
	add_child(_cam)
	if _scene == "lift":
		await _lift()
	elif _scene == "ride":
		await _ride()
	else:
		await _hideout()
	get_tree().quit()


func _hideout() -> void:
	var f: SmeltingFacilityChamber = load("res://src/episode2/chamber/smelting_facility.tscn").instantiate()
	f.intro_film = false
	add_child(f)
	f.setup(0, [], 0)
	f.set_physics_process(false)
	await get_tree().process_frame
	f._on_video_film_finished()
	f.debug_skip_lesson()
	for i in 60: f.step(1.0 / 60.0)
	var b: Ep2Actor = f.get_bull()
	await _shoot(b, "front", Vector3(-0.2, 1.75, 2.6), 1.7, 56.0)
	await _shoot(b, "his_right", Vector3(-2.0, 1.7, 1.3), 1.7, 52.0)
	await _shoot(b, "his_left", Vector3(2.0, 1.7, 1.3), 1.7, 52.0)
	await _shoot(b, "hands", Vector3(-0.1, 1.5, 1.7), 1.55, 44.0)
	for i in 60:
		f._bull_rifle_ready = true
		f._bull_motion.aim_weight = 1.0
		f.step(1.0 / 60.0)
	await _shoot(b, "aim_front", Vector3(-1.1, 1.8, 2.2), 1.8, 55.0)
	await _shoot(b, "aim_right", Vector3(-2.4, 1.8, 0.7), 1.8, 50.0)
	await _shoot(b, "aim_left", Vector3(2.2, 1.8, 0.9), 1.8, 50.0)


func _lift() -> void:
	var lift: MineLiftChamber = load("res://src/episode2/chamber/mine_lift.tscn").instantiate()
	add_child(lift)
	lift.setup()
	lift.set_process(false)
	lift.set_physics_process(false)
	await get_tree().process_frame
	lift._player_pos = Vector3(0.55, lift._player_pos.y, -0.35)
	var t: float = 3.0
	get_viewport().disable_3d = true        # nothing is drawn while the ride advances
	for i in 60 * 40:
		lift.step(1.0 / 60.0)
		await get_tree().process_frame
		if lift.get_beat_name() == "RISE":
			t -= 1.0 / 60.0
			if t <= 0.0:
				break
	get_viewport().disable_3d = false
	await _shoot(lift.get_bull(), "lift", Vector3(-0.35, 1.35, 1.6), 1.6, 62.0)


func _ride() -> void:
	var w: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.set_physics_process(false)
	w.debug_invulnerable = true
	await get_tree().process_frame
	w._beat = w.Beat.RIDE
	w._begin_ride()
	w._bull_ride_cd = 1e9
	var hold: Ep2BullHipFire = Ep2BullHipFire.of(w._bull)
	var hero: Ep2BullHero = w._bull.get_node("BullHero")
	for two in [false, true]:
		get_viewport().disable_3d = true
		for i in 120:
			w.step(1.0 / 60.0)
			await get_tree().process_frame
		var f := Vector3(sin(w._quad_yaw), 0.0, cos(w._quad_yaw))
		var left := Vector3(f.z, 0.0, -f.x)
		hero.ride_shoot(w._bull.position + ((f * 20.0 + left * 4.0) if two else (f * 7.0 - left * 6.0)) + Vector3.UP * 1.2, two)
		for i in 240:
			w.step(1.0 / 60.0)
			await get_tree().process_frame
			if hold.ride_right >= 1.0 and hold.ride_draw >= 1.0 and (not two or hold.ride_left >= 1.0):
				break
		get_viewport().disable_3d = false
		var tag: String = "ride_two" if two else "ride_one"
		await _shoot(w._bull, tag + "_front", Vector3(-1.4, 2.2, 2.6), 1.5, 50.0)
		await _shoot(w._bull, tag + "_left", Vector3(2.6, 1.9, 0.8), 1.5, 50.0)


## `eye`: his left, height, ahead of him (metres from his feet).
func _shoot(b: Node3D, shot: String, eye: Vector3, look: float, fov: float) -> void:
	var from: Vector3 = b.global_position + Basis(Vector3.UP, (b as Ep2Actor).facing) * eye
	_cam.fov = fov
	_cam.look_at_from_position(from, b.global_position + Vector3.UP * look, Vector3.UP)
	for i in 5:
		_cam.make_current()
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, shot])
	print("INFERNO_GRIP shot ", shot)
