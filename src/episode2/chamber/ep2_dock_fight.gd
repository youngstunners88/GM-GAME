class_name Ep2DockFight
extends Node
## Rich and Utah fighting for the Shipment from the lower dock while it comes down the last stretch. Each has his own gun, his own turns
## at standing, kneeling, loading and moving, and his own time. Most of their rounds only strike the water by the target: they drop
## KILLS at most in one attempt and pay nobody. When the last gate is clear they walk back to where they wait and sling their guns.
## The river room owns one: it arms each man as he is built, and asks `wants` / `step_man` while they wait on the dock.
const KILLS := 3                             # bears and men the two of them drop in one attempt, together
const WOUNDS := 4                            # bears they only wound
const LOOK_EVERY := 0.25
const CLEAR_S := 2.5                         # nothing to shoot at for this long after the gate is clear: it is over
const STAND_DOWN_MAX := 14.0
const AIM_RATE := 1.7                        # rad/s his chest follows a target
const TWIST_MAX := 0.48                      # rad from the waist; past it he turns his feet
const ON_TARGET := 0.045                     # rad between the barrel and the target when he fires
const PITCH_LIMIT := Vector2(-0.45, 0.30)
const POSTS := {"rich": [RiverCoverChamber.RICH_WATCH, Vector3(0.30, 0.0, -0.90)], "utah": [RiverCoverChamber.UTAH_CRANE, Vector3(2.05, 0.0, -2.05)]}
const PACE := {"rich": 1.35, "utah": 1.2}
const RANGE := {"rich": 95.0, "utah": 62.0}
const HIT := {"rich": 0.30, "utah": 0.07}    # of his rounds, while there are hits left
## Turns: ["fire", stance, shots or bursts], ["load", s], ["ready", s], ["go", post].
const TURNS := {
	"rich": [["fire", "Stand", 2], ["ready", 0.9], ["go", 1], ["fire", "Kneel", 3], ["load", 1.9], ["fire", "Stand", 2], ["ready", 1.3], ["go", 0], ["fire", "Stand", 3], ["load", 1.6]],
	"utah": [["ready", 1.1], ["go", 1], ["fire", "Kneel", 3], ["load", 2.2], ["fire", "Kneel", 2], ["ready", 0.8], ["fire", "Stand", 2], ["go", 0], ["fire", "Stand", 2], ["ready", 1.5]],
}
const CLIPS := {"Stand": Ep2DockGunner.STAND, "Kneel": Ep2DockGunner.KNEEL}
const LEVER_S := 1.35                        # between two Winchester rounds
const BURST := 5
const BURST_GAP := 0.095
const BETWEEN_BURSTS := 1.25

var room: RiverCoverChamber = null
var men: Dictionary = {}                     # "rich"/"utah" -> Ep2DockGunner
var kills: int = 0
var wounds: int = 0
## Evidence (tests): what each man has done this attempt, and the barrel's worst angle off the target as he fired.
var done: Dictionary = {}
var worst_aim: float = 0.0
var _act: Dictionary = {}                    # key -> {turn, t, left, cool, target, look_t, home, burst}
var _quiet_t: float = 0.0
var _down_t: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	name = "DockFight"
	_rng.seed = 1886


## Puts his gun on `folk`'s back. Await it from a build step.
func arm(folk: Ep2TownFolk, key: String) -> void:
	men.erase(key)
	_act.erase(key)
	var g: Ep2DockGunner = null
	if key == "rich":
		g = await Ep2DockGunner.arm(room, folk, key, Ep2ArmoryState.WIN, deg_to_rad(20.0), Vector3(-0.10, 1.06, -0.20))
	else:
		g = await Ep2DockGunner.arm(room, folk, key, Ep2ArmoryState.TOMMY, deg_to_rad(28.0), Vector3(-0.11, 1.10, -0.25))
	if g != null and is_instance_valid(folk):
		men[key] = g


## The gate begins again: what they may still hit is counted afresh. A man still fighting stands down by himself and comes back to it.
func reset_attempt() -> void:
	kills = 0
	wounds = 0
	done = {}
	worst_aim = 0.0


func _folk(key: String) -> Ep2TownFolk:
	return (men[key] as Ep2DockGunner).folk


