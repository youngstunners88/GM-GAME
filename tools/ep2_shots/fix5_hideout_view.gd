extends Node
## FIX THE SHIT 5 K2: the hideout from the founder's image1 angle (entrance, looking down the room to the Fort Knox door), with the
## room's solid footprints drawn on the floor (red rings) so the box Inferno walked through can be named.
## xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --rendering-method gl_compatibility --resolution 1280x720 \
##   res://tools/ep2_shots/fix5_hideout_view.tscn -- out=<png> rings=1
func _ready() -> void:
	var args: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=")
		if kv.size() == 2: args[kv[0]] = kv[1]
	var c = load("res://src/episode2/chamber/smelting_facility.tscn").instantiate()
	add_child(c)
	c.intro_film = false
	c.setup(0, [], 0)
	for i in 30: await get_tree().process_frame
	c._fps = true
	c._player_pos = Vector3(0.6, 0.0, -1.5)
	c._look_yaw = 0.0
	c._look_pitch = -0.12
	if c.has_method("_update_camera"): c._update_camera(0.0)
	if args.get("rings", "0") == "1":
		for b in c._blockers:
			var ring := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = float(b[1]) - 0.04
			tm.outer_radius = float(b[1])
			ring.mesh = tm
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color(1, 0, 0)
			ring.material_override = m
			ring.position = Vector3((b[0] as Vector2).x, 0.05, (b[0] as Vector2).y)
			c._visuals.add_child(ring)
	for i in 20: await get_tree().process_frame
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png(args.get("out", "/tmp/hideout.png"))
	print("SAVED ", args.get("out", ""), " blockers ", c._blockers.size())
	for b in c._blockers: print("BLOCKER ", b)
	get_tree().quit()
