extends Node
## FIX THE SHIT 6 L10 (founder images l7/l8 2026-12-17): the first-person white horse's head and neck read as torn white shards.
## Rides the auction road mounted on each coat, looking ahead and down at the neck, and saves a frame per coat/pitch/anim time.
##   xvfb-run -a -s "-screen 0 1280x720x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility \
##       --path . res://tools/ep2_shots/horse_head_l10_shot.tscn -- out=<dir> [coats=white,brown]
var _out := ".farm/l10"
var _coats := ["white", "brown"]


func _save(name: String) -> void:
	for j in 4:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, name])


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("coats="): _coats = Array(a.substr(6).split(","))
	DirAccess.make_dir_recursive_absolute(_out)
	for coat in _coats:
		Ep2HorseCoat.ridden = coat
		var road: AuctionRoadChamber = load("res://src/episode2/chamber/auction_road.tscn").instantiate()
		road.handoff = {"road_mounted": true}
		add_child(road)
		road.set_physics_process(false)
		road.setup(0, [], 0)
		road.set_process(false)
		for layer in road.find_children("*", "CanvasLayer", true, false):
			(layer as CanvasLayer).visible = false
		var anim: AnimationPlayer = road._horse_anim
		var clips: Array = anim.get_animation_list() if anim != null else []
		for pitch in [-0.08, -0.45]:
			for t in [0.0, 0.37]:
				if anim != null and not clips.is_empty():
					anim.play("horse_walk" if anim.has_animation("horse_walk") else clips[0])
					anim.seek(t, true)
				road._look_pitch = pitch
				road._update_camera(0)
				road._place_horse(road._player_pos, road.ROAD_YAW)
				await _save("%s_p%d_t%d" % [coat, int(-pitch * 100), int(t * 100)])
		print("L10 clips ", clips)
		road.queue_free()
		await get_tree().process_frame
	print("L10_SHOT_DONE ", _out)
	get_tree().quit()
