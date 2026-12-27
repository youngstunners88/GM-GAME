extends Node
## Inferno's boots on the real floors: he walks in the hideout and on the woods trail, seen from low beside him.
##   xvfb-run -a godot --rendering-method gl_compatibility --resolution 700x500 --fixed-fps 60 --path . res://tools/ep2_shots/bull_boots_rooms_shot.tscn -- out=<dir> scene=hideout|woods [from=behind]
var _cam: Camera3D


func _ready() -> void:
	var out := "user://"
	var scene := "hideout"
	var behind := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("scene="): scene = a.substr(6)
		if a == "from=behind": behind = true
	DirAccess.make_dir_recursive_absolute(out)
	_cam = Camera3D.new()
	_cam.near = 0.05
	_cam.fov = 50.0
	add_child(_cam)
	RenderingServer.render_loop_enabled = false       # needs --fixed-fps; drop this switch if GPU particles matter here
	var room: Node3D
	var b: Ep2Actor
	if scene == "hideout":
		var f: SmeltingFacilityChamber = load("res://src/episode2/chamber/smelting_facility.tscn").instantiate()
		f.intro_film = false
		add_child(f)
		f.setup(0, [], 0)
		f.set_physics_process(false)
		await get_tree().process_frame
		f._on_video_film_finished()
		f.debug_skip_lesson()
		for i in 60: f.step(1.0 / 60.0)
		room = f
		b = f.get_bull()
		b.walk_to(b.position + Vector3(0.0, 0.0, -9.0), 2.2)
	else:
		var w: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
		add_child(w)
		w.setup(0, [], 0)
		w.set_physics_process(false)
		w.debug_invulnerable = true
		await get_tree().process_frame
		room = w
		b = w._bull
		b.walk_to(b.position + Vector3(0.0, 0.0, 12.0), 2.2)
	for k in 3:
		for i in 34 + k * 5:
			b.step(1.0 / 60.0)
			await get_tree().process_frame
		RenderingServer.render_loop_enabled = true
		var side: Vector3 = Basis(Vector3.UP, b.facing) * Vector3(2.4, 0.7, 0.9)
		_cam.look_at_from_position(b.global_position + side, b.global_position + Vector3.UP * 0.55, Vector3.UP)
		if behind: _cam.look_at_from_position(b.global_position + Basis(Vector3.UP, b.facing) * Vector3(0.6, 1.7, -4.0), b.global_position + Vector3.UP * 1.25, Vector3.UP)
		for i in 5:
			_cam.make_current()
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [out, scene, k])
		print("BOOTS_ROOM %s %d walking %s y %.3f" % [scene, k, b.is_walking(), b.global_position.y])
		RenderingServer.render_loop_enabled = false
	get_tree().quit()
