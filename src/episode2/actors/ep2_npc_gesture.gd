class_name Ep2NpcGesture
extends SkeletonModifier3D
## Speaking gestures for the story cast (Sheriff, Mike Dean, Dude, the stranger, the prisoner), laid over whatever clip is playing. The arm aims at a real place
## (a GestureAim_* marker), so it stays right when the layout moves. One modifier serves every rig: every axis comes from the
## rig's own rest pose.

const EASE_IN := 0.38
const EASE_OUT := 0.5
const DROP := 0.18                              # he walks off, kneels, draws or mounts: the arm is down at once
const HOLD := 1.3
## Clips a gesture may ride on. Any other clip (kneeling, riding, drawing) owns the arms.
const STANDING := ["", "idle", "talk", "counter", "greet", "observe"]
## On his chair or on his way up or down (Ep2SeatedSpeaker): his next gesture waits until he is on his feet.
const WAITS := ["sitidle", "standup", "sitdown"]
## How far off his chest the arm may aim (degrees); past it his body turns the rest of the way.
const ARC := {"point": 62.0, "point_quirky": 62.0, "present": 62.0, "explain": 25.0, "head": 30.0,
	"salute": 25.0, "wave": 25.0, "heart": 25.0, "weigh": 25.0, "refuse": 25.0, "steeple": 25.0, "tally": 25.0, "lean_in": 25.0,
	"fling": 25.0, "pound": 25.0, "jab": 40.0, "slash": 25.0, "snatch": 40.0, "shoo": 25.0,
	"halt": 25.0, "level": 25.0, "apart": 25.0, "ear": 25.0, "rise": 25.0, "eyes": 40.0,
	"shrug": 25.0, "claws": 25.0, "blind": 25.0, "coin": 25.0, "knead": 25.0, "whisper": 25.0, "swim": 25.0, "whistle": 25.0, "plead": 25.0, "keepsake": 25.0}
## An angry man's arms: up and down in a snap.
const QUICK := ["fling", "pound", "jab", "slash", "snatch", "shoo"]
const QUICK_IN := 0.2
const QUICK_OUT := 0.24
const BOTH_HANDS := ["explain", "weigh", "steeple", "tally", "lean_in", "fling", "pound", "halt", "level", "apart",
	"shrug", "claws", "knead", "plead"]
const RIGHT_HAND := ["heart", "refuse", "salute", "wave", "slash", "shoo", "ear", "rise", "blind", "coin", "whisper", "swim", "whistle", "keepsake"]
const FIST := ["fingers", "fingertips", "index", "middle", "ring", "pinky"]
const LOOK_MAX := deg_to_rad(52.0)
## In the saddle his left hand keeps the reins: a two-handed gesture becomes one the right hand can make alone.
const ONE_HANDED := {"weigh": "explain", "tally": "explain", "lean_in": "explain", "steeple": "heart"}
## How far round his right arm swings from the saddle: across the horse's neck, and back past his hip.
const SADDLE_ARC := Vector2(-115.0, 40.0)

