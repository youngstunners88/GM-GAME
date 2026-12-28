extends Node
## Inferno at the saloon bar through Lil Blunt's own eyes, from the reach for his glass until his rifle is back in his fist.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-method gl_compatibility --fixed-fps 60 --resolution 960x540 --path . \
##       res://tools/ep2_forge/inferno_bar_arm_shot.tscn -- out=<dir> [dump=<file>: his joints and the eye at every moment, his own frame]
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const WALK := preload("res://tools/ep2_forge/inferno_walk_arm_shot.gd")
const EVERY := 8                        # steps of 1/60 s between two moments
const AFTER := 30                       # steps after the rifle is in his fist again


func _ready() -> void:
	var out := ".farm/bar_arm"
	var dump := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("dump="): dump = a.substr(5)
	DirAccess.make_dir_recursive_absolute(out)
	RenderingServer.render_loop_enabled = false      # needs --fixed-fps; drawn frames only for the pictures, nothing here uses GPU particles
	var c: GoldTownChamber = await at_bar(self)
	var bull: Ep2Actor = c.get_bull()
	var hero: Ep2BullHero = bull.get_node("BullHero")
	var moments: Array = []
	var started := false
	var left := AFTER
	for i in 60 * 70:
		c.step(1.0 / 60.0)
		await get_tree().process_frame
		if hero.bar == null:
			continue
		started = started or hero.bar.glass_state != Ep2BullBar.Glass.NONE
		if not started:
			continue
		if hero.bar.rifle_state == Ep2BullBar.BarRifle.HELD:
			left -= 1
			if left < 0:
				break
		if i % EVERY != 0 or hero.bar.glass_state == Ep2BullBar.Glass.TOAST and i % 40 != 0:
			continue
		var eye: Transform3D = bull.global_transform.affine_inverse() * c._camera.global_transform
		var state := "%s_%s" % [Ep2BullBar.Glass.keys()[hero.bar.glass_state], Ep2BullBar.BarRifle.keys()[hero.bar.rifle_state]]
		moments.append({"state": state, "fov": c._camera.fov, "joints": WALK.joints(bull), "eye": [eye.basis.x.x, eye.basis.y.x, eye.basis.z.x, eye.origin.x,
			eye.basis.x.y, eye.basis.y.y, eye.basis.z.y, eye.origin.y, eye.basis.x.z, eye.basis.y.z, eye.basis.z.z, eye.origin.z]})
		RenderingServer.render_loop_enabled = true
		for f in 2: await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [out, moments.size() - 1, state])
		RenderingServer.render_loop_enabled = false
	print("INFERNO_BAR_ARM: %d moments" % moments.size())
	if dump != "":
		var f := FileAccess.open(dump, FileAccess.WRITE)
		f.store_string(JSON.stringify(moments))
	get_tree().quit()


## The gold town with Lil Blunt at the saloon bar and Inferno walking up beside him. Step it with step(); nothing moves by itself.
static func at_bar(parent: Node) -> GoldTownChamber:
	GameManager.personal_armory = {}
	var c: GoldTownChamber = TOWN.instantiate()
	parent.add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await parent.get_tree().process_frame
	c.skip_armory_intro()
	c._minister_task = ""
	c.get_opponent().visible = false
	c.get_opponent().position = Ep2GoldTown.DROP_POINT
	var bull: Ep2Actor = c.get_bull()
	bull.visible = true
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Saloon", GoldTownChamber.BAR_SPOT)
	c._advance_to(GoldTownChamber.Beat.DRINKS)
	bull.position = Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(0.9, 0.0, -7.0))
	c._bull_route([Ep2GoldTown.local_to_world("Bldg_Saloon", GoldTownChamber.BULL_AT_BAR)], 1.4)
	Ep2SpatialFit.attach_tap(bull.model)
	return c
