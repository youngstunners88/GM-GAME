extends Node3D
## G3 (FIX THE SHIT 2): every Borchardt file in the repo, side by side from his right side at one scale (each fitted to the same length),
## so the "real version" can be picked by eye: the C93's toggle lock over the grip and a magazine in the grip, NO revolver cylinder.
##   xvfb-run -a godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/g3_borchardt_board.tscn -- out=<png>
const FILES := ["res://src/episode2/extras/armory/borchardt_c93.glb", "res://src/episode2/extras/armory/showcase/borchardt.glb",
	"res://src/episode2/extras/armory/showcase/borchardt_held.glb", "res://src/episode2/extras/armory/meshy/borchardt.glb"]

func _ready() -> void:
	var out := "/tmp/g3.png"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	get_viewport().size = Vector2i(1600, 900)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.82, 0.82, 0.8)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.7, 0.7)
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0.0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.0
	cam.position = Vector3(0, 0, 10)
	add_child(cam)
	cam.make_current()
	for i in FILES.size():
		var row: int = i / 2
		var col: int = i % 2
		var centre := Vector3(-1.2 + col * 2.4, 1.1 - row * 2.2, 0)
		if not ResourceLoader.exists(FILES[i]): continue
		var g: Node3D = (load(FILES[i]) as PackedScene).instantiate()
		var holder := Node3D.new()
		add_child(holder)
		holder.add_child(g)
		var box := AABB()
		var first := true
		for m in g.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = m
			var bb: AABB = (holder.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb()
			box = bb if first else box.merge(bb)
			first = false
		var longest: float = maxf(box.size.x, box.size.z)
		var s: float = 2.0 / maxf(longest, 0.001)
		# side view: the barrel along screen X
		holder.rotation.y = -PI * 0.5 if box.size.z > box.size.x else 0.0
		holder.scale = Vector3.ONE * s
		await get_tree().process_frame
		var b2 := AABB()
		first = true
		for m in g.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = m
			var bb: AABB = mi.global_transform * mi.get_aabb()
			b2 = bb if first else b2.merge(bb)
			first = false
		holder.position = centre - b2.get_center()
		print("G3 %s size %s (m, as imported)" % [FILES[i].get_file() if i != 1 else "showcase/borchardt.glb", str(box.size.snapped(Vector3.ONE * 0.001))])
		var l := Label3D.new()
		l.text = FILES[i].replace("res://src/episode2/extras/armory/", "")
		l.font_size = 48
		l.pixel_size = 0.004
		l.modulate = Color.BLACK
		l.position = centre + Vector3(0, -0.95, 0.5)
		add_child(l)
	for k in 8:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out)
	get_tree().quit(0)
