extends RefCounted
## The men of the yard who have been shot. A round is traced against all eleven; what a man was holding falls; whoever he was dealing with is
## free of him; and once Lil Blunt is locked up the yard is put right: the dead are carried off, the wounded sit bandaged by the shed, and
## the men who are left take over the jobs that matter most.

const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const FRIGHT := preload("res://src/episode2/extras/stockpile/yard_fright.gd")
## The jobs in the order they are kept when there are fewer men, and the ones that need nobody else.
const JOBS := ["breaker", "loader", "hauler", "weighmaster", "carrier", "porter", "clerk", "digger", "barrowman", "stacker", "foreman"]
const ALONE := ["digger", "stacker", "porter", "foreman"]
const LINE := 5                          # the ore line works with all five of its men or not at all
const PUT_RIGHT_AFTER := 6.0             # s in the cell
const NOT_SEEN_AFTER := 150.0            # s, should no arrest ever take him away: done when he is this far off
const NOT_SEEN_FROM := 45.0
const NEAR := 45.0
const WALL_TOP := 3.4                    # m, the shed's boards
## Where the wounded sit: along the shed's outer side walls, backs to the boards. [x, z, yaw] in the depot's frame.
const SEATS := [[-7.18, -1.2, -1.0], [-7.18, -2.5, -1.0], [-7.18, -3.8, -1.0], [-7.18, -5.1, -1.0], [-7.18, -6.4, -1.0], [7.18, -5.0, 1.0], [7.18, -6.3, 1.0],
	[7.18, -3.7, 1.0], [-5.5, -7.85, 2.0], [-3.9, -7.85, 2.0], [-2.3, -7.85, 2.0]]

var crew: Node = null
var hands: Node = null
var town: Node = null
var fright: RefCounted = null            # what the others do about it
var waiting: bool = false                # somebody is down and the yard has not been put right yet
var since: float = 0.0
var hurt_count: int = 0
var dead_count: int = 0
var tidied: int = 0
var loose: Array = []                    # things falling: {node, from, to, t, dur}
var pools: Array = []
var last_cry: String = ""
var _seats: Dictionary = {}              # body -> its seat
var _pooled: Dictionary = {}


func setup(p_crew: Node, p_town: Node) -> void:
	crew = p_crew
	hands = crew.hands
	town = p_town
	fright = FRIGHT.new()
	fright.setup(self)


## Every job in the yard, whoever holds it.
func jobs() -> Array:
	return crew.workers + hands.hands


static func body(job: Object) -> Node3D:
	return job.folk if "folk" in job else job.m


static func _give(job: Object, m: Node3D) -> void:
	if "folk" in job:
		job.folk = m
	else:
		job.m = m


func _job(id: String) -> Object:
	return crew.by_id[id] if crew.by_id.has(id) else hands.by_id[id]


func men_up() -> Array:
	return jobs().filter(func(j) -> bool: return body(j).down == "")


## A man who has been shot lies in the next `far` metres of the way `m` faces.
func lies_ahead(m: Node3D, far: float, wide: float) -> bool:
	for j in jobs():
		if body(j).down == "":
			continue
		for p: Vector3 in body(j).body_points():
			var d: Vector3 = p - m.global_position
			var along: float = d.dot(m.global_basis.z.normalized())
			if along > 0.0 and along < far and absf(d.dot(m.global_basis.x.normalized())) < wide:
				return true
	return false


## What a man sitting with a bandage on may look at.
func watched() -> Vector3:
	return town.get("_player_pos") if town != null and "_player_pos" in town else Vector3.INF


# ---------------------------------------------------------------- the round
func trace(eye: Vector3, dir: Vector3, far: float) -> Dictionary:
	var best: Dictionary = {}
	var limit: float = minf(far, _shed_stops(eye, dir))
	for j in jobs():
		var m: Node3D = body(j)
		var hit: Dictionary = m.shot_line(eye, dir, limit)
		if hit.is_empty():
			continue
		limit = hit.t
		best = hit
		best.merge({"kind": "hand", "id": j.id, "folk": m, "yard": crew, "eye": eye, "point": eye + dir * float(hit.t)})
	return best


