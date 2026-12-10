extends Node
## G2 round 2 (founder 2026-12-09: "the Armory, the Sharps lesson was never fixed"). The REAL Armory intro on real frames (the chamber runs
## itself, run with --fixed-fps 30), seen from Lil Blunt's eye at the counter through a fixed camera aimed at the lit case, saving EVERY frame
## of the two windows where master twitched: the start of SHARPS_SETDOWN (his arrival at the case) and the start of SHARPS_BACK (the put-back).
## Frame names carry the stage and its clock, so a master run and a fixed run line up frame for frame on one board.
##   xvfb-run -a godot --rendering-method gl_compatibility --fixed-fps 30 --path . res://tools/ep2_shots/g2_sharps_lesson_frames.tscn -- out=<dir>

const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const WINDOW_S := 0.9                          # seconds captured from the start of each window
const EYE_Y := 1.0                             # Lil Blunt's eye above the floor (he is small)
var _out := ".farm/g2_sharps_lesson"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = Vector2i(960, 540)
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var counter: Vector3 = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	c._player_pos = counter
	var cam := Camera3D.new()
	cam.fov = 50.0
	add_child(cam)
	cam.current = true
	c._advance_to(GoldTownChamber.Beat.ARMORY)
	var intro: Ep2ArmoryIntro = c.get_intro()
	var rich: Ep2TownFolk = c.get_rich()
	var S := Ep2ArmoryIntro.Stage
	var aimed := false
	var saved := 0
	for f in 30 * 90:
		await get_tree().process_frame
		if intro == null or intro.stage == S.GATLING_WALK or intro.is_done():
			break
		if not aimed and intro.stage == S.SHARPS_SETDOWN:
			# fixed from here on: from his eye at the counter to Rich's chest where he stands at the case
			aimed = true
			cam.global_position = counter + Vector3.UP * EYE_Y
			cam.look_at(rich.global_position + Vector3.UP * 1.25)
		if not aimed:
			continue
		var tag: String = ""
		if intro.stage == S.SHARPS_SETDOWN and intro.stage_time() <= WINDOW_S: tag = "a_setdown"
		elif intro.stage == S.SHARPS_BACK and intro.stage_time() <= WINDOW_S: tag = "b_back"
		if tag == "":
			continue
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		img.save_jpg("%s/%s_%04d.jpg" % [_out, tag, int(round(intro.stage_time() * 1000.0))], 0.85)
		saved += 1
	print("G2_SHARPS_LESSON_FRAMES: %d frames -> %s" % [saved, _out])
	get_tree().quit(0 if saved > 20 else 1)