func _live() -> bool:
	return room._beat == RiverCoverChamber.Beat.RUN and room._gate == 2


## Both guns are on their backs and both men are where they wait.
func clear() -> bool:
	return _act.is_empty() and men.values().all(func(g: Ep2DockGunner) -> bool: return g.slung())


## He waits on the dock with his gun slung: is there something to fight?
func wants(key: String) -> bool:
	return men.has(key) and _live() and not room._gate_cleared and not _pick(key, _folk(key).global_position).is_empty()


func start(key: String) -> void:
	_act[key] = {"turn": -1, "t": 0.0, "left": 0, "cool": 0.0, "target": {}, "look_t": 0.0, "home": false, "burst": 0, "drawn": false}
	_down_t = 0.0
	(men[key] as Ep2DockGunner).draw()


## The straps and the guns, every frame both men are out.
func tick(delta: float) -> void:
	for key in men:
		if _folk(key).visible:
			(men[key] as Ep2DockGunner).step(delta)
	_quiet_t = _quiet_t + delta if room._gate_cleared and _pick("rich", RiverCoverChamber.DOCK_DECK).is_empty() else 0.0
	if not _act.is_empty() and not _live():
		_down_t += delta


func _over() -> bool:
	return not _live() or _quiet_t > CLEAR_S


## One frame of his fight, his own step included. True when he is back where he waits with the gun slung.
func step_man(key: String, delta: float) -> bool:
	var g: Ep2DockGunner = men[key]
	var folk: Ep2TownFolk = g.folk
	var a: Dictionary = _act[key]
	a["t"] += delta
	a["cool"] = maxf(0.0, float(a["cool"]) - delta)
	if _down_t > STAND_DOWN_MAX:
		folk.stop()
		folk.place(room._on_dock(POSTS[key][0]))
		Ep2DockGait.use(folk, "DockWalk")
		g.stow_now()
	elif g.in_hands():
		if not bool(a["drawn"]):
			a["drawn"] = true
			folk.walk_clip = Ep2DockGunner.WALK
			_next_turn(key, a)
		if _over() and not bool(a["home"]):
			a["home"] = true
			a["turn"] = -1
		if bool(a["home"]):
			_level(g, delta)
			if room._folk_walk(folk, room._on_dock(POSTS[key][0]), PACE[key]):
				folk.face_point(room._shipment_at())
				if _face(folk, g, room._shipment_at()):
					Ep2DockGait.use(folk, "DockWalk")
					g.stow()
		else:
			_turn(key, g, folk, a, delta)
	folk.step(delta)
	if g.slung() and (bool(a["home"]) or _down_t > STAND_DOWN_MAX or _over()):
		_act.erase(key)
		return true
	return false


func _next_turn(key: String, a: Dictionary) -> void:
	var turns: Array = TURNS[key]
	a["turn"] = (int(a["turn"]) + 1) % turns.size()
	a["t"] = 0.0
	a["burst"] = 0
	var now: Array = turns[a["turn"]]
	a["left"] = int(now[2]) if str(now[0]) == "fire" else 0
	var tally: Dictionary = done.get_or_add(key, {})
	var label: String = str(now[1]) if str(now[0]) == "fire" else str(now[0])
	tally[label] = int(tally.get(label, 0)) + 1


func _turn(key: String, g: Ep2DockGunner, folk: Ep2TownFolk, a: Dictionary, delta: float) -> void:
	var now: Array = TURNS[key][a["turn"]]
	a["look_t"] = float(a["look_t"]) - delta
	if float(a["look_t"]) <= 0.0:
		a["look_t"] = LOOK_EVERY
		a["target"] = _keep_or_pick(key, folk.global_position, a["target"])
	match str(now[0]):
		"go":
			_level(g, delta)
			if room._folk_walk(folk, room._on_dock(POSTS[key][int(now[1])]), PACE[key]):
				_next_turn(key, a)
		"ready":
			_level(g, delta)
			_face(folk, g, room._shipment_at())
			if float(a["t"]) >= float(now[1]):
				_next_turn(key, a)
		"load":
			_level(g, delta)
			folk.hold_clip(Ep2DockGunner.DUCK)
			if float(a["t"]) >= float(now[1]):
				_next_turn(key, a)
		"fire":
			_fire_turn(key, g, folk, a, CLIPS[str(now[1])], delta)


