extends Node
## Every long frame from the end of the trail fight to the end of Logan's talk, by stage, with what the background build was doing.
## GM_LIMIT_MS (default 25) is the long-frame limit; GM_SHOT_HORSE=1 rides in on a wounded horse. Run with --fixed-fps 60.

var _limit: float = 25.0
var _last: int = 0
var _stage: String = ""
var _long: Dictionary = {}
var _count: Dictionary = {}
var _sum: Dictionary = {}
var _draws: Dictionary = {}                # stage -> [most draw calls, most primitives] in one frame (needs a real renderer)


func _ready() -> void:
	if OS.get_environment("GM_LIMIT_MS") != "": _limit = float(OS.get_environment("GM_LIMIT_MS"))
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.configure(Episode2Tracks.LEGS, false)
	Ep2Playtest.grant(s.armory, Ep2Playtest.PRESET)
	if OS.get_environment("GM_SHOT_HORSE") == "1": s.armory.horse_wounds = 1
	s._segment = 0
	s._chain_id = "lake_trail"
	s._enter_chamber()
	var trail: LakeTrailChamber = s.get_active()
	_begin("ride")
	for i in 6000:
		await _frame(s)
		_hold(trail)
		if s.is_prebuilt("logans_lake") and trail.lake_preview_done() and s._ridge_warm != null and s._ridge_warm.done(): break
	print("lake built and shown: ", s.is_prebuilt("logans_lake"), " ", trail.lake_preview_done())
	_begin("approach")
	trail._place_at_distance(trail.get_route_length() - 190.0)
	for i in 3600:
		_hold(trail)
		trail.set_move_input(Vector2(0, -1), true)
		await _frame(s)
		if s.get_active() is LogansLakeChamber: break
	var lake: LogansLakeChamber = s.get_active() as LogansLakeChamber
	if lake == null:
		print("never reached the lake: ", trail.get_route_distance())
		get_tree().quit(1)
		return
	_begin("shore")
	for i in 900:
		if lake._beat != lake.Beat.ARRIVE: break
		var to: Vector3 = LogansLakeChamber.LOGAN_MARK - lake._player_pos
		if to.length() > 4.0: lake._player_pos += Vector3(to.x, 0, to.z).normalized() * 3.4 / 60.0
		await _frame(s)
	lake.set_move_input(Vector2.ZERO, false)
	_begin("talk")
	for i in 7000:
		await _frame(s)
		if lake._beat != lake.Beat.INVESTIGATE: break
	_begin("after")
	for i in 3000:
		await _frame(s)
		if s.is_prebuilt("river_cover") and lake.ridge_preview_complete(s.ridge_behind_lake()): break
	for k in _count:
		print("STAGE %-9s frames=%d mean=%.1f ms  over %.0f ms: %d  draws=%d tris=%d" % [k, _count[k], _sum[k] / maxf(1.0, _count[k]), _limit, (_long[k] as Array).size(), _draws[k][0], _draws[k][1]])
		for l in (_long[k] as Array).slice(0, 60): print("    ", l)
	get_tree().quit()


func _hold(trail: LakeTrailChamber) -> void:
	trail._invuln = 5.0
	for b in trail._bandits: b["state"] = "dead"


func _begin(stage: String) -> void:
	_stage = stage
	_long[stage] = []
	_count[stage] = 0
	_sum[stage] = 0.0
	_draws[stage] = [0, 0]
	_last = Time.get_ticks_usec()


func _frame(s: Ep2SessionRoot) -> void:
	await get_tree().process_frame
	var now: int = Time.get_ticks_usec()
	var ms: float = float(now - _last) / 1000.0
	_last = now
	_count[_stage] += 1
	_sum[_stage] += ms
	_draws[_stage][0] = maxi(_draws[_stage][0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_draws[_stage][1] = maxi(_draws[_stage][1], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	if ms > _limit:
		(_long[_stage] as Array).append("%.0f ms @%d  %s" % [ms, _count[_stage], _building(s)])


func _building(s: Ep2SessionRoot) -> String:
	if not is_instance_valid(s._pb_node): return ""
	var steps: Array = s._pb_node._pb_steps
	return "%s: %s" % [s._pb_id, "warm looks / built" if steps.is_empty() else str(steps[mini(s._pb_node._pb_i, steps.size() - 1)]).get_slice("::", 1)]
