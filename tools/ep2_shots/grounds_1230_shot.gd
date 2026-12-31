extends Node
## The auction grounds from a free camera: the door and its doorman, the horse's walk to the rail, and the smoke beside the hall.
##   godot --rendering-method gl_compatibility --fixed-fps 30 --path . res://tools/ep2_shots/grounds_1230_shot.tscn -- out=<dir> from=12
const DT := 1.0 / 30.0
var _out := ".farm/grounds_1230"
var _from := 0.0                       # metres off the road's middle when he gets down
var _s: Ep2SessionRoot
var _road: AuctionRoadChamber
var _cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("from="): _from = float(a.substr(5))
	DirAccess.make_dir_recursive_absolute(_out)
	_s = Ep2SessionRoot.new()
	add_child(_s)
	_s.set_process(false)
	_s.configure(Episode2Tracks.LEGS, true)
	_s.armory.restore(Ep2ArmoryState.new().snapshot())
	Ep2Playtest.grant(_s.armory)
	_s._segment = 0
	_s._chain_id = "auction_road"
	_s._enter_chamber()
	await _frames(90)
	_road = _s.get_active() as AuctionRoadChamber
	_road.set("debug_invulnerable", true)
	_road.set("_claim_done", true)
	var house: Ep2AuctionHouse = _road._house
	while not house.built:
		house.build_next()
		await get_tree().process_frame
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.far = 900.0
	add_child(_cam)
	_road._player_pos = _road.at(AuctionRoadChamber.DISMOUNT_S + 0.05, _from)
	var walked: Array = []
	for i in 420:
		await _frames(1)
		var at: Vector3 = _road.to_house(_road._horse.position)
		walked.append(Vector2(at.x, at.z))
		if i % 45 == 15:
			await _shot("horse_%03d" % i, Vector3(-1.0, 4.2, -25.0), Vector3(-5.0, 0.8, -15.0))
	var near := INF
	for p: Vector2 in walked:
		for post: Vector3 in Ep2AuctionHouse.LAMP_POSTS:
			if p.distance_to(Vector2(post.x, post.z)) < near:
				near = p.distance_to(Vector2(post.x, post.z))
				print("GROUNDS near ", p, " post ", post, " ", near)
	print("GROUNDS horse ends ", walked.back(), " nearest post ", near)
	_road._player_pos = _road.from_house(Vector3(0, 0, -3.5))
	await _frames(30)
	_road._player_pos = _road.from_house(Vector3(-12.0, 0, -30.0))
	await _frames(2)
	_road._player_pos = _road.from_house(Vector3(0, 0, -3.5))
	await _shot("door", Vector3(0.5, 1.7, -4.6), Vector3(0.8, 2.0, 1.3))
	await _shot("rail", Vector3(-1.2, 1.7, -23.0), Vector3(-5.6, 0.9, -14.0))
	await _shot("doorman", Vector3(2.2, 1.55, -1.2), Vector3(2.6, 1.2, 1.3))
	await _shot("doorman_side", Vector3(0.6, 1.5, 0.2), Vector3(2.6, 1.15, 1.3))
	var lamp := OmniLight3D.new()
	lamp.light_energy = 2.5
	lamp.omni_range = 5.0
	add_child(lamp)
	for row in [["close_front", Vector3(2.55, 1.4, -0.2)], ["close_left", Vector3(3.6, 1.35, 0.3)], ["close_right", Vector3(1.5, 1.35, 0.3)],
			["close_above", Vector3(2.6, 2.2, 0.3)], ["close_shoulders", Vector3(2.6, 1.75, 0.55)]]:
		lamp.global_position = _road.from_house(row[1] + Vector3(0, 0.3, 0))
		await _shot(row[0], row[1], Vector3(2.6, 1.55 if row[0] == "close_shoulders" else 1.15, 1.3))
	lamp.queue_free()
	await _shot("smoke", Vector3(13.0, 2.0, 24.0), Vector3(17.0, 1.0, 27.0))
	await _shot("smoke_side", Vector3(14.0, 1.9, 29.5), Vector3(17.0, 1.0, 26.5))
	await _shot("smoke_far", Vector3(17.0, 2.0, 6.0), Vector3(17.0, 2.0, 27.0))
	await _shot("kettle", Vector3(-14.5, 2.0, 14.5), Vector3(-19.0, 1.0, 18.0))
	get_tree().quit(0)


func _shot(tag: String, eye: Vector3, look: Vector3) -> void:
	_cam.global_position = _road.from_house(eye)
	_cam.look_at(_road.from_house(look))
	_cam.make_current()
	_road._hud.visible = false
	_road._camera.visible = false
	for j in 3: await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_out, tag])


func _frames(n: int) -> void:
	for i in n:
		RenderingServer.render_loop_enabled = false
		var a: Node = _s.get_active()
		a.set_physics_process(false)
		_s.step(DT)
		_s.world_routes.tick(_s, DT)
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
