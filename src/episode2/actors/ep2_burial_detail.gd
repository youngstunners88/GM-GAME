class_name Ep2BurialDetail
extends RefCounted
## The undertaker, his man and their cart: each of the dead is reported once, fetched, and buried past the auction house; the blood stays.
## Every pose follows from `phase`, `s` (metres along `line()`), `t` and `way` alone, so a save resumes in the middle of a step.
## Positions are in the town's frame; `_frame` stands for it in whichever outdoor room shares that ground.

const FOLK := "res://src/episode2/extras/folk_mpfb/mpfb_folk.gd"      # in the streamed pack: loaded when the crew is hired
const MEN := [["au_bidder", 1.80], ["au_elder", 1.72]]
const CREW_IDS := ["undertaker", "undertakers_man"]
const PHASES := ["home", "out", "collect", "bury", "turn_far", "back", "turn_home"]
const STAGES := ["down", "shrouded", "aboard", "buried"]
const WAIT_S := 20.0                     # s a man has lain there before they set out for him
const CART_HOLDS := 3
const PACE := 1.35                       # m/s in sight, on foot beside the cart
const PACE_UNSEEN := 4.0                 # ...and with nobody to see them
const WALK_IN := 1.25
const CARRY := 0.95
const WALK_CLIP_MPS := 0.76
const LANE := 1.5                        # m right of the road's middle
const SWERVE := 1.9
const TURN_S := 7.0
const AXLE := 1.3                        # m behind the cart's origin
const TAIL := Vector3(0.0, 0.0, -3.9)    # cart frame: the middle of a stretcher held behind it
const REACH := 1.2                       # m from the stretcher's middle to the man at each end
const HAND_H := 0.76
const UNLOAD_S := 6.0
const LAY_S := 7.0
const COVERED_AT := 2.8                  # s into it: the canvas is over him
const LOAD_S := 6.5
const SEEN_M := 170.0
const KEEP_OFF := 30.0                   # they first come round the church when nobody stands this near it
## From behind the church down the street to the lake trail, town frame.
const TOWN_WAY: Array = [Vector2(-8.5, 1494.0), Vector2(-8.6, 1484.0), Vector2(-9.0, 1470.0), Vector2(-7.0, 1459.5), Vector2(-2.0, 1451.0),
	Vector2(-1.4, 1441.0), Vector2(-1.2, 1420.0), Vector2(-0.6, 1403.0), Vector2(0.0, 1385.0), Vector2(0.0, 1340.0), Vector2(0.0, 1300.0),
	Vector2(7.0, 1262.0), Vector2(9.0, 1236.0), Vector2(20.0, 1221.0), Vector2(60.0, 1208.0), Vector2(99.0, 1203.0), Vector2(138.0, 1203.6)]
## Down the auction road, [metres from the fork, metres to the house's +x side]: round the claim office's ground, past the gate,
## round the front of the hall and out along the carriage road to the station, then the cemetery spur's own track is joined on.
const ROAD_WAY: Array = [Vector2(16.0, 0.0), Vector2(60.0, 0.0), Vector2(96.0, 0.0), Vector2(112.0, 8.0), Vector2(122.0, 12.5),
	Vector2(144.0, 12.5), Vector2(154.0, 8.0), Vector2(170.0, 0.0), Vector2(230.0, 0.0), Vector2(284.0, 0.0), Vector2(335.0, 0.0),
	Vector2(374.0, 0.0), Vector2(383.0, 3.0), Vector2(389.0, 9.0), Vector2(394.5, 14.4), Vector2(400.2, 16.2), Vector2(410.0, 17.2),
	Vector2(421.0, 18.0), Vector2(430.0, 19.2), Vector2(440.0, 21.5), Vector2(456.0, 30.0), Vector2(475.0, 46.0), Vector2(499.0, 68.0),
	Vector2(524.7, 91.2)]
const LAY_OUT := Vector3(13.0, 0.0, 1464.0)        # where the depot's men lay out their own dead, in a row
const SHEET := Color(0.66, 0.60, 0.48)

static var _line: PackedVector3Array = PackedVector3Array()
static var _arc: PackedFloat32Array = PackedFloat32Array()

var ledger: Array = []                   # one Dictionary for every death, in order
var phase: String = "home"
var s: float = 2.0 * AXLE
var t: float = 0.0
var target: String = ""
var way: PackedVector3Array = PackedVector3Array()
var swerve: float = 0.0
var held_up: float = 0.0
var men: Array = []                      # Ep2TownFolk, [0] the undertaker
var cart: Ep2RoadCart = null
var _bodies: Dictionary = {}             # id -> the actor lying there, while his room is loaded
var _town: Node = null
var _room: Node = null
var _seen: bool = false
var _frame: Node3D = null
var _stretcher: Node3D = null
var _bundles: Dictionary = {}            # id -> shrouded body
var _graves: Dictionary = {}             # id -> mound and cross
var _pit: MeshInstance3D = null
var _heap: MeshInstance3D = null
var _shovel: Node3D = null
var _iks: Array = []
var _way_t: float = 0.0
var _farmer_gone: bool = false
var _folk: GDScript = null               # how their figures are made
var _kept: Dictionary = {}
var _yard_of: Node = null                # the town whose depot already knows its dead
var _drawn: Array = [Vector3.INF, Vector3.INF]


# ---------------------------------------------------------------- the way there

static func line() -> PackedVector3Array:
	if _line.is_empty():
		var pts: Array = TOWN_WAY.duplicate()
		var house: Transform3D = Ep2Cemetery.house_xform()
		for r: Vector2 in ROAD_WAY:
			var p: Vector3 = house * Vector3(r.y, 0.0, r.x - Ep2SharedFacts.AUCTION_PORCH_S)
			pts.append(Vector2(p.x, p.z))
		for i in Ep2Cemetery.track().size():
			if i % 6 == 0 or i == Ep2Cemetery.track().size() - 1:
				var p: Vector3 = house * Ep2Cemetery.track()[i]
				pts.append(Vector2(p.x, p.z))
		_line = Ep2LakeRoad.smooth(pts, 1.5)
		_arc = PackedFloat32Array([0.0])
		for i in range(1, _line.size()):
			_arc.append(_arc[-1] + _line[i].distance_to(_line[i - 1]))
	return _line


static func length() -> float:
	line()
	return _arc[-1]


static func at(d: float) -> Vector3:
	line()
	d = clampf(d, 0.0, _arc[-1])
	var i: int = clampi(_arc.bsearch(d), 1, _arc.size() - 1)
	return _line[i - 1].lerp(_line[i], (d - _arc[i - 1]) / maxf(_arc[i] - _arc[i - 1], 0.001))


static func nearest_s(p: Vector3) -> float:
	line()
	var best: float = 0.0
	var least: float = INF
	for i in _line.size():
		var d: float = Vector2(_line[i].x - p.x, _line[i].z - p.z).length_squared()
		if d < least:
			least = d
			best = _arc[i]
	return best


