extends Node
## Gate for H14 (founder 2026-12-13): "Lil Blunt needs to respond to getting shot whether it is by bears or anyone."
## Ep2HitReaction (src/episode2/chamber/ep2_hit_reaction.gd) is the one shared reaction; Ep2Interlude.react_to_hit plays it.
## Proves: the view is kicked AWAY from the source and is back within 0.4 s, the weapon stays in his hands, the HUD cue points the
## right way, grunts rotate and never repeat back-to-back, a claw staggers and shoves him away, a bow draw is spoiled by a round,
## a blocked / in-cover round is a near miss with no heart and no grunt, and EVERY hurt path of every Ep2Interlude room calls it.
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	_unit()
	_static_every_hurt_path()
	_room()
	print("EP2_HIT_REACTION: ALL PASS" if failures == 0 else "EP2_HIT_REACTION: FAILED %d" % failures)
	get_tree().quit(0 if failures == 0 else 1)


func _settle(r: Ep2HitReaction, seconds: float) -> float:
	var peak: float = 0.0
	for i in roundi(seconds * 60.0):
		r.step(1.0 / 60.0)
		peak = maxf(peak, absf(r.yaw) + absf(r.pitch))
	return peak


func _unit() -> void:
	# looking down +z (yaw 0); +x is his LEFT in this convention (yaw grows toward +x)
	var r := Ep2HitReaction.new()
	var out: Dictionary = r.hit("bullet", 0.0, Vector3.ZERO, Vector3(20, 1.5, 5))
	check("a hit from the left reports the left on the HUD cue", r.hud_angle > 0.3 and r.arc_t > 0.0, "angle=%.2f" % r.hud_angle)
	for i in 5:
		r.step(1.0 / 60.0)
	check("a hit from the left turns the view right (away) and lifts it", r.yaw < -0.01 and r.pitch > 0.01, "yaw=%.3f pitch=%.3f" % [r.yaw, r.pitch])
	check("the weapon is jolted", r.jolt > 0.2 and r.weapon_offset().y < -0.005)
	check("a bullet has an impact sound, a grunt and spoils a draw", str(out["sfx"]) != "" and str(out["grunt"]).begins_with("vo_hurt") and bool(out["spoil"]))
	check("a bullet staggers him", r.speed_scale() < 1.0)
	var t: float = 5.0 / 60.0
	while r.is_active() and t < 2.0:
		r.step(1.0 / 60.0)
		t += 1.0 / 60.0
	check("the view and the weapon are back at rest within 0.4 s", t <= 0.4, "%.2f s" % t)
	check("the stagger is short", r.speed_scale() == 1.0)
	# a hit from the right turns the view left
	var r2 := Ep2HitReaction.new()
	r2.hit("arrow", 0.0, Vector3.ZERO, Vector3(-20, 1.5, 5))
	r2.step(4.0 / 60.0)
	check("a hit from the right turns the view left", r2.yaw > 0.005 and r2.hud_angle < -0.3)
	# a hit from behind throws the head forward
	var r3 := Ep2HitReaction.new()
	r3.hit("bullet", 0.0, Vector3.ZERO, Vector3(0.5, 1.5, -20))
	r3.step(4.0 / 60.0)
	check("a hit from behind throws the head forward and the cue points behind", r3.pitch < 0.0 and absf(r3.hud_angle) > 2.8)
	# a claw: bigger, shoves him away from the bear, staggers
	var r4 := Ep2HitReaction.new()
	var before: float = 0.0
	var pos := Vector3.ZERO
	r4.hit("claw", 0.0, pos, Vector3(0, 1.2, 1.5))        # the bear right in front
	for i in 30:
		pos += r4.step(1.0 / 60.0)
	check("a claw shoves him 0.6-1.0 m straight away from the bear", pos.z < -0.6 and pos.z > -1.0 and absf(pos.x) < 0.01, str(pos))
	r4.hit("claw", 0.0, Vector3.ZERO, Vector3(0, 1.2, 1.5))
	var claw_peak: float = _settle(r4, 0.1)
	var r5 := Ep2HitReaction.new()
	r5.hit("arrow", 0.0, Vector3.ZERO, Vector3(0, 1.2, 15))
	check("a claw rocks him harder than an arrow", claw_peak > _settle(r5, 0.1) * 1.5)
	check("an arrow graze keeps a bow draw", not bool(Ep2HitReaction.CAUSES["arrow"]["spoil"]))
	# grunts: rate-limited, rotated, never the same take twice running
	var g := Ep2HitReaction.new()
	var first: String = str(g.hit("bullet", 0.0)["grunt"])
	var burst: String = str(g.hit("bullet", 0.0)["grunt"])
	check("a burst of hits is one cry, not a stutter", first != "" and burst == "")
	for i in 7:
		g.step(1.3)
		g.hit("arrow", 0.0)
	var repeats: int = 0
	for i in range(1, g.grunts.size()):
		if g.grunts[i] == g.grunts[i - 1]:
			repeats += 1
	check("grunts rotate through the takes and never repeat back-to-back", g.grunts.size() == 8 and repeats == 0, str(g.grunts))
	# near miss
	var n := Ep2HitReaction.new()
	var nm: Dictionary = n.hit("near_miss", 0.0, Vector3.ZERO, Vector3(10, 1, 10))
	n.step(4.0 / 60.0)
	check("a near miss flinches without a grunt, a cue, a stagger or a hit", str(nm["grunt"]) == "" and n.arc_t == 0.0 and n.speed_scale() == 1.0 \
		and n.hits == 0 and n.near_misses == 1 and absf(n.yaw) + absf(n.pitch) > 0.0)
	# a long web frame never rings the spring
	var w := Ep2HitReaction.new()
	w.hit("claw", 0.0, Vector3.ZERO, Vector3(3, 1, 0))
	w.step(0.25)
	w.step(0.25)
	check("a 250 ms frame does not overshoot or explode", is_finite(w.yaw) and absf(w.yaw) < 0.2 and absf(w.pitch) < 0.2, "yaw=%.3f" % w.yaw)
	w.reset()
	check("reset clears everything", not w.is_active() and w.speed_scale() == 1.0 and w.arc_t == 0.0)


