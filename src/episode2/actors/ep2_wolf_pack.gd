class_name Ep2WolfPack
extends Node3D
## The wolves that keep the bear woods' far sides: howls when he strays from the trail, barking shapes between the trunks when he goes
## on, then the pack. Each one sets out from far off, where trunks or mist hide it, and comes in on its own feet. They break off when he is back near the trail; the longer he stays, the more of them come, from behind him.
## Driven by WoodsQuadChamber.tick; on foot only.

enum Stage { CALM, HOWL, WARN, ATTACK, BREAK_OFF }

const SOUNDS := ["howl_1", "howl_2", "bark_1", "bark_2", "bark_3", "growl_1", "growl_2", "bite_1", "bite_2", "yelp_1", "death_1", "pant_run"]
## Metres from the nearest trail or road. The bears' own ground ends inside HOWL_D.
const HOWL_D := 42.0
const WARN_D := 52.0
const ATTACK_D := 62.0
const SAFE_D := 36.0
const HOWL_WARNING := 2.5                 # however fast he runs out there, he hears each warning first
const BARK_WARNING := 4.0
const HOWL_PATIENCE := 14.0
const WARN_PATIENCE := 10.0
const FIRST_PACK := 3
const POOL := 7
const AT_ONCE := 2                        # how many may be coming in at him at the same moment
const WAVE_EVERY := 11.0
const CIRCLE_R := 7.5
## A wolf joins this far from him, and only where he cannot see it: behind boughs, gone in the mist, or at his back.
const COME_FROM := Vector2(42.0, 62.0)
const FLANK_FROM := Vector2(36.0, 54.0)
const FAINT := 0.12                       # less than this share of it shows through the mist: not seen
const LANE := [18.0, 26.0, 35.0]           # metres from him where an incoming wolf should stand in the open
const HOLD_R := 20.0                      # how near they come while they only warn
const LOPE := 6.4
const FIRST_APART := 0.35                 # seconds between two of them setting out
## Who runs in the pack, in the order they are called: [coat, size, tone]. The first three he meets are three different wolves.
const POOL_COATS := [["gray", 1.05, Color.WHITE], ["white", 1.0, Color.WHITE], ["timber", 1.02, Color.WHITE], ["shadow", 1.06, Color.WHITE],
	["white", 0.95, Color(0.90, 0.85, 0.78)], ["timber", 0.94, Color(0.74, 0.76, 0.82)], ["shadow", 0.97, Color(1.22, 1.14, 1.04)]]
const MAN_R := 0.72                       # no wolf stands or runs inside Lil Blunt

var stage: int = Stage.CALM
var stage_t: float = 0.0
var wave: int = 0
var bites: int = 0
var kills: int = 0
var wolves: Array = []                    # Ep2Wolf, living and dead (bodies lie until the attempt is over)
var _woods: WoodsQuadChamber = null
var _wood: Ep2WolfWood = null
var _scene: PackedScene = null            # the timber wolf; set once every coat that is coming has loaded
var _scenes: Dictionary = {}              # coat name -> PackedScene
var _loading: bool = false
var _to_spawn: Array = []                 # [health, from his flanks and back?] one body at a time
var _spawn_cd: float = 0.0
var _place := Vector3.INF                 # the best place found so far for the next one
var _place_score: float = 1e9
var _trail_d: float = 0.0
var _trail_at := Vector2.ZERO
var _sense: float = 0.0
var _howl_cd: float = 0.0
var _bark_cd: float = 0.0
var _wave_cd: float = 0.0
var _shy: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup(woods: WoodsQuadChamber) -> void:
	name = "WolfPack"
	_woods = woods
	_wood = woods.wolf_wood
	_rng.seed = 4020


func is_hunting() -> bool:
	return stage in [Stage.WARN, Stage.ATTACK]


func living() -> Array:
	return wolves.filter(func(w: Ep2Wolf) -> bool: return w.is_alive())


func trail_distance() -> float:
	return _trail_d