## The cart `d` metres along, out or coming back, on its own side of the road; in the middle at either end.
func cart_at(d: float, back: bool) -> Transform3D:
	var dir: Vector3 = (at(d + 1.2) - at(d - 1.2)).normalized() * (-1.0 if back else 1.0)
	var open: float = smoothstep(5.0, 22.0, minf(d, length() - d))
	var right := Vector3(-dir.z, 0.0, dir.x)
	return Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), at(d) + right * (LANE + swerve) * open)


func cart_xform() -> Transform3D:
	if phase in ["turn_far", "turn_home"]:
		var from: Transform3D = cart_at(s, phase == "turn_home")
		var turned: Basis = from.basis * Basis(Vector3.UP, PI * smoothstep(0.0, 1.0, t / TURN_S))
		return Transform3D(turned, from * Vector3(0.0, 0.0, -AXLE) + turned * Vector3(0.0, 0.0, AXLE))
	return cart_at(s, phase == "back")


# ---------------------------------------------------------------- the dead

## `who` has been killed and lies where `body` is. `laid_out`: his own people have already wrapped him and carried him to the street.
func report(who: String, body: Node3D, laid_out: bool, room: Node) -> void:
	if entry(who) != {} or ledger.size() >= Ep2Cemetery.PLOTS or not _shares_ground(room):
		return
	_town = room if _id(room) == "gold_town" else _town
	var feet: Vector3 = frame_of(room).affine_inverse() * (room.get("_visuals") as Node3D).to_local(body.global_position)
	var yaw: float = body.rotation.y + PI
	var e := {"id": who, "at": feet, "yaw": yaw, "stain": feet + _flat(yaw) * 0.75, "stage": "down", "age": 0.0, "stop": 0.0, "via": [], "plot": ledger.size()}
	if who.begins_with("town_") and who != "town_stranger":
		e.stain = feet
	elif "pool_at" in body and (body.get("pool_at") as Vector3).is_finite():
		e.stain = frame_of(room).affine_inverse() * (room.get("_visuals") as Node3D).to_local(body.get("pool_at"))
	if laid_out:
		var n: int = ledger.filter(func(o: Dictionary) -> bool: return o.stage == "shrouded").size()
		e.at = LAY_OUT + Vector3(0.0, 0.0, 1.15 * n)
		e.yaw = PI * 0.5
		e.stage = "shrouded"
	elif _id(room) == "gold_town":
		e.via = _doorway(feet)
	e.stop = _stop_for(e.at, e.yaw)
	_bodies[who] = body
	ledger.append(e)


## The world -> the town's frame, for a body in whichever room he died in.
static func _home_frame(body: Node3D) -> Transform3D:
	var n: Node = body
	while n != null:
		if _shares_ground(n):
			return frame_of(n).affine_inverse() * (n.get("_visuals") as Node3D).global_transform.affine_inverse()
		n = n.get_parent()
	return Transform3D.IDENTITY


## The cart is driven just past him, so that its tail is open to where he lies.
static func _stop_for(feet: Vector3, yaw: float) -> float:
	return clampf(nearest_s(feet + _flat(yaw) * 0.85) + 5.0, 30.0, length() - 30.0)


## Where he really lies, by his hips and head: a fallen rig need not rest over its own origin.
func _look_at_him(e: Dictionary) -> void:
	var body: Variant = _bodies.get(e.id)
	if e.stage != "down" or not is_instance_valid(body) or not (body as Node3D).is_inside_tree():
		return
	for sk: Skeleton3D in (body as Node3D).find_children("*", "Skeleton3D", true, false):
		var hips: int = -1
		var head: int = -1
		for b in sk.get_bone_count():
			var bone: String = sk.get_bone_name(b).to_lower()
			if hips < 0 and bone.ends_with("hips"): hips = b
			if head < 0 and bone.ends_with("head"): head = b
		if hips < 0 or head < 0:
			continue
		var own: Transform3D = _home_frame(body as Node3D) * sk.global_transform
		var a: Vector3 = own * sk.get_bone_global_pose(hips).origin
		var d: Vector3 = (own * sk.get_bone_global_pose(head).origin - a) * Vector3(1.0, 0.0, 1.0)
		if d.length() < 0.2:
			return
		e.yaw = atan2(d.x, d.z)
		e.at = Vector3(a.x, (e.at as Vector3).y, a.z) - d.normalized() * 0.95
		return


func entry(who: String) -> Dictionary:
	for e: Dictionary in ledger:
		if e.id == who:
			return e
	return {}


func count(stage: String) -> int:
	return ledger.filter(func(e: Dictionary) -> bool: return e.stage == stage).size()


static func _flat(yaw: float) -> Vector3:
	return Vector3(sin(yaw), 0.0, cos(yaw))


## The way in to somebody who died inside one of the open shops: its step, then its door. Empty in the open.
static func _doorway(p: Vector3) -> Array:
	for piece: String in Ep2GoldTown.WALKIN_SHOPS:
		var l: Vector3 = Ep2GoldTown.building_xform(Ep2GoldTown.entry(piece)).affine_inverse() * p
		var fp: Array = Ep2GoldTown.FOOTPRINT[piece]
		if absf(l.x) < float(fp[0]) * 0.5 and l.z < -0.2 and l.z > -float(fp[1]) and p.y < 1.5:
			return [Ep2GoldTown.door_world(piece, 2.6), Ep2GoldTown.door_world(piece, -0.6)]
	return []


## His body may be taken: the street is quiet, and the story has finished with him.
func _may_take(e: Dictionary) -> bool:
	if e.stage not in ["down", "shrouded"] or float(e.age) < WAIT_S:
		return false
	if not is_instance_valid(_town) or _town.is_queued_for_deletion():
		return true
	if _town == _room and str(_town.get_town_law().law_state) not in ["idle", "cell"]:
		return false
	if e.id == "town_stranger":
		return _town.has_peacemaker() and int(_town._beat) >= int(_town.Beat.DRINKS) and _town.minister_task() != "kneeling"
	return true


func _next_job() -> Dictionary:
	if count("aboard") >= CART_HOLDS:
		return {}
	var best: Dictionary = {}
	for e: Dictionary in ledger:
		if float(e.stop) >= s - 0.3 and _may_take(e) and (best.is_empty() or float(e.stop) < float(best.stop)):
			best = e
	return best


## Nobody drives a cart between two men about to draw, or into the road the quad is coming up.
func _street_taken() -> bool:
	if _room != _town or not is_instance_valid(_town):
		return false
	return int(_town._beat) in [int(_town.Beat.BAR), int(_town.Beat.SQUARE_UP), int(_town.Beat.DRAW)] or _town.bull_task() in ["riding", "riding_off"]


# ---------------------------------------------------------------- the work

func tick(session: Node, delta: float) -> void:
	if ledger.is_empty() or delta <= 0.0 or session.get_tree().paused:
		return
	_room = session.get("_active")
	_show_in(session)
	if _room == _town and _yard_of != _town and is_instance_valid(_town) and is_instance_valid(_town._stockpile) and _town._stockpile.loss != null:
		_yard_of = _town
		settle_yard(_town._stockpile.loss)
	var left: float = minf(delta, 0.5)
	while left > 0.0001:
		advance(minf(left, 0.1))
		left -= 0.1
	_draw(delta)
	if _seen:
		_share_the_ground(delta)


