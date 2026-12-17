extends Node
## Captures for the 2026-12-16 auction new rich crowd, from the REAL road room under xvfb-run (Compatibility renderer):
## wide hall before the auction and mid-auction, flee/Alert, every new person full body + face close-up against the hall light,
## and the gold-jewellery close shots. Filenames are stable so the shell montage step can label them.
##   xvfb-run -a -s "-screen 0 1280x720x24" $G --rendering-driver opengl3 --rendering-method gl_compatibility \
##     --resolution 960x720 res://tools/ep2_shots/auction_new_people_shot.tscn -- out=<dir>
const NEW_PEOPLE := "res://src/episode2/extras/auction/new_people.gd"
var _out := ".farm/auction_new_people"
var _game_t: float = 0.0
var _p_age: Dictionary = {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			_out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(_out)
	var vp := SubViewport.new()
	vp.size = Vector2i(960, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var road: AuctionRoadChamber = (load("res://src/episode2/chamber/auction_road.tscn") as PackedScene).instantiate()
	road.handoff = {"road_mounted": false}
	vp.add_child(road)
	road.set_physics_process(false)
	road.bind_armory(Ep2ArmoryState.post_hideout())
	road.setup(0, [], 0)
	road._claim_done = true
	road._spooked = true
	var house: Ep2AuctionHouse = road.house()
	if house == null or not house.built:
		print("CAPTURE_FAIL hall not built")
		get_tree().quit(1)
		return
	# clean pictures: no HUD captions, no first-person gun/gloves in the hall shots or portraits
	if road._hud_layer != null:
		road._hud_layer.visible = false
	for vi in road.find_children("*", "VisualInstance3D", true, false):
		if int((vi as VisualInstance3D).layers) & Ep2Viewmodel.VM_LIGHT_LAYER:
			(vi as VisualInstance3D).visible = false
	# 1. wide shots before the auction starts (porch mark keeps phase "" until the player steps inside)
	await _shoot(vp, road, "wide_porch", Vector3(0.0, 0.0, 2.75), Vector3(0.0, 1.5, 20.0), 0.0)
	room_phase_set(house, "capture")
	await _shoot(vp, road, "wide_floor", Vector3(0.0, 0.0, 8.6), Vector3(0.0, 1.5, 20.0), 0.0)
	# 2. mid-auction (calls)
	room_phase_set(house, "calls")
	road._player_pos = road.from_house(Vector3(0.4, 0.12, 9.0))
	for i in 240:
		road.step(1.0 / 30.0)
	await _shoot(vp, road, "mid_auction_calls", Vector3(0.4, 0.0, 9.4), Vector3(0.0, 1.5, 21.0), 0.0)
	# 2b. existing cast faces for the no-duplicates board (each unique existing hall model once, standing)
	var sitters: Array = []
	for row in house._sitters:
		sitters.append(row[0])
	var seen_existing: Dictionary = {}
	for f0 in house._folk + [house.jack, house.renegade]:
		if f0 == null or not is_instance_valid(f0):
			continue
		var ef: Ep2TownFolk = f0
		if str(ef.name).begins_with("AuctionCrowd") or ef.dead or ef.is_walking() or sitters.has(ef) or ef.model == null:
			continue
		var mp: String = ef.model.scene_file_path
		if mp == "" or seen_existing.has(mp):
			continue
		seen_existing[mp] = true
		if not house.inside(ef.position) and ef.position.z < 0.2:
			continue
		var eyaw: float = ef.rotation.y
		var efwd := Vector3(sin(eyaw), 0.0, cos(eyaw))
		var ebase: Vector3 = ef.position
		var eeye: Vector3 = _safe_eye(house, ebase, efwd, 1.25)
		var eat: Vector3 = ebase + Vector3(0.0, ef.height_m * 0.9, 0.0)
		await _shoot(vp, road, "existing_%s_face" % mp.get_file().get_basename(), eeye, eat, 0.0)
	# 3. every new person: full body front and face close-up (their own facing); freeze the chatter so people hold their marks
	room_phase_set(house, "capture")
	road._player_pos = road.from_house(Vector3(0.4, 0.12, 9.0))
	for i in 20:
		road.step(1.0 / 30.0)
	var np: GDScript = load(NEW_PEOPLE)
	var rows: Array = np.get_script_constant_map().get("PEOPLE", [])
	for row in rows:
		var id: String = str(row[0]).get_file().get_basename()
		var folk: Ep2TownFolk = null
		for f in house._folk:
			if str((f as Node).name).begins_with("AuctionCrowd") and (f as Ep2TownFolk).model != null \
					and (f as Ep2TownFolk).model.scene_file_path == str(row[0]):
				folk = f
				break
		if folk == null:
			continue
		var yaw: float = folk.rotation.y
		var fwd := Vector3(sin(yaw), 0.0, cos(yaw))
		var base: Vector3 = folk.position
		var eye_full: Vector3 = _safe_eye(house, base, fwd, 2.9)
		var at_full: Vector3 = base + Vector3(0.0, float(row[2]) * 0.52, 0.0)
		await _shoot(vp, road, "model_%s_full" % id, eye_full, at_full, 0.0)
		var eye_face: Vector3 = _safe_eye(house, base, fwd, 1.15)
		var at_face: Vector3 = base + Vector3(0.0, float(row[2]) * 0.92, 0.0)
		await _shoot(vp, road, "model_%s_face" % id, eye_face, at_face, 0.0)
		# gold close-up for the 3 created gold men and the 4 women (chest / jewellery)
		if id in ["auction_baron", "auction_banker", "auction_magnate", "auction_dowager", "auction_heiress", "auction_bankerwife", "auction_widow"]:
			var eye_gold: Vector3 = _safe_eye(house, base, fwd, 1.55)
			var at_gold: Vector3 = base + Vector3(0.0, float(row[2]) * 0.72, 0.0)
			await _shoot(vp, road, "gold_%s" % id, eye_gold, at_gold, 0.0)
	# restore the player to mid-hall, run the auction until the robbery / flee and capture the reacting crowd (Alert)
	room_phase_set(house, "calls")
	road._player_pos = road.from_house(Vector3(-1.4, 0.12, 13.5))
	var guard: int = 0
	while house.phase != "flee" and guard < 30 * 130:
		road.step(1.0 / 30.0)
		guard += 1
		if house.phase in ["after", "left"]:
			break
	for i in 20:
		road.step(1.0 / 30.0)
	await _shoot(vp, road, "flee_crowd_alert", Vector3(-1.4, 0.0, 13.5), Vector3(-5.0, 1.4, 21.5), 0.0)
	await _shoot(vp, road, "flee_wide", Vector3(0.2, 0.0, 8.8), Vector3(-2.5, 1.5, 24.0), 0.0)
	print("CAPTURE_DONE phase=", house.phase)
	get_tree().quit()


func _shoot(vp: SubViewport, road: AuctionRoadChamber, name: String, eye_l: Vector3, at_l: Vector3, _wait: float) -> void:
	# put the road camera at the target height: road eye = player.y + FPS_EYE_HEIGHT (~1.6)
	var ey: Vector3 = eye_l
	ey.y = clampf(at_l.y - 1.6, -0.45, 4.0)
	var e: Vector3 = road.from_house(ey)
	var t: Vector3 = road.from_house(at_l)
	road._player_pos = e
	road._look_yaw = atan2(t.x - e.x, t.z - e.z)
	var flat: float = Vector2(t.x - e.x, t.z - e.z).length()
	road._look_pitch = atan2(t.y - (1.6 + ey.y), maxf(flat, 0.05))
	for i in 5:
		road.step(1.0 / 60.0)
	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("%s/%s.png" % [_out, name])
	print("SHOT ", name)


## A camera mark at `dist` in front of a person, rotated up to +-50 deg if the straight-front spot is inside someone / a wall.
func _safe_eye(house: Ep2AuctionHouse, base: Vector3, fwd: Vector3, dist: float) -> Vector3:
	var best: Vector3 = base + fwd * dist
	var best_score: float = -1.0
	for ang in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2]:
		var d: Vector3 = fwd.rotated(Vector3.UP, float(ang))
		for dd in [dist, dist * 0.85, dist * 0.7]:
			var p: Vector3 = base + d * float(dd)
			if absf(p.x) > 10.5 or p.z < 2.5 or p.z > 23.5:
				continue
			var clear: float = 9.0
			var blocked: bool = false
			var p2 := Vector2(p.x, p.z)
			var b2 := Vector2(base.x, base.z)
			var sight := b2 - p2
			for f in house._folk:
				if f == null or (f as Ep2TownFolk).dead:
					continue
				var fp: Vector3 = (f as Node3D).position
				if absf(fp.y - base.y) > 1.2:
					continue
				var f2 := Vector2(fp.x, fp.z)
				if f2.distance_to(b2) < 0.1:
					continue                                   # the person himself
				clear = minf(clear, f2.distance_to(p2))
				# is somebody standing between the camera and the subject?
				var u: float = clampf((f2 - p2).dot(sight) / maxf(sight.length_squared(), 0.0001), 0.0, 1.0)
				if u > 0.04 and u < 0.96 and (p2 + sight * u).distance_to(f2) < 0.5:
					blocked = true
			for r: Rect2 in house._rects:
				if (r as Rect2).has_point(p2):
					clear = minf(clear, 0.2)
			var score: float = minf(clear, 1.2) - absf(float(ang)) * 0.15 - absf(float(dd) - dist) * 0.3
			if blocked:
				score -= 6.0
			if score > best_score:
				best_score = score
				best = p
	return best


func room_phase_set(house: Ep2AuctionHouse, p: String) -> void:
	house.set("phase", p)
