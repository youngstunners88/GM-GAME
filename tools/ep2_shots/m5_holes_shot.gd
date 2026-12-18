extends Node
## FIX THE SHIT 7 M5: render each body on a flat magenta backdrop from six sides (and close in), then count the backdrop pixels that are
## ENCLOSED by the body (not reachable from the frame's edge): a tear you can see through. Real renderer:
##   xvfb-run -a godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --resolution 640x640 \
##     --path . res://tools/ep2_shots/m5_holes_shot.tscn -- out=<dir> [single=1]
const BODIES := ["res://src/episode2/extras/road_cart/donkey.glb", "res://src/episode2/extras/road_cart/farmer.glb",
	"res://src/episode2/extras/folk/utah_armory2.glb", "res://src/episode2/extras/lake/logan.glb", "res://src/episode2/assets/town/cowboy.glb",
	"res://src/episode2/assets/town/dude_stable_owner.glb", "res://src/episode2/extras/people/hotel_daisy.glb",
	"res://src/episode2/extras/people/previous_sheriff/sheriff_walk.glb", "res://src/episode2/extras/people/minister_mike_dean.glb",
	"res://src/episode2/extras/people/hotel_scarlett.glb", "res://src/episode2/assets/town/horse.glb", "res://src/episode2/assets/town/cowboy_duel.glb",
	"res://src/episode2/extras/river_assets/hammer_rifleman.glb", "res://src/episode2/extras/people/auction_gothic.glb"]
var _out := ""
var _single := false
var _list: Array = []


static func enclosed(img: Image) -> int:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var bg := PackedByteArray()
	bg.resize(w * h)
	for y in h:
		for x in w:
			var c: Color = img.get_pixel(x, y)
			bg[y * w + x] = 1 if (c.r > 0.85 and c.b > 0.85 and c.g < 0.2) else 0
	var seen := PackedByteArray()
	seen.resize(w * h)
	var stack: Array[int] = []
	for x in w:
		stack.append(x)
		stack.append((h - 1) * w + x)
	for y in h:
		stack.append(y * w)
		stack.append(y * w + w - 1)
	while not stack.is_empty():
		var i: int = stack.pop_back()
		if seen[i] == 1 or bg[i] == 0:
			continue
		seen[i] = 1
		var x: int = i % w
		var y: int = i / w
		if x > 0: stack.append(i - 1)
		if x < w - 1: stack.append(i + 1)
		if y > 0: stack.append(i - w)
		if y < h - 1: stack.append(i + w)
	var n: int = 0
	for i in w * h:
		if bg[i] == 1 and seen[i] == 0:
			n += 1
	return n


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a == "single=1": _single = true
		if a.begins_with("list="): _list = FileAccess.open(a.substr(5), FileAccess.READ).get_as_text().strip_edges().split("\n")
	if _out != "": DirAccess.make_dir_recursive_absolute(_out)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(1, 0, 1)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.6)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 40.0
	add_child(cam)
	cam.current = true
	for p0 in (_list if not _list.is_empty() else BODIES):
		var p: String = p0 if str(p0).begins_with("res://") else "res://" + str(p0).strip_edges()
		if not ResourceLoader.exists(p):
			continue
		var n: Node3D = (load(p) as PackedScene).instantiate() as Node3D
		add_child(n)
		if _single:
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				for si in (mi as MeshInstance3D).mesh.get_surface_count():
					var m := ((mi as MeshInstance3D).get_active_material(si) as BaseMaterial3D).duplicate() as BaseMaterial3D
					m.cull_mode = BaseMaterial3D.CULL_BACK
					(mi as MeshInstance3D).set_surface_override_material(si, m)
		var bb := AABB()
		var first := true
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var b: AABB = (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
			bb = b if first else bb.merge(b)
			first = false
		var c: Vector3 = bb.get_center()
		var r: float = bb.size.length() * 0.5
		var total: int = 0
		var worst: int = 0
		var views: Array = []
		for k in 6:
			var ang: float = TAU * k / 6.0
			cam.position = c + Vector3(sin(ang), 0.25, cos(ang)).normalized() * r / sin(deg_to_rad(20.0)) * 1.02
			cam.look_at(c)
			for f in 3:
				await RenderingServer.frame_post_draw
			var img: Image = get_viewport().get_texture().get_image()
			var e: int = enclosed(img)
			total += e
			worst = maxi(worst, e)
			views.append(e)
			if _out != "" and k % 2 == 0:
				img.save_png("%s/%s_%d.png" % [_out, p.get_file().get_basename(), k])
		print("M5_HOLES %-28s total %6d worst %5d views %s" % [p.get_file(), total, worst, str(views)])
		n.queue_free()
		await get_tree().process_frame
	get_tree().quit()
