extends "res://tools/ep2_shots/stockpile_life_shot.gd"
## The men beside a shot man of the Stockpile, second by second, in the real town, stepped at 30 Hz.
## xvfb-run -a godot --path . --rendering-driver opengl3 res://tools/ep2_shots/stockpile_fright_shot.tscn -- <out_dir> <man> [seed] [bone] [s before]
const TIMES := [0.0, 0.5, 1.0, 2.0, 3.5, 5.5, 8.0, 12.0]


func _errand(id: String) -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	var law: Ep2TownLaw = town.get_town_law()
	for i in int(30 * (float(a[4]) if a.size() > 4 else 2.0)): _step()
	town._player_pos = {"loader": Vector3(23.0, 0.0, 1456.0), "weighmaster": Vector3(22.0, 0.0, 1461.5)}.get(id, Vector3(22.0, 0.0, 1458.0))
	var m: Node3D = sp.loss.body(sp.by_id[id] if sp.by_id.has(id) else yard.by_id[id])
	var at: Vector3 = m._joint(a[3] if a.size() > 3 else "Spine01")
	var eye: Vector3 = town._player_pos + Vector3.UP * 1.5
	var mid: Vector3 = m.global_position
	await _frame("0.0", mid)
	sp.notify_danger(town._player_pos)
	law.player_shot(eye, (at - eye).normalized())
	law._set_state("idle")
	print("shot: ", id, " ", m.down)
	var t: float = 0.0
	for k in range(1, TIMES.size()):
		while t < TIMES[k]:
			_step()
			t += DT
			if TIMES[k] - t < DT * 3.0: await get_tree().process_frame            # the arms are solved on drawn frames
		await _frame("%.1f" % TIMES[k], mid)
		for j in sp.loss.jobs():
			var o: Node3D = sp.loss.body(j)
			if o.global_position.distance_to(mid) < 9.0: print("  %.1f %s %s %s %.2f m" % [t, j.id, j.state, o.clip, o.global_position.distance_to(mid)])


func _frame(name_: String, mid: Vector3) -> void:
	cam.fov = 62.0
	for v in [["yard", mid + Vector3(-6.2, 3.0, 1.2), mid + Vector3(0.0, 0.8, 0.0)], ["side", mid + Vector3(4.6, 2.6, -4.6), mid + Vector3(-0.6, 0.8, 0.4)]]:
		cam.global_position = v[1]
		cam.look_at(v[2])
		cam.make_current()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out.path_join("%s_%s.jpg" % [v[0], name_]), 0.88)
