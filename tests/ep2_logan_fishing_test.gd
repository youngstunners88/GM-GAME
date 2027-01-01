extends Node
## Gate for PROMPT_EPISODE2_LOGAN_FISHING_RETURN_HUGE_FISH_2026-11-28 (skill `ep2-logan-fishing-process`):
##   1. rowing -> fishing is a readable chain (blades lift, oars ship and stay in view, hands go to the rod lying in the boat, rod up,
##      then a real cast: back over the shoulder, snap forward, the float flies out and lands) - no oar teleport, no rod pop-in;
##   2. fishing -> rowing is the same chain backwards;
##   3. on the return from the ridge (after day-88) Logan is already fishing and stays fishing (never reset to rowing or the shore);
##   4. a huge fish jumps over his head with two splashes when Lil Blunt has him in view - once per visit, not on every camera wiggle -
##      and he is still fishing afterwards;
##   5. the player never fishes (no fish prompt, no fish in the purse);
##   6. he sings his boat song once each time he rows, on the stroke, from the boat, with his own mouth, and breaks off for any spoken line.
## Measured on the real skiff GLB, the supplied Logan rig and the real lake chamber; nothing is asserted from the constants it set.
const LAKE := preload("res://src/episode2/chamber/logans_lake.tscn")
const DT := 1.0 / 30.0
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failures += 1
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])


func _lake(after: bool) -> LogansLakeChamber:
	var c: LogansLakeChamber = LAKE.instantiate() as LogansLakeChamber
	c.handoff = {"after_day88": after}
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(Ep2ArmoryState.new())
	c.setup(0, [], 0)
	return c


func _advance(c: LogansLakeChamber, seconds: float) -> void:
	for i in int(seconds / DT): c.step(DT)


func _until(c: LogansLakeChamber, cond: Callable, max_seconds: float) -> bool:
	for i in int(max_seconds / DT):
		if cond.call(): return true
		c.step(DT)
	return cond.call()


## Look straight at the boat from where he stands (yaw and pitch toward Logan).
func _look_at_boat(c: LogansLakeChamber, b: Ep2LoganSkiff) -> void:
	var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
	var to: Vector3 = b.boat.global_position + Vector3(0, 1.0, 0) - eye
	c._look_yaw = atan2(to.x, to.z)
	c._look_pitch = atan2(to.y, Vector2(to.x, to.z).length())


func _ready() -> void:
	await get_tree().process_frame
	await test_logan_skiff_row_to_fish_settle_is_readable_chain()
	await test_logan_skiff_return_from_ridge_already_fishing()
	await test_logan_lake_huge_fish_jumps_once_with_splash()
	await test_logan_sings_while_he_rows_and_gives_way_to_speech()
	print("LOGAN_FISHING: ", "ALL PASS" if failures == 0 else "%d FAIL" % failures, " (", checks, " checks)")
	get_tree().quit(0 if failures == 0 else 1)


