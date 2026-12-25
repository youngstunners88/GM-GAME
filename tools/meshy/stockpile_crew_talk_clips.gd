extends "res://tools/meshy/stockpile_crew_clips.gd"
## Add the talking clips to the crew's library from the townsman's own (no raw Meshy files needed):
##   godot --headless --path . -s tools/meshy/stockpile_crew_talk_clips.gd -- <repo root with a trailing slash>


func _initialize() -> void:
	var root_dir: String = OS.get_cmdline_user_args()[0]
	var lib := load("res://" + OUT) as AnimationLibrary
	for c in ["Talk", "Greet", "Alert", "Inspect"]:
		if lib.has_animation(c):
			lib.remove_animation(c)
		var src: Dictionary = _open(root_dir + TOWNSMAN, c)
		_add(lib, c, _cut(src, 0.0, (src.anim as Animation).length, 10), c != "Greet")
	print("saved ", ResourceSaver.save(lib, root_dir + OUT, ResourceSaver.FLAG_COMPRESS), " ", lib.get_animation_list())
	quit()
