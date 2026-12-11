extends Node
## Player's-eye proof of the cow and the UFO (founder 2026-12-11; Ep2UfoAbduction). Lil Blunt walks down the street from the
## Certificates office toward Dude's stables on the Minister's referral, looking where he goes; the abduction fires the moment she is in
## his camera, and he keeps walking. Each frame is saved full size plus a 3x crop around her spot (the same pixels, enlarged).
##   Godot_v4.3 res://tools/ep2_shots/ufo_cow_shot.tscn -- out=docs/captures/ufo-cow
var c: GoldTownChamber
var vp: SubViewport
var out := "docs/captures/ufo-cow"
const DT := 1.0 / 60.0
const WALK := 1.35                                     # m/s, his walking pace
const STABLES := Vector3(-13.0, 1.5, 1222.0)
const AT := [0.0, 1.0, 2.2, 3.2, 4.6, 6.0, 7.3, 8.0, 8.6, 9.6]


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("out="): out = arg.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	GameManager.ep2_ufo_cow_done = false
	vp = SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	c = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	vp.add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	await get_tree().process_frame
	var u: Ep2UfoAbduction = c._ufo
	u.manual = true
	c._beat = GoldTownChamber.Beat.STABLES
	var pos := Vector3(-3.0, 0.0, 1352.0)
	_look(pos)
	await _shot("00_walking_cow_grazing", u)
	# walk until it fires
	var guard := 0
	while u.state == "grazing" and guard < 6000:
		pos.z -= WALK * DT
		_look(pos)
		c._tick_ufo(DT)
		guard += 1
	print("UFO fired at z %.1f, %.0f m from her" % [pos.z, Vector2(pos.x - u.COW_AT.x, pos.z - u.COW_AT.z).length()])
	var t := 0.0
	var k := 0
	while k < AT.size():
		if t >= AT[k]:
			await _shot("%02d_t%04.1fs" % [k + 1, t], u)
			k += 1
			continue
		pos.z -= WALK * DT
		_look(pos)
		u.step(DT)
		t += DT
	print("UFO_COW_SHOT: state %s, cow %s, saucer %s" % [u.state, str(u.cow), str(u.saucer)])
	get_tree().quit()


func _look(ground: Vector3) -> void:
	c._player_pos = ground
	var d: Vector3 = STABLES - (ground + Vector3(0, c.eye_height, 0))
	c._look_yaw = atan2(d.x, d.z)
	c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length()) + 0.08     # a touch up: the road, the ranch and the sky ahead
	c._update_camera(0)
	c._sync_visuals()


func _shot(label: String, u: Ep2UfoAbduction) -> void:
	for i in 4: await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image()
	img.save_jpg(out.path_join(label + ".jpg"), 0.9)
	var focus: Vector3 = c._visuals.global_transform * (u.COW_AT + Vector3(0, 7.0, 0))
	if c._camera.is_position_behind(focus):
		return
	var sp: Vector2 = c._camera.unproject_position(focus)
	var w := 1280 / 3
	var h := 720 / 3
	var r := Rect2i(clampi(int(sp.x) - w / 2, 0, 1280 - w), clampi(int(sp.y) - h / 2, 0, 720 - h), w, h)
	var crop: Image = img.get_region(r)
	crop.resize(w * 3, h * 3, Image.INTERPOLATE_LANCZOS)
	crop.save_jpg(out.path_join(label + "_x3.jpg"), 0.9)
