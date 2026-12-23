class_name Ep2Slice
extends RefCounted
## Lets one background build step pause partway and carry on next frame. A long builder writes
## `if Ep2Slice.due(): await Ep2Slice.next()` between its pieces; outside a background build `due()` is false and it runs in one go.
## A builder that hands back a value wraps itself in `hold()` / `release()`, so its caller never gets a half-made result.

signal resumed

## True from the moment a step starts until it has fully finished.
var running: bool = false
## Resources a step warmed, held until the step ends so its own `load` finds them ready.
var kept: Array = []

static var _open: Ep2Slice = null
static var _until_us: int = 0
static var _held: int = 0


## The step has used its share of this frame.
static func due() -> bool:
	return _open != null and _held == 0 and Time.get_ticks_usec() >= _until_us


## Awaited by a paused builder; emitted by the driver on a later frame.
static func next() -> Signal:
	return _open.resumed


static func hold() -> void:
	_held += 1


static func release() -> void:
	_held = maxi(0, _held - 1)


## Load a scene's textures and materials one per slice, then the scene itself, ahead of the builder that instantiates it.
static func warm(path: String) -> void:
	if _open == null or _held > 0 or not ResourceLoader.exists(path):
		return
	if ResourceLoader.has_cached(path):
		if due(): await next()
		return
	for entry in ResourceLoader.get_dependencies(path):
		var dep: String = entry.get_slice("::", 2) if entry.contains("::") else entry
		if not ResourceLoader.exists(dep):
			continue
		if due(): await next()
		_open.kept.append(load(dep))
	if due(): await next()
	_open.kept.append(load(path))
	if due(): await next()


## Run or resume `step` for up to `budget_ms`. True once it has finished.
func advance(step: Callable, budget_ms: float) -> bool:
	var outer: Ep2Slice = _open
	var outer_until: int = _until_us
	_open = self
	_until_us = Time.get_ticks_usec() + int(maxf(budget_ms, 0.0) * 1000.0)
	if not running:
		_run(step)
	elif resumed.get_connections().is_empty():
		push_error("Ep2Slice: a paused build step has nothing waiting to resume it")
		running = false
	else:
		resumed.emit()
	_open = outer
	_until_us = outer_until
	if not running:
		kept.clear()
	return not running


func _run(step: Callable) -> void:
	running = true
	await step.call()
	running = false
