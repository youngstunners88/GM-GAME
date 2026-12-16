extends Node3D
## FIX THE SHIT 5 K1 (founder 2026-12-15, image7: "The consistency of the texture on inferno is troublesome"): Inferno alone,
## lit evenly (a soft key + fill, no hideout glow), through the SAME Ep2Actor setup and material pass the rooms use
## (Ep2Interlude._fix_bull_materials), turned round him in 45 degree steps at shoulder height plus his left arm close up from
## behind-left (image7's angle). Neutral light, so what differs between views is the texture, not the room.
##   xvfb-run -a -s "-screen 0 1280x720x24" <godot> --rendering-method gl_compatibility --resolution 800x800 \
##       --path . res://tools/ep2_shots/inferno_k1_turntable.tscn -- out=.farm/k1/after
const RIG := "res://src/episode2/assets/inferno_bull_rigged.glb"


func _ready() -> void:
	var out := ".farm/k1"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.32, 0.34, 0.38)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.78, 0.74)
	env.environment.ambient_light_energy = 0.7
	add_child(env)
	for r in [Vector3(-40, 30, 0), Vector3(-30, 210, 0)]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = r
		l.light_energy = 0.9
		add_child(l)
	var b := Ep2Actor.new()
	add_child(b)
	b.setup(RIG, SmeltingFacilityChamber.BULL_RIG_H, SmeltingFacilityChamber.BULL_HEIGHT,
		{"walk": SmeltingFacilityChamber.BULL_WALK_CLIP}, ["Idle_02"])
	b.play("Idle_02", 1.0, 0.0)
	Ep2Interlude._fix_bull_materials(b.model)
	var cam := Camera3D.new()
	cam.fov = 38.0
	add_child(cam)
	cam.current = true
	for i in 30: await get_tree().process_frame
	b.set_process(false)
	if b.anim: b.anim.pause()
	var c := Vector3(0, 1.9, 0)
	for deg in [0, 45, 90, 135, 180, 225, 270, 315]:
		var dir := Vector3(0, 0, 1).rotated(Vector3.UP, deg_to_rad(float(deg)))
		cam.global_position = c + dir * 3.4 + Vector3(0, 0.2, 0)
		cam.look_at(c, Vector3.UP)
		for i in 4: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/turn_%03d.png" % [out, deg])
	# image7: behind his left shoulder, a little above, close
	var sh := Vector3(0.55, 2.25, 0)
	for v in [["arm_backleft", Vector3(1.6, 0.35, -1.5)], ["arm_left", Vector3(2.0, 0.1, 0.1)], ["arm_back", Vector3(0.3, 0.3, -2.1)]]:
		cam.global_position = sh + (v[1] as Vector3)
		cam.look_at(sh + Vector3(0, -0.25, 0), Vector3.UP)
		for i in 4: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, v[0]])
	print("K1_TURNTABLE done ", out)
	get_tree().quit()
