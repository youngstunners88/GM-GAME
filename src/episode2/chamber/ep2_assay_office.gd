class_name Ep2AssayOffice
extends Node3D
## The Assay Office's giant: he welcomes Lil Blunt, tells him about Gold Bonds with his whole body, answers a try at his gate, and between
## customers paces and weighs behind his counter. What he says about the bonds follows the Gold Bonds sheet: no figure is promised.

const PIECE := "Bldg_C"
const MODEL := "res://src/episode2/extras/people/assayer_giant.glb"
const TALL := 2.5
## Left of the middle, so the Bond Factory's board behind him is clear of him from where a customer stands.
const POST := Vector3(-0.85, Ep2ShopFit.FLOOR, -4.80)
const BEATS_X := [-0.35, 1.25]                    # how far he paces to either side of his post
const PACE := 0.75
const GREET := "assay_greet"
const BONDS := ["assay_bond_0", "assay_bond_1", "assay_bond_2", "assay_bond_3"]
const BACK := "assay_back"
const BYE := "assay_bye"
const LB_FIRST := "assay_lb_beard"
const LB_BOND := "assay_lb_bond"
const GATE_X := 1.7                                # local x past which he is at the staff gate
const GATE_Z := -3.0
const BREATH := 0.7                                # s between two of his lines
const VOICE_DB := 3.0
const HEARD_M := 14.0
## line -> [[clip, s into the line]], and [[gesture, aim, words it lands on, s held]]
const CLIPS := {GREET: [["Laugh", 0.0], ["Talk", 2.6]], "assay_bond_0": [["Talk", 0.0]], "assay_bond_1": [["Talk", 0.0], ["Laugh", 7.2]], "assay_bond_2": [["Observe", 0.0]],
	"assay_bond_3": [["Talk", 0.0], ["Laugh", 6.9]], BACK: [["Observe", 0.0]], BYE: [["Greet", 0.0]]}
const CUES := {GREET: [["present", "Player", "Come in", 0.9]],
	"assay_bond_0": [["point", "gold_bond", "my wall", 1.5], ["pound", "", "GOLD BONDS", 0.5], ["tally", "", "Three parts", 1.5], ["present", "Player", "you've made", 0.9]],
	"assay_bond_1": [["present", "Gold", "gold, friend", 1.1]],
	"assay_bond_2": [["weigh", "", "weigh things honest", 1.5], ["refuse", "", "not the treasury", 0.9], ["heart", "", "nobody here", 1.2]],
	"assay_bond_3": [["point", "bond_factory", "the Bond Factory", 1.6], ["point", "gold_certificate", "Gold Certificate", 1.4]],
	BACK: [["halt", "", "Nobody goes", 1.1], ["point", "Gate", "behind my counter", 0.9]]}

var folk: Ep2TownFolk = null
var said: Array = []                               # line ids, oldest first
var heard: int = 0                                 # how many of BONDS he has told this run
var _town: Node = null
var _voice: AudioStreamPlayer3D = null
var _look: Ep2HeadTrack = null
var _arms: Ep2NpcGesture = null
var _aims: Dictionary = {}
var _inv := Transform3D.IDENTITY
var _here: bool = false
var _greeted: bool = false
var _told_here: int = 0                            # bond lines this visit
var _line: String = ""
var _t: float = 0.0                                # s into the line
var _long: float = 0.0
var _wait: float = 0.0
var _gate_t: float = 0.0
var _gate_again: float = 0.0
var _idle_t: float = 2.0
var _beat: int = 0


static func build(parent: Node3D, town: Node) -> Ep2AssayOffice:
	if not Ep2ShopFit.ready() or not Ep2Extras.has(MODEL):
		return null
	var o := Ep2AssayOffice.new()
	o.name = "AssayOffice"
	o._town = town
	parent.add_child(o)
	o.transform = Ep2GoldTown.building_xform(Ep2GoldTown.entry(PIECE))
	o._inv = o.transform.affine_inverse()
	o._stand()
	return o


func _stand() -> void:
	folk = Ep2TownFolk.new()
	folk.name = "Assayer"
	folk.looping_clips.assign(["Idle", "Talk", "Observe", "Inspect", "Walk"])
	folk.use_height = true
	folk.procedural_bob = false
	folk.clip_blend = 0.35
	folk.turn_rate = 3.0
	folk.max_turn_deg_s = 95.0
	folk.walk_clip_speed = 1.35
	folk.ease_m = 0.3
	add_child(folk)
	folk.setup(MODEL, TALL)
	Ep2TalkArms.install(folk, "side", 1.0, ["Talk", "Greet", "Laugh"], "Observe")
	folk.place(POST)
	folk.face_yaw(0.0)
	folk.rotation.y = 0.0
	_look = Ep2HeadTrack.new()
	_look.name = "HeadTrack"
	_look.steady = 0.6
	for sk in folk.find_children("*", "Skeleton3D", true, false):
		(sk as Skeleton3D).add_child(_look)
		break
	for row in Ep2ShopFit.PICTURES:
		_aims[str(row[0])] = Ep2NpcGesture.marker(self, str(row[0]), row[1])
	_aims["Gold"] = Ep2NpcGesture.marker(self, "Gold", Vector3(-0.82, 1.2, -3.86))
	_aims["Gate"] = Ep2NpcGesture.marker(self, "Gate", Vector3(2.38, 1.3, -3.56))
	_aims["Player"] = Ep2NpcGesture.marker(self, "Player", Vector3(0.0, 1.0, -2.6))
	_arms = Ep2NpcGesture.install(folk, _aims)
	_voice = AudioStreamPlayer3D.new()
	_voice.name = "Voice"
	_voice.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	_voice.unit_size = 9.0
	_voice.max_distance = 36.0
	_voice.volume_db = VOICE_DB
	_voice.max_db = VOICE_DB
	_voice.position = Vector3(0.0, TALL * 0.9, 0.1)
	folk.add_child(_voice)


