class_name Ep2Mouth
extends Node
## Moves a speaker's mouth with his recorded line. The models carry four lip bones (tools/ep2_lips/mouth.py) and every take has a mouth
## track (Ep2LipTracks). `install` once per model; `hear(player)` once per line, whoever plays it: the right speaker answers.

const BONES: Array[String] = ["LipJaw", "LipTop", "LipLeft", "LipRight"]
const JAW_ANGLE := 0.2                              # radians at fully open
# The scale crew speak behind a moustache at working distance.
const JAW_WIDE := {"crew_weighmaster": 0.29, "crew_carrier": 0.27, "inferno_bull_rigged": 0.32}      # a big snout on a big head: the same words need a wider jaw to be seen
const CLOSE_S := 0.12                               # a line cut short: the mouth shuts, never snaps
const NEAR_M := 3.0                                 # a voice placed beside a speaker rather than on him
const SEEN_M := 40.0                                # past this the mouth cannot be seen moving
## Voice bank speaker -> the models that can be saying it (file names). Only a voice without a place in the world needs this.
const CAST: Dictionary = {
	"sheriff": ["sheriff_walk"], "minister": ["minister_mike_dean"], "rich": ["rich_armory2"], "utah": ["utah_armory2"],
	"dude": ["dude_stable_owner"], "logan": ["logan"], "inferno": ["inferno_bull_rigged"], "prisoner": ["prisoner_accomplice"],
	"bam": ["bam_bankman_free"], "bartender": ["bartender"], "stranger": ["cowboy_duel"], "farmer": ["farmer"],
	"storekeeper": ["shopkeeper_general"], "bath_attendant": ["shopkeeper_hotel"], "assayer": ["assayer_giant"], "renegade": ["renegade"], "jack_hammer": ["jack_hammer"],
	"clerk": ["auction_checker_a", "townsman_clerk"], "bald_worker": ["auction_checker_b", "townsman_bald_worker"],
	"rancher": ["townsman_rancher", "auction_checker_b", "auction_frock"], "bandit": ["hammer_outlaw", "townsman_rancher"],
	"gate_chris": ["hammer_tommy_a"], "gate_wyatt": ["hammer_tommy_b"],
	"oldtimer": ["townsman_oldtimer"], "grandfather": ["townsman_grandfather"], "youth": ["townsman_youth"],
	"dressmaker": ["townswoman_dressmaker", "hotel_window_peacock"], "lady": ["townswoman_lady", "hotel_window_garnet"],
	"grandma": ["townswoman_grandma"], "grandmother": ["townswoman_grandmother"], "hotel_receptionist": ["hotel_receptionist", "townswoman_grandmother"],
	"hotel_doorman": ["auction_checker_b"], "hotel_belle": ["hotel_window_violet"], "scarlett": ["hotel_scarlett"], "daisy": ["hotel_daisy"],
	"boy": ["townsboy"], "braided_girl": ["townsgirl_braided"], "bob_girl": ["townsgirl_bob"],
	"auction_baron": ["auction_baron"], "auction_banker": ["auction_banker"], "auction_magnate": ["auction_magnate"],
	"auction_dowager": ["auction_dowager"], "auction_heiress": ["auction_heiress"], "auction_bankerwife": ["auction_bankerwife"],
	"auction_widow": ["auction_widow"],
	"yard_boss": ["auction_tanhat"], "yard_clerk": ["auction_greywatch"], "yard_porter": ["townsman_bald_worker"], "yard_digger": ["auction_attendee"],
	"yard_barrowman": ["auction_brownvest"], "yard_stacker": ["crew_carrier"], "yard_breaker": ["crew_breaker"], "yard_loader": ["auction_guest_youth"],
	"yard_hauler": ["crew_hauler"], "yard_weighmaster": ["crew_weighmaster"], "yard_carrier": ["crew_carrier"],
}
## The takes that are not in the voice bank, by the start of their name.
const OLD_TAKES: Dictionary = {"vo_bull": "inferno", "vo_cart_man": "farmer", "vo_bar": "bartender", "vo_opp": "stranger",
	"vo_sheriff": "sheriff", "vo_minister": "minister"}

