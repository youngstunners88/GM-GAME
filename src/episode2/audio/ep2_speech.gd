class_name Ep2Speech
extends RefCounted

const GAP := 0.12                    # the breath between one speaker's last word and the next line

static var captions_for_missing_takes: bool = false


const SPEAKERS := {
	"LIL BLUNT": "lil_blunt", "CLAIM CLERK": "clerk", "CERTIFICATE OFFICER": "bald_worker", "RENEGADE": "renegade",
	"JACK HAMMER": "jack_hammer", "DOORMAN": "rancher", "LOGAN": "logan", "RICH": "rich", "UTAH": "utah",
}


## The take id for a "WHO: words" line, or "" when the speaker or the words have no recording.
static func line_id(caption: String) -> String:
	var parts: PackedStringArray = caption.split(": ", true, 1)
	if parts.size() != 2 or not SPEAKERS.has(parts[0]):
		return ""
	return Ep2TownVoiceBank.id_for(str(SPEAKERS[parts[0]]), parts[1])


## True when the HUD must NOT draw this line's words: it is heard, or it has no take and the dev caption switch is off.
static func hide_caption(id: String) -> bool:
	return voiced(id) or not captions_for_missing_takes


## True when this line will actually be heard (its recorded take is loadable right now).
static func voiced(id: String) -> bool:
	return id != "" and Ep2TownVoiceBank.stream(id) != null


const HEARD_M := 12.0
const TOWN_TALK_DUCK_DB := -12.0


static func play_3d(player: AudioStreamPlayer3D, take: AudioStream, listener_distance: float, heard_m: float = HEARD_M,
		duck_db: float = TOWN_TALK_DUCK_DB, line_id: String = "") -> bool:
	if player == null or take == null:
		return false
	player.stream = take
	player.play()
	Ep2Mouth.hear_line(player, line_id)
	if listener_distance > heard_m or not player.is_inside_tree():
		return false
	var am: Node = player.get_node_or_null("/root/AudioManager")
	if am == null or not am.has_method("duck_for_speech"):
		return false
	am.duck_for_speech(take.get_length(), duck_db)
	return true


## Seconds a spoken line holds the conversation: the take + GAP when it is voiced, a reading time when it is only captioned.
static func pace(id: String, text: String) -> float:
	var take: AudioStream = Ep2TownVoiceBank.stream(id) if id != "" else null
	if take != null:
		return take.get_length() + GAP
	return read_seconds(text)


## The fallback reading time for a caption that has no take behind it.
static func read_seconds(text: String) -> float:
	return clampf(1.3 + float(text.length()) * 0.052, 2.4, 6.2)
