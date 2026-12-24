extends Node
## FIX THE SHIT 7 M4 (founder 2026-12-18): "there's a pause when Lil Blunt mounts his horse again after the river battle".
## Back at Logan's Lake from the ridge (Beat.ROAD): Logan's Day-88 line holds the auction road's background build (J11), so the whole build
## used to land on the frames right after it - when he walks to his horse and gets on. Measured on real engine frames (the session's own
## _process): from the line's end, [E] at the horse, the heed / come / swing, and the first seconds in the saddle.
## Mutation (2026-12-18): without the mount hold, the heed / come frames are 190, 132 and 120 ms -> FAIL.
## Run: godot --headless --path . res://tests/ep2_m4_remount_frames_test.tscn -> "EP2_M4_REMOUNT: N checks, 0 FAIL"
const LIMIT_MS := 120.0
var checks := 0
var failed := 0


func check(label: String, ok: bool) -> void:
	checks += 1
	if not ok: failed += 1
	print("[PASS] " + label if ok else "[FAIL] " + label)


func _ready() -> void:
	var save_guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	process_mode = Node.PROCESS_MODE_ALWAYS
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.configure(Episode2Tracks.LEGS, true)
	s.start_playtest(Ep2Playtest.AUCTION)
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	var guard: int = 0
	while guard < 3000 and (s._pb_node != null and is_instance_valid(s._pb_node) and not s.is_prebuilt(str(s._pb_id))):
		await get_tree().process_frame
		guard += 1
	for i in 30: await get_tree().process_frame
	if s._pb_node != null and is_instance_valid(s._pb_node):
		s._pb_node.queue_free()
		s._pb_node = null
		if s._pb_vp != null: s._pb_vp.queue_free()
		s._pb_id = ""
	await get_tree().process_frame
	lake.call("_on_beat_entered", LogansLakeChamber.Beat.ROAD)
	while lake._talk_t > 0.0:
		await get_tree().process_frame
	# the line is over and he is already by his horse: [E] on the next frame, with the road's whole build still to run
	lake._player_pos = lake._horse.position + Vector3(1.6, 0, 0)
	var built_at_e: bool = s.is_prebuilt(str(s._pb_id))
	lake.call("_mount")
	var worst_mount: float = 0.0
	var seated_at: int = -1
	var frames: int = 0
	var last: int = Time.get_ticks_usec()
	var rows := PackedStringArray()
	while frames < 4000:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		var ms: float = float(now - last) / 1000.0
		last = now
		frames += 1
		rows.append("%s %.0f" % [lake._mount_phase if lake._mount_t >= 0.0 else "seated", ms])
		worst_mount = maxf(worst_mount, ms)
		if seated_at < 0 and lake._mount_t < 0.0:
			seated_at = now
		if seated_at >= 0 and now - seated_at > 1400000:
			break
	if OS.get_environment("M4_FRAMES_OUT") != "":            # the board's frame log
		var fa := FileAccess.open(OS.get_environment("M4_FRAMES_OUT"), FileAccess.WRITE)
		if fa != null:
			fa.store_string("\n".join(rows) + "\n")
	var long_frames: PackedStringArray = PackedStringArray()
	for r in rows:
		if float(r.split(" ")[1]) >= LIMIT_MS: long_frames.append(r)
	print("M4 mount+1.4 s worst %.0f ms over %d frames; long: %s; next room built %s" % [worst_mount, frames, str(long_frames), s.is_prebuilt(str(s._pb_id))])
	check("he gets on: whistle, heed, come, swing, seated", seated_at >= 0)
	check("no frame >= %.0f ms from [E] to 1.4 s in the saddle (worst %.0f ms)" % [LIMIT_MS, worst_mount], worst_mount < LIMIT_MS)
	check("the build was still to run when he pressed [E] (the founder's case, not a finished road)", not built_at_e)
	var after: int = 0
	while after < 8000 and not s.is_prebuilt(str(s._pb_id)):
		await get_tree().process_frame
		after += 1
	check("the next room (the trail, in a run resumed at the lake) is still built behind him (%d more frames)" % after, s.is_prebuilt(str(s._pb_id)))
	s.queue_free()
	await get_tree().process_frame
	print("EP2_M4_REMOUNT: %d checks, %d FAIL" % [checks, failed])
	get_tree().quit(1 if failed > 0 else 0)
