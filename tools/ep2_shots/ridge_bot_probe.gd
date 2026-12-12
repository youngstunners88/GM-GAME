extends Node
## Probe: the ridge bot from the RIDGE preset, holding the gun given in args (gun=remington_1875), with diagnostics every second.
const BOT := preload("res://tests/ep2_ridge_bot.gd")
const DT := 1.0 / 30.0


func _ready() -> void:
	var gun: String = Ep2ArmoryState.REM
	var secs: float = 150.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("gun="): gun = a.substr(4)
		if a.begins_with("secs="): secs = float(a.substr(5))
	var s := Ep2SessionRoot.new()
	add_child(s)
	s.set_process(false)
	s.configure(Episode2Tracks.LEGS, true)
	s.start_playtest(Ep2Playtest.RIDGE)
	s.armory.select(gun)
	s.armory.step(1.0)
	var c: RiverCoverChamber = s.get_active() as RiverCoverChamber
	c.debug_no_ranged = true
	var bot = BOT.new()
	var t: float = 0.0
	var hits: int = 0
	var last_hp: Dictionary = {}
	while t < secs and s.get_active() == c:
		bot.step(c, DT)
		var before: int = 0
		for b in c._bears:
			before += int(b["hp"])
		c.set_physics_process(false)
		s.step(DT)
		s.world_routes.tick(s, DT)
		await get_tree().process_frame
		t += DT
		if int(t / DT) % 30 == 0:
			var aboard: Array = []
			for b in c._bears:
				if str(b["state"]) != "dead":
					var a: Ep2Actor = b["actor"]
					aboard.append("%s hp%d d%.0f" % [b["state"], int(b["hp"]), a.global_position.distance_to(c._player_pos) if is_instance_valid(a) else -1])
			print("t=%.0f beat=%s gate=%d crate_s=%.1f hold=%.1f board=%.1f me=%s s=%.0f eq=%s target=%s shots=%d rounds=%d bears=%s men=%d" % [t,
				c.get_beat_name(), c._gate, c._crate_s, c._hold_s() if c._gate >= 0 else 0.0, c._crate_board, str(c._player_pos.snapped(Vector3.ONE)),
				c.ridge_s(c._player_pos), s.armory.equipped, bot.target_kind, bot.shots, s.armory.active_gun().rounds, str(aboard), c._raiders_alive()])
	print("PROBE_DONE ", c.get_beat_name())
	get_tree().quit()
