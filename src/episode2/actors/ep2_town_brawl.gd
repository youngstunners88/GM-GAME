extends RefCounted
## Two townsmen who fall out. They meet and argue; that is between the two of them. If it comes to blows, the people who can see it are
## called on once: an able one goes in to part them, a few others come closer to root or to watch, each from a place of their own. When it
## is over everyone goes back to what they were doing. Gunfire, the draw and the story end it at once.
## `crowd` is the Ep2TownPeople this belongs to; one quarrel at a time.

const POSE := preload("res://src/episode2/actors/ep2_fight_pose.gd")
const FISTS := preload("res://src/episode2/actors/ep2_fists.gd")
const STATES := ["brawl_go", "brawl_stand"]          # walking to his place in it, and in his place
const FIGHTERS := ["clerk", "rancher", "bald_worker", "youth"]
const ABLE := ["rancher", "bald_worker", "clerk", "youth", "dressmaker", "lady"]      # fit to step between two men
const ROOTS := ["outgoing", "curious", "industrious", "busy"]    # temperaments that cheer a fight on
const GAP := 0.86                        # m between the two men
const APART_M := 1.3                     # m: further off than this they cannot quarrel
const SPOILING := 11.0                   # m one man will cross to have it out
const NEAR_PLAYER := 32.0                # m from Lil Blunt: nobody starts one where he cannot see it
const SEES := 16.0
const MAX_WITNESSES := 5                 # the one who parts them included
const PART_AT := 0.98                    # m from the middle, to the side of them both
const ROOT_AT := 2.6
const WATCH_AT := 3.9
const CHILD_AT := 5.2
const ELBOW_ROOM := 1.05
const LOITER_S := 9.0                    # the longest anyone walks to a place
const ARGUE_S := Vector2(6.0, 9.0)
const FIGHT_S := Vector2(13.0, 17.0)     # blown out on their own by then
const FIGHT_MIN := 7.0
const PART_S := 2.8
const MAX_S := 60.0
const FIRST_AFTER := Vector2(45.0, 90.0)
const REST_S := Vector2(200.0, 360.0)    # s from one quarrel to the next
const TO_BLOWS := 0.65
const HIT_SOUNDS := ["res://src/episode2/extras/audio/town/body_thud.wav", "res://src/episode2/extras/audio/town/bump_grunt_m.wav"]

var phase: String = ""                   # "" | meet | argue | fight | part | leave
var fighters: Array = []                 # two person ids
var roles: Dictionary = {}               # person id -> {role, wait, walk, goal, clip, timer, beat, moved}
var centre := Vector2.ZERO
var t: float = 0.0
var blows: int = 0
var called: int = 0                      # how often witnesses were looked for in this quarrel
var log: Array = []                      # {"phase", "why", "at"}, newest last
var aloud: bool = true                   # false while somebody with a story line has the floor
var _total: float = 0.0
var _ends: float = 0.0
var _to_blows: bool = false
var _turn: int = 0
var _beat: float = 0.0
var _landing: float = -1.0
var _next_at: float = -1.0
var _rng := RandomNumberGenerator.new()


func setup(seed_value: int) -> void:
	_rng.seed = seed_value
	_clear()
	_next_at = -1.0


## A save was loaded or the crowd was built again: nobody is in a quarrel, and the next one is some way off.
func forget() -> void:
	_clear()
	_next_at = -1.0


func has(id: String) -> bool:
	return roles.has(id)


func role_of(id: String) -> String:
	return str(roles[id].role) if roles.has(id) else ""


