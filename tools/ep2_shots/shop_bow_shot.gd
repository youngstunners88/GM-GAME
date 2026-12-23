extends Node
## The bow in the Armory's display case: the whole counter, then the case at eight turns, desktop and phone.
## OUT=<dir> godot --path . --rendering-driver opengl3 tools/ep2_shots/shop_bow_shot.tscn


func _ready() -> void:
	var out: String = OS.get_environment("OUT")
	if out == "":
		out = "user://shop_bow"
	DirAccess.make_dir_recursive_absolute(out)
	var vp := SubViewport.new()
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var shop := Ep2ArmoryShop.new()
	vp.add_child(shop)
	var st := Ep2ArmoryState.new()
	for id in Ep2ArmoryState.IDS:           # every tab shown: the smallest case
		st.acquire(id)
	for screen in [Vector2i(1280, 720), Vector2i(844, 390), Vector2i(390, 844)]:
		vp.size = screen
		shop.open_shop(st, 20)
		for i in Ep2ArmoryState.SHOP.size():
			if str(Ep2ArmoryState.SHOP[i]["id"]) == Ep2ArmoryState.BOW:
				shop.index = i
		for f in 4:
			await get_tree().process_frame
		for turn in 8:
			shop._case_turn.rotation.y = PI * 0.5 + turn * PI * 0.25
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var tag: String = "%dx%d_turn%d" % [screen.x, screen.y, turn]
			if turn == 0:
				vp.get_texture().get_image().save_png("%s/%s_counter.png" % [out, tag])
			shop._case_vp.get_texture().get_image().save_png("%s/%s_case.png" % [out, tag])
	print("SHOP_BOW_SHOTS_DONE")
	get_tree().quit()
