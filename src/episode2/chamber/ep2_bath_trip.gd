class_name Ep2BathTrip
extends RefCounted
## Daisy freshens up after the night: out of the parlour, down the Grand Hotel's stair, over the street to the bathhouse, a wash at the
## basin, and back upstairs. She walks every metre of it and waits for whoever stands in her way. Points are in the hotel's own frame.

enum Leg { NONE, SAYS, OUT, WASH, BACK }

const PACE := 0.98
const SAYS_MOST := 14.0                     # s: she leaves even if a voice never reports its end
const WASH_S := 13.0
const CLEAR := 0.8
const LINE := "hotel_daisy_wash"
const F := Ep2GrandHotel.FLOOR_UP

var leg: int = Leg.NONE
var girl: Dictionary = {}
var washed: int = 0
var _h: Ep2GrandHotel = null
var _way: Array = []
var _t: float = 0.0
var _path_of: Callable
var _pace_was: float = 0.0


func busy() -> bool:
	return leg != Leg.NONE


## `street`: (Vector2 from, Vector2 to) -> points round what stands in the street.
func start(hotel: Ep2GrandHotel, who: Dictionary, street: Callable) -> bool:
	if busy() or who.is_empty() or not Ep2ShopFit.ready():
		return false
	_h = hotel
	girl = who
	_path_of = street
	leg = Leg.SAYS
	_t = 0.0
	_h._girl_says(str(girl.name), LINE, "Talk")
	return true


## From Room 1 to the basin.
func route() -> Array:
	var sx: float = (Ep2GrandHotel.STAIR_X.x + Ep2GrandHotel.STAIR_X.y) * 0.5
	var way: Array = [Vector3(-1.95, F, -6.75), Vector3(-1.9, F, -5.5), Vector3(0.4, F, -5.35), Vector3(sx - 0.2, F, -5.3), Vector3(sx, F, Ep2GrandHotel.STAIR_Z.x - 0.12)]
	way.append_array([Vector3(sx, 0.0, Ep2GrandHotel.STAIR_Z.y + 0.1), Vector3(sx - 0.4, 0.0, -0.75), Vector3(0.25, 0.0, -0.85), Vector3(0.0, 0.0, -0.35),
		Vector3(0.0, Ep2GoldTown.PORCH_Y, 0.25), Vector3(0.0, Ep2GoldTown.PORCH_Y, Ep2GoldTown.PORCH_DEPTH - 0.1), Vector3(0.0, 0.0, Ep2GoldTown.PORCH_DEPTH + 0.8)])
	var a: Vector3 = _h.world_of(way[-1])
	var b: Vector3 = Ep2ShopFit.world("Bldg_B", Vector3(0.0, 0.0, Ep2GoldTown.PORCH_DEPTH + 0.8))
	if _path_of.is_valid():
		for q in _path_of.call(Vector2(a.x, a.z), Vector2(b.x, b.z)):
			way.append(_h.local_of(Vector3(q.x, 0.0, q.y)))
	for p in [Vector3(0.0, 0.0, Ep2GoldTown.PORCH_DEPTH + 0.8), Vector3(0.0, Ep2GoldTown.PORCH_Y, Ep2GoldTown.PORCH_DEPTH - 0.1), Vector3(0.0, Ep2GoldTown.PORCH_Y, 0.25),
			Vector3(0.0, Ep2ShopFit.FLOOR, -0.4), Vector3(-0.9, Ep2ShopFit.FLOOR, -1.5), Vector3(-2.3, Ep2ShopFit.FLOOR, -3.1), Ep2ShopFit.WASH_AT]:
		way.append(_h.local_of(Ep2ShopFit.world("Bldg_B", p)))
	return way


func step(delta: float, him: Vector3) -> void:
	if not busy():
		return
	var f: Ep2TownFolk = girl.folk
	_t += delta
	match leg:
		Leg.SAYS:
			if _t > 1.0 and _h.quiet() or _t > SAYS_MOST:
				_pace_was = f.ease_m
				f.ease_m = 0.25
				_way = route()
				leg = Leg.OUT
		Leg.OUT:
			if _advance(f, him):
				leg = Leg.WASH
				_t = 0.0
				washed += 1
				Ep2SeatPose.install_wash(f)
		Leg.WASH:
			f.face_yaw(_yaw_of(Ep2ShopFit.WASH_YAW))
			f.hold_clip("WashFace" if _t > 0.8 and _t < WASH_S - 0.6 and f.anim_player().has_animation("WashFace") else "Idle")
			if _t >= WASH_S:
				_way = route()
				_way.reverse()
				_way.append(girl.spots[0])
				leg = Leg.BACK
		Leg.BACK:
			if _advance(f, him):
				f.ease_m = _pace_was
				girl.at = 0
				leg = Leg.NONE


func _yaw_of(in_bath: float) -> float:
	var d: Vector3 = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_B")).basis * Vector3(sin(in_bath), 0.0, cos(in_bath))
	d = _h._inv.basis * d
	return atan2(d.x, d.z)


func _advance(f: Ep2TownFolk, him: Vector3) -> bool:
	while not _way.is_empty() and Vector2(_way[0].x - f.position.x, _way[0].z - f.position.z).length() < (0.16 if _way.size() > 1 else 0.08):
		_way.pop_front()
	if _way.is_empty():
		return not f.is_walking()
	var to := Vector3(him.x - f.position.x, 0.0, him.z - f.position.z)
	if absf(him.y - f.position.y) < 1.2 and to.length() < CLEAR and to.normalized().dot(f.transform.basis.z) > 0.35:
		f.stop()
		return false
	if not f.is_walking():
		f.walk_path(_way, PACE)
	return false
