class_name Ep2BearBrain
extends RefCounted
## One bear's mind in the living wood (founder 2026-10-13: "the bears are not active, they have no awareness of their enemies ...
## they should all have personality and individual character"). Three layers, kept apart (design/ep2/LIVING_WOODS_CONTRACT.md):
##   ROUTINE   what he does when nothing is wrong: patrol a beat, roam and sniff, read a magazine on a stump, sleep it off by a
##             log, keep watch on a rock (archers), or wait by the road (road ambushers).
##   AWARENESS unaware -> suspicious (heard / half-saw something: "?") -> investigating (walks to where it came from) -> alert
##             (saw Lil Blunt: "!") -> searching (lost him: looks around the last known spot, then gives up and goes back).
##   COMBAT    brawlers run in and swipe (Leap_and_Punch: telegraphed wind-up, a hit only if still in reach at the strike);
##             archers keep their distance, draw (Archery_Aim), loose a real arrow (warning, flight, miss or hit). Hit
##             reaction, death (Shot_and_Fall_Backward) - the body stays where it fell.
## Sight: range + field of view + dwell (a meter fills while he can see Lil Blunt; walking fills it slower than running, standing
## still slower still) and trunks block the view. Hearing: an event at a position with a loudness radius; how much of it this bear
## catches depends on his ears, his routine (asleep / nose in a magazine) and distance. An unconfirmed sound gives a PLACE to check,
## never Lil Blunt's exact position. A bear who sees Lil Blunt roars, and only bears within earshot of the roar come to look.
## Pure logic over an Ep2Actor; the woods chamber owns the world queries (`world` callbacks) and steps every brain.

enum Aware { UNAWARE, SUSPICIOUS, INVESTIGATE, ALERT, SEARCH, DEAD }

signal roared(bear: Ep2BearBrain, at: Vector3)
signal arrow_loosed(bear: Ep2BearBrain, from: Vector3, to: Vector3)
signal swiped(bear: Ep2BearBrain)
signal died(bear: Ep2BearBrain)
signal spotted(bear: Ep2BearBrain)
signal swing_started(bear: Ep2BearBrain)

# A tree_jump is a road bear routine, with one finite, shootable flight per attempt.
var tree_phase: String = "perch"
var _tree_t: float = 0.0
var _tree_warning: float = 1.2
var _tree_duration: float = 1.15
var _tree_from: Vector3 = Vector3.ZERO
var _tree_to: Vector3 = Vector3.ZERO
var _fall_velocity: Vector3 = Vector3.ZERO

var actor: Ep2Actor = null
## Personality (see PERSONALITIES in woods_quad.gd): name, routine, sight, fov, ears, react, role, hp, speeds, voice pitch.
var p: Dictionary = {}
var aware: int = Aware.UNAWARE
var hp: int = 2
## Full health (hp at spawn) and the pick swings landed so far: a bear takes Ep2ArmoryState.PICK_HITS_BEAR landed swings from full health
## (fewer once a round has already wounded it, in proportion).
var hp_max: int = 2
## Seconds the hit flinch holds before he carries on (charging, as a rule); and the wounds taken so far (probes and gates read it).
const PLAYER_BODY_R := 0.35                     # K2: Lil Blunt's body (bears stop at contact)
const HIT_FLINCH := 0.5
## G9 (FIX THE SHIT 2, founder 2026-12-09: "the bears are still to stupid. The grass making noise should immediately alert them. They are
## also still not vicious enough"): the noises that ALERT on the frame they are heard (no "?", no react delay, facing the sound); a sleeping
## bear gets one wake beat (Ep2BearKit.WAKE_TIME) and comes up alert. Aggression: an alert bear charges at VICIOUS_RUN x its personality's
## run, recovers SWIPE_COOL_MIN..+SWIPE_COOL_RAND between swipes (was 1.0..1.6 s), and hunts CHASE_FORGET_S before he gives up (was 9 s).
const ALERT_NOISES := ["rustle"]
const VICIOUS_RUN := 1.25
const SWIPE_COOL_MIN := 0.45
const SWIPE_COOL_RAND := 0.3
const CHASE_FORGET_S := 20.0
var _alert_on_wake: bool = false
var wounds: int = 0
var pick_hits: int = 0
var arrows: int = 6
var suspicion: float = 0.0           # 0..1 sight meter: 1 = he has seen Lil Blunt
var scent: float = 0.0               # 0..1 smell meter: 1 = he has caught Lil Blunt's scent on the wind (a place to check, never a lock)
var target: Vector3 = Vector3.ZERO   # the place he goes to look at / the last position he SAW Lil Blunt
var home: Vector3 = Vector3.ZERO
var route: Array = []                # patrol points (Vector3)
var route_i: int = 0
var _t: float = 0.0                  # time in the current routine / awareness step
var _react: float = -1.0             # >= 0: counting down to react to a sound
var _pause: float = 0.0
var _attack_t: float = -1.0          # >= 0: an attack is winding up / recovering
var _attack_kind: String = "leap"    # which brawler attack is playing: swipe (rear up, claw slash), bite (lunge + shake) or the old leap
var _strike_at: float = 0.55         # seconds into the attack at which the blow connects
var _reach: float = 2.6              # how close the player must still be when it connects
var _attack_end: float = 1.5         # seconds the whole attack takes (the heavier mocap blows run longer, motion fix T2)
var _cool: float = 0.0
var _rng := RandomNumberGenerator.new()
var _sense_t: float = 0.0
var _roared: bool = false
var _hit_t: float = 0.0
## Set by the chamber every frame: may this bear start an attack now (a small active-attack budget, contract), does he
## have a clear line to Lil Blunt (no trunk in the way), and how far ahead of Lil Blunt a brawler should run (a moving quad).
var may_attack: bool = true
var has_los: bool = true
var lead: Vector3 = Vector3.ZERO