func advance(dt: float) -> void:
	for e: Dictionary in ledger:
		if e.stage in ["down", "shrouded"]:
			e.age = float(e.age) + dt
	match phase:
		"home":
			if not _next_job().is_empty() and not _street_taken() and (not men.is_empty() or _nobody_near(at(s))):
				phase = "out"
		"out":
			var job: Dictionary = _next_job()
			if job.is_empty() and count("aboard") == 0:
				_go("turn_far")
				return
			if s < 75.0 and _street_taken():
				return
			_drive(dt, float(job.stop) if not job.is_empty() else length())
			if not job.is_empty() and s >= float(job.stop) - 0.01:
				target = job.id
				_look_at_him(job)
				way = _way_to(job)
				_go("collect")
			elif s >= length() - 0.01:
				_next_burial()
		"collect":
			t += dt
			var e: Dictionary = entry(target)
			var k: Array = _steps()
			if t >= float(k[1]) + COVERED_AT and e.stage == "down":
				_wrap_up(e)
			if t >= float(k[4]):
				e.stage = "aboard"
				target = ""
				_go("out")
		"bury":
			t += dt
			var k: Array = _steps()
			if t >= float(k[4]) and entry(target).stage == "aboard":
				entry(target).stage = "buried"
			if t >= float(k[8]):
				target = ""
				_next_burial()
		"turn_far":
			t += dt
			if t >= TURN_S:
				s -= 2.0 * AXLE
				_go("back")
		"back":
			_drive(dt, 0.0)
			if s <= 0.01:
				_go("turn_home")
		"turn_home":
			t += dt
			if t >= TURN_S:
				s = 2.0 * AXLE
				_go("home")


func _go(to: String) -> void:
	phase = to
	t = 0.0


func _next_burial() -> void:
	for e: Dictionary in ledger:
		if e.stage == "aboard":
			target = e.id
			way = _way_to_plot(int(e.plot))
			_go("bury")
			return
	_go("turn_far")


## On along the road. They rein in for anybody in front, and after a while go round him.
func _drive(dt: float, goal: float) -> void:
	var step: float = (PACE if _seen else PACE_UNSEEN) * dt
	var ahead: float = _in_front() if _seen else INF
	if ahead < INF:
		held_up += dt
		if held_up < 3.0 or (ahead < 3.3 and held_up < 14.0):
			return
		step *= 0.5
	elif held_up > 0.0:
		held_up = maxf(0.0, held_up - dt)
	swerve = move_toward(swerve, SWERVE if held_up > 2.0 else 0.0, step * 0.5)
	s = move_toward(s, goal, step)


## Metres ahead of the cart's middle to the nearest body standing in its way, INF when clear.
func _in_front() -> float:
	var inv: Transform3D = cart_xform().affine_inverse()
	var best: float = INF
	var near: Array = [_player()] if _room.get("_player_pos") != null else []
	if _room == _town:
		near.append_array(_town._town_bodies(null, false))
		var quad: Node3D = _town.get_quad()
		if quad != null and quad.visible:
			near.append(quad.position)
	for p: Vector3 in near:
		var l: Vector3 = inv * p
		if l.z > 1.0 and l.z < 6.5 and absf(l.x) < 1.35 and l.y < 1.5:
			best = minf(best, l.z)
	return best


func _nobody_near(p: Vector3) -> bool:
	return not _seen or _player().distance_to(p) > KEEP_OFF


func _player() -> Vector3:
	return frame_of(_room).affine_inverse() * (_room.get("_player_pos") as Vector3)


## The canvas is over him: from here he is a shrouded body on a stretcher, and nothing of him is left lying there but his blood.
func _wrap_up(e: Dictionary) -> void:
	e.stage = "shrouded"
	var body: Variant = _bodies.get(e.id)
	_bodies.erase(e.id)
	if not is_instance_valid(body):
		return
	var was: Node3D = body
	for pool in was.find_children("BloodPool", "", true, false):
		(pool as Node3D).reparent(was.get_parent(), true)
	was.visible = false


## From the cart's tail to beside him; the last point is where the stretcher is set down.
func _way_to(e: Dictionary) -> PackedVector3Array:
	var tail: Vector3 = cart_xform() * TAIL
	var mid: Vector3 = e.at + _flat(e.yaw) * 0.85
	var side: Vector3 = _flat(float(e.yaw) + PI * 0.5) * 0.85
	var spot: Vector3 = mid + side if (mid + side).distance_to(tail) < (mid - side).distance_to(tail) else mid - side
	var out := PackedVector3Array([tail])
	var nav: Ep2TownNavigation = _town.get_people().navigation if is_instance_valid(_town) and _town.get_people() != null and mid.z > 1380.0 else null
	if nav != null and (e.at as Vector3).y > 1.5:                # he fell on the balcony: they let him down to the street from the rail
		var below: Vector2 = nav.closest(Vector2(mid.x, mid.z))
		spot = Vector3(below.x, 0.0, below.y)
	if nav != null:
		var end: Vector3 = e.via[0] if not (e.via as Array).is_empty() else spot
		for p: Vector2 in nav.path(nav.closest(Vector2(tail.x, tail.z)), nav.closest(Vector2(end.x, end.z))):
			out.append(Vector3(p.x, 0.0, p.y))
	for p: Vector3 in e.via:
		out.append(Vector3(p.x, 0.0, p.z))
	out.append(Vector3(spot.x, 0.0, spot.z))
	return _thin(out)


func _way_to_plot(i: int) -> PackedVector3Array:
	var p: Vector3 = Ep2Cemetery.plot(i)
	var x: float = Ep2Cemetery.AISLE_X if p.x > 0.0 else -1.4
	var out := PackedVector3Array([cart_xform() * TAIL])
	for q: Vector3 in [Vector3(x + signf(p.x) * 0.5, 0.0, 3.2), Vector3(x, 0.0, 8.0), Vector3(x, 0.0, p.z - 1.4), Vector3(p.x, 0.0, p.z - 1.4)]:
		out.append(Ep2Cemetery.in_town(q))
	return _thin(out)