## Line id -> [gesture, aim, the words it lands on (its peak), seconds held]. Timed off the line's own length, so a re-recorded take
## keeps its gestures. Hold -1 = to the end of the line.
const CUES: Dictionary = {
	"vo_opp_3": [["pound", "", "settle it", 0.8], ["jab", "Player", "You lose", 0.45], ["slash", "", "you die", 0.6],
		["snatch", "Player", "I take", 0.9], ["shoo", "", "You win", 1.0]],
	"vo_sheriff_witness": [["halt", "", "Hold it", 0.9], ["level", "", "it happens proper", 0.8], ["present", "Player", "little fella", 0.8],
		["apart", "", "Square up", 0.6], ["ear", "", "for the town bell", 0.6], ["refuse", "", "draws till", 0.6]],
	"vo_sheriff_foul": [["halt", "", "I said", 0.4], ["ear", "", "bell", 0.7]],
	"vo_sheriff_lose": [["rise", "", "On your feet", 0.7], ["ear", "", "for the bell", 0.9]],
	"vo_sheriff_win": [["apart", "", "settles it", 0.4], ["present", "Player", "map's yours", 0.5], ["weigh", "", "Fair and square", 0.5],
		["eyes", "Player", "I saw it", 0.8]],
	"town_jail_01": [["shrug", "", "All I did", 0.9], ["claws", "", "bring them in", 1.0]],
	"town_jail_03": [["blind", "", "saw a face", 0.45], ["coin", "", "and an order", 0.35], ["knead", "", "soften the claims", 1.1]],
	"town_jail_04": [["whisper", "", "They want", 0.9], ["swim", "", "outflow", 1.0], ["whistle", "", "trains", 0.8]],
	"vo_sheriff_3": [["point", "AcrossStreet", "saloon across", 1.5]],
	"town_job_02": [["point", "Jail", "jailhouse", 1.3]],
	"town_job_03": [["point", "Armory", "Rich and Utah", 1.5]],
	"town_panic_00": [["head", "Fallen", "Lord", -1.0]],
	"town_cert1_0": [["lean_in", "", "Looking for", 1.0]],
	"town_cert1_1": [["refuse", "", "hand out paper", 0.8], ["present", "License1", "What you're looking", 1.5]],
	"town_cert1_2": [["present", "License0", "Prospector's", 1.0], ["present", "License1", "Miner's", 0.8],
		["present", "License2", "Goldsmith's", 1.2], ["explain", "", "better perks", 1.4]],
	"town_cert1_3": [["present", "License0", "Prospector's", 1.2], ["weigh", "", "or go the bond", 1.6], ["tally", "", "Flip bond", 1.3],
		["explain", "", "longer pool", 0.7]],
	"town_cert1_4": [["point", "SheriffDesk", "walk you through", 1.4], ["refuse", "", "not enough", 1.0]],
	"town_minister2_10": [["point", "Street", "street draw", 1.1], ["steeple", "", "a dead man", 1.0]],
	"town_minister2_11": [["present", "License1", "The license", 1.2]],
	"town_minister2_12": [["present", "License0", "Prospector's", 1.0], ["present", "License2", "Higher licenses", 1.4],
		["weigh", "", "real Builder pool weight", 1.4], ["heart", "", "Everything is backed", 1.6]],
	"town_minister2_13": [["explain", "", "Builder bond", 1.4], ["tally", "", "Flip bond", 1.4]],
	"town_minister2_14": [["lean_in", "", "Decide what", 1.0], ["steeple", "", "talk numbers", 0.9], ["point", "Stables", "Dude at the stables", 1.1],
		["heart", "", "I sent you", 0.8]],
	"dude_ranch_01": [["wave", "", "Easy there", 0.4], ["salute", "", "Dude.", 0.7]],
	"dude_ranch_02": [["present", "RailHorse", "my horses", 1.4], ["heart", "", "Minister knows", 0.9]],
	"dude_ranch_05": [["salute", "", "Pleasure", 0.6], ["explain", "", "tucked safe", 0.9], ["point_quirky", "LogansLake", "easy road", 0.9]],
	"dude_ranch_06": [["refuse", "", "No worries", 0.7], ["weigh", "", "purse is heavier", 0.9], ["heart", "", "the welcome", 0.9]],
	"dude_ranch_08": [["heart", "", "good folk", 0.7], ["present", "RailHorse", "horse is two", 1.2]],
	"dude_ranch_10": [["weigh", "", "Fair haggle", 0.8], ["tally", "", "no fooling", 0.9], ["present", "RailHorse", "worth it", 0.9]],
	"dude_ranch_11": [["tally", "", "Two BTC", 0.9], ["present", "RailHorse", "She's yours", 0.8], ["refuse", "", "gentle", 0.6]],
	"dude_ranch_12": [["weigh", "", "Short on coin", 0.9], ["present", "RailHorse", "on credit", 1.0], ["explain", "", "people are good", 0.9]],
	"dude_ranch_14": [["explain", "", "Anything else", 0.7], ["present", "RailHorse", "ready when", 1.1], ["refuse", "", "No hurry", 0.8]],
	"dude_ranch_17": [["refuse", "", "that's rude", 1.0], ["wave", "", "Goodbye", 0.8]],
	"dude_ranch_03": [["explain", "", "Long road", 0.8], ["point_quirky", "ChillBuds", "grown right here", 1.5]],
	"dude_ranch_04": [["explain", "", "Anything else", 0.4], ["point_quirky", "ChillBuds", "Two Chill Buds", 1.2]],
	"dude_ranch_13": [["point_quirky", "LogansLake", "Logan's Lake", 1.5], ["explain", "", "in this heat", 0.9]],
	"dude_ranch_15": [["point_quirky", "LogansLake", "Logan's Lake", 1.3], ["explain", "", "cool down", 1.2]],
	"dude_ranch_16": [["point_quirky", "LogansLake", "Logan's Lake", 1.0], ["point_quirky", "ChillBuds", "just outside", 1.5],
		["heart", "", "they'll heal", 1.1]],
}
## What somebody else's line does to a man who hears it: line id -> [who, his cues].
const REACTIONS: Dictionary = {
	"vo_lb_draw1": ["stranger", [["fling", "", "giving you", 1.1]]],
	"town_jail_05": ["prisoner", [["plead", "", "keep this one", 1.4]]],
}
## Lines recorded outside the town's voice bank.
const VOICED: Dictionary = {
	"vo_opp_3": {"speaker": "stranger", "seconds": 8.59,
		"text": "Then we settle it the old way. You lose, you die and I take your bitcoin. You win, the map is yours."},
	"vo_lb_draw1": {"speaker": "lil_blunt", "seconds": 2.09, "text": "I'm not giving you a bitcoin."},
}

var folk: Ep2TownFolk = null
## Aim name -> Node3D (its global position is read every frame).
var aims: Dictionary = {}
## Someone his head follows while he is not gesturing (INF = nobody).
var watch: Vector3 = Vector3.INF
## In the saddle: only his right arm speaks, and it may do so over the riding clip.
var mounted: bool = false
## Getting on or off a horse: his next gesture waits.
var occupied: bool = false
## Two upright bars he holds when his hands are free: [left, right] in world space (empty = none). He leans in to them.
var bars: Array = []
var _grip: float = 0.0
var _pending: Array = []                        # [begin time, kind, aim, hold], soonest first
var _clock: float = 0.0
var _kind: String = ""
var _aim: Variant = null                        # Node3D | Vector3 | null
var _left: bool = false
var _ends: float = -1.0                         # < _clock: nothing held
var _since: float = 0.0
var _ramp: float = 0.0
var _dir := Vector3.ZERO                        # the arm's drawn direction (world), eased between aims
var _look: float = 0.0
var _pray: float = 0.0                          # his palms together while the kneeling clip plays
var _rig: Dictionary = {}


static func install(who: Ep2TownFolk, aim_nodes: Dictionary) -> Ep2NpcGesture:
	if who == null or not who.has_clips() or who.model == null:
		return null
	var skels: Array = who.model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		return null
	var g := Ep2NpcGesture.new()
	g.name = "NpcGesture"
	g.folk = who
	g.aims = aim_nodes
	(skels[0] as Skeleton3D).add_child(g)
	if not g._read_rig():
		g.queue_free()
		return null
	return g


static func marker(parent: Node3D, aim: String, at: Vector3) -> Marker3D:
	var m := Marker3D.new()
	m.name = "GestureAim_" + aim
	parent.add_child(m)
	m.position = at
	return m


static func line(id: String) -> Dictionary:
	return Ep2TownVoiceBank.LINES.get(id, VOICED.get(id, {}))


## Seconds into the line at which `words` are said.
static func said_at(id: String, words: String) -> float:
	var row: Dictionary = line(id)
	var text: String = str(row.get("text", ""))
	return float(row.get("seconds", 0.0)) * float(maxi(0, text.find(words))) / float(maxi(1, text.length()))


