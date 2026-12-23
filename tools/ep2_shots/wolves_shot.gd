extends Node
## Real-render frames of the wolf pack as the player sees it: the warning, the charge, the leap, the circle, a kill.
## xvfb-run -a -s "-screen 0 960x540x24" godot --rendering-driver opengl3 --path . res://tools/ep2_shots/wolves_shot.tscn -- <outdir>
const DT := 1.0 / 30.0
var _out: String
var _w: WoodsQuadChamber
var _n := 0


func _ready() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	_out = args[0] if args.size() > 0 else "/tmp/wolves"
	DirAccess.make_dir_recursive_absolute(_out)
	_w = (load("res://src/episode2/chamber/woods_quad.tscn") as PackedScene).instantiate()
	add_child(_w)
	_w.setup()
	_w.set_physics_process(false)
	_w.debug_invulnerable = true
	var best := 0.0                                        # an open spot, so that trunks do not hide them
	for x in range(-64, -53, 2):
		for z in range(30, 130, 4):
			var room := 99.0
			for t in _w._trees:
				room = minf(room, t[0].distance_to(Vector2(x, z)) - float(t[1]))
			if room > best:
				best = room
				_w._player_pos = Vector3(x, 0, z)
	print("SPOT ", _w._player_pos, " ", best)
	_w._look_yaw = -PI * 0.5
	var pack: Ep2WolfPack = _w.wolves
	while pack._scene == null:
		_w.step(DT)
		await get_tree().process_frame
	while pack.stage != Ep2WolfPack.Stage.WARN:
		_w.step(DT)
	for i in 75:
		_w.step(DT)
	for i in 3:
		await _shot("warn", 14)
	pack._enter(Ep2WolfPack.Stage.ATTACK)
	for i in 40:
		_w.step(DT)
	for i in 20:
		await _shot("attack", 5)
	pack.wolves[0].take_hit(_w._player_pos)
	while pack.wolves[0].is_alive():
		pack.wolves[0].take_hit(_w._player_pos)
	for i in 4:
		await _shot("kill", 8, pack.wolves[0])
	# a wolf of each coat in profile at each gait, close
	for v: Ep2Wolf in pack.wolves:
		v.visible = false
	var yaw: float = _w._look_yaw
	for coat: String in Ep2Wolf.COATS:
		var s := Ep2Wolf.new()
		pack.add_child(s)
		s.build(pack._scenes[coat], 1.0, coat)
		s.visible = true
		for clip in ["idle", "alert", "walk", "gallop", "bark", "lunge"]:
			s.position = _w._player_pos + Vector3(sin(yaw), 0, cos(yaw)) * 3.0
			s.rotation = Vector3(0, yaw + (PI * 0.5 if clip != "alert" else PI * 0.85), 0)
			s.anim.play(clip)
			s.anim.seek(0.22, true)
			_aim(s)
			await _save("clip_%s_%s" % [coat, clip])
		s.queue_free()
	print("WOLVES SHOT ", _n)
	get_tree().quit()


func _aim(at: Ep2Wolf) -> void:
	var d: Vector3 = at.position + Vector3(0, 0.6, 0) - (_w._player_pos + Vector3(0, _w.eye_height, 0))
	_w._look_yaw = atan2(d.x, d.z)
	_w._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	_w._update_camera(DT)


func _shot(label: String, steps: int, on: Ep2Wolf = null) -> void:
	for i in steps:
		var near: Ep2Wolf = on
		if near == null:
			for v: Ep2Wolf in _w.wolves.living():
				if near == null or v.position.distance_to(_w._player_pos) < near.position.distance_to(_w._player_pos):
					near = v
		if near != null:
			_aim(near)
		_w.step(DT)
	await _save(label)


func _save(label: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [_out, _n, label])
	_n += 1