func _init(a: Ep2Actor, personality: Dictionary, seed_value: int) -> void:
	actor = a
	p = personality
	hp = int(p.get("hp", 2))
	hp_max = maxi(1, hp)
	arrows = int(p.get("arrows", 6 if role() == "archer" else 0))
	home = a.position
	_rng.seed = seed_value
	_sense_t = _rng.randf() * 0.2
	var r: Array = p.get("route", [])
	for v in r:
		route.append(Vector3(v.x, 0.0, v.y) if v is Vector2 else v)
	_enter_routine()


func display_name() -> String: return str(p.get("name", "Bear"))
func role() -> String: return str(p.get("role", "brawler"))
func routine() -> String: return str(p.get("routine", "idle"))
func is_dead() -> bool: return aware == Aware.DEAD
func is_alert() -> bool: return aware == Aware.ALERT
func is_unaware() -> bool: return aware == Aware.UNAWARE
func awareness_name() -> String: return Aware.keys()[aware]


# --- routine -------------------------------------------------------------------------------------------------------

func _enter_routine() -> void:
	_t = 0.0
	match routine():
		"read":
			actor.stop()
			Ep2BearKit.pose(actor, "sit_read")
		"sleep":
			actor.stop()
			Ep2BearKit.pose(actor, "sleep")
		"watch", "road":
			actor.stop()
			Ep2BearKit.pose(actor, "aim" if role() == "archer" else "idle")
		_:
			Ep2BearKit.pose(actor, "idle")
			_pause = 0.5 + _rng.randf() * 1.5
	if p.has("face"):
		actor.face_yaw(float(p["face"]))
	Ep2BearKit.set_mark(actor, "", Color.WHITE)


func _step_routine(delta: float) -> void:
	if bool(p.get("_returning", false)):
		if actor.is_walking():
			return
		p["_returning"] = false                          # home again: back on the stump / down for the nap / on watch
		_enter_routine()
		return
	match routine():
		"patrol":
			if actor.is_walking():
				return
			if _pause > 0.0:
				_pause -= delta
				if _pause <= 0.0 and not route.is_empty():
					route_i = (route_i + 1) % route.size()
					actor.walk_to(route[route_i], float(p.get("walk", 1.1)))
					Ep2BearKit.pose(actor, "walk")
				return
			# arrived: look around (an archer scans with the bow), then go on
			Ep2BearKit.pose(actor, "aim" if role() == "archer" else "idle")
			_pause = float(p.get("pause", 2.5)) + _rng.randf() * 1.5
		"roam":
			if actor.is_walking():
				return
			if _pause > 0.0:
				_pause -= delta
				if _pause <= 0.0:
					var r: float = float(p.get("roam_r", 9.0))
					var a: float = _rng.randf() * TAU
					var to: Vector3 = home + Vector3(cos(a), 0.0, sin(a)) * r * (0.4 + 0.6 * _rng.randf())
					actor.walk_to(to, float(p.get("walk", 0.9)))
					Ep2BearKit.pose(actor, "walk")
				return
			# a sniff about, the odd grumpy stomp
			Ep2BearKit.pose(actor, "stomp" if _rng.randf() < float(p.get("stomp", 0.25)) else "idle")
			_pause = 2.5 + _rng.randf() * 3.0
		"watch", "road":
			# a sentry scans his sector: a slow sweep either side of where he faces
			if p.has("face") and float(p.get("sweep", 0.0)) > 0.0:
				actor.face_yaw(float(p["face"]) + float(p["sweep"]) * sin(_t * 0.32 + float(p.get("phase", 0.0))))
		"read", "sleep":
			pass


