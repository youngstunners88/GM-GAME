extends Node
## The way to the auction after the river battle, blood that stays with its body when a room moves, the shot horse's wound and Logan's
## hands on it, the song under a line on the road, and vultures that circle and are heard.
##   godot --headless --path . res://tests/ep2_lake_notes_1228_test.tscn [-- fork save blood music birds]
const DT := 1.0 / 30.0
const FORK_WAYS := ["keys", "look", "late"]
var _failures: int = 0


func _check(what: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", what, "" if detail == "" else "  (" + detail + ")"])
	if not ok:
		_failures += 1


func _ready() -> void:
	var guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for part in ["fork", "save", "blood", "music", "birds"]:
		if only.is_empty() or part in only:
			print("-- ", part.to_upper())
			await call("_test_" + part)
	print("EP2_LAKE_NOTES_1228: %s" % ("ALL PASS" if _failures == 0 else "%d FAILED" % _failures))
	guard = null
	get_tree().quit(1 if _failures > 0 else 0)


## A session on the trail, on a horse shot on the way.
func _session() -> Ep2SessionRoot:
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	s.armory.restore(Ep2ArmoryState.post_hideout().snapshot())
	s.armory.purchase_river_gear("btc")
	s.armory.wound_horse()
	s._chain_id = "lake_trail"
	s._enter_chamber_chained(0)
	return s


func _still(s: Ep2SessionRoot) -> Node:
	var c: Node = s.get_active()
	c.set_physics_process(false)
	return c


## One frame of the session: the room he is in, the roads between rooms, and the room being built.
func _frame(s: Ep2SessionRoot) -> void:
	_still(s)
	s.step(DT)
	s.world_routes.tick(s, DT)


func _to_lake_after_the_river(s: Ep2SessionRoot) -> LogansLakeChamber:
	var trail: LakeTrailChamber = _still(s)
	trail.debug_invulnerable = true
	trail._place_at_distance(trail._route_total - 40.0)
	trail._look_yaw = trail._travel_yaw
	trail.set_move_input(Vector2(0, 1), false)
	for i in 900:
		if not s.get_active() is LakeTrailChamber: break
		_frame(s)
	_check("he reaches the lake the first time", s.get_active() is LogansLakeChamber)
	await get_tree().process_frame
	await get_tree().process_frame
	s.armory.mark_day88_outflow_started()
	(_still(s) as LogansLakeChamber)._resolve({"next_chamber": "river_cover", "companion": ""})
	_check("the river battle", s.get_active() is RiverCoverChamber)
	var river: RiverCoverChamber = _still(s)
	river._beat = RiverCoverChamber.Beat.DONE
	river._resolve({"next_chamber": "logans_lake", "after_day88": true, "river_complete": true, "companion": ""})
	var lake: LogansLakeChamber = _still(s)
	_check("back at the lake with the river done", lake.after_day88 and lake._beat == LogansLakeChamber.Beat.ROAD)
	return lake


func _ride_out(s: Ep2SessionRoot, lake: LogansLakeChamber) -> void:
	s.armory.treat_horse()
	lake._horse_state = "drink"
	lake._player_pos = lake.get_horse_node().position + Vector3(-1.2, 0, 0)
	_check("he mounts", lake.start_rig())
	for i in 240:
		if lake._mount_t < 0.0: break
		_frame(s)
	lake._player_pos = Vector3(-8.0, 0.0, LogansLakeChamber.SPAWN.z - 1.0)
	lake._look_yaw = PI
	for i in 90:
		if s.get_active() != lake: break
		lake.set_move_input(Vector2(0, 1), false)
		_frame(s)


## Rides from the shore toward the fork as a player does: W held and his view along the road, then onto the branch.
## `how`: "keys" he steers with A/D when the sign is near; "look" he turns his view down the branch and holds W; "late" he gallops and steers late.
func _ride_to_auction(s: Ep2SessionRoot, how: String) -> bool:
	var trail: LakeTrailChamber = s.get_active() as LakeTrailChamber
	if trail == null: return false
	trail.debug_invulnerable = true
	trail._place_at_distance(Ep2LakeRoad.FORK_S + 60.0)
	trail._lane = -trail._fork_side() * 1.8
	for i in 1500:
		if s.get_active() != trail: break
		var gap: float = trail._route_s - Ep2LakeRoad.FORK_S
		if gap < -60.0: break
		trail._look_yaw = trail._travel_yaw + PI
		var side: float = 0.0
		if how == "look" and gap < 12.0:
			trail._look_yaw = Ep2LakeRoad.FORK_YAW
		elif how == "keys" and gap < 12.0:
			side = trail.fork_steer()
		elif how == "late" and gap < 3.0:
			side = trail.fork_steer()
		trail.set_move_input(Vector2(side, 1.0), how == "late")
		_frame(s)
	print("    left the trail at s %.1f lane %.2f open=%s" % [trail._route_s, trail._lane, trail.auction_fork_open])
	return s.get_active() is AuctionRoadChamber


func _test_fork() -> void:
	for how in FORK_WAYS:
		print("   ", how)
		var s: Ep2SessionRoot = _session()
		var lake: LogansLakeChamber = await _to_lake_after_the_river(s)
		_ride_out(s, lake)
		var trail: LakeTrailChamber = s.get_active() as LakeTrailChamber
		_check("he rides out onto the trail", trail != null)
		if trail != null:
			_check("the trail sends him to the auction, not back to the lake", "auction" in trail._hud.objective, trail._hud.objective)
		_check("he rides onto the auction road", _ride_to_auction(s, how), str(s.get_active().name))
		s.queue_free()
		await get_tree().process_frame


## Saved and loaded on the trail, with the river battle behind him.
func _test_save() -> void:
	var s: Ep2SessionRoot = _session()
	var lake: LogansLakeChamber = await _to_lake_after_the_river(s)
	_ride_out(s, lake)
	_check("he rides out onto the trail", s.get_active() is LakeTrailChamber)
	s.capture_section_checkpoint()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(s.section_checkpoint))
	s.queue_free()
	await get_tree().process_frame
	var t := Ep2SessionRoot.new()
	add_child(t)
	t.set_process(false)
	t.configure(Episode2Tracks.LEGS, true)
	t.armory.restore(saved["state"]["personal_armory"])
	_check("the save loads", t.restore_section(saved))
	var trail: LakeTrailChamber = _still(t) as LakeTrailChamber
	_check("he is on the trail again", trail != null)
	_check("...and sent to the auction", trail != null and "auction" in trail._hud.objective, "" if trail == null else trail._hud.objective)
	if trail != null:
		for i in 60: _frame(t)
		_check("the auction road opens", _ride_to_auction(t, "keys"))
	t.queue_free()
	await get_tree().process_frame


