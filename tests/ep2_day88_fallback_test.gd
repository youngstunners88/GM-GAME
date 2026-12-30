extends Node
## The day-88 run, lost and fought:
##  - the Shipment taken in gate N puts Lil Blunt back at barrack N-1 (the first stays the first) with that barrack's rounds and purse, the
##    crate abreast of him or past him, never behind him; a fall of his own still replays the gate he is in;
##  - the rafts' men are never a standing row: every gate brings men flat on their bellies with Sharps, gunmen who go from their feet to
##    one knee and duck between shots, long guns kept on him; they all fire, barrels on him; the body a bullet has to find follows the pose;
##  - some of the men on the ridge top lie on their bellies too, and one shot there slumps where he lies.
## Run: godot --headless --path . res://tests/ep2_day88_fallback_test.tscn -> "EP2_DAY88_FALLBACK: N checks, 0 FAIL"
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")
const DT := 1.0 / 30.0

var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _room() -> RiverCoverChamber:
	var st := Ep2ArmoryState.post_hideout()
	Ep2Playtest.grant(st, Ep2Playtest.RIDGE)
	var c: RiverCoverChamber = RIVER.instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(st)
	c.setup(0, [], 0)
	return c


func _open(c: RiverCoverChamber, g: int) -> void:
	c._beat = RiverCoverChamber.Beat.RUN
	c._player_pos = RiverCoverChamber.OVERLOOKS[g]
	c._ground_y = c._player_pos.y
	c._crate_s = c._gate_start_s(g)
	c._begin_gate(g)