# ---------------------------------------------------------------- how one starts
## `a` walks over to `b` and has it out with him. With `to_blows` it ends in a fist fight, without it stays words. False when it cannot be.
func start(crowd: RefCounted, a_id: String, b_id: String, to_blows: bool) -> bool:
	if phase != "" or a_id == b_id or crowd._mode != "normal" or not crowd._cel.is_empty():
		return false
	var a: Variant = crowd.person(a_id)
	var b: Variant = crowd.person(b_id)
	if a == null or b == null or not _free(crowd, a) or not _free(crowd, b) or a.parcel_t > 0.0 or b.parcel_t > 0.0:
		return false
	var pa: Vector2 = crowd._pos(a)
	var pb: Vector2 = crowd._pos(b)
	if pa.distance_to(pb) > SPOILING or not _sees(crowd, pa, pb):
		return false
	if not POSE.install(a.folk, [POSE.GUARD, POSE.SWING]) or not POSE.install(b.folk, [POSE.GUARD, POSE.SWING]):
		return false
	var toward: Vector2 = (pa - pb).normalized() if pa != pb else Vector2.RIGHT
	var spot := Vector2.INF
	var way: Array[Vector2] = []
	if pa.distance_to(pb) > GAP + 0.1:
		for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3, PI]:
			var at: Vector2 = pb + toward.rotated(turn) * GAP
			way = _route(crowd, pa, at)
			if not way.is_empty():
				spot = at
				break
		if spot == Vector2.INF:
			return false
	_clear()
	fighters = [a_id, b_id]
	_to_blows = to_blows
	centre = (pb + (spot if spot != Vector2.INF else pa)) * 0.5
	_take(crowd, a, "fighter", 0.0, way)
	_take(crowd, b, "fighter", 0.0, [])
	_enter(crowd, "meet", "start")
	return true


func _free(crowd: RefCounted, p: RefCounted) -> bool:
	return not p.folk.dead and p.folk.visible and p.external_owner == "" and p.state in ["pause", "walk", "greet", "social"] and p.fear <= 0.0 \
		and not p.folk.use_height and p.bench_at == "" and not crowd._startle_left.has(p.id) and crowd._keep_clear_containing(crowd._pos(p)).is_empty()


## No wall of the town stands between the two points.
func _sees(crowd: RefCounted, a: Vector2, b: Vector2) -> bool:
	for w in crowd.navigation.walls:
		if Geometry2D.segment_intersects_segment(a, b, w[0], w[1]) != null:
			return false
	return true


## The walk from `a` to exactly `b`, [] when he cannot stand there or cannot get there without a long way round.
func _route(crowd: RefCounted, a: Vector2, b: Vector2) -> Array[Vector2]:
	var none: Array[Vector2] = []
	if not crowd.navigation.is_clear(b):
		return none
	if crowd.navigation.segment_clear(a, b):
		none.append(b)
		return none
	var way: Array[Vector2] = crowd.navigation.path(a, b)
	if way.is_empty() or not crowd.navigation.segment_clear(way[-1], b):
		return none
	way.append(b)
	var far: float = 0.0
	var last: Vector2 = a
	for q in way:
		far += last.distance_to(q)
		last = q
	return way if far < a.distance_to(b) * 1.8 + 3.0 else none


## He leaves what he was doing for his part in it. His errand, and the place booked for it, stay his.
func _take(crowd: RefCounted, p: RefCounted, role: String, wait: float, way: Array) -> void:
	roles[p.id] = {"role": role, "wait": wait, "walk": 0.0, "moved": not way.is_empty(), "beat": 0.0, "clip": str(p.folk._base_clip),
		"goal": p.waypoints[-1] if p.state == "walk" and not p.waypoints.is_empty() else crowd._pos(p),
		"walking": p.state == "walk", "timer": clampf(p.timer, 1.0, 8.0)}
	p.partner = ""
	p.folk.stop()
	p.waypoints.clear()
	for q: Vector2 in way:
		p.waypoints.append(q)
	p.blocked = 0.0
	p.state = "brawl_go" if not way.is_empty() else "brawl_stand"
	if role != "fighter" or way.is_empty():
		p.folk.hold_clip("Alert" if crowd._has_clip(p, "Alert") else "Observe")
	p.folk.face_point(Vector3(centre.x, 0.0, centre.y))


