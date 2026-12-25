extends RefCounted
## What the men of the yard do when one of them is shot. Each starts in his own moment, then has his own part: the nearest man with his hands
## free goes to him, others back off with their palms up or get down with their arms over their heads, and a man with a load ducks behind
## it and keeps hold. Then everyone walks back to exactly where he stood and picks his work up.

const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const CLOSE := 9.0                       # m from the shot man: further off they start and stare
const AID_FROM := 7.0                    # m from which a man goes to him
const START := 0.55                      # s of the first flinch
const DUCK := {"start": 0.52, "down": 0.62, "stare": 0.30, "hold": 0.62}      # how deep, as a share of the Stoop clip
const BENT := 0.45                       # bent lower than this already, he starts up instead of down
const BACK_MPS := 0.95
const AID_MPS := 1.3
const HOME_MPS := 0.9
const TURN := 3.4
const BESIDE := 0.80                     # m between the man who comes to him and the one who is shot
const APART := 0.85                      # m two men keep
const WALL_R := 0.26
const HOME_BY := 13.0                    # s after which nobody waits any longer for the last man to be back in his place


class One:
	var job: Object = null
	var m: Node3D = null
	var part: String = "stare"           # aid | back | down | hold | go | stare
	var phase: String = "start"          # start | act | home | back_at_it
	var t: float = 0.0                   # s since the shot, less his own delay
	var act_t: float = 0.0
	var stay: float = 6.0                # s before he goes back
	var home := Vector3.ZERO
	var yaw: float = 0.0
	var trail: Array = []                # the points he has come by, oldest first
	var goal := Vector3.INF
	var hurt: Node3D = null
	var stuck: float = 0.0
	var bent: float = 0.0                # how far down he was at his work when it came


var loss: RefCounted = null
var ones: Dictionary = {}                # body -> One


func setup(p_loss: RefCounted) -> void:
	loss = p_loss


func has(m: Node3D) -> bool:
	return ones.has(m)


## He is away from his post, so those at work go round him.
func astray(m: Node3D) -> bool:
	return ones.has(m) and not (ones[m] as One).trail.is_empty()


func clear() -> void:
	ones.clear()


func forget(m: Node3D) -> void:
	ones.erase(m)


## `hurt` has just been shot. `sent` is the man already on his way to him (null: nobody). Every man on his feet within `far` gets a part.
func begin(hurt: Node3D, sent: Node3D, far: float) -> void:
	var near: Array = []
	for j in loss.jobs():
		var m: Node3D = loss.body(j)
		if m.down != "" or m.global_position.distance_to(hurt.global_position) >= far:
			continue
		var o: One = ones.get(m)
		if o == null:
			o = One.new()
			o.job = j
			o.m = m
			o.home = m.position
			o.yaw = j.get_meta("yaw", m.rotation.y)
			ones[m] = o
		elif not o.trail.is_empty():
			o.trail.append(m.position)
		o.hurt = hurt
		o.goal = Vector3.INF
		o.phase = "start"
		o.act_t = 0.0
		o.stuck = 0.0
		o.bent = m._scrub if m.clip == "Stoop" else 0.0
		o.part = "go" if m == sent else ("hold" if _laden(j) else "stare")
		near.append(o)
	near.sort_custom(func(a: One, b: One) -> bool: return _gap(a) < _gap(b))
	for i in near.size():                                             # the nearer he is the sooner he starts, and no two together
		near[i].t = -0.06 - 0.075 * i
		near[i].stay = 6.0 + fmod(i * 1.3, 2.6)
	var close: Array = near.filter(func(o: One) -> bool: return _gap(o) < CLOSE and o.part == "stare" and _own_ground(o.job))
	for o: One in close:
		if _gap(o) < AID_FROM and _from_gun(o.m.global_position) > 2.6 and _find_way_to(o):
			o.part = "aid"
			close.erase(o)
			break
	var low: bool = false
	for o: One in close:
		if (not low or _gap(o) < 2.5) and _find_way_back(o):
			o.part = "back"
			low = true
		else:
			o.part = "down"
			low = false