# --- senses (called by the woods chamber) ----------------------------------------------------------------------------

## How sharp his eyes and ears are right now (asleep: barely; nose in a magazine: half).
func _attention() -> float:
	if aware != Aware.UNAWARE:
		return 1.0
	match routine():
		"sleep":
			return 0.0
		"read":
			return 0.45
	return 1.0


func _ear() -> float:
	var e: float = float(p.get("ears", 1.0))
	if aware == Aware.UNAWARE:
		match routine():
			"sleep":
				e *= 0.35
			"read":
				e *= 0.6
	return e


## A sound at `at` that carries `radius` metres (footstep, run, shot, engine, a roar). `exact` = a sound that gives away
## the source itself (a gunshot close by) rather than just a direction.
func hear(at: Vector3, radius: float, kind: String) -> void:
	if routine() == "tree_jump" or aware == Aware.DEAD or aware == Aware.ALERT:
		return
	var d: float = Vector2(at.x - actor.position.x, at.z - actor.position.z).length()
	var reach: float = radius * _ear()
	if d > reach:
		return
	# a place to check, not his exact position: the further away, the vaguer
	var blur: float = clampf(d * 0.18, 0.5, 8.0)
	target = at + Vector3((_rng.randf() - 0.5) * blur, 0.0, (_rng.randf() - 0.5) * blur)
	if kind in ALERT_NOISES:
		if routine() == "sleep" and Ep2BearKit.pose_name(actor) == "sleep":
			Ep2BearKit.pose(actor, "wake")                     # one wake beat, then he is up and coming
			aware = Aware.SUSPICIOUS
			_t = 0.0
			_react = Ep2BearKit.WAKE_TIME
			_alert_on_wake = true
			target = at
			Ep2BearKit.set_mark(actor, "!", Color(1.0, 0.2, 0.15))
			return
		_go_alert(at)
		return
	if aware == Aware.UNAWARE or aware == Aware.SEARCH:
		aware = Aware.SUSPICIOUS
		_t = 0.0
		var react: float = float(p.get("react", 1.2))
		if routine() == "sleep":
			react += 1.8                                        # groggy
		if kind == "shot" and d < reach * 0.4:
			react *= 0.5
		if routine() == "sleep" and Ep2BearKit.pose_name(actor) == "sleep":
			Ep2BearKit.pose(actor, "wake")                     # rolls up off the ground (the fall, played backward)
			react = maxf(react, Ep2BearKit.WAKE_TIME)
		_react = react
		Ep2BearKit.set_mark(actor, "?", Color(1.0, 0.8, 0.2))
		if Ep2BearKit.pose_name(actor) != "wake":
			actor.face_point(at)


## Where his eyes point. An alert archer stands side-on in the bow stance (his body turned a quarter left of the target, see
## _step_combat), but his head and the arrow are on the target - so he keeps seeing what he is shooting at.
func gaze_yaw() -> float:
	if role() == "archer" and aware == Aware.ALERT:
		return actor.facing + PI * 0.5
	return actor.facing


## SIGHT (founder 2026-11-29: "peripheral / distant visual contact -> confused / investigate, not instant lock; see and lock only
## when relatively close and more directly in front"). What he sees sets how SURE he is. Only a clear look - inside LOCK range
## (half his sight, never under LOCK_MIN_M) and inside LOCK_CONE_DEG of where his eyes point, or right beside him - can fill the
## meter to "!". From the side of his view or far off it stops at PERIPHERAL_CAP: "?", he turns toward it and walks over to look
## (INVESTIGATE), and only the closer, straighter look on the way confirms it. Off-axis looks also fill the meter more slowly.
const LOCK_CONE_DEG := 32.0
const LOCK_MIN_M := 7.0
const LOCK_BESIDE_M := 3.0
const PERIPHERAL_CAP := 0.72

