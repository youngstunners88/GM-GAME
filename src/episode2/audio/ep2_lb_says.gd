class_name Ep2LbSays
extends RefCounted
## Lil Blunt's own remarks in town: heard from his head, one at a time, and never over somebody the story is letting speak.

const MOUTH := "LilBluntSays"
const DUCK_DB := -8.0


## He says `id` after `wait` seconds. False (and nothing said) when he or the story is already talking or the take is not in the pack;
## `at_once` is a cry that breaks in on both.
static func say(host: Node, id: String, wait: float = 0.0, at_once: bool = false) -> bool:
	var take: AudioStream = Ep2TownVoiceBank.stream(id)
	if take == null or host == null or not host.is_inside_tree():
		return false
	var am: Node = host.get_node_or_null("/root/AudioManager")
	if not at_once and am != null and am.has_method("is_voice_playing") and am.is_voice_playing():
		return false
	var mouth: AudioStreamPlayer = host.get_node_or_null(MOUTH)
	if mouth == null:
		mouth = AudioStreamPlayer.new()
		mouth.name = MOUTH
		mouth.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
		host.add_child(mouth)
		mouth.set_meta("said", [])
	if not at_once and (mouth.playing or mouth.has_meta("due")):
		return false
	mouth.stop()
	mouth.set_meta("due", id)
	(mouth.get_meta("said") as Array).append(id)
	if wait > 0.0:
		host.get_tree().create_timer(wait).timeout.connect(func() -> void:
			if is_instance_valid(mouth) and mouth.get_meta("due", "") == id:
				_play(mouth, take, am))
	else:
		_play(mouth, take, am)
	return true


## Everything he has said from `host`, oldest first.
static func said(host: Node) -> Array:
	var mouth: Node = host.get_node_or_null(MOUTH) if host != null else null
	return mouth.get_meta("said") if mouth != null else []


## True while he is speaking or about to.
static func busy(host: Node) -> bool:
	var mouth: AudioStreamPlayer = host.get_node_or_null(MOUTH) if host != null else null
	return mouth != null and (mouth.playing or mouth.has_meta("due"))


static func _play(mouth: AudioStreamPlayer, take: AudioStream, am: Node) -> void:
	mouth.remove_meta("due")
	mouth.stream = take
	mouth.play()
	if am != null and am.has_method("duck_for_speech"):
		am.duck_for_speech(take.get_length(), DUCK_DB)
