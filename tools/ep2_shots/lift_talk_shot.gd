extends "res://tests/ep2_lift_talk_test.gd"
## Pictures of the lift gate's own walk through Lil Blunt's eyes, turned to Inferno: the doorway, the lever, his face while he talks.
##   xvfb-run -a godot --path . --rendering-driver opengl3 --fixed-fps 60 --resolution 960x540 res://tools/ep2_shots/lift_talk_shot.tscn -- out=<dir>
const WINDOWS := [[15.0, 15.6, 12], [19.0, 22.4, 24], [27.0, 29.0, 9]]
var _out := ".farm/lift_talk"
var _n := 0
var _spoken := 0.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	super()


func _tick() -> void:
	var every := 0
	for w in WINDOWS:
		if _t >= w[0] and _t <= w[1]:
			every = w[2]
	RenderingServer.render_loop_enabled = every > 0 and (_n + 1) % every >= every - 3 or every > 0 and (_n + 1) % every == 0     # needs --fixed-fps
	if _room() is MineLiftChamber and _t > 19.0:
		var eye: Vector3 = _room()._player_pos + Vector3.UP * 1.55
		var to: Vector3 = _room().get_bull().global_position + Vector3.UP * 2.0 - eye
		_room()._look_yaw = atan2(to.x, to.z)
		_room()._look_pitch = atan2(to.y, Vector2(to.x, to.z).length())
	await super()
	_mouth()
	if every > 0:
		_n += 1
		if _n % every == 0:
			await RenderingServer.frame_post_draw
			var m: Ep2Mouth = Ep2Mouth.of(_room().get_bull())
			get_viewport().get_texture().get_image().save_jpg("%s/%05.2f_%s_open%.2f.jpg" % [_out, _t, _room().get_beat_name(), m.opened], 0.9)
	if _t > 29.1:
		get_tree().quit()


## His mouth on the game's clock: drawn this slowly, the real take would be over long before the walk is.
func _mouth() -> void:
	var m: Ep2Mouth = Ep2Mouth.of(_room().get_bull())
	if _line == "" or _left <= 0.0 or m == null:
		return
	if m.line != _line:
		m._begin(_line, null, null)
		_spoken = 0.0
	m.set_process(false)
	_spoken += DT
	var p: Vector2 = Ep2Mouth.pose_at(Ep2LipTracks.track(_line), _spoken)
	m.opened = p.x
	m.shape = p.y