func _gap(o: One) -> float:
	return o.m.global_position.distance_to(o.hurt.global_position)


## He has something in his arms or a tool in the work, and keeps it.
func _laden(j: Object) -> bool:
	var crew: Node = loss.crew
	var hands: Node = loss.hands
	match j.id:
		"breaker": return crew._sledge_held > 0.02 or crew._hands_full(j)
		"loader", "carrier": return crew._hands_full(j)
		"digger", "stacker": return true
		"barrowman": return j.state != "park"
		"porter": return not hands._held.is_empty()
		"foreman": return hands._spare_held > 0.0
	return false


## A man out in the town on an errand keeps to his way.
func _own_ground(j: Object) -> bool:
	return j.get("errand") == null


func _gun() -> Vector3:
	return loss.watched()


func _from_gun(p: Vector3) -> float:
	return p.distance_to(_gun()) if _gun() != Vector3.INF else INF


## What he keeps his eyes on: the man with the gun when he is close, else the man who is down.
func _threat(o: One) -> Vector3:
	return _gun() if _from_gun(o.m.global_position) < 12.0 else o.hurt.global_position


# ---------------------------------------------------------------- where there is room
func _find_way_to(o: One) -> bool:
	var v: Vector3 = o.hurt.global_position
	var best: float = INF
	for i in 16:
		var a: float = TAU * i / 16.0
		var p: Vector3 = v + Vector3(sin(a), 0.0, cos(a)) * BESIDE
		var cost: float = p.distance_to(o.m.global_position) + (3.0 if _from_gun(p) < 1.6 else 0.0)
		if cost < best and _open(o, o.m.global_position, p):
			best = cost
			o.goal = p
	return o.goal != Vector3.INF


func _find_way_back(o: One) -> bool:
	var here: Vector3 = o.m.global_position
	var off: Vector3 = ((here - _threat(o)) * Vector3(1, 0, 1)).normalized()
	for far in [2.3, 1.7, 1.2, 0.8]:
		for turn in [0.0, 0.4, -0.4, 0.8, -0.8]:
			var p: Vector3 = here + off.rotated(Vector3.UP, turn) * far
			if _open(o, here, p):
				o.goal = p
				return true
	return false


## He can go straight from `a` to `b`: no wall, no gear, nobody there and nobody else's way across it. What he already stands close to only
## has to get no closer.
func _open(o: One, a: Vector3, b: Vector3) -> bool:
	var pa := _flat(a)
	var pb := _flat(b)
	var solid: Array = _solid(o, pa)
	var was: float = Ep2GoldTown.collide(pa, WALL_R, solid[0], []).distance_to(pa)
	var n: int = maxi(1, ceili(pa.distance_to(pb) / 0.2))
	for i in range(1, n + 1):
		var q: Vector2 = pa.lerp(pb, float(i) / n)
		if Ep2GoldTown.collide(q, WALL_R, solid[0], []).distance_to(q) > maxf(0.02, was):
			return false
	for c in solid[1]:
		if _pass(pa, pb, c[0], c[0]) < minf(float(c[1]) + WALL_R, pa.distance_to(c[0]) - 0.02):
			return false
	for p in _bodies(o):
		if _pass(pa, pb, p, p) < minf(APART, pa.distance_to(p) - 0.02):
			return false
	for p in _lies(o.hurt):
		if _pass(pa, pb, p, p) < minf(BESIDE - 0.18, pa.distance_to(p) - 0.02):
			return false
	for other: One in ones.values():
		if other != o and other.goal != Vector3.INF and other.m.down == "":
			var c := _flat(other.m.global_position)
			if _pass(pa, pb, c, _flat(other.goal)) < minf(APART, pa.distance_to(Geometry2D.get_closest_point_to_segment(pa, c, _flat(other.goal))) - 0.02):
				return false
	return true


