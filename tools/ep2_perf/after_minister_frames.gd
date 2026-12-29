extends Node
## Frame times round Mike Dean's last word: the real session, the player walking out of the office. One row a second, then the worst frames.
## GM_AFTER_S = seconds watched after the last word.
var _s: Ep2SessionRoot


func _ready() -> void:
	GameManager.personal_armory = {}
	_s = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(_s)
	_s.configure([{"chamber": "gold_town"}, {"chamber": "lake_trail"}], false)
	_s._enter_chamber()
	var town: GoldTownChamber = _s.get_active() as GoldTownChamber
	for i in 30:
		await get_tree().process_frame
	# GM_VISIT=1 is his first talk with him, straight after the ride in; by the second the woods behind the town are standing
	var first: bool = OS.get_environment("GM_VISIT") == "1"
	var beat: int = GoldTownChamber.Beat.OFFICE if first else GoldTownChamber.Beat.MINISTER2
	var lines: Array = GoldTownChamber.MINISTER1_LINES.slice(4) if first else GoldTownChamber.MINISTER2_LINES
	var guard := 6000 if first else 0
	while guard < 6000 and (_s._ww_node != null or _s._needs_world_woods()):
		guard += 1
		_s._drive_world_woods(40.0)
		await get_tree().process_frame
	town._player_pos = Ep2GoldTown.local_to_world("Bldg_Certificates", GoldTownChamber.OFFICE_SPOT)
	town._advance_to(beat)
	town._minister2_said = true
	town._start_show(town._caption_steps(lines) + [{"do": "call", "fn": town.release_look}], false)
	var rows: Array = []
	var inv: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Certificates")).affine_inverse()
	var last := Time.get_ticks_usec()
	var after := -1.0
	var was := "-"
	var talk := 0.0
	var built_at := -1.0
	var before: Array = []
	var span: float = maxf(4.0, float(OS.get_environment("GM_AFTER_S")))
	while after < span:
		var inside: bool = (inv * town.get_player_position()).z < 0.8
		var out: Vector3 = Ep2GoldTown.door_world("Bldg_Certificates", 14.0)
		if after >= 0.0:
			var d: Vector3 = (Ep2GoldTown.door_world("Bldg_Certificates", 2.2) if inside else out) - town.get_player_position()
			town._look_yaw = atan2(d.x, d.z)
			town.set_move_input(Vector2(0.0, 1.0) if d.length() > 1.0 else Vector2.ZERO)
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var ms := float(now - last) / 1000.0
		last = now
		if town._beat == beat:
			before.append(ms)
			talk += ms / 1000.0
			if _s.is_prebuilt("lake_trail") and built_at < 0.0: built_at = talk
			continue
		if after < 0.0:
			after = 0.0
		var step := "-"
		if is_instance_valid(_s._pb_node):
			var n: Node = _s._pb_node
			step = str((n._pb_steps[n._pb_i] as Callable).get_method()) if n._pb_i < n._pb_steps.size() else "looks"
			if _s.is_prebuilt("lake_trail"): step = "built"
		rows.append([ms, after, step if step == was else "%s -> %s" % [was, step], inside])
		was = step
		after += ms / 1000.0
	print("walked %.1f m from the counter" % town.get_player_position().distance_to(Ep2GoldTown.local_to_world("Bldg_Certificates", GoldTownChamber.OFFICE_SPOT)))
	print("TALK    %.1f s, trail built at %.1f s of it  %s" % [talk, built_at, _sum(before)])
	for sec in int(span):
		var part: Array = rows.filter(func(r): return int(r[1]) == sec)
		print("AFTER %2d s  %s  inside=%s step=%s" % [sec, _sum(part.map(func(r): return r[0])), part[0][3] if part else "", part[-1][2] if part else ""])
	rows.sort_custom(func(a, b): return a[0] > b[0])
	for r in rows.slice(0, 30):
		print("   worst %.1f ms at %.2f s  %s" % [r[0], r[1], r[2]])
	get_tree().quit()


func _sum(a: Array) -> String:
	if a.is_empty(): return "none"
	var b := a.duplicate()
	b.sort()
	var t := 0.0
	for x in b: t += x
	return "frames %d mean %.1f p95 %.1f max %.1f ms, over 33: %d" % [b.size(), t / b.size(), b[int(b.size() * 0.95)], b[-1], b.filter(func(x): return x > 33.0).size()]
