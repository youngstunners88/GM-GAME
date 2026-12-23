extends Node
## The stranger's strut, neck stretch and gloat as Lil Blunt sees them, one PNG per frame at 12 fps (ffmpeg makes the film).
##   xvfb-run -a godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/stranger_comedy_shot.tscn -- out=<dir> part=<strut|stretch|gloat>
var _out := ".farm/stranger_comedy"
var _part := "stretch"
var _n := 0
var _c: GoldTownChamber


func _step(seconds: float, film: bool) -> void:
	for i in int(seconds * 12.0):
		for j in 5:
			_c.step(1.0 / 60.0)
		_c.get_opponent().anim_player().advance(1.0 / 12.0)
		if film:
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%03d.png" % [_out, _part, _n])
			_n += 1


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a.begins_with("part="): _part = a.substr(5)
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = Vector2i(960, 540)
	_c = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(_c)
	_c.set_physics_process(false)
	_c.setup(0, [], 0)
	_c.get_opponent().anim_player().callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if _part == "strut":
		_c._player_pos = Vector3(0.6, 0.0, 1421.5)
		_c._advance_to(GoldTownChamber.Beat.SQUARE_UP)
		_c.get_opponent().place(Vector3(4.6, 0.0, 1424.0))
		_c.get_opponent().walk_path([Vector3(3.0, 0.0, 1426.0), GoldTownChamber.OPP_MARK], GoldTownChamber.OPP_STRUT_SPEED)
		for i in 60:
			_c.look_toward(_c.get_opponent().position + Vector3(0.0, 1.0, 0.0), 6.0)
			await _step(1.0 / 12.0, true)
	else:
		_c._player_pos = GoldTownChamber.DUEL_MARK
		_c._look_yaw = 0.0
		_c._sheriff.place(GoldTownChamber.WITNESS_MARK)
		_c.get_opponent().place(GoldTownChamber.OPP_MARK)
		_c._advance_to(GoldTownChamber.Beat.DRAW)
		if _part == "stretch":
			await _step(4.2, true)
		else:
			_c._end_stretch()
			while _c.get_draw_state() != "lost":
				await _step(1.0 / 12.0, false)
			await _step(6.3, true)
	print("STRANGER_COMEDY_SHOT %d frames" % _n)
	get_tree().quit()