## The distance at which the depot's boards or the Reserve's stone stop a round.
func _shed_stops(eye: Vector3, dir: Vector3) -> float:
	var best: float = INF
	var w: float = SITE.HALF_W
	var r: Vector2 = SITE.RESERVE_HALF
	for row in [[SITE.xform(), _shell(w, 0.0, -SITE.DEPTH, false)], [SITE.reserve_xform(), _shell(r.x, 0.4, -r.y, true)]]:
		var inv: Transform3D = (row[0] as Transform3D).affine_inverse()
		var o: Vector3 = inv * eye
		var d: Vector3 = inv.basis * dir
		var a := Vector2(o.x, o.z)
		var b := Vector2(o.x + d.x * 200.0, o.z + d.z * 200.0)
		for seg in row[1]:
			var at: Variant = Geometry2D.segment_intersects_segment(a, b, seg[0], seg[1])
			if at == null:
				continue
			var t: float = (at as Vector2).distance_to(a) / maxf(Vector2(d.x, d.z).length(), 0.0001)
			if t < best and o.y + d.y * t < WALL_TOP and o.y + d.y * t > 0.0:
				best = t
	return best


## Wall lines of a building `w` to either side, from `front` to `back`.
static func _shell(w: float, front: float, back: float, shut: bool) -> Array:
	var out: Array = [[Vector2(-w, front), Vector2(-w, back)], [Vector2(w, front), Vector2(w, back)], [Vector2(-w, back), Vector2(w, back)]]
	return out + [[Vector2(-w, front), Vector2(w, front)]] if shut else out


func take_round(hit: Dictionary, dir: Vector3) -> bool:
	var m: Node3D = hit.folk
	if m.down == "dead":
		m.mark_body(hit, dir, hit.eye)
		return false
	var job: Object = _job(hit.id)
	var fresh: bool = m.down == ""
	if fresh:
		fright.forget(m)
		_let_go(job, m)
	_pooled.erase(m)
	var killed: bool = m.take_round(hit, dir, hit.eye, _open_for(m))
	if killed:
		dead_count += 1
	else:
		hurt_count += 1
	waiting = true
	since = 0.0
	_cry(m, killed)
	for j in jobs():
		var o: Node3D = body(j)
		if o.down == "" and o.global_position.distance_to(m.global_position) < NEAR:
			if j.talk != null:
				j.talk.close()
				j.talk = null
			j.danger = m.global_position
	fright.begin(m, _send_foreman(m), NEAR)
	for o in fright.ones:
		fright.ones[o].job.alert_t = 1.0
	return killed


## The foreman goes over to him, when he is free to. The man who is sent, or null.
func _send_foreman(m: Node3D) -> Node3D:
	var f: Object = hands.by_id.foreman
	if f.m == m or f.m.down != "" or f.errand != null or f.node == "" or hands._spare_held > 0.0:
		return null
	var best: String = ""
	var least: float = INF
	for n in hands.NODES:
		var d: float = hands._w(hands.NODES[n]).distance_to(m.global_position)
		if d > 9.0 or d < 1.3 or not fright.clear_of_bodies(hands._w(hands.NODES[n]), hands._w(hands.NODES[n]), 0.85):
			continue
		var at: Vector3 = f.m.global_position                          # near him, and not half round the yard
		var walk: float = 0.0
		for p: Vector3 in hands._route(f.node, n):
			walk += at.distance_to(p)
			at = p
		if d + walk * 0.35 < least:
			least = d + walk * 0.35
			best = n
	if best == "":
		return null
	if f.state == "see_to" and f.path.is_empty():                     # he stands beside another: by his own spot first
		f.path = [hands._w(hands.NODES[f.node])]
	f.path = f.path + hands._route(f.node, best)
	f.node = best
	f.danger = m.global_position
	f.n = 0
	hands._go(f, "see_to")
	return f.m


func _cry(m: Node3D, killed: bool) -> void:
	last_cry = crew.voice.cry(m, killed) if m.wound.part != "head" else "gasp_m"
	if last_cry.begins_with("yard_"):
		return
	if last_cry == "":
		last_cry = "shout_m_1" if m.id.hash() % 2 == 0 else ("cry_elder" if killed else "shout_m_2")
	var am: Node = crew.get_tree().root.get_node_or_null("AudioManager")
	if am != null:
		am.call("sfx_at", StringName(last_cry), m.global_position + Vector3.UP * 1.4, m, 0.0, 0.05)


## (from, to) -> bool: a body may lie from one to the other, clear of walls, gear and the other men.
func _open_for(m: Node3D) -> Callable:
	var solid: Array = [[], []]
	if town != null:
		var q := Vector2(m.global_position.x, m.global_position.z)
		solid = [town._town_col["walls"].filter(func(w: Array) -> bool: return Geometry2D.get_closest_point_to_segment(q, w[0], w[1]).distance_to(q) < 3.0),
			town._town_col["props"].filter(func(c: Array) -> bool: return not c.is_empty() and c != m.circle and q.distance_to(c[0]) < 3.5)]
	return func(a: Vector3, b: Vector3) -> bool:
		var n: int = maxi(1, ceili(a.distance_to(b) / 0.3))
		for i in range(1, n + 1):
			var p: Vector3 = a.lerp(b, float(i) / n)
			var q := Vector2(p.x, p.z)
			if Ep2GoldTown.collide(q, 0.16, solid[0], solid[1]).distance_to(q) > 0.02:
				return false
		return true