## A dead man's pool lies under him when the room he fell in is shown from another place.
func _test_blood() -> void:
	var room := Node3D.new()
	add_child(room)
	var man := Node3D.new()
	room.add_child(man)
	man.scale = Vector3.ONE * 1.2
	man.position = Vector3(4, 18, 9)
	var pool: Node3D = Ep2BloodFx.pool(man, man.global_position, 0.5, 0.05)
	_check("the pool starts under him", pool.global_position.distance_to(man.global_position) < 0.03)
	room.position = Vector3(21, -0.5, 240)
	room.rotation.y = 0.7
	await get_tree().create_timer(0.2).timeout
	_check("the room moves and the pool stays under him", pool.global_position.distance_to(man.global_position) < 0.03,
		"%.1f m off" % pool.global_position.distance_to(man.global_position))
	_check("it is as wide as asked", absf(pool.global_basis.x.length() - 0.5) < 0.02, "%.2f" % pool.global_basis.x.length())
	_check("it lies flat", absf(pool.global_basis.z.normalized().dot(Vector3.UP)) > 0.99)
	var copy: Node3D = man.duplicate(0)
	var other := Node3D.new()
	add_child(other)
	other.position = Vector3(-60, 0, 5)
	other.add_child(copy)
	var twin: Node3D = copy.find_child("BloodPool", true, false)
	_check("a copy of him has its own pool under it", twin != null and twin.global_position.distance_to(copy.global_position) < 0.03)
	room.queue_free()
	other.queue_free()


## The level of everything on the music bus, dB (decks are uncorrelated songs: their powers add).
func _music_db() -> float:
	var power: float = 0.0
	for p in AudioManager.get_children():
		if p is AudioStreamPlayer and p.bus == "Music" and p.playing:
			power += pow(db_to_linear(p.volume_db), 2.0)
	return linear_to_db(sqrt(maxf(power, 1.0e-8)))


## Town song, the mount with his line over the blend, a man of Hammer's calling out, his second line: the song never drops out or jumps.
func _test_music() -> void:
	AudioManager.play_track_from(Ep2DrawMusic.TOWN_TRACK, 20.0, 0.0)
	await get_tree().create_timer(0.4).timeout
	var trail: LakeTrailChamber = load("res://src/episode2/chamber/lake_trail.tscn").instantiate()
	add_child(trail)
	trail.set_physics_process(false)
	trail.bind_armory(Ep2ArmoryState.post_hideout())
	trail.setup(0, [], 0)
	await get_tree().process_frame
	await get_tree().process_frame
	var low: float = 0.0
	var steepest: float = 0.0
	var under_line: float = -80.0
	var last: float = _music_db()
	var last_t: int = Time.get_ticks_usec()
	var from: int = Time.get_ticks_msec()
	var said: bool = false
	var called: bool = false
	while Time.get_ticks_msec() - from < 19000:
		await get_tree().create_timer(0.05).timeout
		var t: float = (Time.get_ticks_msec() - from) / 1000.0
		if t > 9.5 and not said:
			said = true
			trail._say_trail_line("trail_lb_ambush")
		if t > 13.5 and not called:
			called = true
			trail._bandit_bark(0)
		var now: int = Time.get_ticks_usec()
		var db: float = _music_db()
		steepest = maxf(steepest, absf(db - last) / maxf((now - last_t) / 1.0e6, 0.04))
		low = minf(low, db)
		if t > 1.2 and t < 3.5: under_line = maxf(under_line, db)
		last = db
		last_t = now
	_check("the song is never dropped from under him", low >= -13.5, "lowest %.1f dB" % low)
	_check("...nor jerked up or down", steepest <= 32.0, "steepest %.0f dB/s" % steepest)
	_check("...and his line is still over it", under_line <= -9.0, "%.1f dB" % under_line)
	_check("the trail's own song is playing", AudioManager.current_music_player.stream.resource_path == Ep2DrawMusic.TRACK and AudioManager.current_music_player.volume_db > -12.0)
	trail.queue_free()
	AudioManager.fade_out_music(0.01)


