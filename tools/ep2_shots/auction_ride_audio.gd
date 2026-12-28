extends "res://tools/ep2_shots/f9_session_ride.gd"
## The sound of the founder's ride to the auction: the real session from the lake (Day 88 done) through [E] mount, the trail and the fork to
## `until` metres down the auction road, recorded by Godot's movie writer, with a log line for every sound that starts. No 3D is drawn.
##   xvfb-run -a godot --rendering-method gl_compatibility --fixed-fps 30 --resolution 64x36 --write-movie OUT/ride.avi --path . \
##       res://tools/ep2_shots/auction_ride_audio.tscn -- out=OUT step=100000 [until=60]
## Long frames (over 60 ms or `long=`, wall clock) are logged as FRAME lines with the build step they ran; for those, run it --headless without --write-movie and --fixed-fps.
## Then: python3 tools/ep2_audio/find_squeal.py OUT/ride.avi OUT/ride.log
var _until := 60.0
var _frame := 0
var _playing := {}
var _tick := 0
var _long_us := 60000
var _was := ""                                    # what the background build was at when the frame began


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("until="): _until = float(a.substr(6))
		elif a.begins_with("long="): _long_us = int(a.substr(5)) * 1000
	super._ready()
	get_viewport().disable_3d = true


func _process(delta: float) -> void:
	var now_us := Time.get_ticks_usec()
	if _tick > 0 and now_us - _tick > _long_us:
		var road := _s.world_routes.rooms.get("auction_road", {}) as Dictionary
		print("FRAME %.2f %d ms in %s phase %s building %s%s" % [_t, (now_us - _tick) / 1000, _last_room, _phase, _was, "" if road.is_empty() else " (road held)"])
	_was = _building()
	super._process(delta)
	_frame += 1
	var now := {}
	for kind in ["AudioStreamPlayer", "AudioStreamPlayer3D", "AudioStreamPlayer2D"]:
		for p in get_tree().root.find_children("*", kind, true, false):
			if p.playing and p.stream != null:
				now[p.get_instance_id()] = "%s %s %.1f dB bus %s" % [p.name, p.stream.resource_path.get_file(), p.volume_db, p.bus]
	for id in now:
		if not _playing.has(id):
			print("SOUND %.2f start %s" % [_frame / 30.0, now[id]])
	for id in _playing:
		if not now.has(id):
			print("SOUND %.2f stop %s" % [_frame / 30.0, _playing[id]])
	_playing = now
	_tick = Time.get_ticks_usec()
	var r: Node = _room()
	if r is LakeTrailChamber and _frame % 300 == 0:
		print("TRAIL %.1f route_s %.1f lane %.2f speed %.1f hp %s" % [_t, float(r.get("_route_s")), float(r.get("_lane")), float(r.get("_speed")), str(r.get("_horse_hp"))])
	if r is AuctionRoadChamber and (r as AuctionRoadChamber).road_s(r.get("_player_pos")) > _until:
		get_tree().quit()


func _building() -> String:
	var n: Node = _s._pb_node
	if n == null or not is_instance_valid(n) or not ("_pb_steps" in n) or n._pb_i >= n._pb_steps.size():
		return _s._pb_id
	return "%s step %d %s" % [_s._pb_id, n._pb_i, (n._pb_steps[n._pb_i] as Callable).get_method()]


func _shot(_r: Node, _p: Vector3) -> void:
	pass