# ---------------------------------------------------------------- what he was holding
func _let_go(job: Object, m: Node3D) -> void:
	if job.talk != null:
		job.talk.close()
		job.talk = null
	job.alert_t = 0.0
	if not "errand" in job:
		_drop_ore_line(job, m)
		return
	job.path = []
	hands.end_errand(job)
	match job.id:
		"digger", "stacker":
			var s: RefCounted = hands.shovels[job.id]
			if s.clod.visible:
				s.clod.visible = false
				crew._puff(crew._chips, s.clod.global_position)
			_lay_down(s.node, m, 1.45, 0.03, 0.03)
		"porter":
			if not hands._held.is_empty():
				_fall(hands._held.node, _flat(hands._held.node, _spot_by(m, 0.3), hands.BAR.y * 0.5))
			if not hands.on_plate.is_empty():
				_fall(hands.on_plate.node, hands._plate())
			if not hands._laid.is_empty() and hands._laid.pile >= 0:
				_fall(hands._laid.node, hands._slot(hands._laid.pile, hands._laid.slot))
		"clerk":
			if hands._paper.visible:
				_fall(hands._paper, _flat(hands._paper, _spot_by(m, 0.25), 0.004), 0.9)
		"foreman":
			if hands._spare_held > 0.35:
				_lay_down(hands._spare, m, 1.0, 0.03, 0.08)
			elif hands._spare_held > 0.0:
				hands._spare_held = 0.0
				_fall(hands._spare, hands._spare_rest)


func _drop_ore_line(w: Object, m: Node3D) -> void:
	match w.id:
		"breaker":
			if crew._sledge_held > 0.02:
				_lay_down(crew.sledge, m, 1.0, 0.03, 0.08)
			if crew.boulder.visible and w.state in ["lift", "to_block", "set"] and crew.boulder.global_position.distance_to(crew._block_top()) > 0.04:
				_fall(crew.boulder, _flat(crew.boulder, _spot_by(m, 0.3), crew.BOULDER_R))
		"loader":
			for p in crew.ore.at_stage("hands"):
				var lie := Transform3D(p.node.global_basis.orthonormalized(), _spot_by(m, 0.2) + Vector3.UP * 0.09)
				crew.ore.pass_to(p, crew.ore, crew.ore.global_transform.affine_inverse() * lie, "floor", 0.35, 0.0)
		"carrier":
			if crew._box_on:
				_fall(crew.box, crew._box_home())
			elif crew.box.global_position.distance_to(crew._box_home().origin) < 0.25:
				crew._box_on = true
				_fall(crew.box, crew._box_home())
			else:
				_fall(crew.box, _flat(crew.box, _spot_by(m, 0.42), crew.BOX_HOME.y - 0.12))


## A thing with a long handle falls flat beside him: `butt` and `head` are how high its two ends then lie.
func _lay_down(n: Node3D, m: Node3D, long: float, butt: float, head: float) -> void:
	var open_way: Callable = _open_for(m)
	var at: Vector3 = _on_ground(n.global_position)
	if at.distance_to(m.global_position) > 1.2 or not open_way.call(m.global_position, at):
		at = _on_ground(m.global_position + m.global_basis.z.normalized() * 0.35)
	var ahead: float = m.rotation.y
	for turn in [0.7, -0.7, 0.3, -0.3, 1.2, -1.2, 1.8, -1.8, 2.6, PI]:
		var d := Vector3(sin(ahead + turn), 0.0, cos(ahead + turn))
		if open_way.call(at, at + d * long) or turn == PI:
			var up: Vector3 = (_on_ground(at + d * long) + Vector3.UP * head - at - Vector3.UP * butt).normalized()
			var x: Vector3 = up.cross(Vector3.UP).normalized()
			_fall(n, Transform3D(Basis(x, up, x.cross(up)), at + Vector3.UP * butt), 0.5)
			return


## The nearest clear ground to his hands for a thing `r` across.
func _spot_by(m: Node3D, r: float) -> Vector3:
	var open_way: Callable = _open_for(m)
	var fwd: Vector3 = m.global_basis.z.normalized()
	var side: Vector3 = m.global_basis.x.normalized()
	for d: Vector3 in [fwd * 0.55, fwd * 0.45 + side * 0.4, fwd * 0.45 - side * 0.4, side * 0.6, -side * 0.6, fwd * 0.35]:
		if open_way.call(m.global_position, m.global_position + d + d.normalized() * r):
			return _on_ground(m.global_position + d)
	return _on_ground(m.global_position + fwd * 0.3)


