extends RefCounted
## Lil Blunt in the yard's way. Whose work he is standing in tells him to move, then tells him harder; a man with a load on the move
## shoulders him aside, and the foreman comes over and sees him off. Standing about on the working floor earns him a word as well.

const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const ERRAND := preload("res://src/episode2/extras/stockpile/yard_errand.gd")
## The ground each man works on: [job, from, to, half width], in the depot's frame.
const WORK := [["breaker", Vector2(-6.2, 2.6), Vector2(-4.95, 2.1), 1.0], ["loader", Vector2(-4.1, 3.3), Vector2(-2.95, 4.24), 0.8],
	["weighmaster", Vector2(2.6, 2.6), Vector2(2.2, 1.3), 0.95], ["carrier", Vector2(3.33, 2.6), Vector2(4.1, 2.95), 0.9],
	["digger", Vector2(9.0, 2.9), Vector2(9.4, 4.7), 0.95], ["stacker", Vector2(-7.7, 3.7), Vector2(-6.75, 3.1), 1.0],
	["porter", Vector2(-3.0, -2.2), Vector2(1.9, -2.2), 0.85], ["clerk", Vector2(-0.6, -4.38), Vector2(-0.6, -4.38), 1.0]]
const FLOOR := Rect2(-10.6, -4.9, 22.6, 13.3)      # x, z of the working floor
const WARN := 0.5                        # s in the way before he is told
const WARN_AGAIN := 4.0
const SHOULDER := 5.0                    # ...and before a loaded man stops waiting for him
const FOREMAN := 6.5
const SEEN_OFF := 5.0                    # s the foreman stands over him before he uses his shoulder
const PUSH_MPS := 1.5
const LOITER := 25.0
const LOITER_AGAIN := 80.0
const SAME_MAN := 11.0                   # s before one man says it again
const FORGIVEN := 45.0                   # s clear of the work before they begin politely again

var crew: Node = null
var hands: Node = null
var town: Node = null
var calls: RefCounted = null
var t: float = 0.0                       # s he has been in somebody's way
var whose: String = ""                   # the job he is holding up, "" when nobody's
var told: Array = []                     # [job, stage] of every warning, oldest first
var shoved: float = 0.0                  # m he has been shouldered
var seen_off: int = 0                    # times the foreman came over
var reason: String = ""                  # why the foreman is after him: "work" | "loiter"
var _stage: int = 0
var _axis := Vector3.ZERO                # the way the work he is blocking runs, for a man on the move
var _from := Vector3.ZERO                # what he is to be moved away from
var _moving: bool = false
var _said_t: Dictionary = {}
var _clear_t: float = 99.0
var _idle_t: float = 0.0
var _next_word: float = 0.0
var _side: float = 1.0
var _boss_t: float = 0.0
var _boss_said: int = 0
var _boss_line: int = 0


func setup(p_crew: Node, p_town: Node) -> void:
	crew = p_crew
	hands = crew.hands
	calls = crew.calls
	town = p_town


func reset() -> void:
	t = 0.0
	whose = ""
	reason = ""
	_stage = 0
	_idle_t = 0.0


func step(delta: float) -> void:
	for k in _said_t:
		_said_t[k] = maxf(0.0, _said_t[k] - delta)
	_next_word = maxf(0.0, _next_word - delta)
	if not _minds():
		reset()
		return
	var p: Vector3 = town._player_pos
	whose = _in_whose_way(p)
	if whose == "":
		_clear_t += delta
		t = maxf(0.0, t - delta * 2.0)
		if t <= 0.0:
			_stage = 0
			if reason == "work":
				reason = ""
		_loiter(p, delta)
		return
	if _clear_t > FORGIVEN:
		_boss_line = 0
	_clear_t = 0.0
	_idle_t = 0.0
	t = minf(t + delta, FOREMAN * 3.0 + 0.5)                               # however long he stood there, they forgive him in ten seconds
	if _stage == 0 and t > WARN:
		_stage = 1
		_warn(whose, 0)
	elif _stage == 1 and t > WARN_AGAIN:
		_stage = 2
		_warn(whose, 1)
	elif _stage == 2 and t > FOREMAN:
		_stage = 3
		_fetch_foreman("work")
	elif _stage == 3 and reason == "" and t > FOREMAN * 2.0:             # the foreman was busy: ask for him again
		_warn(whose, 1)
		_fetch_foreman("work")
	if _moving and t > SHOULDER or not _moving and (_boss_t > SEEN_OFF or t > FOREMAN * 3.0):
		_shoulder(delta)