static func _thin(pts: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array([pts[0]])
	for i in range(1, pts.size()):
		if pts[i].distance_to(out[-1]) > 0.15:
			out.append(pts[i])
	if out.size() < 2:
		out.append(out[0] + Vector3(0.2, 0.0, 0.0))
	return out


func _way_length() -> float:
	var n: float = 0.0
	for i in range(1, way.size()):
		n += way[i].distance_to(way[i - 1])
	return n


func _on_way(d: float) -> Vector3:
	for i in range(1, way.size()):
		var l: float = way[i].distance_to(way[i - 1])
		if d <= l or i == way.size() - 1:
			return way[i - 1].lerp(way[i], clampf(d / maxf(l, 0.001), 0.0, 1.0))
		d -= l
	return way[0]


## The times at which the steps of the job in hand end. Collecting: unloaded, there, wrapped, back, loaded. Burying: unloaded, there, set
## down, dug, lowered, filled, the cross up, back, loaded.
func _steps() -> Array:
	var far: float = _way_length()
	var out: Array = [UNLOAD_S]
	for d: float in ([far / WALK_IN, LAY_S, far / CARRY, LOAD_S] if phase == "collect" else [far / CARRY, 1.2, 14.0, 4.0, 12.0, 2.5, far / WALK_IN, LOAD_S]):
		out.append(float(out[-1]) + d)
	return out


# ---------------------------------------------------------------- where it is seen

static func _id(room: Node) -> String:
	return str(room.call("_chamber_id")) if is_instance_valid(room) and room.has_method("_chamber_id") else ""


static func _shares_ground(room: Node) -> bool:
	return _id(room) in ["gold_town", "woods_quad", "lake_trail", "auction_road"] and room.get("_visuals") != null


## The town's frame in that room's own.
static func frame_of(room: Node) -> Transform3D:
	match _id(room):
		"lake_trail":
			return Transform3D(Basis.IDENTITY, -Ep2LakeRoad.ORIGIN)
		"auction_road":
			return Transform3D(Basis.IDENTITY, -Ep2LakeRoad.ORIGIN - Ep2LakeRoad.fork_point())
	return Transform3D.IDENTITY


func _show_in(session: Node) -> void:
	_seen = _shares_ground(_room)
	if not _seen:
		if is_instance_valid(_frame) and _frame.get_parent() != session:
			_frame.reparent(session, false)
			_frame.visible = false
		return
	if not is_instance_valid(_frame):
		_build()
	var host: Node3D = _room.get("_visuals")
	if _frame.get_parent() != host:
		if _frame.get_parent() == null:
			host.add_child(_frame)
		else:
			_frame.reparent(host, false)
		_frame.transform = frame_of(_room)
		_frame.visible = true
	if men.is_empty() and (phase != "home" or _nobody_near(at(s))) and _sent_for():
		_hire()
	var cam: Camera3D = _room.get("_camera")
	var off: float = (_frame.global_transform * cart_xform().origin).distance_to(cam.global_position) if cam != null and cam.is_inside_tree() else 0.0
	_seen = off < SEEN_M


## Their bodies and clips, loaded off the frame that needs them.
func _sent_for() -> bool:
	if _folk == null:
		_folk = load(FOLK) as GDScript if Ep2Extras.has(FOLK) else null
	if _folk == null or not _folk.available(MEN[0][0]) or not _folk.available(MEN[1][0]):
		return false
	var ready: bool = true
	for path: String in [_folk.DIR + str(MEN[0][0]) + ".glb", _folk.DIR + str(MEN[1][0]) + ".glb", _folk.CLIPS]:
		if _kept.has(path):
			continue
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			ResourceLoader.load_threaded_request(path)
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_LOADED:
			_kept[path] = ResourceLoader.load_threaded_get(path)
		else:
			ready = false
	return ready


func _build() -> void:
	_frame = Node3D.new()
	_frame.name = "BurialDetail"
	men.clear()
	_iks.clear()
	_bundles.clear()
	_graves.clear()
	_stretcher = Node3D.new()
	_stretcher.name = "Stretcher"
	_frame.add_child(_stretcher)
	var wood: StandardMaterial3D = Ep2Cemetery._mat(Ep2Cemetery.WOOD)
	for x: float in [-0.27, 0.27]:
		_part(_stretcher, Ep2Cemetery._box(Vector3(0.05, 0.05, 2.9)), Vector3(x, 0.0, 0.0), wood)
	_part(_stretcher, Ep2Cemetery._box(Vector3(0.54, 0.02, 1.9)), Vector3(0.0, 0.0, 0.0), Ep2Cemetery._mat(SHEET.darkened(0.2)))
	_pit = _part(_frame, Ep2Cemetery._box(Vector3(0.9, 0.01, 2.0)), Vector3.ZERO, Ep2Cemetery._mat(Color(0.07, 0.05, 0.035)))
	_heap = _part(_frame, Ep2Cemetery.mound_mesh(), Vector3.ZERO, Ep2Cemetery.earth(Ep2Cemetery.EARTH))
	_pit.visible = false
	_heap.visible = false


static func _part(parent: Node3D, mesh: Mesh, p: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = p
	parent.add_child(mi)
	return mi


## The men, the donkey and the cart (the road farmer's kind, with nobody on its seat).
func _hire() -> void:
	for i in MEN.size():
		var m: Ep2TownFolk = _folk.make(_frame, MEN[i][0], MEN[i][1])
		if m == null:
			for other: Ep2TownFolk in men:
				other.queue_free()
			men.clear()
			return
		m.name = "Undertaker" if i == 0 else "UndertakersMan"
		m.clip_blend = 0.25
		men.append(m)
		_iks.append(_folk.arm_iks(m))
	cart = Ep2RoadCart.new()
	_frame.add_child(cart)
	cart.build("", 1.0)
	cart.name = "UndertakersCart"
	_farmer_gone = false
	_shovel = Node3D.new()
	_shovel.name = "Shovel"
	_frame.add_child(_shovel)
	_part(_shovel, Ep2Cemetery._box(Vector3(0.035, 1.25, 0.035)), Vector3(0.0, 0.1, 0.0), Ep2Cemetery._mat(Ep2Cemetery.WOOD))
	_part(_shovel, Ep2Cemetery._box(Vector3(0.24, 0.32, 0.03)), Vector3(0.0, -0.66, 0.0), Ep2Cemetery._mat(Color(0.25, 0.25, 0.27)))


# ---------------------------------------------------------------- how it looks

func _draw(delta: float) -> void:
	if not is_instance_valid(_frame) or not _frame.visible:
		return
	var at_cart: Transform3D = cart_xform()
	for e: Dictionary in ledger:
		if e.stage == "buried" and (e.id != target or phase != "bury"):
			_grave(e, 1.0, 1.0)
		if e.stage in ["shrouded", "aboard"] or (e.id == target and phase in ["collect", "bury"]):
			if not _bundles.has(e.id):
				_bundles[e.id] = _bundle()
		if _bundles.has(e.id) and e.id != target:
			if e.stage == "shrouded":
				_put(_bundles[e.id], e.at + _flat(e.yaw) * 0.85 + Vector3.UP * _floor(e.at), e.yaw)
			elif e.stage == "aboard":
				(_bundles[e.id] as Node3D).transform = at_cart * _berth(e.id)
			else:
				(_bundles[e.id] as Node3D).queue_free()
				_bundles.erase(e.id)
	if men.is_empty():
		_stretcher.visible = false
		return
	_stretcher.visible = true
	_dress_cart()
	if not _seen:
		cart.transform = at_cart
		_stretcher.transform = at_cart * _stowed()
		for m: Ep2TownFolk in men:
			m.visible = false
		_shovel.visible = false
		_drawn = [Vector3.INF, Vector3.INF]
		return
	var rolled: float = Vector2(at_cart.origin.x - cart.position.x, at_cart.origin.z - cart.position.z).length() if _drawn[0] != Vector3.INF else 0.0
	cart.transform = at_cart
	cart.set_parked(rolled < 0.0005)
	cart.advance_motion(delta, minf(rolled, 0.5))
	_pit.visible = phase == "bury" and t > float(_steps()[2]) and t < float(_steps()[5])
	_heap.visible = phase == "bury" and t > float(_steps()[2]) and t < float(_steps()[5])
	_shovel.visible = false
	match phase:
		"collect", "bury":
			_work(delta, at_cart)
		_:
			_stretcher.transform = at_cart * _stowed()
			_man(0, at_cart * _post(0), at_cart.basis.z, "Idle", delta)
			_man(1, at_cart * _post(1), at_cart.basis.z, "Idle", delta)


func _dress_cart() -> void:
	if _farmer_gone or not cart.ready_art:
		return
	_farmer_gone = true
	(cart.get_node("SeatedFarmer") as Node3D).visible = false
	for n in ["Rein_L", "Rein_R"]:
		(cart.get_node(n) as Node3D).visible = false


## Beside the donkey's head, and behind the tailboard.
static func _post(i: int) -> Vector3:
	return Vector3(0.95, 0.0, 2.3) if i == 0 else Vector3(-0.45, 0.0, -3.3)


static func _stowed() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0.0, 1.47, -1.45))