func reset() -> void:
	for w: Ep2Wolf in wolves:
		w.set_mode(Ep2Wolf.Mode.HIDDEN)
		w.visible = false
	_to_spawn.clear()
	if _wood != null:
		_wood.clear_air()
		_wood.stir([])
	stage = Stage.CALM
	stage_t = 0.0
	wave = 0
	_howl_cd = 0.0
	_shy = 0.0


func tick(delta: float) -> void:
	var on_foot: bool = _woods._on_foot() and not _woods._mounted_transport and _woods._beat != WoodsQuadChamber.Beat.DROPOFF
	_sense -= delta
	if _sense <= 0.0:
		_sense = 0.2
		_measure()
	if not on_foot or _woods.get_player_position().z > WoodsQuadChamber.FOREST_END_Z:
		if stage != Stage.CALM and stage != Stage.BREAK_OFF:
			_enter(Stage.BREAK_OFF)
	stage_t += delta
	_howl_cd = maxf(0.0, _howl_cd - delta)
	_bark_cd = maxf(0.0, _bark_cd - delta)
	_shy = maxf(0.0, _shy - delta)
	if _scene == null and _loading:
		_poll_model()
	_spawn_cd -= delta
	if not _to_spawn.is_empty() and _scene != null:
		_look_for_place(bool(_to_spawn[0][1]), 7)
		if _spawn_cd <= 0.0:
			_spawn_cd = FIRST_APART
			_spawn_one()
	elif _to_spawn.is_empty():
		_place_score = 1e9
		_spawn_cd = FIRST_APART
	if _wood != null:
		_wood.tick(delta, _trail_d)
	match stage:
		Stage.CALM:
			if on_foot and _trail_d > HOWL_D and _trail_d < 400.0 and _load_model():
				_enter(Stage.HOWL)
		Stage.HOWL:
			if _howl_cd <= 0.0:
				_howl()
			if _trail_d < HOWL_D - 3.0:
				_enter(Stage.CALM)
			elif (_trail_d > WARN_D and stage_t > HOWL_WARNING) or stage_t > HOWL_PATIENCE:
				_enter(Stage.WARN)
		Stage.WARN:
			_tick_warning(delta)
			if _trail_d < SAFE_D + 2.0:
				_enter(Stage.BREAK_OFF)
			elif (_trail_d > ATTACK_D and stage_t > BARK_WARNING) or stage_t > WARN_PATIENCE:
				_enter(Stage.ATTACK)
		Stage.ATTACK:
			_tick_attack(delta)
			if _trail_d < SAFE_D:
				_enter(Stage.BREAK_OFF)
		Stage.BREAK_OFF:
			if living().is_empty() and stage_t > 2.0:
				_enter(Stage.CALM)
			elif on_foot and _trail_d > HOWL_D and stage_t > 3.0:
				_enter(Stage.WARN)                        # he turned round again: so do they
	for w: Ep2Wolf in wolves:
		if w.mode != Ep2Wolf.Mode.HIDDEN:
			_drive(w, delta)
			w.step(delta, _keep_out)
			w.shine_at(_player())
	if _wood != null and stage != Stage.CALM:
		var pushing: Array = []
		for w: Ep2Wolf in living():
			if w.speed > 1.0:
				pushing.append([w.position, clampf(w.speed / 9.0, 0.25, 0.8)])
		_wood.stir(pushing)


