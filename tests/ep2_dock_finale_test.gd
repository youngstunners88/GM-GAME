extends Node
## The day-88 finale on drawn frames: the last gate is the biggest, Rich and Utah fight from the dock with their own guns, sling them before
## the crane moves, and carry the Shipment with both hands free; a retry starts it all again without a second man or gun; Lil Blunt's
## river lines keep to the river, to their turn and to one voice.
## Run: godot --headless --fixed-fps 30 --path . res://tests/ep2_dock_finale_test.tscn -> "EP2_DOCK_FINALE: N checks, 0 FAIL"
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")
const DT := 1.0 / 30.0

var failures: int = 0
var checks: int = 0
var c: RiverCoverChamber
var heard: Array = []


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s  %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _step() -> void:
	c._health = 3
	c._crate_board = 0.0
	c.step(DT)
	await get_tree().process_frame


func _ready() -> void:
	print("EP2_DOCK_FINALE")
	_numbers()
	_voice_bags()
	var st := Ep2ArmoryState.post_hideout()
	Ep2Playtest.grant(st, Ep2Playtest.RIDGE)
	c = RIVER.instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	c.line_spoken.connect(func(id: String) -> void: heard.append([c.get_beat_name(), id]))
	await get_tree().process_frame
	_armed()
	_in_his_view()
	await _the_fight()
	await _a_retry()
	await _the_end()
	print("EP2_DOCK_FINALE: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _numbers() -> void:
	var bears: Array = []
	var men: Array = []
	for g in 3:
		bears.append(int(RiverCoverChamber.WAVES[g]) + int(RiverCoverChamber.ARCHERS[g]))
		var n: int = 0
		for crew in RiverCoverChamber.RAFT_CREWS[g]: n += int(crew)
		men.append(n)
	check("the last gate has the most bears and a few more men", bears[2] > bears[1] and bears[1] > bears[0] and men[2] > men[1] and men[2] <= men[1] + 2, "%s bears, %s men" % [bears, men])


func _voice_bags() -> void:
	for cat in Ep2RiverSays.POOLS:
		var ids: Array = (Ep2RiverSays.POOLS[cat] as Array).filter(Ep2RiverSays.voiced)
		if ids.size() < 2:
			continue
		var round_of: Dictionary = {}
		var twice: bool = false
		var last: String = ""
		for i in ids.size() * 4:
			var id: String = Ep2RiverSays.pick(cat)
			twice = twice or id == last
			last = id
			round_of[id] = int(round_of.get(id, 0)) + 1
		check("'%s': every recorded line in turn, none twice running" % cat, not twice and round_of.size() == ids.size() and round_of.values().all(func(n: int) -> bool: return n == 4), "%d recorded" % ids.size())


func _guns(folk: Ep2TownFolk) -> Array:
	return folk.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return str(n.name) in ["RichWinchester", "UtahThompson"])


func _armed() -> void:
	var f: Ep2DockFight = c._fight
	check("both men are the shipping rigs, each with one gun of his own, on his back", f != null and f.men.size() == 2
		and c._rich.model.scene_file_path == Ep2Extras.RICH and c._utah.model.scene_file_path == Ep2Extras.UTAH
		and _guns(c._rich).size() == 1 and str(_guns(c._rich)[0].name) == "RichWinchester"
		and _guns(c._utah).size() == 1 and str(_guns(c._utah)[0].name) == "UtahThompson" and f.clear())