# ---------------------------------------------------------------- once a step
func step(crowd: RefCounted, dt: float, player: Vector3) -> void:
	if phase == "":
		if crowd.quarrels:
			_look_for_one(crowd, player)
		return
	t += dt
	_total += dt
	for id: String in roles.keys():
		var p: RefCounted = crowd.person(id)
		if p.folk.dead or p.state not in STATES:
			FISTS.clench(p.folk, false)
			if p.state in STATES:
				p.state = "pause"
			roles.erase(id)                                   # shot, shoved aside or run off: he is out of it
	if phase != "leave" and not (roles.has(fighters[0]) and roles.has(fighters[1])):
		end(crowd, "broken")
		return
	if _total > MAX_S:
		stop(crowd, "timeout")
		return
	match phase:
		"meet":
			if crowd.person(fighters[0]).state == "brawl_stand":
				if _gap(crowd) > APART_M:
					end(crowd, "apart")
				elif _gap(crowd) <= GAP + 0.06 or t > LOITER_S:
					_ends = _rng.randf_range(ARGUE_S.x, ARGUE_S.y)
					_enter(crowd, "argue", "")
				else:
					_close_in(crowd, dt, player)
		"argue":
			_argue(crowd, dt)
			if t > _ends:
				if _to_blows:
					_ends = _rng.randf_range(FIGHT_S.x, FIGHT_S.y)
					_enter(crowd, "fight", "")
					for id: String in fighters:
						crowd.person(id).folk.hold_clip(POSE.GUARD)
						FISTS.clench(crowd.person(id).folk, true)
					_call_witnesses(crowd, player)
				else:
					end(crowd, "talked out")
		"fight":
			_trade_blows(crowd, dt)
			if t > FIGHT_MIN and _landing < 0.0 and _parter_ready(crowd):
				_enter(crowd, "part", "parted")
				_shout(crowd)
				for id: String in fighters:
					crowd.person(id).folk.hold_clip("Alert")
					FISTS.clench(crowd.person(id).folk, false)
			elif t > _ends and _landing < 0.0:
				end(crowd, "spent")
		"part":
			if t > PART_S:
				end(crowd, "parted")
		"leave":
			if roles.is_empty():
				_rest(crowd)
	if phase != "" and phase != "leave":
		for id: String in fighters:
			if not crowd._keep_clear_containing(crowd._pos(crowd.person(id))).is_empty():
				end(crowd, "room")                            # one of the story's own needs the ground
				return


## One person's part this step.
func step_person(crowd: RefCounted, p: RefCounted, dt: float, player: Vector3) -> void:
	var r: Dictionary = roles.get(p.id, {})
	if r.is_empty():
		p.state = "pause"
		p.timer = 1.0
		p.folk.hold_clip("Observe")
		return
	r.wait -= dt
	if phase == "leave":
		if r.wait <= 0.0:
			_resume(crowd, p, r)
			roles.erase(p.id)
		return
	if p.state == "brawl_go":
		if r.wait > 0.0:
			return
		r.walk += dt
		if not p.waypoints.is_empty() and r.walk < LOITER_S:
			crowd._move(p, dt, player)
		if p.waypoints.is_empty() or r.walk >= LOITER_S or p.state == "pause":
			p.folk.stop()
			p.waypoints.clear()
			p.state = "brawl_stand"
			r.beat = 0.0
		return
	if r.role == "fighter":
		return
	p.folk.face_point(Vector3(centre.x, 0.0, centre.y))
	r.beat -= dt
	match r.role:
		"part":
			p.folk.hold_clip(POSE.APART if phase in ["fight", "part"] and crowd._pos(p).distance_to(centre) < 1.6 else "Alert")
		"root":
			if r.beat <= 0.0:
				r.beat = _rng.randf_range(1.6, 3.4)
				var roll: float = _rng.randf()
				crowd._cel_clip(p, "Cheer" if roll < 0.55 else ("Clap" if roll < 0.85 else "Alert"), _rng.randf_range(0.9, 1.2))
			if phase == "fight" and _may_shout(p):
				crowd._cel_voice(p, dt)
		_:
			if r.beat <= 0.0:
				r.beat = _rng.randf_range(2.6, 5.0)
				p.folk.hold_clip("Observe" if p.folk._base_clip == "Alert" else "Alert")


