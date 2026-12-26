extends Node
## Mounting at Dude's must not freeze the game. Real engine frames on the session's own path: from [E] at the horse, through the hand-over
## to the trail, until Logan's Lake is built and standing on the horizon. Also: the baked lake ground is the ground the code computes.
## Prints EP2_MOUNT_FRAMES: N checks, M FAIL.
const LIMIT_MS := 350.0
const LIMIT_S := 40.0
var checks := 0
var failed := 0


func check(label: String, ok: bool) -> void:
	checks += 1
	if not ok: failed += 1
	print(("[PASS] " if ok else "[FAIL] ") + label)


func _ground() -> void:
	check("the lake's ground is baked", Ep2Extras.has(Ep2LakeLandscape.GROUND))
	if not Ep2Extras.has(Ep2LakeLandscape.GROUND): return
	var baked: Array = (load(Ep2LakeLandscape.GROUND) as ArrayMesh).surface_get_arrays(0)
	var land := Ep2LakeLandscape.new()
	land._compute_ground()
	var made: Array = land._ground.surface_get_arrays(0)
	for part in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]:
		check("baked ground part %d is what Ep2LakeLandform gives now (else run tools/ep2_lake/bake_ground.tscn)" % part, baked[part] == made[part])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var _guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	_ground()
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.configure(Episode2Tracks.LEGS, true)
	s.start_playtest(Ep2Playtest.PRESET)
	for i in 20: await get_tree().process_frame
	var town := s.get_active() as GoldTownChamber
	town._on_stable_horse_bought(0, 0)
	var n: int = 0
	while n < 6000 and not (town._beat == GoldTownChamber.Beat.GEARED and s.is_prebuilt("lake_trail")):
		await get_tree().process_frame
		n += 1
	town._player_pos = Ep2ShotLine.relative(town._stable_yard.horses[2], town) * Vector3(0, 0, -1.4)
	for i in 3: await get_tree().process_frame
	for k in 3600:                                     # Dude finishes what he is saying first
		if not town._stable_yard.conversation_active(): break
		town._stable_yard._tick_conversation(1.0 / 30.0, false)
	check("[E] mounts the horse", town.start_rig())
	var t0: int = Time.get_ticks_usec()
	var last: int = t0
	var worst: float = 0.0
	var worst_at: String = ""
	var swing: float = 0.0
	var held: int = 0
	var trail: LakeTrailChamber = null
	while float(Time.get_ticks_usec() - t0) / 1.0e6 < LIMIT_S and not (trail != null and trail.lake_preview_done()):
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		var ms: float = float(now - last) / 1000.0
		last = now
		if trail == null: swing = maxf(swing, ms)
		if ms > worst:
			worst = ms
			worst_at = "%.1f s" % (float(now - t0) / 1.0e6)
		if trail == null and s.get_active() is LakeTrailChamber: trail = s.get_active()
		if trail != null and not trail.has_player_control(): held += 1
	print("MOUNT worst %.0f ms at %s; swinging up %.0f ms; lake up after %.1f s" % [worst, worst_at, swing, float(last - t0) / 1.0e6])
	check("he is on the trail, in control in every frame", trail != null and held == 0)
	check("no frame over %.0f ms (worst %.0f ms)" % [LIMIT_MS, worst], worst < LIMIT_MS)
	check("Logan's Lake is built and on the horizon within %.0f s" % LIMIT_S, trail != null and trail.lake_preview_done())
	s.queue_free()
	await get_tree().process_frame
	print("EP2_MOUNT_FRAMES: %d checks, %d FAIL" % [checks, failed])
	get_tree().quit(1 if failed > 0 else 0)
