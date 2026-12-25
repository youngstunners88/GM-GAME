extends RefCounted
## How the men beside a shot man take it. All of them start; then, nearest first, one backs off, one goes to him, one ducks and one
## stands staring. Each walks back to where he stood before he takes up his work again.

const BESIDE := 6.0                      # m from the man who is shot
const KINDS := ["back", "come", "duck", "start"]
const RETURN := 5.0                      # s of alert left when he sets off back
const BACK_OFF := 1.5
const BY_HIM := 0.95                     # m from the shot man's body
const BODY := 0.28
const BACK_MPS := 1.3
const COME_MPS := 1.35
const GIVE_UP := 8.0                     # s held off his own spot before he stays where he is

var crew: Node = null
var town: Node = null
var acting: Dictionary = {}              # man -> {kind, from, yaw, to, victim, t, held}


func setup(p_crew: Node, p_town: Node) -> void:
	crew = p_crew
	town = p_town


func has(m: Node3D) -> bool:
	return acting.has(m)


func kind_of(m: Node3D) -> String:
	return str(acting[m].kind) if acting.has(m) else ""


func drop(m: Node3D) -> void:
	acting.erase(m)


func clear() -> void:
	acting.clear()


## `men` are those still on their feet; the ones within reach of `victim` are given something to do.
func begin(victim: Node3D, men: Array) -> void:
	var near: Array = men.filter(func(m: Node3D) -> bool: return m.global_position.distance_to(victim.global_position) < BESIDE)
	near.sort_custom(func(a: Node3D, b: Node3D) -> bool:
		return a.global_position.distance_squared_to(victim.global_position) < b.global_position.distance_squared_to(victim.global_position))
	for i in near.size():
		var m: Node3D = near[i]
		var was: Dictionary = acting.get(m, {})
		var r: Dictionary = {"kind": KINDS[i % KINDS.size()], "from": was.get("from", m.position), "yaw": was.get("yaw", m.rotation.y),
			"to": m.position, "victim": victim, "t": -0.08 * (i % 3), "held": 0.0}
		if r.kind == "back":
			r.to = _spot_away(m, victim)
			if r.to == m.position:
				r.kind = "duck"
		elif r.kind == "come":
			r.to = _spot_by(m, victim)
			if r.to == m.position:
				r.kind = "start"
		acting[m] = r


## One step of his fright. `busy`: his hands have something in them. Sets `job.alert_t` to 0 once he is back where he was.
func step(job: Object, m: Node3D, busy: bool, delta: float) -> void:
	var r: Dictionary = acting[m]
	r.t += delta
	job.alert_t -= delta
	m.speed = 0.0
	m.look = 0.0
	m.nod = 0.0
	if not busy:
		m.release()
	var at: Vector3 = (r.victim as Node3D).global_position
	if job.alert_t <= RETURN:
		_go_back(job, m, r, delta)
	elif r.t < 0.45:
		_face(m, at, delta)
		m.scrub("Stoop", 0.45 * sin(PI * clampf(r.t / 0.45, 0.0, 1.0)), 0.08)
		if not busy and r.t > 0.0:
			_hands_up(m)
	else:
		match r.kind:
			"back":
				if _move(m, r.to, BACK_MPS, delta, at):
					_face(m, at, delta)
					m.play("Alert")
				if not busy and r.t < 3.2:
					_hands_up(m)
			"come":
				if r.t < 0.8:
					_face(m, at, delta)
					m.play("Alert")
				elif _move(m, r.to, COME_MPS, delta):
					_face(m, at, delta)
					m.scrub("Stoop", 0.5)
					m.nod = 0.3
					if not busy:
						m.reach("Right", m.within_reach(at + Vector3.UP * 0.7, 0.05), 1.0, 0.2, Vector3.ZERO, Vector3.DOWN)
			"duck":
				_face(m, at, delta)
				m.scrub("Stoop", 0.82, 0.18)
				m.nod = 0.35
				if not busy:
					for side in [1.0, -1.0]:
						m.reach("Left" if side > 0.0 else "Right", m.global_transform * Vector3(0.17 * side, 1.22, 0.34), 1.0, 0.2,
							Vector3.ZERO, -m.global_basis.z)
			_:                                                        # half crouched, watching where it came from
				_face(m, at, delta)
				if r.t < 2.4:
					m.scrub("Stoop", 0.34, 0.15)
					m.nod = -0.15
				else:
					m.play("Alert")
				if not busy and r.t < 1.6:
					_hands_up(m)


func _go_back(job: Object, m: Node3D, r: Dictionary, delta: float) -> void:
	var home: bool = _flat(m.position, r.from) < 0.04
	if not home and r.held < GIVE_UP:
		var before: Vector3 = m.position
		_move(m, r.from, COME_MPS, delta)
		if _flat(before, m.position) < 0.001 and absf(wrapf(m.yaw_to(r.from) - m.rotation.y, -PI, PI)) < 0.5:
			r.held += delta
		job.alert_t = maxf(job.alert_t, 0.1)
		return
	if m.turn_to(r.yaw, delta, 3.4) > 0.08:
		m.stride(0.0)
		job.alert_t = maxf(job.alert_t, 0.1)
		return
	m.play("Observe")
	job.alert_t = 0.0
	acting.erase(m)


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _face(m: Node3D, at: Vector3, delta: float) -> void:
	m.turn_to(m.yaw_to(at), delta, 6.0)


