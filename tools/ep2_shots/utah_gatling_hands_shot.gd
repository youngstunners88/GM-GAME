extends Node
## Utah's hands at the Gatling, close up, through the game's own introduction: waiting, laying the gun, cranking and standing beside it.
##   godot --rendering-driver opengl3 --path . res://tools/ep2_shots/utah_gatling_hands_shot.tscn -- out=DIR [mesh=/abs/other_utah.glb]
## mesh= draws another build's mesh on the same skeleton, for a before/after.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
var _out := ".farm/utah_gatling"
var _mesh := ""
var _c: GoldTownChamber = null
var _cam: Camera3D = null


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a.begins_with("mesh="): _mesh = a.substr(5)
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = Vector2i(900, 700)
	_c = TOWN.instantiate()
	add_child(_c)
	_c.setup(0, [], 0)
	await get_tree().process_frame
	_c.set_process(false)
	_c.set_physics_process(false)
	if _mesh != "": _swap_mesh()
	_cam = Camera3D.new()
	_cam.fov = 40.0
	_cam.near = 0.03
	add_child(_cam)
	var intro: Ep2ArmoryIntro = _c.get_intro()
	_c._player_pos = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	_c._advance_to(GoldTownChamber.Beat.ARMORY)
	_until(func(): return intro.stage == Ep2ArmoryIntro.Stage.GATLING_WAIT, 160.0)
	_run(1.0)
	await _shots("1_wait")
	_c._player_pos = _c.get_gatling().stand_position() + Vector3(2.2, 0.0, 2.0)
	_until(func(): return intro.stage == Ep2ArmoryIntro.Stage.GATLING_DEMO, 20.0)
	_run(2.0)
	await _shots("2_lay")
	_until(func(): return _c.get_gatling().shots_fired > 2, 60.0)
	await _shots("3_crank")
	_until(func(): return intro.stage == Ep2ArmoryIntro.Stage.GATLING_OFFER, 60.0)
	_run(4.0)
	await _shots("4_beside")
	print("UTAH_GATLING_HANDS done ", _out)
	get_tree().quit()


func _swap_mesh() -> void:
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(_mesh, st) != OK: return
	var other: Node = doc.generate_scene(st)
	var from: MeshInstance3D = other.find_children("*", "MeshInstance3D", true, false)[0]
	for to: MeshInstance3D in _c.get_utah().model.find_children("*", "MeshInstance3D", true, false):
		if to.skin != null:
			to.mesh = from.mesh
			print("UTAH_GATLING_HANDS mesh swapped")
	other.free()


func _run(s: float) -> void:
	for i in int(s * 60.0): _c.step(1.0 / 60.0)


func _until(cond: Callable, seconds: float) -> void:
	for i in int(seconds * 60.0):
		if cond.call(): return
		_c.step(1.0 / 60.0)


func _shots(tag: String) -> void:
	var u: Ep2TownFolk = _c.get_utah()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(u.model)
	for i in 3: await RenderingServer.frame_post_draw
	var f: Vector3 = u.global_basis.z.normalized()
	await _grab(tag + "_body", u.global_position + Vector3.UP * 1.1, f * 2.2 + u.global_basis.x.normalized() * 1.4 + Vector3.UP * 0.3)
	for side in ["Right", "Left"]:
		var h: int = Ep2SharpsCase.SOLVE._find(sk, side + "Hand")
		var at: Vector3 = sk.global_transform * sk.get_bone_global_pose(h).origin
		var out: Vector3 = u.global_basis.x.normalized() * (1.0 if side == "Left" else -1.0)
		var raised: bool = at.y - u.global_position.y > 1.1
		var from: Vector3 = out * 0.7 - f * 0.5 + Vector3.UP * 0.6 if raised else out + f * 0.4 + Vector3.UP * 0.35
		await _grab(tag + "_" + side.to_lower(), at + (f * 0.08 if raised else Vector3.DOWN * 0.04), from.normalized() * 0.55)
	print("UTAH_GATLING_HANDS ", tag, " clip=", u.current_clip(), " stage=", _c.get_intro().stage)


func _grab(shot: String, at: Vector3, off: Vector3) -> void:
	_cam.current = true
	_cam.look_at_from_position(at + off, at)
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, shot])