func _berth(who: String) -> Transform3D:
	var n: int = 0
	for e: Dictionary in ledger:
		if e.id == who:
			break
		n += int(e.stage == "aboard")
	return Transform3D(Basis.IDENTITY, [Vector3(-0.34, 0.98, -1.4), Vector3(0.34, 0.98, -1.4), Vector3(0.0, 1.2, -1.4)][n % 3])


func _floor(p: Vector3) -> float:
	if p.z < 1380.0 or p.x > 60.0:
		return 0.0
	var y: float = Ep2GoldTown.ground_y(Vector3(p.x, 0.0, p.z))
	return 0.0 if is_nan(y) else y


## One man at `p`, walking there if he has moved since he was last drawn.
func _man(i: int, p: Vector3, face: Vector3, clip: String, delta: float) -> void:
	var m: Ep2TownFolk = men[i]
	var was: Vector3 = _drawn[i]
	p.y = _floor(p)
	_drawn[i] = p
	m.visible = true
	m.position = p
	var mps: float = 0.0 if was == Vector3.INF else Vector2(p.x - was.x, p.z - was.z).length() / maxf(delta, 0.001)
	var yaw: float = atan2(face.x, face.z)
	m.rotation.y = yaw if was == Vector3.INF else lerp_angle(m.rotation.y, yaw, 1.0 - exp(-8.0 * delta))
	if mps > 0.15 and clip != "Lift":
		m.play_clip("Walk", clampf(mps / WALK_CLIP_MPS, 0.5, 2.0))
	else:
		m.play_clip(clip)
	for side in _iks[i]:
		(_iks[i][side] as Ep2ArmIK).reaching = false


## Both hands on the poles at his end of the stretcher.
func _grip(i: int, end: float) -> void:
	var ends: Array = [_frame.global_transform * (_stretcher.transform * Vector3(-0.27, 0.0, end)), _frame.global_transform * (_stretcher.transform * Vector3(0.27, 0.0, end))]
	var left: Vector3 = (men[i] as Node3D).global_basis.x
	if (ends[1] - ends[0]).dot(left) > 0.0:
		ends.reverse()
	for side in _iks[i]:
		var ik: Ep2ArmIK = _iks[i][side]
		ik.influence = 1.0
		ik.target_world = ends[0] if side == "Left" else ends[1]
		ik.reaching = true


## The stretcher `d` metres along the way, turned to `start` at the cart and `end` at the far side.
func _carried(d: float, far: float, start: float, end: float) -> Transform3D:
	var dir: Vector3 = _on_way(minf(d + 0.7, far)) - _on_way(maxf(d - 0.7, 0.0))
	var yaw: float = atan2(dir.x, dir.z)
	var reach: float = minf(2.6, far * 0.5)
	yaw = lerp_angle(start, yaw, smoothstep(0.0, reach, d))
	yaw = lerp_angle(yaw, end, smoothstep(far - reach, far, d))
	var p: Vector3 = _on_way(d)
	return Transform3D(Basis(Vector3.UP, yaw), p + Vector3.UP * (HAND_H + _floor(p)))


func _tandem(ahead: bool, delta: float) -> void:
	var axis: Vector3 = _stretcher.transform.basis.z
	for i in 2:
		var end: float = -REACH if i == 0 else REACH
		_man(i, _stretcher.position + axis * end, axis if ahead else -axis, "Idle", delta)
		_grip(i, end)


func _work(delta: float, at_cart: Transform3D) -> void:
	var e: Dictionary = entry(target)
	var k: Array = _steps()
	var far: float = _way_length()
	var body: Node3D = _bundles[e.id]
	var burying: bool = phase == "bury"
	var from_cart: float = atan2(-at_cart.basis.z.x, -at_cart.basis.z.z)
	var arrives: Vector3 = way[-1] - way[-2]
	var lies: float = Ep2Cemetery.house_xform().basis.get_euler().y + Ep2Cemetery.INWARD + PI * 0.5 if burying else float(e.yaw)
	if absf(wrapf(lies - atan2(arrives.x, arrives.z), -PI, PI)) > PI * 0.5:
		lies += PI
	var on: Vector3 = Vector3(0.0, 0.03, 0.0)                     # a body on the stretcher
	var last: int = k.size() - 1
	body.visible = burying or t > float(k[1])
	if t < float(k[0]):
		_handle_cart(at_cart, clampf(t / UNLOAD_S, 0.0, 1.0), from_cart, body if burying else null, e, delta)
		return
	if t < float(k[1]):
		_stretcher.transform = _carried((t - float(k[0])) * (CARRY if burying else WALK_IN), far, from_cart, lies)
		_tandem(true, delta)
		if burying:
			body.transform = _stretcher.transform.translated_local(on)
		return
	if t >= float(k[last - 2]) and t < float(k[last - 1]):
		_stretcher.transform = _carried(far - (t - float(k[last - 2])) * (WALK_IN if burying else CARRY), far, from_cart, lies)
		_tandem(false, delta)
		if not burying:
			body.transform = _stretcher.transform.translated_local(on)
		elif burying:
			body.visible = false
			_grave(e, 1.0, 1.0)
		return
	if t >= float(k[last - 1]):
		_handle_cart(at_cart, 1.0 - clampf((t - float(k[last - 1])) / LOAD_S, 0.0, 1.0), from_cart, null if burying else body, e, delta)
		if burying:
			body.visible = false
			_grave(e, 1.0, 1.0)
		return
	var set_at: Transform3D = _carried(far, far, from_cart, lies)
	var u: float = t - float(k[1])
	if burying:
		_dig_in(e, body, set_at, u, delta)
	else:
		_lay_him_on(e, body, set_at, u, delta)