func speaking() -> bool:
	return _line != ""


## Lil Blunt stays with him while he speaks, and between two lines of the same talk.
func keeps_him() -> bool:
	return _here and (speaking() or (_greeted and _wait > 0.0 and heard < BONDS.size()))


## The room is his while Lil Blunt is in it: the street's own talk waits.
func owns_dialogue_space() -> bool:
	return _here or speaking()


## `inside`: Lil Blunt is in the office; `busy`: the story has the floor.
func tick(delta: float, player: Vector3, inside: bool, busy: bool) -> void:
	var l: Vector3 = _inv * player
	(_aims["Player"] as Node3D).position = l + Vector3(0.0, 1.1, 0.0)
	_gate_again = maxf(0.0, _gate_again - delta)
	_wait = maxf(0.0, _wait - delta)
	if inside and not _here:
		_told_here = 0
		_wait = 0.35
	if not inside and _here:
		_leaves(busy)
	_here = inside
	_look.tracking = inside
	_look.target_world = player + Vector3.UP * 1.45
	_look.body_forward = folk.global_transform.basis.z
	if busy and speaking():
		_hush()
	if speaking():
		_perform(delta)
	elif inside and not busy:
		_attend(delta, l)
	elif not inside:
		_alone(delta)
	folk.step(delta)


func _leaves(busy: bool) -> void:
	if _greeted and not busy and not BYE in said:
		_hush()
		_say(BYE)
	elif speaking() and _line != BYE:
		_hush()
	_greeted = false


func _attend(delta: float, l: Vector3) -> void:
	if folk.is_walking():
		return
	folk.face_point(l)
	if Vector2(folk.position.x - POST.x, folk.position.z - POST.z).length() > 0.12:
		folk.walk_to(POST, PACE * 1.5)
		return
	folk.hold_clip("Observe")
	_gate_t = _gate_t + delta if l.x > GATE_X and l.z < GATE_Z else 0.0
	if _wait > 0.0:
		return
	if not _greeted:
		_greeted = true
		_say(GREET)
	elif _gate_t > 0.8 and _gate_again <= 0.0:
		_gate_again = 30.0
		_say(BACK)
	elif heard < BONDS.size():
		_say(BONDS[heard])
		heard += 1
		_told_here += 1
	elif _told_here == 0:                               # he has told it all before: one of them again, he cannot help himself
		_told_here = 1
		_say(BONDS[(said.size() + heard) % BONDS.size()])


## Nobody in the shop: a look at the furnace, a sample turned over, a few steps along the counter.
func _alone(delta: float) -> void:
	if folk.is_walking():
		return
	_idle_t -= delta
	if _idle_t > 0.0:
		return
	_beat += 1
	_idle_t = 4.0 + 1.3 * float(_beat % 3)
	match _beat % 4:
		0, 2:
			folk.walk_to(POST + Vector3(float(BEATS_X[(_beat / 2) % 2]), 0.0, 0.0), PACE)
			folk.hold_clip("Observe")
		1:
			folk.face_yaw(0.0)
			folk.hold_clip("Inspect")
		3:
			folk.face_point(Vector3(-1.85, 0.0, -6.7))
			folk.hold_clip("Observe")


func _say(id: String) -> void:
	var take: AudioStream = Ep2TownVoiceBank.stream(id)
	if take == null:
		return
	said.append(id)
	_line = id
	_t = 0.0
	_long = take.get_length()
	var away: float = folk.global_position.distance_to(_town._player_pos) if _town != null and "_player_pos" in _town else 0.0
	Ep2Speech.play_3d(_voice, take, away, HEARD_M, AudioManager.VOICE_DUCK_DB)
	if _arms != null:
		_arms._queue(id, CUES.get(id, []))


## His body through a line: its clips in order, then what Lil Blunt makes of it.
func _perform(delta: float) -> void:
	var was: float = _t
	_t += delta
	folk.face_point((_aims["Player"] as Node3D).position if _here else Vector3(0.0, 0.0, 2.0))
	for row in CLIPS.get(_line, []):
		if (was < float(row[1]) or was == 0.0) and _t >= float(row[1]) and not folk.is_walking():
			if str(row[0]) in ["Talk", "Observe"]:
				folk.hold_clip(str(row[0]))
			else:
				folk.gesture(str(row[0]), 1.0, 0.3)
	if _t < _long + 0.1:
		return
	var done: String = _line
	_line = ""
	_wait = BREATH
	if done == GREET and not LB_FIRST in Ep2LbSays.said(_town) and Ep2LbSays.say(_town, LB_FIRST, 0.15):
		_wait = Ep2TownVoiceBank.stream(LB_FIRST).get_length() + BREATH
	elif done == BONDS[1] and not LB_BOND in Ep2LbSays.said(_town) and Ep2LbSays.say(_town, LB_BOND, 0.15):
		_wait = Ep2TownVoiceBank.stream(LB_BOND).get_length() + BREATH


func _hush() -> void:
	if _line in BONDS:                                  # cut short: he tells that one again
		heard = maxi(0, heard - 1)
	_voice.stop()
	_line = ""
	_wait = BREATH
	if _arms != null:
		_arms.cancel()