func _ready() -> void:
	print("EP2_DAY88_FALLBACK")
	await _previous_barrack()
	await _raft_men()
	await _ridge_men()
	print("EP2_DAY88_FALLBACK: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(1 if failures > 0 else 0)


func _previous_barrack() -> void:
	var c: RiverCoverChamber = _room()
	await get_tree().process_frame
	c.debug_no_ranged = true
	var rounds: Dictionary = {}
	var purse: Dictionary = {}
	for g in 3:
		_open(c, g)
		rounds[g] = c.armory.active_gun().rounds + c.armory.active_gun().reserve
		purse[g] = GameManager.purse_btc_balance()
		c.armory.active_gun().reserve -= 7
		GameManager.purse_add_btc(0.5)
	for want in [1, 0, 0]:
		var from: int = c.get_gate() if c.has_method("get_gate") else c._gate
		c._health = 1
		c._crate_board = RiverCoverChamber.BOARD_TIME + 1.0
		c._tick_run(DT)
		var at: Vector3 = RiverCoverChamber.OVERLOOKS[want]
		check("lost in gate %d: he is back at barrack %d" % [from + 1, want + 1], c._gate == want and c._player_pos.distance_to(at) < 0.5,
			"gate %d, %.0f m from it" % [c._gate + 1, c._player_pos.distance_to(at)])
		var crate_z: float = c.river_point(c._crate_s).z
		check("...the Shipment lies abreast of him or downriver, never behind him", crate_z >= c._player_pos.z - 0.5, "crate z %.0f, he z %.0f" % [crate_z, c._player_pos.z])
		check("...with three hearts, that barrack's rounds and that barrack's purse", c._health == 3
			and c.armory.active_gun().rounds + c.armory.active_gun().reserve == int(rounds[want]) and absf(GameManager.purse_btc_balance() - float(purse[want])) < 0.001,
			"%d hearts, %d rounds of %d, %.2f of %.2f BTC" % [c._health, c.armory.active_gun().rounds + c.armory.active_gun().reserve, rounds[want], GameManager.purse_btc_balance(), purse[want]])
	check("...and the gates after it are ahead of him again", not c._ridge_scrapes[0] and not c._ridge_scrapes[1])
	_open(c, 1)
	c._gate_cleared = false
	c._downed()
	check("shot down himself, he still replays the gate he is in", c._gate == 1 and c._player_pos.distance_to(RiverCoverChamber.OVERLOOKS[1]) < 0.5)
	c.free()


func _raft_men() -> void:
	for g in 3:
		var c: RiverCoverChamber = _room()
		await get_tree().process_frame
		_open(c, g)
		for w in c.get_watchers() + c.get_wood_men():
			c.damage_watcher(w)
		var men: Array = c.get_raiders()
		var prone: int = men.filter(func(m: Dictionary) -> bool: return str(m["stance"]) == "Prone").size()
		check("gate %d: a man lies on his belly on the rafts" % (g + 1), prone >= 1, "%d of %d" % [prone, men.size()])
		var idle: Dictionary = {}
		var stances: Dictionary = {}
		var worst: float = 0.0
		var near: int = 0
		for k in 30 * 30:
			c._health = 3
			c._crate_board = 0.0
			c.step(DT)
			for i in men.size():
				var m: Dictionary = men[i]
				var folk: Ep2TownFolk = m["folk"]
				var ap: AnimationPlayer = folk.anim_player()
				if ap != null: ap.advance(DT)
				var clip: String = str(ap.current_animation) if ap != null else str(folk.pose_name)
				if folk.global_position.distance_to(c._player_pos) < RiverCoverChamber.MAN_RANGE:
					near += 1
					if clip.to_lower() == "idle": idle[i] = int(idle.get(i, 0)) + 1
				if str(m["state"]) == "tell":
					stances["%s/%s" % [m["gun"], m["stance"]]] = true
				if str(m["gun"]) == "sniper" and str(m["state"]) == "tell" and float(m["tell"]) > 0.6:
					var gun: Node3D = m["held"]
					var hold: BoneAttachment3D = gun.get_parent()
					var skel: Skeleton3D = hold.get_parent()
					var held: Transform3D = skel.global_transform * skel.get_bone_global_pose(skel.find_bone(hold.bone_name)) * gun.transform
					var to: Vector3 = (c._player_pos + Vector3(0, c.eye_height - 0.35, 0) - held.origin).normalized()
					worst = maxf(worst, rad_to_deg(held.basis.z.normalized().angle_to(to)))
		var fired: int = men.filter(func(m: Dictionary) -> bool: return int(m.get("shots", 0)) > 0).size()
		check("...every raft man fires at the ridge within 30 s", fired == men.size(), "%d of %d" % [fired, men.size()])
		check("...none stands idle in range", idle.is_empty() and near > 0, str(idle))
		check("...the snipers' barrels are on him", worst > 0.0 and worst < 10.0, "%.1f degrees" % worst)
		check("...they shoot from their feet, their knees and their bellies", stances.size() >= 3, str(stances.keys()))
		c.free()
	# a bullet finds the pose, not the standing man
	var c: RiverCoverChamber = _room()
	await get_tree().process_frame
	_open(c, 0)
	var low: Dictionary = c.get_raiders().filter(func(m: Dictionary) -> bool: return str(m["stance"]) == "Prone")[0]
	for m in c.get_raiders():
		if m != low: c.damage_raider(m)
	var at: Vector3 = (low["folk"] as Node3D).global_position
	var side: Vector3 = Vector3(0, 0, 1)
	check("a shot over him where a standing man's chest would be misses", c._raider_on_ray(at + side * 20.0 + Vector3(0, 1.3, 0), -side).is_empty())
	check("...one into him as he lies hits", not c._raider_on_ray(at + side * 20.0 + Vector3(0, 0.25, 0), -side).is_empty())
	c.damage_raider(low)
	for i in 90: c.step(DT)
	check("...and he slides off into the river", c.raider_overboard(low))
	c.free()


func _ridge_men() -> void:
	var c: RiverCoverChamber = _room()
	await get_tree().process_frame
	var prone: Array = c.get_watchers().filter(func(w: Dictionary) -> bool: return w.has("held"))
	check("some of the ridge-top men lie on their bellies", prone.size() == RiverCoverChamber.PRONE_POSTS.size(), "%d of %d" % [prone.size(), c.get_watchers().size()])
	if not prone.is_empty():
		var w: Dictionary = prone[0]
		var folk: Ep2TownFolk = w["folk"]
		check("...their boots, hips and head within 60 cm of the ground", _top(folk) < 0.60, "%.2f m" % _top(folk))
		c.damage_watcher(w)
		for i in 60:
			c._step_watchers(DT)
			folk.anim_player().advance(DT)
		check("shot, he lies where he was with his rifle beside him", folk.dead and _top(folk) < 0.50 and c._drops_root.get_node_or_null("Drop_ridge_%s" % str(w["id"]).get_slice(":", 1)) != null, "%.2f m" % _top(folk))
	c.free()


## The highest of his bones over his own ground.
func _top(folk: Ep2TownFolk) -> float:
	var skel: Skeleton3D = folk.model.find_children("*", "Skeleton3D", true, false)[0]
	folk.anim_player().advance(0.5)
	var top: float = 0.0
	for b in skel.get_bone_count():
		top = maxf(top, (skel.global_transform * skel.get_bone_global_pose(b)).origin.y - folk.global_position.y)
	return top
