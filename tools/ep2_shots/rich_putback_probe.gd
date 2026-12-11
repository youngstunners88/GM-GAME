extends Node
## Rich's Sharps put-back, measured (founder 2026-12-11: "he holds it upright in front of his face"). The REAL Armory intro at a fixed 30 fps;
## every frame of SHARPS_BACK: the rifle's tilt from vertical (deg), its muzzle height over his head, the nearest distance from his head to the
## barrel line, and a JPG every 0.1 s from Lil Blunt's eye. Prints one line per frame and the worst frame.
##   xvfb-run -a godot --rendering-method gl_compatibility --fixed-fps 30 --path . res://tools/ep2_shots/rich_putback_probe.tscn -- out=<dir>

const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const EYE_Y := 1.0
var _out := ".farm/rich_putback"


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
	var next_shot := 0.0
	var worst := {"upright": 0.0, "t": -1.0}
	var n := 0
	var worst_step := {"deg": 0.0, "t": -1.0, "tag": ""}
	var prev_q := Quaternion.IDENTITY
	var prev_ok := false
	var prev_tag := ""
	var worst_aim := {"deg": 180.0, "t": -1.0, "tag": ""}
	for f in 30 * 90:
		await get_tree().process_frame
		if intro == null or intro.stage == S.GATLING_WALK or intro.is_done():
			break
		if not aimed and intro.stage == S.SHARPS_SETDOWN:
			aimed = true
			cam.global_position = counter + Vector3.UP * EYE_Y
			cam.look_at(rich.global_position + Vector3.UP * 1.25)
		if intro.stage != S.SHARPS_BACK and intro.stage != S.SHARPS_REACH:
			continue
		var tag: String = "PUTBACK" if intro.stage == S.SHARPS_BACK else "LIFTOUT"
		var t: float = intro.stage_time()
		var gun: Node3D = rich.held_prop("Sharps")
		var case_: Ep2SharpsCase = c.get("_case") as Ep2SharpsCase
		if gun == null and case_ != null: gun = case_.rifle
		if gun == null:
			continue
		var xf: Transform3D = gun.global_transform
		var axis: Vector3 = xf.basis.z.normalized()                  # muzzle +z
		var tilt: float = rad_to_deg(acos(clampf(absf(axis.y), 0.0, 1.0)))   # 0 = vertical
		var head: Vector3 = _head(rich)
		var mz: Node3D = gun.find_child("Muzzle", true, false) as Node3D
		var muzzle: Vector3 = mz.global_position if mz != null else xf.origin + axis
		var d: float = Geometry3D.get_closest_point_to_segment(head, xf.origin, muzzle).distance_to(head)
		var upright: float = 90.0 - tilt
		if prev_ok and prev_tag == tag:
			var step: float = rad_to_deg(prev_q.angle_to(xf.basis.orthonormalized().get_rotation_quaternion()))
			if step > worst_step["deg"]:
				worst_step = {"deg": step, "t": t, "tag": tag}
		prev_q = xf.basis.orthonormalized().get_rotation_quaternion()
		prev_ok = true
		prev_tag = tag
		var eye: Vector3 = counter + Vector3.UP * EYE_Y
		var at_player: float = rad_to_deg(axis.angle_to(eye - muzzle))   # 0 = the muzzle points straight at Lil Blunt
		if at_player < worst_aim["deg"]:
			worst_aim = {"deg": at_player, "t": t, "tag": tag}                               # 90 = straight up
		print(tag + " t=%.3f tilt_from_vertical=%.1f muzzle_over_head=%.2f head_to_barrel=%.2f held=%s local_axis=%s yaw=%.1f" % [t, tilt, muzzle.y - head.y, d, str(rich.held_prop("Sharps") != null), str((rich.global_basis.orthonormalized().inverse() * axis).snapped(Vector3.ONE * 0.01)), rad_to_deg(rich.global_rotation.y)])
		if tag == "PUTBACK" and upright > worst["upright"] and d < 0.45:
			worst = {"upright": upright, "t": t, "d": d}
		if tag == "PUTBACK" and t >= next_shot and DisplayServer.get_name() != "headless":
			next_shot += 0.1
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/back_%04d.jpg" % [_out, int(round(t * 1000.0))], 0.85)
		n += 1
	print("RIFLE_FASTEST_TURN_PER_FRAME: %s" % str(worst_step))
	print("MUZZLE_NEAREST_TO_PLAYER: %s" % str(worst_aim))
	print("PUTBACK_WORST upright-near-face: %s over %d frames" % [str(worst), n])
	get_tree().quit(0)


func _head(rich: Ep2TownFolk) -> Vector3:
	for sk in rich.model.find_children("*", "Skeleton3D", true, false):
		var s: Skeleton3D = sk
		for i in s.get_bone_count():
			if s.get_bone_name(i).to_lower().ends_with("head"):
				return s.global_transform * s.get_bone_global_pose(i).origin
	return rich.global_position + Vector3.UP * 1.6
