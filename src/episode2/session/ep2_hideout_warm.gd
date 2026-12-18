class_name Ep2HideoutWarm
extends RefCounted
## THE HIDEOUT'S RESOURCES, LOADED BEFORE THE RUN STARTS (mobile sprint 2026-11-10: "the mine-cart exit video never plays smoothly").
##
## The Smelting Facility is built behind the cart-exit film so the film can cut straight into it. A non-threaded web build has ONE
## thread for the film's picture, its sound and that build, and almost all of the build's cost is reading its models and textures:
## measured in the browser, the film froze for 7 of its 61 seconds on a desktop CPU and for 27 seconds (single freezes up to 5.5 s) at
## a phone-class 4x throttle, all between film second 3 and 20 (scripts/ep2-mobile-film-probe.mjs).
##
## So the reading is done here instead, one resource at a time, while a static screen is up: the access-code screen, or the short
## wait before the cart starts. The resources are HELD until the room has been built from them (a load is only a cache hit while
## something still holds the resource), then released. Nothing about the room or the film changes; only when the disk work happens.
##
## The list is generated: `<godot> --headless --path . tools/ep2_perf/hideout_warm_manifest.tscn -- write` observes every load
## the facility asks for while it builds. tests/ep2_hideout_warm_test fails when the room starts loading something the list misses.

# --- generated: begin (tools/ep2_perf/hideout_warm_manifest.tscn -- write; 122 paths)
const LIST := "H4sIAAAAAAAC/7VYS3LjOAzdzyn6Ao7tJI6dE8xmaha9mSULFCmJbYpQk5TVmdMPKPkjOqTkdNVskojvAQ+ECIAKWL9uUHtpWKmxf6qEq0FI+wc4J71bc+w0PTKLxfGp0jy1zgzaBvTTj7a6wBVqwVql5dSmVkJi59dgG7QfDGxRKy8L39kkjUuwrJYgZkG2mepGsPNghDJV1v5CSPsowHlGKPqUg1IZ5WqGcN1+a6oMyXk0cpZmQxRcmqJOaqGtJCtsVyieTmnZWQOFHJV6tMcUCS05AevnsHQqWuws0yDS4hYMhddq+Nkt4uz6YI6Mp5IxEnrQeupLmVJag4x3WjOrqkqKBZj5Fh3pyXK6o5jYGRMSX2jVZr055QeCW2YwL3+F0xwnMeLSvo5pSTpnlJy4yihLnmyjJaUZ153xdPot5pF0LDdObu83Ri7URhkZak830ufWY9UI2WaR5ylyDp86TUgbaC4F5nEyB3qf2FX19EzFpM8FeMU1Vjj+pM3Dv5IJBQ0a4ZbYj/KGhhh2u0T0iprSrySL/mAF9qFQsnhl4SR1MlEBbpXpWkaFQccqSxp6+lCAOYZXDY8d9BJaNO7c28f2CtaGiXI7ISmSRlPxBZqtGjCGNe32wFSBZrr7ezLSVAEr/DKxX6IUCAU17xp91ZklcnjBNEStPKE+0ZkusTM0IGf2lbEIC4nz/gXjz+N4wZi294U4QzJ+K8aL4WJ8VlKlVDTK2Paw3w21MxNfgs2+X9a+FajRzry3eevPLeMB839Am85/o1JU5iHTyqqW1XQXeWiXVzYrW6YleGr3X5MJhh9gHwtu4dzTddHS5ONdWYLGJbavsWldiCUkaoE8Po4Ro1YnySqNJzlnoegGJUNz++y7Vu4oP8gFLUR5ngLx3IqhbR6KJtckiO3h8BZpxdCd2h24nQNHRerJFm71Bl6HgR3a+6B6hi83K9dIHRwcVQS33K65Ddugi6NZT8o6TZiUb5pA+D1aAreqoFNiNbQZiZiTVok5CSFl6cS0VHheioxOREnLRJSEyrnqGKcBl8tYzEnrxJyE0HBPdnQv7DMqE0JaYkLI++/HOLIp+0Sb1brREooWW5lRGaC05wFKeKOCkMN9NRv6lJH2PWUkJcLHm6Crj5sRmXJyMlNOQqhHFEyAPWZEbnha4IbnnPfDYJpzf2bMCJwZdxI+nN/xWunOv9kP+pih5t005/E0Q22AmqmgDze6wrip30t/v3xDVQ27dcJpE5slMk+Tj2ZTA/RluT+8yc0L8NX7fsdXr68CVu9F8bJ622x2dCOFnbj+U+H/8b193Pffw3v48y/GX/e73ft+v5IbEKvXLWxXB755Wx0K+bJ5Lsvn4mV0+x+y6k4E0BEAAA=="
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
