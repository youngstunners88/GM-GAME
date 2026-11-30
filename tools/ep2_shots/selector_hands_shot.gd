extends Node
## B9 (founder 2026-11-29, image15: "Fix this shit!!! The hands are aweful!!!"): Lil Blunt's first-person hands on every gun in the
## selector, at the hip and aimed, in the outdoor light of the founder's frame (Logan's Lake shore). Same fixture idea as weapon_grip_shot.
##   godot --rendering-method gl_compatibility --path . res://tools/ep2_shots/selector_hands_shot.tscn -- out=<dir> tag=<before|after> only=<id,...>
var room: Ep2Interlude
var viewport: SubViewport
var out: String = ".farm/selector_hands"
var tag: String = "after"
var only: PackedStringArray = PackedStringArray()


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="): out = arg.trim_prefix("out=")
		if arg.begins_with("tag="): tag = arg.trim_prefix("tag=")
		if arg.begins_with("only="): only = arg.trim_prefix("only=").split(",")
	DirAccess.make_dir_recursive_absolute(out)
	viewport = SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(viewport)
	room = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
	viewport.add_child(room)
	var state := Ep2ArmoryState.post_hideout()
	for id in Ep2ArmoryState.IDS:
		state.acquire(id)
	room.bind_armory(state)
	room.setup(0, [], 0)
	room.set_physics_process(false)
	await advance(0.5)
	for id in Ep2ArmoryState.IDS:
		if not only.is_empty() and not id in only:
			continue
		room.select_weapon(id)
		await advance(0.6)
		await capture("%s_%s_hip" % [tag, id])
		room.set_aim(true)
		await advance(0.6)
		await capture("%s_%s_ads" % [tag, id])
		room.set_aim(false)
		await advance(0.4)
	get_tree().quit()


func advance(seconds: float) -> void:
	var n: int = maxi(1, int(round(seconds * 60.0)))
	for i in n:
		room.step(1.0 / 60.0)
		await get_tree().process_frame


func capture(name: String) -> void:
	for j in 4:
		await RenderingServer.frame_post_draw
	viewport.get_texture().get_image().save_png("%s/%s.png" % [out, name])
