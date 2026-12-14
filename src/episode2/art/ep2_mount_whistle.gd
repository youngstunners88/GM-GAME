extends RefCounted
## FIX THE SHIT 4 J12 (founder 2026-12-14: "Lil Blunt should whistle when pressing E to mount so that its clear why the horse stops
## drinking"): Lil Blunt's own short two-note call to his horse, heard the moment [E] mounts him, at every mount point (Logan's Lake,
## the stable yard in town). It is his whistle, from his own mouth, so it plays flat (not placed in the world) on the SFX bus.
## The sound is streamed with the Episode 2 extras; before they arrive the mount simply happens without it (never waits for it).
## Made by tools/ep2_audio/synth_mount_whistle.py.
##
## Use: `preload("res://src/episode2/art/ep2_mount_whistle.gd").play(self)` - returns the player node (or null without the sound).

const PATH := "res://src/episode2/extras/audio/horse/mount_whistle.ogg"
const VOLUME_DB := -7.0
## How long the call lasts (s): a horse at the water hears it and lifts its head while it plays.
const LENGTH := 0.8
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
