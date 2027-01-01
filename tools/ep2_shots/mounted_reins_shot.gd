extends Node3D
## Every gun in his hands on horseback, from his own eye and from beside the horse, in a bare field (seconds, no room is built).
##   xvfb-run -a -s "-screen 0 1280x720x24" <godot> --fixed-fps 30 --rendering-method gl_compatibility --path . \
##     res://tools/ep2_shots/mounted_reins_shot.tscn -- out=<dir> [guns=thompson_gold,...] [coat=white] [led=1]
const HORSE_GAIT := preload("res://src/episode2/actors/ep2_horse_gait.gd")
const DT := 1.0 / 30.0
var horse: Node3D
var anim: AnimationPlayer
var eye: Camera3D
var vm: Ep2Viewmodel
var hand: Ep2ReinHand
var yaw := 0.0
var pitch := -0.05
var led := false
var pace := 5.0


func _ready() -> void:
	var out := ".farm/reins"
	var coat := "white"
	var guns: Array = [Ep2ArmoryState.WIN, Ep2ArmoryState.TOMMY, Ep2ArmoryState.SHOT, Ep2ArmoryState.MP18, Ep2ArmoryState.BUFF,
		Ep2ArmoryState.BORCH, Ep2ArmoryState.REM, Ep2ArmoryState.BOW]
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv[0] == "out": out = kv[1]
		if kv[0] == "coat": coat = kv[1]
		if kv[0] == "guns": guns = Array(kv[1].split(","))
		if kv[0] == "led": led = true
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(960, 540)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.74, 0.86)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.95, 0.88, 0.8)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, 60, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(160, 160)
	ground.mesh = plane
	ground.material_override = Ep2GoldTown._tex_mat("tex_desert.jpg", Color(1, 0.95, 0.88), 0.25)
	add_child(ground)
	horse = Node3D.new()
	add_child(horse)
	var model: Node3D = (load(Ep2TownLife.HORSE) as PackedScene).instantiate()
	model.rotation.y = -PI * 0.5
	horse.add_child(model)
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	for clip in anim.get_animation_list(): anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	HORSE_GAIT.install(anim)
	Ep2HorseCoat.apply(horse, coat)
	Ep2HorseTack.put_on(horse)
	eye = Camera3D.new()
	eye.fov = 78
	add_child(eye)
	vm = Ep2Viewmodel.new()
	add_child(vm)
	vm.bind_armory(Ep2ArmoryState.post_hideout())
	vm.attach(eye)
	vm.set_world_shadows(false)
	vm.set_own_light(Ep2SharedFacts.VM_KEY_ENERGY, sun)
	vm.armory = null
	hand = Ep2ReinHand.new()
	hand.build()
	add_child(hand)
	var beside := Camera3D.new()
	beside.fov = 45
	add_child(beside)
	if led: pace = 0.0
	for id in guns:
		vm._ensure_armory_gun(id)
		for v in vm._weapon_views.values(): v.visible = false
		vm.rifle = vm._weapon_views[id]
		vm._active_id = id
		hand.hold = 0.0
		vm.one_handed = false
		await _run(20)
		await _snap(eye, "%s/%s_eye.png" % [out, id])
		if id != guns[0]: continue
		pitch = -0.55
		await _run(2)
		await _snap(eye, "%s/%s_down.png" % [out, id])
		pitch = -0.05
		beside.look_at_from_position(Vector3(2.6, 2.2, 1.6), Vector3(0, 1.6, 0.2))
		await _snap(beside, "%s/%s_left.png" % [out, id])
		beside.look_at_from_position(Vector3(-2.6, 2.2, 1.8), Vector3(0, 1.6, 0.2))
		await _snap(beside, "%s/%s_right.png" % [out, id])
	get_tree().quit()


func _run(frames: int) -> void:
	# nothing is drawn between pictures: run with --fixed-fps 30, and take this out if GPU particles ever come into the scene
	RenderingServer.render_loop_enabled = false
	for i in frames:
		HORSE_GAIT.drive(anim, pace)
		eye.position = Vector3(0, 2.18, 0) if not led else Vector3(1.0, 1.55, 2.3)
		eye.look_at(eye.position + Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)))
		vm.step(DT, false, false, 0.0)
		vm.rifle.visible = true
		hand.step(DT, horse, led, vm, eye, yaw)
		await get_tree().process_frame


func _snap(cam: Camera3D, path: String) -> void:
	cam.current = true
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	eye.current = true
