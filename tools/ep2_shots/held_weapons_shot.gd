extends Node
## Every first-person weapon exactly as Ep2Viewmodel holds it, alone in front of a flat magenta backdrop with daylight: anything magenta
## INSIDE the silhouette is a hole (tools/ep2_forge/held_hole_pixels.py counts them). Also writes the same frames on a neutral backdrop.
##   godot --rendering-driver opengl3 --path . res://tools/ep2_shots/held_weapons_shot.tscn -- out=<dir> [only=win,bow] [size=1600x900]
##   coat: he wears the gold coat. quick: hip and aim only, on the neutral backdrop.
var _out := ".farm/held"
var _only := PackedStringArray()
var _quick := false
var _vp: SubViewport
var _env: Environment
var _vm: Ep2Viewmodel
var _cam: Camera3D
var _st: Ep2ArmoryState


func _ready() -> void:
	var size := Vector2i(1600, 900)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
		elif a.begins_with("only="):
			_only = a.substr(5).split(",")
		elif a == "coat":
			Ep2GoldCoat.wear(true)
		elif a == "quick":
			_quick = true
		elif a.begins_with("size="):
			var wh: PackedStringArray = a.substr(5).split("x")
			size = Vector2i(int(wh[0]), int(wh[1]))
	DirAccess.make_dir_recursive_absolute(_out)
	_vp = SubViewport.new()
	_vp.size = size
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var we := WorldEnvironment.new()
	_env = Environment.new()
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color(0.75, 0.8, 0.9)
	_env.ambient_light_energy = 0.55
	we.environment = _env
	_vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.9, 0.7, 0.0)
	sun.light_color = Color(1.0, 0.93, 0.8)
	sun.light_energy = 1.1
	_vp.add_child(sun)
	var cam := Camera3D.new()
	_cam = cam
	cam.fov = 75.0
	cam.near = 0.05
	_vp.add_child(cam)
	cam.current = true
	_vm = Ep2Viewmodel.new()
	add_child(_vm)
	var st := Ep2ArmoryState.post_hideout()
	_st = st
	_vm.bind_armory(st)
	_vm.attach(cam)
	for id in [Ep2ArmoryState.WIN, Ep2ArmoryState.REM, Ep2ArmoryState.SHOT, Ep2ArmoryState.MP18, Ep2ArmoryState.TOMMY, Ep2ArmoryState.BORCH, Ep2ArmoryState.BUFF, Ep2ArmoryState.BOW, Ep2ArmoryState.PICK]:
		if not _only.is_empty() and not _only.has(id):
			continue
		st.acquire(id)
		if id == Ep2ArmoryState.BOW:
			st.arrows = 9
			(st.firearm(id) as Ep2Bow).rounds = 9
		if st.firearm(id) != null:
			st.firearm(id).reserve = maxi(st.firearm(id).reserve, 20)       # the reload frame needs rounds to load
		st.select(id)
		_step(0.8)
		await _grab(id + "_1hip")
		if id == Ep2ArmoryState.PICK:
			continue
		if not _quick:
			await _work(id)
		_step(2.0)
		_vm.set_aim(true)
		_step(0.12)
		await _grab(id + "_x5half_aim")
		_step(0.6)
		await _grab(id + "_x6ads")
		_vm.set_aim(false)
		_step(0.6)
	print("HELD_SHOT done ", _out)
	get_tree().quit()


## The shot, the action and the reload of one weapon.
func _work(id: String) -> void:
	_vm.fire()
	if id == Ep2ArmoryState.BOW:
		for k in [[0.17, "2draw25"], [0.18, "3draw50"], [0.17, "4draw75"], [0.166, "5full"], [0.05, "6loose"], [0.06, "7snap"], [0.12, "8renock"], [0.15, "9ready"]]:
			_step(k[0])
			await _grab("%s_%s" % [id, k[1]])
	else:
		_step(0.05)
		await _grab(id + "_2kick")
		_step(0.28)
		await _grab(id + "_3cycle")
		_step(2.0)
		_vm.reload()
		_step(0.45)
		await _grab(id + "_4reload")


func _step(seconds: float) -> void:
	for i in maxi(1, int(round(seconds * 60.0))):
		_vm.step(1.0 / 60.0, false, false, 0.0)
	var k: float = _vm.gun.ads * _vm.gun.ads * (3.0 - 2.0 * _vm.gun.ads)
	_cam.fov = Ep2ArmoryState.aimed_fov(_st, k, Ep2Interlude.FPS_FOV, Ep2Interlude.FPS_ADS_FOV)


func _grab(shot: String) -> void:
	for pass_i in ([1] if _quick else [0, 1]):
		_env.background_color = Color(1, 0, 1) if pass_i == 0 else Color(0.32, 0.36, 0.40)
		for i in 2:
			await RenderingServer.frame_post_draw
		_vp.get_texture().get_image().save_png("%s/%s%s.png" % [_out, "key_" if pass_i == 0 else "", shot])