func _gap(crowd: RefCounted) -> float:
	return crowd._pos(crowd.person(fighters[0])).distance_to(crowd._pos(crowd.person(fighters[1])))


## The last step up to the other man.
func _close_in(crowd: RefCounted, dt: float, player: Vector3) -> void:
	var a: RefCounted = crowd.person(fighters[0])
	var here: Vector2 = crowd._pos(a)
	var to: Vector2 = crowd._pos(crowd.person(fighters[1]))
	var next: Vector2 = here.move_toward(to, 0.6 * dt)
	if not crowd._body_clear(next, a, player) or not crowd.navigation.segment_clear(here, next):
		t = LOITER_S
		return
	a.folk.walk_to(Vector3(next.x, 0.0, next.y), 0.6)
	a.folk.step(dt)
	a.folk.stop()


func _argue(crowd: RefCounted, dt: float) -> void:
	_beat -= dt
	if _beat > 0.0:
		return
	_beat = _rng.randf_range(1.1, 2.2)
	_turn = 1 - _turn
	for i in 2:
		var p: RefCounted = crowd.person(fighters[i])
		p.folk.face_point(crowd.person(fighters[1 - i]).folk.position)
		p.folk.hold_clip("Talk" if i == _turn else ("Alert" if _rng.randf() < 0.5 else "Observe"))


## They swing in turn; most land, and the man who is hit is thrown back off his balance.
func _trade_blows(crowd: RefCounted, dt: float) -> void:
	var on: RefCounted = crowd.person(fighters[_turn])
	var other: RefCounted = crowd.person(fighters[1 - _turn])
	if _landing >= 0.0:
		_landing -= dt
		if _landing < 0.0 and _rng.randf() < 0.85:
			blows += 1
			other.folk.reel()
			_thud(other)
		return
	_beat -= dt
	if _beat > 0.0:
		return
	_turn = 1 - _turn
	on = crowd.person(fighters[_turn])
	on.folk.face_point(crowd.person(fighters[1 - _turn]).folk.position)
	on.folk.gesture(POSE.SWING, 1.0, 0.08)
	_landing = POSE.SWING_LANDS
	_beat = _rng.randf_range(0.6, 1.2)


func _parter_ready(crowd: RefCounted) -> bool:
	for id: String in roles:
		if roles[id].role == "part":
			return crowd.person(id).state == "brawl_stand" and crowd._pos(crowd.person(id)).distance_to(centre) < 1.6
	return false


# ---------------------------------------------------------------- who sees it
## Looked for once, when the first fist goes up.
func _call_witnesses(crowd: RefCounted, player: Vector3) -> void:
	called += 1
	var near: Array = []
	for p in crowd.people:
		if p.id in fighters or not _free(crowd, p):
			continue
		var d: float = crowd._pos(p).distance_to(centre)
		if d < SEES and _sees(crowd, crowd._pos(p), centre):
			near.append([d, p])
	near.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var taken: Array = []                                     # places given away
	var parter: RefCounted = _send_parter(crowd, near, taken, player)
	var others: Array = near.map(func(n: Array) -> RefCounted: return n[1]).filter(func(p: RefCounted) -> bool: return p != parter)
	others = others.filter(func(p: RefCounted) -> bool: return not crowd._is_child(p)) + others.filter(func(p: RefCounted) -> bool: return crowd._is_child(p))
	others = others.slice(0, MAX_WITNESSES - (1 if parter != null else 0))
	var rooting: Array = others.filter(func(p: RefCounted) -> bool: return str(p.profile.temperament) in ROOTS and not crowd._is_child(p))
	if others.size() >= 2 and rooting.size() == others.size():
		rooting.pop_back()
	elif rooting.is_empty() and (others.size() >= 2 or parter == null):
		rooting = others.filter(func(p: RefCounted) -> bool: return not crowd._is_child(p)).slice(0, 1)
	for p: RefCounted in others:
		var role: String = "root" if p in rooting else "watch"
		_take(crowd, p, role, _rng.randf_range(0.3, 2.4), _ringside(crowd, p, ROOT_AT if role == "root" else (CHILD_AT if crowd._is_child(p) else WATCH_AT),
			taken, player))
		p.cel_voice_t = _rng.randf_range(0.8, 4.0)