## Neither the barrack nor the haul mast hides the two men on the dock from where he stands on the last overlook, and hardly ever from
## anywhere else on its floor toward the dock.
func _in_his_view() -> void:
	var b: Array = c._barracks[2]
	var mast: Vector3 = (c._ride.find_child("HaulMast", true, false) as Node3D).position
	var spots: Array = [RiverCoverChamber.OVERLOOKS[2]]
	for x in [0.0, 0.8, 1.5]:
		for z in [2.0, 2.6]:
			spots.append((b[0] as Vector3) + (b[1] as Vector3) * float(x) + (b[2] as Vector3) * float(z))
	var hidden: Array = []
	for at in spots:
		var eye: Vector3 = at + Vector3(0, RiverCoverChamber.FPS_EYE_HEIGHT, 0)
		for key in Ep2DockFight.POSTS:
			for post in Ep2DockFight.POSTS[key]:
				var man: Vector3 = c._on_dock(post) + Vector3(0, 1.0, 0)
				if c._wall_blocks(eye, man) or Geometry2D.get_closest_point_to_segment(c._flat(mast), c._flat(eye), c._flat(man)).distance_to(c._flat(mast)) < 0.4:
					hidden.append(spots.find(at))
	check("from the last overlook he sees both men at every post", not 0 in hidden and hidden.size() <= spots.size() * 4 / 6, "%d of %d lines hidden, from spots %s" % [hidden.size(), spots.size() * 4, hidden])


func _open_gate() -> void:
	for w in c.get_watchers() + c.get_wood_men():
		c.damage_watcher(w)
	c._beat = RiverCoverChamber.Beat.RUN
	c._launched = true
	c._player_pos = RiverCoverChamber.OVERLOOKS[2]
	c._ground_y = c._player_pos.y
	c._crate_s = c.river_s_of(RiverCoverChamber.DOCK_POINT) - 40.0
	c._begin_gate(2)


func _the_fight() -> void:
	print("-- the fight")
	var purse: float = GameManager.purse_btc_balance()
	var tally: Variant = GameManager.get("bear_tally")
	_open_gate()
	var f: Ep2DockFight = c._fight
	var most: int = 0
	var slung_out: bool = true
	var close: float = INF
	var off_floor: float = 0.0
	var gun_step: float = 0.0
	var was: Dictionary = {}
	for i in 30 * 45:
		await _step()
		most = maxi(most, c._river_bears_alive())
		if c._rich_state == "arrive":
			slung_out = slung_out and f.clear()
		close = minf(close, c._flat(c._rich.position).distance_to(c._flat(c._utah.position)) if i > 240 else INF)
		for key in f.men:
			var g: Ep2DockGunner = f.men[key]
			off_floor = maxf(off_floor, absf(g.folk.floor_y() - c._dock_floor(g.folk.position)))
			var at: Vector3 = g.folk.to_local(g.gun.global_position)
			if was.has(key):
				gun_step = maxf(gun_step, at.distance_to(was[key]))
			was[key] = at
	check("they walk out with their guns slung", slung_out)
	for key in ["rich", "utah"]:
		var d: Dictionary = f.done.get(key, {})
		check("%s stands and kneels to fire, moves and gets ready" % key, d.has("Stand") and d.has("Kneel") and d.has("go") and d.has("ready") and f.men[key].shots >= (8 if key == "rich" else 20), "%s, %d rounds" % [d, f.men[key].shots])
	check("the barrel is on the target when he fires", f.worst_aim > 0.0 and f.worst_aim <= Ep2DockFight.ON_TARGET, "%.1f degrees" % rad_to_deg(f.worst_aim))
	check("they help, they do not win it: a few down at most", f.kills <= Ep2DockFight.KILLS and f.wounds <= Ep2DockFight.WOUNDS and c._raiders_alive() + c._river_bears_alive() > 0, "%d down, %d wounded" % [f.kills, f.wounds])
	check("nobody is paid or credited for their kills", absf(GameManager.purse_btc_balance() - purse) < 0.001 and GameManager.get("bear_tally") == tally)
	check("never more of the gate's bears out at once than before", most > 0 and most <= RiverCoverChamber.RIVER_BEARS_MOST, "%d" % most)
	check("they keep clear of each other", close > 0.7, "%.2f m" % close)
	check("boots on the boards", off_floor < 0.02, "%.3f m" % off_floor)
	check("the gun never jumps in his hands", gun_step < 0.30, "%.2f m a frame" % gun_step)


