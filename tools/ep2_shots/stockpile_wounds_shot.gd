extends "res://tools/ep2_shots/stockpile_life_shot.gd"
## The Stockpile's men shot, in the real town, stepped at 30 Hz and captured.
## xvfb-run -a godot --path . --rendering-driver opengl3 res://tools/ep2_shots/stockpile_wounds_shot.tscn -- <out_dir> <fall|parts|errand|after|rest> [seed] [man]
var law: Ep2TownLaw


func _errand(what: String) -> void:
	law = town.get_town_law()
	for i in 30 * 14: _step()
	match what:
		"fall": await _fall()
		"parts": await _parts()
		"errand": await _on_errand()
		"after": await _after()
		"rest": await _after(false)


func _body(id: String) -> Node3D:
	return sp.loss.body(sp.by_id[id] if sp.by_id.has(id) else yard.by_id[id])


func _hit(m: Node3D, bone: String) -> void:
	var at: Vector3 = m._joint(bone) if bone != "Head" else (m._joint("Head") + m._joint("head_end")) * 0.5
	for i in 24:
		var a: float = m.rotation.y + i * TAU / 24.0
		var eye: Vector3 = at + Vector3(sin(a), 0.1, cos(a)) * 5.0
		var see: Dictionary = law.trace(eye, (at - eye).normalized())
		if see.get("folk") == m:
			law.player_shot(eye, (at - eye).normalized())
			law._set_state("idle")
			return
	print("NO LINE to ", m.id)


## Frames `m` from the open side nearest his front.
func _look(name_: String, m: Node3D, steps: int = 0, off: float = 0.6, far: float = 3.0, high: float = 1.7) -> void:
	for i in steps:
		_step()
		if i >= steps - 3:                                            # the arms are solved on drawn frames
			await get_tree().process_frame
	var pts: Array = m.body_points()
	var mid: Vector3 = Vector3.ZERO
	for p in pts: mid += p / pts.size()
	var open_way: Callable = sp.loss._open_for(m)
	var a: float = m.rotation.y + off
	for turn in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI]:
		if open_way.call(mid, mid + Vector3(sin(a + turn), 0.0, cos(a + turn)) * far):
			a += turn
			break
	cam.global_position = mid + Vector3(sin(a), 0.0, cos(a)) * far + Vector3.UP * high
	cam.look_at(mid + Vector3.UP * (0.45 if m.down != "" else 0.9))
	cam.make_current()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join(name_ + ".jpg"), 0.88)
	print("SHOT ", name_)


func _fall() -> void:
	var id: String = OS.get_cmdline_user_args()[3] if OS.get_cmdline_user_args().size() > 3 else "digger"
	var m: Node3D = _body(id)
	_hit(m, "Head")
	for k in 6:
		await _look("fall_%s_%d" % [id, k], m, [3, 7, 8, 8, 14, 90][k], 1.4)


func _parts() -> void:
	for row in [["loader", "LeftArm"], ["stacker", "Hips"], ["weighmaster", "Spine01"], ["porter", "RightLeg"]]:
		var m: Node3D = _body(row[0])
		_hit(m, row[1])
		await _look("%s_%s_a" % [row[0], m.wound.part], m, 24)
		await _look("%s_%s_b" % [row[0], m.wound.part], m, 130, 0.6, 2.6, 1.3)


func _on_errand() -> void:
	var h = yard.by_id.clerk
	yard._paper.show()
	yard.send(h, "minister")
	for i in 30 * 200:
		_step()
		if h.m.position.x < 3.0 and h.m.position.z < 1440.0: break
	var m: Node3D = h.m
	_hit(m, "Spine01")
	await _look("errand_hurt", m, 120, 0.6, 3.4)
	_hit(m, "Spine01")
	await _look("errand_dead", m, 120, 1.4, 3.6, 2.0)


## Dead and wounded, then the yard as he finds it when he is let out.
func _after(wide: bool = true) -> void:
	for row in [["breaker", "Head"], ["loader", "LeftArm"], ["porter", "RightLeg"], ["digger", "Spine01"], ["hauler", "Hips"]]:
		_hit(_body(row[0]), row[1])
		for i in 20: _step()
	for i in 150: _step()
	var over: Vector3 = SITE_FRONT
	if wide: await _shoot("after_shots", over + Vector3(-13.0, 5.0, 1.0), over + Vector3(-2.0, 0.3, 0.0))
	law._enter_cell()
	for i in 30 * 7:
		law.step(DT)
		_step()
	law._set_state("idle")
	for i in 30 * 25: _step()
	if wide: await _shoot("after_yard", over + Vector3(-13.0, 5.0, 1.0), over + Vector3(-2.0, 0.3, 0.0))
	for j in sp.loss.jobs():
		var m: Node3D = sp.loss.body(j)
		if m.resting:
			await _look("rest_%s_%s" % [m.id, m.wound.part], m, 4, 0.5, 2.6, 1.3)


const SITE_FRONT := Vector3(29.0, 0.0, 1458.0)
