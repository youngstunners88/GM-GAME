extends Node
## Real-render frames of the wolves' ground and of a pack coming in: the wood from the trail outwards, a den, then what he sees from the
## moment the first wolf sets out until it stands in front of him. Prints where each one set out and whether he could see it there.
## xvfb-run -a -s "-screen 0 960x540x24" godot --rendering-driver opengl3 --path . res://tools/ep2_shots/wolf_wood_shot.tscn -- <outdir> [wood|pack]
const DT := 1.0 / 30.0
var _out: String
var _w: WoodsQuadChamber


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "/tmp/wolf_wood"
	var part: String = args[1] if args.size() > 1 else ""
	DirAccess.make_dir_recursive_absolute(_out)
	_w = (load("res://src/episode2/chamber/woods_quad.tscn") as PackedScene).instantiate()
	add_child(_w)
	_w.setup()
	_w.set_physics_process(false)
	_w.debug_invulnerable = true
	if part != "pack" and part != "eyes":
		for v in [["trail", 2.0, 60.0, -1.2], ["edge", -38.0, 60.0, -1.57], ["in_60", -60.0, 70.0, -1.4], ["in_100", -100.0, 92.0, -1.2], ["right_70", 76.0, 100.0, 1.3], ["back_to_trail", -90.0, 110.0, 1.57]]:
			_w.wolf_wood.clear_air()
			_stand(v[1], v[2], v[3])
			_w.wolves._measure()
			for i in 90:
				_w.wolf_wood.tick(DT, _w.wolves._trail_d)
			await _save("wood_" + str(v[0]))
			var tris: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			for n in _w._visuals.get_children():
				if str(n.name).begins_with("WolfWood"):
					n.visible = false
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			print("  without the wolf wood: draws %d, triangles %d" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
			for n in _w._visuals.get_children():
				if str(n.name).begins_with("WolfWood"):
					n.visible = true
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			print("VIEW %s: %.0f m from the trail, mist %.2f, draws %d, triangles %d" % [v[0], _w.wolves._trail_d, _w.wolf_wood.mist,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), tris])
		var d: Array = Ep2WolfWood.DENS[0]
		_stand(float(d[0]) + sin(float(d[2])) * 8.0 + 1.0, float(d[1]) + cos(float(d[2])) * 8.0, float(d[2]) + PI, -0.12)
		await _save("wood_den")
	if part == "eyes":
		await _eyes()
	elif part != "wood":
		await _pack()
	get_tree().quit()


func _pack() -> void:
	_w.wolves.reset()
	var best := 0.0                                        # an open spot, so that nothing beside him fills the picture
	var spot := Vector2(-62, 84)
	for x in range(-68, -57, 2):
		for z in range(30, 130, 4):
			var room := 99.0
			for tr in _w._trees:
				room = minf(room, tr[0].distance_to(Vector2(x - 4, z)) - float(tr[1]))
			if room > best:
				best = room
				spot = Vector2(x, z)
	_stand(spot.x, spot.y, -PI * 0.5)
	var pack: Ep2WolfPack = _w.wolves
	while pack._scene == null:
		_w.step(DT)
		await get_tree().process_frame
	var seen: Dictionary = {}
	var t: float = 0.0
	var shot: float = 0.0
	var first: Ep2Wolf = null
	while t < 17.0:
		var before: Dictionary = {}
		for v: Ep2Wolf in pack.wolves:
			before[v] = v.mode
		_w.step(DT)
		t += DT
		for v: Ep2Wolf in pack.living():
			if before.get(v, Ep2Wolf.Mode.HIDDEN) in [Ep2Wolf.Mode.HIDDEN, Ep2Wolf.Mode.DEAD]:
				print("SETS OUT t=%.1f %.0f m off, %.0f m from the trail, in sight: %s" % [t, pack._far(v.position), _w._dist_segs(Vector2(v.position.x, v.position.z), _w._segs_near(v.position.z, v.position.z, 90.0)), pack.in_sight(v.position)])
				if first == null:
					first = v
		if first != null and shot <= 0.0:
			shot = 0.8
			for v: Ep2Wolf in pack.living():
				if pack.in_sight(v.position) and not pack.in_sight(first.position):
					first = v
			print("t=%.1f " % t, pack.living().map(func(v: Ep2Wolf) -> String: return "%.0fm%s" % [pack._far(v.position), " seen" if pack.in_sight(v.position) else ""]))
			var to: Vector3 = first.position + Vector3(0, 0.7, 0) - (_w._player_pos + Vector3(0, _w.eye_height, 0))
			_w._look_yaw = atan2(to.x, to.z)
			_w._look_pitch = atan2(to.y, Vector2(to.x, to.z).length())
			_w._update_camera(DT)
			await _save("pack_%04.1f_%02.0fm" % [t, pack._far(first.position)])
		shot -= DT


## Both kinds looking at him, close and further off.
func _eyes() -> void:
	_stand(-60.0, 84.0, -PI * 0.5)
	while _w.wolves._scene == null:
		_w.wolves._load_model()
		_w.wolves._poll_model()
		await get_tree().process_frame
	for i in 2:
		var v := Ep2Wolf.new()
		add_child(v)
		v.build(_w.wolves._shadow if i == 0 else _w.wolves._scene, 1.0)
		for d in [3.0, 13.0, 24.0]:
			var f := Vector3(sin(_w._look_yaw), 0, cos(_w._look_yaw))
			v.appear(_w._player_pos + f * d, _w._look_yaw + PI, 1)
			v.look_at_point = _w._player_pos + Vector3.UP
			for k in 20:
				v.step(DT, func(_a: Vector3, b: Vector3) -> Vector3: return b)
			v.shine_at(_w._player_pos)
			_w._look_pitch = atan2(-0.75, d)
			_w._update_camera(DT)
			await _save("eyes_%d_%02.0fm" % [i, d])
			print("EYES ", i, " ", d, " ", v._eyes[0].global_position - v.position, " ", v._eyes[0].scale.x, " ", v._eyes[0].is_visible_in_tree())
		v.visible = false


func _stand(x: float, z: float, yaw: float, pitch: float = -0.03) -> void:
	_w._player_pos = _w.wolves._keep_out(Vector3(x, 0, z), Vector3(x, 0, z))
	_w._prev_player = _w._player_pos
	_w._look_yaw = yaw
	_w._look_pitch = pitch
	_w._update_camera(DT)


func _save(label: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, label])