## Whether he counts as a man in the yard at all: on foot, free to move, no story and no shooting going on.
func _minds() -> bool:
	if town == null or not "_player_pos" in town or not town.has_method("_collide") or crew.voice.quiet or town._show_active:
		return false
	if not town.has_player_control() or town._mounted or town._player_pos.y > 1.5 or ERRAND.hushed(town):
		return false
	return not crew.loss.waiting and (crew.workers + hands.hands).all(func(j) -> bool: return j.alert_t <= 0.0)


## The job he is holding up. A load on the move comes before the ground a man stands on.
func _in_whose_way(p: Vector3) -> String:
	_moving = true
	for row in [["hauler", crew.by_id["hauler"].folk, crew.by_id["hauler"].state in ["push", "home", "round"], 3.6, 1.05],
			["barrowman", hands.by_id.barrowman.m, hands.by_id.barrowman.state in ["push", "home", "round"], 3.6, 0.95],
			["carrier", crew.by_id["carrier"].folk, crew.by_id["carrier"].state in ["lug", "return"], 1.9, 0.75]]:
		if row[2] and _before(row[1], p, row[3], row[4]):
			return row[0]
	for h in hands.hands:
		if h.errand == null and h.talk == null and h.state != "shoo" and not h.path.is_empty() and _before(h.m, p, 1.4, 0.62):
			return h.id
	_moving = false
	var l: Vector3 = SITE.xform().affine_inverse() * p
	var q := Vector2(l.x, l.z)
	for row in WORK:
		var near: Vector2 = Geometry2D.get_closest_point_to_segment(q, row[1], row[2]) if row[1] != row[2] else row[1]
		if q.distance_to(near) < row[3] and not hands._down(row[0]):
			_from = hands._w(near)
			return row[0]
	return ""


func _before(m: Node3D, p: Vector3, far: float, wide: float) -> bool:
	if m.down != "":
		return false
	var d: Vector3 = (p - m.global_position) * Vector3(1, 0, 1)
	var fwd: Vector3 = m.global_basis.z.normalized()
	if d.dot(fwd) < 0.1 or d.dot(fwd) > far or absf(d.dot(m.global_basis.x.normalized())) > wide:
		return false
	_axis = fwd
	_from = m.global_position + fwd * d.dot(fwd)
	return true


func _man(job: String) -> Node3D:
	return hands.by_id[job].m if hands.by_id.has(job) else crew.by_id[job].folk


func _him() -> Vector3:
	return town._player_pos


func _warn(job: String, stage: int) -> void:
	var m: Node3D = _man(job)
	told.append([job, stage])
	if told.size() > 60:
		told.pop_front()
	calls.signal_to(m, "go", _him, 2.4)
	if float(_said_t.get("%s%d" % [job, stage], 0.0)) > 0.0:
		return
	_said_t["%s%d" % [job, stage]] = SAME_MAN
	calls.tell(m, "yard_clear_%s_%d" % [hands.crew.voice.voice_of(m), stage])


## Close enough to a spot that a man would not swing at it.
func too_near(at: Vector3, r: float) -> bool:
	return town != null and "_player_pos" in town and Vector2(town._player_pos.x - at.x, town._player_pos.z - at.z).length() < r


# ---------------------------------------------------------------- standing about
func _loiter(p: Vector3, delta: float) -> void:
	var l: Vector3 = SITE.xform().affine_inverse() * p
	if not FLOOR.has_point(Vector2(l.x, l.z)):
		_idle_t = 0.0
		if reason == "loiter":
			reason = ""
		return
	_idle_t += delta
	if _idle_t > LOITER and _next_word <= 0.0 and reason == "":
		_fetch_foreman("loiter")


