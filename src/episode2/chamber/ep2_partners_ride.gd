extends Node3D
## Rich and Utah on their own horses, in the house frame. They ride down the auction road once the gang has robbed the hall, hear from
## Lil Blunt at the rail what happened, and go after Jack Hammer on either side of him, shooting at the gang.
## The road calls `arrive` every frame until he mounts; Hammer's gang (ep2_elite_ride.gd) calls `ride` during the chase.
const Gait := preload("res://src/episode2/actors/ep2_horse_gait.gd")
const RideGun := preload("res://src/episode2/actors/ep2_ride_gun.gd")
const HOOVES := "res://src/episode2/extras/audio/town/horse_hooves_loop.ogg"
const TOMMY := Ep2DockGunner.TOMMY_MODEL
## Where each waits for him by the rail, and his height. Utah's lane on the chase, and how far ahead of Lil Blunt he rides.
const MEN := {
	"rich": {"spot": Vector3(1.3, 0.0, -20.0), "height": 1.80, "range": 46.0, "sound": "win"},
	"utah": {"spot": Vector3(-1.3, 0.0, -21.8), "height": 1.85, "lane": -3.85, "lead": 4.2, "range": 34.0, "sound": "tommy"},
}
const ROAD_IN := 72.0                         # metres from where they come into sight of the grounds to the rail
const IN_S := 30.0                            # they take this long over it while he cannot see them
const IN_SPEED := Vector2(2.4, 7.2)           # slowest on the way in, and the canter he sees them come at
const REIN_IN := 1.7                          # m/s2
const ROOM_M := 3.4                           # they stop this short of a man on foot in their way
const SIGHT_M := 80.0                         # further off than this they are only dust on the road
const TALK_M := 14.0
const TALK := [["rich", "RICH: Lil Blunt! We heard word Jack Hammer's men were fixing to rob the auction.", 3.6],
	["utah", "UTAH: Tell me we're not too late.", 1.9],
	["", "LIL BLUNT: You're late, boys. They took the week's lot, and Hammer's riding for the train.", 3.9]]
const JOIN := [["utah", "UTAH: Is that Renegade's gold coat on you? Bitcoin and all?", 2.7], ["rich", "RICH: Then we ride with you. Let's go get him.", 2.3]]
const JOIN_AT := 14.0                         # metres up the gang's track where the way from the rail has joined it
const WAY := {"rich": [Vector3(6.0, 0, -15.5), Vector3(16.0, 0, -8.0), Vector3(24.0, 0, 3.0)], "utah": [Vector3(3.4, 0, -15.5), Vector3(11.5, 0, -6.5), Vector3(14.6, 0, 2.5)]}
const TOP := 14.5
const SIDESTEP := 2.2
const BEHIND := 4.0
const CROSS_AT := Vector3(150.0, 173.0, 196.0)        # metres up the road: Rich drops back, crosses over, comes up again
## Shooting.
const KILLS := 2                              # men the two of them drop in one ride, together
const HIT := {"rich": 0.42, "utah": 0.08}     # of their rounds, while there are kills left
const SAFE_KILLS := ["BlackSuit", "RiverRider", "RiverVeteran", "hammer_outlaw", "Wagon1", "Wagon2"]     # the two Tommy men are left to Lil Blunt
const FIRST_KILL_S := 9.0                     # seconds into the ride
const KILL_GAP_S := 6.0
const LEVER_S := 1.35
const BURST := 5
const BURST_GAP := 0.095
const BETWEEN_BURSTS := 1.9
const CLEAR_OF_MATE := 1.15                   # metres a round keeps from Lil Blunt and the other partner

enum Part { AWAY, IN, TALK, AGREED, RIDING }

var gang: Node3D
var part: int = Part.AWAY
var men: Dictionary = {}                      # "rich"/"utah" -> what _mount made, and how he moves
var said: Array[String] = []                  # gate-readable: every line spoken, in order
var seen_at: float = -1.0                     # gate-readable: seconds after the film when Lil Blunt first saw them...
var seen_speed: float = 0.0                   # ...how fast they came then
var seen_left: float = 0.0                    # ...and how far they still had to go
var heard_at: float = -1.0
var shots: Array = []                         # gate-readable: [who, at whom, metres up the road, hit]
var kills: int = 0
var ride_s: float = 0.0
var _t: float = 0.0
var _line: int = -1
var _line_left: float = 0.0
var _joined: int = -1
var _last_kill: float = -100.0
var _eye := Vector3.ZERO
var _pace: float = 0.0                        # Lil Blunt's, m/s
var _was: float = NAN                         # ...and his metres up the road a frame ago
var _rng := RandomNumberGenerator.new()


