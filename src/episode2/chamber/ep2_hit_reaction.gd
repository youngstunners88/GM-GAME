class_name Ep2HitReaction
extends RefCounted
## LIL BLUNT ANSWERS A HIT (founder 2026-12-13: "Lil Blunt needs to respond to getting shot whether it is by bears or anyone").
##
## Before this every hurt path was a red flash, a "damage" sound and one heart: a rifle round from the ridge, a bear's arrow and a
## bear's claw all looked the same and nothing moved. This is the one shared reaction every room calls (`Ep2Interlude.react_to_hit`):
##   - the VIEW is knocked away from whoever hit him (pitch / yaw / roll on a critically damped spring, back in ~0.35 s; it is laid
##     on top of his look, it never steals the aim for longer than the spring),
##   - the HELD WEAPON jolts and twists, then settles (it never leaves his hands),
##   - the HUD shows WHICH WAY it came from (`hud_angle`, radians from straight ahead, + to his left),
##   - he GRUNTS (vo_hurt / _2 / _3 in turn, never the same take twice running, one per GRUNT_GAP),
##   - a bullet or a claw STAGGERS him for a moment (speed scale) and a claw SHOVES him away from the bear.
## Damage, invulnerability windows, hit chances and the fail / revive rules are NOT touched here: the rooms keep them.
##
## Pure logic, stepped by the room (`step(delta)`), so headless tests drive it deterministically.

## Per cause: peak kick (radians), weapon jolt scale, stagger seconds, shove metres, whether a bow draw is spoiled, and the impact sound.
const CAUSES := {
	"bullet": {"pitch": 0.070, "yaw": 0.060, "roll": 0.030, "jolt": 1.0, "stagger": 0.22, "shove": 0.0, "spoil": true, "sfx": "ep2_film_land_thud"},
	"arrow": {"pitch": 0.045, "yaw": 0.045, "roll": 0.020, "jolt": 0.7, "stagger": 0.0, "shove": 0.0, "spoil": false, "sfx": "ep2_arrow_thunk"},
	"claw": {"pitch": 0.110, "yaw": 0.150, "roll": 0.140, "jolt": 1.5, "stagger": 0.25, "shove": 0.8, "spoil": true, "sfx": "hit"},
	"blunt": {"pitch": 0.090, "yaw": 0.080, "roll": 0.060, "jolt": 1.2, "stagger": 0.20, "shove": 0.0, "spoil": true, "sfx": "hit"},
	# a round that the cover / the wall took: a flinch, no heart, no grunt
	"near_miss": {"pitch": 0.018, "yaw": 0.014, "roll": 0.0, "jolt": 0.25, "stagger": 0.0, "shove": 0.0, "spoil": false, "sfx": ""},
}
const GRUNTS: Array[String] = ["vo_hurt", "vo_hurt_2", "vo_hurt_3"]
const GRUNT_GAP := 1.2              # seconds between two grunts: a burst of hits is one cry, not a stutter
## Spring stiffness: a critically damped spring with this angular frequency peaks ~1/W after the hit and is within 5 % of rest by ~4.7/W.
const W := 22.0
const STAGGER_SPEED := 0.4          # move speed while staggered
const SHOVE_TIME := 0.15            # the claw's shove is spread over this long (through the room's own collision, never a teleport)
const ARC_TIME := 0.8               # the direction cue's fade

var pitch: float = 0.0              # radians added to the view: + looks up
var yaw: float = 0.0                # + turns the view to his left (the rooms' yaw convention: atan2(x, z))
var roll: float = 0.0               # + rolls the view counter-clockwise
var _vp: float = 0.0
var _vy: float = 0.0
var _vr: float = 0.0
var jolt: float = 0.0               # 0..~1.5 weapon jolt envelope, on the same spring
var _vj: float = 0.0
var jolt_side: float = 1.0          # which way the weapon twists (away from the source)
var stagger_t: float = 0.0
var shove: Vector3 = Vector3.ZERO   # metres still to be pushed (flat)
var arc_t: float = 0.0              # > 0 while the HUD's direction cue shows
var hud_angle: float = 0.0
var has_dir: bool = false

var hits: int = 0                   # every reaction played (the gate counts them)
var near_misses: int = 0
var grunts: Array[String] = []      # every grunt chosen, in order (the gate checks no take repeats back-to-back)
var _last_grunt: String = ""
var _grunt_cd: float = 0.0
var last_cause: String = ""


