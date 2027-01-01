extends Node
## J11 (founder 2026-12-14): "On the way back to Logan when he speaks the game is glitchy and pauses."
## Back at the lake from the ridge (Beat.ROAD), Logan's Day-88 line and the auction road's background build began on the same frame. One
## build step runs whole inside one frame, and the hall's people were ONE step: 1.6-1.9 s frozen mid-sentence (prebuild_steps probe).
## A: the hall builds a few people a frame and comes out the same as the all-at-once build.
## B: real engine frames (the session's own _process, not the test step that finishes builds instantly) from the line's first word:
##    no long frame while he speaks, and the road is still built, after the line.
var checks := 0
var failed := 0
func check(label: String, ok: bool) -> void:
	checks += 1
	if not ok: failed += 1
	print("[PASS] " + label if ok else "[FAIL] " + label)

func _folk_in(n: Node) -> Array:
	return n.find_children("*", "Ep2TownFolk", true, false)

func _ready() -> void:
	var save_guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _hall_slices()
	if OS.get_environment("J11_HALL_ONLY") == "": await _real_frames_at_the_line()
	print("EP2_LOGAN_RETURN_STALL: %d checks, %d failed" % [checks, failed])
	get_tree().quit(1 if failed > 0 else 0)

## A person as the hall built them: given name (Godot's own "@Node3D@123" names are not theirs), place, facing and height.
func _key(f: Node) -> String:
	var n: String = "" if str(f.name).begins_with("@") else str(f.name)
	var p: Node3D = f
	return "%s %s %.3f %.3f" % [n, str(p.position.snapped(Vector3.ONE * 0.001)), p.rotation.y, p.scale.y]

func _hall_slices() -> void:
	var world := Node3D.new()
	add_child(world)
	var sliced := Ep2AuctionHouse.new()
	world.add_child(sliced)
	var most: int = 0
	var calls: int = 0
	var slowest: float = 0.0
	while not sliced.built and calls < 400:
		var before: int = _folk_in(sliced).size()
		var t0: int = Time.get_ticks_usec()
		sliced.build_next()
		slowest = maxf(slowest, float(Time.get_ticks_usec() - t0) / 1000.0)
		calls += 1
		if _folk_in(sliced).size() - before > 5: print("BIG_SLICE call=%d people=%d" % [calls, _folk_in(sliced).size() - before])
		most = maxi(most, _folk_in(sliced).size() - before)
	var limit: int = int(load("res://src/episode2/chamber/ep2_auction_house.gd").get_script_constant_map().get("BUILD_CALLS", 3))   # the road gave the old hall 3
	print("HALL_SLICES calls=%d most_people_in_one=%d slowest=%.0f ms people=%d" % [calls, most, slowest, _folk_in(sliced).size()])
	check("the hall is built (%d calls)" % calls, sliced.built)
	check("no single slice of the hall builds more than 5 people (was 59 in one) (it built %d in one frame)" % most, most <= 5)
	check("...and it finishes inside the steps the road gives it (%d of %d)" % [calls, limit], calls <= limit)
	# the same hall as the all-at-once build: the same people, names, places and clips
	var whole := Ep2AuctionHouse.new()
	world.add_child(whole)
	whole.position = Vector3(0, 0, 500)
	whole.call("_shell")
	whole.call("_furnish")
	whole.call("_people")
	whole.set("built", true)
	whole.reset()
	var a: Array = _folk_in(sliced).map(_key)
	var b: Array = _folk_in(whole).map(_key)
	a.sort()
	b.sort()
	for x in a:
		if not b.has(x): print("ONLY_SLICED ", x)
	for x in b:
		if not a.has(x): print("ONLY_WHOLE ", x)
	check("the sliced hall holds exactly the people of the all-at-once hall (%d = %d)" % [a.size(), b.size()], a == b and a.size() >= 40)
	world.queue_free()
	await get_tree().process_frame

func _real_frames_at_the_line() -> void:
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.configure(Episode2Tracks.LEGS, true)
	s.start_playtest(Ep2Playtest.AUCTION)
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	# let the load settle and any earlier background build finish, on real frames
	var guard: int = 0
	while guard < 3000 and (s._pb_node != null and is_instance_valid(s._pb_node) and not s.is_prebuilt(str(s._pb_id))):
		await get_tree().process_frame
		guard += 1
	for i in 30: await get_tree().process_frame
	if s._pb_node != null and is_instance_valid(s._pb_node):
		s._pb_node.queue_free()                       # start from what the return finds: nothing building
		s._pb_node = null
		if s._pb_vp != null: s._pb_vp.queue_free()
		s._pb_id = ""
	await get_tree().process_frame
	# Back from the ridge and beside Logan: the road request and his Day-88 line, on one frame.
	lake.call("_on_beat_entered", LogansLakeChamber.Beat.ROAD)
	lake._player_pos = Vector3(-6.0, 0.0, 27.0)
	lake._meeting.tick(0.0)
	check("Logan's Day-88 line is heard (his recorded take) and the room he rides into next (the trail: this run is resumed at the lake) is requested on it", str(s._pb_id) == "lake_trail" and lake._talk_t > 5.0)
	var line_ms: float = 0.0
	var line_frames: int = 0
	var worst_during: float = 0.0
	var last: int = Time.get_ticks_usec()
	var start: int = last
	var log_rows: PackedStringArray = PackedStringArray(["t_ms\tframe_ms"])
	while lake._talk_t > 0.0 and line_frames < 20000:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		log_rows.append("%.1f\t%.2f" % [float(now - start) / 1000.0, float(now - last) / 1000.0])
		worst_during = maxf(worst_during, float(now - last) / 1000.0)
		last = now
		line_frames += 1
	print("LINE frames=%d worst_frame=%.0f ms" % [line_frames, worst_during])
	if OS.get_environment("J11_FRAMES_OUT") != "":               # the board's frame log (tools: the J11 chart)
		var fa := FileAccess.open(OS.get_environment("J11_FRAMES_OUT"), FileAccess.WRITE)
		if fa != null:
			fa.store_string("\n".join(log_rows) + "\n")
	check("no frame longer than 150 ms while Logan speaks (worst %.0f ms)" % worst_during, worst_during < 150.0 and line_frames > 30)
	var after: int = 0
	while after < 6000 and not s.is_prebuilt("lake_trail"):
		await get_tree().process_frame
		after += 1
	print("ROAD built %d frames after the line" % after)
	check("the trail is still built behind him, after the line (%d frames)" % after, s.is_prebuilt("lake_trail"))
	s.queue_free()
	await get_tree().process_frame
