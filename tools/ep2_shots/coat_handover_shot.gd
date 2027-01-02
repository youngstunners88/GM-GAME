extends Node
## Renegade hands Lil Blunt the gold coat, seen from Lil Blunt's eye in the real auction room.
##   godot --rendering-driver opengl3 --path . res://tools/ep2_shots/coat_handover_shot.tscn -- out=<dir> [who=slow|rush] [ride] [every=0.4] [until=14]
## body: no handover; his whole body in the coat, seen by a director camera from four sides.
## slow: he stays where the film leaves him. rush: he runs straight for his horse and mounts. ride: also the first seconds in the saddle.
const ROAD := preload("res://src/episode2/chamber/auction_road.tscn")
const DT := 1.0 / 30.0
var _out := ".farm/coat"
var _who := "slow"
var _ride := false
var _every := 0.4
var _until := 14.0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("who="): _who = a.substr(4)
		elif a.begins_with("every="): _every = float(a.substr(6))
		elif a.begins_with("until="): _until = float(a.substr(6))
		elif a == "ride": _ride = true
		elif a == "body": _who = a
	DirAccess.make_dir_recursive_absolute(_out)
	RenderingServer.render_loop_enabled = false       # drawn only for the pictures
	var road: AuctionRoadChamber = ROAD.instantiate()
	road.handoff = {"road_mounted": false}
	add_child(road)
	road.set_physics_process(false)
	road.bind_armory(Ep2ArmoryState.post_hideout())
	road.setup(0, [], 0)
	road.set_process(false)
	road._claim_done = true
	road._spooked = true
	road.film_played = true
	road._player_pos = road.from_house(Vector3(1.5, 0, -2.0))
	while road.house() == null or not road.house().built:
		road.step(DT)
	road._hitched = true
	road._place_horse(road.from_house(Ep2AuctionHouse.HITCH + Vector3(1.3, 0, 0)), AuctionRoadChamber.ROAD_YAW - PI * 0.5)
	road.house().film_heist(road.hammer_men())
	for i in 5:
		road.step(DT)
	road._on_heist_film_done()
	road.release_look()
	road.cert.put_away()
	road.cert.amount = 0.0
	var hand := Ep2CoatHandover.of(road)
	var t: float = 0.0
	var next: float = 0.0
	var way: Array[Vector3] = [Vector3(0.6, 0, 1.0), Vector3(-1.5, 0, -6.0), Vector3(-3.6, 0, -15.0)]
	var was: int = -1
	if _who == "body":
		await _body(road)
		return
	while t < _until:
		if _who == "rush" and road._chase_t < 0.0 and t > 0.3:
			_run(road, way)
		road.step(DT)
		t += DT
		if hand.part != was:
			was = hand.part
			print("SHOT %s t=%.2f part=%s man=%s him=%s" % [_who, t, Ep2CoatHandover.Part.keys()[was], road.house().renegade.position.snapped(Vector3.ONE * 0.1), road.to_house(road._player_pos).snapped(Vector3.ONE * 0.1)])
			if was == Ep2CoatHandover.Part.GIVING:
				next = t
		var step_: float = 0.25 if was == Ep2CoatHandover.Part.GIVING else _every
		if t >= next:
			next = t + step_
			if DisplayServer.get_name() == "headless":
				print("SHOT %s t=%.1f man=%s him=%s" % [_who, t, road.house().renegade.position.snapped(Vector3.ONE * 0.1), road.to_house(road._player_pos).snapped(Vector3.ONE * 0.1)])
				continue
			RenderingServer.render_loop_enabled = true
			for i in 3:
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%05.2f_%s.png" % [_out, _who, t, Ep2CoatHandover.Part.keys()[was]])
			RenderingServer.render_loop_enabled = false
			if was == Ep2CoatHandover.Part.DONE and not _ride:
				_until = minf(_until, t + 0.9)
	print("SHOT done coat=%s seen=%.2f chase=%.2f" % [road.armory.gold_coat, hand.seen_giving, road._chase_t])
	get_tree().quit()


func _body(road: AuctionRoadChamber) -> void:
	Ep2GoldCoat.follow(road.armory)
	road.armory.put_on_gold_coat()
	road._player_pos = road.from_house(Vector3(0, 0, -9.0))
	road._player_node.position = road._player_pos
	for i in 4:
		var side: float = road._look_yaw + [0.5, PI - 0.4, PI * 0.5, 0.1][i]
		road._cam_goal_active = true
		road._cam_snap = true
		road._cam_goal_fov = 40.0
		road._cam_goal_look = road._player_pos + Vector3(0, 0.95, 0)
		road._cam_goal_pos = road._cam_goal_look + Vector3(sin(side), 0.18, cos(side)) * 2.9
		for k in 3:
			road._cam_snap = true
			road._update_camera(DT)
		if i == 3 and road._hero_anim != null:
			road._hero_anim.play("run")
			road._hero_anim.seek(0.25, true)
		RenderingServer.render_loop_enabled = true
		for k in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/body_%d.png" % [_out, i])
	print("SHOT done body")
	get_tree().quit()


func _run(road: AuctionRoadChamber, way: Array[Vector3]) -> void:
	var p: Vector3 = road.to_house(road._player_pos) * Vector3(1, 0, 1)
	while way.size() > 1 and p.distance_to(way[0]) < 0.5:
		way.pop_front()
	if road._can_remount():
		road._remount()
		return
	var d: Vector3 = (way[0] - p).normalized()
	var w: Vector3 = road.from_house(d) - road.from_house(Vector3.ZERO)
	road._look_yaw = lerp_angle(road._look_yaw, atan2(w.x, w.z), 0.25)
	road._player_pos = road.from_house(p + d * Ep2Interlude.RUN_SPEED * DT) + Vector3(0, road._player_pos.y, 0)
