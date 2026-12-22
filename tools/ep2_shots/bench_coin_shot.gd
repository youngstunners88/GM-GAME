extends Node
## Real-render check of the town benches (framed backrests, the Grand Hotel's side bench), the hotel porch the roaming horse keeps off,
## and the quarter Bitcoin in flight from Lil Blunt's thumb to the bar.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --rendering-method gl_compatibility \
##       --resolution 1280x720 --path . res://tools/ep2_shots/bench_coin_shot.tscn -- out=.farm/bench_coin
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
var _out := ".farm/bench_coin"
var c: GoldTownChamber = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	c = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	await get_tree().process_frame
	_run(0.5)
	await _shot("1_rest_bench", Vector3(-3.0, 0.0, 1399.6), Vector3(-5.2, 0.7, 1401.0))
	await _shot("2_porch_bench", Vector3(-4.6, 0.0, 1421.4), Vector3(-7.6, 1.1, 1423.0))
	await _shot("3_hotel_porch_clear", Vector3(3.0, 0.0, 1447.0), Vector3(8.0, 1.4, 1447.0))
	await _shot("4_hotel_side_bench", Vector3(12.0, 0.0, 1455.5), Ep2GoldTown.HOTEL_SIDE_BENCH + Vector3(0.0, 0.7, 0.0))
	var bar_top: Vector3 = Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(-0.6, 1.2, -8.7))
	var target: Vector3 = bar_top + Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(0.35, 0, 0)) - Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3.ZERO)
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(-0.3, 0.0, -7.4))
	_look_at(target + Vector3(0.0, 0.25, 0.0))
	c._flick_coin(c._coin, target)
	for t in [0.1, 0.2, 0.2, 0.4]:
		await get_tree().create_timer(t).timeout
		c.step(1.0 / 60.0)
		await _cap("5_coin_%d" % int(Time.get_ticks_msec()))
	get_tree().quit()


func _shot(shot_name: String, at: Vector3, look: Vector3) -> void:
	c._player_pos = at
	_look_at(look)
	_run(0.2)
	_look_at(look)
	await _cap(shot_name)


func _look_at(p: Vector3) -> void:
	var eye: Vector3 = c._player_pos + Vector3(0.0, c.eye_height, 0.0)
	var d: Vector3 = p - eye
	c._look_yaw = atan2(d.x, d.z)
	c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	c.release_look()
	c.step(1.0 / 60.0)


func _run(seconds: float) -> void:
	for i in int(seconds * 60.0):
		c.step(1.0 / 60.0)


func _cap(shot_name: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, shot_name])
	print("shot ", shot_name)