## Both men on their horses, out of sight, one piece at a time. Awaited inside the gang's sliced build.
func build(owner_gang: Node3D) -> void:
	gang = owner_gang
	_rng.seed = 1888
	for who in MEN:
		var spec: Dictionary = MEN[who]
		var path: String = Ep2Extras.RICH if who == "rich" else Ep2Extras.UTAH
		var made: Dictionary = await gang.mount_up(path, who, Ep2HorseCoat.PARTNERS[who], spec.height)
		if made.is_empty():
			men.clear()
			return
		(made.pair as Node3D).reparent(self)
		(made.pair as Node3D).name = str(who).capitalize()
		made.man.name = str(who).capitalize() + "Man"
		if who == "utah":
			await Ep2Slice.warm(TOMMY)
		var arm: SkeletonModifier3D = RideGun.give(made.man, Ep2ArmoryState.WIN, {}, _tommy() if who == "utah" else null)
		if arm == null:
			men.clear()
			return
		made.merge({"who": who, "arm": arm, "s": 0.0, "lane": 0.0, "way": null, "u": 0.0, "cool": 1.0 + men.size() * 0.7, "burst": 0, "target": {}, "look": 0.0,
			"hooves": _hooves(made.pair), "blown": false})
		made.pair.position = _in_from(who)
		made.pair.rotation = Vector3.ZERO
		made.pair.visible = false
		Gait.drive(made.anim, 0.0)
		men[who] = made
		if Ep2Slice.due(): await Ep2Slice.next()


func ready_to_come() -> bool:
	return men.size() == MEN.size()


static func _in_from(who: String) -> Vector3:
	return (MEN[who].spot as Vector3) - Vector3(0, 0, ROAD_IN)


func _tommy() -> Node3D:
	var root := Node3D.new()
	root.name = "UtahThompson"
	var k: float = Ep2DockGunner.TOMMY_SCALE
	var model := (load(TOMMY) as PackedScene).instantiate() as Node3D
	model.transform = Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3.ONE * k), Vector3(0.0, 0.095 - Ep2DockGunner.TOMMY_BORE_Y * k, Ep2DockGunner.TOMMY_GRIP_X * k))
	root.add_child(model)
	root.set_meta("muzzle", (Ep2DockGunner.TOMMY_GRIP_X - Ep2DockGunner.TOMMY_MUZZLE_X) * k)
	return root


func _hooves(on: Node3D) -> AudioStreamPlayer3D:
	var v := AudioStreamPlayer3D.new()
	v.name = "Hooves"
	v.bus = "SFX"
	v.unit_size = 14.0
	v.max_distance = 130.0
	v.volume_db = -4.0
	if Ep2Extras.has(HOOVES):
		var loop: AudioStream = (load(HOOVES) as AudioStream).duplicate()
		if loop is AudioStreamOggVorbis:
			(loop as AudioStreamOggVorbis).loop = true
		v.stream = loop
	on.add_child(v)
	return v


# --- down the road to the hall -------------------------------------------------------------------------------------------

## One frame before the chase. `look`: where Lil Blunt's view goes (flat). `outside`: he is out of the hall.
func arrive(room: AuctionRoadChamber, here: Vector3, look: Vector3, outside: bool, dt: float) -> void:
	if not ready_to_come() or part == Part.RIDING:
		return
	if part == Part.AWAY:
		part = Part.IN
		_t = 0.0
		for who in men:
			men[who].pair.visible = true
			men[who].speed = IN_SPEED.x
	_t += dt
	_eye = here * Vector3(1, 0, 1) + Vector3.UP * 1.6
	var near: float = INF
	var still := true
	for who in men:
		var m: Dictionary = men[who]
		_ride_in(m, here, dt)
		near = minf(near, _flat(m.pair.position).distance_to(_flat(here)))
		still = still and m.speed < 2.6
		_gaze(m, here)
	if seen_at < 0.0 and in_sight(here, look):
		seen_at = _t
		seen_speed = men.rich.speed
		seen_left = _left(men.rich)
	match part:
		Part.IN:
			if outside and near < TALK_M and still and _free_to_talk(room):
				part = Part.TALK
				_line = -1
				_line_left = 0.0
		Part.TALK:
			_line_left -= dt
			if _line_left <= 0.0:
				_line += 1
				if _line >= TALK.size():
					part = Part.AGREED
				else:
					_line_left = _say(room, TALK[_line])


