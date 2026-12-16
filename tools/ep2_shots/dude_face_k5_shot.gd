extends Node3D
## FIX THE SHIT 5 K5 (founder 2026-12-15, image5: "Dude's face is still fucked scarred"). H1 (2026-12-13) was judged on 0.75 m
## close-ups (tools/ep2_shots/dude_face_shot.tscn); the founder sees Dude from where the player stands: the game camera (68 deg FOV,
## eye 1.55 m) at the conversation distance and while walking up, under the yard's hard midday sun. This shot is that: the same
## Ep2TownFolk setup the stable yard uses (Ep2StableYard._build_actor -> Ep2TownFolk.setup), 1280x600 like his screenshots,
## Dude at 1.6 m, 3 m and 5 m, plus a 2x crop of the face at each distance (what the founder circles).
##   xvfb-run -a -s "-screen 0 1280x720x24" <godot> --rendering-method gl_compatibility --resolution 1280x600 \
##     --path . res://tools/ep2_shots/dude_face_k5_shot.tscn -- out=.farm/k5/after
const DUDE := "res://src/episode2/assets/town/dude_stable_owner.glb"


func _ready() -> void:
	var out := ".farm/k5"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="): out = arg.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.86, 0.72, 0.5)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.72, 0.55)
	env.environment.ambient_light_energy = 0.55
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 20, 0)          # high, warm, from in front of him (behind the player): image5 is lit from the front
	sun.light_color = Color(1.0, 0.9, 0.75)
	sun.light_energy = 1.6
	sun.shadow_enabled = OS.get_cmdline_user_args().find("noshadow") < 0
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.72, 0.5, 0.3)
	ground.material_override = gm
	add_child(ground)
	if OS.get_cmdline_user_args().find("nolod") >= 0:      # diagnosis: full-detail mesh at every distance (no automatic LOD)
		get_viewport().mesh_lod_threshold = 0.0
	var folk := Ep2TownFolk.new()
	add_child(folk)
	folk.setup(DUDE, 1.84)
	folk.hold_clip("idle")
	if OS.get_cmdline_user_args().find("noseam") < 0:      # the yard's own pass (Ep2StableYard._build_actor); `noseam` = before K5
		print("DUDE_K5_SHOT seam-lit surfaces ", Ep2SeamLight.apply(folk))
	if OS.get_cmdline_user_args().find("uvdebug") >= 0:    # diagnosis: unlit UV colours (r = u, g = v) - which atlas texel lands where
		var sh := Shader.new()
		sh.code = "shader_type spatial; render_mode unshaded, cull_disabled; void fragment() { ALBEDO = vec3(UV.x, UV.y, FRONT_FACING ? 0.0 : 1.0); }"
		var um := ShaderMaterial.new()
		um.shader = sh
		for mi in folk.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = um
	if OS.get_cmdline_user_args().find("iddebug") >= 0:    # diagnosis: unlit vertex ids (6 bits per channel) - which vertices draw a pixel
		var sh2 := Shader.new()
		sh2.code = "shader_type spatial; render_mode unshaded, cull_disabled; varying flat int vid; void vertex() { vid = VERTEX_ID; } void fragment() { ALBEDO = vec3(float(vid % 64), float((vid / 64) % 64), float(vid / 4096)) / 63.0; }"
		var im2 := ShaderMaterial.new()
		im2.shader = sh2
		for mi in folk.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = im2
	if OS.get_cmdline_user_args().find("nonormal") >= 0:   # diagnosis: the normal map off
		for mi in folk.find_children("*", "MeshInstance3D", true, false):
			var mn := mi as MeshInstance3D
			for k in mn.get_surface_override_material_count():
				var sm := mn.get_surface_override_material(k) as ShaderMaterial
				if sm != null: sm.set_shader_parameter("use_normal_tex", false)
	if OS.get_cmdline_user_args().find("nmdebug") >= 0:    # diagnosis: unlit normal-map texels (and the tangent frame's health in blue)
		var sh3 := Shader.new()
		sh3.code = "shader_type spatial; render_mode unshaded, cull_disabled; uniform sampler2D nt : hint_normal; void fragment() { vec3 t = texture(nt, UV).rgb; ALBEDO = vec3(t.rg, length(TANGENT) > 0.2 && abs(dot(normalize(TANGENT), NORMAL)) < 0.7 ? 1.0 : 0.0); }"
		for mi in folk.find_children("*", "MeshInstance3D", true, false):
			var mn2 := mi as MeshInstance3D
			for k in mn2.get_surface_override_material_count():
				var sm2 := mn2.get_surface_override_material(k) as ShaderMaterial
				if sm2 != null and sm2.get_shader_parameter("normal_tex") != null:
					var dm := ShaderMaterial.new()
					dm.shader = sh3
					dm.set_shader_parameter("nt", sm2.get_shader_parameter("normal_tex"))
					mn2.set_surface_override_material(k, dm)
	if OS.get_cmdline_user_args().find("magenta") >= 0:    # diagnosis: the K5 face backing (surface 2) in flat magenta - where it shows
		var mm := StandardMaterial3D.new()
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm.albedo_color = Color(1, 0, 1)
		mm.cull_mode = BaseMaterial3D.CULL_DISABLED
		for mi in folk.find_children("*", "MeshInstance3D", true, false):
			var m3 := mi as MeshInstance3D
			if m3.mesh != null and m3.mesh.get_surface_count() > 2: m3.set_surface_override_material(2, mm)
	if OS.get_cmdline_user_args().find("flat") >= 0:       # diagnosis: geometry only (no texture), to tell a UV/texture fault from a mesh fault
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(0.8, 0.66, 0.55)
		fm.cull_mode = BaseMaterial3D.CULL_DISABLED
		if OS.get_cmdline_user_args().find("cullback") >= 0: fm.cull_mode = BaseMaterial3D.CULL_BACK
		if OS.get_cmdline_user_args().find("cullfront") >= 0: fm.cull_mode = BaseMaterial3D.CULL_FRONT
		for mi in folk.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = fm
			for k in (mi as MeshInstance3D).get_surface_override_material_count(): (mi as MeshInstance3D).set_surface_override_material(k, null)
	var cam := Camera3D.new()
	cam.fov = 68.0
	add_child(cam)
	cam.current = true
	for i in 20: await get_tree().process_frame
	var head := _head(folk)
	var fwd: Vector3 = folk.global_transform.basis.z.normalized()
	var dists := [1.6, 3.0, 5.0]
	if OS.get_cmdline_user_args().find("close") >= 0:      # diagnosis: one 0.7 m look, the face filling the frame
		dists = [0.7]
	for dist in dists:
		var p: Vector3 = folk.global_position + fwd * dist
		cam.global_position = Vector3(p.x, 1.55, p.z)
		cam.look_at(head + Vector3(0, -0.35 if dist > 1.0 else -0.05, 0), Vector3.UP)
		for i in 6: await get_tree().process_frame
		var img := get_viewport().get_texture().get_image()
		var tag := "d%02d" % int(round(dist * 10))
		img.save_png("%s/%s_full.png" % [out, tag])
		# the face, cropped round its projected position and blown up 4x nearest (the pixels he actually sees)
		var c: Vector2 = cam.unproject_position(head) * (float(img.get_width()) / get_viewport().get_visible_rect().size.x)
		var half := int(clamp(90.0 / dist, 14.0, 80.0))
		var r := Rect2i(int(c.x) - half, int(c.y) - half, half * 2, half * 2)
		var face := img.get_region(r)
		face.resize(320, 320, Image.INTERPOLATE_NEAREST)
		face.save_png("%s/%s_face.png" % [out, tag])
		print("DUDE_K5_SHOT ", tag, " head px ", c)
	get_tree().quit()


func _head(folk: Node) -> Vector3:
	for sk in folk.find_children("*", "Skeleton3D", true, false):
		var s: Skeleton3D = sk
		for b in s.get_bone_count():
			if s.get_bone_name(b).to_lower().contains("head") and not s.get_bone_name(b).to_lower().contains("top"):
				return s.global_transform * s.get_bone_global_pose(b).origin + Vector3(0, 0.06, 0)
	return folk.global_position + Vector3(0, 1.7, 0)