func _level(g: Ep2DockGunner, delta: float) -> void:
	g.aim.pitch = move_toward(g.aim.pitch, 0.0, AIM_RATE * 0.6 * delta)
	g.aim.yaw = move_toward(g.aim.yaw, 0.0, AIM_RATE * 0.6 * delta)


## Standing ready, turned to `at` with his own steps. True when he faces it.
func _face(folk: Ep2TownFolk, _g: Ep2DockGunner, at: Vector3) -> bool:
	folk.face_point(at)
	var off: float = absf(wrapf(folk.facing - folk.rotation.y, -PI, PI))
	if off > 0.30 or (off > 0.07 and folk.current_clip() == Ep2DockGunner.TURN.to_lower()):
		folk.hold_clip(Ep2DockGunner.TURN)
		return false
	folk.hold_clip(Ep2DockGunner.READY)
	return true


func _fire_turn(key: String, g: Ep2DockGunner, folk: Ep2TownFolk, a: Dictionary, clip: String, delta: float) -> void:
	if not _valid(a["target"]):
		a["target"] = {}
	var t: Dictionary = a["target"]
	if t.is_empty():
		_level(g, delta)
		_face(folk, g, room._shipment_at())
		a["posed"] = 0.0
		if float(a["t"]) > 4.0:
			_next_turn(key, a)
		return
	var at: Vector3 = _aim_point(t)
	var from: Vector3 = g.muzzle()
	var to: Vector3 = at - from
	var want_yaw: float = atan2(to.x, to.z)
	var off: float = wrapf(want_yaw - folk.rotation.y, -PI, PI)
	if absf(off) > TWIST_MAX or folk.current_clip() == Ep2DockGunner.TURN.to_lower():
		_level(g, delta)
		a["posed"] = 0.0
		_face(folk, g, folk.global_position + Vector3(sin(want_yaw), 0, cos(want_yaw)) * 10.0)
		return
	folk.hold_clip(clip)
	a["posed"] = float(a.get("posed", 0.0)) + delta
	if float(a["posed"]) < 0.5:
		return
	# the barrel itself is brought onto him: what it is off by now goes into the waist
	var b: Vector3 = g.bore()
	var miss_yaw: float = wrapf(want_yaw - atan2(b.x, b.z), -PI, PI)
	var miss_pitch: float = asin(clampf(to.normalized().y, -1.0, 1.0)) - asin(clampf(b.y, -1.0, 1.0))
	if absf(g.aim.jolt) < 0.25:
		g.aim.yaw = clampf(g.aim.yaw + clampf(miss_yaw * 6.0, -AIM_RATE, AIM_RATE) * delta, -TWIST_MAX - 0.12, TWIST_MAX + 0.12)
		g.aim.pitch = clampf(g.aim.pitch + clampf(miss_pitch * 6.0, -AIM_RATE, AIM_RATE) * delta, PITCH_LIMIT.x, PITCH_LIMIT.y)
	if float(a["cool"]) > 0.0:
		return
	var off_by: float = b.angle_to(to)
	if (off_by > ON_TARGET and int(a["burst"]) == 0) or not _line_is_free(key, from, at):
		return
	if int(a["burst"]) == 0:
		worst_aim = maxf(worst_aim, off_by)
	_shoot(key, g, t, at, a)


func _shoot(key: String, g: Ep2DockGunner, t: Dictionary, at: Vector3, a: Dictionary) -> void:
	if key == "rich":
		g.fire(1.0, true)
		a["cool"] = LEVER_S * _rng.randf_range(0.9, 1.25)
		a["left"] = int(a["left"]) - 1
	else:
		a["burst"] = int(a["burst"]) + 1
		g.fire(0.34, int(a["burst"]) == 1)
		a["cool"] = BURST_GAP
		if int(a["burst"]) >= BURST:
			a["burst"] = 0
			a["left"] = int(a["left"]) - 1
			a["cool"] = BETWEEN_BURSTS * _rng.randf_range(0.8, 1.3)
	_land(key, g, t, at, int(a["burst"]))
	if int(a["left"]) <= 0:
		_next_turn(key, a)


