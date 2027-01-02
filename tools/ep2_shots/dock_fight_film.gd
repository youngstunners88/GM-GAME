extends Node
## Rich and Utah on the lower dock through the last gate: slung, drawing, fighting, slinging again, and the board's knot.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 \
##     --path . res://tools/ep2_shots/dock_fight_film.tscn -- out=<dir> from=<s> to=<s> every=<frames> cam=<near|back|ridge|rich|utah|richback|utahback> [clear=<s>]
## `clear` is when the last wave goes down by itself. The player is kept whole: a picture tool, not a playthrough.
var c: RiverCoverChamber
var cam: Camera3D
var opt := {"out": ".farm/dock-fight", "from": "0", "to": "40", "every": "30", "cam": "near", "clear": "999", "s": "40"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if "=" in a: opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(opt.out)
	RenderingServer.render_loop_enabled = false
	var st := Ep2ArmoryState.post_hideout()
	Ep2Playtest.grant(st, Ep2Playtest.RIDGE)
	c = load("res://src/episode2/chamber/river_cover.tscn").instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	cam = Camera3D.new()
	cam.fov = 45.0
	add_child(cam)
	await get_tree().process_frame
	for w in c.get_watchers() + c.get_wood_men():
		c.damage_watcher(w)
	c._beat = RiverCoverChamber.Beat.RUN
	c._launched = true
	c._player_pos = RiverCoverChamber.OVERLOOKS[2]
	c._ground_y = c._player_pos.y
	c._crate_s = c.river_s_of(RiverCoverChamber.DOCK_POINT) - float(opt.s)
	for o in c.get_obstacles():
		c._break_obstacle(o)
	c._begin_gate(2)
	for f in int(float(opt.to) * 30.0):
		var t: float = f / 30.0
		c._health = 3
		c._crate_board = minf(c._crate_board, 1.0)
		if t >= float(opt.clear):
			c._spawn_queue.clear()
			for b in c.get_bears(): c.damage_bear(b, 9)
			for m in c.get_raiders(): c.damage_raider(m)
		c.step(1.0 / 30.0)
		if t >= float(opt.from) and f % int(opt.every) == 0:
			_aim_camera()
			RenderingServer.render_loop_enabled = true
			for i in 2:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(str(opt.out).path_join("f_%05d.jpg" % f), 0.9)
			RenderingServer.render_loop_enabled = false
			print("%.1f rich=%s %s utah=%s %s beat=%s hoist=%s kills=%d shots=%s" % [t, c._rich_state, c._rich.current_clip(), c._utah_state, c._utah.current_clip(), c.get_beat_name(), c.hoist_state(), c._fight.kills,
				str(c._fight.men.values().map(func(g: Ep2DockGunner) -> int: return g.shots))])
		await get_tree().process_frame
	print("DOCK_FIGHT_FILM_DONE worst_aim=%.3f done=%s" % [c._fight.worst_aim, str(c._fight.done)])
	get_tree().quit()


func _aim_camera() -> void:
	c._hud.visible = str(opt.cam) == "ridge"
	if str(opt.cam) == "ridge":
		var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
		var to: Vector3 = RiverCoverChamber.DOCK_DECK + Vector3(2, 1, -2) - eye
		c._look_yaw = atan2(to.x, to.z)
		c._look_pitch = atan2(to.y, Vector2(to.x, to.z).length())
		c._camera.make_current()
		return
	var mid: Vector3 = (c._rich.position + c._utah.position) * 0.5
	var off: Vector3 = {"near": Vector3(4.6, 1.6, -4.4), "back": Vector3(-3.6, 1.7, 4.6), "rich": Vector3(1.5, 1.4, -1.9), "utah": Vector3(1.9, 1.3, -1.6), "richback": Vector3(-1.9, 1.5, 1.7), "utahback": Vector3(1.9, 1.5, 1.6)}[opt.cam]
	if opt.cam in ["rich", "richback"]: mid = c._rich.position
	if opt.cam in ["utah", "utahback"]: mid = c._utah.position
	cam.look_at_from_position(mid + off, mid + Vector3(0, 0.95, 0))
	cam.make_current()
