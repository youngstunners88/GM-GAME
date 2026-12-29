extends Node3D
## A line-up of Hammer's long-gun men in every stance, from the side and from the front, to judge the poses by eye.
## Run: xvfb-run -a godot --rendering-driver opengl3 --path . res://tools/ep2_shots/rifle_stance_shot.tscn -- <outdir>
const GUNMAN := preload("res://src/episode2/actors/ep2_gunman_pose.gd")
const STANCE := preload("res://src/episode2/actors/ep2_rifle_stance.gd")
const CLIPS := ["RifleStand0", "RifleStand30", "RifleKneel0", "RifleKneel30", "RifleDuck", "RifleProne0", "RifleProne20", "RifleProne40", "RifleSlump",
	"PistolStand20", "PistolKneel30", "PistolDuck"]


func _ready() -> void:
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "user://"
	get_window().size = Vector2i(1600, 700)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.68)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 40, 0)
	add_child(sun)
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	floor.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.35, 0.25)
	floor.material_override = mat
	add_child(floor)
	for i in CLIPS.size():
		var folk := Ep2TownFolk.new()
		add_child(folk)
		folk.setup(Ep2HammerLoadout.OUTLAW_MODEL, 1.82, Color.BROWN, false)
		var rig: Dictionary = GUNMAN.install(folk, true)
		var t0: int = Time.get_ticks_usec()
		STANCE.install(folk, rig)
		if i < 2:
			print("install %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
		folk.position = Vector3((i % 6) * 2.6, 0, (i / 6) * -4.0)
		folk.rotation.y = PI * 0.5
		folk.facing = folk.rotation.y
		if not CLIPS[i].begins_with("Pistol"):
			STANCE.hold(folk, rig, Ep2HammerLoadout.long_gun_in_hand(Ep2ArmoryState.BUFF))
		else:
			var river := RiverCoverChamber.new()
			STANCE.hold(folk, rig, river._borchardt(), STANCE.PISTOL_PALM)
			river.free()
		folk.play_clip(CLIPS[i])
	var cam := Camera3D.new()
	cam.fov = 56
	add_child(cam)
	cam.current = true
	for view in [["side", Vector3(6.8, 1.4, 6.0), Vector3(6.8, 0.6, -1.5)], ["left", Vector3(2.2, 1.2, -10.0), Vector3(6.0, 0.6, 0.0)], ["top", Vector3(6.8, 9.0, 4.0), Vector3(6.8, 0.0, -1.6)], ["back", Vector3(6.8, 1.6, -11.0), Vector3(6.8, 0.5, -1.0)]]:
		cam.position = view[1]
		cam.look_at(view[2])
		for k in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/stance_%s.png" % [out, view[0]])
	get_tree().quit()