## The straight way from `a` to `b` keeps `r` metres from every man who has been shot, all of him.
func clear_of_bodies(a: Vector3, b: Vector3, r: float) -> bool:
	return loss.jobs().all(func(j) -> bool: return loss.body(j).down == "" or _lies(loss.body(j)).all(func(p: Vector2) -> bool:
		return _pass(_flat(a), _flat(b), p, p) > r))


static func _pass(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> float:
	var near: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a, b, c, d)
	return near[0].distance_to(near[1])


## [walls, props that are not men] round him.
func _solid(o: One, at: Vector2) -> Array:
	var town: Node = loss.town
	if town == null:
		return [[], []]
	var men: Array = loss.jobs().map(func(j) -> Array: return loss.body(j).circle)
	return [town._town_col["walls"].filter(func(w: Array) -> bool: return Geometry2D.get_closest_point_to_segment(at, w[0], w[1]).distance_to(at) < 8.0),
		town._town_col["props"].filter(func(c: Array) -> bool: return not c.is_empty() and at.distance_to(c[0]) < 9.0 and not men.any(func(k: Array) -> bool: return is_same(k, c)))]


## Everyone but him and the man he has eyes for.
func _bodies(o: One) -> Array:
	var out: Array = []
	for j in loss.jobs():
		var m: Node3D = loss.body(j)
		if m != o.m and m != o.hurt:
			out.append_array(_lies(m))
	if _gun() != Vector3.INF:
		out.append(_flat(_gun()))
	return out


## The ground a man takes up, or will once he is down.
func _lies(m: Node3D) -> Array:
	var pts: Array = m.body_points()
	if m.down == "hurt" and pts.size() == 1:
		pts = pts + [m.global_position + Vector3(sin(m._yaw), 0.0, cos(m._yaw)) * m.SIT_OUT * 0.8]
	return pts.map(_flat)


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


# ---------------------------------------------------------------- what he does
## One step of his part, in place of his work. When it is over he is back where he stood.
func act(job: Object, delta: float) -> void:
	var o: One = ones[job.folk if "folk" in job else job.m]
	var m: Node3D = o.m
	job.alert_t = maxf(job.alert_t, 0.1)
	m.speed = 0.0 if o.phase != "home" and o.part != "aid" else m.speed
	o.t += delta
	if o.t < 0.0:
		return
	if job.id == "hauler" and not _barrow_down(o, delta):
		return
	match o.phase:
		"start": _start(o)
		"act":
			o.act_t += delta
			call("_" + o.part, o, delta)
			if o.t > o.stay and o.part != "aid":
				_turn_home(o)
		"home": _home(o, delta)
		"back_at_it":
			m.release()
			_keep(o)
			m.play("Observe")
			if o.t > HOME_BY or not ones.values().any(func(x: One) -> bool: return x.phase in ["start", "act", "home"] and x.m.down == ""):
				_done(o)


func _done(o: One) -> void:
	o.m.look = 0.0
	o.m.nod = 0.0
	if not o.job.id in loss.hands.shovels:
		o.m.twist = 0.0
	o.job.alert_t = 0.0
	o.job.remove_meta("yaw")
	ones.erase(o.m)


## The ore barrow goes down on its legs first: he sinks with it, his head round to the shot. True once his hands are off it.
func _barrow_down(o: One, delta: float) -> bool:
	var crew: Node = loss.crew
	if o.phase != "start":
		return true
	if crew.lift > 0.01:
		crew.lift = move_toward(crew.lift, 0.0, delta * 0.7)
		crew._grip_barrow(o.m)
		_duck(o, DUCK.start * smoothstep(0.0, 0.25, o.t))
		_glance(o, 1.0)
		o.act_t = o.t
		return crew.lift <= 0.01
	return true