## The gestures of a spoken line; a line without any lets the last gesture finish.
func play_line(id: String) -> void:
	_queue(id, CUES.get(id, []))


## How he takes a line somebody else says.
func play_reaction(id: String) -> void:
	_queue(id, REACTIONS[id][1])


func _queue(id: String, cues: Array) -> void:
	_pending.clear()
	for cue in cues:
		var at: float = said_at(id, cue[2])
		var hold: float = float(cue[3])
		if hold < 0.0:
			hold = maxf(HOLD, float(line(id)["seconds"]) - at - EASE_OUT)
		_pending.append([_clock + maxf(0.0, at - _ease_in(cue[0])), cue[0], aims.get(cue[1]), hold])


static func _ease_in(kind: String) -> float:
	return QUICK_IN if kind in QUICK else EASE_IN


static func _ease_out(kind: String) -> float:
	return QUICK_OUT if kind in QUICK else EASE_OUT


func play_gesture(kind: String, aim: Variant = null, hold: float = HOLD) -> void:
	_pending = [[_clock, kind, aim, hold]]


func cancel() -> void:
	_pending.clear()
	_ends = -1.0


func is_gesturing() -> bool:
	return _ends > _clock or _ramp > 0.0


## "" when his arms are his clip's own.
func drawn() -> String:
	return _kind if _ramp > 0.0 else ""


## 0..1: his hands are on the bars.
func gripping() -> float:
	return smoothstep(0.0, 1.0, _grip)


func raised() -> float:
	return smoothstep(0.0, 1.0, _ramp)


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	_clock += delta
	_since += delta
	var free: bool = is_instance_valid(folk) and not folk.dead and not folk.is_walking() and (mounted or folk.current_clip() in STANDING) and not occupied
	var kneeling: bool = is_instance_valid(folk) and not folk.dead and folk.current_clip() in ["kneel", "kneeldown"]
	_pray = move_toward(_pray, 1.0 if kneeling else 0.0, delta / (1.9 if kneeling else 0.5))
	var holds: bool = not bars.is_empty() and is_instance_valid(folk) and not folk.dead and not folk.is_walking()
	_grip = move_toward(_grip, 1.0 if holds else 0.0, delta / (0.6 if holds else 0.35))
	var waits: bool = is_instance_valid(folk) and not folk.dead and not folk.is_walking() and (occupied or folk.current_clip() in WAITS)
	if waits:
		_ends = -1.0
	elif not free:
		cancel()
	elif not _pending.is_empty() and _clock >= float(_pending[0][0]):
		var next: Array = _pending[0]
		if _ramp <= 0.0 or _same_arm(next):
			_begin(_pending.pop_front())
		else:
			_ends = -1.0                         # the other arm comes down first
	var held: bool = _ends > _clock
	_ramp = move_toward(_ramp, 1.0 if held else 0.0, delta / (_ease_in(_kind) if held else (_ease_out(_kind) if free else DROP)))
	if not held and is_instance_valid(folk):
		folk.gesture_yaw = NAN
	if _ramp <= 0.0:
		_dir = Vector3.ZERO
	elif held and _aim_dir() != Vector3.ZERO:
		var want: Vector3 = _aim_dir()
		_dir = want if _dir == Vector3.ZERO else _dir.slerp(want, 1.0 - exp(-7.0 * delta)).normalized()


func _begin(cue: Array) -> void:
	var carried: bool = _ramp > 0.0 and _kind == _kind_for(cue[1])
	_kind = _kind_for(cue[1])
	_aim = cue[2]
	_ends = _clock + _ease_in(_kind) + float(cue[3])
	if carried and _kind == "head":
		return
	_since = 0.0
	var off: float = _off_chest(_aim)
	if not carried:
		_left = off > deg_to_rad(8.0) and not mounted
	var arc: float = deg_to_rad(float(ARC[_kind]))
	folk.gesture_yaw = folk.facing + off - clampf(off, -arc, arc)


func _kind_for(kind: String) -> String:
	return ONE_HANDED.get(kind, kind) if mounted else kind


func _same_arm(cue: Array) -> bool:
	return _kind_for(cue[1]) == _kind and (cue[2] == null or mounted or _kind == "head" or (_off_chest(cue[2]) > deg_to_rad(8.0)) == _left)


## The aim's angle off the way he stands to talk (+ = his left).
func _off_chest(aim: Variant) -> float:
	var to: Vector3 = _aim_point(aim) - folk.global_position
	if Vector2(to.x, to.z).length() < 0.05:
		return 0.0
	return wrapf(atan2(to.x, to.z) - folk.facing, -PI, PI)


func _aim_point(aim: Variant) -> Vector3:
	if aim is Vector3:
		return aim
	if is_instance_valid(aim) and aim is Node3D:
		return (aim as Node3D).global_position
	return folk.global_position


func _aim_dir() -> Vector3:
	var from: Vector3 = folk.global_position + Vector3.UP * folk.height_m * 0.78
	var to: Vector3 = _aim_point(_aim) - from
	var flat := Vector3(to.x, 0.0, to.z)
	if flat.length() < 0.05:
		return Vector3.ZERO
	if mounted:
		var off: float = wrapf(atan2(flat.x, flat.z) - folk.rotation.y, -PI, PI)
		var yaw: float = folk.rotation.y + clampf(off, deg_to_rad(SADDLE_ARC.x), deg_to_rad(SADDLE_ARC.y))
		flat = Vector3(sin(yaw), 0.0, cos(yaw)) * flat.length()
	return (flat.normalized() + Vector3.UP * clampf(to.y / flat.length(), -0.4, 0.45)).normalized()


# ---------------------------------------------------------------- the rig

func _bone(sk: Skeleton3D, names: Array) -> int:
	for i in sk.get_bone_count():
		var n: String = Ep2TownFolk._bone_key(sk.get_bone_name(i)).trim_prefix("mixamorig_")
		if n in names:
			return i
	return -1


