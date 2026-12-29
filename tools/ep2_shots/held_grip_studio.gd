extends Node
## Every held gun in his hands, small and quick: hip, from his left, right and below, aimed, fired and reloading, through the shipping viewmodel
## under the town's light. The outside cameras stand where the held_grip plan puts them.
##   xvfb-run -a godot --rendering-driver opengl3 --path . res://tools/ep2_shots/held_grip_studio.tscn -- out=<dir> [guns=borchardt_c93,...] [wide]
const OUTSIDE := {"6_from_his_left": Vector3(-0.5, -0.2, -0.42), "7_from_his_right": Vector3(0.9, -0.2, -0.42), "8_from_below": Vector3(0.1, -0.85, -0.6)}
const HELD_AT := Vector3(0.2, -0.27, -0.42)
const EYE_FOV := 75.0
const OUTSIDE_FOV := 58.0
var _out := ".farm/held_grip"
var _guns: Array = [Ep2ArmoryState.BORCH, Ep2ArmoryState.REM, Ep2ArmoryState.WIN, Ep2ArmoryState.BUFF, Ep2ArmoryState.SHOT, Ep2ArmoryState.MP18, Ep2ArmoryState.TOMMY]
var _vp: SubViewport
var _cam: Camera3D
var _spy: Camera3D
var _vm: Ep2Viewmodel


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		if a.begins_with("guns="):
			_guns = Array(a.substr(5).split(","))
	DirAccess.make_dir_recursive_absolute(_out)
	_vp = SubViewport.new()
	_vp.size = Vector2i(1260, 540) if "wide" in OS.get_cmdline_user_args() else Vector2i(960, 540)
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	_vp.add_child(env)
	var sun := DirectionalLight3D.new()
	_vp.add_child(sun)
	Ep2GoldTown.apply_desert_grade(env.environment, sun, 1.0)
	_cam = Camera3D.new()
	_cam.fov = EYE_FOV
	_cam.near = 0.03
	_vp.add_child(_cam)
	_cam.position.y = 1.65
	_spy = Camera3D.new()
	_spy.fov = OUTSIDE_FOV
	_spy.near = 0.03
	_vp.add_child(_spy)
	_vm = Ep2Viewmodel.new()
	add_child(_vm)
	var state := Ep2ArmoryState.post_hideout()
	_vm.bind_armory(state)
	_vm.attach(_cam)
	_vm.set_exposure(0.8)
	for id: String in _guns:
		state.acquire(id)
		state.firearm(id).reserve = 20
		state.select(id)
		_run(1.2)
		await _grab(id, "1_hip")
		for side: String in OUTSIDE:
			_spy.global_position = _cam.global_transform * (OUTSIDE[side] as Vector3)
			_spy.look_at(_cam.global_transform * HELD_AT, Vector3.UP)
			_spy.make_current()
			await _grab(id, side)
		_cam.make_current()
		_vm.set_aim(true)
		_run(0.9)
		await _grab(id, "2_aim")
		_vm.set_aim(false)
		_run(0.6)
		_vm.fire()
		_run(0.07)
		await _grab(id, "3_fired")
		_run(1.4)
		_vm.reload()
		_run(0.8)
		await _grab(id, "4_reload")
		_run(4.0)
	print("HELD_GRIP_STUDIO done ", _out)
	get_tree().quit()


func _run(seconds: float) -> void:
	for i in int(seconds * 60.0):
		_vm.step(1.0 / 60.0, false, false, 0.0)


func _grab(id: String, label: String) -> void:
	for i in 2:
		await RenderingServer.frame_post_draw
	_vp.get_texture().get_image().save_png("%s/%s_%s.png" % [_out, id, label])