func _enter(s: int) -> void:
	stage = s
	stage_t = 0.0
	var hud: Node = _woods._hud
	match s:
		Stage.HOWL:
			_howl_cd = 0.0
			if hud:
				hud.toast("WOLVES! STAY NEAR THE TRAIL", 2.4)
		Stage.WARN:
			_bark_cd = 0.4
			for w: Ep2Wolf in living():
				w.set_mode(Ep2Wolf.Mode.PACE if _far(w.position) < HOLD_R + 4.0 else Ep2Wolf.Mode.APPROACH)
			if living().size() < FIRST_PACK:
				_call_wolves(FIRST_PACK - living().size(), false)
			if hud:
				hud.toast("THE PACK HAS SEEN YOU! TURN BACK", 2.2)
		Stage.ATTACK:
			_wave_cd = WAVE_EVERY
			for w: Ep2Wolf in living():
				w.set_mode(Ep2Wolf.Mode.CIRCLE)
			_sound_from_pack("growl_%d" % _rng.randi_range(1, 2), 4.0)
			if hud:
				hud.toast("THEY ARE COMING! RUN!", 2.0)
		Stage.BREAK_OFF:
			wave = 0
			_to_spawn.clear()
			for w: Ep2Wolf in living():
				w.set_mode(Ep2Wolf.Mode.FLEE)


# --- where he is -----------------------------------------------------------------------------------------------------------------

func _measure() -> void:
	var p3: Vector3 = _woods.get_player_position()
	var p := Vector2(p3.x, p3.z)
	_trail_d = 1e9
	for seg in _woods._segs_near(p.y, p.y, 420.0):
		var a: Vector2 = seg[0]
		var ab: Vector2 = (seg[1] as Vector2) - a
		var at: Vector2 = a + ab * clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		if p.distance_to(at) < _trail_d:
			_trail_d = p.distance_to(at)
			_trail_at = at


## Away from the trail, deeper into their ground.
func _outward() -> Vector3:
	var p: Vector3 = _woods.get_player_position()
	var o := Vector3(p.x - _trail_at.x, 0.0, p.z - _trail_at.y)
	return o.normalized() if o.length() > 0.5 else Vector3.RIGHT


func _player() -> Vector3:
	return _woods.get_player_position()


# --- the model, the bodies ---------------------------------------------------------------------------------------------------------

func _load_model() -> bool:
	if _scene != null:
		return true
	if not Ep2Extras.has(Ep2Wolf.MODEL):
		return false                              # the streamed pack is still on its way: no wolves without bodies
	if not _loading:
		_loading = ResourceLoader.load_threaded_request(Ep2Wolf.MODEL) == OK
		for c: String in Ep2Wolf.COATS:
			var path: String = Ep2Wolf.COATS[c]["model"]
			if path != Ep2Wolf.MODEL and Ep2Extras.has(path):
				ResourceLoader.load_threaded_request(path)
	return true


func _poll_model() -> void:
	for c: String in Ep2Wolf.COATS:
		var path: String = Ep2Wolf.COATS[c]["model"]
		if _scenes.has(c):
			continue
		var status: int = ResourceLoader.load_threaded_get_status(path)
		if status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			_scenes[c] = ResourceLoader.load_threaded_get(path)
	if _scenes.has("timber"):
		_scene = _scenes["timber"]
		_loading = false


## `n` more: from deeper in or, for an ambush, from his flanks and back.
func _call_wolves(n: int, ambush: bool) -> void:
	for i in n:
		_to_spawn.append([2 if (not ambush and i == n / 2) or wave >= 3 else 1, ambush])


func _far(at: Vector3) -> float:
	return Vector2(at.x - _player().x, at.z - _player().z).length()


## Can he see a wolf standing at `at`? Not when it is outside his view, when boughs and trunks are in the way, or when the mist has it.
func in_sight(at: Vector3) -> bool:
	var me: Vector3 = _player()
	var to := Vector2(at.x - me.x, at.z - me.z)
	var d: float = to.length()
	if d < 6.0:
		return true
	if to.normalized().dot(Vector2(sin(_woods._look_yaw), cos(_woods._look_yaw))) < 0.25:
		return false
	if _wood == null:
		return not _woods._los_blocked(Vector2(me.x, me.z), Vector2(at.x, at.z))
	return _wood.clearness(d) > FAINT and not _wood.screened(Vector2(me.x, me.z), Vector2(at.x, at.z))


