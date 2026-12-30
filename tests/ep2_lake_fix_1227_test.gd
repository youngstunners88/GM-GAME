extends Node
## Logan's Lake and the ridge: the meeting reads as one talk (a hello once, thanks after the salve), Logan walks to his boat on his last
## words, Hammer's men stand on the ridge and in the far wood from the first frame and fire on sight, the pickaxe staggers and kills, blood
## shows on rafts and in the water, the trail and the light behind the shore are the ones he rode in on, and the lake's song stays at the lake.
##   godot --headless --path . res://tests/ep2_lake_fix_1227_test.tscn [-- meeting ridge world]
const DT := 1.0 / 60.0
var _failures: int = 0


func _check(what: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", what, "" if detail == "" else "  (" + detail + ")"])
	if not ok:
		_failures += 1


func _ready() -> void:
	var guard: RefCounted = preload("res://tests/ep2_save_guard.gd").new()
	var only: PackedStringArray = OS.get_cmdline_user_args()
	for part in ["meeting", "ridge", "world"]:
		if only.is_empty() or part in only:
			print("-- ", part.to_upper())
			await call("_test_" + part)
	print("EP2_LAKE_FIX_1227: %s" % ("ALL PASS" if _failures == 0 else "%d FAILED" % _failures))
	guard = null
	get_tree().quit(1 if _failures > 0 else 0)


func _state() -> Ep2ArmoryState:
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.mark_day88_outflow_started()
	st.purchase_sniper("btc")
	return st


func _test_meeting() -> void:
	await _meet(true)
	await _meet(false)


func _meet(paid: bool) -> void:
	print("   ", "he pays for the salve" if paid else "he is short of coin")
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.wound_horse()
	st.btc_half_change = paid
	if not paid:
		GameManager.purse_spend_btc(GameManager.purse_btc_balance())
		while GameManager.purse_spend("wbtc", 1): pass
	var c: LogansLakeChamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate()
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.handoff = {"arrived_mounted": true, "horse_led": true}
	c.setup(0, [], 0)
	_check("he meets Logan with the freight still to go", c._beat == LogansLakeChamber.Beat.ARRIVE, str(c._beat))
	c._player_pos = LogansLakeChamber.LOGAN_MARK + Vector3(0.0, 0.0, -3.0)
	c._horse.position = c._player_pos + Vector3(1.4, 0.0, -0.6)
	var said: Array = []
	var boat_from: float = -1.0
	var boat_to: float = -1.0
	var talking: bool = false
	for i in 60 * 240:
		c.step(DT)
		var line: String = c._dialogue.text
		if c._talk_t > 0.0 and (said.is_empty() or said[-1] != line):
			said.append(line)
		if c._horse_state == "led" and c._horse_line_said and c._talk_t <= 0.0:
			c._horse.position = c._player_pos + Vector3(1.2, 0.0, 0.0)
			if c._can_offer_salve():
				c._buy_salve()
		if c._beat == LogansLakeChamber.Beat.INVESTIGATE and c._line == LogansLakeChamber.LINES.size() - 1:
			if boat_from < 0.0:
				boat_from = c._logan.position.distance_to(LogansLakeChamber.LOGAN_MARK)
			elif c._talk_t > 0.0:
				boat_to = maxf(boat_to, c._logan.position.distance_to(LogansLakeChamber.LOGAN_MARK))
				talking = talking or boat_to > 1.0
		if c._beat == LogansLakeChamber.Beat.STAGE:
			break
	var hello: int = said.find(LogansLakeChamber.LINES[0])
	var hurt: int = said.find(LogansLakeChamber.HORSE_SHOT_LINE)
	var salve: int = said.find(LogansLakeChamber.SALVE_LINE)
	var thanks: int = said.find(LogansLakeChamber.THANKS_LINE)
	if not paid:
		_check("no salve, no thanks: he goes on with the talk", thanks < 0 and said.has(LogansLakeChamber.LINES[1]), str(said.slice(0, 5)))
		_check("...and still one hello", said.count(LogansLakeChamber.LINES[0]) == 1)
		c.free()
		return
	_check("hello, the shot horse, the salve, thanks: in that order", hello == 0 and hurt > hello and salve > hurt and thanks > salve,
		"%d %d %d %d" % [hello, hurt, salve, thanks])
	_check("he says hello once", said.count(LogansLakeChamber.LINES[0]) == 1, str(said.count(LogansLakeChamber.LINES[0])))
	_check("Logan is on his way to the boat while he says his last words", talking, "from %.1f to %.1f m off his mark" % [boat_from, boat_to])
	c.free()


func _river() -> RiverCoverChamber:
	var c: RiverCoverChamber = load("res://src/episode2/chamber/river_cover.tscn").instantiate()
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(_state())
	c.setup(0, [], 0)
	return c


func _run(c: Node3D, seconds: float) -> void:
	for i in roundi(seconds / DT):
		c.call("step", DT)


func _test_ridge() -> void:
	var c: RiverCoverChamber = _river()
	var men: Array = c._watchers + c._wood_men
	_check("every ridge man and every man in the far wood stands there before the first step", c._watchers.size() == RiverCoverChamber.WATCH_POSTS.size()
		and c._wood_men.size() == RiverCoverChamber.WOOD_POSTS.size(), "%d ridge, %d wood" % [c._watchers.size(), c._wood_men.size()])
	var hidden: int = 0
	for w in men:
		hidden += 0 if (w["folk"] as Node3D).is_visible_in_tree() else 1
	_check("...and is seen", hidden == 0, str(hidden))
	var last: Array = men.map(func(w: Dictionary) -> Vector3: return (w["folk"] as Node3D).global_position)
	var jump: float = 0.0
	for i in 60 * 5:
		c.step(DT)
		for k in men.size():
			var p: Vector3 = (men[k]["folk"] as Node3D).global_position
			jump = maxf(jump, p.distance_to(last[k]))
			last[k] = p
	_check("nobody jumps or appears: no man moves more than 15 cm in a frame", jump < 0.15, "%.2f m" % jump)
	_check("nobody was added to the ridge on the way up", c._watchers.size() + c._wood_men.size() == men.size())
	var wood: Dictionary = c._wood_men[3]
	c._player_pos = RiverCoverChamber.OVERLOOKS[1]
	var hide: Vector3 = wood["hide"]
	var out: float = 0.0
	for i in 60 * 14:
		c._health = 3
		c.step(DT)
		out = maxf(out, (wood["folk"] as Node3D).global_position.distance_to(hide))
	_check("a man in the wood comes out of the brush", out > 2.0, "%.1f m" % out)

	var man: Dictionary = c._watchers[1]
	for w in men:
		if not is_same(w, man):
			w["cool"] = 999.0
	var folk: Ep2TownFolk = man["folk"]
	c._player_pos = folk.global_position + Vector3(0.0, 0.0, -1.7)
	_blow(c, folk)
	_check("the pickaxe's first blow stops him aiming", str(man["state"]) == "cool" and float(man["cool"]) > 0.5, str(man["state"]))
	var stood: Vector3 = folk.global_position
	_run(c, 0.5)
	_check("...and knocks him back", folk.global_position.distance_to(stood) > 0.3, "%.2f m" % folk.global_position.distance_to(stood))
	c._player_pos = folk.global_position + Vector3(0.0, 0.0, -1.7)
	_blow(c, folk)
	_check("the second kills him", str(man["state"]) == "dead", str(man["state"]))
	_run(c, 1.5)
	var highest: float = 0.0
	for mark in folk.find_children("BloodStain*", "", true, false):
		highest = maxf(highest, (mark as Node3D).global_position.y - folk.global_position.y)
	_check("his wounds lie with him, none is left hanging where he stood", highest < 0.7 and not folk.find_children("BloodStain*", "", true, false).is_empty(), "%.2f m up" % highest)

	var crews: int = 0
	for gate in RiverCoverChamber.RAFT_CREWS:
		for crew in gate:
			crews += int(crew)
	_check("thirteen or more men come down on rafts", crews >= 13, str(crews))
	c._spawn_raft(0, 0, 60.0)
	_run(c, 0.2)
	var raider: Dictionary = c._raiders[-1]
	var raft: Node3D = (raider["raft"] as Dictionary)["node"]
	var logs: int = raft.get_child_count()
	c.damage_raider(raider)
	_check("a man shot on a raft leaves his blood on the logs", raft.get_child_count() >= logs and not raft.find_children("Blood*", "", true, false).is_empty())
	_run(c, 2.5)
	_check("...and in the water he falls into", not get_tree().root.find_children("BloodInWater*", "", true, false).is_empty())
	c.free()


func _blow(c: RiverCoverChamber, folk: Node3D) -> void:
	var d: Vector3 = folk.global_position + Vector3(0.0, 1.2, 0.0) - (c._player_pos + Vector3(0.0, c.eye_height, 0.0))
	c._look_yaw = atan2(d.x, d.z)
	c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
	c._on_pickaxe_hit()


func _tracks() -> Array:
	return AudioManager._region_tracks


func _test_world() -> void:
	var town: Array = [WoodsQuadChamber.TOWN_MUSIC, Ep2DrawMusic.TOWN_TRACK]
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.configure(Episode2Tracks.LEGS, true)
	s.start_playtest(Ep2Playtest.AUCTION)
	var lake := s.get_active() as LogansLakeChamber
	var until: int = Time.get_ticks_msec() + 50000
	while not lake.has_trail_behind() and Time.get_ticks_msec() < until:
		await get_tree().process_frame
	_check("the trail to Dude's stands behind the shore on a resumed run", lake.has_trail_behind())
	var e: Environment = lake._env_node.environment
	_check("the lake is drawn on the post pass, so its light never depends on what was drawn before", e.adjustment_enabled)
	Ep2DrawMusic.begin_lake(lake)
	_check("the lake's song at the lake", _tracks() == [Ep2DrawMusic.LAKE_TRACK], str(_tracks()))
	lake.arrive_from_trail(true)
	Ep2DrawMusic.auction_ride = false
	until = Time.get_ticks_msec() + 50000
	while s.get_active() == lake and Time.get_ticks_msec() < until:
		lake._player_pos = Vector3(-8.0, 0.0, LogansLakeChamber.SPAWN.z - 1.5)
		lake._look_yaw = PI
		lake.set_move_input(Vector2(0.0, 1.0), false)
		await get_tree().process_frame
	var trail := s.get_active() as LakeTrailChamber
	_check("he rides out onto the trail", trail != null)
	if trail == null:
		s.free()
		return
	for i in 5:
		await get_tree().process_frame
	_check("...to the two town songs", _tracks() == town, str(_tracks()))
	_check("the trail is lit as the lake is at its shore", absf(trail._env_node.environment.tonemap_exposure - e.tonemap_exposure) < 0.02
		and trail._env_node.environment.adjustment_enabled, "%.2f / %.2f" % [trail._env_node.environment.tonemap_exposure, e.tonemap_exposure])
	var ridge: RiverCoverChamber = load("res://src/episode2/chamber/river_cover.tscn").instantiate()
	Ep2DrawMusic.begin_lake(trail)
	add_child(ridge)
	ridge.set_physics_process(false)
	ridge.setup(0, [], 0)
	_check("...and the lake's song is back for the river battle on the ridge", _tracks() == [Ep2DrawMusic.LAKE_TRACK], str(_tracks()))
	ridge.free()
	s.free()
