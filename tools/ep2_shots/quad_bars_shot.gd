extends Node
## B2 proof (founder image03): Inferno's hands on the flame quad's handlebars through the woods ride - side, front three-quarter and a
## close view of the grips at three points of the road (straight, turning, later), from a free camera beside the moving quad.
##   godot --rendering-method gl_compatibility res://tools/ep2_shots/quad_bars_shot.tscn -- out=<dir> [bars=0]
## bars=0 is the BEFORE picture: the hold is switched off and his arms stay where the seated clip leaves them.
const WOODS := preload("res://src/episode2/chamber/woods_quad.tscn")
const DT := 1.0 / 60.0


func _ready() -> void:
	var out := ".farm/quad_bars"
	var bars := true
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2 and kv[0] == "out": out = kv[1]
		if kv.size() == 2 and kv[0] == "bars": bars = kv[1] != "0"
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(1280, 720)
	var w: WoodsQuadChamber = WOODS.instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.set_physics_process(false)
	w.debug_invulnerable = true
	await get_tree().process_frame
	w._beat = w.Beat.RIDE
	w._begin_ride()
	get_viewport().disable_3d = true        # nothing is drawn between the pictures
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	var marks: Array = [60, 240, 420]
	var frame: int = 0
	for m in marks:
		while frame < m:
			w.step(DT)
			if not bars:
				Ep2TownQuad.hands_on_bars(w._bull, null, 0.0)
			frame += 1
			await get_tree().process_frame
		var q: Node3D = w._quad
		var b: Transform3D = q.global_transform
		var f: Vector3 = b.basis.z.normalized()
		var l: Vector3 = b.basis.x.normalized()
		var mid: Vector3 = b * Vector3(0.0, 1.75, 0.0)
		var views: Dictionary = {
			"side": [mid + l * 3.2 + f * 0.4 + Vector3.UP * 0.2, mid + f * 0.2],
			"front34": [mid + f * 3.4 - l * 1.8 + Vector3.UP * 0.5, mid],
			"grips": [b * Vector3(0.0, 2.3, 1.9), b * Vector3(0.0, 1.7, 0.43)],
		}
		get_viewport().disable_3d = false
		for v in views:
			cam.global_position = views[v][0]
			cam.look_at(views[v][1], Vector3.UP)
			cam.current = true
			for i in 3: await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/f%03d_%s.png" % [out, m, v])
		get_viewport().disable_3d = true
	print("@@quad_bars done bars=%s" % bars)
	get_tree().quit(0)