func test_logan_skiff_row_to_fish_settle_is_readable_chain() -> void:
	# Arrange: first visit, the shipment launched, Logan walks to his boat and rows
	var c := _lake(false)
	await get_tree().process_frame
	var b: Ep2LoganSkiff = c._skiff
	check("skiff art is mounted", b != null and b.ready_art)
	if b == null or not b.ready_art:
		c.queue_free(); return
	check("the rod lies in the moored boat from the start (picked up later, never conjured)", b._rod.visible and b._rod_raise == 0.0 and not b.line_visible())
	c.armory.purchase_river_gear("btc")
	c._player_pos = c.STAGING_MARK + Vector3(-1, 0, 0)
	c._advance_to(c.Beat.STAGE)
	c._look_yaw = PI * 0.5
	c.start_rig()
	# H6: he leans the Shipment in himself (no scripted shot)
	c.set_move_input(Vector2(0, 1))
	_until(c, func(): return c.push_state() == c.Push.SHOVED or c.staging_complete(), 12.0)
	c.set_move_input(Vector2.ZERO)
	check("Logan rows out", _until(c, func(): return b.state == b.State.ROW, 40.0))
	var adrift := 0.0
	check("the rod stays visible, stowed, the whole row", b._rod.visible and b._rod_raise == 0.0)
	var at: Vector3 = b.boat.position
	var way := Vector3.ZERO
	var jolt := 0.0
	var slide := 0.0
	var fastest := 0.0
	var slowest := INF
	var in_ramp := 0
	for i in int(20.0 / DT):                                 # the weight of the boat: she gathers way, runs on, and goes where she points
		c.step(DT)
		adrift = maxf(adrift, b.bobber_world().distance_to(b.rod_tip_world()))
		var now: Vector3 = (b.boat.position - at) / DT * Vector3(1, 0, 1)
		at = b.boat.position
		jolt = maxf(jolt, (now - way).length() / DT)
		way = now
		for o in 2:
			for k in 11:
				var p: Vector3 = b.to_local(b.oars[o].global_position.lerp(b.blades[o].global_position, k / 10.0))
				if p.x < c.CARGO_RAMP_END.x + .1 and absf(p.z - c.CARGO_RAMP_END.z) < .95: in_ramp += 1
		var ahead: Vector3 = b.boat.basis.z * Vector3(1, 0, 1)
		if way.length() > .1: slide = maxf(slide, rad_to_deg(way.angle_to(ahead)))
		if i > int(8.0 / DT):
			fastest = maxf(fastest, way.length()); slowest = minf(slowest, way.length())
	check("the float goes with the rod, it never hangs in the air by the dock", adrift < .1, "%.2f m from the tip" % adrift)
	check("the boat gathers way instead of starting at full speed", jolt < 1.5, "%.2f m/s2" % jolt)
	check("she goes where her bow points, never sideways", slide < 15.0, "%.1f degrees" % slide)
	check("no oar goes through the cargo ramp", in_ramp == 0, str(in_ramp))
	check("each stroke drives her and she runs on between them", fastest - slowest > .12 and slowest > .15, "%.2f .. %.2f m/s" % [slowest, fastest])
	_until(c, func(): return b.state == b.State.SETTLE, 30.0)
	# Act: trace the settle frame by frame
	var oars_hidden := false
	var rod_hidden := false
	var max_tip_step := 0.0
	var max_oar_step := 0.0
	var max_palm_step := 0.0
	var line_early := false
	var t_line := -1.0
	var t_bobber_down := -1.0
	var t := 0.0
	var start_contact := 0.0
	for j in 2: start_contact = maxf(start_contact, b.palm_position("Left" if j == 0 else "Right").distance_to(b.grips[j].global_position))
	var tip: Vector3 = b.rod_tip_world()
	var oar_rot: Array = [b.oars[0].rotation, b.oars[1].rotation]
	var palms: Array = [b.palm_position("Left"), b.palm_position("Right")]
	var order_ok := true
	while b.state == b.State.SETTLE and t < 10.0:
		c.step(DT); t += DT
		for o in b.oars: if not o.visible: oars_hidden = true
		if not b._rod.visible: rod_hidden = true
		var nt: Vector3 = b.rod_tip_world()
		max_tip_step = maxf(max_tip_step, nt.distance_to(tip)); tip = nt
		for k in 2:
			max_oar_step = maxf(max_oar_step, (b.oars[k].rotation - oar_rot[k]).length()); oar_rot[k] = b.oars[k].rotation
			var p: Vector3 = b.palm_position("Left" if k == 0 else "Right")
			max_palm_step = maxf(max_palm_step, p.distance_to(palms[k])); palms[k] = p
		if b.line_visible() and b._rod_raise < .999: line_early = true
		if b._hand_blend > .01 and b.oars[0].rotation.y != 0.0 and absf(absf(b.oars[0].rotation.y) - b.SHIP_YAW) > .02: order_ok = false
		if b._rod_raise > .01 and b._hand_blend < .999: order_ok = false
	# the cast itself: he is in the fishing state, both hands on the rod, the float hanging from the tip
	check("he settles into the fishing idle with nothing cast yet", b.state == b.State.FISH and b.casts == 0 and b._cast < 1.0)
	var back := -INF
	var front := INF
	var flight := 0.0
	var top := -INF
	var cast_palm := 0.0
	while b._cast < 1.0 and t < 14.0:
		c.step(DT); t += DT
		var tip_in: Vector3 = b.boat.to_local(b.rod_tip_world())
		back = maxf(back, tip_in.z); front = minf(front, tip_in.z)
		if b._flying:
			if t_line < 0.0: t_line = t
			flight += DT
			top = maxf(top, b.bobber_world().y)
		for j in 2: cast_palm = maxf(cast_palm, b.palm_position("Left" if j == 0 else "Right").distance_to(b._fish_grips[j].global_position))
	t_bobber_down = t
	var out: Vector3 = b.boat.to_local(b.bobber_world())
	print("SETTLE tip_step=", max_tip_step, " oar_step=", max_oar_step, " palm_step=", max_palm_step, " line=", t_line, " down=", t_bobber_down, " total=", t)
	# Assert
	check("palms start the settle on the oar grips", start_contact < .04, "%.3f" % start_contact)
	check("oars never vanish while he settles to fish", not oars_hidden)
	check("the rod never vanishes or pops in", not rod_hidden)
	check("each step finishes before the next starts (ship -> hands -> rod up -> cast)", order_ok)
	check("the line only goes out once the rod is up", not line_early)
	check("he swings the rod back over his shoulder, then forward", back > .3 and front < -2.0, "tip z %.2f .. %.2f" % [back, front])
	check("the float really flies: about a second in the air, in an arc", flight > .8 and flight < 1.6 and top > 1.5, "%.2f s, top %.2f" % [flight, top])
	check("it lands well out on the water", out.z < -5.5 and absf(b.bobber_world().y - b.WATER_Y) < .08, str(out))
	check("both hands stay on the rod through the cast", cast_palm < .04, "%.3f" % cast_palm)
	check("that was one cast", b.casts == 1)
	check("the rod tip moves smoothly (no teleport frame)", max_tip_step < .25, "%.3f m/frame" % max_tip_step)
	check("the oars swing in smoothly (no teleport frame)", max_oar_step < .12, "%.3f rad/frame" % max_oar_step)
	check("the hands travel from oars to rod (no snap)", max_palm_step < .2, "%.3f m/frame" % max_palm_step)
	_until(c, func(): return b.is_fishing_settled(), 4.0)
	check("he settles into the fishing idle", b.state == b.State.FISH and b.is_fishing_settled())
	var contact := 0.0
	var blade_low := INF
	for i in 60:
		c.step(DT)
		for j in 2:
			contact = maxf(contact, b.palm_position("Left" if j == 0 else "Right").distance_to(b._fish_grips[j].global_position))
			blade_low = minf(blade_low, b.blades[j].global_position.y)
	check("both palms hold the raised rod", contact < .04, "%.3f" % contact)
	check("shipped oars stay in the boat and out of the water", b.oars[0].visible and b.oars[1].visible and blade_low > b.WATER_Y + .03, "blade y %.2f" % blade_low)
	check("rod, line and bobber are out while he fishes", b._rod.visible and b.line_visible() and b._bobber.visible)
	# a bite: the float goes under, he strikes and reels it back to the tip, then casts again
	var under := 0.0
	var reeled := INF
	var fought := false
	while b.casts < 2 and t < 60.0:
		c.step(DT); t += DT
		under = maxf(under, b.WATER_Y - b.bobber_world().y)
	check("the float is pulled under by a bite", under > .1, "%.2f m" % under)
	while b.state == b.State.FISH and t < 90.0:
		c.step(DT); t += DT
		if b._fish_c > b.REEL_AT:
			reeled = minf(reeled, b.bobber_world().distance_to(b.rod_tip_world()))
			fought = fought or b._hooked.visible
	check("he strikes and reels the line in to the tip", reeled < .7, "%.2f m" % reeled)
	check("he casts again, and the second time something is on the hook", b.casts == 2 and fought)
	# reverse chain
	_until(c, func(): return b.state == b.State.UNSETTLE, 40.0)
	var reverse_hidden := false
	var reverse_tip := 0.0
	tip = b.rod_tip_world()
	t = 0.0
	while b.state == b.State.UNSETTLE and t < 10.0:
		c.step(DT); t += DT
		for o in b.oars: if not o.visible: reverse_hidden = true
		if not b._rod.visible: reverse_hidden = true
		reverse_tip = maxf(reverse_tip, b.rod_tip_world().distance_to(tip)); tip = b.rod_tip_world()
	check("fishing -> rowing plays the chain backwards (reel in, rod down, oars out) over seconds", t > 4.5 and not reverse_hidden and reverse_tip < .25, "%.1f s" % t)
	c.step(DT)
	check("the float is at the tip again as he rows on", b.bobber_world().distance_to(b.rod_tip_world()) < .1)
	check("he rows on with the rod stowed and the line in", b.state == b.State.ROW and b._rod_raise == 0.0 and not b.line_visible())
	c.queue_free()
	await get_tree().process_frame


