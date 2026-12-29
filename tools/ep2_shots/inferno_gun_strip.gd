extends Node
## Inferno shoots two bears as Lil Blunt sees it, with the woods running by themselves: the second bear shows up while he is still alarmed
## from the first. Every third frame of the second bear's last heart and fall is saved. `ride` films a bear beside the quad instead.
##   xvfb-run -a godot --fixed-fps 60 --rendering-driver opengl3 --path . res://tools/ep2_shots/inferno_gun_strip.tscn -- out=<dir> [ride]
var w: WoodsQuadChamber
var _n := 0


func _ready() -> void:
	var out := ".farm/inferno_gun"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(960, 540)
	w = (load("res://src/episode2/chamber/woods_quad.tscn") as PackedScene).instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.debug_invulnerable = true
	w._rng.seed = 7
	for b in w._bears:
		b.actor.position = Vector3(900.0, 0.0, -900.0)
	RenderingServer.render_loop_enabled = false
	if OS.get_cmdline_user_args().has("ride"):
		await _ride(out)
	else:
		await _foot(out)
	print("INFERNO_GUN_STRIP %d frames" % _n)
	get_tree().quit()


func _foot(out: String) -> void:
	var at := Vector2(-2.5, 30.0)
	var yaw := 0.0
	for k in 36:
		yaw = TAU * k / 36.0
		var ok := true
		for side in [-0.2, 0.0, 0.2]:
			var to: Vector2 = at + Vector2(sin(yaw + side), cos(yaw + side)) * 20.0
			ok = ok and not w._los_blocked(at, to) and not w._boughs_between(at, to)
		if ok:
			break
	var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	w._bull.position = Vector3(at.x, 0.0, at.y)
	w._bull.facing = yaw
	w._player_pos = w._bull.position - fwd * 4.5 + right * 2.2
	for i in 2:
		var br: Ep2BearBrain = w._bears[i]
		br.actor.position = w._bull.position + fwd * 17.0
		br.alarm(w._player_pos)
		await _until_down(br, out if i == 1 else "", 20.0, false)
		for f in 96:
			await get_tree().process_frame


func _ride(out: String) -> void:
	w._advance_to(WoodsQuadChamber.Beat.RIDE)
	w._health = 1
	for f in 240:
		await get_tree().process_frame
	await _until_down(w._bears[0], out, 20.0, true)


func _until_down(br: Ep2BearBrain, out: String, limit: float, beside: bool) -> void:
	var after := 40
	for f in int(limit * 60.0):
		if beside and not br.is_dead():
			var fw := Vector3(sin(w._quad_yaw), 0.0, cos(w._quad_yaw))
			br.actor.position = Vector3(w._bull.position.x, 0.0, w._bull.position.z) + fw * 11.0 + Vector3(-fw.z, 0.0, fw.x) * 4.0
			if f % 24 == 0:
				br.alarm(w._player_pos)
		if not br.is_dead():
			w._look_yaw = atan2(br.actor.position.x - w._player_pos.x, br.actor.position.z - w._player_pos.z)
		w._look_pitch = -0.02
		await get_tree().process_frame
		if out != "" and f % 3 == 0 and br.hp <= 1:
			await _grab(out, f, br)
		if br.is_dead():
			after -= 1
			if after <= 0:
				return


func _grab(out: String, f: int, br: Ep2BearBrain) -> void:
	RenderingServer.force_draw(false)
	get_viewport().get_texture().get_image().save_jpg("%s/%03d_t%03d_shots%d_hp%d.jpg" % [out, _n, f, w.get_bull_shots(), br.hp], 0.85)
	_n += 1
