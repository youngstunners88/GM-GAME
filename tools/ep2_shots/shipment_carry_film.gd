extends Node
## Film of Rich and Utah taking the Shipment off the pad and into the warehouse (day-88 dock), side-on then from the ridge side.
##   xvfb-run -a godot --path . --resolution 960x540 --fixed-fps 30 --write-movie /abs/x.avi res://tools/ep2_shots/shipment_carry_film.tscn
func _ready() -> void:
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.mark_day88_outflow_started()
	st.purchase_sniper("btc")
	var c: RiverCoverChamber = load("res://src/episode2/chamber/river_cover.tscn").instantiate()
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	for i in 10: c.step(1.0 / 30.0)
	c._crate_s = c.river_s_of(RiverCoverChamber.DOCK_POINT)
	c._gate = 2
	c._player_pos = RiverCoverChamber.OVERLOOKS[2]
	c._rich_to_dock()
	c._advance_to(RiverCoverChamber.Beat.DOCK)
	c._utah_arrives()
	for l in c.find_children("*", "CanvasLayer", true, false): l.visible = false
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 42.0
	var men: Array = [c._rich, c._utah]
	for man in men: man.anim_player().callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var after := 0
	for frame in 1500:
		c.step(1.0 / 30.0)
		for man in men: man.anim_player().advance(1.0 / 30.0)
		if c.hoist_state() != "done": continue            # the crane's part is not filmed
		var at: Vector3 = c._carry_c
		if c._carry_distance < 5.0:                       # side-on along the deck, then in line ahead of them through the doorway
			cam.look_at_from_position(at + c._carry_side * 4.6 + c._carry_dir * 0.4 + Vector3(0, 1.0, 0), at + Vector3(0, 0.75, 0))
		else:
			cam.fov = 58.0
			var near: float = smoothstep(10.0, 12.6, c._carry_distance)      # closer in for the set-down, clear of the back wall
			cam.look_at_from_position(at + c._carry_side * lerpf(-1.5, -2.3, near) + c._carry_dir * lerpf(3.3, 2.3, near) + Vector3(0, 1.25 + near * 0.3, 0), at + c._carry_dir * 0.6 + Vector3(0, 0.6, 0))
		if OS.has_environment("CLOSE"):                   # on one man's hand: "rich" or "utah"
			var hand: Vector3 = c._grip(-1.0 if OS.get_environment("CLOSE") == "rich" else 1.0, "Right")
			cam.look_at_from_position(hand + c._carry_side * 1.5 + c._carry_dir * 0.5 + Vector3(0, 0.35, 0), hand + Vector3(0, 0.12, 0))
		cam.current = true
		await get_tree().process_frame
		if c.rich_state() in ["talk", "gone"]: after += 1
		if after > 60: break
	print("SHIPMENT_FILM walked %.1f m, crate half %s grips %s" % [c._carry_distance, c._crate_half, c._grips])
	get_tree().quit()
