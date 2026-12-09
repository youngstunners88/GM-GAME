extends Node
## FIX THE SHIT 2 G10 evidence: a Sharps man and a Winchester man on the Day-88 ridge, low ready and aimed, and a dead Sharps man's drop.
##   SHOT_OUT=/tmp/x xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy \
##     --resolution 1280x720 res://tools/ep2_shots/g10_ridge_guns_shot.tscn
var c: RiverCoverChamber
var vp: SubViewport
var cam: Camera3D
var out: String


func _ready() -> void:
	out = OS.get_environment("SHOT_OUT")
	if out.is_empty(): out = OS.get_user_data_dir().path_join("g10_ridge_guns")
	DirAccess.make_dir_recursive_absolute(out)
	vp = SubViewport.new()
	vp.size = Vector2i(960, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.purchase_sniper("btc")
	c = load("res://src/episode2/chamber/river_cover.tscn").instantiate() as RiverCoverChamber
	vp.add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	cam = Camera3D.new()
	cam.fov = 38.0
	vp.add_child(cam)
	cam.current = true
	await _frames(6)
	var ws: Array = c.get_watchers()
	print("G10SHOT watchers ", ws.size())
	if OS.get_cmdline_user_args().has("bare"):      # debug: the GLB on its own beside him
		var f0: Ep2TownFolk = ws[0]["folk"]
		var bare: Node3D = (load(Ep2HammerLoadout.SHARPS_MODEL) as PackedScene).instantiate()
		vp.add_child(bare)
		bare.global_position = f0.global_position + Vector3.UP * 1.2 + Vector3(0, 0, 6.0)
		cam.global_position = bare.global_position + Vector3(1.6, 0.3, 0.0)
		cam.look_at(bare.global_position)
		await _frames(3)
		_save("bare")
	for i in [0, 1]:
		var w: Dictionary = ws[i]
		var folk: Ep2TownFolk = w["folk"]
		for pose in ["idle", "draw"]:
			folk.set_pose(pose)
			_frame_on(folk)
			await _frames(3)
			_save("%d_%s_%s" % [i, str(w["gun"]), pose])
	var f0b: Ep2TownFolk = ws[0]["folk"]
	f0b.set_pose("idle")
	var g: Node3D = f0b.model.find_child("HammerSharps", true, false)
	if g != null:
		cam.global_position = f0b.global_position + Vector3(1.2, 1.6, 0.9)
		cam.look_at(f0b.global_position + Vector3(0.4, 1.35, 0.25))
		await _frames(3)
		_save("0_hands_close")
	# the drop: kill the Sharps man (index 0)
	c.damage_watcher(ws[0], true)
	await _frames(4)
	var folk0: Ep2TownFolk = ws[0]["folk"]
	cam.global_position = folk0.global_position + Vector3(2.2, 2.0, 2.2)
	cam.look_at(folk0.global_position + Vector3(0, 0.2, 0))
	await _frames(3)
	_save("0_dead_drop")
	get_tree().quit()


func _frame_on(folk: Ep2TownFolk) -> void:
	var side: Vector3 = Vector3(sin(folk.facing + 1.2), 0.0, cos(folk.facing + 1.2))
	cam.global_position = folk.global_position + side * 3.2 + Vector3.UP * 1.3
	cam.look_at(folk.global_position + Vector3.UP * 1.0)


func _frames(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw


func _save(name: String) -> void:
	vp.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("G10SHOT ", name)