## The flinch: down into his shoulders, arms up, head round.
func _start(o: One) -> void:
	var t: float = o.t - o.act_t                                      # a man who had a barrow to set down starts from there
	var deep: float = DUCK[o.part] if DUCK.has(o.part) else DUCK.start
	_duck(o, maxf(deep * smoothstep(0.0, 0.2, t), deep if o.act_t > 0.0 else 0.0))
	_glance(o, smoothstep(0.0, 0.2, t) * (1.0 if o.part != "go" else 1.0 - smoothstep(0.3, START, t)))
	_keep(o)
	if o.part in ["back", "down", "aid"]:
		_guard(o)
	if t >= START:
		o.act_t = 0.0
		o.phase = "act"
		if o.part == "go":
			_done(o)


func _duck(o: One, k: float) -> void:
	var s: RefCounted = loss.hands.shovels.get(o.job.id)
	if s != null:
		s.out = 0.6 * k if s.held <= 0.02 else 0.0                   # he bends over it: the handle goes ahead of his head
		s.lean(o.m, 0.0, true)
		if s.held > 0.02:
			k = o.m._scrub + k * (1.0 if o.m._scrub < BENT else -0.8)
	elif _sledge_between(o):
		return
	elif o.phase == "start" and o.bent > 0.02:
		k = lerpf(o.bent, k if o.bent >= BENT else minf(o.bent + k, 0.8), clampf(k / DUCK.start, 0.0, 1.0))
	o.m.scrub("Stoop", clampf(k, 0.0, 0.9), 0.14)


## The sledge is between its rest and his hands: they stay on it where it is.
func _sledge_between(o: One) -> bool:
	var h: float = loss.crew._sledge_held
	return o.job.id == "breaker" and h > 0.02 and h <= 0.5


## His head goes round to it, and his shoulders after it. A shoveller's own turn of the chest is what he comes from and goes back to.
func _glance(o: One, w: float) -> void:
	var off: float = wrapf(o.m.yaw_to(_threat(o)) - o.m.rotation.y, -PI, PI)
	var s: RefCounted = loss.hands.shovels.get(o.job.id)
	var at_work: bool = s != null and s.held > 0.02
	o.m.look = lerpf(o.m.look if at_work else 0.0, clampf(off, -0.9, 0.9), w)
	o.m.twist = lerpf(o.m.twist if at_work else 0.0, clampf(off * 0.35, -0.4, 0.4), w)
	o.m.nod = lerpf(o.m.nod if at_work else 0.0, 0.16, w)


## Whatever is in his arms stays in them.
func _keep(o: One) -> void:
	var crew: Node = loss.crew
	match o.job.id:
		"breaker", "loader", "carrier":
			if crew._hands_full(o.job):
				crew._keep_hold(o.job, o.m)
		"porter":
			loss.hands._hold_bar(o.m, 0.0, Vector3.ZERO)
		"barrowman":
			if o.job.state != "park":
				loss.hands.barrow.grip(o.m)


## Both arms up before his face.
func _guard(o: One) -> void:
	for side in [1.0, -1.0]:
		var at: Vector3 = o.m._joint("Head") + o.m.global_basis.z.normalized() * 0.24 + o.m.global_basis.x.normalized() * 0.13 * side
		o.m.reach("Left" if side > 0.0 else "Right", o.m.within_reach(at, 0.13), 1.0, 0.25, Vector3.ZERO, o.m.global_basis.z)


func _palms(o: One) -> void:
	var up: float = 1.20 + 0.03 * sin(o.act_t * 5.0)
	for side in [1.0, -1.0]:
		o.m.reach("Left" if side > 0.0 else "Right", o.m.global_transform * Vector3(0.27 * side, up, 0.40), 1.0, 0.1, Vector3.ZERO, o.m.global_basis.z)


## Round to face it on short steps. True once he does.
func _face(o: One, at: Vector3, delta: float) -> bool:
	o.m.look = move_toward(o.m.look, 0.0, delta * 3.0)
	o.m.twist = move_toward(o.m.twist, 0.0, delta * 2.0)
	if o.m.turn_to(o.m.yaw_to(at), delta, TURN) < 0.12:
		return true
	o.m.stride(0.0)
	return false


