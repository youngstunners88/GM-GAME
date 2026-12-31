extends Node
## Rich's trail board: once the Shipment is in, the bar at the head of the steps lifts, Rich stands by the board on the dock and offers
## it for exactly 2 BTC. Short of that he keeps his money and the board stays Rich's; bought, it is saved with his things, Rich heaves it
## up to the ridge on a rope, Lil Blunt climbs the steps to it, and it carries him to the lake's hand-over far faster than his boots,
## kicking on the flat, never down the steps. He thanks Rich and whoops on the way down, every line recorded.
## Run: godot --headless --path . res://tests/ep2_trail_board_test.tscn -> "EP2_TRAIL_BOARD: N checks, 0 FAIL"
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")
const DT := 1.0 / 30.0

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


## Steers for `to` until he is within `near` m of it: [seconds, farthest step, farthest off his ground].
func _go(c: RiverCoverChamber, to: Vector3, near: float, limit: float, sprint: bool = false) -> Array:
	var t: float = 0.0
	var step: float = 0.0
	var off: float = 0.0
	while t < limit and not c._resolved and Vector2(c._player_pos.x - to.x, c._player_pos.z - to.z).length() > near:
		var way: Vector3 = to - c._player_pos
		c._look_yaw = atan2(way.x, way.z)
		c._move_input = Vector2(0, 1)
		c._run_input = sprint
		var was: Vector3 = c._player_pos
		c.step(DT)
		t += DT
		step = maxf(step, was.distance_to(c._player_pos))
		off = maxf(off, absf(c._player_pos.y - c.floor_at(c._player_pos)))
	c._move_input = Vector2.ZERO
	c.step(DT)
	return [t, step, off]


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
	await get_tree().process_frame
	var out: Dictionary = {}
	c.chamber_cleared.connect(func(r: Dictionary) -> void: out.merge(r))
	var end: Vector3 = RiverCoverChamber.RIDGE_POINTS[-1]
	c._beat = RiverCoverChamber.Beat.RUN
	c._player_pos = end
	c._ground_y = end.y
	check("while the Shipment is still on the river the steps are shut", c._collide(end + Vector3(0.5, 0, 6.0)).distance_to(end) < 3.2)
	c._beat = RiverCoverChamber.Beat.DONE
	c._rich.visible = true
	c._rich.place(c._on_dock(Vector3(-8.0, 0, 2.9)))
	c._utah.visible = true
	c._utah.place(c._on_dock(Vector3(-5.4, 0, 1.6)))
	c._utah_state = "door"
	c._rich_state = "gone"
	GameManager.purse_charge_btc(GameManager.purse_btc_balance())
	GameManager.purse_add_btc(1.5)
	var down: Array = [0.0, 0.0, 0.0]
	for p in [Ep2DockRide.RAMP[1], Ep2DockRide.RAMP[2], c._ride.board.position]:
		var leg: Array = _go(c, p, 1.9 if p == c._ride.board.position else 0.6, 20.0)
		down = [down[0] + leg[0], maxf(down[1], leg[1]), maxf(down[2], leg[2])]
	check("he walks down the steps to the board on the dock, no jump and never off the boards", c._ride.at_board() and down[1] < 0.4 and down[2] < 0.25,
		"%.0f s, longest step %.2f m, %.2f m off the ground" % down)
	for i in 30 * 14:
		c.step(DT)
	check("Rich stands by the board and faces him", c._rich.position.distance_to(c._ride.board.position) < 2.0 and c._facing_off(c._rich, c._player_pos) < 15.0,
		"%.1f m, %.0f degrees" % [c._rich.position.distance_to(c._ride.board.position), c._facing_off(c._rich, c._player_pos)])
	check("...and has made his offer", c._ride._pitched)
	var unsaid: Array = Ep2DockRide.LINES.keys().filter(func(id: String) -> bool:
		var take: AudioStream = Ep2TownVoiceBank.stream(id)
		return take == null or take.get_length() < 1.0 or Ep2TownVoiceBank.LINES[id]["text"] != Ep2DockRide.LINES[id])
	check("his three lines are recorded, in the words written", Ep2DockRide.LINES.size() == 3 and unsaid.is_empty(), str(unsaid))
	check("with 1.5 BTC he cannot have it", c.start_rig() and not st.trail_board_owned and absf(GameManager.purse_btc_balance() - 1.5) < 0.001 and not c._ride.mounted)
	GameManager.purse_add_btc(1.0)
	check("with 2.5 it costs exactly 2 BTC", c.start_rig() and st.trail_board_owned and absf(GameManager.purse_btc_balance() - 0.5) < 0.001, "%.2f left" % GameManager.purse_btc_balance())
	var again := Ep2ArmoryState.new()
	again.restore(st.snapshot())
	check("it is saved with his things", again.trail_board_owned)
	check("a sold board is not ridden off the dock: up it goes first", not (c.start_rig() and c._ride.mounted) and c._ride.haul < 1.0)
	var lifted: float = 0.0
	var roped: bool = false
	var hauler: bool = false
	for i in 30 * 14:
		c.step(DT)
		lifted = maxf(lifted, c._ride.board.position.y)
		roped = roped or c._ride._rope[0].visible
		hauler = hauler or c._rich_state == "haul"
	check("Rich heaves it up to the ridge on the rope", hauler and roped and c._ride.haul >= 1.0 and lifted > 8.0
		and c._ride.board.position.distance_to(Ep2DockRide.TOP_SPOT) < 0.05 and not c._ride._rope[0].visible, "rose to %.1f m" % lifted)
	check("he thanks Rich for it", c._ride.said.has("river_lb_board_thanks"))
	var up: Array = [0.0, 0.0, 0.0]
	for p in [Ep2DockRide.RAMP[2], Ep2DockRide.RAMP[1], Ep2DockRide.RAMP[0], c._ride.board.position]:
		var leg: Array = _go(c, p, 1.6 if p == c._ride.board.position else 0.6, 30.0)
		up = [up[0] + leg[0], maxf(up[1], leg[1]), maxf(up[2], leg[2])]
	check("he climbs the steps to it on foot", c._ride.at_board() and up[1] < 0.4 and up[2] < 0.25, "%.0f s, longest step %.2f m, %.2f m off" % up)
	check("E puts him on it, his gun still in his hands", c.start_rig() and c._ride.mounted and absf(GameManager.purse_btc_balance() - 0.5) < 0.001 and not c._on_foot())
	var ride: float = 0.0
	var step: float = 0.0
	var off: float = 0.0
	var under: float = 0.0
	var way: Array = [Ep2DockRide.RAMP[1]]                      # first turn him back at the steps: the board will not take them
	var back: Array = _go(c, way[0], 1.0, 3.0, true)
	check("the board will not ride down the steps", c._player_pos.y > 7.8 and c._player_pos.z < 242.0, "at %s" % c._player_pos)
	way = []
	var top_v: float = 0.0
	var booted: bool = false
	var heard: bool = false
	for i in range(RiverCoverChamber.RIDGE_POINTS.size() - 1, -1, -1):
		way.append(RiverCoverChamber.RIDGE_POINTS[i])
	for p in way:
		var leg: Array = _go(c, p, 1.0, 40.0, true)
		ride += leg[0]
		step = maxf(step, leg[1])
		off = maxf(off, leg[2])
		under = maxf(under, Vector2(c._ride.board.position.x - c._player_pos.x, c._ride.board.position.z - c._player_pos.z).length())
		top_v = maxf(top_v, c._ride.v)
		booted = booted or c._ride.kicks >= 3
		heard = heard or (c._ride._rumble != null and c._ride._rumble.stream != null)
		if c._resolved: break
	var metres: float = c._ridge_arc[-1]
	check("it carries him the whole ridge into Logan's Lake", out.get("next_chamber", "") == "logans_lake", "%.0f s, at ridge %.0f m" % [ride, c.ridge_s(c._player_pos)])
	check("...at least twice as fast as his boots can run it", ride < metres / c.RUN_SPEED * 0.5, "%.0f s against %.0f s" % [ride, metres / c.RUN_SPEED])
	check("...with no jump, on the ground all the way, the board under his boots", step < 0.75 and off < 0.12 and under < 0.6, "%.2f m a step, %.2f m off, %.2f m under" % [step, off, under])
	check("he kicks it along, and it makes a sound", booted and heard and c._ride._kick_sound != null and c._ride._kick_sound.stream != null, "%d kicks" % c._ride.kicks)
	check("it flies down the big hill", top_v > Ep2DockRide.FLAT_OUT + 1.5, "%.1f m/s" % top_v)
	check("he thinks of home and whoops on the way down", ["river_lb_board_home", "river_lb_board_hill", "river_lb_board_fly"].all(
		func(id: String) -> bool: return c._ride.said.has(id)), str(c._ride.said.keys()))
	var mute: Array = Ep2DockRide.HIS.keys().filter(func(id: String) -> bool:
		return Ep2TownVoiceBank.stream(id) == null or Ep2TownVoiceBank.LINES[id]["text"] != Ep2DockRide.HIS[id])
	var bye: String = Ep2TownVoiceBank.id_for("lil_blunt", LogansLakeChamber.BOARD_BYE)
	check("all his board lines are recorded, the goodbye too", mute.is_empty() and Ep2TownVoiceBank.stream(bye) != null, str(mute))
	check("the deck wears a golden lining", c._ride.board.find_children("Deck*", "MeshInstance3D", true, false).any(func(m: Node) -> bool:
		var mat := (m as MeshInstance3D).material_override as StandardMaterial3D
		return mat != null and mat.metallic >= 0.99))
	check("he rolls into the lake at a walk", c._ride.v < 5.0, "%.1f m/s" % c._ride.v)
	var hand: Dictionary = c.get_handoff()
	check("the board goes with him and stands where he stopped", hand.get("trail_board") is Vector3
		and (hand["trail_board"] as Vector3).distance_to(hand["lake_player"]) < 1.0)
	print("EP2_TRAIL_BOARD: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