static var _all: Array[Ep2Mouth] = []

var body: Node3D = null
var who: String = ""                                # the model's file name
var line: String = ""                               # the take being said, "" when silent
var opened: float = 0.0                             # 0 shut .. 1 wide open, as drawn
var shape: float = 0.0                              # -1 "oo" .. +1 "ee", as drawn
var _sk: Skeleton3D = null
var _player: Node = null
var _take: AudioStream = null
var _track: String = ""
var _clock: float = 0.0
var _heard: float = -1.0                            # the player's own position at the last look
var _lips: Lips = null
var _inside: MeshInstance3D = null                  # the dark and the teeth: drawn only while he talks


## Null when the model has no lip bones (it simply does not move its mouth).
static func install(model: Node3D, path: String) -> Ep2Mouth:
	if model == null:
		return null
	for node in model.find_children("*", "Skeleton3D", true, false):
		if (node as Skeleton3D).find_bone(BONES[0]) >= 0:
			var m := Ep2Mouth.new()
			m.name = "Mouth"
			m.body = model
			m.who = path.get_file().get_basename()
			m._sk = node
			m._inside = model.find_child("MouthInside", true, false) as MeshInstance3D
			if m._inside != null:
				m._inside.visible = false
				m._inside.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			m.set_process(false)
			model.add_child(m)
			return m
	return null


## The bones of the body alone, for anything that must know the rig itself.
static func body_bones(sk: Skeleton3D) -> int:
	return sk.get_bone_count() - (BONES.size() if sk.find_bone(BONES[0]) >= 0 else 0)


static func of(node: Node) -> Ep2Mouth:
	for m in _all:
		if node == m.body or node.is_ancestor_of(m.body):
			return m
	return null


## A recorded line has just started on `player` (AudioStreamPlayer or AudioStreamPlayer3D). Returns the mouth that says it.
static func hear(player: Node) -> Ep2Mouth:
	return hear_line(player, "")


## Streamed takes may have no resource_path. The caller already knows the voice-bank key.
static func hear_line(player: Node, line_id: String) -> Ep2Mouth:
	var take: AudioStream = player.get("stream") as AudioStream if player != null else null
	if take == null or _all.is_empty():
		return null
	var id: String = line_id if line_id != "" else take.resource_path.get_file().get_basename()
	if not Ep2LipTracks.LINES.has(id) and speaker_of(id) in ["", "lil_blunt"]:
		return null
	# A yard player belongs to one worker. Never lend his line to a neighbour.
	var m: Ep2Mouth
	if player is Node3D and id.begins_with("yard_"):
		m = of(player.get_parent())
	else:
		m = _beside(player as Node3D) if player is Node3D else _speaker(id)
	if m != null:
		m._begin(id, player, take)
	return m


## Whoever is talking under `from` keeps saying his line, from the same word, with the mouth of the same man under `to` (the next room's own
## copy of him). Both mouths go on, so it does not matter which of the two is drawn. Safe to call every frame.
static func pass_on(from: Node, to: Node) -> void:
	if from == null or to == null:
		return
	for m in _all.duplicate():
		if m.line == "" or not (from == m.body or from.is_ancestor_of(m.body)) or not is_instance_valid(m._player) or not m._player.get("playing"):
			continue
		for other in _all:
			if other == m or other.who != m.who or not (to == other.body or to.is_ancestor_of(other.body)) or not other.body.is_visible_in_tree():
				continue
			if other.line != m.line or other._player != m._player:
				other._begin(m.line, m._player, m._take)
				other.opened = m.opened
				other.shape = m.shape
			other._clock = m._clock
			break


## How many off-screen rooms a node is inside: the room being played is the least deep, a room built or parked behind it is deeper.
static func _depth(node: Node) -> int:
	var n: int = 0
	var vp: Node = node.get_viewport()
	while vp is SubViewport:
		n += 1
		vp = vp.get_parent().get_viewport() if vp.get_parent() != null else null
	return n


