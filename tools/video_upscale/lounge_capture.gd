extends Node
## Renders the Smoke Lounge and saves a screenshot after the brand video has run.
## Args after --: out=<png> hd=0|1 at=<seconds>
func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.split("=", true, 1)
		if kv.size() == 2:
			args[kv[0]] = kv[1]
	if str(args.get("hd", "1")) == "0":
		LoungeVideoHD.force_path = "/nonexistent.ogv"
	add_child(load("res://src/level/secret_realm.tscn").instantiate())
	await get_tree().create_timer(float(args.get("at", "6"))).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(str(args.get("out", "user://lounge.png")))
	get_tree().quit()
