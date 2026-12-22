extends Node3D
## Close-ups of Utah's face in the game renderer, in several clips, saved to the folder given after "--".

const MODEL := "res://src/episode2/extras/folk/utah_armory2.glb"
const SHOTS := [["Idle", 0.0], ["Idle", 4.2], ["Talk", 1.0], ["GroundedWalk", 0.4], ["HandOver", 2.9]]

func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "user://"
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.25, 0.25, 0.27)
	env.environment.ambient_light_color = Color(0.55, 0.55, 0.58)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	sun.light_energy = 1.4
	add_child(sun)
	var utah: Node3D = (load(MODEL) as PackedScene).instantiate()
	add_child(utah)
	var player: AnimationPlayer = utah.find_child("AnimationPlayer", true, false)
	var skel: Skeleton3D = utah.find_child("Skeleton3D", true, false)
	var cam := Camera3D.new()
	cam.fov = 22.0
	add_child(cam)
	cam.make_current()
	var head_bone := skel.find_bone("mixamorig_Head")
	if head_bone < 0:
		head_bone = skel.find_bone("mixamorig:Head")
	for shot in SHOTS:
		var clip: String = shot[0]
		if not player.has_animation(clip):
			print("[utah_face] no clip ", clip)
			continue
		player.play(clip)
		player.seek(float(shot[1]), true)
		player.advance(0.0)
		await get_tree().process_frame
		var head: Transform3D = skel.global_transform * skel.get_bone_global_pose(head_bone)
		var face := head.origin + Vector3.UP * 0.03
		for side in [0.0, 35.0]:
			var turn: Basis = skel.get_bone_global_pose(head_bone).basis * skel.get_bone_global_rest(head_bone).basis.inverse()
			var fwd: Vector3 = (skel.global_basis * (turn * Vector3.BACK)).normalized().rotated(Vector3.UP, deg_to_rad(side))
			cam.global_position = face + fwd * 0.95 + Vector3.UP * 0.02
			cam.look_at(face, Vector3.UP)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			img.save_png("%s/%s_%s_%d.png" % [out, clip, str(shot[1]), int(side)])
	print("[utah_face] done")
	get_tree().quit()
