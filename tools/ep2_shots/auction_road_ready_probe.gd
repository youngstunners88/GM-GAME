extends "res://tools/ep2_shots/f9_session_ride.gd"
## How long the auction road takes to be ready after the river battle: the real session from the lake, over the trail to the fork. Time is game time
## (frames / 60), so a slow machine gives the same answer; the GPU warm-up is forced on, as in the browser.
## Prints the build's state once a second, where he was when it was ready, whether the early timber bar was ever standing, and the frame times.
##   godot --headless --fixed-fps 60 --path . res://tools/ep2_shots/auction_road_ready_probe.tscn -- out=/tmp/x step=100000 [stay=60]
var _n := 0
var _sec := 0
var _stay := 0.0                                  # seconds he stands with Logan first
var _trail_ready := false
var _ms: Array = []
var _frame_us := 0
var _ready_s := -1.0
var _bar_frames := 0


func _ready() -> void:
	Ep2LookWarm.forced = true
	for a in OS.get_cmdline_user_args():
		if a.begins_with("stay="): _stay = float(a.substr(5))
	super._ready()


func _shot(_r: Node, _p: Vector3) -> void:
	pass


func _process(delta: float) -> void:
	if _n / 60.0 < _stay and _room() is LogansLakeChamber:
		_room()._talk_voiced = true                  # Logan is talking the whole time
		_room()._talk_t = 1.0
	else:
		super._process(delta)
	var now := Time.get_ticks_usec()
	if _frame_us > 0:
		_ms.append((now - _frame_us) / 1000.0)
	_frame_us = now
	_n += 1
	var t := _n / 60.0
	var r: Node = _room()
	if r is LakeTrailChamber and r.auction_fork_open and is_instance_valid(r.early):
		var bar := r.early.get_node_or_null("RoadBar") as Node3D
		if bar != null and bar.is_visible_in_tree():
			_bar_frames += 1
	if not _trail_ready and _s.is_prebuilt("lake_trail"):
		_trail_ready = true
		print("READY lake_trail at %.1f s" % t)
	if _ready_s < 0.0 and _s.is_prebuilt("auction_road"):
		_ready_s = t
		print("READY auction_road at %.1f s in %s route %.0f" % [t, _last_room, float(r.get("_route_s")) if r is LakeTrailChamber else -1.0])
	if int(t) / 5 != _sec / 5:
		_sec = int(t)
		var n: Node = _s._pb_node
		var on: bool = n != null and is_instance_valid(n)
		print("%3d s %s %s route %.0f  building %s %.3f steps %d/%d looks %s" % [_sec, _last_room, _phase, float(r.get("_route_s")) if r is LakeTrailChamber else -1.0, _s._pb_id,
			n.build_progress() if on else 0.0, n._pb_i if on else 0, n._pb_steps.size() if on else 0, str(n._pb_looks._total) if on and n._pb_looks != null else "-"])
	if r is AuctionRoadChamber or t > 170.0:
		_ms.sort()
		print("DONE %.1f s in %s; ready %.1f; bar seen with the road open %d frames; frame median %.1f p95 %.1f p99 %.1f worst %.1f ms" % [t, _last_room, _ready_s, _bar_frames,
			_ms[_ms.size() / 2], _ms[int(_ms.size() * 0.95)], _ms[int(_ms.size() * 0.99)], _ms[-1]])
		get_tree().quit()