func test_logan_skiff_return_from_ridge_already_fishing() -> void:
	# Arrange: the session comes back from the ridge after day-88
	var c := _lake(true)
	await get_tree().process_frame
	var b: Ep2LoganSkiff = c._skiff
	if b == null or not b.ready_art:
		check("skiff art is mounted on the return", false); c.queue_free(); return
	# Assert: fishing at once, not frozen rowing, not on the shore, not a T-pose
	check("on the return from the ridge Logan is already out fishing", b.state == b.State.FISH and b.is_fishing_settled() and b.hold_fishing)
	check("...rod up, line in the water, oars shipped in view", b._rod.visible and b.line_visible() and b.oars[0].visible and b.oars[1].visible and not b._rope.visible)
	check("...seated in the boat (not standing on the shore mark)", b.seat_error() < .02 and c._logan.global_position.distance_to(c.LOGAN_MARK) > 5.0, "seat %.3f" % b.seat_error())
	var contact := 0.0
	for j in 2: contact = maxf(contact, b.palm_position("Left" if j == 0 else "Right").distance_to(b._fish_grips[j].global_position))
	check("...hands on the rod (not empty hands)", contact < .04, "%.3f" % contact)
	# Act: a long visit
	_advance(c, 70.0)
	check("he is still fishing after a minute (never resets to rowing), and has cast again", b.state == b.State.FISH and b.casts >= 3, "%d casts" % b.casts)
	_until(c, func(): return b.is_fishing_settled(), 12.0)
	check("the bobber sits on the water", absf(b.bobber_world().y - b.WATER_Y) < .08, "y %.3f" % b.bobber_world().y)
	c._on_setup()
	check("a reload of the return keeps him fishing", b.state == b.State.FISH and b.hold_fishing)
	c.queue_free()
	await get_tree().process_frame