func _read_rig() -> bool:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		sk = get_parent() as Skeleton3D
	_rig = {"head": _bone(sk, ["head"]), "neck": _bone(sk, ["neck"]), "spine": _bone(sk, ["spine"]), "chest": _bone(sk, ["chest", "spine1"])}
	if int(_rig.head) < 0:
		return false
	var hips: Vector3 = sk.get_bone_global_rest(_bone(sk, ["hips"])).origin
	var up: Vector3 = (sk.get_bone_global_rest(_rig.head).origin - hips).normalized()
	for s in [["left", "l"], ["right", "r"]]:
		var a: int = _bone(sk, [s[0] + "arm", "upperarm_" + s[1]])
		var f: int = _bone(sk, [s[0] + "forearm", "forearm_" + s[1]])
		var h: int = _bone(sk, [s[0] + "hand", "hand_" + s[1]])
		if a < 0 or f < 0 or h < 0:
			return false
		var hand: Transform3D = sk.get_bone_global_rest(h)
		var along: Vector3 = (hand.origin - sk.get_bone_global_rest(f).origin).normalized()
		var out: Vector3 = sk.get_bone_global_rest(a).origin - hips
		out = (out - up * out.dot(up)).normalized()
		# a palm at rest looks down (arms out) or at the thigh (arms hanging)
		var palm: Vector3 = -up - out * 0.5
		palm = (palm - along * palm.dot(along)).normalized()
		var inv: Basis = hand.basis.orthonormalized().inverse()
		var fingers: Array = []
		for finger in ["index", "middle", "ring", "pinky"]:
			for joint in ["1", "2", "3"]:
				var b: int = _bone(sk, [s[0] + "hand" + finger + joint])
				if b >= 0:
					fingers.append([finger, b, (sk.get_bone_global_rest(b).basis.orthonormalized().inverse() * along.cross(palm)).normalized()])
		for finger in ["fingers", "fingertips"]:             # a glove whose fingers close together
			var b: int = _bone(sk, [s[0] + finger])
			if b >= 0:
				fingers.append([finger, b, (sk.get_bone_global_rest(b).basis.orthonormalized().inverse() * along.cross(palm)).normalized()])
		_rig[s[0]] = {"a": a, "f": f, "h": h, "along": inv * along, "palm": inv * palm, "fingers": fingers}
	return true


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null or _rig.is_empty() or not is_instance_valid(folk) or (_ramp <= 0.0 and _pray <= 0.0 and _grip <= 0.0 and absf(_look) < 0.002 and not watch.is_finite()):
		return
	var w: float = raised()
	var inv: Basis = sk.global_transform.basis.orthonormalized().inverse()
	var up: Vector3 = inv * Vector3.UP
	var fwd: Vector3 = inv * folk.global_transform.basis.z.normalized()
	var left: Vector3 = up.cross(fwd).normalized()
	if _grip > 0.0 and int(_rig.spine) >= 0:
		_spin(sk, _rig.spine, Basis(left, BARS_LEAN * gripping()))
		_spin(sk, _rig.head, Basis(left, -BARS_LEAN * gripping()))
	if w > 0.0 and BODY.has(_kind) and int(_rig.spine) >= 0:
		_spin(sk, _rig.spine, Basis(left, float(BODY[_kind]) * w))
	_turn_head(sk, up, left, w)
	if _grip > 0.0 and bars.size() == 2:
		for on_left in [true, false]:
			_hold_bar(sk, on_left, up, fwd, left if on_left else -left, gripping())
	if _pray > 0.0:
		for on_left in [true, false]:
			_fold_hands(sk, on_left, up, fwd, left if on_left else -left, smoothstep(0.35, 1.0, _pray))
	if w <= 0.0:
		return
	match _kind:
		"head":
			for on_left in _hands():
				_hand_to_head(sk, on_left, up, fwd, left if on_left else -left, w)
		_ when _kind in BOTH_HANDS:
			if _kind == "lean_in":
				for part in ["spine", "chest"]:
					if int(_rig[part]) >= 0: _spin(sk, _rig[part], Basis(left, LEAN_IN * 0.5 * w))
				_spin(sk, _rig.head, Basis(left, -LEAN_IN * 0.7 * w))
			for on_left in _hands():
				call("_" + _kind, sk, on_left, up, fwd, left if on_left else -left, w)
		_ when _kind in RIGHT_HAND:
			call("_" + _kind, sk, up, fwd, -left, w)
		_:
			if _dir != Vector3.ZERO:
				_reach_out(sk, up, left if _left else -left, inv * _dir, w)


## He looks where he points, then back at whoever he is talking to while the arm stays out.
func _turn_head(sk: Skeleton3D, up: Vector3, left: Vector3, w: float) -> void:
	var want: float = 0.0
	if mounted:
		want = 0.0                                   # Ep2DudeRider turns his head to whoever he speaks to
	elif w > 0.0 and _kind != "explain" and (bars.is_empty() or not watch.is_finite()):
		var at_aim: bool = _kind == "head" or _since < EASE_IN + 0.75
		var to: float = folk.facing + (_off_chest(_aim) if at_aim else 0.0)
		want = clampf(wrapf(to - folk.rotation.y, -PI, PI), -LOOK_MAX, LOOK_MAX) * w
	elif watch.is_finite():
		want = clampf(wrapf(folk.facing + _off_chest(watch) - folk.rotation.y, -PI, PI), -LOOK_MAX, LOOK_MAX)
	_look = lerpf(_look, want, 1.0 - exp(-6.0 * minf(get_process_delta_time(), 0.1)))
	var pitch: float = 0.0
	var yaw: float = _look
	if _kind == "head":
		pitch = 0.16 * w                             # down at the man on the ground, shaking his head slowly
		yaw += sin(_since * 3.4) * 0.09 * w
	elif _kind == "refuse" and w > 0.0:
		yaw += sin(_since * 4.4) * 0.12 * w
	elif _kind in ["heart", "steeple"]:
		pitch = 0.10 * w
	elif _kind == "keepsake":
		pitch = 0.26 * w * smoothstep(0.9, 1.4, _since) * (1.0 - smoothstep(2.0, 2.5, _since))
	elif _kind == "salute":
		pitch = 0.24 * w * smoothstep(0.25, 0.6, _since)
	elif _kind == "fling":
		pitch = -0.16 * w
		yaw += sin(_since * 9.0) * 0.13 * w
	elif _kind == "blind":
		yaw += sin(_since * 6.0) * 0.16 * w
	elif _kind in ["jab", "pound"]:
		pitch = 0.12 * w
	var roll: float = float(TILT.get(_kind, 0.0)) * w
	if _grip > 0.0:
		roll += (BARS_TILT + 0.05 * sin(_clock * 1.3)) * gripping() * (1.0 - w)
	var fwd: Vector3 = left.cross(up).normalized()
	var neck: int = _rig.neck
	if neck >= 0:
		_spin(sk, neck, Basis(up, yaw * 0.4) * Basis(fwd, roll * 0.4) * Basis(left, pitch * 0.4))
	var rest: float = 0.6 if neck >= 0 else 1.0
	_spin(sk, _rig.head, Basis(up, yaw * rest) * Basis(fwd, roll * rest) * Basis(left, pitch * rest))


