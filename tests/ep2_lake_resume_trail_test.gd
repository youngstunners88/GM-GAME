extends Node
## A run resumed at Logan's Lake after Day 88 has no trail in the world. The trail builds behind the lake in small pieces, he waits at the
## mouth if it is not ready, and no frame on the way out is long enough to break the sound (the web build mixes audio on the same thread).
##   godot --headless --path . res://tests/ep2_lake_resume_trail_test.tscn  ->  "EP2_LAKE_RESUME_TRAIL: 4 checks, 0 FAIL"
const LIMIT_MS := 500.0
var _checks := 0
var _failed := 0


func _check(label: String, ok: bool) -> void:
	_checks += 1
	if not ok: _failed += 1
	print("[%s] %s" % ["PASS" if ok else "FAIL", label])


func _ready() -> void:
	var save_guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.configure(Episode2Tracks.LEGS, true)
	s.start_playtest(Ep2Playtest.AUCTION)
	await get_tree().process_frame
	var lake := s.get_active() as LogansLakeChamber
	_check("the trail is the room that builds behind a resumed lake (%s)" % s._pb_id, s._pb_id == "lake_trail")
	lake._player_pos = lake.get_horse_node().position + Vector3(-1.2, 0, 0)
	_check("he mounts", lake.start_rig())
	while lake._mount_t >= 0.0:
		await get_tree().process_frame
	var worst: float = 0.0
	var last: int = Time.get_ticks_usec()
	var from: int = Time.get_ticks_msec()
	while s.get_active() == lake and Time.get_ticks_msec() - from < 60000:
		lake._player_pos = Vector3(-8.0, 0.0, LogansLakeChamber.SPAWN.z - 1.5)      # at the trail mouth at once: the hardest case
		lake.set_move_input(Vector2(0.0, 1.0), false)
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		worst = maxf(worst, (now - last) / 1000.0)
		last = now
	_check("he rides out onto the trail", s.get_active() is LakeTrailChamber)
	_check("no frame on the way out is over %d ms (worst %.0f)" % [int(LIMIT_MS), worst], worst <= LIMIT_MS)
	print("EP2_LAKE_RESUME_TRAIL: %d checks, %d FAIL" % [_checks, _failed])
	save_guard = null
	get_tree().quit(1 if _failed > 0 else 0)
