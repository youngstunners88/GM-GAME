extends Node
## Rich's trail board, from the sale to Logan's skiff. Rich sells it from the dock by calling up to the ridge top and ties it on; only Lil
## Blunt's own pulls on the rope bring it up, and nothing leads down. Lil Blunt rides it without a leg in view and without one kick on the plank steps, faster feet downhill, both
## sounds running, every line recorded and said once, over the room change and down to the shore. There Logan, out on the water the whole
## time, speaks, and fishes the board aboard for exactly 2 BTC.
## Run: godot --headless --path . res://tests/ep2_trail_board_test.tscn -> "EP2_TRAIL_BOARD: N checks, 0 FAIL"
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")
const LAKE := preload("res://src/episode2/chamber/logans_lake.tscn")
const DT := 1.0 / 30.0

var failures: int = 0
var checks: int = 0
var heard: Array = []                      # every line id spoken, in order
var flat_gaps: Array = []
var hill_gaps: Array = []
var plank_kicks: int = 0
var plank_frames: int = 0
var silent_roll: int = 0
var ride_frames: int = 0
var in_view: Array = []
var off_board: int = 0
var ride_s: float = 0.0
var top_v: float = 0.0
var step_m: float = 0.0
var _kicks: int = 0
var _since: float = 0.0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _steer(c: Node, to: Vector3, sprint: bool) -> void:
	var way: Vector3 = to - c._player_pos
	c._look_yaw = atan2(way.x, way.z)
	c._move_input = Vector2(0, 1)
	c._run_input = sprint


## One frame on the board, with everything the founder listed watched.
func _ride_frame(c: Node, ride: Ep2BoardRide) -> void:
	var was: Vector3 = c._player_pos
	c.step(DT)
	ride_s += DT
	_since += DT
	ride_frames += 1
	step_m = maxf(step_m, was.distance_to(c._player_pos))
	top_v = maxf(top_v, ride.v)
	if not ride.mounted:
		off_board += 1
	if ride.v > 1.0 and not ride.rolling():
		silent_roll += 1
	var fwd := Vector3(sin(c._player_yaw), 0, cos(c._player_yaw))
	var grade: float = (c.floor_at(c._player_pos + fwd * 2.0) - c.floor_at(c._player_pos - fwd * 2.0)) / 4.0
	var planks: bool = c.plank_steps_at(c._player_pos)
	plank_frames += 1 if planks else 0
	if ride.kicks > _kicks:
		if planks:
			plank_kicks += 1
		if not ride._kick_sound.playing:
			silent_roll += 1
		if grade < -0.15:
			hill_gaps.append(_since)
		elif absf(grade) < 0.03 and _since < 1.6:
			flat_gaps.append(_since)
		_since = 0.0
		_kicks = ride.kicks
	for n in c._camera.find_children("*", "", true, false):
		var low: String = str(n.name).to_lower()
		for word in ["leg", "boot", "foot", "chaps", "spur", "shin"]:
			if low.begins_with(word) or low.ends_with(word):
				in_view.append(str(n.name))