static func speaker_of(id: String) -> String:
	if Ep2TownVoiceBank.LINES.has(id):
		return str(Ep2TownVoiceBank.LINES[id]["speaker"])
	for start in OLD_TAKES:
		if id.begins_with(start):
			return OLD_TAKES[start]
	return ""


static func _beside(player: Node3D) -> Ep2Mouth:
	var best: Ep2Mouth = null
	var near: float = NEAR_M
	for m in _all:
		if not m.body.is_visible_in_tree() or m.body.get_world_3d() != player.get_world_3d():
			continue
		if player.get_parent() == m.body.get_parent():
			return m
		var to: Vector3 = m.body.global_position - player.global_position
		var d: float = Vector2(to.x, to.z).length()
		if d < near and absf(to.y) < 3.0:
			near = d
			best = m
	return best


static func _speaker(id: String) -> Ep2Mouth:
	var models: Array = CAST.get(speaker_of(id), [])
	var best: Ep2Mouth = null
	var near: float = INF
	var deep: int = 0
	for m in _all:
		if not m.who in models or not m.body.is_visible_in_tree():
			continue
		var cam: Camera3D = m.get_viewport().get_camera_3d()
		var d: float = cam.global_position.distance_to(m.body.global_position) if cam != null else 0.0
		var room: int = _depth(m.body)
		if best == null or room < deep or room == deep and d < near:
			near = d
			deep = room
			best = m
	return best


func _enter_tree() -> void:
	_all.append(self)
	var am: Node = get_node_or_null("/root/AudioManager")
	if am != null and am.has_signal("voice_started") and not am.is_connected("voice_started", Ep2Mouth.hear):
		am.connect("voice_started", Ep2Mouth.hear)


## A room that changes places in the tree takes its people along: a line being said goes on where he comes in again.
func _exit_tree() -> void:
	_all.erase(self)


func is_talking() -> bool:
	return line != ""


func _begin(id: String, player: Node, take: AudioStream) -> void:
	line = id
	_player = player
	_take = take
	_track = track_for(id, take)
	_clock = 0.0
	_heard = -1.0
	if is_instance_valid(_inside):
		_inside.visible = true
	if _lips == null and is_instance_valid(_sk):
		_lips = Lips.new()
		_lips.name = "Lips"
		_lips.mouth = self
		_sk.add_child(_lips)
	set_process(true)


func _process(delta: float) -> void:
	tick(delta)


func tick(delta: float) -> void:
	if line != "":
		var on: bool = is_instance_valid(_player) and not _player.is_queued_for_deletion() and _player.get("stream") == _take
		if on and _player.get("stream_paused"):
			return
		_clock += delta
		if on and (_clock > 0.25 or _heard >= 0.0):
			on = bool(_player.get("playing"))
		if on:
			# a browser reports one frozen position for the whole take: only a position that moves may correct the mouth's own clock
			var heard: float = float(_player.call("get_playback_position"))
			if _heard >= 0.0 and heard > _heard and absf(heard - _clock) > 0.12:
				_clock = heard
			_heard = heard
		if not on or _clock * Ep2LipTracks.FPS * 2.0 >= _track.length():
			line = ""
	if line != "":
		var want: Vector2 = pose_at(_track, _clock)
		opened = want.x
		shape = want.y
		return
	opened = move_toward(opened, 0.0, delta / CLOSE_S)
	shape = move_toward(shape, 0.0, delta / CLOSE_S)
	if opened <= 0.0 and shape == 0.0:
		_rest()


## The line's own track, or plain talking when it has none or the take has been recorded again since (another length).
static func track_for(id: String, take: AudioStream) -> String:
	var own: String = Ep2LipTracks.track(id) if Ep2LipTracks.LINES.has(id) else ""
	if take == null or own != "" and absf(float(own.length()) / 2.0 / Ep2LipTracks.FPS - take.get_length()) <= 0.2:
		return own
	return murmur(id, take.get_length())


