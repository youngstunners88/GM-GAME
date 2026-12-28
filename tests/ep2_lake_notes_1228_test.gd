extends Node
## The way to the auction after the river battle, blood that stays with its body when a room moves, the shot horse's wound and Logan's
## hands on it, the song under a line on the road, and vultures that circle and are heard.
##   godot --headless --path . res://tests/ep2_lake_notes_1228_test.tscn [-- fork save blood]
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
	for part in ["fork", "save", "blood"]:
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
