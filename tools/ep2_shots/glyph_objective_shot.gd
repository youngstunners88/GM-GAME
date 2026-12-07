extends Node
## F1 (FIX THE SHIT 2026-12-06, image3): the Dude's stables objective drawn by the real Ep2FpsHud, before and after.
## "before": the old line (curly apostrophes) with the glyph fallback removed, as the web build drew it (no system font).
## "after": the shipped line with GameManager's fallback installed.
## Run: xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --rendering-method gl_compatibility \
##      --path . res://tools/ep2_shots/glyph_objective_shot.tscn -- before|after
const OUT_DIR := "res://docs/founder-feedback/2026-12-06_fix_the_shit/captures/"
const OLD_LINE := "Mount your horse at Dude’s stables. Logan’s Lake is marked on your map."
const NEW_LINE := "Mount your horse at Dude's stables. Logan's Lake is marked on your map."

func _ready() -> void:
	var mode := "after"
	for a in OS.get_cmdline_user_args():
		mode = a
	var bg := ColorRect.new()
	bg.color = Color(0.45, 0.62, 0.82)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var bookman: Font = load("res://src/episode2/assets/weapons/armory/western_bookman.otf")
	if mode == "before":
		bookman.fallbacks = []
		bookman.allow_system_fallback = false           # the browser has no system fonts
	var hud := Ep2FpsHud.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(hud)
	hud.objective = OLD_LINE if mode == "before" else NEW_LINE
	for i in 12:
		await get_tree().process_frame
	hud.queue_redraw()
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	img.save_png(OUT_DIR + "f1_stables_objective_%s.png" % mode)
	print("F1_SHOT wrote ", mode, " drawn=", hud.drawn_texts)
	get_tree().quit()
