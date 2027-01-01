class_name Ep2BathTrip
extends RefCounted
## Women of the Grand Hotel freshening up: out of their room, down the stair, over the street to the bathhouse, a wash at a basin each, and
## back. One party is on the road at a time, in single file; they walk every metre and wait for whoever stands in the way. Points are in
## the hotel's own frame.

enum Leg { NONE, SAYS, OUT, WASH, BACK }

const PACE := 0.98
const SAYS_MOST := 14.0                     # s: they leave even if a voice never reports its end
const WASH_S := 13.0
const CLEAR := 0.8
const FILE_CLEAR := 1.0                     # m she keeps behind the one walking ahead of her
const GAP := 1.3                            # m the one ahead has gone before the next sets off
const LINE := "hotel_daisy_wash"
const F := Ep2GrandHotel.FLOOR_UP

var washed: int = 0
## The leader of the party on the road: her leg and her row.
var leg: int:
	get: return Leg.NONE if walkers.is_empty() else int(walkers[0].leg)
var girl: Dictionary:
	get: return {} if walkers.is_empty() else walkers[0]
## The party on the road, leader first: {folk, own_out, own_back, pace, line, ready, arrived, spot, leg, t, way, sent, ease}
var walkers: Array = []
var _parties: Array = []                    # waiting for the road
var _h: Ep2GrandHotel = null
var _path_of: Callable
var _t: float = 0.0
var _gone: bool = false                     # the party has set off


func busy() -> bool:
	return not walkers.is_empty() or not _parties.is_empty()


## `members`: [{folk, own_out: points from where she is to the stair head, own_back: points from the stair head home, pace,
## line: a line id she says before they go or "", ready: Callable -> bool, arrived: Callable, washed: Callable}], leader first.
## `street`: (Vector2 from, Vector2 to) -> points round what stands in the street.
func send(hotel: Ep2GrandHotel, members: Array, street: Callable) -> bool:
	if members.is_empty() or not Ep2ShopFit.ready():
		return false
	_h = hotel
	_path_of = street
	_parties.append(members)
	return true


func member(folk: Ep2TownFolk) -> Dictionary:
	for w in walkers:
		if w.folk == folk:
			return w
	for party in _parties:
		for w in party:
			if w.folk == folk:
				return w
	return {}


func has(folk: Ep2TownFolk) -> bool:
	return not member(folk).is_empty()


func leg_of(folk: Ep2TownFolk) -> int:
	var w: Dictionary = member(folk)
	return Leg.NONE if w.is_empty() else int(w.get("leg", Leg.SAYS))


func _call_in() -> void:
	walkers = _parties.pop_front()
	_t = 0.0
	_gone = false
	for i in walkers.size():
		var w: Dictionary = walkers[i]
		w.leg = Leg.SAYS
		w.spot = walkers.size() - 1 - i                  # the leader takes the basin furthest in, so nobody passes behind a washer
		w.sent = false
		w.t = 0.0
		if str(w.line) != "":
			_h._girl_says(str(w.name), str(w.line), "Talk")


## From the stair head to the basin numbered `spot`.
func route(spot: int) -> Array:
	var sx: float = (Ep2GrandHotel.STAIR_X.x + Ep2GrandHotel.STAIR_X.y) * 0.5
	var way: Array = [Vector3(sx - 0.2, F, -5.3), Vector3(sx, F, Ep2GrandHotel.STAIR_Z.x - 0.12)]
	way.append_array([Vector3(sx, 0.0, Ep2GrandHotel.STAIR_Z.y + 0.1), Vector3(sx - 0.4, 0.0, -0.75), Vector3(0.25, 0.0, -0.85), Vector3(0.0, 0.0, -0.35),
		Vector3(0.0, Ep2GoldTown.PORCH_Y, 0.25), Vector3(0.0, Ep2GoldTown.PORCH_Y, Ep2GoldTown.PORCH_DEPTH - 0.1), Vector3(0.0, 0.0, Ep2GoldTown.PORCH_DEPTH + 0.8)])
	var a: Vector3 = _h.world_of(way[-1])
	var b: Vector3 = Ep2ShopFit.world("Bldg_B", Vector3(0.0, 0.0, Ep2GoldTown.PORCH_DEPTH + 0.8))
	if _path_of.is_valid():
		for q in _path_of.call(Vector2(a.x, a.z), Vector2(b.x, b.z)):
			way.append(_h.local_of(Vector3(q.x, 0.0, q.y)))
	var inside: Array = [Vector3(0.0, 0.0, Ep2GoldTown.PORCH_DEPTH + 0.8), Vector3(0.0, Ep2GoldTown.PORCH_Y, Ep2GoldTown.PORCH_DEPTH - 0.1),
		Vector3(0.0, Ep2GoldTown.PORCH_Y, 0.25), Vector3(0.0, Ep2ShopFit.FLOOR, -0.4), Vector3(-0.9, Ep2ShopFit.FLOOR, -1.5), Vector3(-2.2, Ep2ShopFit.FLOOR, -3.1)]
	if spot > 0:
		inside.append(Vector3(-2.2, Ep2ShopFit.FLOOR, Ep2ShopFit.WASH_SPOTS[spot].z + 0.2))
	inside.append(Ep2ShopFit.WASH_SPOTS[spot])
	for p in inside:
		way.append(_h.local_of(Ep2ShopFit.world("Bldg_B", p)))
	return way