func _back(o: One, delta: float) -> void:
	var m: Node3D = o.m
	o.m.nod = 0.0
	_palms(o)
	var see: Vector3 = _threat(o)
	var off: float = absf(wrapf(m.yaw_to(see) - m.rotation.y, -PI, PI))
	if o.goal != Vector3.INF and off < 0.7 and o.stuck < 0.6:
		if o.trail.is_empty():
			o.trail.append(o.home)
		var d: Vector3 = (o.goal - m.global_position) * Vector3(1, 0, 1)
		if _someone(o, d) or d.length() < 0.03:
			o.stuck += delta
		else:
			m.look = move_toward(m.look, 0.0, delta * 3.0)
			m.twist = move_toward(m.twist, 0.0, delta * 2.0)
			loss.crew._shuffle(m, o.goal, m.yaw_to(see), -BACK_MPS * clampf(minf(o.act_t * 1.8, d.length() / 0.4), 0.25, 1.0), delta)
			return
	if _face(o, see, delta):
		m.play("Alert")


func _down(o: One, delta: float) -> void:
	var m: Node3D = o.m
	if o.act_t > o.stay * 0.62:                                      # he looks up when it stays quiet
		m.release()
		m.nod = 0.0
		if _face(o, _threat(o), delta):
			m.play("Alert")
		return
	m.look = move_toward(m.look, 0.25 * sin(o.act_t * 1.7), delta * 2.0)
	m.twist = move_toward(m.twist, 0.0, delta * 2.0)
	m.nod = 0.35
	m.scrub("Stoop", DUCK.down + 0.02 * sin(o.act_t * 6.0), 0.2)
	for side in [1.0, -1.0]:
		var at: Vector3 = m._joint("Head") + Vector3.UP * 0.13 + m.global_basis.x.normalized() * 0.09 * side
		m.reach("Left" if side > 0.0 else "Right", m.within_reach(at, 0.09), 1.0, 0.3, Vector3.ZERO, Vector3.DOWN)


## Over to the man who is down, and down beside him: a hand on his shoulder while he lives, bare respect when he does not.
func _aid(o: One, delta: float) -> void:
	var m: Node3D = o.m
	if o.goal != Vector3.INF:
		o.act_t = 0.0
		m.release()
		m.look = move_toward(m.look, 0.0, delta * 3.0)
		m.twist = move_toward(m.twist, 0.0, delta * 2.0)
		m.nod = move_toward(m.nod, 0.0, delta)
		if o.trail.is_empty():
			o.trail.append(o.home)
		if _someone(o, o.goal - m.global_position):
			_wait(o, delta)
			if o.stuck > 3.0:
				_turn_home(o)
		elif m.walk_to(o.goal, AID_MPS, delta):
			o.goal = Vector3.INF
		return
	m.speed = 0.0
	if o.act_t > 5.0 or o.t > HOME_BY - 3.0:
		_turn_home(o)
		return
	if not _face(o, o.hurt.global_position, delta) and o.act_t < 0.8:
		return
	if o.hurt.down == "hurt":
		var a: Vector3 = o.hurt._joint("LeftArm")
		var b: Vector3 = o.hurt._joint("RightArm")
		var at: Vector3 = a if m.global_position.distance_to(a) < m.global_position.distance_to(b) else b
		m.scrub("Stoop", clampf((1.30 - at.y + m.global_position.y) * 0.85, 0.08, 0.62), 0.5)
		m.nod = 0.22
		m.reach("Right", m.within_reach(at + Vector3.UP * 0.06, 0.1), 1.0, 0.3, Vector3.ZERO, Vector3.DOWN)
		m.reach("Left", m.hand("Left"), 0.0)
	elif o.act_t < 2.6:
		m.scrub("Stoop", 0.55 * smoothstep(0.0, 0.9, o.act_t), 0.4)
		m.nod = 0.3
		m.release()
	else:
		m.play("Observe")
		m.nod = 0.40
		m.reach("Right", m.global_transform * Vector3(0.02, 1.25, 0.19), 1.0, 0.2, Vector3.ZERO, -m.global_basis.z)