## Between the cart and the two men's hands: `w` 0 is stowed, with both at their posts, 1 is the stretcher held ready behind the tailboard.
func _handle_cart(at_cart: Transform3D, w: float, yaw: float, body: Node3D, e: Dictionary, delta: float) -> void:
	var out: float = smoothstep(0.55, 1.0, w)
	var held := Transform3D(Basis(Vector3.UP, yaw), at_cart * TAIL + Vector3.UP * (HAND_H + _floor(at_cart * TAIL)))
	var clear: Transform3D = at_cart * Transform3D(Basis(Vector3.UP, PI), TAIL + Vector3(0.0, 1.47, 0.0))
	var stowed: Transform3D = at_cart * _stowed() * Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	_stretcher.transform = stowed.interpolate_with(clear, clampf(out / 0.6, 0.0, 1.0)) if out < 0.6 else clear.interpolate_with(held, (out - 0.6) / 0.4)
	if body != null:
		body.transform = (at_cart * _berth(e.id)).interpolate_with(_stretcher.transform.translated_local(Vector3(0.0, 0.03, 0.0)), clampf(out / 0.3, 0.0, 1.0))
	var round_it: Array = [[_post(0), Vector3(1.5, 0.0, 0.6), Vector3(1.5, 0.0, -2.1), TAIL + Vector3(0.0, 0.0, REACH)],
		[_post(1), Vector3(-1.1, 0.0, -4.2), TAIL - Vector3(0.0, 0.0, REACH)]]
	for i in 2:
		var pts: Array = round_it[i]
		var g: float = clampf(w / 0.62, 0.0, 1.0) * (pts.size() - 1)
		var n: int = mini(int(g), pts.size() - 2)
		var here: Vector3 = (pts[n] as Vector3).lerp(pts[n + 1], g - n)
		var dir: Vector3 = at_cart.basis * ((pts[n + 1] - pts[n]) if w < 0.62 else Vector3(0.0, 0.0, 1.0))
		_man(i, at_cart * here, dir if w < 0.62 and phase != "home" and t < UNLOAD_S else (-dir if w < 0.62 else dir), "Idle", delta)
		if w > 0.8:
			_grip(i, -REACH if i == 0 else REACH)


## Set down beside him, a canvas drawn over him from his boots up, wrapped close, lifted across and taken up.
func _lay_him_on(e: Dictionary, body: Node3D, set_at: Transform3D, u: float, delta: float) -> void:
	var low: float = smoothstep(0.0, 0.8, u) * (1.0 - smoothstep(LAY_S - 0.9, LAY_S, u))
	_stretcher.transform = set_at.translated(Vector3.DOWN * low * (HAND_H - 0.05))
	var feet: Vector3 = e.at
	var head: Vector3 = _flat(e.yaw)
	var lying := Transform3D(Basis(Vector3.UP, e.yaw), feet + head * 0.85 + Vector3.UP * (_floor(feet) if feet.y < 1.5 else 0.0))
	var him: Variant = _bodies.get(e.id)
	if u > 0.3 and is_instance_valid(him) and him is Ep2TownFolk and str(him.current_clip()) != "idle":      # they lay his arms by his sides
		him.clip_blend = 0.9
		him.hold_clip("Idle")
	var over: float = smoothstep(1.1, COVERED_AT, u) if e.stage == "down" or u < COVERED_AT else 1.0
	var close: float = smoothstep(COVERED_AT, 4.0, u)
	if _was_wrapped(e):
		over = 1.0
		close = 1.0
	var across: float = smoothstep(4.2, 5.6, u)
	var on: Transform3D = _stretcher.transform.translated_local(Vector3(0.0, 0.03, 0.0))
	if absf(wrapf(on.basis.get_euler().y - float(e.yaw), -PI, PI)) > PI * 0.5:
		on.basis = on.basis * Basis(Vector3.UP, PI)
	var here: Transform3D = lying.interpolate_with(on, across)
	here.origin.y += 0.35 * sin(PI * across)
	here.origin -= head * 1.05 * (1.0 - over) * (1.0 - across)
	body.transform = here
	_wrap(body, lerpf(1.5, 1.0, close), maxf(over, 0.02))
	body.visible = u > 0.9 or _was_wrapped(e)
	var axis: Vector3 = _stretcher.transform.basis.z
	for i in 2:
		var end: float = -REACH if i == 0 else REACH
		var stand: Vector3 = _stretcher.position + axis * end
		var bent: bool = u > 0.5 and u < LAY_S - 0.6
		_man(i, stand, lying.origin - stand if bent else axis * (1.0 if u < 1.0 else -1.0), "Lift" if bent else "Idle", delta)
		if u < 0.5 or u > LAY_S - 0.6:
			_grip(i, end)


func _was_wrapped(e: Dictionary) -> bool:
	return str(e.id).begins_with("yard_")


## The grave dug, he is let down into it, it is filled, and the cross that came with him is stood at its head.
func _dig_in(e: Dictionary, body: Node3D, set_at: Transform3D, u: float, delta: float) -> void:
	var k: Array = _steps()
	var t0: float = float(k[1])
	var dug: float = clampf((t - float(k[2])) / (float(k[3]) - float(k[2])), 0.0, 1.0)
	var lowered: float = clampf((t - float(k[3])) / (float(k[4]) - float(k[3])), 0.0, 1.0)
	var filled: float = clampf((t - float(k[4])) / (float(k[5]) - float(k[4])), 0.0, 1.0)
	var stood: float = clampf((t - float(k[5])) / (float(k[6]) - float(k[5])), 0.0, 1.0)
	var low: float = smoothstep(0.0, 0.9, t - t0) * (1.0 - smoothstep(float(k[6]) - 0.8, float(k[6]), t))
	_stretcher.transform = set_at.translated(Vector3.DOWN * low * (HAND_H - 0.05))
	var p: Vector3 = Ep2Cemetery.plot(e.plot)
	var yard: Transform3D = Ep2Cemetery.house_xform() * Ep2Cemetery.yard_xform()
	_pit.transform = yard * Transform3D(Basis.from_scale(Vector3(maxf(dug, 0.05), 1.0, maxf(dug, 0.05))), p + Vector3.UP * 0.012)
	var spoil: float = maxf(0.05, dug * (1.0 - filled))
	_heap.transform = yard * Transform3D(Basis.from_scale(Vector3(0.6, 0.75, 1.5) * pow(spoil, 0.4)), p + Vector3(1.0, 0.0, 0.0))
	var on: Transform3D = _stretcher.transform.translated_local(Vector3(0.0, 0.03, 0.0))
	var over := yard * Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.25)
	body.transform = on.interpolate_with(over, smoothstep(0.0, 0.45, lowered))
	body.position.y -= 0.9 * smoothstep(0.5, 1.0, lowered)
	body.visible = lowered < 1.0
	if filled > 0.0:
		_grave(e, filled, stood)
	var axis: Vector3 = set_at.basis.z
	var ends: Array = [set_at.origin - axis * REACH, set_at.origin + axis * REACH]
	var head: Vector3 = yard * (p + Vector3(0.0, 0.0, 1.5))
	var beside: Vector3 = yard * (p + Vector3(1.0 if (yard.basis.x.dot(axis) > 0.0) else -1.0, 0.0, 0.4))
	var there: float = smoothstep(0.0, 1.0, clampf((t - float(k[2])) / 3.0, 0.0, 1.0)) * (1.0 - smoothstep(0.0, 1.0, clampf((t - float(k[5]) - 0.2) / 2.0, 0.0, 1.0)))
	var spot: Vector3 = (ends[1] as Vector3).lerp(beside, minf(1.0, there * 2.0)) if there < 0.5 else beside.lerp(head, there * 2.0 - 1.0)
	var digging: bool = there >= 1.0 and (dug < 1.0 or (lowered >= 1.0 and filled < 1.0))
	var grave: Vector3 = yard * p
	var lifting: bool = lowered > 0.0 and lowered < 1.0
	_man(1, spot, grave - spot if there > 0.9 else (beside - spot if there > 0.01 else axis), "Dig" if digging else ("Lift" if lifting else "Idle"), delta)
	var near: Vector3 = (ends[0] as Vector3).lerp(grave, 0.0)
	_man(0, near, grave - near, "Lift" if lifting or (stood > 0.0 and stood < 1.0) else "Idle", delta)
	if u < 0.5 or t > float(k[6]) - 0.5:
		_grip(0, -REACH)
		_grip(1, REACH)
	if digging:
		_shovel.visible = true
		var sk: Skeleton3D = _folk.skeleton(men[1])
		var inv: Transform3D = _frame.global_transform.affine_inverse() * sk.global_transform
		var a: Vector3 = inv * sk.get_bone_global_pose(_folk.bone(men[1], "RightHand")).origin
		var b: Vector3 = inv * sk.get_bone_global_pose(_folk.bone(men[1], "LeftHand")).origin
		var down: Vector3 = (a - b) if a.y < b.y else (b - a)
		down = (down.normalized() + (grave - spot).normalized() * 0.5 + Vector3.DOWN * 0.6).normalized()
		var x: Vector3 = down.cross(Vector3.UP).normalized()
		_shovel.transform = Transform3D(Basis(x, -down, x.cross(-down)), (a + b) * 0.5)


