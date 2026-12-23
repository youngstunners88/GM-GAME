extends "res://tools/ep2_shots/f9_session_ride.gd"
## The sound of the founder's ride to the auction: the real session from the lake (Day 88 done) through [E] mount, the trail and the fork to
## `until` metres down the auction road, recorded by Godot's movie writer, with a log line for every sound that starts. No 3D is drawn.
##   xvfb-run -a godot --rendering-method gl_compatibility --fixed-fps 30 --resolution 64x36 --write-movie OUT/ride.avi --path . \
##       res://tools/ep2_shots/auction_ride_audio.tscn -- out=OUT step=100000 [until=60]
## Then: python3 tools/ep2_audio/find_squeal.py OUT/ride.avi OUT/ride.log
var _until := 60.0
var _frame := 0
var _playing := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("until="): _until = float(a.substr(6))
	super._ready()
	get_viewport().disable_3d = true


func _process(delta: float) -> void:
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
	var r: Node = _room()
	if r is AuctionRoadChamber and (r as AuctionRoadChamber).road_s(r.get("_player_pos")) > _until:
		get_tree().quit()


func _shot(_r: Node, _p: Vector3) -> void:
	pass