func step(delta: float, him: Vector3) -> void:
	if walkers.is_empty():
		if _parties.is_empty():
			return
		_call_in()
	_t += delta
	if not _gone:
		var all_ready: bool = walkers.all(func(w): return not (w.ready as Callable).is_valid() or bool((w.ready as Callable).call()))
		if not all_ready or not (_t > 1.0 and _h.quiet() or _t > SAYS_MOST):
			return
		_gone = true
	for i in walkers.size():
		_step_one(i, delta, him)
	if walkers.all(func(w): return w.leg == Leg.NONE):
		walkers = []


func _step_one(i: int, delta: float, him: Vector3) -> void:
	var w: Dictionary = walkers[i]
	var f: Ep2TownFolk = w.folk
	match int(w.leg):
		Leg.SAYS:
			if i == 0 or _clear_of(walkers[i - 1], f, walkers[i - 1].leg != Leg.SAYS):
				w.ease = f.ease_m
				f.ease_m = 0.25
				w.way = (w.own_out as Array) + route(int(w.spot))
				w.leg = Leg.OUT
		Leg.OUT:
			if _advance(w, him, walkers.slice(0, i)):
				w.leg = Leg.WASH
				w.t = 0.0
				washed += 1
				Ep2SeatPose.install_wash(f)
		Leg.WASH:
			w.t = float(w.t) + delta
			f.face_yaw(_yaw_of(Ep2ShopFit.WASH_YAW))
			var washing: bool = float(w.t) > 0.8 and float(w.t) < WASH_S - 0.6 and f.anim_player().has_animation("WashFace")
			f.hold_clip("WashFace" if washing else "Idle")
			if float(w.t) >= WASH_S and not bool(w.sent):
				w.sent = true
				if (w.washed as Callable).is_valid():
					(w.washed as Callable).call()
			# home when every one of them has washed, the one nearest the door first
			if walkers.all(func(o): return bool(o.sent)) and (i == walkers.size() - 1 or _clear_of(walkers[i + 1], f, walkers[i + 1].leg == Leg.BACK)):
				var back: Array = route(int(w.spot))
				back.reverse()
				w.way = back + (w.own_back as Array)
				w.leg = Leg.BACK
		Leg.BACK:
			if _advance(w, him, walkers.slice(i + 1)):
				f.ease_m = float(w.ease)
				w.leg = Leg.NONE
				if (w.arrived as Callable).is_valid():
					(w.arrived as Callable).call()


## The one to go first has set off on this leg (`left`) and is GAP away, or is done altogether.
func _clear_of(ahead: Dictionary, f: Ep2TownFolk, left: bool) -> bool:
	return ahead.leg == Leg.NONE or left and (ahead.folk as Ep2TownFolk).position.distance_to(f.position) > GAP


func _yaw_of(in_bath: float) -> float:
	var d: Vector3 = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_B")).basis * Vector3(sin(in_bath), 0.0, cos(in_bath))
	d = _h._inv.basis * d
	return atan2(d.x, d.z)


## Along her way; stands while Lil Blunt, or one walking ahead of her, is close in front. True at the last point.
func _advance(w: Dictionary, him: Vector3, ahead_of_her: Array) -> bool:
	var f: Ep2TownFolk = w.folk
	var way: Array = w.way
	while not way.is_empty() and Vector2(way[0].x - f.position.x, way[0].z - f.position.z).length() < (0.16 if way.size() > 1 else 0.08):
		way.pop_front()
	if way.is_empty():
		return not f.is_walking()
	var near: Array = [[him, CLEAR]]
	for o in ahead_of_her:
		if o.leg == Leg.OUT or o.leg == Leg.BACK:
			near.append([(o.folk as Ep2TownFolk).position, FILE_CLEAR])
	for row in near:
		var p: Vector3 = row[0]
		var to := Vector3(p.x - f.position.x, 0.0, p.z - f.position.z)
		if absf(p.y - f.position.y) < 1.2 and to.length() < float(row[1]) and to.normalized().dot(f.transform.basis.z) > 0.35:
			f.stop()
			return false
	if not f.is_walking():
		f.walk_path(way, float(w.pace))
	return false
