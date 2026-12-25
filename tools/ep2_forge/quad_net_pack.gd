extends SceneTree
## Packs quad_net_sim.py's output into the game resource: godot --headless --path . -s tools/ep2_forge/quad_net_pack.gd -- <in without extension>


func _init() -> void:
	var src: String = OS.get_cmdline_user_args()[0]
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + ".json"))
	var b: Resource = load("res://src/episode2/art/ep2_quad_net_bake.gd").new()
	for k in ["nx", "nz", "cell", "fps", "frames", "grip", "let_go"]:
		b.set(k, meta[k])
	b.data = FileAccess.get_file_as_bytes(src + ".bin")
	print("pack: ", error_string(ResourceSaver.save(b, "res://src/episode2/assets/woods/quad_net.res", ResourceSaver.FLAG_COMPRESS)), " ", b.data.size())
	quit()