## His mound and cross. `full` 0..1 as it is filled, `stood` 0..1 as the cross is set.
func _grave(e: Dictionary, full: float, stood: float) -> void:
	var g: Node3D = _graves.get(e.id)
	if g == null:
		g = Node3D.new()
		g.name = "Grave_%d" % int(e.plot)
		_frame.add_child(g)
		_part(g, Ep2Cemetery.mound_mesh(), Vector3.ZERO, Ep2Cemetery.earth(Ep2Cemetery.EARTH)).name = "Mound"
		var c := Node3D.new()
		c.name = "Cross"
		g.add_child(c)
		for xf: Transform3D in Ep2Cemetery.cross_xforms(Vector3.ZERO, Basis.IDENTITY):
			_part(c, Ep2Cemetery._box(Vector3.ONE), Vector3.ZERO, Ep2Cemetery._mat(Ep2Cemetery.WOOD.lightened(0.12))).transform = xf
		g.transform = Ep2Cemetery.house_xform() * Ep2Cemetery.yard_xform() * Transform3D(Basis.IDENTITY, Ep2Cemetery.plot(e.plot))
		_graves[e.id] = g
	(g.get_node("Mound") as Node3D).transform = Ep2Cemetery.mound_xform(Vector3.ZERO, maxf(0.05, full))
	var lying := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.09, -1.75))
	(g.get_node("Cross") as Node3D).transform = lying.interpolate_with(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 1.0)), smoothstep(0.0, 1.0, stood))


func _put(n: Node3D, p: Vector3, yaw: float) -> void:
	n.transform = Transform3D(Basis(Vector3.UP, yaw), p)


static func _wrap(body: Node3D, wide: float, long: float) -> void:
	(body.get_node("Canvas") as Node3D).scale = Vector3(wide, lerpf(1.0, 1.25, wide - 1.0), long)
	for n in ["Cord0", "Cord1", "Cord2"]:
		(body.get_node(n) as Node3D).visible = wide < 1.02 and long > 0.98


static var _canvas: ArrayMesh = null

## A man sewn in canvas: a rounded, slightly tapering length of cloth with three cords round it.
func _bundle() -> Node3D:
	var n := Node3D.new()
	n.name = "Shrouded"
	_frame.add_child(n)
	if _canvas == null:
		_canvas = _sew()
	_part(n, _canvas, Vector3.ZERO, Ep2Cemetery._mat(SHEET)).name = "Canvas"
	for i in 3:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.155
		ring.outer_radius = 0.18
		ring.rings = 14
		ring.ring_segments = 5
		var z: float = [-0.62, 0.0, 0.58][i]
		var cord: MeshInstance3D = _part(n, ring, Vector3(0.0, _girth(z).y, z), Ep2Cemetery._mat(Color(0.30, 0.22, 0.14)))
		cord.name = "Cord%d" % i
		cord.basis = Basis.from_scale(Vector3(_girth(z).x / 0.168, _girth(z).y / 0.168, 1.0)) * Basis(Vector3.RIGHT, PI * 0.5)
	return n


## Half the width and half the height of the wrapped body `z` metres toward the head.
static func _girth(z: float) -> Vector2:
	var end: float = pow(maxf(0.0, 1.0 - pow(absf(z) / 0.93, 4.0)), 0.5)
	return Vector2(0.17 + 0.07 * smoothstep(-0.4, 0.45, z) - 0.06 * smoothstep(0.55, 0.9, z), 0.12 + 0.035 * smoothstep(-0.5, 0.4, z)) * maxf(end, 0.02)


static func _sew() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: int = 18
	var cols: int = 14
	for r in rows + 1:
		var z: float = -0.93 * cos(PI * r / rows)
		var g: Vector2 = _girth(z)
		for c in cols + 1:
			var a: float = TAU * c / cols
			var crease: float = 1.0 + 0.035 * sin(a * 5.0 + z * 7.0)
			st.add_vertex(Vector3(cos(a) * g.x * crease, g.y + sin(a) * g.y * crease, z))
	for r in rows:
		for c in cols:
			var i: int = r * (cols + 1) + c
			for j in [i, i + cols + 1, i + 1, i + 1, i + cols + 1, i + cols + 2]:
				st.add_index(j)
	st.generate_normals()
	return st.commit()


# ---------------------------------------------------------------- among other people

## Nobody walks through them, and they walk through nobody: Lil Blunt is kept out of the cart and the men, the crowd goes round.
func _share_the_ground(delta: float) -> void:
	if men.is_empty():
		return
	var at_cart: Transform3D = cart_xform()
	if _room == _town and is_instance_valid(_town) and _town.get_people() != null:
		var crowd: Ep2TownPeople = _town.get_people()
		crowd.set_keep_clear("burial_cart", at_cart * Vector3(0.0, 0.0, -1.2), 1.5)
		crowd.set_keep_clear("burial_donkey", at_cart * Vector3(0.3, 0.0, 1.8), 1.1)
		for i in 2:
			crowd.set_keep_clear(CREW_IDS[i], (men[i] as Node3D).position, 0.5)
		_way_t -= delta
		if _way_t <= 0.0:
			_way_t = 0.25
			if phase in ["out", "back"]:
				crowd.make_way(at_cart.origin, Vector2(at_cart.basis.z.x, at_cart.basis.z.z), 9.0, 1.6)
			var law: Ep2TownLaw = _town.get_town_law()
			for i in 2:
				if law != null and not law._cast.any(func(c: Dictionary) -> bool: return c.id == CREW_IDS[i]):
					law._cast.append({"id": CREW_IDS[i], "node": men[i], "kind": "story", "height": float(MEN[i][1])})
	if not _room.has_method("_collide") or not bool(_room.call("has_player_control")):
		return
	var me: Vector3 = _player()
	if absf(me.y) > 1.2:
		return
	var r: float = 0.9 if _room.has_method("_on_horseback") and bool(_room.call("_on_horseback")) else 0.35
	var out: Vector3 = me
	for c: Array in [[at_cart * Vector3(0.0, 0.0, -1.9), 1.0], [at_cart * Vector3(0.0, 0.0, -0.6), 1.0], [at_cart * Vector3(0.0, 0.0, 1.0), 0.55],
			[at_cart * Vector3(0.0, 0.0, 2.2), 0.55], [(men[0] as Node3D).position, 0.3], [(men[1] as Node3D).position, 0.3]]:
		var off := Vector3(out.x - c[0].x, 0.0, out.z - c[0].z)
		if off.length() < float(c[1]) + r:
			out += (off.normalized() if off.length() > 0.01 else Vector3.RIGHT) * (float(c[1]) + r - off.length())
	if out != me:
		_room.set("_player_pos", _room.call("_collide", frame_of(_room) * out))