## How far a clear look can lock on right now (his routine's attention included).
func lock_range() -> float:
	return maxf(LOCK_MIN_M, float(p.get("sight", 24.0)) * _attention() * 0.5)


## Would seeing Lil Blunt at `pos` right now be a clear, lockable look (close and in front, or right beside him)?
func clear_look(pos: Vector3) -> bool:
	var to: Vector3 = pos - actor.position
	to.y = 0.0
	var d: float = to.length()
	if d <= LOCK_BESIDE_M:
		return true
	var fwd := Vector3(sin(gaze_yaw()), 0.0, cos(gaze_yaw()))
	return d <= lock_range() and fwd.angle_to(to / maxf(d, 0.001)) <= deg_to_rad(LOCK_CONE_DEG)


## Called a few times a second by the chamber: can he see Lil Blunt at `eye` (feet `pos`)? `exposure` 0..1 (still / walking /
## running), `blocked` = a trunk is in the way.
func look(pos: Vector3, exposure: float, blocked: bool, delta: float) -> void:
	if routine() == "tree_jump" or aware == Aware.DEAD:
		return
	var to: Vector3 = pos - actor.position
	to.y = 0.0
	var d: float = to.length()
	var sight: float = float(p.get("sight", 24.0)) * _attention()
	var fov: float = deg_to_rad(float(p.get("fov", 110.0))) * 0.5
	var fwd := Vector3(sin(gaze_yaw()), 0.0, cos(gaze_yaw()))
	var ang: float = fwd.angle_to(to / maxf(d, 0.001))
	var in_view: bool = d < sight and d > 0.1 and ang < fov and not blocked
	if aware == Aware.ALERT:
		if in_view or d < 4.0:
			target = pos
			_t = 0.0
		return
	if in_view:
		var near_k: float = 1.0 - d / maxf(sight, 0.1)
		var frontal: float = 1.0 - smoothstep(deg_to_rad(LOCK_CONE_DEG), maxf(fov, deg_to_rad(LOCK_CONE_DEG) + 0.01), ang)
		var rate: float = delta * (0.35 + 2.2 * near_k) * exposure * float(p.get("eyes", 1.0)) * lerpf(0.35, 1.0, frontal)
		var clear: bool = clear_look(pos)
		var cap: float = 1.0 if clear else PERIPHERAL_CAP
		suspicion = maxf(suspicion, minf(cap, suspicion + rate))
		if aware == Aware.UNAWARE and suspicion > 0.25:
			aware = Aware.SUSPICIOUS
			target = pos
			_react = float(p.get("react", 1.2))
			actor.face_point(pos)
		elif not clear and suspicion >= PERIPHERAL_CAP - 0.01 and (aware == Aware.SUSPICIOUS or aware == Aware.INVESTIGATE):
			target = pos                                         # "what was that?": he heads for where he half-saw it
		if suspicion >= 1.0:
			_go_alert(pos)
	else:
		suspicion = maxf(0.0, suspicion - delta * 0.12)
	if aware == Aware.SUSPICIOUS or aware == Aware.INVESTIGATE:
		var q: float = suspicion
		Ep2BearKit.set_mark(actor, "?" if q < 0.6 else "?!", Color(1.0, 0.8 - 0.4 * q, 0.2))


## SMELL (founder 2026-11-29: "good hearing and good smell"). The breeze carries Lil Blunt's scent downwind. A bear downwind of him
## and inside his nose's reach (SMELL_M x "nose", far shorter upwind, a little less asleep) fills a slow scent meter; when it is full
## he knows something is near - the same blurred PLACE to check a sound gives, never his exact position and never a lock ("!").
## `wind` = the direction the air moves (unit, y 0). Called with the sight ticks.
const SMELL_M := 7.0
const SMELL_FILL_S := 3.0

func smell(at: Vector3, wind: Vector3, delta: float) -> void:
	if routine() == "tree_jump" or aware == Aware.DEAD or aware == Aware.ALERT:
		return
	var off := Vector3(actor.position.x - at.x, 0.0, actor.position.z - at.z)
	var d: float = off.length()
	var downwind: float = 1.0 if d < 0.01 else clampf(0.55 + 0.45 * wind.dot(off / d), 0.1, 1.0)
	var reach: float = SMELL_M * float(p.get("nose", 1.0)) * downwind * (0.6 if routine() == "sleep" and aware == Aware.UNAWARE else 1.0)
	if d > reach:
		scent = maxf(0.0, scent - delta * 0.08)
		return
	scent = minf(1.0, scent + delta * (0.35 + 0.65 * (1.0 - d / reach)) / SMELL_FILL_S)
	if scent >= 1.0 and (aware == Aware.UNAWARE or aware == Aware.SEARCH):
		scent = 0.5
		hear(at, (d + 0.5) / maxf(_ear(), 0.05), "smell")


