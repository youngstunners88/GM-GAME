class_name Ep2SectionMusic
extends RefCounted
## One rule for every section change on the lift -> wood -> quad -> town -> trail run, and on the way back (founder 2026-11-29, a
## second time: "music must slowly fade the new track in while the previous track slowly fades out ... no hard cuts").
## The lift's song and Deep Mining 3 used to start through AudioManager.play_room_music, which drops the old song in 0.45 s and
## fades the new one up: a cut. A new bed now always arrives through AudioManager.crossfade_music - equal power, one loudness the whole
## way, the speech duck kept - over SECTION_FADE seconds. The same bed already playing is left alone (a revisit never restarts it).

const SECTION_FADE := 6.0


## Bring `path` in as this section's bed. Returns true when a crossfade started (false: already playing, missing, no AudioManager).
static func enter(owner: Node, path: String, seconds: float = SECTION_FADE) -> bool:
	if owner == null or path == "" or not ResourceLoader.exists(path):
		return false
	var am: Node = owner.get_node_or_null("/root/AudioManager")
	if am == null or not am.has_method("crossfade_music"):
		return false
	if am.has_method("is_playing_playlist") and am.is_playing_playlist([path]):
		return false
	am.crossfade_music(path, seconds)
	return true


## The bed playing now ("" when none can be named), for a checkpoint to bring back on a retry.
static func current_bed(owner: Node) -> String:
	var am: Node = owner.get_node_or_null("/root/AudioManager") if owner != null else null
	if am == null or not am.has_method("current_bed_path"):
		return ""
	return str(am.current_bed_path())
