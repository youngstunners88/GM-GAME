extends Node
## G9 round 2 (founder 2026-12-09: "their movements are trash"): a charging woods bear, frame by frame at 30 fps, through the same brain and
## kit every woods bear runs. Logs per frame: ground speed, the clip and its speed_scale, and each hind/fore foot's world height and
## horizontal speed; a foot within PLANT_CM of its lowest point is PLANTED and its horizontal speed is SLIDE (ice skating).
##   godot --headless --fixed-fps 30 --path . res://tools/ep2_shots/bear_charge_frames.tscn -- [run=4.4] [log=<file>]
## With shots=<dir> (a real renderer: xvfb-run ... --rendering-method gl_compatibility) it also saves frames 60-89 from the side, the
## camera riding along with him over a striped ground, so a planted foot that slides is visible against the stripes.
const DT := 1.0 / 30.0
const FEET := ["LeftFoot", "RightFoot", "LeftHand", "RightHand"]
const PLANT_CM := 4.0

func _ready() -> void:
	var run := 4.4
	var log_path := ""
	var shots := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("run="): run = float(a.substr(4))
		if a.begins_with("log="): log_path = a.substr(4)
		if a.begins_with("shots="): shots = a.substr(6)
	var world := Node3D.new()
	add_child(world)
	await get_tree().process_frame
	var actor: Ep2Actor = Ep2BearKit.make_bear(world, Vector3(0, 0, 0), 2.3)
	var br := Ep2BearBrain.new(actor, {"hp": 3, "routine": "watch", "role": "brawler", "react": 0.6, "run": run, "walk": 1.0}, 7)
	var player := Vector3(0, 0, 60)
	var cam: Camera3D = null
	if shots != "":
		DirAccess.make_dir_recursive_absolute(shots)
		var env := WorldEnvironment.new()
		env.environment = Environment.new()
		env.environment.background_mode = Environment.BG_COLOR
		env.environment.background_color = Color(0.55, 0.65, 0.75)
		env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
		world.add_child(env)
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = Vector3(-50, -40, 0)
		world.add_child(sun)
		for k in 80:                                   # 1 m stripes across his path
			var m := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(6.0, 0.02, 1.0)
			m.mesh = bm
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color(0.35, 0.3, 0.22) if k % 2 == 0 else Color(0.75, 0.7, 0.55)
			m.material_override = mat
			m.position = Vector3(0, -0.01, k - 5.0 + 0.5)
			world.add_child(m)
		cam = Camera3D.new()
		cam.fov = 40.0
		world.add_child(cam)
		cam.current = true
	br.hear(player, 80.0, "rustle")
	var sk: Skeleton3D = actor.skeleton
	var idx := {}
	for f in FEET: idx[f] = sk.find_bone(f) if sk else -1
	var hist := {}
	var rows: Array = []
	var prev_pos: Vector3 = actor.global_position
	for i in 150:
		br.step(DT, player)
		await get_tree().process_frame
		var gs: float = actor.global_position.distance_to(prev_pos) / DT
		if cam != null:
			cam.global_position = actor.global_position + Vector3(6.5, 1.0, 0.0)
			cam.look_at(actor.global_position + Vector3(0, 0.8, 0))
			if i >= 60 and i < 90:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s/c%03d.png" % [shots, i])
		prev_pos = actor.global_position
		var row := {"f": i, "gs": gs, "clip": actor.anim.current_animation if actor.anim else "", "ss": actor.anim.speed_scale if actor.anim else 0.0}
		for f in FEET:
			if int(idx[f]) < 0: continue
			var w: Vector3 = sk.global_transform * sk.get_bone_global_pose(int(idx[f])).origin
			var h: Array = hist.get(f, [])
			row[f] = w
			h.append(w)
			hist[f] = h
		rows.append(row)
	# per foot: its ground (lowest height over the charge), planted frames, slide speed on them
	var out: PackedStringArray = []
	var summary := {}
	for f in FEET:
		if not hist.has(f): continue
		var lo := 1e9
		for k in range(30, rows.size()): lo = minf(lo, (rows[k][f] as Vector3).y)
		var slides: Array = []
		for k in range(31, rows.size()):
			var a: Vector3 = rows[k - 1][f]; var b: Vector3 = rows[k][f]
			if a.y - lo < PLANT_CM * 0.01 and b.y - lo < PLANT_CM * 0.01:
				slides.append(Vector2(b.x - a.x, b.z - a.z).length() / DT)
		slides.sort()
		summary[f] = [slides.size(), slides[slides.size() / 2] if slides.size() else -1.0, slides[int(slides.size() * 0.9)] if slides.size() else -1.0, lo]
	for r in rows:
		var l := "%d\tgs %.2f\t%s x%.2f" % [r.f, r.gs, r.clip, r.ss]
		for f in FEET:
			if r.has(f): l += "\t%s y%.2f" % [f, (r[f] as Vector3).y]
		out.append(l)
	if log_path != "":
		var fa := FileAccess.open(log_path, FileAccess.WRITE)
		fa.store_string("\n".join(out))
	var gsum := 0.0
	for k in range(60, rows.size()): gsum += float(rows[k].gs)
	print("BEAR_CHARGE run=%.1f ground %.2f m/s (frames 60+), clip %s x%.2f" % [run, gsum / (rows.size() - 60), rows.back().clip, rows.back().ss])
	for f in summary:
		var s: Array = summary[f]
		print("  %s planted %d frames, slide median %.2f m/s, 90th pct %.2f m/s (ground y %.2f)" % [f, s[0], s[1], s[2], s[3]])
	get_tree().quit()