## Another bear roared at `at` (he saw Lil Blunt there): anyone who hears it comes to look - they do not know where the player is.
func ally_roar(at: Vector3) -> void:
	hear(at, 34.0, "roar")


func _go_alert(pos: Vector3) -> void:
	aware = Aware.ALERT
	target = pos
	suspicion = 1.0
	_t = 0.0
	_cool = 0.6 + _rng.randf() * 0.6
	Ep2BearKit.set_mark(actor, "!", Color(1.0, 0.2, 0.15))
	actor.face_point(pos)
	if not _roared:
		_roared = true
		Ep2BearKit.pose(actor, "stomp")
		roared.emit(self, actor.position)
	spotted.emit(self)


## Something (the quad's engine, a shot right next to him) leaves no doubt: straight to alert.
func alarm(pos: Vector3) -> void:
	if routine() != "tree_jump" and aware != Aware.DEAD and aware != Aware.ALERT:
		_go_alert(pos)


# --- damage ----------------------------------------------------------------------------------------------------------

## A bullet hit him. Returns true if it killed him.
## One landed pickaxe swing. Founder 2026-11-22: four from full health to kill a bear; each earlier one wounds (hit pose, blood, alert).
## A bear a round has already wounded needs proportionally fewer (never less than one). True when this swing killed it.
func take_pick_hit(from: Vector3, source: String = "") -> bool:
	if aware == Aware.DEAD:
		return false
	pick_hits += 1
	if pick_hits >= pick_hits_needed():
		hp = 1
		return take_hit(from, source)
	_flinch(from)
	return false


## Landed swings that kill this bear from its present health (full health = Ep2ArmoryState.PICK_HITS_BEAR).
func pick_hits_needed() -> int:
	return maxi(1, ceili(float(Ep2ArmoryState.PICK_HITS_BEAR) * float(hp) / float(hp_max)))


func take_hit(from: Vector3, source: String = "") -> bool:
	if aware == Aware.DEAD:
		return false
	hp -= 1
	if hp <= 0:
		aware = Aware.DEAD
		actor.stop()
		Ep2BearKit.pose(actor, "dead")
		Ep2BearKit.set_mark(actor, "", Color.WHITE)
		set_meta("killed_by", source)
		died.emit(self)
		return true
	_flinch(from)
	return false


## A wound that does not kill: he goes alert on the shooter AND visibly takes it - the hit flinch plays for HIT_FLINCH s before the
## charge, at any range (founder 2026-12-09, G8: "If a bear is shot it should react period"). The alert roar used to be posed AFTER
## the flinch, so on the first wound the stomp replaced it on the same frame: from 80 m a hit bear just stood and stomped, and it read
## as a miss until he was close.
func _flinch(from: Vector3) -> void:
	if aware != Aware.ALERT:
		_go_alert(from)
	_hit_t = HIT_FLINCH
	wounds += 1
	Ep2BearKit.pose(actor, "hit")


# --- per frame -------------------------------------------------------------------------------------------------------

