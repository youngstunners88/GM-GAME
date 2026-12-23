extends RefCounted
## Lil Blunt calls his horse: a few clicks of the tongue and one soft low whistle (tools/ep2_audio/build_mount_call.py).

const PATH := "res://src/episode2/extras/audio/horse/mount_whistle.ogg"
const VOLUME_DB := -7.0
## How long the call lasts (s): a horse at the water hears it and lifts its head while it plays.
const LENGTH := 1.3
## Meta set on the parent each time it whistles (a count), so a check can see that [E] whistled without listening.
const META := "mount_whistles"


## Plays the whistle under `parent` and counts it on `parent` (meta `mount_whistles`), even when the sound is not there yet.
static func play(parent: Node) -> AudioStreamPlayer:
	if parent == null or not is_instance_valid(parent):
		return null
	parent.set_meta(META, int(parent.get_meta(META, 0)) + 1)
	if not Ep2Extras.has(PATH):
		return null
	var stream: AudioStream = load(PATH)
	if stream == null:
		return null
	var p := AudioStreamPlayer.new()
	p.name = "MountWhistle"
	p.stream = stream
	p.bus = "SFX"
	p.volume_db = VOLUME_DB
	parent.add_child(p)
	p.play()
	p.finished.connect(p.queue_free)
	return p


## How many times `node` has whistled for a horse.
static func count(node: Node) -> int:
	return int(node.get_meta(META, 0)) if node != null and is_instance_valid(node) else 0