## Where the round goes: mostly into the river beside him, now and then home.
func _land(key: String, g: Ep2DockGunner, t: Dictionary, at: Vector3, n: int) -> void:
	var dir: Vector3 = (at - g.muzzle()).normalized()
	if _rng.randf() < float(HIT[key]):
		if t["man"]:
			if kills < KILLS:
				kills += 1
				room._bleed(at, dir, t["it"]["folk"])
				room.damage_raider(t["it"], false)
				return
		else:
			var b: Dictionary = t["it"]
			var last: bool = int(b["hp"]) <= 1
			if (last and kills < KILLS) or (not last and wounds < WOUNDS):
				kills += 1 if last else 0
				wounds += 0 if last else 1
				b["blow"] = dir
				room._bleed(at, dir, b["actor"], 2.0)
				room.damage_bear(b, 1)
				return
	if key == "utah" and n % 3 != 1:
		return
	var short: Vector3 = at + Vector3(_rng.randf_range(-0.9, 0.9), 0.0, _rng.randf_range(0.5, 1.5))
	if room._flat(short).distance_to(room._flat(room.river_point(room.river_s_of(room._flat(short))))) < RiverCoverChamber.RIVER_HALF:
		short.y = RiverCoverChamber.WATER_Y
		room._splash(short, 0.4)


# --- what they shoot at -------------------------------------------------------------------------------------------------

func _aim_point(t: Dictionary) -> Vector3:
	if t["man"]:
		var folk: Node3D = t["it"]["folk"]
		return folk.global_position + Vector3(0.0, 0.35 if str(t["it"]["stance"]) == "Prone" else 0.9, 0.0)
	var cap: Array = room._bear_capsule(t["it"]["actor"])
	return ((cap[0] as Vector3) + (cap[1] as Vector3)) * 0.5


func _valid(t: Dictionary) -> bool:
	if t.is_empty() or str(t["it"]["state"]) in ["dead", "leave"]:
		return false
	var body: Variant = t["it"]["folk"] if t["man"] else t["it"]["actor"]
	return is_instance_valid(body) and (body as Node3D).is_visible_in_tree()


func _keep_or_pick(key: String, from: Vector3, was: Dictionary) -> Dictionary:
	if _valid(was) and _reachable(key, from, _aim_point(was)):
		return was
	return _pick(key, from)


func _reachable(key: String, from: Vector3, at: Vector3) -> bool:
	var away: Vector3 = at - from
	return Vector2(away.x, away.z).length() < float(RANGE[key]) and Vector2(away.x, away.z).length() > 3.5 \
		and at.x > RiverCoverChamber.DOCK_DECK.x - 3.0 and _line_is_free(key, from + Vector3(0, 1.35, 0), at)


## Rich takes the men on the rafts first, Utah the bears; each the nearest.
func _pick(key: String, from: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var nearest: float = INF
	for man in [true, false]:
		for it in (room._raiders if man else room._bears):
			if not man and bool(it["ridge"]):
				continue
			var t: Dictionary = {"man": man, "it": it}
			if not _valid(t):
				continue
			var at: Vector3 = _aim_point(t)
			var d: float = at.distance_to(from) + (0.0 if man == (key == "rich") else 30.0)
			if d < nearest and _reachable(key, from, at):
				nearest = d
				best = t
	return best


## Nobody fires through his partner, a leg of the crane or the Shipment's flag side of the dock.
func _line_is_free(key: String, from: Vector3, at: Vector3) -> bool:
	var a := Vector2(from.x, from.z)
	var b := Vector2(at.x, at.z)
	var stops: Array = [[Vector2(RiverCoverChamber.DOCK_DECK.x + 3.5, RiverCoverChamber.DOCK_DECK.z - 2.2), 0.28], [Vector2(RiverCoverChamber.DOCK_DECK.x + 3.5, RiverCoverChamber.DOCK_DECK.z + 2.2), 0.28]]
	var mate: Ep2TownFolk = room._utah if key == "rich" else room._rich
	if mate != null and mate.visible:
		stops.append([Vector2(mate.global_position.x, mate.global_position.z), 0.75])
	for s in stops:
		if Geometry2D.get_closest_point_to_segment(s[0], a, b).distance_to(s[0]) < float(s[1]):
			return false
	return true
