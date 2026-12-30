extends Node
## F10 gate (founder 2026-12-06, FIX THE SHIT 1): Day-88 on the ridge.
##  - "The men who have Sharps rifles aren't shooting Lil Blunt in the distance": Hammer's long-gun watchers spot him, tell (the
##    glint) and fire from long range; the hit chance falls with distance; the crack comes from the muzzle (3D), with smoke there and
##    a dust puff beside him on a miss, so the shot's origin is obvious; one gun on him at a time keeps it survivable.
##  - "Lil Blunt is hardly able to shoot them until he is up front": scoped Sharps shots at 50 / 100 / 150 m hit a standing man at
##    least 90 % of the time; aimed iron sights hit what the reticle covers at 100 m; so does hip fire.
##  - At pickaxe range the glint is a spark on the barrel and the smoke a wisp, so the man can be seen; far off both keep their size.
##  - "the red flag should rather be the GM logo flag": the Shipment carries the GM logo flag, legible through the Sharps scope.
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")
var failures: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _ready() -> void:
	await _test_player_hits_at_range()
	await _test_watchers_fire_at_range()
	await _test_fight_is_seen_up_close()
	await _test_gm_flag()
	print("EP2_DAY88_RANGE: %s" % ("ALL PASS" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(0 if failures == 0 else 1)


func _room(no_ranged: bool) -> RiverCoverChamber:
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.mark_day88_outflow_started()
	st.purchase_sniper("btc")
	st.purchase_sniper_ammo(10, "btc")
	var c: RiverCoverChamber = RIVER.instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.debug_no_ranged = no_ranged
	c.bind_armory(st)
	c.setup(0, [], 0)
	return c


func _stand(c: RiverCoverChamber, at: Vector3) -> void:
	c._player_pos = at
	c._ground_y = at.y


func _look_at(c: RiverCoverChamber, p: Vector3) -> void:
	var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
	var d: Vector3 = p - eye
	c._look_yaw = atan2(d.x, d.z)
	c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())


## The fraction of `n` rounds from the current aim that land on watcher `w` (the real spread, the real hit capsule).
func _hit_rate(c: RiverCoverChamber, w: Dictionary, n: int) -> float:
	var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
	var hits: int = 0
	for i in n:
		var got: Dictionary = c._watcher_on_ray(eye, _dir(c))
		if not got.is_empty() and got["id"] == w["id"]:
			hits += 1
	return float(hits) / float(n)


func _test_player_hits_at_range() -> void:
	var c: RiverCoverChamber = _room(true)
	await get_tree().process_frame
	var ws: Array = c.get_watchers()
	check("the ridge has its long-gun watchers", ws.size() == RiverCoverChamber.WATCH_POSTS.size(), "%d" % ws.size())
	if ws.is_empty() or c._vm == null:
		check("the room has a held gun to fire", c._vm != null)
		c.queue_free()
		return
	c._rng.seed = 88
	var w: Dictionary = ws[0]
	var folk: Ep2TownFolk = w["folk"]
	var man: Vector3 = folk.global_position
	var chest: Vector3 = man + Vector3(0, float(w["height"]) * 0.62, 0)
	var away: Vector3 = Vector3(1, 0, 0.35).normalized()
	c._moving = false
	var sharps: Ep2Winchester = c.armory.firearm(Ep2ArmoryState.BUFF)
	c.armory.select(Ep2ArmoryState.BUFF)
	c._vm.gun = sharps
	sharps.ads = 1.0
	for d in [50.0, 100.0, 150.0]:
		_stand(c, man + away * d)
		_look_at(c, chest)
		var rate: float = _hit_rate(c, w, 400)
		check("through the Sharps scope a round at %d m hits a standing man >= 90 %% of the time" % int(d), rate >= 0.9, "%.1f %%" % (rate * 100.0))
	var win: Ep2Winchester = c.armory.firearm(Ep2ArmoryState.WIN)
	if win != null:
		c._vm.gun = win
		win.ads = 1.0
		_stand(c, man + away * 100.0)
		_look_at(c, chest)
		var aimed: float = _hit_rate(c, w, 400)
		check("down the iron sights the 1886 hits what the reticle covers at 100 m (>= 55 %)", aimed >= 0.55, "%.1f %%" % (aimed * 100.0))
		_stand(c, man + away * 50.0)
		_look_at(c, chest)
		var aimed50: float = _hit_rate(c, w, 400)
		check("...and at 50 m (>= 85 %)", aimed50 >= 0.85, "%.1f %%" % (aimed50 * 100.0))
		win.ads = 0.0
		var hip: float = _hit_rate(c, w, 400)
		check("from the hip, a round on him at 50 m hits him just as well", hip >= 0.99, "%.1f %%" % (hip * 100.0))
	# the real trigger: one scoped round at 150 m drops him
	c._vm.gun = sharps
	sharps.ads = 1.0
	_stand(c, man + away * 150.0)
	_look_at(c, chest)
	var dropped: bool = false
	for i in 3:
		c._on_player_shot()
		if str(w["state"]) == "dead":
			dropped = true
			break
	check("a scoped round from 150 m drops the watcher through the real shot path", dropped, str(w["state"]))
	c.queue_free()
	await get_tree().process_frame


func _test_watchers_fire_at_range() -> void:
	check("the hit chance falls with distance (close %.2f, 100 m %.2f, 150 m %.2f)" % [_chance(20.0),
		_chance(100.0), _chance(150.0)],
		_chance(20.0) >= 0.25 and _chance(100.0) < _chance(20.0)
		and _chance(150.0) <= 0.12 and _chance(150.0) > 0.0)
	var c: RiverCoverChamber = _room(false)
	await get_tree().process_frame
	var ws: Array = c.get_watchers()
	if ws.is_empty():
		check("watchers exist", false)
		c.queue_free()
		return
	c._rng.seed = 7
	c._beat = RiverCoverChamber.Beat.OVERLOOK
	c._invuln = 0.0
	var w: Dictionary = ws[0]
	var man: Vector3 = (w["folk"] as Node3D).global_position
	var nearest: float = INF
	for o in ws:
		if o != w:
			nearest = minf(nearest, (o["folk"] as Node3D).global_position.distance_to(man))
	var away: Vector3 = Vector3(1, 0, 0.35).normalized()
	var at: Vector3 = man + away * 120.0 + Vector3(0, -6.0, 0)
	_stand(c, at)
	var glint_scale: float = 0.0
	var first_shot_at: float = -1.0
	var smoke: Node3D = null
	var crack: AudioStreamPlayer3D = null
	var dust: Vector3 = Vector3.INF
	var t: float = 0.0
	var health0: int = c._health
	var hurt: int = 0
	var shots_seen: int = 0
	var all_shots: int = 0
	while t < 60.0:
		var h: int = c._health
		c._step_watchers(1.0 / 30.0)
		c._invuln = maxf(0.0, c._invuln - 1.0 / 30.0)
		if c._health < h:
			hurt += 1
			c._health = health0                       # count the hits; never let the test run end in a downing
		t += 1.0 / 30.0
		if str(w["state"]) == "tell":
			glint_scale = maxf(glint_scale, (w["glint"] as Node3D).scale.x)
		all_shots = 0
		for o in c._gunmen():
			all_shots += int(o.get("shots", 0))
		if int(w.get("shots", 0)) > shots_seen:
			shots_seen = int(w.get("shots", 0))
			if first_shot_at < 0.0:
				first_shot_at = t
			for n in c._visuals.get_children():
				if n.name.begins_with("WatcherShot"):
					crack = n as AudioStreamPlayer3D
				elif n.name.begins_with("WatcherMuzzleSmoke"):
					smoke = n as Node3D
			if (w.get("fx_dust", Vector3.INF) as Vector3).is_finite():
				dust = w["fx_dust"]
	var muzzle: Vector3 = w.get("fx_muzzle", Vector3.INF)
	check("a long-gun watcher fires at Lil Blunt 120 m away (was: only inside 34 m)", shots_seen >= 2, "%d shots in 60 s, first at %.1f s" % [shots_seen, first_shot_at])
	check("...with a tell first: he holds the aim >= 1.5 s at that range", _tell(120.0) >= 1.5, "%.2f s" % _tell(120.0))
	check("...and the glint is big enough to read at range (scale >= 4)", glint_scale >= 4.0, "%.1f" % glint_scale)
	check("the crack is heard from his muzzle (3D, carries 300 m+)", crack != null and muzzle.is_finite() and crack.position.distance_to(muzzle) < 0.05
		and crack.max_distance >= 300.0 and crack.stream != null, str(crack.position if crack else "none"))
	check("smoke hangs at his muzzle", smoke != null and smoke.position.distance_to(muzzle) < 0.05)
	var dust_d: float = Vector2(dust.x - at.x, dust.z - at.z).length() if dust.is_finite() else INF
	check("a miss kicks up dust beside Lil Blunt (0.5 .. 2.5 m from him)", dust_d >= 0.5 and dust_d <= 2.5, "%.2f m" % dust_d)
	# survivable: standing still in the open, the hits a minute he can EXPECT (each round's own hit chance at its range, summed; one seeded
	# run is one sample of the dice) stay under 2.5 - and the rolls he actually took stay in reach of that
	var expected: float = 0.0
	for o in c._gunmen():
		expected += float(o.get("expected_hits", 0.0))
	check("it stays survivable in the open at 120 m: under 2.5 expected hits a minute standing still (3-heart cap, cover nearby)",
		expected < 2.5 and hurt <= int(ceil(expected * 2.0)) + 1, "%.2f expected, %d taken, %d rounds" % [expected, hurt, all_shots])
	# one gun on him at a time: never two watchers telling at once
	var two: bool = false
	for i in ws.size():
		(ws[i]["folk"] as Node3D).global_position = at + Vector3(10.0 * i, 0, 40.0)
	for k in 30 * 30:
		c._step_watchers(1.0 / 30.0)
		c._health = health0
		var telling: int = 0
		for o in ws:
			if str(o["state"]) == "tell":
				telling += 1
		if telling > 1:
			two = true
	check("one gun on him at a time: two watchers never aim together", not two)
	c.queue_free()
	await get_tree().process_frame


## One gunman's aim and round at `d` metres: how wide the glint and a smoke puff look from Lil Blunt's eye, in degrees, and their own sizes.
func _seen_at(c: RiverCoverChamber, w: Dictionary, d: float) -> Dictionary:
	var folk: Node3D = w["folk"]
	for o in c._gunmen():
		o["cool"] = 99.0
		o["state"] = "watch"
	w["look_t"] = 0.0
	w["cool"] = 0.0
	c._watch_gap = 0.0
	_stand(c, folk.global_position + Vector3(0, 0, -d))
	var eye: Vector3 = c._player_pos + Vector3(0, c.eye_height, 0)
	var got: Dictionary = {"glint": 0.0, "scale": 0.0, "puff": 0.0, "size": 0.0, "off": INF}
	var shots: int = int(w.get("shots", 0))
	for i in 150:
		w["look_t"] = 1.0                                # the line of sight is not what is measured here
		w["sees"] = true
		c._step_watchers(1.0 / 30.0)
		c._health = 3
		var glint: MeshInstance3D = w["glint"]
		if str(w["state"]) == "tell" and glint.visible:
			got["scale"] = glint.global_basis.get_scale().x
			got["off"] = _off_the_barrel(w["folk"], glint.global_position)
			got["glint"] = maxf(got["glint"], _degrees((glint.mesh as SphereMesh).radius * 2.0 * float(got["scale"]), eye.distance_to(glint.global_position)))
		if int(w.get("shots", 0)) > shots:
			var smoke: CPUParticles3D = null
			for n in c._visuals.get_children():
				if n.name.begins_with("WatcherMuzzleSmoke"):
					smoke = n
			if smoke != null:
				got["size"] = (smoke.mesh as QuadMesh).size.x        # the drawn size: particle billboards ignore the particle's own scale
				got["puff"] = _degrees(got["size"], eye.distance_to(w["fx_muzzle"]))
				smoke.free()
			break
	return got


## How wide a raft man's glint is, in metres, while he aims at Lil Blunt `d` metres away.
func _raft_glint_at(c: RiverCoverChamber, m: Dictionary, d: float) -> float:
	for o in c._gunmen() + c.get_raiders():
		o["state"] = "ride" if o.has("raft") else "watch"
	m["cool"] = 0.0
	_stand(c, (m["folk"] as Node3D).global_position + Vector3(d, 0, 0))
	for i in 3:
		c._step_raider(m, 1.0 / 30.0)
	var glint: MeshInstance3D = m["glint"]
	return (glint.mesh as SphereMesh).radius * 2.0 * glint.global_basis.get_scale().x if glint.visible and str(m["state"]) == "tell" else 0.0


## How far `at` is from the front end of the rifle he is aiming, measured on the model itself.
func _off_the_barrel(folk: Ep2TownFolk, at: Vector3) -> float:
	var best: float = INF
	for held in [Ep2HammerLoadout.HELD_WIN, Ep2HammerLoadout.HELD_SHARPS]:
		for wrap in folk.model.find_children(held, "Node3D", true, false):
			if String(wrap.get_parent().name).to_lower() != "draw":
				continue
			var tip: float = -INF
			for m in wrap.find_children("*", "MeshInstance3D", true, false):
				tip = maxf(tip, ((wrap as Node3D).global_transform.affine_inverse() * (m as MeshInstance3D).global_transform * (m as MeshInstance3D).mesh.get_aabb()).end.z)
			best = minf(best, at.distance_to((wrap as Node3D).to_global(Vector3(0, 0, tip))))
	return best


func _degrees(wide: float, off: float) -> float:
	return rad_to_deg(2.0 * atan(wide * 0.5 / maxf(off, 0.01)))


func _test_fight_is_seen_up_close() -> void:
	var c: RiverCoverChamber = _room(false)
	await get_tree().process_frame
	c._beat = RiverCoverChamber.Beat.OVERLOOK
	c._rng.seed = 7
	for w in [c.get_watchers()[0], c.get_watchers()[1], c.get_wood_men()[0]]:
		if w.has("wood"):
			w["hide"] = (w["folk"] as Node3D).global_position
			w["open"] = w["hide"]
		var near: Dictionary = _seen_at(c, w, 1.7)
		check("%s at 1.7 m: his glint is a spark, not a ball (0 .. 3 degrees wide)" % w["id"], near["glint"] > 0.0 and near["glint"] <= 3.0, "%.1f" % near["glint"])
		check("...on the end of his barrel (within 2 cm)", near["off"] <= 0.02, "%.3f m" % near["off"])
		check("...and a puff of his smoke leaves him in view (0 .. 10 degrees wide)", near["puff"] > 0.0 and near["puff"] <= 8.0, "%.1f" % near["puff"])
		for d in [30.0, 60.0, 100.0]:
			var far: Dictionary = _seen_at(c, w, d)
			check("...at %d m the glint and the smoke keep their full size" % int(d), absf(far["scale"] - d / 25.0) < 0.05
				and absf(far["size"] - 1.0) < 0.01, "%.2f, %.2f m" % [far["scale"], far["size"]])
	c._beat = RiverCoverChamber.Beat.RUN
	for i in 3:
		c._spawn_raft(1, i, 0.0)
	await get_tree().process_frame
	var done: Array = []
	for m in c.get_raiders():
		if str(m["gun"]) in done:
			continue
		done.append(str(m["gun"]))
		var near: float = _raft_glint_at(c, m, 1.7)
		check("a raft man's %s at 1.7 m: the glint is a spark (up to 3 cm)" % m["gun"], near > 0.0 and near <= 0.03, "%.3f m" % near)
		var far: float = _raft_glint_at(c, m, 60.0)
		check("...at 60 m it keeps its full 12 cm", absf(far - 0.12) < 0.005, "%.3f m" % far)
	check("all three kinds of raft man were measured", done.size() == 3, str(done))
	c.queue_free()
	await get_tree().process_frame


func _test_gm_flag() -> void:
	var c: RiverCoverChamber = _room(true)
	await get_tree().process_frame
	var flag: MeshInstance3D = c._crate.get_node_or_null("Pennant") as MeshInstance3D if c._crate != null else null
	var mat: ShaderMaterial = flag.material_override as ShaderMaterial if flag != null else null
	var logo: Texture2D = mat.get_shader_parameter("logo") as Texture2D if mat != null else null
	check("the Shipment flies the GM logo flag (not a plain red pennant)", flag != null and flag.has_meta("ep2_gm_flag") and logo != null
		and logo.resource_path == "res://src/episode2/assets/textures/logos/logo_gold_mine.png", str(logo.resource_path if logo else "none"))
	check("...a cloth that reads from both sides (double-sided, the back mirrors)", mat != null and mat.shader != null
		and mat.shader.code.contains("cull_disabled") and mat.shader.code.contains("FRONT_FACING"))
	var ab: AABB = flag.get_aabb() if flag != null else AABB()
	# the farthest overlook from the launch point, through the Sharps scope (vertical fov SCOPE_FOV, 720 px)
	# from each overlook to the nearest stretch of river below it (where that gate's crate waits), the worst of the three
	var far: float = 0.0
	for o in RiverCoverChamber.OVERLOOKS:
		var near: float = INF
		for q in c._river_pts:
			near = minf(near, (o as Vector3).distance_to(q))
		far = maxf(far, near)
	var px: float = rad_to_deg(2.0 * atan(ab.size.y * 0.92 * 0.5 / maxf(far, 1.0))) / Ep2ArmoryState.SCOPE_FOV * 720.0
	check("...the logo is legible through the Sharps scope from the farthest overlook (>= 18 px tall at %.0f m)" % far, px >= 18.0, "%.1f px, flag %.2f x %.2f m" % [px, ab.size.z, ab.size.y])
	var pole: Node3D = c._crate.get_node_or_null("PennantPole") as Node3D if c._crate != null else null
	check("...hung from its pole's top", pole != null and flag != null and absf(flag.position.y - (pole.position.y + Ep2GmFlagCheck.half_h(pole))) < 0.15)
	c.queue_free()
	await get_tree().process_frame


class Ep2GmFlagCheck:
	static func half_h(pole: Node3D) -> float:
		var mi := pole as MeshInstance3D
		return mi.get_aabb().size.y * 0.5 if mi != null else 0.0


# Dynamic calls so this gate still compiles on the pre-F10 code (the mutation check runs it there).
func _dir(c: RiverCoverChamber) -> Vector3:
	return c.call("shot_dir") if c.has_method("shot_dir") else c._look_dir()


func _chance(d: float) -> float:
	var s: Script = load("res://src/episode2/chamber/river_cover.gd")
	for m in s.get_script_method_list():
		if str(m["name"]) == "watcher_hit_chance":
			return float((s as Variant).watcher_hit_chance(d))
	return 0.3 if d <= 34.0 else 0.0


func _tell(d: float) -> float:
	var s: Script = load("res://src/episode2/chamber/river_cover.gd")
	for m in s.get_script_method_list():
		if str(m["name"]) == "watcher_tell":
			return float((s as Variant).watcher_tell(d))
	return 1.0