func test_logan_lake_huge_fish_jumps_once_with_splash() -> void:
	# Arrange: back from the ridge, Logan fishing; Lil Blunt on the shore path, looking away
	var c := _lake(true)
	await get_tree().process_frame
	var b: Ep2LoganSkiff = c._skiff
	if b == null or not b.ready_art or c._fish_gag == null:
		check("fish gag is built with the skiff", false); c.queue_free(); return
	c._player_pos = Vector3(-7.0, 0, 30.0)
	c._look_yaw = PI; c._look_pitch = 0.0
	_until(c, func() -> bool: return not c._meeting.is_open(), 30.0)          # Logan has his say first
	_until(c, func() -> bool: return b.is_fishing_settled(), 12.0)
	check("no fish while Logan is out of view", not c.fish_gag_fired)
	# Act: he looks at Logan
	_look_at_boat(c, b)
	check("Logan's boat is in clear view from the path", c.fish_gag_in_view())
	var head: Vector3 = b.head_local()
	var leaned := false
	var fired_at := -1.0
	var t := 0.0
	while t < 6.0:
		c.step(DT); t += DT
		_look_at_boat(c, b)
		if c.fish_gag_fired and fired_at < 0.0: fired_at = t
		if absf(b._lean) > .12: leaned = true
	var g: Ep2LakeFishGag = c._fish_gag
	var peak: Vector3 = g.peak_reached
	print("FISH_GAG fired_at=", fired_at, " peak=", peak, " head=", head, " splashes=", g.splashes)
	# Assert
	check("the huge fish jumps once he has Logan in view (after a short settle, not instantly)", fired_at >= c.FISH_GAG_LOOK - DT and fired_at < 2.0, "%.2f s" % fired_at)
	check("it is comedy-scale (longer than Logan is tall)", g.LENGTH >= 2.4)
	check("its arc goes over Logan's head, close (a near miss)", peak.y - head.y > .4 and peak.y - head.y < 1.6 and Vector2(peak.x - head.x, peak.z - head.z).length() < .7, "clear %.2f m" % (peak.y - head.y))
	check("splash on the way out and on the belly-flop", g.splashes == 2)
	check("the splashes throw real water (particles + rings)", g.find_children("FishSplash", "CPUParticles3D", true, false).size() >= 1 or g.find_children("FishSplashRing", "", true, false).size() >= 1)
	check("Logan flinches", leaned)
	_until(c, func(): return b.is_fishing_settled(), 12.0)
	check("...and is still fishing after", b.state == b.State.FISH and b.is_fishing_settled() and not g.fish.visible)
	# camera wiggles: look away and back several times
	for k in 4:
		c._look_yaw = PI; _advance(c, 1.0)
		_look_at_boat(c, b); _advance(c, 1.5)
	check("one-shot per visit: wiggling the camera never re-fires it", g.splashes == 2 and not g.is_playing())
	var lake_src: String = FileAccess.get_file_as_string("res://src/episode2/chamber/logans_lake.gd").to_lower()
	check("the player never fishes: no fish prompt, no catch, no fish in the Tabs/purse", not lake_src.contains("fish [e]") and not lake_src.contains("catch_fish") and not lake_src.contains("purse_add(\"fish") and not c.has_method("catch_fish"))
	c._on_setup()
	check("a new visit re-arms the gag", not c.fish_gag_fired)
	c.queue_free()
	await get_tree().process_frame