## `player` = Lil Blunt's feet. Returns nothing; attacks are signalled (the chamber resolves damage).
func step(delta: float, player: Vector3) -> void:
	_t += delta
	# K2 (founder 2026-12-15: "the bears ... walked through Lil Blunt when attacking him"): Lil Blunt is a solid body to every bear; a
	# charge stops at contact (Ep2Actor solid bodies) and the swipe or bite lands from there.
	if actor != null:
		actor.bodies = [[Vector2(player.x, player.z), PLAYER_BODY_R]]
	Ep2BearKit.tick_pose(actor, delta)
	if routine() == "tree_jump":
		_step_tree_jump(delta, player)
		return
	if aware == Aware.DEAD:
		actor.step(delta)
		return
	if _hit_t > 0.0:
		_hit_t -= delta
		actor.step(delta)
		return
	match aware:
		Aware.UNAWARE:
			_step_routine(delta)
		Aware.SUSPICIOUS:
			if _react >= 0.0:
				_react -= delta
				if _react < 0.0 and _alert_on_wake:
					_alert_on_wake = false
					_go_alert(target)
				elif _react < 0.0:
					# up from the stump / the nap; then walk over to have a look
					aware = Aware.INVESTIGATE
					_t = 0.0
					actor.walk_to(target, float(p.get("walk", 1.1)) * 1.1)
					Ep2BearKit.pose(actor, "walk")
			elif _t > 6.0:
				_calm_down()
		Aware.INVESTIGATE:
			if not actor.is_walking():
				if _t < 30.0 and Ep2BearKit.pose_name(actor) == "walk":
					Ep2BearKit.pose(actor, "aim" if role() == "archer" else "idle")       # looks around where the noise was
					_pause = 3.5
				_pause -= delta
				if _pause <= 0.0:
					_calm_down()
		Aware.ALERT:
			_step_combat(delta, player)
		Aware.SEARCH:
			if not actor.is_walking():
				_pause -= delta
				if _pause <= 0.0:
					if _t > 14.0:
						_calm_down()
					else:
						var a: float = _rng.randf() * TAU
						actor.walk_to(target + Vector3(cos(a), 0.0, sin(a)) * 5.0, float(p.get("walk", 1.1)))
						Ep2BearKit.pose(actor, "walk")
						_pause = 2.0
	actor.step(delta)


## Chamber owns rail/proximity and the audible warning; senses cannot pull a perched bear off his branch early.
func warn_tree_jump(landing: Vector3, warning: float, duration: float) -> void:
	if is_dead() or tree_phase != "perch":
		return
	tree_phase = "warning"
	_tree_t = 0.0
	_tree_warning = warning
	_tree_duration = duration
	_tree_from = actor.position
	_tree_to = landing
	_tree_to.y = 0.0
	actor.stop()
	actor.face_point(landing)
	Ep2BearKit.set_mark(actor, "!", Color(1.0, 0.7, 0.2))


func _step_tree_jump(delta: float, player: Vector3) -> void:
	actor.stop()
	if is_dead():
		# A shot cancels all damage immediately. Momentum carries a falling corpse to the ground, where it stays.
		if actor.position.y > 0.0:
			_fall_velocity.y -= 18.0 * delta
			actor.position += _fall_velocity * delta
			actor.position.y = maxf(0.0, actor.position.y)
		actor.step(delta)
		return
	if tree_phase == "warning":
		_tree_t += delta
		if _tree_t >= _tree_warning:
			tree_phase = "air"
			_tree_t = 0.0
			Ep2BearKit.pose(actor, "leap")
			swing_started.emit(self)
	elif tree_phase == "air":
		_tree_t += delta
		var k: float = clampf(_tree_t / _tree_duration, 0.0, 1.0)
		var before: Vector3 = actor.position
		actor.position = _tree_from.lerp(_tree_to, k) + Vector3.UP * (2.2 * 4.0 * k * (1.0 - k))
		_fall_velocity = (actor.position - before) / maxf(delta, 0.00001)
		if k >= 1.0:
			tree_phase = "landed"
			Ep2BearKit.pose(actor, "idle")
			Ep2BearKit.set_mark(actor, "", Color.WHITE)
			# One contact attempt, subject to the chamber's ordinary claw/i-frame/three-heart rules.
			if has_los and Vector2(player.x - actor.position.x, player.z - actor.position.z).length() < 2.6:
				swiped.emit(self)
	actor.step(delta)


func _calm_down() -> void:
	aware = Aware.UNAWARE
	suspicion = 0.0
	_t = 0.0
	Ep2BearKit.set_mark(actor, "", Color.WHITE)
	# back home first for the stay-put routines, then the routine again
	if routine() in ["read", "sleep", "watch", "road"] and actor.position.distance_to(home) > 0.6:
		actor.walk_to(home, float(p.get("walk", 1.1)))
		Ep2BearKit.pose(actor, "walk")
		_pause = 0.0
		p["_returning"] = true
		return
	_enter_routine()


