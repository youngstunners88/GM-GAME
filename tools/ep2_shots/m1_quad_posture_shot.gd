extends Node
## FIX THE SHIT 7 M1 board capture: the founder's frame (image m1: the end of the woods ride in the town street, Lil Blunt on the back
## of the quad looking past Inferno) through the room's own first-person camera.
##   godot --rendering-method gl_compatibility res://tools/ep2_shots/m1_quad_posture_shot.tscn -- out=<png> [cruise_at=<s>]
## cruise_at=4.0 reproduces the old frozen fold (the BEFORE frame).
const WOODS := preload("res://src/episode2/chamber/woods_quad.tscn")
const DT := 1.0 / 60.0


func _ready() -> void:
	var out := "/tmp/m1_after.png"
	var before := false
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2 and kv[0] == "out": out = kv[1]
		if kv.size() == 2 and kv[0] == "before": before = kv[1] == "1"
	get_window().size = Vector2i(1280, 720)
	var w: WoodsQuadChamber = WOODS.instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.set_physics_process(false)
	w.debug_invulnerable = true
	await get_tree().process_frame
	w._beat = w.Beat.RIDE
	w._begin_ride()
	w._ride_s = w._ride_total - 70.0                   # rolling up the main street to the drop-off
	for i in 150:
		w.step(DT)
		if before:
			w.quad_posture = Ep2TownQuad.QuadPosture.ALERT
			w._bull.anim.seek(Ep2TownQuad.ALERT_AT, true)
		await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out)
	print("M1 SHOT %s posture %d ride %.0f/%.0f" % [out, w.quad_posture, w._ride_s, w._ride_total])
	get_tree().quit()
