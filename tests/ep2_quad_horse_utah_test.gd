extends Node
## Inferno's quad and the street's horses never touch, whoever moves, and the ride goes on; Lil Blunt never walks into Utah.
##   godot --headless --path . res://tests/ep2_quad_horse_utah_test.tscn   -> EP2_QUAD_HORSE_UTAH: N checks, 0 FAIL
## Lines with "> " are the measured hull gaps and waits.
const TOWN := "res://src/episode2/chamber/gold_town.tscn"
const WOODS := "res://src/episode2/chamber/woods_quad.tscn"
const QUAD_HALF := Vector2(0.98, 1.84)        # the drawn quad, half its width and length
const HORSE_HALF := 1.18                      # the drawn horse, half its length
const HORSE_R := 0.30
const BODIES := 0.54                          # m between Lil Blunt's middle and Utah's
const RATES := [60.0, 15.0]
var n := 0
var bad := 0
var c: GoldTownChamber
var life: Ep2TownLife
var horse: Node3D
var think := 0                                # us, the longest frame of a ride


func check(label: String, ok: bool, detail: String = "") -> void:
	n += 1
	bad += 0 if ok else 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, "" if ok else detail])


func _ready() -> void:
	c = load(TOWN).instantiate()
	add_child(c)
	c.setup(0, [], 0)
	c.set_physics_process(false)
	c.set_process(false)
	await get_tree().process_frame
	c._people.people.clear()
	life = c._visuals.find_child("TownLife", true, false)
	life.set_process(false)
	horse = life._walker
	_lap("town up")
	_utah()
	_lap("Utah")
	_standing_horses()
	_lap("standing horses")
	_walking_horse()
	_horse_meets_quad()
	_lap("walking horse")
	c.free()
	await _woods()
	_lap("woods")
	print("> longest quad frame: %.1f ms" % (think / 1000.0))
	print("EP2_QUAD_HORSE_UTAH: %d checks, %d FAIL" % [n, bad])
	get_tree().quit(1 if bad else 0)


func _lap(what: String) -> void:
	print("> [%.0f s] %s" % [Time.get_ticks_msec() / 1000.0, what])


# --- the quad and the horses -------------------------------------------------------------------------------------------------

## Metres between the drawn quad and the drawn horse on the ground (0 or less = they touch).
func _gap(at: Vector3, yaw: float, h: Node3D = horse) -> float:
	var f := Vector2(sin(yaw), cos(yaw))
	var along := Vector2(cos(h.rotation.y), -sin(h.rotation.y)) * (HORSE_HALF - HORSE_R)
	var lies := Vector2(sin(h.rotation.y), cos(h.rotation.y)) * (1.9 - HORSE_R) if h.rotation.x > 1.0 else Vector2.ZERO
	var best := INF
	for k in 13 * (5 if lies != Vector2.ZERO else 1):
		var d: Vector2 = Vector2(h.position.x, h.position.z) + along * ((k % 13) / 6.0 - 1.0) + lies * ((k / 13) / 4.0) - Vector2(at.x, at.z)
		var q := Vector2(absf(d.dot(Vector2(f.y, -f.x))), absf(d.dot(f))) - QUAD_HALF
		best = minf(best, q.max(Vector2.ZERO).length() + minf(maxf(q.x, q.y), 0.0) - HORSE_R)
	return best


## One ride in or out. {gap, wait, done, where}: the least gap, the longest stand, whether it got to its end (or parked and let him off).
func _ride(out: bool, rate: float, walks: bool, most: float = 75.0) -> Dictionary:
	var dt: float = 1.0 / rate
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Saloon", GoldTownChamber.BAR_SPOT)
	if out:
		c._bull_task = ""
		c._quad.visible = false
		c._ensure_quad_parked()
		c._ride_off()
	else:
		c._quad_comes_back()
		c._quad._s = 246.0                       # on the flat before the turn into town
		c._quad.step(0.0001)
	var r := {"gap": INF, "wait": 0.0, "done": false, "where": Vector3.ZERO, "t": 0.0}
	var stand: float = 0.0
	var was: Vector3 = c._quad.position
	while float(r.t) < most:
		r.t = float(r.t) + dt
		if walks:
			life._process(dt)
		var began: int = Time.get_ticks_usec()
		if out:
			c._tick_ride_off(dt)
		else:
			c._quad_step_minding(dt)
		think = maxi(think, Time.get_ticks_usec() - began)
		var g: float = _gap(c._quad.position, c._quad.yaw)
		if g < float(r.gap):
			r.gap = g
			r.where = c._quad.position
		stand = stand + dt if c._quad.position.distance_to(was) < 0.0005 else 0.0
		r.wait = maxf(r.wait, stand)
		was = c._quad.position
		if c._quad.is_parked or (out and c._quad.position.z > 1488.0):
			r.done = true
			break
	return r