func _on_ground(p: Vector3) -> Vector3:
	return Vector3(p.x, SITE.ground(p), p.z)


static func _flat(n: Node3D, at: Vector3, up: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, n.global_rotation.y), at + Vector3.UP * up)


func _fall(n: Node3D, to: Transform3D, dur: float = 0.42) -> void:
	for l in loose:
		if l.node == n:
			loose.erase(l)
			break
	loose.append({"node": n, "from": n.global_transform, "to": to, "t": 0.0, "dur": dur})


# ---------------------------------------------------------------- afterwards
func step(delta: float) -> void:
	for l in loose.duplicate():
		l.t = minf(1.0, l.t + delta / l.dur)
		var k: float = l.t
		var from: Transform3D = l.from
		var to: Transform3D = l.to
		var at: Vector3 = from.origin.lerp(to.origin, k)
		at.y = lerpf(from.origin.y, to.origin.y, k * k)
		var size: Vector3 = to.basis.get_scale()
		l.node.global_transform = Transform3D(Basis(from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), k)) * Basis.from_scale(size), at)
		if l.t >= 1.0:
			loose.erase(l)
			crew._sound("drop", to.origin)
	for j in jobs():
		var m: Node3D = body(j)
		if m.down != "" and not m.gone and not m.resting and m.pool_at != Vector3.INF and not _pooled.has(m):
			_pooled[m] = true
			pools.append(Ep2BloodFx.pool(crew, m.pool_at, 0.55 if m.down == "dead" else 0.20, 4.0))
	if not waiting:
		return
	since += delta
	var law: Node = town.get("_law") if town != null else null
	if law != null and law.is_in_cell() and law.cell_elapsed() > PUT_RIGHT_AFTER:
		put_right()
	elif since > NOT_SEEN_AFTER and watched().distance_to(SITE.FRONT) > NOT_SEEN_FROM \
			and jobs().all(func(j) -> bool: return body(j).down == "" or body(j).global_position.distance_to(watched()) > NOT_SEEN_FROM):
		put_right()


## A new shift with the men who are left.
func put_right() -> void:
	waiting = false
	tidied += 1
	fright.clear()
	loose.clear()
	_hand_out_jobs()
	crew.start_shift()
	hands.start_shift()
	for j in jobs():
		var m: Node3D = body(j)
		if m.down == "dead":
			m.carry_off()
		elif m.down == "hurt":
			if not _seats.has(m):
				_seats[m] = _free_seat()
			var s: Array = SEATS[_seats[m]]
			m.patch_up(SITE.xform() * Vector3(s[0], 0.0, s[1]), SITE.YAW + float(s[2]) * PI * 0.5)
	for id in hands.shovels:                                         # nobody's shovel lies by the work
		if hands.by_id[id].m.down != "":
			_rest_shovel(id)


func _free_seat() -> int:
	for i in SEATS.size():
		if not i in _seats.values():
			return i
	return 0


func _rest_shovel(id: String) -> void:
	for row in hands.HANDS:
		if row[0] == id:
			var at: Vector3 = _on_ground(hands._w(row[3]))
			var up: Vector3 = Vector3(sin(SITE.YAW + float(row[4]) + 0.9), 0.0, cos(SITE.YAW + float(row[4]) + 0.9))
			var x: Vector3 = up.cross(Vector3.UP)
			hands.shovels[id].node.global_transform = Transform3D(Basis(x, up, x.cross(up)), at + Vector3.UP * 0.03)


## The kept jobs go to the men on their feet: each keeps his own when it is kept, and the rest fill the gaps. A man who is down ends up
## holding a job that nobody does.
func _hand_out_jobs() -> void:
	var n: int = men_up().size()
	var keep: Array = JOBS.slice(0, n) if n >= LINE else ALONE.slice(0, n)
	var spare: Array = JOBS.filter(func(id: String) -> bool: return not id in keep and body(_job(id)).down == "")
	for id in keep:
		if body(_job(id)).down == "":
			continue
		var from: Object = _job(spare.pop_back())
		var a: Node3D = body(_job(id))
		_give(_job(id), body(from))
		_give(from, a)


## The player starts again from before his last fight in town: nobody is left half way down and nothing in mid-air.
func roll_back() -> void:
	if waiting:
		put_right()
	fright.clear()
	for j in jobs():
		j.alert_t = 0.0
