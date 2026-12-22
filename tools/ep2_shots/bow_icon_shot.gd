extends Node
## The bow's selector card: the bow as Lil Blunt holds it, drawn, from its side (arrow to the left), 640 x 320 on a transparent ground.
##   godot --rendering-driver opengl3 --path . res://tools/ep2_shots/bow_icon_shot.tscn -- out=<png> [draw=0.85] [roll=-55]
const SS := 3                          # drawn this many times larger, then scaled down


func _ready() -> void:
	var out := "res://src/episode2/assets/weapons/armory/bow_icon.png"
	var draw := 0.85
	var roll := -55.0
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=", true, 1)
		match kv[0]:
			"out": out = kv[1]
			"draw": draw = float(kv[1])
			"roll": roll = float(kv[1])
	var vp := SubViewport.new()
	vp.size = Vector2i(640, 320) * SS
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.9, 0.92, 0.95)
	env.ambient_light_energy = 0.8
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.7, 1.1, 0.0)
	sun.light_energy = 1.3
	vp.add_child(sun)
	var bow: Node3D = Ep2BowView.make(true)
	vp.add_child(bow)
	Ep2BowView._pose_founder(bow, draw, 1.0, 9.0, 0.0)
	for arm in bow.find_children("ForearmSkin", "", true, false):      # on the cards his arms end behind the bracer
		(arm as Node3D).visible = false
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.near = 0.05
	cam.far = 8.0
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(2.7, 0.25, -1.7), Vector3.ZERO)
	cam.rotate_object_local(Vector3.BACK, deg_to_rad(roll))
	var inv: Transform3D = cam.global_transform.affine_inverse()
	var lo := Vector2(INF, INF)
	var hi := -lo
	for n in bow.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var bb: AABB = mi.get_aabb()
		for i in 8:
			var p: Vector3 = inv * (mi.global_transform * bb.get_endpoint(i))
			lo = lo.min(Vector2(p.x, p.y))
			hi = hi.max(Vector2(p.x, p.y))
	var mid: Vector2 = (lo + hi) * 0.5
	cam.global_position += cam.global_basis.x * mid.x + cam.global_basis.y * mid.y
	cam.size = maxf(hi.y - lo.y, (hi.x - lo.x) * 0.5) * 1.04
	cam.current = true
	for i in 6:
		await RenderingServer.frame_post_draw
	var px: float = cam.size / float(vp.size.y)                        # then fitted to the pixels really drawn
	var used: Rect2i = vp.get_texture().get_image().get_used_rect()
	var off: Vector2 = Vector2(used.get_center()) - Vector2(vp.size) * 0.5
	cam.global_position += (cam.global_basis.x * off.x - cam.global_basis.y * off.y) * px
	cam.size = maxf(used.size.y, used.size.x * 0.5) * px * 1.03
	for i in 6:
		await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	img.resize(640, 320, Image.INTERPOLATE_LANCZOS)
	img.save_png(out)
	print("BOW_ICON ", out, " size ", cam.size)
	get_tree().quit()
