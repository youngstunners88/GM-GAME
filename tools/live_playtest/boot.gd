extends SceneTree
## Boots the shipped index.pck + ep2_extras.pck and hands over to player.gd, which plays a plan with real input events.
## Run through scripts/live-playtest.py, never by hand.

func _initialize() -> void:
	var here: String = (get_script() as Script).resource_path.get_base_dir()
	var args: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.split("=", true, 1)
		if kv.size() == 2: args[kv[0]] = kv[1]
	print("[LIVE] extras mounted: ", ProjectSettings.load_resource_pack(str(args.get("extras", "")), false))
	await process_frame
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(str(args.plan)))
	var player: Node = (load(here + ("/ep1_player.gd" if plan.has("scene") else "/player.gd")) as GDScript).new()
	player.set("args", args)
	root.add_child(player)
