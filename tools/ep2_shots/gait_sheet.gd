extends Node3D
## Contact sheet of one man's clips, drawn side-on and from the front: a row per clip, eight moments of it.
##   xvfb-run -a godot --path . --resolution 1600x1000 res://tools/ep2_shots/gait_sheet.tscn -- who=Utah clips=Rest,Idle,Walk out=/abs/x view=side
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")

func _ready() -> void:
	var a := {"who": "Utah", "clips": "Rest,Idle,GroundedWalk", "out": "/tmp/gait", "view": "side"}
	for s in OS.get_cmdline_user_args():
		if "=" in s: a[s.get_slice("=", 0)] = s.get_slice("=", 1)
	var rich: bool = a.who == "Rich"
	var clips: PackedStringArray = str(a.clips).split(",")
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.62, 0.66, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.8
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 60, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	for v in str(a.view).split(","):
		var made: Array = []
		for r in clips.size():
			for k in 8:
				var f := Ep2TownFolk.new()
				add_child(f)
				f.setup(Ep2Extras.RICH if rich else Ep2Extras.UTAH, GoldTownChamber.RICH2_HEIGHT if rich else GoldTownChamber.UTAH2_HEIGHT)
				POSE.install(f)
				Ep2StrideWalk.install(f, GoldTownChamber.RICH2_WALK if rich else GoldTownChamber.UTAH2_WALK, GoldTownChamber.ARMORY_STEP)
				var sk: Skeleton3D = f.model.find_children("*", "Skeleton3D", true, false)[0]
				var ap: AnimationPlayer = f.anim_player()
				if clips[r] == "Rest":
					ap.stop()
					for b in sk.get_bone_count(): sk.reset_bone_pose(b)
				elif ap.has_animation(clips[r]):
					ap.stop()
					ap.play(clips[r], 0.0)
					ap.seek(ap.get_animation(clips[r]).length * k / 8.0, true)
					ap.advance(0.0)
					ap.speed_scale = 0.0
				if v == "side":
					f.rotation.y = PI * 0.5
					f.position = Vector3(k * 1.15, -r * 2.0, 0)
				else:
					f.position = Vector3(k * 1.15, -r * 2.0, 0)
				made.append(f)
		cam.size = 2.0 * clips.size() + 0.1
		cam.position = Vector3(3.5 * 1.15, -1.0 * (clips.size() - 1) + 0.95, 12)
		for i in 6: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s_%s.png" % [a.out, a.who, v])
		for f in made: f.free()
	get_tree().quit()
