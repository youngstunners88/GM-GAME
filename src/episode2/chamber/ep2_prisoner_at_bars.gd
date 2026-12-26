class_name Ep2PrisonerAtBars
extends RefCounted
## The prisoner while Lil Blunt and the Sheriff talk to him: he shuffles up to his cell door, takes hold of two of its bars and turns
## to whoever is speaking. Left alone, he goes back to his place.

const DOOR_X := -1.85                           # his cell door's middle and the plane of its bars (jail-local, build_jailhouse.py)
const BARS_Z := -4.88
const STAND_BACK := 0.44                        # from the bars to where he stands
const GRIP_X := 0.21                            # the bars he holds, either side of the middle
const GRIP_Y := 1.24
const PACE := 0.75
const BODY_TURN := deg_to_rad(20.0)
const LEFT_ALONE := 9.0                         # m: Lil Blunt this far off has gone

var folk: Ep2TownFolk = null
var gesture: Ep2NpcGesture = null
var _home := Vector3.ZERO
var _mark := Vector3.ZERO
var _front: float = 0.0
var _up_close: bool = false


func setup(who: Ep2TownFolk, hands: Ep2NpcGesture) -> void:
	folk = who
	gesture = hands
	_home = who.position
	_mark = Ep2GoldTown.local_to_world("Bldg_Jail", Vector3(DOOR_X, 0.0, BARS_Z - STAND_BACK))
	var out: Vector3 = Ep2GoldTown.local_to_world("Bldg_Jail", Vector3(DOOR_X, 0.0, BARS_Z)) - _mark
	_front = atan2(out.x, out.z)


func come_forward() -> void:
	if _up_close or folk.dead:
		return
	_up_close = true
	folk.walk_to(_mark, PACE)


func at_bars() -> bool:
	return _up_close and not folk.is_walking()


## `talking`: the town voice whose line it is; the talk is on while `in_scene`.
func step(player_pos: Vector3, sheriff_pos: Vector3, talking: String, in_scene: bool) -> void:
	if folk.dead:
		return
	if _up_close and not in_scene and folk.position.distance_to(player_pos) > LEFT_ALONE:
		_up_close = false
		folk.walk_to(_home, PACE)
	if gesture != null:
		gesture.bars = _bars() if at_bars() else []
		gesture.watch = Vector3.INF
	if folk.is_walking():
		return
	if not _up_close:
		folk.face_yaw(_front)
		return
	var who: Vector3 = sheriff_pos if talking == "sheriff" else player_pos
	var to: float = atan2(who.x - folk.position.x, who.z - folk.position.z)
	folk.face_yaw(_front + clampf(wrapf(to - _front, -PI, PI), -BODY_TURN, BODY_TURN))
	if gesture != null:
		gesture.watch = who


## [left hand's bar, right hand's bar]; he faces out of the cell, so his left is the jail's +x.
func _bars() -> Array:
	return [Ep2GoldTown.local_to_world("Bldg_Jail", Vector3(DOOR_X + GRIP_X, GRIP_Y, BARS_Z)),
		Ep2GoldTown.local_to_world("Bldg_Jail", Vector3(DOOR_X - GRIP_X, GRIP_Y, BARS_Z))]