## The nearest able one who can get to their side; a woman goes only when no man is much nearer.
func _send_parter(crowd: RefCounted, near: Array, taken: Array, player: Vector3) -> RefCounted:
	var fit: Array = near.filter(func(n: Array) -> bool: return n[1].id in ABLE and n[1].parcel_t <= 0.0)
	fit.sort_custom(func(x: Array, y: Array) -> bool:
		return x[0] + (4.0 if crowd.sex_of(x[1].id) == "f" else 0.0) < y[0] + (4.0 if crowd.sex_of(y[1].id) == "f" else 0.0))
	var line: Vector2 = (crowd._pos(crowd.person(fighters[1])) - crowd._pos(crowd.person(fighters[0]))).normalized()
	for n: Array in fit:
		var p: RefCounted = n[1]
		var side: Vector2 = Vector2(-line.y, line.x)
		if side.dot(crowd._pos(p) - centre) < 0.0:
			side = -side
		for s: Vector2 in [side, -side]:
			var at: Vector2 = centre + s * PART_AT
			var way: Array[Vector2] = _route(crowd, crowd._pos(p), at)
			if way.is_empty() or not crowd._body_clear(at, p, player) or not POSE.install(p.folk, [POSE.APART]):
				continue
			taken.append(at)
			_take(crowd, p, "part", _rng.randf_range(0.8, 1.8), way)
			return p
	return null


## A place of their own round the fight, as near as can be to the side they come from; [] when they stay where they are.
func _ringside(crowd: RefCounted, p: RefCounted, far: float, taken: Array, player: Vector3) -> Array[Vector2]:
	var here: Vector2 = crowd._pos(p)
	var stay: Array[Vector2] = []
	var d: float = here.distance_to(centre)
	var apart: Callable = func(q: Vector2) -> bool: return taken.all(func(o: Vector2) -> bool: return o.distance_to(q) >= ELBOW_ROOM)
	if (d > far - 0.5 and d < far + 1.2) and apart.call(here):
		taken.append(here)
		return stay
	var from: Vector2 = (here - centre).normalized() if d > 0.01 else Vector2.RIGHT
	for turn: float in [0.0, 0.4, -0.4, 0.8, -0.8, 1.2, -1.2, 1.6, -1.6, 2.1, -2.1]:
		var at: Vector2 = centre + from.rotated(turn) * far
		if not apart.call(at) or not _sees(crowd, at, centre) or not crowd._body_clear(at, p, player):
			continue
		var way: Array[Vector2] = _route(crowd, here, at)
		if not way.is_empty():
			taken.append(at)
			return way
	taken.append(here)
	return stay


# ---------------------------------------------------------------- how it ends
## It is over: they go back to their day one after another, the two men first.
func end(crowd: RefCounted, why: String) -> void:
	if phase in ["", "leave"]:
		return
	_enter(crowd, "leave", why)
	for id: String in roles:
		if id in fighters:
			crowd.person(id).folk.hold_clip("Alert")
			FISTS.clench(crowd.person(id).folk, false)
		roles[id].wait = _rng.randf_range(0.2, 0.9) if id in fighters else _rng.randf_range(0.8, 3.2)


## It is over this instant: gunfire, the draw, a story scene.
func stop(crowd: RefCounted, why: String) -> void:
	if phase == "":
		return
	for id: String in roles.keys():
		var p: RefCounted = crowd.person(id)
		FISTS.clench(p.folk, false)
		if p.folk.dead:
			p.state = "pause"
		elif p.state in STATES:
			_resume(crowd, p, roles[id])
	_enter(crowd, "leave", why)
	_rest(crowd)


