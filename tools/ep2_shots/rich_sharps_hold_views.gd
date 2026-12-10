extends Node
## RICH HOLDS THE SHARPS IN FRONT OF HIM (founder 2026-12-10: "does Rich hold the rifle correctly in front of him"). The REAL Armory intro
## (run with --fixed-fps 30) from three cameras drawn on the same frame - FRONT (face on, where he presents it), Lil Blunt's EYE at the
## counter, and his SIDE - every 0.25 s of the case stages (reach, talk, put-back). On every drawn skeleton pass (skeleton_updated, the
## pose the player sees) it measures:
##   - each wrist to its measured contact on the rifle (Ep2ArmoryPose.wrist_on_rifle), in cm, while that hand is meant to be on it;
##   - where the rifle is in Rich's own frame (cm in front of his chest, height) and where the muzzle points (degrees off Lil Blunt).
## Writes <out>/<stage>_<ms>_{front,eye,side}.jpg and <out>/hold.csv, prints RICH_SHARPS_HOLD: lines.
##   xvfb-run -a godot --rendering-method gl_compatibility --fixed-fps 30 --path . res://tools/ep2_shots/rich_sharps_hold_views.tscn -- out=<dir>
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const EVERY_S := 0.25
var _out := ".farm/rich-sharps-hold"
var _vps: Dictionary = {}
var _cams: Dictionary = {}
var _rows: Array = []
var _sk: Skeleton3D = null
var _c: GoldTownChamber = null
var _rich: Ep2TownFolk = null
var _intro: Ep2ArmoryIntro = null
var _player: Vector3 = Vector3.ZERO
var _last: Dictionary = {}
var _at: Array = []                    # at=STAGE:t,STAGE:t... : shots only at these moments (e.g. at=4:2.0,3:3.4), for a quick look
var _talk_s := INF                     # talk_s=N: shots of only the first N s of the 22 s talk (it holds still; the frames are slow)
var _shots := true                     # shots=0: numbers only (run --headless; the frames cost seconds each in software)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		if a == "shots=0": _shots = false
		if a.begins_with("talk_s="): _talk_s = float(a.substr(7))
		if a.begins_with("at="):
			for pair in a.substr(3).split(","): _at.append([int(pair.get_slice(":", 0)), float(pair.get_slice(":", 1))])
	DirAccess.make_dir_recursive_absolute(_out)
	get_window().size = Vector2i(320, 180)
	_c = TOWN.instantiate()
	add_child(_c)
	_c.setup(0, [], 0)
	await get_tree().process_frame
	var counter: Vector3 = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	_c._player_pos = counter
	_player = counter
	for v in ["front", "eye", "side"]:
		var vp := SubViewport.new()
		vp.size = Vector2i(720, 720) if v != "eye" else Vector2i(960, 540)
		vp.world_3d = get_viewport().world_3d
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var cam := Camera3D.new()
		cam.fov = 40.0 if v != "eye" else 50.0
		vp.add_child(cam)
		cam.current = true
		_vps[v] = vp
		_cams[v] = cam
	_c._advance_to(GoldTownChamber.Beat.ARMORY)
	_intro = _c.get_intro()
	_rich = _c.get_rich()
	_sk = _rich.model.find_children("*", "Skeleton3D", true, false)[0]
	_sk.skeleton_updated.connect(_measure)
	var S := Ep2ArmoryIntro.Stage
	var next_shot := 0.0
	var last_stage := -1
	var saved := 0
	for f in 30 * 120:
		await get_tree().process_frame
		if _intro == null or _intro.is_done() or _intro.stage == S.GATLING_WALK:
			break
		var st: int = _intro.stage
		if st not in [S.SHARPS_SETDOWN, S.SHARPS_REACH, S.SHARPS_TALK, S.SHARPS_BACK]:
			continue
		if st != last_stage:
			last_stage = st
			next_shot = 0.0
		_aim()
		if not _shots:
			continue
		if not _at.is_empty():
			var hit := false
			for w in _at:
				if int(w[0]) == st and absf(_intro.stage_time() - float(w[1])) < 0.017: hit = true
			if not hit:
				continue
		elif _intro.stage_time() + 1e-4 < next_shot:
			continue
		if st == S.SHARPS_TALK and _intro.stage_time() > _talk_s:
			continue
		next_shot += EVERY_S
		await RenderingServer.frame_post_draw
		var tag := "%d_%s_%04d" % [st, String(S.keys()[st]).to_lower(), int(round(_intro.stage_time() * 1000.0))]
		for v in _vps:
			(_vps[v] as SubViewport).get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [_out, tag, v], 0.85)
		saved += 1
	_report(saved)


## Cameras placed off Rich where he stands now: FRONT on the line from him to Lil Blunt (the way he presents it), SIDE square to that.
func _aim() -> void:
	var r: Vector3 = _rich.global_position
	var to_p: Vector3 = Vector3(_player.x - r.x, 0, _player.z - r.z).normalized()
	var chest: Vector3 = r + Vector3.UP * 1.15
	var side: Vector3 = to_p.cross(Vector3.UP).normalized()
	(_cams["front"] as Camera3D).global_position = chest + to_p * 1.9 + Vector3.UP * 0.15
	(_cams["side"] as Camera3D).global_position = chest + side * 1.6 + Vector3.UP * 0.1
	(_cams["eye"] as Camera3D).global_position = _player + Vector3.UP * 1.0
	for v in _cams:
		(_cams[v] as Camera3D).look_at(chest)


func _rifle() -> Node3D:
	var held: Node3D = _rich.held_prop("Sharps")
	if held != null:
		return held
	var cs = _c.get("_case")
	return cs.rifle if cs != null else null


