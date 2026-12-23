extends Node
## The bear woods' edges: the way round the painted headhouse, the cliff, the wolves (howl -> bark -> attack -> ambush), and the restart at
## the bottom of the mine elevator with the story going on when he is back up.
var failed := 0
var checks := 0
const DT := 1.0 / 30.0


func check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failed += 1
	print(("[PASS] " if ok else "[FAIL] ") + label)


func put(w: WoodsQuadChamber, p: Vector3) -> void:
	w._player_pos = p
	w._prev_player = p


func face(w: WoodsQuadChamber, d: Vector3) -> void:
	w._look_yaw = atan2(d.x, d.z)


## Walk by the real input for `s` seconds.
func walk(w: WoodsQuadChamber, dir: Vector3, s: float, run: bool = false) -> void:
	face(w, dir)
	w.set_move_input(Vector2(0, 1), run)
	var t := 0.0
	while t < s:
		w.step(DT)
		t += DT
	w.set_move_input(Vector2.ZERO, false)


var _far_step: float = 0.0


## Note where a wolf is the frame it is first there, and the longest way any of them moved since the last frame.
func _watch(pack: Ep2WolfPack, set_out: Dictionary, last: Dictionary) -> void:
	_far_step = 0.0
	for v: Ep2Wolf in pack.living():
		if not set_out.has(v):
			set_out[v] = [snappedf(v.position.distance_to(pack._player()), 0.1), pack.in_sight(v.position)]
		elif last.has(v):
			_far_step = maxf(_far_step, v.position.distance_to(last[v]))
		last[v] = v.position