func _spin(sk: Skeleton3D, b: int, turn: Basis) -> void:
	_set_global(sk, b, turn * sk.get_bone_global_pose(b).basis.orthonormalized())


func _reach_out(sk: Skeleton3D, up: Vector3, out: Vector3, dir: Vector3, w: float) -> void:
	var arm: Dictionary = _rig["left" if _left else "right"]
	var side: Vector3 = up.cross(dir).normalized()
	if side.dot(out) < 0.0:
		side = -side
	match _kind:
		"jab":
			# the blade of his hand stabbed at the other man's chest, over and over
			var stab: float = 0.5 - 0.5 * cos(maxf(0.0, _since - 0.05) * 15.0)
			_pose_arm(sk, arm, dir * (0.60 + 0.36 * stab) + up * 0.06 * (1.0 - stab), out * 0.7 - up, dir, -side * 0.9 - up * 0.4, [], w)
		"snatch":
			var pull: float = smoothstep(0.40, 0.62, _since)
			_pose_arm(sk, arm, (dir * 0.94).lerp(dir * 0.38 - up * 0.34 + out * 0.10, pull), out * 0.6 - up,
				(dir + up * 0.4 * pull).normalized(), up * 0.9 - side * 0.4, FIST, w, smoothstep(0.28, 0.45, _since))
		"eyes":
			# from his own eyes to the man he means
			var give: float = smoothstep(0.50, 0.80, _since)
			var brow: Vector3 = _eyes_at(sk, up) + (out * 0.065 + dir * 0.115) * _unit(sk)
			var at_eyes: Vector3 = (brow - sk.get_bone_global_pose(arm.a).origin) / _length(sk, arm)
			_pose_arm(sk, arm, at_eyes.lerp(dir * 0.86, give), out - up * 0.7, (-out * 0.9 + up * 0.35).slerp(dir, give).normalized(),
				(-dir).lerp(-up, give) - side * 0.1, [], w)
		"point":
			_pose_arm(sk, arm, dir * 0.97, out * 0.5 - up, dir, (-up * 0.8 - side * 0.6), ["middle", "ring", "pinky"], w)
		"point_quirky":
			# a loose two-finger point: soft elbow, the wrist flicks out and settles, the arm bobs once with it
			var flick: float = sin(_since * 10.0) * exp(-_since * 2.0)
			var d: Vector3 = (dir + up * (0.10 + 0.10 * flick)).normalized()
			_pose_arm(sk, arm, d * 0.88, out * 0.9 - up * 0.7, (dir + up * (0.42 * flick - 0.05)).normalized(),
				(-up * 0.55 - side * 0.85), ["ring", "pinky"], w)
		"present":
			_pose_arm(sk, arm, dir * 0.80 - up * 0.26, out * 0.4 - up, (dir + up * 0.12).normalized(), (up * 0.85 - side * 0.5), [], w)