func _resume(crowd: RefCounted, p: RefCounted, r: Dictionary) -> void:
	var anim: AnimationPlayer = p.folk.anim_player()
	if anim != null:
		anim.speed_scale = 1.0
	p.folk.stop()
	p.waypoints.clear()
	p.blocked = 0.0
	p.social_cd = maxf(p.social_cd, 30.0)
	p.state = "pause"
	p.timer = r.timer
	if r.role == "fighter":
		p.memories[fighters[1] if p.id == fighters[0] else fighters[0]] = crowd.elapsed
		p.timer = _rng.randf_range(0.2, 0.6)
	if not r.moved and not r.walking:
		p.folk.hold_clip(r.clip if r.clip in ["Idle", "Observe", "Rest", "Inspect", "Play", "Carry"] else "Observe")
		return
	p.folk.hold_clip("Observe")
	if p.destination == "" or crowd.reservations.get(p.destination, "") != p.id:
		return
	var way: Array[Vector2] = crowd.navigation.path(crowd._pos(p), r.goal)
	if way.is_empty():
		crowd._release(p)
		return
	p.waypoints = way
	p.state = "walk"


func _enter(crowd: RefCounted, next: String, why: String) -> void:
	phase = next
	t = 0.0
	_beat = 0.0
	_landing = -1.0
	log.append({"phase": next, "why": why, "at": crowd.elapsed})
	if log.size() > 32:
		log.pop_front()


func _rest(crowd: RefCounted) -> void:
	_clear()
	_next_at = crowd.elapsed + _rng.randf_range(REST_S.x, REST_S.y)


func _clear() -> void:
	phase = ""
	fighters = []
	roles.clear()
	t = 0.0
	_total = 0.0
	blows = 0
	called = 0


# ---------------------------------------------------------------- now and then, on its own
func _look_for_one(crowd: RefCounted, player: Vector3) -> void:
	if _next_at < 0.0:
		_next_at = crowd.elapsed + _rng.randf_range(FIRST_AFTER.x, FIRST_AFTER.y)
	if crowd.elapsed < _next_at or crowd._mode != "normal":
		return
	_next_at = crowd.elapsed + 4.0                            # nobody to quarrel just now: look again in a while
	var eye := Vector2(player.x, player.z)
	var men: Array = []
	for id: String in FIGHTERS:
		var p: Variant = crowd.person(id)
		if p != null and _free(crowd, p) and p.parcel_t <= 0.0 and crowd._pos(p).distance_to(eye) < NEAR_PLAYER:
			men.append(p)
	for i in men.size():
		for k in range(i + 1, men.size()):
			if start(crowd, men[i].id, men[k].id, _rng.randf() < TO_BLOWS):
				return


# ---------------------------------------------------------------- what is heard
func _may_shout(p: RefCounted) -> bool:
	if not aloud or not p.folk.is_inside_tree():
		return false
	var am: Node = p.folk.get_node_or_null("/root/AudioManager")
	return am == null or not am.is_voice_playing()


func _shout(crowd: RefCounted) -> void:
	for id: String in roles:
		var p: RefCounted = crowd.person(id)
		if roles[id].role == "part" and crowd.sex_of(id) == "m" and _may_shout(p):
			var am: Node = p.folk.get_node_or_null("/root/AudioManager")
			if am != null:
				am.call("sfx_at", &"shout_m_2", p.folk.global_position + Vector3(0.0, 1.55, 0.0), p.folk, -2.0)


func _thud(p: RefCounted) -> void:
	if not p.folk.is_inside_tree():
		return
	for i in HIT_SOUNDS.size():
		if i == 1 and not _may_shout(p) or not ResourceLoader.exists(HIT_SOUNDS[i]):
			continue
		var sp: AudioStreamPlayer3D = p.folk.get_node_or_null("Struck%d" % i) as AudioStreamPlayer3D
		if sp == null:
			sp = AudioStreamPlayer3D.new()
			sp.name = "Struck%d" % i
			sp.bus = "SFX"
			sp.unit_size = 6.0
			sp.max_distance = 45.0
			sp.stream = load(HIT_SOUNDS[i])
			sp.position = Vector3(0.0, 1.4, 0.0)
			sp.volume_db = -9.0 if i == 0 else -7.0
			p.folk.add_child(sp)
		sp.pitch_scale = _rng.randf_range(0.92, 1.08) * (1.35 if i == 0 else 1.0)
		sp.play()