## Vultures over a rider under the flock: they beat and glide, none hangs or jumps, one comes down for a look, and they are heard over
## the song at their real distance.
func _test_birds() -> void:
	var flock := Ep2TrailVultures.new()
	add_child(flock)
	flock.set_process(false)
	var beats: int = 0
	var glides: int = 0
	var slow: float = INF
	var fast: float = 0.0
	var off_nose: float = 0.0
	var lowest: float = INF
	var last: Array = flock.birds.map(func(b: Node3D) -> Vector3: return b.position)
	for i in 60 * 60:
		var rider := Vector3(5.0, 0.0, -30.0 + fmod(i / 60.0, 20.0) * 3.0)
		flock.listener = rider
		flock._process(1.0 / 60.0)
		for k in flock.birds.size():
			var b: Node3D = flock.birds[k]
			var v: Vector3 = (b.position - (last[k] as Vector3)) * 60.0
			last[k] = b.position
			if i < 60: continue
			slow = minf(slow, v.length())
			fast = maxf(fast, v.length())
			var level := Vector3(v.x, 0.0, v.z).normalized()
			off_nose = maxf(off_nose, level.angle_to(Vector3(-b.basis.z.x, 0.0, -b.basis.z.z).normalized()))
			lowest = minf(lowest, b.position.y)
			if flock._flap_amount(flock._states[k]) > 0.8: beats += 1
			elif flock._flap_amount(flock._states[k]) < 0.05: glides += 1
	var all: float = 59.0 * 60.0 * flock.birds.size()
	_check("they beat their wings and they glide", beats / all > 0.3 and glides / all > 0.2, "%.0f%% / %.0f%%" % [100.0 * beats / all, 100.0 * glides / all])
	_check("none hangs in the air or darts", slow > 2.0 and fast < 19.0, "%.1f .. %.1f m/s" % [slow, fast])
	_check("they fly the way they point", off_nose < 0.6, "%.2f rad" % off_nose)
	_check("one comes down low past him", lowest < 11.0 and lowest > 6.0, "%.1f m" % lowest)
	flock.free()
	await _birds_heard()


## Peak and mean level of the birds and of the song at the listener, from the mixer itself.
func _birds_heard() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var caught: Dictionary = {}
	for bus in ["SFX", "Music"]:
		var tap := AudioEffectCapture.new()
		tap.buffer_length = 1.0
		AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), tap)
		caught[bus] = [tap, 0.0, 0, 0, 0]                         # tap, energy, frames, loud windows, windows
	var flock := Ep2TrailVultures.new()
	add_child(flock)
	AudioManager.play_track_from(Ep2DrawMusic.TRACK, 30.0, 0.0)
	var from: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - from < 14000:
		flock.listener = Vector3(0, 0, 12)
		cam.position = flock.listener + Vector3(0, 2.6, 0)
		await get_tree().create_timer(0.1).timeout
		for bus in caught:
			var c: Array = caught[bus]
			var tap: AudioEffectCapture = c[0]
			var got: PackedVector2Array = tap.get_buffer(tap.get_frames_available())
			if got.is_empty(): continue
			var e: float = 0.0
			for f in got: e += maxf(f.x * f.x, f.y * f.y)
			c[1] += e
			c[2] += got.size()
			c[4] += 1
			if linear_to_db(sqrt(e / got.size()) + 1.0e-6) > -26.0: c[3] += 1
	var level: Dictionary = {}
	for bus in caught:
		var c: Array = caught[bus]
		level[bus] = linear_to_db(sqrt(float(c[1]) / maxf(c[2], 1)) + 1.0e-6)
		var idx: int = AudioServer.get_bus_index(bus)
		AudioServer.remove_bus_effect(idx, AudioServer.get_bus_effect_count(idx) - 1)
	var share: float = float(caught["SFX"][3]) / maxf(caught["SFX"][4], 1)
	print("    birds %.1f dB, song %.1f dB, birds plainly heard %.0f%% of the time" % [level["SFX"], level["Music"], share * 100.0])
	_check("the birds are heard over the ride's song", level["SFX"] > level["Music"] - 9.0 and share > 0.35)
	flock.queue_free()
	cam.queue_free()
	AudioManager.fade_out_music(0.01)
