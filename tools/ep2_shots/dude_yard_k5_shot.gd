extends Node
## FIX THE SHIT 5 K5 proof: Dude's face in the REAL stable yard (gold_town.tscn, the chamber's own first-person camera, sun and
## sky), from where the player talks to him (1.6 m), walks up (3 m) and first sees him (5 m), front and from his left.
## `before` drops the K5 surface overrides (Ep2SeamLight) so the same frame shows the shipped look.
##   xvfb-run -a -s "-screen 0 1280x720x24" <godot> --rendering-method gl_compatibility --resolution 1280x720 \
##     --path . res://tools/ep2_shots/dude_yard_k5_shot.tscn -- out=.farm/k5/yard [before]
var c: GoldTownChamber
var vp: SubViewport
var out := ".farm/k5/yard"

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="): out = arg.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	vp = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	c = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	vp.add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	await get_tree().process_frame
	var yard: Ep2StableYard = c._stable_yard
	var dude: Ep2TownFolk = null
	for f in yard.actors:
		if String(f.name).findn("dude") >= 0: dude = f
	if dude == null: dude = yard.actors[0]
	if OS.get_cmdline_user_args().has("before"):
		for mi in dude.find_children("*", "MeshInstance3D", true, false):
			for k in (mi as MeshInstance3D).get_surface_override_material_count(): (mi as MeshInstance3D).set_surface_override_material(k, null)
	if OS.get_cmdline_user_args().has("uvdebug"):    # diagnosis: unlit UVs (r = u, g = v, b = 1 on a back face)
		var sh := Shader.new()
		sh.code = "shader_type spatial; render_mode unshaded, cull_disabled; void fragment() { ALBEDO = vec3(fract(UV.x), fract(UV.y), FRONT_FACING ? 0.0 : 1.0); }"
		var um := ShaderMaterial.new()
		um.shader = sh
		for mi in dude.find_children("*", "MeshInstance3D", true, false): (mi as MeshInstance3D).material_override = um
	dude.hold_clip("idle")
	dude.anim_player().advance(0.25)
	var fwd: Vector3 = dude.global_transform.basis.z.normalized()
	var side: Vector3 = fwd.cross(Vector3.UP).normalized()
	var head: Vector3 = dude.global_position + Vector3(0, 1.47, 0)
	for d in [1.6, 3.0, 5.0]:
		for view in ["front", "left"]:
			var dir: Vector3 = fwd if view == "front" else (fwd - side * 0.8).normalized()
			_look(dude.global_position + dir * d, head)
			await _shot("d%02d_%s" % [int(d * 10), view], head)
	print("DUDE_YARD_K5_SHOT done ", dude.name)
	get_tree().quit()

func _look(ground: Vector3, focus: Vector3) -> void:
	c._player_pos = Vector3(ground.x, c._player_pos.y if false else ground.y, ground.z)
	var d: Vector3 = focus - (ground + Vector3(0, c.eye_height, 0))
	c._look_yaw = atan2(d.x, d.z)
	c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	c._update_camera(0)
	c._sync_visuals()

func _shot(label: String, head: Vector3) -> void:
	for i in 4: await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_jpg(out.path_join(label + "_full.jpg"), 0.92)
	var cam := vp.get_camera_3d()
	if cam != null and not cam.is_position_behind(head):
		var p: Vector2 = cam.unproject_position(head)
		var half := int(clamp(95.0 / max(0.5, cam.global_position.distance_to(head)), 40, 200))
		var r := Rect2i(int(p.x) - half, int(p.y) - half, half * 2, half * 2).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
		if r.size.x > 8 and r.size.y > 8:
			var f := img.get_region(r)
			f.resize(360, 360, Image.INTERPOLATE_NEAREST)
			f.save_jpg(out.path_join(label + "_face.jpg"), 0.92)
			if OS.get_cmdline_user_args().has("uvdebug"): f.save_png(out.path_join(label + "_face.png"))