## The steps here run faster than the sound, so a line still in the announcer slot is ended by hand.
func _end_spoken_line() -> void:
	if AudioManager._voice_player != null: AudioManager._voice_player.stop()


func _talking_mouths() -> Array:
	var out: Array = []
	for m in Ep2Mouth._all:
		if m.is_talking(): out.append("%s:%s" % [m.who, m.line])
	return out


func test_logan_sings_while_he_rows_and_gives_way_to_speech() -> void:
	# Arrange: the shipment is gone, Lil Blunt is on the shore path, somebody is still talking as Logan takes the oars
	var c := _lake(false)
	await get_tree().process_frame
	var b: Ep2LoganSkiff = c._skiff
	if b == null or not b.ready_art:
		check("skiff art is mounted for the song", false); c.queue_free(); return
	_end_spoken_line()
	c._staged = true
	c._player_pos = Vector3(-9, 0, 30)
	var early := false
	for i in int(40.0 / DT):
		if b.state == b.State.ROW: break
		c.step(DT); early = early or b.is_singing()
	check("he does not sing on the dock or getting in", b.state == b.State.ROW and not early)
	c._talk_t = 4.0
	_advance(c, 3.5)
	check("he waits while somebody is talking", not b.is_singing())
	# Act: the talk ends
	check("then he starts, still rowing", _until(c, func(): return b.is_singing(), 4.0) and b.state == b.State.ROW)
	check("the take is his boat song", b._voice.stream == Ep2TownVoiceBank.stream(b.SONG) and Ep2TownVoiceBank.LINES[b.SONG]["speaker"] == "logan")
	check("it ends before he ships the oars", b._rowing_t + b._voice.stream.get_length() <= b.ROW_SECONDS, "%.1f + %.1f s" % [b._rowing_t, b._voice.stream.get_length()])
	_advance(c, b.SONG_LEAD)
	var off: float = minf(b.stroke_phase, 1.0 - b.stroke_phase) * b.STROKE_SECONDS
	check("his first word lands as the blades go in", off < .1, "%.2f s off" % off)
	_advance(c, 3.0)
	check("the song comes from the man in the moving boat", b._voice.global_position.distance_to(b.boat.to_global(b.head_local())) < .15)
	for m in Ep2Mouth._all: m.tick(.4)
	check("his mouth sings it, and nobody else's", _talking_mouths() == ["logan:" + b.SONG], str(_talking_mouths()))
	check("his mouth has the song's own track", Ep2LipTracks.LINES.has(b.SONG) and Ep2Mouth.track_for(b.SONG, b._voice.stream) == Ep2LipTracks.track(b.SONG))
	# Act: a story line in the middle of it
	c._say("LOGAN: Easy. Keep the staging bank secure.", 2.5)
	check("he breaks off the moment a line is spoken", not b.is_singing())
	await get_tree().create_timer(b.SONG_FADE + .2).timeout
	check("the song is silent under the line", not b._voice.playing and AudioManager.is_voice_playing())
	check("his mouth says the line now", _talking_mouths() == ["logan:logan_easy"], str(_talking_mouths()))
	var again := false
	while b.state == b.State.ROW: c.step(DT); again = again or b.is_singing()
	check("he does not start over in the same row", not again)
	# Act: the next time he rows
	_until(c, func(): return b.state == b.State.UNSETTLE, 90.0)
	var fishing_silent: bool = not b.is_singing()
	_end_spoken_line()
	check("silent all the while he fishes, and he sings again the next time he rows", fishing_silent and _until(c, func(): return b.is_singing(), 12.0) and b.state == b.State.ROW)
	b._voice.stop()
	while b.state == b.State.ROW: c.step(DT); again = again or b.is_singing()
	check("once for each time he rows, never a loop", not again)
	# Act: called ashore in the middle of a song
	_until(c, func(): return b.is_singing(), 120.0)
	var sang: bool = b.is_singing()
	b.call_ashore()
	b.advance(DT, false)
	check("called ashore, he stops singing and comes", sang and not b.is_singing() and b.state == b.State.ROW_HOME)
	c.queue_free()
	await get_tree().process_frame