## Plain talking for a line that has no track yet: about three syllables a second, a pause now and then, the same every time.
static func murmur(id: String, seconds: float) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = id.hash()
	const DIGITS := "0123456789abcdefghijklmnopqrstuvwxyz"
	var out: String = ""
	var frames: int = int(ceil(seconds * Ep2LipTracks.FPS))
	while out.length() / 2 < frames:
		var span: int = rng.randi_range(6, 10)
		var wide: float = 0.0 if rng.randf() < 0.14 else rng.randf_range(0.4, 0.9)
		var lips: String = DIGITS[rng.randi_range(8, 26)]
		for i in span:
			out += DIGITS[int(roundf(35.0 * wide * sin(PI * float(i) / float(span))))] + lips
	return out.substr(0, frames * 2) + "0i"


## (open, shape) of a track at `t` seconds.
static func pose_at(track: String, t: float) -> Vector2:
	var count: int = track.length() / 2
	if count == 0:
		return Vector2.ZERO
	var f: float = clampf(t * Ep2LipTracks.FPS, 0.0, float(count - 1))
	var i: int = int(f)
	return _frame(track, i).lerp(_frame(track, mini(i + 1, count - 1)), f - float(i))


static func _frame(track: String, i: int) -> Vector2:
	return Vector2(float(_digit(track.unicode_at(i * 2))) / 35.0, float(_digit(track.unicode_at(i * 2 + 1))) / 17.5 - 1.0)


static func _digit(c: int) -> int:
	return c - 48 if c < 58 else c - 87


func _rest() -> void:
	line = ""
	opened = 0.0
	shape = 0.0
	_player = null
	_take = null
	set_process(false)
	if is_instance_valid(_inside):
		_inside.visible = false
	if is_instance_valid(_lips):
		# A manually stepped worker can stand still after a cut. Push a neutral
		# skin update even if his next body clip does not advance this frame.
		_lips.active = false
		if is_instance_valid(_sk):
			for bone in BONES:
				var index := _sk.find_bone(bone)
				if index >= 0:
					_sk.reset_bone_pose(index)
		_lips.queue_free()
	_lips = null


## Sets the lip bones over whatever clip is playing; only in the skeleton while there is something to say.
class Lips extends SkeletonModifier3D:
	var mouth: Ep2Mouth = null
	var _ids: PackedInt32Array = PackedInt32Array()
	var _unit: float = 0.0

	func _process_modification() -> void:
		var sk: Skeleton3D = get_skeleton()
		if sk == null or not is_instance_valid(mouth):
			return
		if _ids.is_empty():
			for b in Ep2Mouth.BONES:
				_ids.append(sk.find_bone(b))
			if _ids.has(-1):
				active = false
				return
			var jaw: Transform3D = sk.get_bone_rest(_ids[0])
			_unit = (jaw.affine_inverse() * sk.get_bone_rest(_ids[1]).origin).length() / 3.06
		var cam: Camera3D = get_viewport().get_camera_3d()
		if cam != null and cam.global_position.distance_squared_to(sk.global_position) > SEEN_M * SEEN_M:
			return
		var o: float = mouth.opened
		var wide: float = maxf(mouth.shape, 0.0)
		var tight: float = maxf(-mouth.shape, 0.0)
		var side: float = wide * 0.12 - tight * 0.5
		_put(sk, 0, Vector3.ZERO, o * float(Ep2Mouth.JAW_WIDE.get(mouth.who, Ep2Mouth.JAW_ANGLE)))
		_put(sk, 1, Vector3(0.0, o * 0.07, tight * 0.1))
		_put(sk, 2, Vector3(side, wide * 0.05, tight * 0.16))
		_put(sk, 3, Vector3(-side, wide * 0.05, tight * 0.16))

	## `off` in mouth sizes along the face's own axes (x across, y up, z out).
	func _put(sk: Skeleton3D, i: int, off: Vector3, turn: float = 0.0) -> void:
		var rest: Transform3D = sk.get_bone_rest(_ids[i])
		sk.set_bone_pose_position(_ids[i], rest * (off * _unit))
		sk.set_bone_pose_rotation(_ids[i], rest.basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, turn))
