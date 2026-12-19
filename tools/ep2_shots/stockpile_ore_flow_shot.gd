extends Node
## Replay the actual first cart batch at eye height. Run with --fixed-fps 30
## and an output directory after --, in a Godot Compatibility window.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0]
	var town: GoldTownChamber = TOWN.instantiate()
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	town.set("_player_pos", Vector3(0,0,1405))
	var sp: Node = town._stockpile
	sp.set_process(false)
	var vp := SubViewport.new()
	vp.size = Vector2i(900, 506)
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 57.
	vp.add_child(cam)
	cam.make_current()
	get_viewport().disable_3d = true
	RenderingServer.render_loop_enabled = false
	var seen: Dictionary = {}
	var wanted: Dictionary = {}
	cam.global_position = SITE.xform() * Vector3(-4.3, 1.66, 8.55)
	cam.look_at(SITE.xform() * Vector3(-1.65, .67, 4.84))
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw()
	sp.flow.handoff.connect(func(id: int, stage: String, gap: float) -> void:
		if id > 0 and not seen.has(stage):
			wanted[stage] = id
		print("ORE ", id, " ", stage, " ", "%.2f m" % gap))
	for tick in 1800:
		sp._process(1. / 30.)
		await get_tree().process_frame
		var dumping: bool = false
		var batch: Node3D
		for r in sp.flow.moving:
			if r.into == "receiving" and r.t > .55 and r.t < .9:
				dumping = true
				batch = r.batch
				break
		if dumping and not seen.has("dump"):
			var local: Vector3 = SITE.xform().affine_inverse() * batch.global_position
			await _shot(vp, cam, out, "01_cart_unload", Vector3(-4.3, 1.58, 7.85), local + Vector3(-.65, .26, -.18))
			seen.dump = true
		if wanted.has("blade") and not seen.has("blade") and sp.workers[0].phase > .47:
			await _shot(vp, cam, out, "02_shovel_lift", Vector3(-3.4, 1.55, 7.6), Vector3(-2.06, .73, 4.85))
			seen.blade = true
		if wanted.has("pan") and not seen.has("pan") and sp.workers[1].phase > .38:
			await _shot(vp, cam, out, "03_ore_on_balance", Vector3(.62, 1.56, 3.83), Vector3(-1.30, .92, 4.99))
			seen.pan = true
		if wanted.has("stored") and not seen.has("stored"):
			await _shot(vp, cam, out, "04_weighed_ore", Vector3(.48, 1.62, 3.79), Vector3(-1.16, .91, 4.98))
			seen.stored = true
		if seen.size() >= 4:
			await get_tree().process_frame
			await _shot(vp, cam, out, "05_whole_workstation", Vector3(-4.3, 1.66, 8.55), Vector3(-1.65, .67, 4.84))
			break
	print(seen)
	get_tree().quit(0 if seen.size() == 4 else 1)

func _shot(vp: SubViewport, cam: Camera3D, out: String, name: String, at: Vector3, target: Vector3) -> void:
	cam.global_position = SITE.xform() * at
	cam.look_at(SITE.xform() * target)
	await get_tree().process_frame
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw()
	await get_tree().process_frame
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw()
	print("SHOT ", name, " ", vp.get_texture().get_image().save_png(out.path_join(name + ".png")))