## He has told them, so he may mount up.
func told() -> bool:
	return not ready_to_come() or part >= Part.AGREED


## Nobody else is speaking to Lil Blunt: Renegade has finished with the coat.
func _free_to_talk(room: AuctionRoadChamber) -> bool:
	var coat := Ep2CoatHandover.of(room)
	return not coat.speaking() and (room.armory.gold_coat or room.house().renegade == null or room.house().renegade.dead)


func _say(room: AuctionRoadChamber, line: Array) -> float:
	said.append(line[1])
	var seconds: float = room._caption(line[1], line[2])
	if not Ep2Speech.voiced(Ep2Speech.line_id(line[1])):
		room._hud.toast(line[1], line[2], Ep2FpsHud.Token.NONE, true)
	return seconds


func _left(m: Dictionary) -> float:
	return maxf(0.0, (MEN[m.who].spot as Vector3).z - m.pair.position.z)


func _ride_in(m: Dictionary, here: Vector3, dt: float) -> void:
	var left: float = _left(m)
	var pair: Node3D = m.pair
	var goal: float = clampf(left / maxf(IN_S - _t, 0.1), IN_SPEED.x, IN_SPEED.y) if seen_at < 0.0 else IN_SPEED.y
	goal = minf(goal, sqrt(2.0 * REIN_IN * maxf(0.0, left - 0.05)))
	var off: Vector3 = here - pair.position
	if absf(off.x) < 1.3 and off.z > -1.0 and off.z < 12.0:
		goal = minf(goal, sqrt(2.0 * REIN_IN * maxf(0.0, off.z - ROOM_M)))
	m.speed = move_toward(m.speed, goal, dt * (3.0 if goal < m.speed else 2.2))
	if m.speed < 0.05 and left < 0.2:
		m.speed = 0.0
	pair.position.z += minf(m.speed * dt, left)
	_gait(m, dt)


func _gait(m: Dictionary, dt: float) -> void:
	Gait.drive(m.anim, m.speed)
	m.seat.run = smoothstep(2.0, 8.0, m.speed)
	m.arm.step(dt)
	var v: AudioStreamPlayer3D = m.hooves
	if v.stream != null and v.is_inside_tree():
		if m.speed > 0.5 and not v.playing:
			v.play()
		elif m.speed <= 0.5 and v.playing:
			v.stop()
		v.pitch_scale = clampf(0.62 + m.speed * 0.05, 0.65, 1.25)
	if heard_at < 0.0 and m.speed > 0.5 and v.stream != null and (m.pair.position as Vector3).distance_to(_eye) < v.max_distance:
		heard_at = _t


## He looks at Lil Blunt while they are near each other and not at a gallop.
func _gaze(m: Dictionary, here: Vector3) -> void:
	var near: bool = _flat(m.pair.position).distance_to(_flat(here)) < 24.0
	m.seat.gaze = m.pair.transform.affine_inverse() * (here * Vector3(1, 0, 1) + Vector3.UP * 1.55) if near else Vector3.INF


static func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


## Could a man at `here` looking along `look` see either of them: in front of him, with no wall of the hall between.
func in_sight(here: Vector3, look: Vector3) -> bool:
	for who in men:
		var at: Vector3 = men[who].pair.position
		var to: Vector3 = _flat(at - here)
		if to.length() < SIGHT_M and to.normalized().dot(_flat(look).normalized()) > 0.70 and open_to(here, at):
			return true
	return false


