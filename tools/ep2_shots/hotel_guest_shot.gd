extends Node
## The Grand Hotel's invited woman, through Lil Blunt's eyes: she takes the Bitcoin, tucks it away, walks to Room 2 and sits on the bed.
## Run: xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy --fixed-fps 60 --path . res://tools/ep2_shots/hotel_guest_shot.tscn -- out=<dir> who=<0-2>
const DT := 1.0 / 30.0
var out := "user://hotel_guest"
var who := 1
var town: GoldTownChamber
var h: Ep2GrandHotel
var at := Vector3.ZERO


func _ready() -> void:
	RenderingServer.render_loop_enabled = false       # only the kept frames are drawn; needs --fixed-fps
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("who="): who = int(a.substr(4))
	DirAccess.make_dir_recursive_absolute(out)
	town = load("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(town)
	town.setup(0, [], 0)
	town.set_process(false)
	town.set_physics_process(false)
	town._advance_to(town.Beat.GEARED)
	town._show_active = false
	h = town._hotel
	h.spawn_all()
	h.nights_paid = 1
	GameManager.token_purse["btc"] = 5
	var g: Ep2HotelGuest = h.guests[who]
	at = Vector3(Ep2GrandHotel.WINDOWS[who], Ep2GrandHotel.FLOOR_UP, -1.42)
	await _play(1.0, g)
	town._hotel_try()
	while not g._reaching: await _play(DT, g)
	var clock := 0.0
	for stop in [0.45, 0.8, 1.2, 1.6, 1.95, 2.6]:
		await _play(stop - clock, g)
		clock = stop
		await _shot("%d_take_%03d" % [who, int(stop * 100)])
	at = Vector3(0.9, Ep2GrandHotel.FLOOR_UP, -3.3)
	for i in 3:
		await _play(1.6, g)
		await _shot("%d_walk_%d" % [who, i])
	for i in 80:
		if g.stage == Ep2HotelGuest.Stage.LOWER: break
		at = Vector3(0.9, Ep2GrandHotel.FLOOR_UP, -3.3) if g.folk.position.z > -6.0 else Vector3(0.7, Ep2GrandHotel.FLOOR_UP, -6.35)
		await _play(0.25, g)
	at = Vector3(0.75, Ep2GrandHotel.FLOOR_UP, -6.5)
	await _play(0.3, g)
	await _shot("%d_sit_0" % who)
	await _play(2.0, g)
	await _shot("%d_sit_1" % who)
	get_tree().quit()


func _play(secs: float, g: Ep2HotelGuest) -> void:
	for i in int(roundf(secs / DT)):
		_look(g)
		town.step(DT)
		await get_tree().process_frame
		await get_tree().process_frame


func _look(g: Ep2HotelGuest) -> void:
	town._player_pos = h.world_of(at)
	h.level = 1
	town._ground_y = town._player_pos.y
	var d: Vector3 = h.world_of(g.folk.position + Vector3(0, 1.2 if not g.is_seated() else 0.8, 0)) - (town._player_pos + Vector3.UP * town.eye_height)
	town._look_yaw = atan2(d.x, d.z)
	town._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	town._update_camera(0)


func _shot(label: String) -> void:
	town._vm.set_shown(false)
	town._hud_layer.hide()
	RenderingServer.render_loop_enabled = true
	for i in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(label + ".png"))
	RenderingServer.render_loop_enabled = false