func _explain(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var beat: float = sin(_since * 4.2 + (0.5 if on_left else 0.0)) * 0.035
	_pose_arm(sk, _rig["left" if on_left else "right"], fwd * 0.56 - up * (0.52 - beat) + out * 0.14, out * 0.5 - up,
		(fwd * 0.85 + out * 0.42 + up * 0.18).normalized(), (up - out * 0.15), [], w)


## Both arms thrown wide: he cannot believe it.
func _fling(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var shake: float = sin(_since * 13.0) * 0.07
	_pose_arm(sk, _rig["left" if on_left else "right"], fwd * 0.38 + out * 0.62 + up * (0.24 + shake), out * 0.7 - up,
		(up * 0.75 + out * 0.6 + fwd * 0.2).normalized(), fwd * 0.6 + up * 0.5 - out * 0.3, [], w)


## His right fist beaten into his left palm.
func _pound(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var base: Vector3 = _breast(sk) + (fwd * 0.215 - up * 0.15) * _unit(sk)
	if on_left:
		_wrist_at(sk, _rig.left, base + out * 0.085 * _unit(sk), out - up, fwd * 0.45 - out * 0.85, up, w)
		return
	var lift: float = absf(cos(_since * 7.0)) * 0.13
	_wrist_at(sk, _rig.right, base + (out * 0.075 + up * (0.075 + lift)) * _unit(sk), out - up * 0.5, fwd * 0.4 - out * 0.9 - up * 0.15,
		-up * 0.4 - fwd * 0.6, w, FIST)


## A flat hand cut across in front of him.
func _slash(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var k: float = smoothstep(0.14, 0.42, _since)
	_pose_arm(sk, _rig.right, fwd * lerpf(0.55, 0.50, k) + out * lerpf(-0.42, 0.72, k) + up * 0.02, out * 0.6 - up * 0.8,
		(fwd * 0.6 + out * lerpf(-0.8, 0.8, k)).normalized(), -up, [], w)


## The back of his hand flicked at him, twice.
func _shoo(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var k: float = 0.5 - 0.5 * cos(_since * 9.0)
	_pose_arm(sk, _rig.right, fwd * lerpf(0.46, 0.74, k) + out * 0.14 - up * lerpf(0.10, 0.02, k), out * 0.8 - up,
		(fwd * lerpf(0.15, 1.0, k) - up * lerpf(0.8, -0.5, k)).normalized(), -fwd * (1.0 - k) + up * k - out * 0.1, [], w)


## Both palms up at the pair of them: stop right there.
func _halt(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var push: float = 0.08 * sin(minf(_since * 5.0, PI * 2.0))
	_pose_arm(sk, _rig["left" if on_left else "right"], fwd * (0.70 + push) + out * 0.26 - up * 0.04, out * 0.6 - up,
		(up + fwd * 0.12).normalized(), fwd, [], w)


## Palms down, pressing the room calm.
func _level(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	_pose_arm(sk, _rig["left" if on_left else "right"], fwd * 0.62 + out * 0.20 - up * (0.38 + 0.07 * sin(_since * 6.0)), out * 0.7 - up * 0.6,
		(fwd * 0.95 + out * 0.1).normalized(), -up, [], w)


## Hands from the middle out to either side: you there, and you there.
func _apart(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var k: float = smoothstep(0.25, 0.60, _since)
	_pose_arm(sk, _rig["left" if on_left else "right"], fwd * lerpf(0.60, 0.42, k) + out * lerpf(-0.02, 0.74, k) - up * 0.16, out * 0.5 - up,
		(fwd * lerpf(1.0, 0.45, k) + out * lerpf(0.0, 0.9, k)).normalized(), out * (1.0 - k) - up * k + fwd * 0.2, [], w)


## A hand cupped behind his ear.
func _ear(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var at: Vector3 = _eyes_at(sk, up) + (out * 0.128 - up * 0.075 + fwd * 0.050) * _unit(sk)
	_wrist_at(sk, _rig.right, at, out * 0.45 - up + fwd * 0.3, up * 0.95 - out * 0.3, fwd * 0.8 - out * 0.6, w)


## A palm lifted from his belt: up you get.
func _rise(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var k: float = 0.5 - 0.5 * cos(minf(_since, 1.4) * 9.0)
	_pose_arm(sk, _rig.right, fwd * 0.66 + out * 0.10 - up * lerpf(0.48, 0.08, k), out * 0.6 - up, (fwd + up * 0.25 * k).normalized(), up, [], w)


## Who, me? Both palms turned up beside him.
func _shrug(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var hitch: float = 0.07 * absf(sin(_since * 4.5))
	_pose_arm(sk, _rig["left" if on_left else "right"], fwd * 0.30 + out * 0.46 + up * (hitch - 0.04), out * 0.4 - up,
		(out * 0.9 + fwd * 0.25 + up * 0.15).normalized(), up, [], w)


## A bear, reared up and pawing.
func _claws(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var paw: float = sin(_since * 8.0 + (0.0 if on_left else PI))
	_pose_arm(sk, _rig["left" if on_left else "right"], fwd * (0.32 + 0.06 * paw) + out * 0.34 + up * (0.22 + 0.13 * paw), out - up * 0.4,
		(up * (0.75 + 0.3 * paw) + fwd * 0.45).normalized(), fwd - up * 0.4, [], w)


## A hand clapped over his eyes, and a peek under it.
func _blind(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var peek: float = 0.030 * smoothstep(0.62, 0.78, _since)
	var at: Vector3 = _eyes_at(sk, up) + (out * 0.075 + up * (peek - 0.062) + fwd * 0.095) * _unit(sk)
	_wrist_at(sk, _rig.right, at, out - up * 0.5, up * 0.12 - out, -fwd, w)


## Coins weighed in an open palm.
func _coin(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	_pose_arm(sk, _rig.right, fwd * 0.26 + out * 0.20 - up * (0.12 - 0.14 * absf(sin(_since * 7.0))), out * 0.7 - up,
		(fwd * 0.6 - out * 0.5).normalized(), up, [], w)


## Something small put in her open palm, then slipped down the front of her blouse and patted.
const KEEPSAKE_TUCK := 1.75                      # seconds in: it is out of sight
const KEEPSAKE_S := 2.7
func _keepsake(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var home: float = smoothstep(0.85, 1.5, _since)
	var dip: float = smoothstep(1.45, 1.75, _since) * (1.0 - smoothstep(1.85, 2.15, _since))
	var pat: float = 0.012 * maxf(0.0, sin((_since - 2.15) * 12.0)) if _since > 2.15 else 0.0
	var offered: Vector3 = _breast(sk) + (fwd * 0.27 - up * 0.10 + out * 0.09) * _unit(sk)
	var bodice: Vector3 = _breast(sk) + (fwd * (0.118 + pat) - up * (0.045 + 0.035 * dip) + out * 0.075) * _unit(sk)
	var along: Vector3 = fwd.slerp((-out * 0.85 - up * (0.15 + 0.5 * dip)).normalized(), home)
	_wrist_at(sk, _rig.right, offered.lerp(bodice, home), out - up * 0.7, along, up.slerp(-fwd, home), w)


## Dough, worked soft under both hands.
func _knead(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var press: float = sin(_since * 6.5 + (0.0 if on_left else PI))
	_pose_arm(sk, _rig["left" if on_left else "right"], fwd * (0.24 + 0.05 * press) + out * 0.06 - up * (0.08 + 0.13 * press), out - up * 0.3,
		(fwd * 0.6 - out * 0.45 - up * 0.1).normalized(), -up, [], w)


## Behind the back of his hand: just between us.
func _whisper(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var at: Vector3 = _eyes_at(sk, up) + (out * 0.060 - up * 0.135 + fwd * 0.100) * _unit(sk)
	_wrist_at(sk, _rig.right, at, out - up * 0.7, up + fwd * 0.25, -out, w)


## His hand swims off downstream like a fish.
func _swim(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var over: float = lerpf(-0.25, 0.55, clampf(_since / 1.5, 0.0, 1.0))
	var wag: float = sin(_since * 10.0)
	_pose_arm(sk, _rig.right, fwd * 0.38 + out * over + up * (0.04 + 0.06 * wag), out * 0.4 - up,
		(out + up * 0.45 * cos(_since * 10.0) + fwd * 0.15).normalized(), -up + fwd * 0.3, [], w)


## The cord of a train's whistle, pulled twice.
func _whistle(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var pull: float = 0.5 - 0.5 * cos(_since * 9.0)
	_pose_arm(sk, _rig.right, fwd * 0.24 + out * 0.26 + up * lerpf(0.72, 0.26, pull), out - up * 0.2, (up + fwd * 0.1).normalized(), fwd * 0.4 - out, FIST, w)


## Hands pressed together and shaken under his chin.
func _plead(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var shake: float = sin(_since * 9.0) * 0.016
	_wrist_at(sk, _rig["left" if on_left else "right"], _breast(sk) + (fwd * 0.165 + up * (shake - 0.055) + out * 0.022) * _unit(sk),
		out * 0.8 - up, up + fwd * 0.12, -out, w)


## A hand round an upright bar: the palm on its outer side, the fingers going past it.
func _hold_bar(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var arm: Dictionary = _rig["left" if on_left else "right"]
	var bar: Vector3 = sk.global_transform.affine_inverse() * (bars[0 if on_left else 1] as Vector3)
	var along: Vector3 = (fwd * 0.90 + up * 0.30 - out * 0.15).normalized()
	var m: float = 1.0 / maxf(sk.global_transform.basis.get_scale().y, 1e-4)
	_wrist_at(sk, arm, bar - along * BAR_REACH * m + out * BAR_ASIDE * m, out * 0.55 - up, along, -out, w)

const BARS_LEAN := deg_to_rad(10.0)
const BARS_TILT := 0.20
## From his wrist to the bar along the hand, and off to its outer side (m).
const BAR_REACH := 0.10
const BAR_ASIDE := 0.035
## The head tipped to one side (radians, + = towards his right shoulder).
const TILT := {"ear": 0.16, "shrug": -0.20, "plead": 0.22, "whisper": 0.10}

## How far a hot gesture carries his chest with it (radians, + = at the other man).
const BODY := {"jab": 0.16, "pound": 0.10, "snatch": 0.08, "fling": -0.09}

const LEAN_IN := deg_to_rad(17.0)

## The point between his shoulders, and one body height in rig units.
func _breast(sk: Skeleton3D) -> Vector3:
	return (sk.get_bone_global_pose(_rig.left.a).origin + sk.get_bone_global_pose(_rig.right.a).origin) * 0.5


func _unit(sk: Skeleton3D) -> float:
	return folk.height_m / maxf(sk.global_transform.basis.get_scale().y, 1e-4)


## The middle of his head, level with his eyes. Rigs hang the head joint anywhere from the collar to the jaw, so it goes by his height.
func _eyes_at(sk: Skeleton3D, up: Vector3) -> Vector3:
	var joint: Vector3 = sk.get_bone_global_pose(_rig.head).origin
	var above: float = folk.global_position.y + folk.height_m * EYES_UP - (sk.global_transform * joint).y
	return joint + up * maxf(0.0, above) / folk.height_m * _unit(sk)

const EYES_UP := 0.905


func _wrist_at(sk: Skeleton3D, arm: Dictionary, at: Vector3, pole: Vector3, along: Vector3, palm: Vector3, w: float, curl: Array = []) -> void:
	_pose_arm(sk, arm, (at - sk.get_bone_global_pose(arm.a).origin) / _length(sk, arm), pole, along.normalized(), palm, curl, w)


## Two palms up like the pans of a scale: one rises as the other sinks.
func _weigh(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var tip: float = sin(_since * 2.7) * (0.17 if on_left else -0.17)
	_pose_arm(sk, _rig["left" if on_left else "right"], fwd * 0.62 - up * (0.42 - tip) + out * 0.24, out * 0.6 - up,
		(fwd * 0.9 + out * 0.35).normalized(), up, [], w)


## Hands together, low before him, fingertips up.
func _steeple(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	_wrist_at(sk, _rig["left" if on_left else "right"], _breast(sk) + (fwd * 0.20 - up * 0.175 + out * 0.03) * _unit(sk), out - up * 0.7,
		up * 0.8 + fwd * 0.55 - out * 0.12, -out, w)


## He reckons it off: the edge of his right hand comes down into his left palm, point by point.
func _tally(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var base: Vector3 = _breast(sk) + (fwd * 0.20 - up * 0.16) * _unit(sk)
	if on_left:
		_wrist_at(sk, _rig.left, base + out * 0.075 * _unit(sk), out - up, fwd * 0.55 - out * 0.8, up, w)
		return
	var chop: float = absf(sin(_since * 3.6)) * 0.085
	_wrist_at(sk, _rig.right, base + (out * 0.05 + up * (0.055 + chop)) * _unit(sk), out - up * 0.6, fwd * 0.75 - out * 0.45 - up * 0.1, -out, w)


## His weight comes forward (the spine, in _process_modification), palms down over the counter.
func _lean_in(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	_pose_arm(sk, _rig["left" if on_left else "right"], fwd * 0.52 - up * 0.70 + out * 0.20, out * 0.8 - fwd * 0.4,
		(fwd * 0.8 + out * 0.3 - up * 0.1).normalized(), -up, [], w)


## His right palm flat on his breast.
func _heart(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	_wrist_at(sk, _rig.right, _breast(sk) + (fwd * 0.125 - up * 0.075 + out * 0.065) * _unit(sk), out - up * 0.6, up * 0.35 - out * 0.9, -fwd, w)


## A slow flat palm: no.
func _refuse(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var wave: float = sin(_since * 2.6) * 0.14
	_pose_arm(sk, _rig.right, fwd * 0.70 - up * 0.10 + out * (0.12 + wave), out * 0.7 - up, (up + fwd * 0.12).normalized(), fwd, [], w)


## Two fingers to his brow, and a nod.
func _salute(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var head: Transform3D = sk.get_bone_global_pose(_rig.head)
	var brow: Vector3 = head.origin + (up * BROW_AT.y + out * BROW_AT.x + fwd * BROW_AT.z) * _unit(sk)
	_wrist_at(sk, _rig.right, brow, out - up * 0.35, up * 0.75 - out * 0.6 + fwd * 0.1, -fwd * 0.4 - out * 0.6, w)


## An open hand up beside his shoulder, rocking at the wrist.
func _wave(sk: Skeleton3D, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var rock: float = sin(_since * 8.5) * 0.30
	_pose_arm(sk, _rig.right, fwd * 0.34 + up * (0.16 + 0.02 * rock) + out * (0.42 + 0.06 * rock), out * 0.6 - up,
		(up + out * rock).normalized(), fwd, [], w)

## The wrist when his fingers are at his brow, from the head joint, in body heights (out, up, forward).
const BROW_AT := Vector3(0.115, 0.03, 0.075)


func _hands() -> Array:
	return [false] if mounted else [true, false]


func _hand_to_head(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var arm: Dictionary = _rig["left" if on_left else "right"]
	var unit: float = folk.height_m / maxf(sk.global_transform.basis.get_scale().y, 1e-4)
	var head: Transform3D = sk.get_bone_global_pose(_rig.head)
	var temple: Vector3 = head.origin + (up * HEAD_UP + out * HEAD_OUT + fwd * HEAD_FWD) * unit
	var s: Vector3 = sk.get_bone_global_pose(arm.a).origin
	var reach: float = _length(sk, arm)
	_pose_arm(sk, arm, (temple - s) / reach, out + fwd * 0.35 - up * 0.1, (up * 0.9 - out * 0.42 - fwd * 0.1).normalized(),
		-out, [], w)

## The wrist beside his head, from the head joint, in body heights (measured on Mike Dean's mesh).
const HEAD_UP := 0.055
const HEAD_OUT := 0.158
const HEAD_FWD := 0.03


## Palms together in front of his breast, fingers up.
func _fold_hands(sk: Skeleton3D, on_left: bool, up: Vector3, fwd: Vector3, out: Vector3, w: float) -> void:
	var arm: Dictionary = _rig["left" if on_left else "right"]
	var unit: float = folk.height_m / maxf(sk.global_transform.basis.get_scale().y, 1e-4)
	var s: Vector3 = sk.get_bone_global_pose(arm.a).origin
	var breast: Vector3 = (s + sk.get_bone_global_pose(_rig["right" if on_left else "left"].a).origin) * 0.5
	var wrist: Vector3 = breast + (fwd * 0.21 - up * 0.13 + out * 0.022) * unit
	_pose_arm(sk, arm, (wrist - s) / _length(sk, arm), out * 0.7 - up, (up + fwd * 0.35).normalized(), -out, [], w)


func _length(sk: Skeleton3D, arm: Dictionary) -> float:
	var e: Vector3 = sk.get_bone_global_pose(arm.f).origin
	return sk.get_bone_global_pose(arm.a).origin.distance_to(e) + e.distance_to(sk.get_bone_global_pose(arm.h).origin)


## The wrist to `reach` (arm lengths from the shoulder), the hand along `along` with its palm to `palm`, blended over the clip by `w`.
func _pose_arm(sk: Skeleton3D, arm: Dictionary, reach: Vector3, pole: Vector3, along: Vector3, palm: Vector3, curl: Array, w: float, shut: float = 1.0) -> void:
	var a: int = arm.a
	var f: int = arm.f
	var h: int = arm.h
	var was: Array = [sk.get_bone_pose_rotation(a), sk.get_bone_pose_rotation(f), sk.get_bone_pose_rotation(h)]
	Ep2ArmIK.solve_two_bone(sk, a, f, h, sk.get_bone_global_pose(a).origin + reach * _length(sk, arm), pole.normalized())
	palm = (palm - along * palm.dot(along)).normalized()
	var from := Basis(arm.along, arm.palm, (arm.along as Vector3).cross(arm.palm))
	var want: Basis = Basis(along, palm, along.cross(palm)) * from.inverse()
	# half of the wrist's roll belongs to the forearm
	var bone: Vector3 = (sk.get_bone_global_pose(h).origin - sk.get_bone_global_pose(f).origin).normalized()
	var q: Quaternion = (want * sk.get_bone_global_pose(h).basis.orthonormalized().inverse()).get_rotation_quaternion()
	var roll: float = wrapf(2.0 * atan2(Vector3(q.x, q.y, q.z).dot(bone), q.w), -PI, PI)
	_set_global(sk, f, Basis(bone, roll * 0.5) * sk.get_bone_global_pose(f).basis.orthonormalized())
	_set_global(sk, h, want)
	var i: int = 0
	for b in [a, f, h]:
		sk.set_bone_pose_rotation(b, (was[i] as Quaternion).slerp(sk.get_bone_pose_rotation(b), w))
		i += 1
	for row in arm.fingers:
		var bend: float = deg_to_rad(lerpf(6.0, 72.0, shut) if row[0] in curl else 6.0)
		var rest: Quaternion = sk.get_bone_rest(row[1]).basis.get_rotation_quaternion()
		sk.set_bone_pose_rotation(row[1], sk.get_bone_pose_rotation(row[1]).slerp(rest * Quaternion(row[2], bend), w))


func _set_global(sk: Skeleton3D, b: int, basis_now: Basis) -> void:
	var p: int = sk.get_bone_parent(b)
	var pb: Basis = sk.get_bone_global_pose(p).basis.orthonormalized() if p >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(b, (pb.inverse() * basis_now).get_rotation_quaternion())