func _ready() -> void:
	print("EP2_TRAIL_BOARD")
	var st := Ep2ArmoryState.post_hideout()
	Ep2Playtest.grant(st, Ep2Playtest.RIDGE)
	var c: RiverCoverChamber = RIVER.instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.debug_no_ranged = true
	c.bind_armory(st)
	c.setup(0, [], 0)
	c.line_spoken.connect(func(id: String) -> void: heard.append(id))
	await get_tree().process_frame
	var out: Dictionary = {}
	c.chamber_cleared.connect(func(r: Dictionary) -> void: out.merge(r))
	await _the_sale(c, st)
	await _the_ridge(c, out)
	var hand: Dictionary = c.get_handoff()
	check("the ride is handed on moving, with him on it", hand.get("board_ride", {}).get("mounted", false) and float(hand["board_ride"]["speed"]) > 5.0,
		"%.1f m/s" % float(hand.get("board_ride", {}).get("speed", 0.0)))
	await _the_shore(st, hand)
	await _no_board(st)
	print("EP2_TRAIL_BOARD: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _the_sale(c: RiverCoverChamber, st: Ep2ArmoryState) -> void:
	print("-- the sale and the rope")
	c._beat = RiverCoverChamber.Beat.DONE
	c._player_pos = RiverCoverChamber.RIDGE_POINTS[-1]
	c._rich.visible = true
	c._rich.place(c._on_dock(Vector3(-8.0, 0, 2.9)))
	c._utah.visible = true
	c._utah.place(c._on_dock(Vector3(-5.4, 0, 1.6)))
	c._utah_state = "door"
	c._rich_state = "gone"
	var built: Array = c.find_children("*", "", true, false).filter(func(n: Node) -> bool:
		var low: String = str(n.name).to_lower()
		return ["step", "stair", "ramp"].any(func(w: String) -> bool: return w in low))
	check("no step, stair or ramp leads from the ridge to the dock", built.is_empty(), str(built))
	var lowest: float = INF
	var nearest: float = INF
	for way in [0.0, 0.35, 0.7, -0.35, 1.2, -1.2]:             # he tries to walk down to the dock on every line
		c._player_pos = RiverCoverChamber.RIDGE_POINTS[-1]
		for i in 120:
			var to: Vector3 = RiverCoverChamber.DOCK_DECK - c._player_pos
			c._look_yaw = atan2(to.x, to.z) + float(way)
			c._move_input = Vector2(0, 1)
			c.step(DT)
			lowest = minf(lowest, c._player_pos.y)
			nearest = minf(nearest, c._player_pos.distance_to(c._on_dock(Ep2DockRide.BOARD_SPOT)))
	c._move_input = Vector2.ZERO
	check("he cannot walk down to the dock", lowest > 7.5 and nearest > 10.0, "never below %.1f m, never nearer the board than %.1f m" % [lowest, nearest])
	GameManager.purse_charge_btc(GameManager.purse_btc_balance())
	GameManager.purse_add_btc(1.5)
	c._player_pos = Ep2DockRide.TOP_SPOT + Vector3(0.8, 0, -2.0)
	for i in 30 * 14:
		c.step(DT)
	check("Rich stays on the dock by the board, faces him and calls his offer up", c._rich.position.distance_to(c._on_dock(Ep2DockRide.BOARD_SPOT)) < 2.0
		and c._facing_off(c._rich, c._player_pos) < 15.0 and "river_rich_board" in heard, "%.0f degrees" % c._facing_off(c._rich, c._player_pos))
	var unsaid: Array = Ep2DockRide.LINES.keys().filter(func(id: String) -> bool:
		return Ep2TownVoiceBank.stream(id) == null or Ep2TownVoiceBank.LINES[id]["text"] != Ep2DockRide.LINES[id])
	check("Rich's lines are recorded, in the words written", unsaid.is_empty(), str(unsaid))
	check("with 1.5 BTC he cannot have it", c.start_rig() and not st.trail_board_owned and absf(GameManager.purse_btc_balance() - 1.5) < 0.001)
	GameManager.purse_add_btc(1.0)
	check("from the ridge top it costs exactly 2 BTC", c.start_rig() and st.trail_board_owned and absf(GameManager.purse_btc_balance() - 0.5) < 0.001)
	check("the objective speaks of the rope, never of steps", "rope" in c._hud.objective.to_lower() and not "step" in c._hud.objective.to_lower(), c._hud.objective)
	var again := Ep2ArmoryState.new()
	again.restore(st.snapshot())
	check("it is saved with his things", again.trail_board_owned)
	check("...and that it waits on the dock", again.trail_board_below)
	again.purchase_trail_board()
	check("no second debit for a board already paid for", absf(GameManager.purse_btc_balance() - 0.5) < 0.001)
	var old: Dictionary = st.snapshot()
	old.erase("trail_board_below")
	again.restore(old)
	check("an old save with a board has it up on the ridge already", again.trail_board_owned and not again.trail_board_below)
	_his_haul(c, st)
	check("he thanks Rich for it", "river_lb_board_thanks" in heard)


## Nothing but his own presses moves it: idle it hangs still, let go it stays, and it can be ridden only once it stands.
func _his_haul(c: RiverCoverChamber, st: Ep2ArmoryState) -> void:
	var r: Ep2DockRide = c._ride
	var tied_by_rich: bool = false
	for i in 30 * 12:
		c.step(DT)
		tied_by_rich = tied_by_rich or c._rich_state == "tie"
	check("Rich ties it on, and with no press it does not leave the dock", tied_by_rich and r.tied and r.haul == 0.0
		and r.board.position.distance_to(c._on_dock(Ep2DockRide.BOARD_SPOT)) < 0.02, "haul %.3f after 12 s" % r.haul)
	check("the prompt and the objective ask for his hands", r.prompt().begins_with("HEAVE BOARD") and "heave" in c._hud.objective.to_lower(), r.prompt())
	check("E takes the rope: both hands on it, the gun down", c.start_rig() and r.hauling() and c.holding_rope() and c._viewmodel_lowered())
	var gun: Ep2Winchester = c.armory.active_gun()
	var rounds: int = gun.rounds
	var unroped: int = 0
	var idle_move: float = 0.0
	var gun_up: int = 0
	var rope_off: float = 0.0
	var was: Vector3 = r.board.position
	for k in 3:
		for i in 30:
			c.step(DT)
		c.start_rig()
	for i in 30:
		c.step(DT)
	var partway: float = r.haul
	for i in 30 * 4:
		c.step(DT)
		idle_move = maxf(idle_move, absf(r.haul - partway))
	check("hands still on the rope and no press: it hangs there", partway > 0.2 and partway < 0.7 and idle_move < 0.0001, "%.2f of the way, moved %.4f in 4 s" % [partway, idle_move])
	check("his other guns and the aim stay down", not c.select_weapon(Ep2ArmoryState.WIN))
	c.set_aim(true)
	c.set_aim(false)
	check("raising the gun lets go of the rope", not r.hauling())
	for i in 30 * 3:
		c.step(DT)
	check("let go, it stays where he left it", absf(r.haul - partway) < 0.0001 and r._rope[0].visible and r._rope[1].visible)
	check("it cannot be ridden half way up", not r.at_board() and not c._ride.riding())
	var saved := Ep2ArmoryState.new()
	saved.restore(st.snapshot())
	check("saved half way, it is still paid for and still below", saved.trail_board_owned and saved.trail_board_below and not saved.trade_trail_board())
	var presses: int = 0
	while r.haul < 1.0 and presses < 60:
		c.shoot() if presses % 2 == 1 and r.hauling() else c.start_rig()
		presses += 1
		for i in 20:
			c.step(DT)
			if r.haul < 1.0 and r.board.position.distance_to(was) > 0.001 and not r._rope[0].visible:
				unroped += 1
			if r.haul < 1.0:
				rope_off = maxf(rope_off, _ends_off(r._rope[0], Ep2DockRide.PULLEY, r.board.to_global(Ep2DockRide.HOOK)))
			if r.hauling() and not c._vm.put_away:
				gun_up += 1
			was = r.board.position
	check("his own pulls bring it up, always on the rope", r.haul >= 1.0 and unroped == 0 and rope_off < 0.02 and r.heaves == Ep2DockRide.HEAVES, "%d pulls, rope %.3f m off" % [r.heaves, rope_off])
	check("not a round was fired with the rope in his hands", gun.rounds == rounds and gun_up == 0)
	check("it stands on the ridge and he is not on it", r.board.position.distance_to(Ep2DockRide.TOP_SPOT) < 0.05 and not r.riding() and not st.trail_board_below)
	for i in 45:
		c.step(DT)


## How far the line's ends are from where they belong.
func _ends_off(line: MeshInstance3D, a: Vector3, b: Vector3) -> float:
	var half: Vector3 = line.global_basis.y * 0.5
	return maxf((line.global_position + half).distance_to(b), (line.global_position - half).distance_to(a))


func _the_ridge(c: RiverCoverChamber, out: Dictionary) -> void:
	print("-- the ridge")
	while c._ride.ride.is_talking():
		c.step(DT)
	c._player_pos = c._ride.board.position
	check("E puts him on it at the top", c.start_rig() and c._ride.riding() and not c._on_foot())
	c.start_rig()
	check("...and never off it on the way", c._ride.riding())
	for i in range(RiverCoverChamber.RIDGE_POINTS.size() - 1, -1, -1):
		var to: Vector3 = RiverCoverChamber.RIDGE_POINTS[i]
		var t: float = 0.0
		while t < 40.0 and not c._resolved and Vector2(c._player_pos.x - to.x, c._player_pos.z - to.z).length() > 1.0:
			_steer(c, to, SPRINT)
			_ride_frame(c, c._ride.ride)
			t += DT
		await get_tree().process_frame
	check("it carries him over the whole ridge to the lake's ground", out.get("next_chamber", "") == "logans_lake", "%.0f s" % ride_s)
	check("not one kick on the plank steps", plank_kicks == 0 and plank_frames > 30, "%d kicks in %d frames on planks" % [plank_kicks, plank_frames])


const SPRINT := true


func _the_shore(st: Ep2ArmoryState, hand: Dictionary) -> void:
	print("-- Logan's shore")
	var c: LogansLakeChamber = LAKE.instantiate() as LogansLakeChamber
	hand["after_day88"] = true
	c.handoff = hand
	c.handoff_seamless = true
	add_child(c)
	c.set_physics_process(false)
	c.line_spoken.connect(func(id: String) -> void: heard.append(id))
	c.bind_armory(st)
	c.setup(0, [], 0)
	var m: Ep2Day88Meeting = c._meeting
	check("he comes into the lake still riding, no slower", m.riding() and m.ride.v > 5.0)
	var said: Dictionary = {}
	var at_line: float = INF
	var ashore: int = 0
	var t: float = 0.0
	while t < 20.0 and m.step != Ep2Day88Meeting.Step.GREETING:
		_steer(c, Ep2Day88Meeting.STOP + Vector3(0, 0, -6), SPRINT)
		if t > 0.0 and m.to_go(c._player_pos) > 0.4 and c._dialogue.text == Ep2Day88Meeting.LIVED:
			said["early"] = true
		_ride_frame(c, m.ride)
		ashore += 0 if _afloat(c) else 1
		t += DT
		if int(t / DT) % 10 == 0:
			await get_tree().process_frame
	at_line = Vector2(c._player_pos.x - Ep2Day88Meeting.STOP.x, c._player_pos.z - Ep2Day88Meeting.STOP.z).length()
	check("he rides right down to the shore by Logan and stops there on the board", at_line < 1.5 and m.riding() and m.ride.v == 0.0, "%.1f m off the spot" % at_line)
	check("from the ridge top to the shore he never leaves the board", off_board == 0 and ride_frames > 600, "%d frames" % ride_frames)
	check("no jump on the whole way, also into the new room", step_m < 0.75, "%.2f m a frame" % step_m)
	check("no leg, boot, chaps or spur on the camera", in_view.is_empty(), str(in_view.slice(0, 3)))
	check("the wheels and every kick are heard the whole ride", silent_roll == 0, "%d silent frames" % silent_roll)
	check("both sounds sit on the SFX bus", m.ride._roll.bus == "SFX" and m.ride._kick_sound.bus == "SFX" and m.ride._roll.stream != null and m.ride._kick_sound.stream != null)
	var flat: float = _mean(flat_gaps)
	var hill: float = _mean(hill_gaps)
	check("he kicks faster downhill than on the flat", flat_gaps.size() >= 5 and hill_gaps.size() >= 4 and hill < flat * 0.65, "every %.2f s on the flat, %.2f s downhill (fastest %.2f)" % [flat, hill, hill_gaps.min() if not hill_gaps.is_empty() else 0.0])
	check("she flies down the big hill", top_v > Ep2BoardRide.FLAT_OUT + 1.5, "%.1f m/s" % top_v)
	var his: Array = Ep2BoardRide.HIS.keys()
	var mute: Array = his.filter(func(id: String) -> bool:
		return Ep2TownVoiceBank.stream(id) == null or Ep2TownVoiceBank.LINES[id]["text"] != Ep2BoardRide.HIS[id])
	check("every line of his has its recording", mute.is_empty(), str(mute))
	var once: Array = his.filter(func(id: String) -> bool: return heard.count(id) != 1)
	check("each is said once on a full ride", once.is_empty() and his.size() >= 10, "%s in a %.0f s ride" % [once, ride_s])
	check("Logan speaks only now, when he is reached", not said.has("early") and c._dialogue.text == Ep2Day88Meeting.LIVED and "Day 88" in c._dialogue.text and "horse" in c._dialogue.text)
	var texts: Array = [Ep2Day88Meeting.LIVED, Ep2Day88Meeting.OFFER, Ep2Day88Meeting.DEAL].filter(func(line: String) -> bool:
		var who: PackedStringArray = line.split(": ", true, 1)
		return Ep2TownVoiceBank.stream(Ep2TownVoiceBank.id_for("logan" if who[0] == "LOGAN" else "lil_blunt", who[1])) == null)
	check("his words and the deal are recorded", texts.is_empty(), str(texts))
	t = 0.0
	while t < 15.0 and not m.can_trade():
		c.step(DT)
		t += DT
		ashore += 0 if _afloat(c) else 1
	check("he still stands on the board, E offers the trade", m.riding() and m.prompt().ends_with("TRADE BOARD FOR 2 BTC"), m.prompt())
	c._move_input = Vector2.ZERO
	var purse: float = GameManager.purse_btc_balance()
	check("E sells it for exactly 2 BTC", c.start_rig() and absf(GameManager.purse_btc_balance() - purse - 2.0) < 0.001 and not st.trail_board_owned)
	c.start_rig()
	check("...once only", absf(GameManager.purse_btc_balance() - purse - 2.0) < 0.001)
	var hooked: bool = false
	var jump: float = 0.0
	var apart: float = 0.0
	var over: float = -INF
	var was: Vector3 = m.ride.board.global_position
	t = 0.0
	while t < 45.0 and m.is_open():
		c.step(DT)
		t += DT
		ashore += 0 if _afloat(c) else 1
		var b: Node3D = m.ride.board
		jump = maxf(jump, b.global_position.distance_to(was))
		was = b.global_position
		if c._skiff._catch_at == Ep2LoganSkiff.Catch.HOOKED:
			hooked = true
			over = maxf(over, c._skiff._lure.y - c._skiff._tip().y)
			apart = maxf(apart, b.to_global(Ep2LoganSkiff.CATCH_HOOK).distance_to(c._skiff.to_global(c._skiff._lure)))
	check("Logan casts, hooks it and reels it in on his line", hooked and apart < 0.05 and jump < 0.5, "%.1f s, %.2f m a frame, %.2f m off the hook" % [t, jump, apart])
	check("it hangs under the rod, never above its tip", over < 0.0, "%.2f m" % over)
	check("it lies in his skiff", c._skiff.boat.is_ancestor_of(m.ride.board) and m.ride.board.visible
		and m.ride.board.global_position.distance_to(c._skiff.boat.global_position) < 1.8)
	check("Logan sat in his skiff on the water the whole time", ashore == 0, "%d frames ashore" % ashore)
	var again := Ep2ArmoryState.new()
	again.restore(st.snapshot())
	check("after a save and a load it is still Logan's, and Rich has no second one", not again.trail_board_owned and again.trail_board_traded and not again.purchase_trail_board())
	c.queue_free()
	await get_tree().process_frame
	var back: LogansLakeChamber = _lake({"after_day88": true}, again)
	await get_tree().process_frame
	check("loaded again, the board lies in the skiff", back._skiff.boat.is_ancestor_of(back._meeting.ride.board) and back._meeting.ride.board.visible)
	back.queue_free()
	await get_tree().process_frame


## On foot, with a shot horse and no board: Logan keeps to the water until he has been reached and has spoken, then rows in for the horse.
func _no_board(st: Ep2ArmoryState) -> void:
	print("-- on foot with a shot horse")
	st.trail_board_traded = false
	st.wound_horse()
	var c: LogansLakeChamber = _lake({"after_day88": true, "lake_player": Vector3(-8, 0, 50), "lake_yaw": PI}, st)
	await get_tree().process_frame
	for i in 90:
		c.step(DT)
	check("no word and no rowing in while he is still up the path", c._dialogue.text != Ep2Day88Meeting.LIVED and _afloat(c) and not c._skiff.is_called())
	c._player_pos = Vector3(-6.0, 0, 29.0)
	c.step(DT)
	c.step(DT)
	check("he speaks when he is reached", c._dialogue.text == Ep2Day88Meeting.LIVED and _afloat(c) and not c._skiff.is_called())
	for i in 30 * 12:
		c.step(DT)
	check("only then does he row in for the horse", c._skiff.is_called())
	c.queue_free()
	await get_tree().process_frame


func _lake(hand: Dictionary, st: Ep2ArmoryState) -> LogansLakeChamber:
	var c: LogansLakeChamber = LAKE.instantiate() as LogansLakeChamber
	c.handoff = hand
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	return c


func _afloat(c: LogansLakeChamber) -> bool:
	return c._skiff.state == Ep2LoganSkiff.State.FISH and c._skiff.seat_error() < 0.35 \
		and Ep2LakeLandform.drawn_height(c._skiff.boat.position.x, c._skiff.boat.position.z) < Ep2LoganSkiff.WATER_Y


func _mean(of: Array) -> float:
	var sum: float = 0.0
	for x in of:
		sum += float(x)
	return sum / maxf(1.0, of.size())
