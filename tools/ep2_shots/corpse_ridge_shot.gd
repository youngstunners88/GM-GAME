extends Node
## J9 evidence (founder 2026-12-14): the shot ridge rifleman seen from the ridge road, at the founder's spot (the climb to the crest at the
## lake end, ridge:3), and the man on the lip from the side. Real chamber, real renderer:
##   SHOT_OUT=/tmp/x xvfb-run -a godot --rendering-method gl_compatibility res://tools/ep2_shots/corpse_ridge_shot.tscn
var c: RiverCoverChamber
var vp: SubViewport
var out: String


func _ready() -> void:
	out = OS.get_environment("SHOT_OUT")
	if out.is_empty(): out = OS.get_user_data_dir().path_join("corpse_ridge_shot")
	DirAccess.make_dir_recursive_absolute(out)
	vp = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	c = load("res://src/episode2/chamber/river_cover.tscn").instantiate() as RiverCoverChamber
	vp.add_child(c)
	c.set_physics_process(false)
	c.debug_no_ranged = true
	c.bind_armory(Ep2ArmoryState.post_hideout())
	c.setup(0, [], 0)
	for i in 10: c.step(1.0 / 30.0)
	var w: Dictionary = c.get_watchers()[3]
	var f: Ep2TownFolk = w["folk"]
	var at: Vector3 = f.position
	var cam: Vector3 = (c.ridge_nearest(Vector3(-32.0, 0.0, -92.0))[0] as Vector3)
	# he turns on Lil Blunt coming up the road, and is shot
	f.face_yaw(atan2(cam.x - at.x, cam.z - at.z))
	f.rotation.y = f.facing
	c.damage_watcher(w, false)
	for i in 75:
		c._step_watchers(1.0 / 30.0)
	await shot("j9_ridge_crest", cam, at + Vector3(0, 0.4, 0))
	await shot("j9_ridge_mid", (c.ridge_nearest(at + Vector3(0, 0, -14.0))[0] as Vector3), at + Vector3(0, 0.2, 0))
	await shot("j9_ridge_close", (c.ridge_nearest(at + Vector3(0, 0, -4.5))[0] as Vector3), at + Vector3(0, 0.0, 0))
	print("CORPSE_RIDGE_SHOT done ", out)
	get_tree().quit()


func shot(label: String, ground: Vector3, focus: Vector3) -> void:
	c._player_pos = ground
	c._ground_y = ground.y
	var eye: Vector3 = ground + Vector3(0, c.eye_height, 0)
	var d: Vector3 = focus - eye
	c._look_yaw = atan2(d.x, d.z)
	c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	c._update_camera(0)
	c._sync_visuals()
	for frame in 4: await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_jpg(out.path_join(label + ".jpg"), 0.88)
