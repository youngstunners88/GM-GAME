extends Node
## L3 proof (FIX THE SHIT 6, "the cow is trash. It doesnt move properly and it doesnt even look like a cow"): the rigged Meshy Holstein
## and her friend on their pasture, close up from the road side, at the moments that show the motion: cropping, a hoof shifted, the
## head up to chew and look round, the startle, kicking in the beam, and the friend staring at the sky afterwards.
##   Godot_v4.3 res://tools/ep2_shots/cow_l3_shot.tscn -- out=docs/captures/fix-the-shit-6/l3
var c: GoldTownChamber
var vp: SubViewport
var out := "docs/captures/fix-the-shit-6/l3"
const DT := 1.0 / 60.0


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="): out = arg.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	GameManager.ep2_ufo_cow_done = false
	vp = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	c = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	vp.add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	await get_tree().process_frame
	var u: Ep2UfoAbduction = c._ufo
	u.manual = true
	# from the road side, ~9 m off, eye height: both cows and the hay in frame
	for n in c.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false                  # the proof is the cow, not the HUD
	for n in c.find_children("*Viewmodel*", "Node3D", true, false):
		(n as Node3D).visible = false
	var eye := Vector3(-9.5, 1.5, 1308.0)                   # road side, ~7 m from her, both cows in frame
	var look := (u.COW_AT * 0.65 + u.FRIEND_AT * 0.35) + Vector3(0, 0.75, 0)
	var t := 0.0
	var marks := [[1.0, "01_cropping"], [4.6, "02_hoof_shift"], [10.6, "03_head_up_chewing"], [12.0, "04_looking_round"]]
	for m in marks:
		while t < m[0]:
			u.step(DT)
			u.step_friend(DT)
			t += DT
		await _shot(m[1], eye, look)
	u.begin()
	var show := [[0.9, "05_startled_saucer_overhead"], [3.4, "06_beam_kicking"], [5.2, "07_lifted_kicking"]]
	var st := 0.0
	for m in show:
		while st < m[0]:
			u.step(DT)
			u.step_friend(DT)
			st += DT
		await _shot(m[1], eye + Vector3(1.5, 0, 2.0), u.COW_AT + Vector3(0, 1.0 + u.cow_lift, 0))
	while u.state != "done":
		u.step(DT)
		u.step_friend(DT)
	for i in 60 * 6:
		u.step_friend(DT)
	await _shot("08_friend_watching_the_sky", Vector3(-14.5, 1.3, 1301.5), u.FRIEND_AT + Vector3(0, 1.1, 0))
	# side-on close-up of the friend, the whole silhouette
	await _shot("09_friend_side_close", u.FRIEND_AT + Vector3(-2.2, 1.0, -4.2), u.FRIEND_AT + Vector3(0, 0.9, 0))
	print("COW_L3_SHOT done: state %s, friend %s, pitch %.2f" % [u.state, u.friend_state, u.friend_rig.head_pitch if u.friend_rig else -9.0])
	get_tree().quit()


var _cam: Camera3D = null


## A proof camera of its own in the room's world (the room re-aims the player's camera every frame): same light, no HUD, no gun.
func _shot(label: String, eye_room: Vector3, at_room: Vector3) -> void:
	if _cam == null:
		_cam = Camera3D.new()
		_cam.fov = 50.0
		c.add_child(_cam)
	if eye_room.y == 0.0:
		eye_room.y = 1.6
	_cam.global_position = c._visuals.global_transform * eye_room
	_cam.look_at(c._visuals.global_transform * at_room)
	_cam.make_current()
	for i in 4: await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_jpg(out.path_join(label + ".jpg"), 0.9)