## Play a hit. `look_yaw` is where he is looking; `from` is the source (Vector3.INF when unknown, e.g. a stampede) and `at` his position.
## Returns what the room still has to do as a Dictionary: "sfx" (impact sound, may be empty), "grunt" (voice id, empty when rate-limited
## or a near miss) and "spoil" (cancel a bow draw).
func hit(cause: String, look_yaw: float, at: Vector3 = Vector3.ZERO, from: Vector3 = Vector3.INF) -> Dictionary:
	var c: Dictionary = CAUSES.get(cause, CAUSES["bullet"])
	last_cause = cause
	var near: bool = cause == "near_miss"
	if near:
		near_misses += 1
	else:
		hits += 1
	# where it came from, relative to his view: + is to his left, 0 straight ahead, +-PI behind
	var rel: float = 0.0
	has_dir = from.is_finite()
	if has_dir:
		var d: Vector3 = from - at
		if Vector2(d.x, d.z).length_squared() > 0.0001:
			rel = wrapf(atan2(d.x, d.z) - look_yaw, -PI, PI)
		else:
			has_dir = false
	hud_angle = rel
	arc_t = ARC_TIME if (has_dir and not near) else 0.0
	# away from the source: a hit on his left turns him right (negative yaw) and rolls him right; from the front the head goes up and
	# back, from behind it is thrown forward (down). Straight-on hits still twist a little, alternating sides so it never looks canned.
	var side: float = -signf(rel) if absf(rel) > 0.12 and absf(rel) < PI - 0.12 else (1.0 if hits % 2 == 0 else -1.0)
	var front: float = cos(rel) if has_dir else 1.0
	var lateral: float = absf(sin(rel)) if has_dir else 0.5
	var peak_p: float = float(c["pitch"]) * (1.0 if front >= -0.2 else -0.6)
	var peak_y: float = float(c["yaw"]) * side * lerpf(0.45, 1.0, lateral)
	var peak_r: float = float(c["roll"]) * side
	# an impulse that makes the critically damped spring peak at exactly `peak`: x(t) = v t e^(-W t), max v / (W e) at t = 1/W
	var k: float = W * exp(1.0)
	_vp += peak_p * k
	_vy += peak_y * k
	_vr += peak_r * k
	_vj += float(c["jolt"]) * k
	jolt_side = side
	stagger_t = maxf(stagger_t, float(c["stagger"]))
	if float(c["shove"]) > 0.0 and has_dir:
		var away := Vector3(at.x - from.x, 0.0, at.z - from.z)
		if away.length_squared() > 0.0001:
			shove = away.normalized() * float(c["shove"])
	var grunt: String = ""
	if not near and _grunt_cd <= 0.0:
		grunt = _next_grunt()
		_grunt_cd = GRUNT_GAP
	return {"sfx": str(c["sfx"]), "grunt": grunt, "spoil": bool(c["spoil"])}


func _next_grunt() -> String:
	var pick: String = GRUNTS[hits % GRUNTS.size()]
	if pick == _last_grunt:
		pick = GRUNTS[(hits + 1) % GRUNTS.size()]
	_last_grunt = pick
	grunts.append(pick)
	return pick


## Advance the springs, the stagger, the cue. Returns the flat displacement of the claw's shove for this step (Vector3.ZERO when none):
## the room moves him through its own `_collide`, so a shove never puts him through a wall or off a ledge.
func step(delta: float) -> Vector3:
	if delta <= 0.0:
		return Vector3.ZERO
	var r: Array = _spring(pitch, _vp, delta); pitch = float(r[0]); _vp = float(r[1])
	r = _spring(yaw, _vy, delta); yaw = float(r[0]); _vy = float(r[1])
	r = _spring(roll, _vr, delta); roll = float(r[0]); _vr = float(r[1])
	r = _spring(jolt, _vj, delta); jolt = float(r[0]); _vj = float(r[1])
	stagger_t = maxf(0.0, stagger_t - delta)
	arc_t = maxf(0.0, arc_t - delta)
	_grunt_cd = maxf(0.0, _grunt_cd - delta)
	if shove.length_squared() < 1e-6:
		shove = Vector3.ZERO
		return Vector3.ZERO
	var part: Vector3 = shove * clampf(delta / SHOVE_TIME, 0.0, 1.0)
	part = part.limit_length(shove.length())
	shove -= part
	return part


## One semi-implicit step of x'' = -2 W x' - W^2 x (critically damped, no overshoot), split into small sub-steps so a long frame on the
## web build cannot make it ring.
static func _spring(x: float, v: float, delta: float) -> Array:
	var n: int = maxi(1, ceili(delta / 0.008))
	var h: float = delta / float(n)
	for i in n:
		v += (-2.0 * W * v - W * W * x) * h
		x += v * h
	return [x, v]


## Move-speed multiplier while staggered (1.0 otherwise).
func speed_scale() -> float:
	return STAGGER_SPEED if stagger_t > 0.0 else 1.0


## True while the view or the weapon is still VISIBLY off its rest: the view more than ~0.1 degree, the weapon more than ~1.5 mm, or
## still moving faster than the eye would notice settling.
func is_active() -> bool:
	return absf(pitch) + absf(yaw) + absf(roll) > 0.002 or absf(jolt) > 0.03 or absf(_vp) + absf(_vy) + absf(_vr) > 0.05 or absf(_vj) > 0.3


## The weapon's jolt in camera space: dropped, pulled in, twisted away from the hit.
func weapon_offset() -> Vector3:
	return Vector3(0.02 * jolt_side, -0.055, 0.03) * jolt


func weapon_twist() -> Vector3:
	return Vector3(-0.16, 0.10 * jolt_side, 0.22 * jolt_side) * jolt


## Clear everything (a retry, a room hand-over).
func reset() -> void:
	pitch = 0.0; yaw = 0.0; roll = 0.0; jolt = 0.0
	_vp = 0.0; _vy = 0.0; _vr = 0.0; _vj = 0.0
	stagger_t = 0.0
	shove = Vector3.ZERO
	arc_t = 0.0
