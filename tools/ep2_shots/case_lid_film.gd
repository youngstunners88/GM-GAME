extends Node
## Films Rich opening the Sharps case and shutting it again on REAL engine frames (run with --fixed-fps 30): Lil Blunt's eye on the left, a
## close witness camera on the right, plus a per-frame table (case_lid.tsv) of the lid, his left hand against the lid's pull, his right against the rifle's grip,
## his spine lean and every gated bone's speed. The walk and the talk are not drawn, so a run stays near a minute.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --rendering-method gl_compatibility --fixed-fps 30 \
##     --path . res://tools/ep2_shots/case_lid_film.tscn -- out=.farm/lid [only=out|back] [novideo]
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")
const BONES := ["Hips", "Spine2", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]
const SIZE := Vector2i(480, 400)
var _out := ".farm/lid"
var _only := ""
var _video := true
var _every := 2                                   # draw every Nth frame (the table keeps all of them)
var _views: Array = []


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("only="): _only = a.substr(5)
		elif a.begins_with("every="): _every = int(a.substr(6))
		elif a == "novideo": _video = false
	DirAccess.make_dir_recursive_absolute(_out)
	get_viewport().disable_3d = true
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var L := func(p: Vector3) -> Vector3: return Ep2GoldTown.local_to_world("Bldg_Armory", p)
	c._player_pos = L.call(GoldTownChamber.ARMORY_SPOT)
	if _video:
		_view(L.call(Vector3(0.9, 1.35, -3.3)), L.call(Vector3(2.3, 1.15, -5.4)), 42.0)
		_view(L.call(Vector3(1.0, 1.75, -6.9)), L.call(Vector3(2.35, 1.12, -5.4)), 44.0)
	c._advance_to(GoldTownChamber.Beat.ARMORY)
	var intro: Ep2ArmoryIntro = c.get_intro()
	var rich: Ep2TownFolk = c.get_rich()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(rich.model)
	var tap: Ep2SpatialTap = Ep2SpatialFit.attach_tap(rich.model)
	var case_node: Ep2SharpsCase = c.get("_case")
	var idx := {}
	for b in BONES: idx[b] = SOLVE._find(sk, b)
	var S := Ep2ArmoryIntro.Stage
	var tsv := FileAccess.open(_out + "/case_lid.tsv", FileAccess.WRITE)
	tsv.store_line("stage\tt\tlid\tpull_cm\tgrip_cm\tlean_deg\t" + "\t".join(BONES))
	var n := 0
	for i in 30 * 120:
		await get_tree().process_frame
		if intro.stage == S.SHARPS_TALK and intro.stage_time() > 0.6:
			intro._i = 99                                          # the words are not under test: straight on to the put-back
			intro._line_t = 0.0
		var on: bool = (intro.stage == S.SHARPS_REACH and _only != "back") or (intro.stage == S.SHARPS_SETDOWN and intro.stage_time() > 1.1 and _only != "back") \
			or (intro.stage == S.SHARPS_TALK) or (intro.stage == S.SHARPS_BACK and _only != "out")
		for v in _views: (v as SubViewport).render_target_update_mode = SubViewport.UPDATE_ALWAYS if on and n % _every == 0 else SubViewport.UPDATE_DISABLED
		if intro.stage >= S.GATLING_WALK or (_only == "out" and intro.stage == S.SHARPS_BACK): break
		if not on: continue
		var hand: Transform3D = tap.world(idx.RightHand)
		var lean: float = rad_to_deg((tap.world(idx.Spine2).origin - tap.world(idx.Hips).origin).angle_to(Vector3.UP))
		var row := [S.keys()[intro.stage], "%.3f" % intro.stage_time(), "%.3f" % case_node.lid_angle,
			"%.1f" % (tap.world(idx.LeftHand).origin.distance_to(case_node._pull_wrist(case_node.lid_angle)) * 100.0),
			"%.1f" % (hand.origin.distance_to(case_node.rifle.global_transform * POSE.wrist_on_rifle("Right")) * 100.0), "%.1f" % lean]
		for b in BONES:
			var p: Vector3 = tap.world(idx[b]).origin
			row.append("%.4f,%.4f,%.4f" % [p.x, p.y, p.z])
		tsv.store_line("\t".join(row))
		if _video and n % _every == 0:
			await RenderingServer.frame_post_draw
			var img := Image.create(SIZE.x * _views.size(), SIZE.y, false, Image.FORMAT_RGB8)
			for k in _views.size():
				var g: Image = (_views[k] as SubViewport).get_texture().get_image()
				g.convert(Image.FORMAT_RGB8)
				img.blit_rect(g, Rect2i(Vector2i.ZERO, SIZE), Vector2i(SIZE.x * k, 0))
			img.save_jpg("%s/f_%04d.jpg" % [_out, n], 0.9)
		n += 1
	tsv.close()
	print("CASE_LID_FILM frames ", n, " ", _out)
	get_tree().quit()


func _view(at: Vector3, look: Vector3, fov: float) -> void:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = fov
	vp.add_child(cam)
	cam.global_position = at
	cam.look_at(look, Vector3.UP)
	cam.make_current()
	_views.append(vp)