## From inside only the front door is open to the road; from outside the hall itself is in the way.
static func open_to(here: Vector3, at: Vector3) -> bool:
	var half: float = Ep2AuctionHouse.W * 0.5
	if here.z > Ep2AuctionHouse.Z0 and here.z < Ep2AuctionHouse.Z1 and absf(here.x) < half:
		var k: float = (here.z - Ep2AuctionHouse.Z0) / maxf(here.z - at.z, 0.01)
		return k <= 1.0 and absf(lerpf(here.x, at.x, k)) < Ep2AuctionHouse.DOOR_W * 0.5
	return not AABB(Vector3(-half, -1, Ep2AuctionHouse.Z0), Vector3(half * 2.0, 4, Ep2AuctionHouse.Z1 - Ep2AuctionHouse.Z0)).intersects_segment(_flat(here), _flat(at))


## They are with him already (a saved game): both stand where they wait, and everything has been said but the last words.
func stand_with_him() -> void:
	if not ready_to_come():
		return
	part = Part.AGREED
	seen_at = 0.0
	_joined = JOIN.size()
	for who in men:
		men[who].pair.visible = true
		men[who].pair.position = MEN[who].spot


## `p` moved out of both standing horses, for a man on foot. House frame.
func keep_off(p: Vector3) -> Vector3:
	if part == Part.RIDING:
		return p
	for who in men:
		var pair: Node3D = men[who].pair
		if not pair.visible:
			continue
		var l: Vector3 = pair.transform.affine_inverse() * p
		var on := Vector3(0.0, l.y, clampf(l.z, -0.95, 1.05))
		var off: Vector3 = _flat(l - on)
		if off.length() < 0.78:
			p = pair.transform * (on + (off.normalized() if off.length() > 0.01 else Vector3.RIGHT) * 0.78)
	return p


# --- after Jack Hammer ---------------------------------------------------------------------------------------------------

## They see the coat on him and say they ride with him. The road calls it while he is in the saddle. True once, when they have joined him.
func join(room: AuctionRoadChamber, dt: float) -> bool:
	if not ready_to_come() or _joined >= JOIN.size() or Ep2CoatHandover.of(room).speaking():
		return false
	_line_left -= dt
	if _line_left > 0.0:
		return false
	_joined += 1
	if _joined == 0 and not room.armory.gold_coat:
		_joined = 1
	if _joined < JOIN.size():
		_line_left = _say(room, JOIN[_joined])
	return _joined == JOIN.size() - 1


## Both horses, as marks() gives the gang's.
func places() -> Array:
	return men.values().map(func(m: Dictionary) -> Dictionary: return {"space": m.pair})


## Somebody for the gang to shoot past.
func someone(n: int) -> Node3D:
	return null if part != Part.RIDING or men.is_empty() else men[men.keys()[n % men.size()]].pair


func ride(here: Vector3, player_s: float, dt: float) -> void:
	if not ready_to_come():
		return
	if part != Part.RIDING:
		part = Part.RIDING
		ride_s = 0.0
		for who in men:
			_lay_way(men[who])
			men[who].seat.gaze = Vector3.INF
			men[who].pair.visible = true
	ride_s += dt
	_eye = here * Vector3(1, 0, 1) + Vector3.UP * 2.1
	var his: Vector2 = gang.along(here)
	if player_s < 1.0:
		his = Vector2(-_flat(here).distance_to(gang.track.sample_baked(0.0)), 0.0)
	if not is_nan(_was) and dt > 0.0:
		_pace = lerpf(_pace, clampf((his.x - _was) / dt, 0.0, TOP), minf(1.0, dt * 10.0))
	_was = his.x
	var around: Array = gang.bodies()
	around.append({"node": null, "s": his.x, "lane": his.y, "half": 0.5, "front": 1.4, "back": 1.4, "way": 1.0})
	for who in men:
		var m: Dictionary = men[who]
		_keep_up(m, his, around + _other(who), here, dt)
		_gait(m, dt)
		_fight(m, player_s, dt)


func _other(who: String) -> Array:
	var o: Dictionary = men["utah" if who == "rich" else "rich"]
	return [{"node": o.pair, "s": o.s, "lane": o.lane, "half": 0.42, "front": 1.3, "back": 1.3, "way": 1.0}]