## Every function of an Ep2Interlude room that takes a heart off Lil Blunt must play his reaction. A new hurt path without it fails here.
func _static_every_hurt_path() -> void:
	var dir := "res://src/episode2/chamber/"
	var rooms: int = 0
	var paths: int = 0
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".gd"):
			continue
		var src: String = FileAccess.get_file_as_string(dir + f)
		if not src.contains("extends Ep2Interlude"):
			continue
		rooms += 1
		var funcs: PackedStringArray = src.split("\nfunc ")
		for body in funcs:
			var name: String = body.get_slice("(", 0)
			var lowers: bool = false
			for pat in ["_health -= 1", "_health = maxi(0, _health - 1)", "_health = maxi(0, _health - (_bullet_hearts()", "_health = clampi(_health - 1", "_health -= _bullet_hearts()"]:
				if body.contains(pat):
					lowers = true
			if not lowers:
				continue
			paths += 1
			check("%s %s() plays his hit reaction" % [f, name], body.contains("react_to_hit("))
	check("the hurt paths were found (river cover, lake trail, woods)", rooms >= 5 and paths >= 3, "rooms=%d paths=%d" % [rooms, paths])
	var lake: String = FileAccess.get_file_as_string(dir + "logans_lake.gd")
	check("Logan's shot plays the reaction before he goes over", lake.contains("react_to_hit(\"bullet\""))


func _room() -> void:
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.mark_day88_outflow_started()
	var c: RiverCoverChamber = RIVER.instantiate() as RiverCoverChamber
	if c == null:
		check("the river cover room loads", false)
		return
	add_child(c)
	c.set_physics_process(false)
	c.debug_no_ranged = true
	c.bind_armory(st)
	c.setup(0, [], 0)
	for i in 10:
		c.step(1.0 / 30.0)
	c._player_pos = RiverCoverChamber.MARKER
	c._ground_y = c._player_pos.y
	c._look_yaw = 0.0
	c._look_pitch = 0.0
	c._invuln = 0.0
	var held: String = st.equipped
	var hp: int = c.get_health()
	var src: Vector3 = c._player_pos + Vector3(30, 2, 10)      # off to his left
	c._hurt_player(src, "bullet")
	check("a round takes one heart, as before", c.get_health() == hp - 1, "%d -> %d" % [hp, c.get_health()])
	check("...and plays his reaction", c.hit_reaction.hits == 1 and c.hit_reaction.last_cause == "bullet")
	c.step(1.0 / 30.0)
	var fwd: Vector3 = -c._camera.global_transform.basis.z
	var cam_yaw: float = atan2(fwd.x, fwd.z)
	check("the camera is knocked away from the shooter", cam_yaw < -0.005, "cam yaw %.3f" % cam_yaw)
	check("the HUD cue shows, pointing left", c.get_hud().hit_arc_t > 0.0 and c.get_hud().hit_arc_angle > 0.3)
	check("the weapon is jolted but still in his hands", c.get_viewmodel().hit_offset.length() > 0.001 and st.equipped == held)
	for i in 12:
		c.step(1.0 / 30.0)
	fwd = -c._camera.global_transform.basis.z
	check("the view is back on his aim within 0.4 s", absf(atan2(fwd.x, fwd.z)) < 0.004 and not c.hit_reaction.is_active(), "yaw %.4f" % atan2(fwd.x, fwd.z))
	check("the look itself was never moved (the aim is his)", c._look_yaw == 0.0)
	# one heart left: the heartbeat and the edge pulse
	c._health = 1
	c.step(1.0 / 30.0)
	check("one heart left: his heartbeat is heard and the edge pulses", c._heartbeat != null and c.get_hud().low_health)
	c._health = 3
	c.step(1.0 / 30.0)
	check("healed: the heartbeat stops", c._heartbeat == null and not c.get_hud().low_health)
	# in cover: no heart, a near miss
	c._invuln = 0.0
	c._in_cover = true
	var hits: int = c.hit_reaction.hits
	hp = c.get_health()
	c._hurt_player(src, "bullet")
	check("in cover a round is a near miss: no heart, no grunt", c.get_health() == hp and c.hit_reaction.hits == hits and c.hit_reaction.near_misses >= 1)
	c._in_cover = false
	# a claw: shoved away from the bear through the room's own collision
	c._invuln = 0.0
	c.hit_reaction.reset()
	var at: Vector3 = c._player_pos
	c._hurt_player(at + Vector3(0, 1.2, 1.6), "claw")
	for i in 10:
		c.step(1.0 / 30.0)
	var moved: Vector3 = c._player_pos - at
	check("a claw shoves him back from the bear", moved.z < -0.3, str(moved))
	c.queue_free()
