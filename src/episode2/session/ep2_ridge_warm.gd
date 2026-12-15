class_name Ep2RidgeWarm
extends RefCounted
## THE DAY-88 RIDGE'S RESOURCES, READ DURING THE RIDE TO THE LAKE (FIX THE SHIT 5 K8, founder 2026-12-15: "And why does the game glitch
## pause at Logan!!!").
##
## The ridge (RiverCoverChamber) is built behind Logan's Lake. Its build steps cost 60-360 ms EACH on a cold cache (measured headless:
## tools/ep2_shots/fix5_ridge_prebuild_timing.tscn) and only ~13-90 ms warm, because almost all of the cold cost is reading its models
## and textures. That build began the moment Logan greeted him, so the conversation stuttered for ~0.65 s.
##
## So, as Ep2HideoutWarm does for the hideout: the reading happens earlier, one resource a frame, on the long ride down the lake trail
## once the lake itself is built. The resources are HELD until the ridge has been built from them, then released.
##
## The list is generated: `<godot> --headless --path . tools/ep2_perf/ridge_warm_manifest.tscn -- write`.

# --- generated: begin (tools/ep2_perf/ridge_warm_manifest.tscn -- write; 131 paths)
const LIST := "H4sIAAAAAAAAA61YybKrNhDd5yveD3AZPJJtFqlXlaHqZZFll0BiiIVESeJy79+nZTwgI8C+ycZl3KfP6UYtdcuK6Z/DUKs8JFozo0MtO0F1yNoE2jo/kQ8Guq9F+da0m5/UAhpBecW0YQo4e2fqFQddSQPxyx7Jyx6bswdRJuTkxKCQvCYleyuprghl6m7p8WP080Bc1ZTJzoRENVJ9AlF5VRuWm04hlmePsKIWta5AkhMIqRrC31pRTkEK3y5kDAP1kbSywxdKKHckeM0h450wmIJiGA/oUy2A8IxROZaZAU7juQMrpqRfy1rAsA+bMERv/7Qeb9UJYRPKed36WXrCTz7EhViHWcf5NZWRhmtvmCEclOzKapyGC5qmebNzWcrhE0xtiPjwovALmpsMy3kUSc9IK4W+1EGY4XvFYlCyH6fjA3EpymwFpsqGCAFNGx+hzqUYx/UIlliBRFGzDuzXILkkeXXeJGUn1sCl5JQJUOxdctzqWFu44/Adzec142F/8Cz1C86XJX7eGdN7IU77Mr4U49VxNT7FGtwNRgqIj4cdWJ6F+Dxo+HH97VsuuVQL67bsPd0tT7j/TbjozLdSkXqpYu6upapbqIh4LssbGooW+woxeAa9JmMdP4l6LriVusd2oFoNWVcUhMs1tKlk02obi31RK+DhcYgYu9I7g5LLd7bkce9tc9wjSHw87pf26QwUvjfYIPGwf5794hK/7pK87rJxXFyok+YDi9O9Ho3xkjFxjFLSoUucv0FG1GnNDu5SPSIUsZPAAqLgUg7tCLuUIrd6uHdYe/bcdtga6PF4ewo/OtVc/GWH6Fy2zKfv2OGv4el70yqsdYqvR7PhDFthnng+F9DETTVeF9nnGEnYY8u2QzAOPtyfjA942zLPMt82zIsOydgBW3x43RrXEcNvgrIB1mScNTB51/NQPCLNEpLjlIRzKh6kxLAlYMNozd5xdrMPGwqNpOwyzvE6D/zm85wnmNZLzAaPfHmpBNgdN/s03m0Cmh+iYJvGcZBSug3yaLctspxG6SFdJ1NlBgmJ9+SQbgMap8i0S2mQ7jZZsE+jIosikiWRs3R4qTiFqsZpaljEZLwWEyMMD5P9NwOc1vkZ2BkyLzc2wvDgl5sCn5AbgNLdSfYOhR94DctJy2wZ443hhBU0iq3NVJgRcQKKhT6NyDFP43DMD+o3W8/MErM1LzBbs4cZ7y1FgaX+yRSjM/Quxq/hYjxCtcKBoMW5yszqOBC/jAPxqLS4TCcNivQzGiOAX2EEmOfvh9ltNpMJbFHrDvMoKpyeFGqAxpEOL3F+wUeUX+8R5ZPDzjKnYU0zxNbkYdMcDTi9YvOfIR0j/NxjhE/CpoIXdW3qfE5jDJkRGUM8KvgFZ4eW5KfZNXcgfhUH4lGxIxFQnKpmJO52P//d/kB+XviQSmy52HtZJTvNxqeXzw6/2H6KXQt7SxxlAdlRbBiHqAiO+20UJPn2uEnIdn8gyZoU/HEO99ff/h+2P3/8/kUiVVMcNRTSTbO/2y6ZJ5sdi/fJIdhuSRxsoygNMpJgv8yTA2PYPqM0X5K4Z/2fmWzGXyKB6x9wpGnsfwx1geMPEZPsZ3B4NNm7gsDZqs/kpzvS/gu2UnFMbhUAAA=="
# --- generated: end

static var _paths: PackedStringArray = PackedStringArray()
var _held: Array = []
var _next: int = 0


static func paths() -> PackedStringArray:
	if _paths.is_empty() and LIST != "":
		var raw: PackedByteArray = Marshalls.base64_to_raw(LIST).decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP)
		for rel in raw.get_string_from_utf8().split("\n", false):
			_paths.append("res://src/episode2/" + rel)
	return _paths


func done() -> bool:
	return _next >= paths().size()


## Read the next resource(s): at least one, then more until `budget_ms` of this frame is spent. A path not in this build (a streamed
## extra that has not mounted yet) is skipped: the ridge copes with that as it always has.
func step(budget_ms: float) -> void:
	var t0: int = Time.get_ticks_usec()
	while not done():
		var path: String = paths()[_next]
		_next += 1
		if ResourceLoader.exists(path):
			var res: Resource = load(path)
			if res != null:
				_held.append(res)
		if float(Time.get_ticks_usec() - t0) / 1000.0 >= budget_ms:
			return


func held_count() -> int:
	return _held.size()


## The ridge is built (or this run will not need it): let go. What is still alive is a cache hit.
func release() -> void:
	_held.clear()