## From where he stands to his place on the gang's road.
func _lay_way(m: Dictionary) -> void:
	var c := Curve3D.new()
	c.bake_interval = 0.2
	var pts: Array = [_flat(m.pair.position)] + WAY[m.who] + [gang._point(JOIN_AT, _place_for(m.who, 0.0).x)]
	for i in pts.size():
		var before: Vector3 = pts[maxi(i - 1, 0)]
		var after: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var on: Vector3 = (after - before).normalized() if i > 0 else Vector3.BACK
		c.add_point(pts[i], on * -before.distance_to(pts[i]) / 3.0, on * after.distance_to(pts[i]) / 3.0)
	m.way = c
	m.u = 0.0
	m.lane = _place_for(m.who, 0.0).x
	m.s = JOIN_AT - c.get_baked_length()


## [lane, metres ahead of Lil Blunt] he wants while Lil Blunt is `up` metres up the road.
## Rich keeps wide of Hammer's men until they have come through and rides outside them. Past the cemetery the men pull up in the road
## and the left side is kerbed: he crosses behind Lil Blunt and both come in on the open right side.
func _place_for(who: String, up: float) -> Vector2:
	if who == "utah":
		return Vector2(MEN.utah.lane, MEN.utah.lead) if up < CROSS_AT.y else Vector2(-6.3, 1.5)
	if up < 104.0:
		return Vector2(8.0, 4.5)
	if up < 124.0:
		return Vector2(5.7, 3.2)
	if up < CROSS_AT.x:
		return Vector2(3.6, -0.2)
	if up < CROSS_AT.y:
		return Vector2(0.0, -8.0)
	return Vector2(-4.0, -8.0 if up < CROSS_AT.z else -1.0)


func _keep_up(m: Dictionary, his: Vector2, around: Array, here: Vector3, dt: float) -> void:
	var spot: Vector2 = _place_for(m.who, his.x)
	var want_lane: float = spot.x
	var want_s: float = his.x + spot.y
	var on_way: bool = m.way != null
	if on_way:
		want_s = minf(want_s, his.x - BEHIND)         # Lil Blunt leads off from the rail
	var lane: float = gang._room(m.s, want_lane) if not on_way else want_lane
	if not on_way:
		lane = _free_lane(m, lane, around)
	want_s = minf(want_s, _behind(m, lane, around))
	var goal: float = clampf(_pace + (want_s - m.s) * 1.5, 0.0, TOP)
	if on_way:
		goal = minf(goal, lerpf(3.0, TOP, smoothstep(0.0, 1.2, ride_s)))
		var ahead: Vector3 = m.pair.transform.affine_inverse() * here
		if ahead.z > 0.0 and ahead.z < 5.5 and absf(ahead.x) < 1.6:
			goal = minf(goal, maxf(0.0, (ahead.z - 2.9) * 4.0))
	m.speed = move_toward(m.speed, goal, dt * (11.0 if goal < m.speed else 6.5))
	m.s += m.speed * dt
	if not on_way and not m.get("held", false):
		m.lane = move_toward(m.lane, lane, dt * minf(SIDESTEP, m.speed * 0.35))
	_stand(m, dt)


func _stand(m: Dictionary, _dt: float) -> void:
	var pair: Node3D = m.pair
	var next: Vector3
	if m.way != null:
		m.u = m.s - JOIN_AT + (m.way as Curve3D).get_baked_length()
		if m.u < (m.way as Curve3D).get_baked_length():
			next = (m.way as Curve3D).sample_baked(m.u)
		else:
			m.way = null
			next = gang._point(m.s, m.lane)
	else:
		next = gang._point(m.s, m.lane)
	var move: Vector3 = next - pair.position
	if move.length_squared() > 0.00001:
		pair.rotation.y = atan2(move.x, move.z)
	pair.position = next


## The lane he can move to now: his own if nobody rides between, else where he is.
func _free_lane(m: Dictionary, want: float, around: Array) -> float:
	for b in around:
		if b.node == m.pair:
			continue
		var lo: float = minf(m.lane, want) - 0.42 - float(b.half) - 0.2
		var hi: float = maxf(m.lane, want) + 0.42 + float(b.half) + 0.2
		if b.lane > lo and b.lane < hi and m.s + 1.3 > b.s - float(b.back) - 0.7 and m.s - 1.3 < b.s + float(b.front) + 0.7 \
				and absf(float(b.lane) - want) <= absf(float(b.lane) - float(m.lane)):
			return m.lane
	return want