func _ready() -> void:
	var session := Ep2SessionRoot.new()
	add_child(session)
	session.set_process(false)
	var lift: MineLiftChamber = preload("res://src/episode2/chamber/mine_lift.tscn").instantiate()
	session.add_child(lift)
	lift.setup()
	lift.set_physics_process(false)
	session.world_routes.park(session, lift)
	var w: WoodsQuadChamber = preload("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	session.add_child(w)
	session._wire_chamber(w)
	session._active = w
	session._chain_id = "woods_quad"
	session._mode = session.Mode.CHAMBER
	w.setup()
	w.set_physics_process(false)
	for i in 3:
		w.step(DT)

	# --- the building -----------------------------------------------------------------------------------------------------------
	check("stone, iron and both pieces of paint are on", w.rim.is_dressed())
	var back: MeshInstance3D = w.rim.find_child("Spray_spray_28_always_good", true, false)
	var side: MeshInstance3D = w.rim.find_child("Spray_spray_cut_the_noise", true, false)
	check("the back wall carries its line, facing the cliff", back != null and back.visible and back.basis.z.z < -0.99 and absf(back.position.z - Ep2WoodsRim.HOUSE_Z0) < 0.05)
	check("the four lines are on the other wall", side != null and side.visible and side.basis.z.x > 0.99 and absf(side.position.x - Ep2WoodsRim.HOUSE_HALF_X) < 0.05)
	put(w, Vector3(11.5, 0, 6))
	w.debug_invulnerable = true
	walk(w, Vector3(0, 0, -1), 10.5)
	check("he can walk down the side of the building (z %.1f)" % w._player_pos.z, w._player_pos.z < -14.0)
	put(w, Vector3(11.5, 0, -16.5))
	walk(w, Vector3(-1, 0, 0), 10.5)
	check("and along behind it to the other side (x %.1f)" % w._player_pos.x, w._player_pos.x < -8.0)
	put(w, Vector3(0, 0, -17))
	walk(w, Vector3(0, 0, 1), 4.0)
	check("the back wall is solid (z %.2f)" % w._player_pos.z, w._player_pos.z < Ep2WoodsRim.HOUSE_Z0 - 0.3)
	put(w, Vector3(12, 0, -9))
	walk(w, Vector3(-1, 0, 0), 4.0)
	check("the painted side wall is solid (x %.2f)" % w._player_pos.x, w._player_pos.x > Ep2WoodsRim.HOUSE_HALF_X + 0.3)
	check("a round stops in the building", w.shot_line.blocked(Vector3(0, 1.6, -20), Vector3(0, 0, 1), 14.0))
	check("no trunk stands in front of the paint", w._trees.filter(func(t: Array) -> bool: return absf(t[0].x) < 8.0 and t[0].y < -13.0 and t[0].y > -23.0).is_empty())
	check("behind the building is not wolf ground", w.wolves.stage == Ep2WolfPack.Stage.CALM)
	w.debug_invulnerable = false

	# --- the cliff ---------------------------------------------------------------------------------------------------------------
	put(w, Vector3(3, 0, -19))
	w._sneak_i = 5
	var from_attempt: int = w.get_attempt()
	face(w, Vector3(0, 0, -1))
	w.set_move_input(Vector2(0, 1), false)
	var t := 0.0
	var lowest := 0.0
	while t < 8.0 and session._active == w:
		w.step(DT)
		lowest = minf(lowest, w._player_pos.y)
		if w.get_attempt() != from_attempt:
			await get_tree().process_frame
		t += DT
	w.set_move_input(Vector2.ZERO, false)
	check("he falls (%.1f m) and never reaches the valley floor" % lowest, lowest < -11.0 and lowest > -Ep2WoodsRim.CLIFF_DEPTH + 4.0)
	check("he starts again at the bottom of the elevator", session._active == lift and lift._player_pos.distance_to(MineLiftChamber.START_POS) < 0.1 and lift.get_cage_y() == 0.0)
	check("Inferno waits outside at the top", lift._bull.visible and lift._bull.position.y > 14.0)
	check("whole again", w.get_health() == WoodsQuadChamber.HEALTH_MAX and w.wolves.living().is_empty())
	lift._look_yaw = 0.0
	lift.set_move_input(Vector2(0, 1), false)
	t = 0.0
	while t < 30.0 and session._active == lift:
		if lift._player_on_cage() and lift.get_cage_y() < 14.95 and lift._player_pos.z > -0.2:
			lift.set_move_input(Vector2.ZERO, false)
		else:
			lift.set_move_input(Vector2(0, 1), false)
		lift.step(DT)
		session.world_routes.tick(session, DT)
		t += DT
	check("the cage carries him back up into the same wood (%.0f s)" % t, session._active == w)
	check("the story goes on: Inferno is there, not a revisit", not w._world_revisit and w._bull.visible and w._beat == WoodsQuadChamber.Beat.SNEAK and w.chamber_cleared.is_connected(session._on_chamber_cleared))
	w.set_move_input(Vector2.ZERO, false)
	var bull_z: float = w._bull.position.z
	for i in 150:
		w.step(DT)
	check("Inferno walks on down the trail (%.1f -> %.1f)" % [bull_z, w._bull.position.z], w._bull.position.z > bull_z + 1.0)

	# --- the wolves ---------------------------------------------------------------------------------------------------------------
	var pack: Ep2WolfPack = w.wolves
	check("all four wolf coats are in the streamed pack", Ep2Wolf.COATS.values().all(func(c: Dictionary) -> bool: return Ep2Extras.has(c["model"])))
	check("every voice is in the streamed pack", Ep2WolfPack.SOUNDS.all(func(s: String) -> bool: return w._sound(s) != null))
	put(w, Vector3(-30, 0, 60))
	for i in 20:
		w.step(DT)
	check("near the trail: quiet", pack.stage == Ep2WolfPack.Stage.CALM)
	put(w, Vector3(-46, 0, 60))
	for i in 20:
		w.step(DT)
	check("%.0f m out: howling first, no wolf in sight" % pack.trail_distance(), pack.stage == Ep2WolfPack.Stage.HOWL and pack.living().is_empty())
	var patience: int = Time.get_ticks_msec() + 30000
	while pack._scene == null and Time.get_ticks_msec() < patience:      # the model arrives from the streamed pack on a thread
		await get_tree().process_frame
		pack._load_model()
	put(w, Vector3(-55, 0, 60))
	face(w, Vector3(-1, 0, 0))
	var set_out: Dictionary = {}                             # wolf -> [metres off, in his sight] the moment it was first there
	var jump := 0.0
	var last: Dictionary = {}
	for i in 200:
		if set_out.size() == Ep2WolfPack.FIRST_PACK:
			break
		w.step(DT)
		_watch(pack, set_out, last)
		jump = maxf(jump, _far_step)
	var hidden: bool = set_out.values().all(func(s: Array) -> bool: return not s[1] and float(s[0]) > 35.0)
	check("each sets out from far off where he cannot see it %s" % [set_out.values()], set_out.size() == Ep2WolfPack.FIRST_PACK and hidden)
	check("further: they bark and show themselves (%d)" % pack.living().size(), pack.stage == Ep2WolfPack.Stage.WARN and pack.living().size() == Ep2WolfPack.FIRST_PACK)
	var coats: Array = pack.living().map(func(v: Ep2Wolf) -> String: return v.coat)
	check("the first three are a gray, a white and a timber wolf (%s)" % ", ".join(coats), coats.has("gray") and coats.has("white") and coats.has("timber"))
	var clips := ["idle", "alert", "walk", "trot", "gallop", "howl", "bark", "lunge", "hit", "death"]
	for c: String in Ep2Wolf.COATS:
		var v := Ep2Wolf.new()
		add_child(v)
		v.build(pack._scenes[c], 1.0, c)
		check("%s: the same bones and clips, and its own body" % c, v._head >= 0 and v._neck >= 0 and v._eyes.size() == 2
			and clips.all(func(k: String) -> bool: return v.anim.has_animation(k)) and v.find_child(c.capitalize() + "Wolf*", true, false) != null)
		v.free()
	var nearest := 1e9
	for v: Ep2Wolf in pack.living():
		nearest = minf(nearest, v.position.distance_to(w._player_pos))
	check("a warning is not an attack (nearest %.0f m, %d hearts)" % [nearest, w.get_health()], nearest > 8.0 and w.get_health() == 3)
	for i in 210:
		w.step(DT)
		_watch(pack, set_out, last)
		jump = maxf(jump, _far_step)
	var shown := 0
	for v: Ep2Wolf in set_out:
		if pack.in_sight(v.position):
			shown += 1
	check("and he can see them come (%d in plain view)" % shown, shown >= 1)
	var came := 0
	for v: Ep2Wolf in set_out:
		if v.position.distance_to(w._player_pos) < float(set_out[v][0]) - 12.0:
			came += 1
	check("then they come in on their own feet (%d of %d, longest step %.2f m a frame)" % [came, set_out.size(), jump], came >= 2 and jump < Ep2Wolf.TOP_SPEED * DT * 1.25)
	check("every coat gets its turn in the pack", Ep2Wolf.COATS.keys().all(func(c: String) -> bool: return Ep2WolfPack.POOL_COATS.any(func(who: Array) -> bool: return who[0] == c))
		and Ep2WolfPack.POOL_COATS.size() == Ep2WolfPack.POOL)
	var clear: float = w._env_node.environment.fog_density
	check("the mist is up out here (%.4f)" % clear, w.wolf_wood.mist > 0.02 and clear > 0.0095)
	var near_n: int = w._trees.filter(func(t: Array) -> bool: return absf(t[0].x) > 45.0 and absf(t[0].x) < 65.0 and t[0].y > 20.0 and t[0].y < 140.0).size()
	var deep_n: int = w._trees.filter(func(t: Array) -> bool: return absf(t[0].x) > 105.0 and absf(t[0].x) < 125.0 and t[0].y > 20.0 and t[0].y < 140.0).size()
	check("the wood closes in the deeper he goes (%d then %d trunks in the same ground)" % [near_n, deep_n], float(deep_n) > 1.25 * float(near_n))
	w._invuln = 0.0
	w._health = WoodsQuadChamber.HEALTH_MAX
	pack._enter(Ep2WolfPack.Stage.WARN)
	# he turns back at the warning
	put(w, Vector3(-30, 0, 60))
	for i in 400:
		w.step(DT)
	check("and the air is as clear as it was", w.wolf_wood.mist == 0.0 and absf(w._env_node.environment.fog_density - 0.0095) < 0.00001)
	check("back near the trail they leave", pack.stage == Ep2WolfPack.Stage.CALM and pack.living().is_empty() and w.get_health() == 3)

	# the attack: he stays and does nothing
	put(w, Vector3(-60, 0, 70))
	w._invuln = 0.0
	var first := -1.0
	var top := 0.0
	var inside := 0
	var through := 9.0
	from_attempt = w.get_attempt()
	t = 0.0
	while t < 60.0 and session._active == w:
		w.step(DT)
		if first < 0.0 and w.get_health() < 3:
			first = t
		for v: Ep2Wolf in pack.living():
			top = maxf(top, v.speed)
			through = minf(through, Vector2(v.position.x - w._player_pos.x, v.position.z - w._player_pos.z).length())
			for tr in w._trees_near(Vector2(v.position.x, v.position.z), 1):
				if Vector2(v.position.x, v.position.z).distance_to(tr[0]) < float(tr[1]) - 0.05:
					inside += 1
		if w.get_attempt() != from_attempt:
			await get_tree().process_frame
		t += DT
	check("standing his ground costs him the attempt (first bite %.1f s, down %.1f s)" % [first, t], session._active == lift and first > 8.0 and t < 45.0)
	check("they run faster than he can (%.1f m/s > 5.6)" % top, top > 7.5)
	check("no wolf ran through a trunk", inside == 0)
	check("or through him (nearest %.2f m)" % through, through > 0.6)
	session.world_routes.travel(session, "woods_quad", Vector3(0, 0, 9))

	# the attack: he shoots, and runs for the trail at once
	for i in 3:
		w.step(DT)
	var open_at := Vector3(-58, 0, 60)                       # a spot with nothing standing between him and a wolf five metres away
	var most_room := 0.0
	for x in range(-66, -57, 2):
		for z in range(34, 130, 3):
			var room := 9.0
			for tr in w._trees:
				var line: Vector2 = Geometry2D.get_closest_point_to_segment(tr[0], Vector2(x - 15, z), Vector2(x, z))
				room = minf(room, line.distance_to(tr[0]) - float(tr[1]))
			if room > most_room:
				most_room = room
				open_at = Vector3(x, 0, z)
	put(w, open_at)
	for i in 400:
		w.step(DT)
		if pack.living().size() == Ep2WolfPack.FIRST_PACK:
			break
	pack._enter(Ep2WolfPack.Stage.ATTACK)
	var target: Ep2Wolf = pack.living()[0]
	var eye: Vector3 = w._player_pos + Vector3(0, 1.6, 0)
	target.position = w._player_pos + Vector3(-5, 0, 0)
	target.facing = PI * 0.5
	var aim: Vector3 = (target.position + Vector3(0, 0.67, 0) - eye).normalized()
	check("the sight finds a wolf", w.aim_on_target(eye, aim))
	# an arrow is lifted for the wolf's own range, so it meets him instead of sailing over his back
	var bow_eye: Vector3 = target.position + Vector3(-15.0, 1.6, 0.0)
	var bow_line: Vector3 = (target.position + Vector3(0, 0.6, 0) - bow_eye).normalized()
	var reach: float = w._arrow_range(bow_eye, bow_line)
	var v: Vector3 = Ep2Bow.launch(bow_eye, bow_eye + bow_line * reach)
	var arrow: Vector3 = bow_eye
	while arrow.x < target.position.x:
		arrow += v * 0.002
		v.y -= Ep2Bow.GRAVITY * 0.002
	check("an arrow at a wolf 15 m off is ranged on him (%.1f m) and arrives at his body (%.2f m up)" % [reach, arrow.y - target.position.y], reach < 18.0 and absf(arrow.y - target.position.y - 0.6) < 0.15)
	var hp: int = target.hp
	for i in hp:
		check("a round hits", pack.shoot(eye, aim, 170.0, INF))
	check("it is killed and lies there", target.mode == Ep2Wolf.Mode.DEAD and target.visible)
	t = 0.0
	face(w, Vector3(1, 0, 0))
	w.set_move_input(Vector2(0, 1), true)
	while t < 9.0 and pack.trail_distance() > Ep2WolfPack.SAFE_D and session._active == w:
		w.step(DT)
		t += DT
	w.set_move_input(Vector2.ZERO, false)
	check("a man who runs at once gets out alive (%d hearts, %.1f s)" % [w.get_health(), t], session._active == w and w.get_health() >= 1 and pack.trail_distance() <= Ep2WolfPack.SAFE_D)

	# the ambush: more of them, from the trail side
	pack.reset()
	put(w, Vector3(-60, 0, 60))
	w.debug_invulnerable = true
	pack._enter(Ep2WolfPack.Stage.ATTACK)
	var most := 0
	for i in 1200:
		w.step(DT)
		most = maxi(most, pack.living().size())
	check("the longer he stays the more come (%d at once, wave %d)" % [most, pack.wave], pack.wave >= 2 and most >= 5)
	w.debug_invulnerable = false

	# no elevator in the world yet (a run resumed in the woods): one is built for him
	pack.reset()
	session.world_routes.rooms.erase("mine_lift")
	w._restart_at_lift = true
	w._fail("bite")
	for i in 40:
		w.step(DT)
		await get_tree().process_frame
		if session._active != w:
			break
	check("a resumed run gets its elevator too", session._active is MineLiftChamber and session._active != lift and session._active._bull.visible)
	print("EP2_WOODS_RIM_WOLVES: %s (%d checks)" % ["ALL PASS" if failed == 0 else "%d FAIL" % failed, checks])
	get_tree().quit(1 if failed > 0 else 0)
