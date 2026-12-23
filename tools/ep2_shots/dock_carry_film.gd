extends Node
## Film of the day-88 dock beat (Rich and Utah walk out, take the Shipment and carry it in), from a camera beside them.
##   xvfb-run -a <godot> --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 \
##     res://tools/ep2_shots/dock_carry_film.tscn -- out=<dir> from=<s> to=<s> every=<sim frames per picture> cam=<side|front|back|door> grabs=<n>
var c: RiverCoverChamber
var vp: SubViewport
var cam: Camera3D
var opt := {"out": ".farm/dock-carry", "from": "0", "to": "60", "every": "6", "cam": "side", "grabs": "0"}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if "=" in a: opt[a.get_slice("=", 0)] = a.get_slice("=", 1)
	DirAccess.make_dir_recursive_absolute(opt.out)
	vp = SubViewport.new()
	vp.size = Vector2i(640, 360)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.mark_day88_outflow_started()
	st.purchase_sniper("btc")
	st.purchase_sniper_ammo(10, "btc")
	c = load("res://src/episode2/chamber/river_cover.tscn").instantiate() as RiverCoverChamber
	vp.add_child(c)
	c.set_physics_process(false)
	c.debug_no_ranged = true
	c.bind_armory(st)
	c.setup(0, [], 0)
	c._hud.visible = false
	cam = Camera3D.new()
	cam.fov = 45.0
	vp.add_child(cam)
	await get_tree().process_frame
	c._crate_s = c.river_s_of(RiverCoverChamber.DOCK_POINT) - 6.0
	c._gate = 2
	c._player_pos = RiverCoverChamber.OVERLOOKS[2]
	c._ground_y = c._player_pos.y
	if c.has_method("note_grab"):
		for i in int(opt.grabs): c.call("note_grab", RiverCoverChamber.HOLDS[i % 4])
	c._rich_to_dock()
	var log := FileAccess.open(str(opt.out).path_join("log.csv"), FileAccess.WRITE)
	var docked := false
	for f in 30 * 90:
		var t: float = f / 30.0
		if t > float(opt.to) or c.get_beat_name() == "DONE": break
		c.step(1.0 / 30.0)
		if not docked and t >= 6.0:
			c._advance_to(RiverCoverChamber.Beat.DOCK)
			c._dock_t = 0.0
			c._utah_arrives()
			docked = true
		log.store_line("%.2f,%s,%s,%s,%s,%s" % [t, c.rich_state(), c._utah_state, c.hoist_state(), c.get_rich().position, c._utah.position])
		var take: bool = t >= float(opt.from) and f % int(opt.every) == 0
		if take:
			c._hud.visible = false
			var mid: Vector3 = (c.get_rich().position + c._utah.position) * 0.5
			if c.get_crate().visible and c.hoist_state() == "done": mid = c.get_crate().position
			var off: Vector3 = {"side": Vector3(0.9, 1.7, 5.2), "front": Vector3(-4.6, 1.7, 2.4), "back": Vector3(4.6, 1.9, 2.4), "door": Vector3(1.2, 1.9, -5.2)}[opt.cam]
			cam.look_at_from_position(mid + off, mid + Vector3(0, 0.95, 0))
			cam.make_current()
			vp.render_target_update_mode = SubViewport.UPDATE_ONCE
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_jpg(str(opt.out).path_join("f_%05d.jpg" % f), 0.88)
			await get_tree().process_frame
		else:
			await get_tree().process_frame
	print("DOCK_CARRY_FILM_DONE")
	get_tree().quit()
