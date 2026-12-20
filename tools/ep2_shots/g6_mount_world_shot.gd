extends Node
## G6 (FIX THE SHIT 2, founder 2026-12-09): "the scene changes when Lil Blunt mounts for the first time and totally changes the topography
## ... I want it to be that the world constant is in one atmosphere and not morphing". The REAL session path: Ep2SessionRoot at Dude's
## (Ep2Playtest.PRESET), the horse bought (the town's own handler), GEARED (the trail prebuilds behind the town as in play), Lil Blunt beside a
## horse, E. The session hands the town over to the trail (adopt_departure) on its own. Frames are saved from the SAME eye for the last town
## frame and the trail's first frames, in four directions, so a morph shows as a difference between a pair.
##   xvfb-run -a -s "-screen 0 1280x720x24" .godot-cache/Godot_v4.3-stable_linux.x86_64 --rendering-method gl_compatibility --fixed-fps 30 \
##       --resolution 640x360 --path . res://tools/ep2_shots/g6_mount_world_shot.tscn -- out=.farm/g6 [horse=2]
var _out := ".farm/g6"
var _horse := 2
var _s: Ep2SessionRoot
var _t := 0.0
var _phase := "settle"
var _busy := false
const YAWS := [0.0, PI * 0.5, PI, -PI * 0.5]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): _out = a.substr(4)
		elif a.begins_with("horse="): _horse = int(a.substr(6))
	DirAccess.make_dir_recursive_absolute(_out)
	_s = Ep2SessionRoot.new()
	add_child(_s)
	_s.configure(Episode2Tracks.LEGS, true)
	_s.start_playtest(Ep2Playtest.PRESET)


func _note(m: String) -> void:
	print("G6 %.1f %s" % [_t, m])


func _process(delta: float) -> void:
	_t += delta
	if _busy:
		return
	var r: Node = _s.get_active()
	if r == null:
		return
	match _phase:
		"settle":
			if r is GoldTownChamber and _t > 2.0:
				var town := r as GoldTownChamber
				town._on_stable_horse_bought(0, 0)
				_phase = "geared"
				_t = 0.0
		"geared":
			var town := r as GoldTownChamber
			var woods_in: bool = not ("woods=1" in OS.get_cmdline_user_args()) or _s.world_routes.rooms.has("woods_quad")
			if woods_in and town._beat == GoldTownChamber.Beat.GEARED and str(_s.get("_pb_id")) != "" and _s.is_prebuilt(str(_s.get("_pb_id"))) and _t > 3.0:
				var yard: Ep2StableYard = town._stable_yard
				town._player_pos = Ep2ShotLine.relative(yard.horses[_horse], town).origin + Vector3(1.4, 0, 0)
				_note("beside horse %d (%s) prebuild=%s" % [_horse, Ep2HorseCoat.coat_of(yard.horses[_horse]), str(_s.get("_pb_id"))])
				_phase = "before"
			elif _t > 120.0:
				_note("never GEARED: beat %s" % town.get_beat_name())
				get_tree().quit(1)
		"before":
			_busy = true
			await _four(r, "a_town")
			if "list=1" in OS.get_cmdline_user_args():
				var cp: Node = (r.get("_visuals") as Node).get_node_or_null("TrailRocksAhead")
				print("G6_ROCK town copy ", cp.get_child_count() if cp else -1, " ", (cp.get_child(0) as Node3D).global_position if cp else Vector3.ZERO)
			var ok: bool = r.start_rig()
			_note("E -> %s" % ok)
			_phase = "mounting"
			_busy = false
		"mounting":
			if r is LakeTrailChamber:
				_busy = true
				_note("trail active, player %s" % str(r.get("_player_pos")))
				await _four(r, "b_trail")
				if "list=1" in OS.get_cmdline_user_args():
					var rk: Node3D = (r.get("_visuals") as Node).get_node_or_null("AmbushRock0")
					if rk: print("G6_ROCK trail ", rk.global_position)
					for wh in (r.get("_visuals") as Node).find_children("ExistingWoodsHorizon", "", true, false):
						print("G6_WOODS ", wh.get_path(), " kids ", wh.get_child_count(), " at ", (wh as Node3D).global_position)
				get_tree().quit(0)
			elif r is GoldTownChamber:
				# freeze the gaze: the mount keeps the look he had
				pass


## Four views from the eye the room has now, at the same yaws (town and trail share axes: the trail is the town shifted by DEPART_HORSE).
func _four(r: Node, tag: String) -> void:
	var keep_yaw: float = r.get("_look_yaw")
	var keep_pitch: float = r.get("_look_pitch")
	for i in YAWS.size():
		r.set("_look_yaw", YAWS[i])
		r.set("_look_pitch", -0.05)
		if r.has_method("_update_camera"): r.call("_update_camera", 0.0)
		for j in 3:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%d.png" % [_out, tag, i])
	r.set("_look_yaw", keep_yaw)
	r.set("_look_pitch", keep_pitch)
