extends Node
## The Shipment's flag and hide, near and far: `grabs=0,2,5,10` gives one row each (both faces, the hauled side, the ridge view, the Sharps scope).
##   xvfb-run -a <godot> --rendering-method gl_compatibility --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 30 \
##     res://tools/ep2_shots/shipment_flag_shot.tscn -- out=<dir> grabs=0,2,5,10 gate=<0..2>
var c: RiverCoverChamber
var vp: SubViewport
var cam: Camera3D
var out := ".farm/shipment-flag"
var grabs := "0"
var gate := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("grabs="): grabs = a.substr(6)
		if a.begins_with("gate="): gate = int(a.substr(5))
	DirAccess.make_dir_recursive_absolute(out)
	vp = SubViewport.new()
	vp.size = Vector2i(800, 450)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.mark_day88_outflow_started()
	st.purchase_sniper("btc")
	c = load("res://src/episode2/chamber/river_cover.tscn").instantiate() as RiverCoverChamber
	vp.add_child(c)
	c.set_physics_process(false)
	c.debug_no_ranged = true
	c.bind_armory(st)
	c.setup(0, [], 0)
	c._hud.visible = false
	cam = Camera3D.new()
	vp.add_child(cam)
	await get_tree().process_frame
	c._player_pos = RiverCoverChamber.OVERLOOKS[gate]
	c._crate_s = c.river_s_of(RiverCoverChamber.GATE_AT[gate]) + 4.0
	var done := 0
	for g in grabs.split(","):
		while c.has_method("note_grab") and done < int(g):
			c.call("note_grab", RiverCoverChamber.HOLDS[done % 4])
			done += 1
		for i in 40:
			c._anim_t += 1.0 / 30.0
			c._place_crate(1.0 / 30.0)
			if c.has_method("shipment_wear"): c.call("shipment_wear").step(1.0 / 30.0)
			await get_tree().process_frame
		var at: Vector3 = c.get_crate().position + Vector3(0, 1.7, 0)
		var eye: Vector3 = RiverCoverChamber.OVERLOOKS[gate] + Vector3(0, 1.6, 0)
		var toward: Vector3 = (eye - at).normalized()
		await _shot("%s_1_ridge_side" % g, at + Vector3(toward.x, 0.1, toward.z).normalized() * 5.0, at, 50.0)
		await _shot("%s_2_far_side" % g, at + Vector3(-toward.x, 0.1, -toward.z).normalized() * 5.0, at, 50.0)
		await _shot("%s_3_overlook" % g, eye, at, 60.0)
		await _shot("%s_4_scope" % g, eye, at, Ep2ArmoryState.SCOPE_FOV)
		await _shot("%s_5_hide" % g, at + Vector3(toward.x, 0.0, toward.z).normalized() * 2.6 + Vector3(0, -0.6, 0), at + Vector3(0, -1.0, 0), 45.0)
	print("SHIPMENT_FLAG_SHOT_DONE")
	get_tree().quit()


func _shot(label: String, from: Vector3, at: Vector3, fov: float) -> void:
	cam.look_at_from_position(from, at)
	cam.fov = fov
	cam.make_current()
	for i in 2:
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_jpg(out.path_join(label + ".jpg"), 0.9)