## Palms out in front of his chest.
static func _hands_up(m: Node3D) -> void:
	for side in [1.0, -1.0]:
		m.reach("Left" if side > 0.0 else "Right", m.global_transform * Vector3(0.27 * side, 1.34, 0.34), 1.0, 0.05, Vector3.ZERO, m.global_basis.z)


## One step toward `p`, never into anything. With `eyes` he walks backwards, looking at it. True on arrival.
func _move(m: Node3D, p: Vector3, mps: float, delta: float, eyes: Vector3 = Vector3.INF) -> bool:
	var d := Vector3(p.x - m.position.x, 0.0, p.z - m.position.z)
	if d.length() < 0.04:
		return true
	if eyes == Vector3.INF:
		if m.turn_to(atan2(d.x, d.z), delta, 5.0) > 1.0:
			m.stride(0.0)
			return false
	else:
		_face(m, eyes, delta)
	var far: float = minf(mps * delta, d.length())
	for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4]:
		var next: Vector3 = m.position + d.normalized().rotated(Vector3.UP, turn) * far
		if _open(m, m.position, next):
			m.position = next
			m.stride(-mps if eyes != Vector3.INF else mps)
			return false
	m.stride(0.0)
	return false


## Clear ground straight away from him, or `m.position` when there is none.
func _spot_away(m: Node3D, victim: Node3D) -> Vector3:
	var off: Vector3 = (m.global_position - victim.global_position) * Vector3(1, 0, 1)
	var away: Vector3 = off.normalized() if off.length() > 0.05 else -m.global_basis.z.normalized()
	for far: float in [BACK_OFF, BACK_OFF * 0.65]:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
			var to: Vector3 = m.position + away.rotated(Vector3.UP, turn) * far
			if _clear_line(m, m.position, to):
				return to
	return m.position


## Clear ground beside him that `m` can walk straight to, else as far toward him as the ground is clear, else `m.position`.
func _spot_by(m: Node3D, victim: Node3D) -> Vector3:
	var at: Vector3 = victim.global_position
	var off: Vector3 = (m.global_position - at) * Vector3(1, 0, 1)
	var side: Vector3 = off.normalized() if off.length() > 0.05 else Vector3.BACK
	for turn: float in [0.0, 0.6, -0.6, 1.2, -1.2, 1.8, -1.8]:
		var to: Vector3 = at + side.rotated(Vector3.UP, turn) * BY_HIM
		to.y = m.position.y
		if _flat(to, m.position) > 0.25 and _clear_line(m, m.position, to):
			return to
	var best: Vector3 = m.position
	var toward := Vector3(-side.x, 0.0, -side.z)
	var reach_to: float = _flat(at, m.position) - BY_HIM
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0]:
		var d: Vector3 = toward.rotated(Vector3.UP, turn)
		var far: float = minf(reach_to, 2.5)
		while far > maxf(0.6, _flat(best, m.position)):
			if _clear_line(m, m.position, m.position + d * far):
				best = m.position + d * far
				break
			far -= 0.2
	return best


func _clear_line(m: Node3D, a: Vector3, b: Vector3) -> bool:
	var n: int = maxi(1, ceili(a.distance_to(b) / 0.2))
	var last: Vector3 = a
	for i in range(1, n + 1):
		var p: Vector3 = a.lerp(b, float(i) / n)
		if not _open(m, last, p):
			return false
		last = p
	return true


## The step from `a` to `b` takes him no deeper into a wall, a thing, a man, a body or Lil Blunt.
func _open(m: Node3D, a: Vector3, b: Vector3) -> bool:
	if town == null:
		return true
	var p := Vector2(a.x, a.z)
	var q := Vector2(b.x, b.z)
	var walls: Array = town._town_col["walls"].filter(func(w: Array) -> bool: return Geometry2D.get_closest_point_to_segment(q, w[0], w[1]).distance_to(q) < 2.0)
	var props: Array = town._town_col["props"].filter(func(c: Array) -> bool: return not c.is_empty() and c != m.circle and q.distance_to(c[0]) < 3.0)
	for j in crew.loss.jobs():
		var o: Node3D = crew.loss.body(j)
		if o != m and o.down != "":
			for body in o.body_points():
				props.append([Vector2(body.x, body.z), 0.22])
	props.append([Vector2(town._player_pos.x, town._player_pos.z), 0.35])
	var into_b: float = Ep2GoldTown.collide(q, BODY, walls, props).distance_to(q)
	return into_b < 0.02 or into_b < Ep2GoldTown.collide(p, BODY, walls, props).distance_to(p) - 0.001