## The drawn pose (skeleton_updated: every modifier, the IK included, has run).
func _measure() -> void:
	if _intro == null:
		return
	var S := Ep2ArmoryIntro.Stage
	var st: int = _intro.stage
	if st not in [S.SHARPS_REACH, S.SHARPS_TALK, S.SHARPS_BACK]:
		return
	var gun: Node3D = _rifle()
	if gun == null:
		return
	var t: float = _intro.stage_time()
	# the held rifle from its bone's drawn pose (as tests/ep2_rich_grip_test), not gun.global_transform: its BoneAttachment3D may update
	# after this handler on the same pass, which read one stale frame at the hand-over
	var gx: Transform3D = gun.global_transform
	if gun.get_parent() is BoneAttachment3D:
		var att: BoneAttachment3D = gun.get_parent()
		gx = _sk.global_transform * _sk.get_bone_global_pose(_sk.find_bone(att.bone_name)) * gun.transform
	var row := {"stage": String(S.keys()[st]), "t": t, "held": _rich.held_prop("Sharps") != null}
	for side in ["Left", "Right"]:
		var wrist: Vector3 = _sk.global_transform * _sk.get_bone_global_pose(SOLVE._find(_sk, side + "Hand")).origin
		row[side] = wrist.distance_to(gx * POSE.wrist_on_rifle(side)) * 100.0
	var r: Vector3 = _rich.global_position
	var to_p: Vector3 = Vector3(_player.x - r.x, 0, _player.z - r.z).normalized()
	var mid: Vector3 = gx * ((POSE.wrist_on_rifle("Left") + POSE.wrist_on_rifle("Right")) * 0.5)
	row["front_cm"] = (mid - r).dot(to_p) * 100.0
	row["height_cm"] = (mid.y - r.y) * 100.0
	var muzzle: Vector3 = gx.basis.z.normalized()
	var at_player: Vector3 = (_player + Vector3.UP * 1.0 - mid).normalized()
	row["muzzle_off_player_deg"] = rad_to_deg(muzzle.angle_to(at_player))
	var ap: AnimationPlayer = _rich.anim_player()
	row["anim"] = "%s@%.2f" % [ap.current_animation, ap.current_animation_position] if ap != null else "-"
	row["elev_deg"] = rad_to_deg(asin(clampf(muzzle.y, -1.0, 1.0)))     # 0 = level, 90 = standing straight up
	var head: Vector3 = _sk.global_transform * _sk.get_bone_global_pose(SOLVE._find(_sk, "Head")).origin
	row["scope_to_head_cm"] = (gx * Vector3(0, 0.07, 0.0)).distance_to(head) * 100.0
	# the whole barrel, grip to muzzle, to his FACE (a little up and out from the head bone): a barrel swept up past his face read as
	# the scope "near the grip" being far from it (founder 2026-12-10)
	var face: Vector3 = head + Vector3.UP * 0.09 * _sk.global_basis.get_scale().y + _rich.global_basis.z.normalized() * 0.08
	var g0: Vector3 = gx.origin
	var g1: Vector3 = gx * (gun.get_node("Muzzle") as Node3D).position if gun.has_node("Muzzle") else gx * Vector3(0, 0, 1.2)
	var seg: Vector3 = g1 - g0
	var u: float = clampf((face - g0).dot(seg) / maxf(seg.length_squared(), 1e-6), 0.0, 1.0)
	row["barrel_to_face_cm"] = (g0 + seg * u).distance_to(face) * 100.0
	_rows.append(row)


func _report(saved: int) -> void:
	var f := FileAccess.open(_out.path_join("hold.csv"), FileAccess.WRITE)
	f.store_line("stage,t,held,left_cm,right_cm,front_cm,height_cm,muzzle_off_player_deg,elev_deg,scope_to_head_cm,barrel_to_face_cm,anim")
	var worst := {}
	for r in _rows:
		f.store_line("%s,%.3f,%s,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%.1f,%s" % [r.stage, r.t, r.held, r.Left, r.Right, r.front_cm, r.height_cm, r.muzzle_off_player_deg, r.elev_deg, r.scope_to_head_cm, r.barrel_to_face_cm, r.anim])
		var k: String = r.stage
		if not worst.has(k):
			worst[k] = {"n": 0, "Lmax_held": 0.0, "Rmax_held": 0.0, "front_min": 1e9, "front_max": -1e9, "muzzle_min": 999.0, "h_min": 1e9, "h_max": -1e9}
		var w: Dictionary = worst[k]
		w.n += 1
		if r.held:
			w.Lmax_held = maxf(w.Lmax_held, r.Left)
			w.Rmax_held = maxf(w.Rmax_held, r.Right)
			w.front_min = minf(w.front_min, r.front_cm)
			w.front_max = maxf(w.front_max, r.front_cm)
			w.h_min = minf(w.h_min, r.height_cm)
			w.h_max = maxf(w.h_max, r.height_cm)
		w.muzzle_min = minf(w.muzzle_min, r.muzzle_off_player_deg)
	f.close()
	for k in worst:
		var w: Dictionary = worst[k]
		print("RICH_SHARPS_HOLD %s: %d drawn frames; while in his hands: left wrist worst %.1f cm, right wrist worst %.1f cm off the contact, rifle %.0f..%.0f cm in front of him at %.0f..%.0f cm high; muzzle never nearer than %.0f deg to Lil Blunt" % [
			k, w.n, w.Lmax_held, w.Rmax_held, w.front_min, w.front_max, w.h_min, w.h_max, w.muzzle_min])
	print("RICH_SHARPS_HOLD: %d shots x3 -> %s" % [saved, _out])
	get_tree().quit(0 if saved > 5 else 1)