# ---------------------------------------------------------------- the foreman
func _fetch_foreman(why: String) -> void:
	var f: Object = hands.by_id.foreman
	if f.m.down != "" or f.errand != null or f.talk != null or f.node == "" or hands._spare_held > 0.0 or f.state in ["rich", "put_back", "see_to", "shoo"]:
		return
	var p: Vector3 = town._player_pos
	var best: String = f.node
	for n in hands.NODES:
		if hands._w(hands.NODES[n]).distance_to(p) < hands._w(hands.NODES[best]).distance_to(p):
			best = n
	reason = why
	seen_off += 1
	_boss_t = 0.0
	_boss_said = 0
	hands.call_over(f, best)
	hands._note("shoo_" + why)
	hands._go(f, "shoo")


## The foreman where his path has brought him. False when he is done here.
func boss(h: Object, m: Node3D, delta: float) -> bool:
	if reason == "" or not _minds():
		if _boss_said > 0 and _minds():
			calls.tell(m, "yard_shoo_off_%d" % (seen_off % 2))
		_boss_t = 0.0
		return false
	var p: Vector3 = town._player_pos
	var d: Vector3 = (m.global_position - p) * Vector3(1, 0, 1)
	if d.length() > 2.0 and d.length() < 6.0 and h.t > 0.3:                 # the last steps, straight at him
		var by: Vector3 = p + d.normalized() * 1.35
		if hands._open_way(m.global_position, by, hands._solid_near(m.global_position, h)):
			h.path = [by]
			return true
	if m.turn_to(m.yaw_to(p), delta) > 0.25:
		m.stride(0.0)
	else:
		m.play("Talk")
	calls.signal_to(m, "go", _him, 0.3)
	_boss_t += delta
	if _boss_t > 0.4 + 5.5 * _boss_said:
		if _boss_said > 0 and reason == "loiter":                          # he has had his word, and there is work to see to
			_next_word = LOITER_AGAIN
			_idle_t = 0.0
			reason = ""
			_boss_said = 0
			return true
		calls.tell(m, ("yard_loiter_%d" % (seen_off % 3)) if reason == "loiter" else "yard_shoo_%d" % (_boss_line % 4))
		_boss_line += 1
		_boss_said += 1
	return true


# ---------------------------------------------------------------- the shoulder
## A steady push out of the work, through the town's own collision: to the side of a load on the move, away from ground men stand on.
func _shoulder(delta: float) -> void:
	var p: Vector3 = town._player_pos
	var off: Vector3 = (p - _from) * Vector3(1, 0, 1)
	var dir: Vector3 = off.normalized() if off.length() > 0.05 else Vector3.RIGHT
	if _moving:
		var across: Vector3 = _axis.cross(Vector3.UP).normalized()
		dir = across * (signf(off.dot(across)) if absf(off.dot(across)) > 0.05 else _side)
	var walls: Array = hands._solid_near(p, hands.by_id.foreman)[0]
	for turn: float in [0.0, 0.5, 1.0, 1.5, 2.1, -0.5, -1.0, -1.5, -2.1]:       # straight, or round whatever stands there, keeping to one side
		var to: Vector3 = town.collide_walker(p + dir.rotated(Vector3.UP, turn * _side) * PUSH_MPS * delta)
		if not _stands_free(p, to, walls):
			continue
		if turn < 0.0:
			_side = -_side
		shoved += Vector2(to.x - p.x, to.z - p.z).length()
		town._player_pos.x = to.x
		town._player_pos.z = to.z
		return


## He would end up on open ground, on this side of every wall and not where he is now.
func _stands_free(p: Vector3, to: Vector3, walls: Array) -> bool:
	var a := Vector2(p.x, p.z)
	var b := Vector2(to.x, to.z)
	if a.distance_to(b) < 0.02 or town.collide_walker(to).distance_to(to) > 0.01:
		return false
	return not walls.any(func(w: Array) -> bool: return Geometry2D.segment_intersects_segment(a, b, w[0], w[1]) != null)