## How far round him (radians from where the wolf is, near `wish`) there is a clear line between the two at `r` metres: a wolf that
## warns lets itself be seen.
func _open_turn(w: Ep2Wolf, r: float, wish: float) -> float:
	var me := Vector2(_player().x, _player().z)
	var out: Vector3 = Vector3(w.position.x - me.x, 0.0, w.position.z - me.y).normalized()
	for k in [0.0, 0.15, -0.15, 0.3, -0.3, 0.45, -0.45, 0.65, -0.65, 0.9, -0.9]:
		var off: float = float(k) * w.circle_dir
		var at: Vector3 = out.rotated(Vector3.UP, wish + off) * r
		if _wood == null or _wood.open_line(me, me + Vector2(at.x, at.z)):
			return wish + off
	return wish


## Look at a few more places the next one could set out from, and keep the best: far off, out of his sight, on standing ground, clear of the
## trail and of its pack mates. One that comes from the front should have an open lane for the rest of its way: he is to see it come.
func _look_for_place(ambush: bool, tries: int) -> void:
	var out: Vector3 = _outward()
	var me := Vector2(_player().x, _player().z)
	var gaze := Vector2(sin(_woods._look_yaw), cos(_woods._look_yaw))
	var ring: Vector2 = FLANK_FROM if ambush else COME_FROM
	for i in tries:
		var turn: float = _rng.randf_range(-1.15, 1.15)
		if ambush:
			turn = (1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(1.2, 2.5)
		var at: Vector3 = _player() + out.rotated(Vector3.UP, turn) * _rng.randf_range(ring.x, ring.y)
		if absf(at.x) > Ep2WolfWood.FAR_X + 8.0 or at.z < Ep2WoodsRim.edge_z(at.x) + 4.0:
			continue
		at = _keep_out(at, at)
		var bearing: Vector2 = (Vector2(at.x, at.z) - me).normalized()
		var from_trail: float = _woods._dist_segs(Vector2(at.x, at.z), _woods._segs_near(at.z, at.z, 60.0))
		var score: float = maxf(0.0, 26.0 - from_trail) * 2.0 + _rng.randf() * 3.0
		for w: Ep2Wolf in living():
			score += maxf(0.0, 7.0 - w.position.distance_to(at)) * 3.0
		if not ambush and bearing.dot(gaze) < 0.8:
			score += 12.0
		if score >= _place_score:
			continue
		if not ambush and _wood != null:
			for r in LANE:
				if not _wood.open_line(me, me + bearing * float(r)):
					score += 9.0
		if score < _place_score and in_sight(at):
			score += 200.0 - _far(at)                      # nowhere is hidden: then as far off as can be
		if score < _place_score:
			_place_score = score
			_place = at


func _spawn_one() -> void:
	var at: Vector3 = _place
	var found: bool = _place_score < 150.0 and not in_sight(at)      # he may have turned to it since
	_place = Vector3.INF
	_place_score = 1e9
	if not at.is_finite() or (not found and stage_t < 6.0):
		return                                              # no ground for one just now: it tries again
	var job: Array = _to_spawn.pop_front()
	var w: Ep2Wolf = null
	for e: Ep2Wolf in wolves:
		if e.mode == Ep2Wolf.Mode.HIDDEN:
			w = e
			break
	if w == null and wolves.size() < POOL:
		w = Ep2Wolf.new()
		var who: Array = POOL_COATS[wolves.size()]
		var c: String = who[0] if _scenes.has(who[0]) else "timber"
		w.build(_scenes[c], float(who[1]), c, who[2])
		add_child(w)
		wolves.append(w)
	if w == null:
		for e: Ep2Wolf in wolves:                          # every body is used: the oldest one lying far off, out of sight, is let go
			if e.mode == Ep2Wolf.Mode.DEAD and _far(e.position) > 14.0 and not in_sight(e.position) and (w == null or e.mode_t > w.mode_t):
				w = e
	if w == null:
		return
	var to: Vector3 = _player() - at
	w.alpha = int(job[0]) > 1
	w.pace = _rng.randf_range(0.92, 1.0) + 0.03 * float(mini(wave, 4))
	w.circle_dir = 1.0 if _rng.randf() < 0.5 else -1.0
	w.appear(at, atan2(to.x, to.z), int(job[0]), 3.4)
	if stage == Stage.ATTACK:
		w.set_mode(Ep2Wolf.Mode.CIRCLE)


# --- what each of them wants --------------------------------------------------------------------------------------------------------

func _tick_warning(_delta: float) -> void:
	if _howl_cd <= 0.0 and stage_t > 3.0:
		_howl()
	if _bark_cd > 0.0:
		return
	_bark_cd = _rng.randf_range(0.9, 1.9) * lerpf(1.0, 0.6, clampf(stage_t / WARN_PATIENCE, 0.0, 1.0))
	var pack: Array = living()
	if pack.is_empty():
		_woods._sfx3d("bark_%d" % _rng.randi_range(1, 3), _player() + _outward() * 26.0 + Vector3.UP, 6.0, _rng.randf_range(0.92, 1.05), 120.0)
		return
	var w: Ep2Wolf = pack[_rng.randi() % pack.size()]
	var growl: bool = _rng.randf() < 0.3
	if not growl:
		w.call_out("bark")
	_voice(w, ("growl_%d" % _rng.randi_range(1, 2)) if growl else ("bark_%d" % _rng.randi_range(1, 3)), 5.0)


func _tick_attack(delta: float) -> void:
	_wave_cd -= delta
	var pack: Array = living()
	if _to_spawn.is_empty() and (_wave_cd <= 0.0 or pack.size() < 2):
		wave += 1
		_wave_cd = maxf(6.0, WAVE_EVERY - 1.2 * float(wave))
		_call_wolves(mini(2 + wave / 2, POOL - 1 - pack.size()), true)
		_howl()
	if _shy > 0.0:
		return
	var coming: int = 0
	for w: Ep2Wolf in pack:
		if w.mode in [Ep2Wolf.Mode.CHARGE, Ep2Wolf.Mode.LUNGE]:
			coming += 1
	if coming >= AT_ONCE + (1 if wave >= 3 else 0):
		return
	var best: Ep2Wolf = null
	var best_score: float = 1e9
	var behind := -Vector3(sin(_woods._look_yaw), 0.0, cos(_woods._look_yaw))
	for w: Ep2Wolf in pack:
		if w.mode != Ep2Wolf.Mode.CIRCLE or w.mode_t < 0.5:
			continue
		var to: Vector3 = w.position - _player()
		var score: float = to.length() - 5.0 * to.normalized().dot(behind)      # the one he is not looking at goes first
		if score < best_score:
			best_score = score
			best = w
	if best != null:
		best.set_mode(Ep2Wolf.Mode.CHARGE)
		if best.voice_cd <= 0.0:
			best.voice_cd = 2.5
			_voice(best, "growl_%d" % _rng.randi_range(1, 2), 3.0)


func _drive(w: Ep2Wolf, delta: float) -> void:
	var p: Vector3 = _player()
	var to: Vector3 = p - w.position
	to.y = 0.0
	var d: float = to.length()
	w.look_at_point = p + Vector3(0.0, 1.0, 0.0)
	var top: float = Ep2Wolf.TOP_SPEED * w.pace
	match w.mode:
		Ep2Wolf.Mode.APPROACH:
			# in from the distance: a lope between the trunks, a walk for the last stretch, a little to one side of him
			if w.open_cd <= 0.0:
				w.open_cd = 0.8
				w.open_turn = _open_turn(w, minf(d, 32.0) if d > HOLD_R + 8.0 else HOLD_R, 0.0)
			w.goal = p + (-to.normalized()).rotated(Vector3.UP, w.open_turn) * minf(d - 4.0, 26.0 if d > 32.0 else HOLD_R - 2.0)
			w.goal_speed = LOPE * w.pace if d > HOLD_R + 14.0 else 3.0
			if d < HOLD_R + 1.5:
				w.goal_speed = 0.0
				w.set_mode(Ep2Wolf.Mode.PACE)
		Ep2Wolf.Mode.PACE:
			# back and forth between the trunks across his front, a little closer each pass
			if w.goal_speed <= 0.0:
				if w.mode_t > 1.4 + 0.35 * float(w.get_index() % 3) and w.stance == "alert":
					w.mode_t = 0.0
					w.circle_dir = -w.circle_dir
					var hold_r: float = lerpf(HOLD_R, 14.0, clampf(stage_t / WARN_PATIENCE, 0.0, 1.0))
					var arc: Vector3 = (-to.normalized()).rotated(Vector3.UP, _open_turn(w, hold_r, w.circle_dir * _rng.randf_range(0.25, 0.5)))
					w.goal = p + arc * hold_r
					w.goal_speed = _rng.randf_range(1.3, 3.6)
			elif w.position.distance_to(Vector3(w.goal.x, w.position.y, w.goal.z)) < 1.0 or w.mode_t > 4.0:
				w.goal_speed = 0.0
				w.mode_t = 0.0
			if d > HOLD_R + 12.0:
				w.set_mode(Ep2Wolf.Mode.APPROACH)
			elif d < 8.0:
				w.set_mode(Ep2Wolf.Mode.CHARGE)            # he walked right up to one
		Ep2Wolf.Mode.CIRCLE:
			var tangent: Vector3 = (-to.normalized()).rotated(Vector3.UP, w.circle_dir * (0.75 if d < CIRCLE_R * 1.6 else 0.2))
			w.goal = p + tangent * CIRCLE_R + _woods._player_vel * 0.5
			w.goal_speed = top if d > CIRCLE_R * 1.8 else maxf(6.2, _woods._player_vel.length() + 1.5)
		Ep2Wolf.Mode.CHARGE:
			var lead: float = clampf(d / top, 0.0, 0.6)
			w.goal = p + _woods._player_vel * lead
			w.goal_speed = top
			if d < 3.6 and to.normalized().dot(w.forward()) > 0.72:
				w.lunge(p + _woods._player_vel * 0.22)
				_voice(w, "bite_%d" % _rng.randi_range(1, 2), 3.0)
			elif w.mode_t > 6.0:
				w.set_mode(Ep2Wolf.Mode.CIRCLE)
		Ep2Wolf.Mode.LUNGE:
			if not w.bit and w.mode_t >= Ep2Wolf.BITE_AT and w.mode_t < Ep2Wolf.LUNGE_TIME:
				var jaws: Vector3 = w.position + w.forward() * 0.55
				if Vector2(jaws.x - p.x, jaws.z - p.z).length() < Ep2Wolf.BITE_REACH - 0.35 and absf(w.position.y - p.y) < 1.7 and p.y > -1.0:
					w.bit = true
					bites += 1
					_woods.wolf_bite(w.position + Vector3(0.0, 0.8, 0.0))
			if w.mode_t >= Ep2Wolf.LUNGE_TIME:
				var past: Vector3 = w.forward().rotated(Vector3.UP, w.circle_dir * 0.5)
				w.set_mode(Ep2Wolf.Mode.RECOVER)
				w.goal = w.position + past * 9.0
				w.goal_speed = top * 0.85
		Ep2Wolf.Mode.RECOVER:
			if w.mode_t > 1.1:
				w.circle_dir = 1.0 if _rng.randf() < 0.5 else -1.0
				w.set_mode(Ep2Wolf.Mode.CIRCLE)
		Ep2Wolf.Mode.FLEE:
			w.look_at_point = Vector3.INF
			w.goal = w.position + (_outward() + 0.6 * (-to.normalized())).normalized() * 14.0
			w.goal_speed = top * 0.9
			if stage == Stage.ATTACK and w.mode_t > 2.2:
				w.set_mode(Ep2Wolf.Mode.CIRCLE)
			elif stage == Stage.BREAK_OFF and w.mode_t > 1.0 and ((d > 34.0 and not in_sight(w.position)) or d > 90.0):
				w.set_mode(Ep2Wolf.Mode.HIDDEN)
				w.visible = false
	if w.is_alive() and w.mode != Ep2Wolf.Mode.LUNGE and w.goal_speed > 0.0:
		w.goal = _steer(w, w.goal)


## The heading bent round trunks, rocks and pack mates ahead, and away from the cliff.
func _steer(w: Ep2Wolf, goal: Vector3) -> Vector3:
	var dir := Vector3(goal.x - w.position.x, 0.0, goal.z - w.position.z)
	var dist: float = dir.length()
	if dist < 0.6:
		return goal
	dir /= dist
	if w.detour_t > 0.0:
		return w.position + dir.rotated(Vector3.UP, w.detour_side * 1.75) * 6.0
	var right := Vector3(dir.z, 0.0, -dir.x)
	var bend: float = 0.0
	var see: float = clampf(w.speed * 0.7, 2.0, 7.0)
	var here := Vector2(w.position.x, w.position.z)
	var in_way: Array = _woods._trees_near(here, 1)
	for r in _woods._obstacles._near(here + Vector2(dir.x, dir.z) * see * 0.5):                # a rock or a log: its nearest point to the line ahead
		var on_line: Vector2 = Geometry2D.get_closest_point_to_segment(((r[0] as Vector2) + (r[1] as Vector2)) * 0.5, here, here + Vector2(dir.x, dir.z) * see)
		in_way.append([Geometry2D.get_closest_point_to_segment(on_line, r[0], r[1]), float(r[2]) + 0.2])
	for t in in_way:
		var o := Vector3((t[0] as Vector2).x - w.position.x, 0.0, (t[0] as Vector2).y - w.position.z)
		var ahead: float = o.dot(dir)
		if ahead < -0.3 or ahead > minf(see, dist):
			continue
		var off: float = o.dot(right)
		var room: float = float(t[1]) + 0.75
		if absf(off) < room:
			bend -= (1.0 if off >= 0.0 else -1.0) * (1.0 - absf(off) / room * 0.5) * (1.0 - ahead / (see + 1.0)) * 1.5
	for e: Ep2Wolf in wolves:
		if e == w or not e.is_alive():
			continue
		var s: Vector3 = e.position - w.position
		if s.length() < 2.2 and s.length() > 0.01:
			bend -= signf(s.dot(right)) * 0.5
	var out: Vector3 = (dir + right * clampf(bend, -1.6, 1.6)).normalized()
	if w.position.z + out.z * see < Ep2WoodsRim.edge_z(w.position.x) + 2.0:
		out.z = maxf(out.z, 0.35)
	return w.position + out.normalized() * maxf(dist, 2.0)


## Where a wolf's shoulders fit: out of the trunks, the rocks, the headhouse and back from the cliff.
func _keep_out(from: Vector3, to: Vector3) -> Vector3:
	var q := Ep2WoodsRim.resolve(Vector3(to.x, 0.0, to.z), 0.45)
	var man := Vector2(q.x - _woods._player_pos.x, q.z - _woods._player_pos.z)
	if man.length() < MAN_R:
		var off: Vector2 = (man.normalized() if man.length() > 0.02 else Vector2(1, 0)) * MAN_R
		q = Vector3(_woods._player_pos.x + off.x, 0.0, _woods._player_pos.z + off.y)
	for t in _woods._trees_near(Vector2(q.x, q.z), 1):
		var tp: Vector2 = t[0]
		var r: float = float(t[1]) + 0.22
		var dv := Vector2(q.x - tp.x, q.z - tp.y)
		if dv.length() < r:
			var o: Vector2 = tp + (dv.normalized() if dv.length_squared() > 1e-6 else Vector2.RIGHT) * r
			q.x = o.x
			q.z = o.y
	q = _woods._obstacles.resolve(Vector3(from.x, 0.2, from.z), Vector3(q.x, 0.2, q.z))
	q.z = maxf(q.z, Ep2WoodsRim.edge_z(q.x) + 1.1)
	q.y = 0.0
	return q


# --- rounds ------------------------------------------------------------------------------------------------------------------------

func _trace(eye: Vector3, dir: Vector3, reach: float, with_dead: bool) -> Dictionary:
	var best: Dictionary = {}
	var best_t: float = reach
	for w: Ep2Wolf in wolves:
		if w.mode == Ep2Wolf.Mode.HIDDEN or (w.mode == Ep2Wolf.Mode.DEAD and not with_dead):
			continue
		for s in w.shapes():
			var t: float = WoodsQuadChamber._ray_capsule(eye, dir, s[0], s[1], float(s[2]))
			if t >= 0.0 and t <= best_t:
				best_t = t
				best = {"wolf": w, "t": t}
	if best.is_empty() or _woods._ray_tree_blocked(eye, dir, best_t, 0.0, 0.0) or _woods.shot_line.blocked(eye, dir, best_t):
		return {}
	return best


func wolf_on_ray(eye: Vector3, dir: Vector3, reach: float) -> bool:
	return not _trace(eye, dir, reach, false).is_empty()


## The round's first wolf, if one is nearer than `before` (what else is on the line). True when a wolf took it.
func shoot(eye: Vector3, dir: Vector3, reach: float, before: float) -> bool:
	var hit: Dictionary = _trace(eye, dir, minf(reach, before), true)
	if hit.is_empty():
		return false
	var w: Ep2Wolf = hit["wolf"]
	var at: Vector3 = eye + dir * (float(hit["t"]) - 0.12)
	WoodsQuadChamber.BLOOD_FX.wound(_woods.attempt_fx_root(), w, at, _woods._swing_force(dir) if _woods._melee else dir, 0.6, _woods._blow_kind())
	var alive: bool = w.is_alive()
	var killed: bool = w.take_hit(eye)
	if _woods._hud:
		_woods._hud.hit_marker(killed)
	if not alive:
		return true
	if killed:
		kills += 1
		_voice(w, "death_1", 5.0)
		WoodsQuadChamber.BLOOD_FX.pool(_woods.attempt_fx_root(), w.position + w.forward() * clampf(w.speed * 0.3, 0.0, 2.2), 0.55)
	else:
		_voice(w, "yelp_1", 5.0)
	# the shot checks the rest for a breath; the nearest one breaks away and comes round again
	_shy = 0.7 if wave < 2 else 0.35
	var near: Ep2Wolf = null
	for e: Ep2Wolf in living():
		if e != w and e.mode in [Ep2Wolf.Mode.CIRCLE, Ep2Wolf.Mode.CHARGE] and (near == null or e.position.distance_to(w.position) < near.position.distance_to(w.position)):
			near = e
	if near != null and stage == Stage.ATTACK:
		near.set_mode(Ep2Wolf.Mode.FLEE)
	if stage == Stage.WARN or stage == Stage.BREAK_OFF:
		if stage == Stage.WARN:
			_enter(Stage.ATTACK)                       # he drew first blood: no more warnings
	return true


# --- voices --------------------------------------------------------------------------------------------------------------------------

func _voice(w: Ep2Wolf, id: String, db: float) -> void:
	_woods._sfx3d(id, w.position + Vector3(0.0, 0.9, 0.0), db, _rng.randf_range(0.93, 1.07) * (0.92 if w.alpha else 1.0), 110.0)


func _sound_from_pack(id: String, db: float) -> void:
	for w: Ep2Wolf in living():
		_voice(w, id, db)
		return


func _howl() -> void:
	_howl_cd = _rng.randf_range(4.5, 7.5)
	var far: Vector3 = _player() + _outward().rotated(Vector3.UP, _rng.randf_range(-0.9, 0.9)) * _rng.randf_range(32.0, 46.0)
	_woods._sfx3d("howl_%d" % _rng.randi_range(1, 2), far + Vector3.UP, 12.0, _rng.randf_range(0.93, 1.05), 220.0)
	for w: Ep2Wolf in living():
		if w.speed < 0.3 and stage == Stage.WARN:
			w.call_out("howl")
			return
