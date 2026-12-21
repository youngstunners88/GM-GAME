class_name Ep2HideoutWarm
extends RefCounted

# --- generated: begin (tools/ep2_perf/hideout_warm_manifest.tscn -- write; 124 paths)
const LIST := "H4sIAAAAAAAAA61Xy3bjNgzd9yvmBxzbSRw7X9BNTxez6ZIHEimJY4rQgFQ06dcXlO1YtEkpmdONE/Fe4IIUHhSQX6vuUTgFrTC6bvxDLV0DUtEfwJiBoxID/8TLLRqvrKgMDhPAOeXdusDe8KMgLI8PtSlS68IitWAefnT1Ba7RSNFpo6Y2jZYKe78GapHeBVDZaK9K31OSVigg0SiQs6DYTHUj2HmwUts6a38hpH2U4LxgFH3KQaWtdo1A+Nh+Z+9cnEnOo1WzNApRFMqWTVILqVaipL7URfpIq54slOqkNCAdUyQkdsIvfA5LH0WHPQkDMi1OYDm8zsDPfhEXHw/2KIrUYZwIAxgz9aVtpciiKHpjBOm6VnIBFr5Dx3qqmu4oJvbWhoMvje6y3pz2I8EtM4RXv0I2x4cYcXlfxznJuhWD5jRQzitaJIi/x5z68y9RPO93u9f9fqU2IFfPW9iuDsXmZXUo1dPmsaoey6dtKqjYnSfdodAt8BvYH17U5gmK1et+V6yenyWsXsvyafWy2ey4emAnb4vvf/J5EyfXHydN3H04e9i1jZa0EYXpreeuQJhH0u/oysnlxJWRe4Wttir0JNMqn1uPVSNkm0Uep8g5fO7AIZ3AFEpiHmdz4DzHvm6mtRaT7hvTB26wxtMvbx7+VUJqaNFKt8T+LG8cFGG3S0SvuVn/SrL4H1HiEBpIFq8J3pRJHlSAO237TnDDCFWXI42zbmxMOYbXbRE7GBR0aN155p3GDhCFSXvNkBTJoK2LBRrVLVgr2m57ELpEO939LRl52gJJv0wcliglQslDrUFf93aJHF4wXy5IvaF545yusLcybm2fswgLiXz/gvH9NWXBmLf3hTjDYfxWjBfDxfhIcaXUPOLF9rDfjbUzE1+CLb5f1r6VaJBm3tu89X3L+IT5P2Bs779xKeq5jLma1jw6RMN3tE/t8oMtqk4YBZ7b/ddkguE70OeCW8h7vkYT3wiKvqrA4BLbN9h2LsQSDmqBfHo8RYxGvylRG3xTcxbXcXznu9HuqN7ZBS9E5zwF4rkVQ9s8FE2uSRDbw+El0oqhG7UbcDsHnhS5JxNc6w28CQM7tPdR9QxfbpyuVSY4OOoI7gpaFxS2wRdqu56UdZowKd80gfFbtIKCdMlZQga6jETMSavEnISQJs6YjgvPK5nRiShpmYiSUDlXnSh4wOVOLOakdWJOQmj8fnB8LxwyKhNCWmJCyPsfTnFkj+yONqt1pSUUCTuVURmhtOcRSnjjglDjfTUb+pSR9j1lJCXCR63kq4+bEZlycjJTTkJoQJRCAh0zIlc8LXDFc86HcTDNuT8zZgTOjBsJH/L3dK1057/iB3/McPNu2/N4mqG2wM1U8gctX2Fc8PsfmJlu5uIRAAA="
# --- generated: end

## The paths, read once from LIST (one gzip-compressed string: 121 separate string constants cost 16 KB of the main pack, which has
## almost none to spare).
static func paths() -> PackedStringArray:
	if _paths.is_empty() and LIST != "":
		var raw: PackedByteArray = Marshalls.base64_to_raw(LIST).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		for rel in raw.get_string_from_utf8().split("\n", false):
			_paths.append("res://src/episode2/" + rel)
	return _paths

static var _paths: PackedStringArray = PackedStringArray()
static var _held: Array = []
static var _next: int = 0
static var _missing: PackedStringArray = PackedStringArray()     # listed but not in the build yet (the streamed extras, before their pack mounts)
static var _retry: PackedStringArray = PackedStringArray()       # ...and now there: read these too
## Tests only: behave as the web build does on any platform.
static var force: bool = false


## Is the warm-up worth doing here? Only where the film and the build share one thread (the web export).
static func wanted() -> bool:
	return force or OS.has_feature("web")


static func done() -> bool:
	return _next >= paths().size() and _retry.is_empty()


## The streamed pack has just mounted: what was skipped for not being there is read after all.
static func extras_arrived() -> void:
	_retry.append_array(_missing)
	_missing.clear()


## 0..1, for the wait's progress bar.
static func progress() -> float:
	return 1.0 if paths().is_empty() else float(_next) / float(paths().size())


## Load the next resources: always at least one, then more until `budget_ms` of this frame is spent. A resource that is not in this
## build (a streamed extra, a stripped file) is skipped; the room copes with that exactly as it does today.
static func step(budget_ms: float) -> void:
	var t0: int = Time.get_ticks_usec()
	while not done():
		var path: String
		if _next < paths().size():
			path = paths()[_next]
			_next += 1
		else:
			path = _retry[_retry.size() - 1]
			_retry.remove_at(_retry.size() - 1)
		if ResourceLoader.exists(path):
			var res: Resource = load(path)
			if res != null:
				_held.append(res)
		else:
			_missing.append(path)
		if float(Time.get_ticks_usec() - t0) / 1000.0 >= budget_ms:
			return


## The room is built (or will not be, this run): let go. A later run from the cliff warms again; what is still alive is a cache hit.
static func release() -> void:
	_held.clear()
	_next = 0
	_missing.clear()
	_retry.clear()


static func held_count() -> int:
	return _held.size()