# ---------------------------------------------------------------- saving

func snapshot() -> Dictionary:
	var rows: Array = []
	for e: Dictionary in ledger:
		rows.append({"id": e.id, "at": _row(e.at), "yaw": e.yaw, "stain": _row(e.stain), "stage": e.stage, "age": minf(e.age, WAIT_S), "plot": e.plot,
			"via": (e.via as Array).map(_row)})
	return {"version": 1, "dead": rows, "phase": phase, "s": s, "t": t, "target": target, "way": Array(way).map(_row), "swerve": swerve}


static func _row(p: Vector3) -> Array:
	return [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)]


static func _vec(v: Variant) -> Vector3:
	if not v is Array or v.size() != 3:
		return Vector3.INF
	for n in v:
		if not (n is int or n is float) or not is_finite(float(n)) or absf(float(n)) > 10000.0:
			return Vector3.INF
	return Vector3(v[0], v[1], v[2])


## Takes up a save. Anything unreadable is left out; with an unreadable job the crew is at home.
func restore(data: Variant) -> void:
	clear()
	if not data is Dictionary or data.get("version") != 1 or not data.get("dead") is Array:
		return
	var plots: Dictionary = {}
	for row: Variant in (data.dead as Array).slice(0, Ep2Cemetery.PLOTS):
		if not row is Dictionary or not row.get("id") is String or not row.get("stage") in STAGES or not entry(row.id).is_empty():
			continue
		var where: Vector3 = _vec(row.get("at"))
		var stain: Vector3 = _vec(row.get("stain"))
		var plot: int = SaveSafe.to_int(row.get("plot"), -1)
		if where == Vector3.INF or stain == Vector3.INF or plot < 0 or plot >= Ep2Cemetery.PLOTS or plots.has(plot):
			continue
		plots[plot] = true
		var via: Array = (row.get("via", []) as Array).map(_vec) if row.get("via") is Array else []
		ledger.append({"id": row.id, "at": where, "yaw": SaveSafe.to_float(row.get("yaw"), 0.0), "stain": stain, "stage": row.stage,
			"age": clampf(SaveSafe.to_float(row.get("age"), 0.0), 0.0, WAIT_S), "stop": _stop_for(where, SaveSafe.to_float(row.get("yaw"), 0.0)),
			"via": via.filter(func(p: Vector3) -> bool: return p != Vector3.INF).slice(0, 2), "plot": plot})
	phase = str(data.get("phase", "home"))
	s = clampf(SaveSafe.to_float(data.get("s"), 2.0 * AXLE), 0.0, length())
	t = clampf(SaveSafe.to_float(data.get("t"), 0.0), 0.0, 600.0)
	swerve = clampf(SaveSafe.to_float(data.get("swerve"), 0.0), 0.0, SWERVE)
	target = str(data.get("target", ""))
	for p: Variant in (data.get("way") as Array).slice(0, 256) if data.get("way") is Array else []:
		if _vec(p) != Vector3.INF:
			way.append(_vec(p))
	var busy: bool = phase in ["collect", "bury"]
	if phase not in PHASES or (busy and (entry(target).is_empty() or way.size() < 2)):
		for e: Dictionary in ledger:
			if e.stage == "aboard":
				e.stage = "shrouded"
		phase = "home"
		s = 2.0 * AXLE
		t = 0.0
		busy = false
	if not busy:
		target = ""


## A town built afresh: its dead are dead in it still, their blood is where it was, and who has been fetched is gone from it.
func enter_town(town: Node) -> void:
	_town = town
	if int(town._beat) < int(town.Beat.LOOT):                      # the story is before the draw again: the stranger has not died yet
		_strike("town_stranger")
	for e: Dictionary in ledger:
		if str(e.id).begins_with("road_"):
			continue
		Ep2BloodFx.pool(town._visuals, Vector3(e.stain.x, _floor(e.stain), e.stain.z), 0.62, 0.01)
		var folk: Ep2TownFolk = null
		if str(e.id).begins_with("town_"):
			var p: Ep2TownPeople.Person = town.get_people().person(str(e.id).trim_prefix("town_")) if town.get_people() != null else null
			folk = p.folk if p != null else (town.get_opponent() if e.id == "town_stranger" else null)
		if folk == null:
			continue
		folk.corpse_pool = false
		folk.fall_dead()
		if e.stage == "down":
			folk.place(e.at)
			folk.rotation.y = float(e.yaw) - PI
			folk.facing = folk.rotation.y
			for i in 30:
				folk.step(0.1)
			_bodies[e.id] = folk
		else:
			folk.visible = false


## The depot's crew is built after its town: its dead are taken off the shift as soon as it is there.
func settle_yard(loss: RefCounted) -> void:
	var any: bool = false
	for job in loss.jobs():
		var m: Node3D = loss.body(job)
		if m.down == "" and not entry("yard_" + str(m.id)).is_empty():
			m.down = "dead"
			any = true
	if any:
		loss.put_right()


## A road built afresh has its clerk, its officer and its guards alive at their posts.
func enter_road() -> void:
	for e: Dictionary in ledger.duplicate():
		if str(e.id).begins_with("road_"):
			_strike(e.id)


func _strike(who: String) -> void:
	var e: Dictionary = entry(who)
	if e.is_empty():
		return
	ledger.erase(e)
	_bodies.erase(who)
	for kept: Dictionary in [_bundles, _graves]:
		if kept.has(who):
			(kept[who] as Node).queue_free()
			kept.erase(who)
	if target == who:
		target = ""
		_go("turn_far" if phase == "bury" else "out")


func clear() -> void:
	if is_instance_valid(_frame):
		_frame.queue_free()
	_frame = null
	cart = null
	men.clear()
	_iks.clear()
	_bundles.clear()
	_graves.clear()
	_bodies.clear()
	ledger.clear()
	_town = null
	_room = null
	_yard_of = null
	phase = "home"
	s = 2.0 * AXLE
	t = 0.0
	target = ""
	way = PackedVector3Array()
	swerve = 0.0
	held_up = 0.0
	_drawn = [Vector3.INF, Vector3.INF]