func _step_combat(delta: float, player: Vector3) -> void:
	var to: Vector3 = player - actor.position
	to.y = 0.0
	var d: float = to.length()
	# lost him: he has not seen Lil Blunt for a while -> search the last place he saw him
	if _t > maxf(float(p.get("forget", 9.0)), CHASE_FORGET_S) and d > 6.0:
		aware = Aware.SEARCH
		_t = 0.0
		_pause = 0.0
		Ep2BearKit.set_mark(actor, "?", Color(1.0, 0.6, 0.2))
		actor.walk_to(target, float(p.get("run", 3.6)))
		Ep2BearKit.pose(actor, "run")
		return
	_cool -= delta
	if role() == "archer":
		actor.stop()
		var to_player: Vector3 = player - actor.position
		actor.face_yaw(atan2(to_player.x, to_player.z) - PI * 0.5)
		if _attack_t >= 0.0:
			_attack_t += delta
			if _attack_t >= 1.15 and Ep2BearKit.pose_name(actor) == "aim":
				Ep2BearKit.pose(actor, "shot")
				arrows -= 1
				var lead: Vector3 = player + Vector3(0.0, 1.0, 0.0)
				arrow_loosed.emit(self, Ep2BearKit.arrow_origin(actor), lead)
			if _attack_t >= 1.9:
				_attack_t = -1.0
				_cool = float(p.get("reload", 2.2)) + _rng.randf() * 0.8
				Ep2BearKit.pose(actor, "aim")
		elif _cool <= 0.0 and arrows > 0 and d < float(p.get("range", 45.0)) and may_attack and has_los:
			_attack_t = 0.0
			Ep2BearKit.pose(actor, "aim")                                     # the draw: the visible warning
		elif arrows <= 0 and d > 2.4:
			actor.walk_to(player, float(p.get("run", 3.6)))                   # out of arrows: comes at you
			Ep2BearKit.pose(actor, "run")
		return
	# brawler: run in, wind up, swipe; a swipe only lands if he is still in reach when it strikes
	if _attack_t >= 0.0:
		_attack_t += delta
		actor.stop()
		actor.face_point(player)
		if _attack_t >= _strike_at and not bool(p.get("_struck", false)):
			p["_struck"] = true
			if d < _reach:
				swiped.emit(self)
		if _attack_t >= _attack_end:
			_attack_t = -1.0
			p["_struck"] = false
			_cool = SWIPE_COOL_MIN + _rng.randf() * SWIPE_COOL_RAND
		return
	var strike_r: float = 2.2 if lead.length() < 0.5 else 4.2          # a quad coming at him: he jumps early
	if d < strike_r and _cool <= 0.0 and may_attack:
		_attack_t = 0.0
		_pick_attack(d)
		Ep2BearKit.pose(actor, _attack_kind)
		swing_started.emit(self)
		return
	if d > 1.8:
		actor.walk_to(player + lead, float(p.get("run", 3.6)) * VICIOUS_RUN)
		if Ep2BearKit.pose_name(actor) != "run":
			Ep2BearKit.pose(actor, "run")
	else:
		actor.stop()
		actor.face_point(player)


## Brawler attack choice. A bear at arm's length rears up and rakes with a claw swipe; one right on top of the player lunges
## head-first and bites, shaking its head. Falls back to the old punch clip if the combat clips are not on this rig.
func _pick_attack(d: float) -> void:
	var has_clips: bool = actor != null and actor.anim != null and actor.anim.has_animation(Ep2BearKit.SWIPE)
	# motion fix T2: about half the arm's-length attacks are the heavier slam from the founder's take when it is streamed in
	# (deterministic per bear and moment: never consumes the seeded stream)
	var slam: bool = actor != null and actor.anim != null and actor.anim.has_animation(Ep2BearKit.SLAM) \
		and fmod(_t * 5.3 + float(get_instance_id() % 7) * 0.37, 1.0) < 0.5
	_attack_end = 1.5
	if not has_clips:
		_attack_kind = "leap"
		_strike_at = 0.55
		_reach = 2.6
	elif d < 1.9 and fmod(_t * 7.0, 1.0) < 0.6:     # deterministic: never consumes the seeded stream
		_attack_kind = "bite"
		_strike_at = Ep2BearKit.BITE_IMPACT
		_reach = 2.3
	elif slam:
		_attack_kind = "slam"
		_strike_at = Ep2BearKit.SLAM_IMPACT
		_reach = 2.6
		_attack_end = Ep2BearKit.clip_len(actor, Ep2BearKit.SLAM) / Ep2BearKit.SLAM_SPEED
	else:
		_attack_kind = "swipe"
		_strike_at = Ep2BearKit.SWIPE_IMPACT
		_reach = 2.6