func _standing_horses() -> void:
	print("-- a horse standing in the quad's road")
	var spots := {"square across the lane": [Vector3(9.0, 0, 1472.0), 0.0], "tail to him": [Vector3(9.0, 0, 1472.0), 2.28], "beside the lane": [Vector3(9.4, 0, 1469.6), 2.28],
		"in the turn by the Reserve": [Vector3(15.4, 0, 1479.0), 0.6], "in the turn to the street": [Vector3(2.0, 0, 1465.0), 1.2], "in the tight turn to Rich's": [Vector3(-0.6, 0, 1452.6), 0.3]}
	var park: Vector3 = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.QUAD_PARK_LOCAL)
	for rate in RATES:
		for k in spots:
			horse.position = spots[k][0]
			horse.rotation.y = spots[k][1]
			for out in [false, true]:
				var r: Dictionary = _ride(out, rate, false)
				print("> %s, %s, %d fps: gap %.2f m, longest wait %.1f s, ride %.1f s" % [k, "out" if out else "in", rate, r.gap, r.wait, r.t])
				check("%s, riding %s at %d fps: never touched, and the ride goes on" % [k, "out" if out else "in", rate],
					float(r.gap) > 0.15 and bool(r.done) and float(r.wait) < 6.0 and (out or c._quad.position.distance_to(park) < 0.3), str(r))
	# anywhere on the roaming horse's own walk, alive and standing or shot dead there
	var met := [0, 0.0, INF]
	var faults: Array = []
	for dead in [false, true]:
		if dead:
			life._dead_horses[horse.get_instance_id()] = true
			horse.rotation.x = Ep2TownLife.DEAD_ROLL
		for m in range(8, 19, 2):
			for turned in [-PI * 0.5, PI * 0.5]:
				horse.position = Ep2TownLife.WALK_FROM + Vector3(0.0, 0.0, minf(m, 18.5))
				horse.rotation.y = turned
				for out in [false, true]:
					var r: Dictionary = _ride(out, 20.0, false)
					met = [int(met[0]) + (1 if float(r.wait) > 1.0 else 0), maxf(met[1], r.wait), minf(met[2], r.gap)]
					if float(r.gap) < 0.15 or not r.done or float(r.wait) > 8.0 or (not out and c._quad.position.distance_to(park) > 0.3):
						faults.append([dead, m, turned, out, r])
	life._dead_horses.clear()
	horse.rotation.x = 0.0
	print("> stopped anywhere on its walk, alive or dead: he waited %d times, longest %.1f s, gap %.2f m" % met)
	check("wherever it stops or falls on its walk: never touched, and he gets to Rich's and away again", faults.is_empty() and int(met[0]) > 0, str(faults.slice(0, 3)))
	# put down anywhere else on the road
	var touched: Array = []
	var road: Array = GoldTownChamber.QUAD_RETURN.slice(8) + [park]
	for i in road.size() - 1:
		var a: Vector3 = road[i]
		for k in range(0, int(a.distance_to(road[i + 1])), 6):
			horse.position = a.move_toward(road[i + 1], k)
			horse.rotation.y = 0.9 * (k / 6)
			if horse.position.distance_to(park) < 5.0 or horse.position.z > 1489.0:      # under the quad as the ride starts
				continue
			for out in [false, true]:
				var r: Dictionary = _ride(out, 20.0, false, 25.0)
				if float(r.gap) <= 0.1: touched.append([horse.position, out, r.gap])
	check("a horse put anywhere on his road in town is never touched", touched.is_empty(), str(touched.slice(0, 4)))


func _walking_horse() -> void:
	print("-- the roaming horse on its own walk")
	for rate in RATES:
		for out in [false, true]:
			var least := INF
			var longest := 0.0
			var all_done := true
			for phase in 6:
				horse.position = Ep2TownLife.WALK_FROM + Vector3(0, 0, 6.0 * (phase % 3) + 3.0)
				life._walker_dir = 1.0 if phase < 3 else -1.0
				horse.rotation.y = -PI * 0.5 * life._walker_dir
				var r: Dictionary = _ride(out, rate, true)
				least = minf(least, r.gap)
				longest = maxf(longest, r.wait)
				all_done = all_done and bool(r.done)
			print("> walking horse, riding %s at %d fps: gap %.2f m, longest wait %.1f s" % ["out" if out else "in", rate, least, longest])
			check("riding %s past the walking horse at %d fps: never touched, never held up" % ["out" if out else "in", rate], least > 0.15 and all_done and longest < 12.0,
				"gap %.2f, wait %.1f, done %s" % [least, longest, all_done])


