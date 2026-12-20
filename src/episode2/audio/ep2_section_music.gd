class_name Ep2SectionMusic
extends RefCounted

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