func _a_retry() -> void:
	print("-- a retry")
	c._retry_gate()
	check("one Rich, one Utah, one gun each after a retry", c._visuals.find_children("Rich*", "", false, false).size() == 1 and c._visuals.find_children("Utah*", "", false, false).size() == 1
		and _guns(c._rich).size() == 1 and _guns(c._utah).size() == 1 and c._fight.kills == 0)
	check("...and the gate's own number of men", c._raiders_alive() == c._crew_total(2), str(c._raiders_alive()))
	c._crate_s = c.river_s_of(RiverCoverChamber.DOCK_POINT) - 14.0
	var fired: Array = [c._fight.men["rich"].shots, c._fight.men["utah"].shots]
	for i in 30 * 25:
		await _step()
	fired = [c._fight.men["rich"].shots - fired[0], c._fight.men["utah"].shots - fired[1]]
	check("they fight again", fired[0] > 3 and fired[1] > 5, str(fired))


func _the_end() -> void:
	print("-- the end of it")
	var f: Ep2DockFight = c._fight
	var shots: int = -1
	var early: bool = false
	var held_late: int = 0
	var into_crate: int = 0
	var worst: float = 0.0
	var taps: Dictionary = {"rich": Ep2SpatialFit.attach_tap(c._rich.model), "utah": Ep2SpatialFit.attach_tap(c._utah.model)}
	heard.clear()
	for i in 30 * 150:
		if c.get_beat_name() == "RUN":
			c._spawn_queue.clear()
			for b in c.get_bears(): c.damage_bear(b, 9)
			for m in c.get_raiders(): c.damage_raider(m)
			for o in c.get_obstacles():
				if not bool(o["broken"]): c._break_obstacle(o)
		await _step()
		if c.get_beat_name() == "DOCK":
			if shots < 0:
				shots = f.men["rich"].shots + f.men["utah"].shots
			early = early or (c.hoist_state() != "" and not f.clear())
		if c._rich_state in ["lift", "carry", "set"]:
			held_late += 0 if f.clear() else 1
			for who in [["rich", c._rich, -1.0], ["utah", c._utah, 1.0]]:
				for hand in ["Right", "Left"]:
					if c._rich_state == "carry":
						var bone: int = Ep2SpatialFit.hand_bone(Ep2SpatialFit.skeleton_of(who[1].model), hand)
						worst = maxf(worst, ((taps[who[0]] as Ep2SpatialTap).world(bone) * c._palm_of(who[1], who[0], hand)).distance_to(c._grip(who[2], hand)))
			var at: Vector3 = c.get_crate().to_local(f.men["rich"].gun.to_global(Vector3(0, 0, -0.28)))
			into_crate += 1 if absf(at.x) < c._crate_half.x and at.z < c._crate_half.z - 0.03 and at.y > 0.0 and at.y < c._crate_half.y * 2.0 else 0
		if c.get_beat_name() == "DONE":
			break
	check("the crane waits until both guns are slung", not early)
	check("not a round after the last gate is clear", shots >= 0 and f.men["rich"].shots + f.men["utah"].shots == shots)
	check("they carry it with slung guns and all four palms on the bars", held_late == 0 and worst <= RiverCoverChamber.PALM_CONTACT and c.carry_frames > 60, "worst %.1f mm" % (worst * 1000.0))
	check("Rich's rifle stays out of the Shipment behind him", into_crate == 0, "%d frames" % into_crate)
	check("the Shipment is in and the run is over", c.get_beat_name() == "DONE")
	check("Lil Blunt says nothing over Rich and Utah on the dock", heard.filter(func(h: Array) -> bool: return h[0] == "DOCK" and (str(h[1]).begins_with("ep2_vo") or str(h[1]).begins_with("river_lb"))).is_empty(), str(heard))
	heard.clear()
	for i in 30 * 9:
		if is_instance_valid(AudioManager._voice_player):
			AudioManager._voice_player.stop()                 # a test runs faster than a take plays
		await _step()
	check("once they are done he is glad of it", c._says.heard.any(func(h: Array) -> bool: return h[0] == "received"), str(heard))
	var said: int = c._says.heard.size()
	c.react_near_miss(Vector3(0, 0, 0))
	c.react_to_hit("bullet", Vector3(0, 1, 240))
	for i in 60:
		await _step()
	check("no river cry of pain once the run is over, and none for a near miss", c._says.heard.size() == said)