func _horse_meets_quad() -> void:
	print("-- the horse walks up to a quad that stands across its way, and the road once the quad is gone")
	c._quad_comes_back()
	c._quad.park_here()
	c._quad.position = Vector3(8.0, 0.0, 1463.0)
	c._quad.yaw = 0.8
	for rate in RATES:
		horse.position = Ep2TownLife.WALK_FROM
		life._walker_dir = 1.0
		horse.rotation.y = -PI * 0.5
		var least := INF
		var walked := 0.0
		for i in int(60 * rate):
			var was: Vector3 = horse.position
			life._process(1.0 / rate)
			walked += horse.position.distance_to(was)
			least = minf(least, _gap(c._quad.position, c._quad.yaw))
		check("it stops for the quad and turns back at %d fps" % rate, least > 0.15 and walked > 20.0, "gap %.2f m, walked %.1f m" % [least, walked])
	_ride(true, 20.0, false)
	for i in 3000:
		if c._bull_task == "riding_off": c._tick_ride_off(0.05)
	var far := 0.0
	horse.position = Ep2TownLife.WALK_FROM
	for i in 1000:
		life._process(1.0 / 30.0)
		far = maxf(far, horse.position.z)
	check("with the quad gone nothing is left standing in the horse's way", not c._quad.visible and far > Ep2TownLife.WALK_TO.z - 0.1, str(far))
	var park := Vector3(-12.2, 0.0, 1461.8)
	c._player_pos = park
	check("...nor in Lil Blunt's where it was parked", c._collide(park).distance_to(park) < 0.05)


func _woods() -> void:
	print("-- he rides off after the drop-off")
	var w: WoodsQuadChamber = load(WOODS).instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.set_physics_process(false)
	w.set_process(false)
	w.debug_invulnerable = true
	await get_tree().process_frame
	w._beat = w.Beat.RIDE
	w._begin_ride()
	w._advance_to(w.Beat.DROPOFF)
	var street: Ep2TownLife = w._visuals.find_child("TownLife", true, false)
	street.set_process(false)
	var drop := Vector3(0.0, 0.0, 1424.0)
	w._player_pos = Vector3(-3.0, 0.0, 1424.0)
	for rate in RATES:
		for walks in [true, false]:
			var least := INF
			var gone := true
			for phase in (6 if walks else 2):
				street._walker.position = Vector3(8.0, 0.0, 1455.0 + 3.0 * phase) if walks else [Vector3(1.4, 0, 1458.0), Vector3(9.0, 0, 1472.0)][phase]
				street._walker_dir = 1.0
				street._walker.rotation.y = -PI * 0.5
				w._quad.position = drop
				w._quad.visible = true
				w._quad_yaw = 0.0
				w._bull_ride_off()
				var t := 0.0
				while t < 60.0 and w._quad.position.z < 1488.0 and w._quad.visible:
					t += 1.0 / rate
					if walks:
						street._process(1.0 / rate)
					w._tick_dropoff(1.0 / rate)
					least = minf(least, _gap(w._quad.position, w._quad_yaw, street._walker))
				gone = gone and t < 60.0
			print("> drop-off, %s horse, %d fps: gap %.2f m" % ["walking" if walks else "standing", rate, least])
			check("leaving the drop-off past a %s horse at %d fps: never touched, and he gets away" % ["walking" if walks else "standing", rate], least > 0.15 and gone,
				"gap %.2f, away %s" % [least, gone])
	w.free()


# --- Lil Blunt and Utah ------------------------------------------------------------------------------------------------------

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Utah at `spot`, Lil Blunt on the same floor as him.
func _stand_utah(spot: String) -> Vector3:
	c._utah.place(c._utah_brain.world(spot))
	var y: float = c._utah.floor_y()
	c._upstairs.level = 1 if y > 1.9 else 0
	c._ground_y = y
	return c._utah.position