## With his load in his arms, or his tool in the work.
func _hold(o: One, delta: float) -> void:
	var m: Node3D = o.m
	var low: float = DUCK.hold * (1.0 - smoothstep(1.2, 2.2, o.act_t))
	var shovel: RefCounted = loss.hands.shovels.get(o.job.id)
	if low > 0.01 or shovel != null and shovel.held > 0.02:
		_duck(o, low)
	elif shovel != null:
		shovel.out = 0.0
		shovel.lean(m, 0.0, true)
		m.play("Rest")
	elif o.job.id == "barrowman" or o.job.id == "foreman":
		m.play("Observe")
	elif not _sledge_between(o) and _face(o, _threat(o), delta):
		m.play("Observe")
	_glance(o, 1.0)
	_keep(o)


func _stare(o: One, delta: float) -> void:
	o.m.release()
	o.m.nod = move_toward(o.m.nod, 0.0, delta)
	if _face(o, _threat(o), delta):
		o.m.play("Alert")


# ---------------------------------------------------------------- back to work
func _turn_home(o: One) -> void:
	o.phase = "home"
	o.goal = Vector3.INF
	o.stuck = 0.0
	if o.part != "hold":
		o.m.release()


func _home(o: One, delta: float) -> void:
	var m: Node3D = o.m
	m.look = move_toward(m.look, 0.0, delta * 2.0)
	m.twist = move_toward(m.twist, 0.0, delta * 1.5)
	m.nod = move_toward(m.nod, 0.0, delta)
	if o.job.id in loss.hands.shovels:
		o.act_t = minf(o.act_t, 0.0) - delta                        # counts his turn back to the work
		_duck(o, 0.0)
		_glance(o, clampf(1.0 + o.act_t / 0.5, 0.0, 1.0))
		if o.act_t < -0.5:
			_done(o)
		return
	if o.job.id == "barrowman" and o.part == "hold" or _sledge_between(o):
		_keep(o)
		if m.look == 0.0 and m.twist == 0.0:
			_done(o)
		return
	if not o.trail.is_empty():
		var to: Vector3 = o.trail[-1]
		if _someone(o, to - m.global_position):
			_wait(o, delta)
			if o.stuck > 2.5:
				_step_round(o, to)
		elif m.walk_to(to, HOME_MPS, delta):
			o.trail.pop_back()
		return
	m.speed = 0.0
	_keep(o)
	if m.turn_to(o.yaw, delta) > 0.01:
		m.stride(0.0)
		return
	m.position = Vector3(o.home.x, m.position.y, o.home.z)
	o.phase = "back_at_it"


func _wait(o: One, delta: float) -> void:
	o.stuck += delta
	o.m.speed = move_toward(o.m.speed, 0.0, delta * 3.0)
	o.m.play("Observe")


## By another way round whoever stands there. Without one he waits, and tries again.
func _step_round(o: One, to: Vector3) -> void:
	var here: Vector3 = o.m.global_position
	var fwd: Vector3 = ((to - here) * Vector3(1, 0, 1)).normalized()
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	o.stuck = 1.0
	for by: Vector3 in [right + fwd * 0.4, -right + fwd * 0.4, right * 1.4, -right * 1.4, right * 1.3 - fwd * 0.6, -right * 1.3 - fwd * 0.6]:
		if _open(o, here, here + by) and _open(o, here + by, to):
			o.trail.append(here + by)
			return


## Somebody in his next steps along `d`.
func _someone(o: One, d: Vector3) -> bool:
	var way := Vector2(d.x, d.z)
	var fwd: Vector2 = way.normalized()
	var here := _flat(o.m.global_position)
	var there: Array = _bodies(o)
	if o.phase == "home":
		there.append_array(_lies(o.hurt))
	for p in there:
		var off: Vector2 = (p as Vector2) - here
		var along: float = off.dot(fwd)
		if along > 0.05 and along < minf(0.8, way.length() + 0.45) and (off - fwd * along).length() < 0.5:
			return true
	return false
