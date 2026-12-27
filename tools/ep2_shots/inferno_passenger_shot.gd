extends Node
## Inferno's right arm and side as Lil Blunt sees them from the back of the quad on the way into town, and from beside the quad.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --resolution 1280x720 --path . \
##       res://tools/ep2_shots/inferno_passenger_shot.tscn -- out=<dir> [left=<metres before the end of the ride>]
const WOODS := preload("res://src/episode2/chamber/woods_quad.tscn")
const DT := 1.0 / 60.0


func _ready() -> void:
	var out := ".farm/passenger"
	var left := 30.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("left="): left = float(a.substr(5))
	DirAccess.make_dir_recursive_absolute(out)
	var w: WoodsQuadChamber = WOODS.instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.set_physics_process(false)
	w.debug_invulnerable = true
	await get_tree().process_frame
	get_viewport().disable_3d = true
	w._beat = w.Beat.RIDE
	w._begin_ride()
	w._bull_ride_cd = 1e9
	for i in 30:
		w.step(DT)
		await get_tree().process_frame
	w._ride_s = w._ride_total - left
	w._quad_yaw = float(w._ride_sample(w._ride_s)[1])
	w.quad_posture = Ep2TownQuad.QuadPosture.CRUISE
	for i in 150:
		w.step(DT)
		await get_tree().process_frame
	get_viewport().disable_3d = false
	for look in [["ahead", 0.0, -0.05], ["arm", -0.10, -0.22], ["his_left", 0.35, -0.1], ["down", 0.0, -0.45]]:
		w._look_yaw = w._quad_yaw + float(look[1])
		w._look_pitch = float(look[2])
		for i in 8:
			w._update_camera(DT)
			await get_tree().process_frame
		await _save("%s/seat_%s.png" % [out, look[0]])
	var cam := Camera3D.new()
	cam.near = 0.05
	add_child(cam)
	var b: Transform3D = w._quad.global_transform
	var arm: Vector3 = w._bull.skeleton.global_transform * w._bull.skeleton.get_bone_global_pose(w._bull.skeleton.find_bone("RightArm")).origin
	var larm: Vector3 = w._bull.skeleton.global_transform * w._bull.skeleton.get_bone_global_pose(w._bull.skeleton.find_bone("LeftArm")).origin
	for v in [["behind", Vector3(-0.3, 0.15, -1.6), arm], ["behind_low", Vector3(-0.5, -0.5, -1.3), arm], ["side", Vector3(-1.8, 0.1, 0.0), arm], ["front", Vector3(-0.9, 0.0, 1.6), arm],
			["left_behind", Vector3(0.3, 0.15, -1.6), larm], ["left_side", Vector3(1.8, 0.1, 0.0), larm]]:
		cam.fov = 45.0
		cam.look_at_from_position(v[2] + b.basis.orthonormalized() * v[1], v[2] - Vector3.UP * 0.15)
		cam.make_current()
		for i in 3:
			cam.make_current()
			await get_tree().process_frame
		await _save("%s/%s.png" % [out, v[0]])
	get_tree().quit()


func _save(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