func _utah() -> void:
	print("-- Lil Blunt and Utah")
	var u: Ep2TownFolk = c._utah
	c._elapsed = 1000.0
	for place in [["gallery_rack", "upstairs"], ["porch", "on the porch"], ["lane", "in the lane"]]:
		for rate in RATES + [4.0]:
			var least := INF
			var stuck := 0
			for run in [false, true]:
				for k in range(1 if run else 0, 16, 2):
					var at: Vector3 = _stand_utah(place[0])
					var way := Vector3(sin(TAU * k / 16.0), 0.0, cos(TAU * k / 16.0))
					c._player_pos = at - way * 1.5
					c._player_pos = c._collide(c._player_pos)
					if _flat(c._player_pos, at) < 0.9:
						continue                                  # a wall or a rail there
					var back: bool = k % 4 < 2
					c._look_yaw = atan2(way.x, way.z) + (PI if back else 0.0) + 0.12
					c._move_input = Vector2(0.0, -1.0 if back else 1.0)
					c._run_input = run
					var t := 0.0
					while t < 1.0:
						t += 1.0 / rate
						c._move_player(1.0 / rate)
						least = minf(least, _flat(c._player_pos, at))
					# turned round, he walks off again
					var from: Vector3 = c._player_pos
					c._look_yaw = atan2(from.x - at.x, from.z - at.z)
					c._move_input = Vector2(0.0, 1.0)
					for i in int(ceilf(rate * 0.5)):
						c._move_player(1.0 / rate)
					if _flat(c._player_pos, from) < 0.3 and _flat(from, at) < 0.7:
						stuck += 1
			print("> Utah %s at %d fps: nearest %.2f m" % [place[1], rate, least])
			check("walking, sprinting and backing into Utah %s at %d fps, he never goes into him" % [place[1], rate], least >= BODIES and least < 1.2, "%.2f m" % least)
			check("...and he always walks away again", stuck == 0, "%d stuck" % stuck)
	# brushing past: he slides round and comes out the other side
	var mid: Vector3 = _stand_utah("lane")
	c._player_pos = mid + Vector3(0.25, 0.0, -2.0)
	c._look_yaw = 0.0
	c._move_input = Vector2(0.0, 1.0)
	c._run_input = false
	for i in 120:
		c._move_player(1.0 / 60.0)
	check("brushing his shoulder Lil Blunt slides past him", c._player_pos.z > mid.z + 1.0, str(c._player_pos - mid))
	# another floor, a hidden Utah: nothing there
	_stand_utah("gallery_rack")
	var under: Vector3 = Vector3(u.position.x, 0.0, u.position.z)
	c._upstairs.level = 0
	c._ground_y = 0.0
	var a: Vector3 = c._collide(under)
	u.visible = false
	check("under the gallery Utah is not in his way", a.is_equal_approx(c._collide(under)))
	_stand_utah("lane")
	c._player_pos = mid
	check("nor is he once he is gone", c._collide(mid).distance_to(mid) < 0.01)
	u.visible = true
	# Utah on his way out to the Gatling and back to his bench, Lil Blunt running at him all the while
	for rate in RATES:
		for legs in [["front_mid", "gatling_look"], ["gatling_look", "gallery_rack"]]:
			_stand_utah(legs[0])
			c._utah_brain.spot = legs[0]
			c._utah_brain.direct(legs[1], "Idle")
			c._player_pos = u.position + Vector3(1.2, 0.0, 0.0)
			var least := INF
			var t := 0.0
			while t < 90.0 and c._utah_brain.state != "work":
				t += 1.0 / rate
				c._upstairs.level = 1 if u.floor_y() > 1.9 else 0
				c._ground_y = u.floor_y()
				c._player_pos.y = c._ground_y
				c._utah_brain.step(1.0 / rate, c._player_pos)
				least = minf(least, _flat(c._player_pos, u.position))
				c._look_yaw = atan2(u.position.x - c._player_pos.x, u.position.z - c._player_pos.z) + 0.5 * sin(t)
				c._move_input = Vector2(0.0, 1.0 if fmod(t, 6.0) < 3.0 else 0.0)
				c._run_input = fmod(t, 2.0) < 1.0
				c._move_player(1.0 / rate)
				c._give_way(1.0 / rate)
				least = minf(least, _flat(c._player_pos, u.position))
			print("> Utah walking %s -> %s at %d fps: nearest %.2f m, %.1f s" % [legs[0], legs[1], rate, least, t])
			check("Utah walking %s -> %s at %d fps: neither goes into the other, and he gets there" % [legs[0], legs[1], rate], least >= BODIES - 0.02 and t < 90.0, "%.2f m, %.1f s" % [least, t])
	c._utah_brain.release()