## How far up the road he may be: behind whoever is ahead of him in the strip he rides in or is moving to.
func _behind(m: Dictionary, lane: float, around: Array) -> float:
	var most: float = INF
	for b in around:
		if b.node == m.pair or float(b.way) < 0.0 or b.s + float(b.front) < m.s - 1.3 or (b.node == null and m.way != null):
			continue
		var wide: float = 0.42 + float(b.half) + 0.22
		if absf(float(b.lane) - float(m.lane)) < wide or absf(float(b.lane) - lane) < wide:
			most = minf(most, b.s - float(b.back) - 1.3 - 0.7)
	return most


# --- shooting ------------------------------------------------------------------------------------------------------------

func _fight(m: Dictionary, player_s: float, dt: float) -> void:
	m.cool -= dt
	m.look -= dt
	var quiet: bool = gang.hold_fire or m.way != null or player_s > gang.LAST_SHOT or (player_s > gang.QUIET.x - 12.0 and player_s < gang.QUIET.y)
	if m.look <= 0.0 or quiet or (not m.target.is_empty() and not is_instance_valid(m.target.man)):
		m.look = 0.25
		m.target = {} if quiet else _pick(m)
	else:
		_refresh(m)
	if m.target.is_empty():
		m.arm.want = 0.0
		m.burst = 0
		return
	m.arm.target = m.pair.transform.affine_inverse() * ((m.target.at as Vector3) + Vector3.UP * 0.42)
	m.arm.want = 1.0
	if m.cool > 0.0 or m.arm.raised < 0.97 or not m.arm.can_aim():
		return
	_fire(m, player_s)


func _refresh(m: Dictionary) -> void:
	for t in gang.marks():
		if not m.target.is_empty() and t.name == m.target.name:
			m.target = t if _reachable(m, t) else {}
			return
	m.target = {}


func _pick(m: Dictionary) -> Dictionary:
	var best: Dictionary = {}
	var nearest: float = INF
	for t in gang.marks():
		if t.name == "Wagon0" or not _reachable(m, t):
			continue
		var far: float = (t.at as Vector3).distance_to(m.pair.position)
		if not m.target.is_empty() and t.name == m.target.name:
			far -= 8.0                            # he stays on a man he is already aiming at
		if far < nearest:
			nearest = far
			best = t
	return best


## In range, on the side his arm can turn to, and with nobody of theirs and no carriage on the line.
func _reachable(m: Dictionary, t: Dictionary) -> bool:
	var from: Vector3 = m.pair.position + Vector3.UP * 2.1
	var at: Vector3 = (t.at as Vector3) + Vector3.UP * 0.42
	var far: float = from.distance_to(at)
	if far > float(MEN[m.who].range) or far < 2.2 or gang._blocked(from, at):
		return false
	var l: Vector3 = m.pair.transform.affine_inverse() * at
	var b: float = atan2(l.x, l.z)
	if b > RideGun.LEFT_REACH or b < -2.4:
		return false
	for mate in [_eye, men["utah" if m.who == "rich" else "rich"].pair.position + Vector3.UP * 2.1]:
		if Geometry3D.get_closest_point_to_segment(mate, from, at).distance_to(mate) < CLEAR_OF_MATE:
			return false
	return true


func _fire(m: Dictionary, player_s: float) -> void:
	var t: Dictionary = m.target
	var from: Vector3 = m.pair.transform * m.arm.muzzle()
	var at: Vector3 = (t.at as Vector3) + Vector3.UP * 0.42
	if gang._blocked(from, at):
		return
	if m.who == "rich":
		m.arm.kick = 1.0
		m.cool = LEVER_S * _rng.randf_range(0.9, 1.25)
	else:
		m.arm.kick = 0.35
		m.burst += 1
		m.cool = BURST_GAP
		if m.burst >= BURST:
			m.burst = 0
			m.cool = BETWEEN_BURSTS * _rng.randf_range(0.8, 1.3)
	gang.boom(from, MEN[m.who].sound)
	var home: bool = _rng.randf() < float(HIT[m.who]) and kills < KILLS and t.name in SAFE_KILLS and ride_s > FIRST_KILL_S and ride_s - _last_kill > KILL_GAP_S
	shots.append([m.who, t.name, player_s, home])
	if home:
		kills += 1
		_last_kill = ride_s
		m.target = {}
		gang.drop(t, at, at - from)
