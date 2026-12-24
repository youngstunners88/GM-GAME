extends Node
## EP2 SPATIAL FIT (founder "New Fixes" 2026-11-29, session B; skill .claude/skills/ep2-spatial-fit-proof/SKILL.md).
## Every story beat that places an actor is MEASURED with Ep2SpatialFit (src/debug/ep2_spatial_fit.gd), never eyeballed:
## containment in an enclosure, feet/hooves/torso on the floor, no two bodies inside each other, hands on their grips, scattered foliage on the floor.
## A failure prints `SPATIAL_FAIL <beat> <actor> <check> <cm>`.
## Run: godot --headless res://tests/ep2_spatial_fit_test.tscn  (CI pins the check count in export-game.yml)
const DT := 1.0 / 60.0
const RICH_POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")
const PLAYER_R := MineLiftChamber.BODY_R     # Lil Blunt's body radius (the cage bars use it too)
const PLAYER_H := 1.3

var failures := 0
var checks := 0


## B2: arm-skin stretch on the ride. The seated clip ALONE (hold off, hands in his lap) reads 15.9 cm woods / 17.6 cm town on these
## edges (measured 2026-12-01); a torn or webbed arm reads 60-80 cm (Ep2SpatialFit.skin_stretch_cm). Over 20 cm = the hold tore something.
const BARS_STRETCH_CM := 20.0
## The bones the bars hold moves (the seated clip's own stretch elsewhere, 46 cm on the woods ride with no hold at all, is not B2's).
const ARM_BONES := ["LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand", "RightShoulder", "RightArm", "RightForeArm", "RightHand"]


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", label, ("  (" + detail + ")") if detail != "" else ""])
	if not ok:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	print("EP2 SPATIAL FIT:")
	# Sections ship with their fixes (2026-11-30: B8, then B5, then B3/B4, then B10; 2026-12-01: B6 Rich, 5 checks, 54 -> 59; then B1, the two-hand
	# grip sampled inside the hideout walk, 2 checks, 59 -> 61; then B2, his palms on the quad handlebars, 4 checks, 61 -> 65; then ride fire, 6 checks, 65 -> 71; then the rifle into / out of its boot at mount and dismount, 3 checks, 71 -> 74).
	await _doorway_and_lift("player-leads")
	await _doorway_and_lift("inferno-leads")
	await _doorway_and_lift("player-waits-in-door")
	await _town_ground()
	await _rich_motion()
	await _woods_foliage()
	await _horse_drinks()
	await _duel_and_bar_arms()
	await _quad_bars()
	await _ride_fire()
	await _ride_boot()
	_mutation_self_test()
	print("EP2_SPATIAL_FIT: %d checks, %d failed" % [checks, failures])
	get_tree().quit(1 if failures else 0)


## The probe must be able to FAIL: two capsules on top of each other and a body outside its box are caught.
func _mutation_self_test() -> void:
	var a := Node3D.new()
	var b := Node3D.new()
	add_child(a)
	add_child(b)
	b.position = Vector3(0.1, 0.0, 0.0)
	check("probe self-test: overlapping bodies measure > 0 cm", Ep2SpatialFit.penetration_cm(a, b) > 1.0)
	check("probe self-test: a body outside its box measures > 0 cm",
		Ep2SpatialFit.overflow_cm(AABB(Vector3(1, 0, 0), Vector3.ONE), AABB(Vector3.ZERO, Vector3.ONE)).x > 99.0)
	a.free()
	b.free()


## B3 + B4: hideout exit door -> lift bridge -> cage -> ride -> surface. `player_leads`: Lil Blunt rushes the open door at once
## (overtaking Inferno); otherwise he lets Inferno go first and follows on his heels.
func _doorway_and_lift(tag: String) -> void:
	var player_leads: bool = tag == "player-leads"
	var root: Ep2SessionRoot = load("res://src/episode2/session/ep2_session_root.tscn").instantiate()
	add_child(root)
	root.set_process(false)
	root.configure([{"chamber": "smelting_facility", "chamber_z": 5.0}], false)
	root.armory = Ep2ArmoryState.post_hideout()
	var hf: SmeltingFacilityChamber = load("res://src/episode2/chamber/smelting_facility.tscn").instantiate()
	hf.intro_film = false
	root.add_child(hf)
	root._active = hf
	root._wire_chamber(hf)
	hf.setup(0, [], 0)
	hf.set_physics_process(false)
	hf.chamber_cleared.connect(root._on_chamber_cleared, CONNECT_ONE_SHOT)
	root._chamber_segment = 0
	root._mode = Ep2SessionRoot.Mode.CHAMBER
	await get_tree().process_frame
	hf._on_video_film_finished()
	hf.prebuild_requested.emit("mine_lift")
	root._drive_prebuild(1.0e9)
	var pl: MineLiftChamber = root._pb_node as MineLiftChamber
	check("%s: lift built behind the hideout" % tag, pl != null)
	if pl == null:
		root.queue_free()
		return
	pl.set_physics_process(false)
	hf._enter_fps()
	hf._player_pos = Vector3(0.0, 0.0, SmeltingFacilityChamber.CHANNEL_Z - 2.5)
	hf._look_yaw = 0.0
	hf._beat = SmeltingFacilityChamber.Beat.EXIT
	hf._on_beat_entered(SmeltingFacilityChamber.Beat.EXIT)
	for i in 60 * 40:
		if hf._bull.position.z > SmeltingFacilityChamber.CHANNEL_Z + SmeltingFacilityChamber.LAVA_HALF and not hf._bull.is_hopping():
			break
		hf.step(DT)
		root._drive_portal()
	for i in 60 * 12:
		if hf._hold <= 0.0 and not hf._show_active:
			break
		hf.step(DT)
		root._drive_portal()
	hf._player_pos = Vector3(0.0, 0.0, SmeltingFacilityChamber.CHANNEL_Z + SmeltingFacilityChamber.LAVA_HALF + 0.6)
	for i in 60 * 3:
		hf.step(DT)
		root._drive_portal()
		if hf._exit_open() and hf._hold <= 0.0 and not hf._show_active:
			break
	check("%s: the hideout door is open" % tag, hf._exit_open())
	Ep2SpatialFit.attach_tap(hf._bull)
	var worst_door: float = 0.0
	var worst_at: String = ""
	var grip: Dictionary = {"n": 0, "right": 0.0, "left": 0.0, "left_note": ""}
	# He stands IN the doorway (stops on the threshold) while Inferno comes up behind him on his way through.
	if tag == "player-waits-in-door":
		hf._player_pos = Vector3(0.3, 0.0, SmeltingFacilityChamber.PORTAL_Z - 0.25)
		for i in 60 * 8:
			hf.step(DT)
			root._drive_portal()
			await get_tree().process_frame
			var pw: float = Ep2SpatialFit.point_penetration_cm(hf._bull, hf._player_pos, PLAYER_R, PLAYER_H)
			if pw > worst_door:
				worst_door = pw
				worst_at = "waiting: player z %.2f inferno %s" % [hf._player_pos.z, str(hf._bull.position)]
	# Inferno leads: wait for him to reach the doorway first.
	if tag == "inferno-leads":
		for i in 60 * 6:
			hf.step(DT)
			root._drive_portal()
			await get_tree().process_frame
			if hf._bull.position.z > SmeltingFacilityChamber.PORTAL_Z - 0.4:
				break
	Input.action_press("move_up")
	for i in 60 * 10:
		if root.get_active() != hf:
			break
		root._poll_free_roam()
		hf.step(DT)
		root._drive_portal()
		await get_tree().process_frame
		_sample_grip(hf._bull, hf._bull_guard_rifle, grip)
		var pen: float = Ep2SpatialFit.point_penetration_cm(hf._bull, hf._player_pos, PLAYER_R, PLAYER_H)
		if pen > worst_door:
			worst_door = pen
			worst_at = "player z %.2f inferno z %.2f" % [hf._player_pos.z, hf._bull.position.z]
	check("%s: the walk reaches the lift" % tag, root.get_active() == pl)
	if tag == "player-leads":
		# B1 2026-12-01 (founder image01/02): his rifle is in BOTH hands on the drawn pose whenever it is drawn - every visible frame counts.
		check("B1 Inferno walks with BOTH hands on his Winchester: right palm on the stock's wrist (%d frames)" % int(grip.n),
			Ep2SpatialFit.report("hideout_walk", "inferno", "hand_contact_right", grip.right, int(grip.n) > 30 and Ep2SpatialFit.ok_le(grip.right, Ep2SpatialFit.HAND_TOL_CM)),
			"worst %.1f cm" % grip.right)
		check("B1 ...left palm under the fore-end",
			Ep2SpatialFit.report("hideout_walk", "inferno", "hand_contact_left", grip.left, int(grip.n) > 30 and Ep2SpatialFit.ok_le(grip.left, Ep2SpatialFit.HAND_TOL_CM)),
			"worst %.1f cm %s" % [grip.left, grip.left_note])
	# On into the lift: Lil Blunt walks to the cage centre while Inferno takes his corner.
	Ep2SpatialFit.attach_tap(pl._bull)
	var cage_ctr := Vector3(0.0, 0.0, 0.0)
	var worst_bridge: float = 0.0
	var bridge_at: String = ""
	var worst_cage: float = 0.0
	var cage_at: String = ""
	var rode := false
	var lever_best: float = INF
	for i in 60 * 70:
		if root.get_active() != pl:
			break
		var to: Vector3 = cage_ctr - Vector3(pl._player_pos.x, 0.0, pl._player_pos.z)
		if to.length() > 0.15 and pl.get_beat_name() in ["ARRIVE", "BOARD"]:
			pl._look_yaw = atan2(to.x, to.z)
			Input.action_press("move_up")
		else:
			Input.action_release("move_up")
		root._poll_free_roam()
		pl.step(DT)
		await get_tree().process_frame
		if pl._bull == null:
			continue
		var pen2: float = Ep2SpatialFit.point_penetration_cm(pl._bull, pl._player_pos, PLAYER_R, PLAYER_H)
		if pen2 > worst_bridge:
			worst_bridge = pen2
			bridge_at = "%s player %s inferno %s" % [pl.get_beat_name(), str(pl._player_pos), str(pl._bull.position)]
		if pl.get_beat_name() == "LEVER":
			lever_best = minf(lever_best, pl.lever_contact_error())
		if pl.get_beat_name() in ["RISE", "LEVER", "SURFACE"] or pl._bull_on_cage:
			rode = true
			var cy: float = pl.get_cage_y()
			# the walls and roof of the cage (its bars' inner faces); the floor is the ground check's business, not containment's
			var inner := AABB(Vector3(-MineLiftChamber.CAGE_HALF + 0.12, cy - 1.0, -MineLiftChamber.CAGE_HALF + 0.12),
				Vector3(MineLiftChamber.CAGE_HALF * 2.0 - 0.24, MineLiftChamber.CAGE_TOP + 1.0, MineLiftChamber.CAGE_HALF * 2.0 - 0.24))
			# every 4th frame against the real skinned surface (CPU-skinned: headless never deforms the mesh)
			if i % 4 != 0:
				continue
			var over: float = Ep2SpatialFit.skinned_containment_cm(pl._bull, inner, 5)
			if pl.get_beat_name() != "SURFACE" and over > worst_cage:
				worst_cage = over
				cage_at = "%s inferno %s cage_y %.2f skin box %s outside bones: %s" % [pl.get_beat_name(), str(pl._bull.position), cy, str(Ep2SpatialFit.skinned_aabb(pl._bull, 5)), _bones_outside(pl._bull, inner) + " minx-vertex " + _extreme_vertex(pl._bull)]
				var bsk: Skeleton3D = pl._bull.skeleton
				var bp: Array = []
				for bn in ["Hips", "LeftUpLeg", "LeftFoot", "LeftToeBase", "RightFoot", "LeftHand"]:
					var bi: int = bsk.find_bone(bn)
					if bi >= 0:
						bp.append("%s %s" % [bn, str(Ep2SpatialFit.bone_world(bsk, bi).origin.snapped(Vector3.ONE * 0.01))])
				cage_at += " | facing %.2f clip %s reachL %.2f | %s" % [pl._bull.facing, pl._bull.current_clip(), pl._bull.reach_weight("Left"), ", ".join(bp)]
		if pl.get_beat_name() == "SURFACE":
			break
	Input.action_release("move_up")
	root._poll_free_roam()
	check("%s B3: Lil Blunt and Inferno never inside each other through the hideout doorway (0 cm)" % tag,
		Ep2SpatialFit.report("door_" + tag, "inferno", "interpenetration", worst_door, worst_door <= 0.0),
		"worst %.1f cm at %s" % [worst_door, worst_at])
	check("%s B3: ...nor on the bridge and boarding the cage (0 cm)" % tag,
		Ep2SpatialFit.report("bridge_" + tag, "inferno", "interpenetration", worst_bridge, worst_bridge <= 0.0),
		"worst %.1f cm at %s" % [worst_bridge, bridge_at])
	check("%s B4: the ride happened" % tag, rode)
	check("%s B4: ...and from his new spot his fist still closes on the lever's grip (<= %.0f cm)" % [tag, MineLiftChamber.LEVER_CONTACT_M * 100.0],
		Ep2SpatialFit.report("lift_lever_" + tag, "inferno", "hand_contact_lever", lever_best * 100.0, lever_best <= MineLiftChamber.LEVER_CONTACT_M),
		"best %.1f cm" % (lever_best * 100.0))
	check("%s B4: Inferno stays wholly inside the cage for the whole ride (0 cm out)" % tag,
		Ep2SpatialFit.report("lift_ride_" + tag, "inferno", "containment", worst_cage, worst_cage <= 0.0),
		"worst %.1f cm at %s" % [worst_cage, cage_at])
	root.queue_free()
	await get_tree().process_frame


## B5: every townsperson's lowest sole is on the floor under him (street, porch boards, steps) at every sample, walking or
## standing, and every body lying in the street has its torso on the ground. Floor = Ep2GoldTown.ground_y (the town's
## walkable function; folk on an authored height route use their own floor_y()).
const TOWN_SIM_S := 60.0
const TOWN_STEP := 1.0 / 30.0
func _town_ground() -> void:
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	await get_tree().process_frame
	var worst: Dictionary = {}        # id -> [cm, detail]
	var samples: int = 0
	var t: float = 0.0
	var next: float = 1.0
	var tapped: Dictionary = {}
	while t < TOWN_SIM_S:
		town._tick_people(TOWN_STEP)
		t += TOWN_STEP
		await get_tree().process_frame
		if t < next:
			continue
		next += 0.5
		for p in town._people.people:
			var f: Ep2TownFolk = p.folk
			if not is_instance_valid(f) or not f.is_visible_in_tree() or f.dead:
				continue
			if not tapped.has(f):
				Ep2SpatialFit.attach_tap(f)
				tapped[f] = true
				continue
			var clip: String = f.current_clip().to_lower()
			if "sit" in clip or "play" in clip or "ride" in clip:
				continue
			var fy: float = f.floor_y() if f.use_height else Ep2GoldTown.ground_y(f.position)
			var gap: float = Ep2SpatialFit.ground_gap_cm(f, func(_q): return fy)
			if is_nan(gap):
				continue
			samples += 1
			var key: String = str(p.id)
			if not worst.has(key) or absf(gap) > absf(float(worst[key][0])):
				worst[key] = [gap, "%s %s at %s floor %.2f" % [clip, "walking" if f.is_walking() else "standing", str(f.position), fy]]
	var bad: Array = []
	for k in worst:
		if not Ep2SpatialFit.report("town", k, "ground_contact", worst[k][0], Ep2SpatialFit.ok_ground(worst[k][0])):
			bad.append("%s %.1fcm %s" % [k, worst[k][0], worst[k][1]])
	check("B5 town: every townsperson's lowest sole within 3 cm of the floor (%d samples, %d people)" % [samples, worst.size()],
		samples > 0 and bad.is_empty(), "%d off: %s" % [bad.size(), str(bad.slice(0, 6))])
	# a body in the street: flat on his back, the back of the torso on the ground (not hanging over it)
	var victim: Ep2TownFolk = null
	for p in town._people.people:
		if is_instance_valid(p.folk) and p.folk.is_visible_in_tree() and not p.folk.use_height:
			victim = p.folk
			break
	if victim != null:
		victim.fall_dead()
		for i in 60:
			victim.step(TOWN_STEP)
			await get_tree().process_frame
		var low: float = _lowest_mesh_y(victim)
		var fy2: float = Ep2GoldTown.ground_y(victim.position)
		var gap2: float = (low - fy2) * 100.0
		check("B5 a body lies ON the street: its lowest point within 3 cm of the ground",
			Ep2SpatialFit.report("town_body", str(victim.name), "torso_contact", gap2, absf(gap2) <= 3.0), "%.1f cm" % gap2)
		var hip_gap: float = Ep2SpatialFit.torso_gap_cm(victim, 0.0, func(_q): return fy2)
		check("B5 ...lying flat: hips no higher than a body's depth over the ground (< 40 cm)", hip_gap < 40.0, "%.1f cm" % hip_gap)
	town.queue_free()
	await get_tree().process_frame


## B2 2026-12-01 (founder image03): Inferno's palms on the quad's handlebar grips (Ep2TownQuad.GRIP_LOCAL, measured on flame_quad_ai.glb) on
## every drawn frame he rides - the woods ride (with its steering and sway) and the town quad's return - and no skin torn doing it.
func _quad_bars() -> void:
	var w: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.set_physics_process(false)
	w.debug_invulnerable = true
	await get_tree().process_frame
	w._beat = w.Beat.RIDE
	w._begin_ride()
	Ep2SpatialFit.attach_tap(w._bull)
	var acc: Dictionary = {"n": 0, "r": 0.0, "l": 0.0, "stretch": 0.0, "yaw_lo": INF, "yaw_hi": -INF}
	for i in 60 * 10:
		w.step(DT)
		await get_tree().process_frame
		_sample_bars(w._bull, w._quad, acc, i % 30 == 0)
		acc.yaw_lo = minf(float(acc.yaw_lo), w._quad_yaw)
		acc.yaw_hi = maxf(float(acc.yaw_hi), w._quad_yaw)
	check("B2 woods ride: Inferno's palms on the handlebar grips every frame (%d frames, quad turned %.0f deg)" % [int(acc.n), rad_to_deg(float(acc.yaw_hi) - float(acc.yaw_lo))],
		Ep2SpatialFit.report("woods_ride", "inferno", "hand_contact_bars", maxf(float(acc.r), float(acc.l)), int(acc.n) > 300 and Ep2SpatialFit.ok_le(maxf(float(acc.r), float(acc.l)), Ep2SpatialFit.HAND_TOL_CM)),
		"right %.1f cm left %.1f cm" % [float(acc.r), float(acc.l)])
	check("B2 woods ride: the reach to the bars tears no arm skin (worst arm edge stretch %.1f cm)" % float(acc.stretch), float(acc.stretch) < BARS_STRETCH_CM)
	w.queue_free()
	await get_tree().process_frame
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	await get_tree().process_frame
	town._quad_comes_back()
	Ep2SpatialFit.attach_tap(town._bull)
	var tacc: Dictionary = {"n": 0, "r": 0.0, "l": 0.0, "stretch": 0.0}
	for i in 60 * 12:
		if town._bull_task != "riding":
			break
		town._tick_bull_back(DT)
		await get_tree().process_frame
		if town._bull_task == "riding":
			_sample_bars(town._bull, town._quad, tacc, i % 30 == 0)
	check("B2 town quad: the reach to the bars tears no arm skin (worst arm edge stretch %.1f cm)" % float(tacc.stretch), float(tacc.stretch) < BARS_STRETCH_CM)
	check("B2 town quad: Inferno's palms on the handlebar grips while he rides in (%d frames)" % int(tacc.n),
		Ep2SpatialFit.report("town_quad", "inferno", "hand_contact_bars", maxf(float(tacc.r), float(tacc.l)), int(tacc.n) > 60 and Ep2SpatialFit.ok_le(maxf(float(tacc.r), float(tacc.l)), Ep2SpatialFit.HAND_TOL_CM)),
		"right %.1f cm left %.1f cm stretch %.1f cm" % [float(tacc.r), float(tacc.l), float(tacc.stretch)])
	town.queue_free()
	await get_tree().process_frame


## Founder 2026-12-01: Inferno shoots from the quad - one hand off the bars (the other still driving) or, where reasonable, both, the quad easing
## off until he grabs the bar again. The Winchester comes out of its boot on the right front fender only once his palm is on it.
func _ride_fire() -> void:
	var w: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.set_physics_process(false)
	w.debug_invulnerable = true
	await get_tree().process_frame
	w._beat = w.Beat.RIDE
	w._begin_ride()
	Ep2SpatialFit.attach_tap(w._bull)
	var hero: Ep2BullHero = w._bull.get_node_or_null("BullHero") as Ep2BullHero
	var hold: Ep2BullHipFire = Ep2BullHipFire.of(w._bull)
	w._bull_ride_cd = 1e9                                   # the scripted shots below only (the chamber's own come last)
	for i in 60 * 4:
		w.step(DT)
		await get_tree().process_frame
	var h: float = w._bull.height_m / 2.4
	var shot: Dictionary = {}
	for two in [false, true]:
		var a: Dictionary = {"boot_drift": 0.0, "hand_r": 0.0, "hand_l": 0.0, "bar_l": 0.0, "n_on": 0, "aim_deg": INF, "fired": false, "shown": true,
			"v0": w._ride_speed, "v_min": INF, "n_off": 0, "back_r": INF, "back_l": INF, "jump": 0.0, "stretch": 0.0}
		var f := Vector3(sin(w._quad_yaw), 0.0, cos(w._quad_yaw))
		var lft := Vector3(f.z, 0.0, -f.x)
		var off: Vector3 = (f * 20.0 + lft * 4.0) if two else (f * 7.0 - lft * 6.0)
		var started: bool = hero.ride_shoot(w._bull.position + off + Vector3.UP * 1.2, two)
		var last_local := Transform3D()
		var have_last: bool = false
		for i in 60 * 4:
			hero.ride_target = w._bull.position + off + Vector3.UP * 1.2        # the bear keeps pace off his side
			w.step(DT)
			await get_tree().process_frame
			var rifle: Node3D = hero.rifle
			var local: Transform3D = w._quad.global_transform.affine_inverse() * rifle.global_transform
			if have_last and hold.recoil < 0.01:                              # the recoil kick is a snap by design; everything else glides
				a.jump = maxf(float(a.jump), (local * Ep2BullHipFire.WRIST_GRIP).distance_to(last_local * Ep2BullHipFire.WRIST_GRIP) * 100.0)
			last_local = local
			have_last = true
			a.shown = bool(a.shown) and rifle.is_visible_in_tree()
			if hold.ride_draw <= 0.0:
				a.boot_drift = maxf(float(a.boot_drift), local.origin.distance_to(Ep2TownQuad.boot_local(hold.rifle_scale).origin) * 100.0)
			if hold.ride_right >= 1.0:
				a.n_on = int(a.n_on) + 1
				var hr: float = Ep2SpatialFit.hand_contact_cm(w._bull, "right", rifle.global_transform * Ep2BullHipFire.WRIST_GRIP, Ep2BullHipFire.RIGHT_GRIP_M * h)
				a.hand_r = maxf(float(a.hand_r), hr)
			if hold.ride_left >= 1.0:
				a.hand_l = maxf(float(a.hand_l), Ep2SpatialFit.hand_contact_cm(w._bull, "left", rifle.global_transform * Ep2BullHipFire.FORE_GRIP, Ep2BullHipFire.LEFT_GRIP_M * h))
			if hold.ride_left <= 0.0:
				a.bar_l = maxf(float(a.bar_l), Ep2SpatialFit.hand_contact_cm(w._bull, "left", Ep2TownQuad.grip_world(w._quad, "Left"), Ep2BullHero.LEFT_PALM_M * h))
			if hold.ride_left > 0.0:
				a.n_off = int(a.n_off) + 1
				a.v_min = minf(float(a.v_min), w._ride_speed)
			if i % 6 == 0 and hold.ride_right > 0.0:
				a.stretch = maxf(float(a.stretch), Ep2SpatialFit.skin_stretch_cm(w._bull, PackedStringArray(ARM_BONES)))
			if hero.take_ride_shot():
				var tgt: Vector3 = hero.ride_target
				var muzzle: Vector3 = hero.fire_at(tgt)
				a.aim_deg = rad_to_deg(rifle.global_transform.basis.z.normalized().angle_to(tgt - muzzle))
				a.fired = true
			if not hero.ride_busy():
				a.back_r = Ep2SpatialFit.hand_contact_cm(w._bull, "right", Ep2TownQuad.grip_world(w._quad, "Right"), Ep2BullHero.RIGHT_PALM_M * h)
				a.back_l = Ep2SpatialFit.hand_contact_cm(w._bull, "left", Ep2TownQuad.grip_world(w._quad, "Left"), Ep2BullHero.LEFT_PALM_M * h)
				break
		a.started = started
		shot["two" if two else "one"] = a
		print("RIDE_FIRE ", "two" if two else "one", " ", a)
		for i in 60:
			w.step(DT)
			await get_tree().process_frame
	var o: Dictionary = shot.one
	var t: Dictionary = shot.two
	# a draw is a quick hand, not a teleport: the stock's wrist never moves faster than 6 m/s on the quad (10 cm a frame), the recoil snap aside
	check("ride fire: the Winchester stays in its fender boot until his right palm is on it, then glides with the hand (drift %.1f / %.1f cm; fastest grip move %.1f / %.1f cm a frame)" % [float(o.boot_drift), float(t.boot_drift), float(o.jump), float(t.jump)],
		bool(o.started) and bool(t.started) and float(o.boot_drift) < 0.5 and float(t.boot_drift) < 0.5 and float(o.jump) < 10.0 and float(t.jump) < 10.0)
	check("ride fire ONE hand: right palm on the stock wrist while it carries the rifle, left palm stays on its bar, the round goes off with the rifle on the bear (palm %.1f cm over %d frames, bar %.1f cm, aim %.1f deg, arm skin stretch %.1f cm)" % [float(o.hand_r), int(o.n_on), float(o.bar_l), float(o.aim_deg), float(o.stretch)],
		Ep2SpatialFit.report("woods_ride", "inferno", "ride_fire_one_hand", maxf(float(o.hand_r), float(o.bar_l)), int(o.n_on) > 20 and bool(o.fired) and bool(o.shown) and int(o.n_off) == 0
			and Ep2SpatialFit.ok_le(maxf(float(o.hand_r), float(o.bar_l)), Ep2SpatialFit.HAND_TOL_CM) and float(o.aim_deg) < 8.0 and float(o.stretch) < BARS_STRETCH_CM))
	check("ride fire TWO hands: right palm on the wrist, left under the fore-end, rifle on the bear when it fires (%.1f / %.1f cm, aim %.1f deg, arm skin stretch %.1f cm)" % [float(t.hand_r), float(t.hand_l), float(t.aim_deg), float(t.stretch)],
		Ep2SpatialFit.report("woods_ride", "inferno", "ride_fire_two_hands", maxf(float(t.hand_r), float(t.hand_l)), int(t.n_off) > 20 and bool(t.fired) and bool(t.shown)
			and Ep2SpatialFit.ok_le(maxf(float(t.hand_r), float(t.hand_l)), Ep2SpatialFit.HAND_TOL_CM) and float(t.aim_deg) < 8.0 and float(t.stretch) < BARS_STRETCH_CM))
	check("ride fire TWO hands: the quad slows while no hand is on the bars (%.1f -> %.1f m/s)" % [float(t.v0), float(t.v_min)],
		float(t.v_min) < float(t.v0) * 0.95 and float(t.v_min) > float(t.v0) * 0.7)
	check("ride fire: both palms back on the handlebar grips after each shot (one %.1f / %.1f cm, two %.1f / %.1f cm)" % [float(o.back_r), float(o.back_l), float(t.back_r), float(t.back_l)],
		maxf(maxf(float(o.back_r), float(o.back_l)), maxf(float(t.back_r), float(t.back_l))) <= Ep2SpatialFit.HAND_TOL_CM)
	# the chamber's own decision: a bear on him while he rides - every round goes off with the rifle visible and in his hand
	w._bull_ride_cd = 0.0
	w._health = 1
	var br: Ep2BearBrain = w.get_bears()[0]
	var bf := Vector3(sin(w._quad_yaw), 0.0, cos(w._quad_yaw))
	var bl := Vector3(bf.z, 0.0, -bf.x)
	var shots0: int = w.get_bull_shots()
	var bad: Array = []
	for i in 60 * 6:
		if i % 20 == 0 and not br.is_dead():
			br.actor.position = w._bull.position + bf * 6.0 - bl * 7.0
			br.actor.position.y = w._bull.position.y - 1.0
			br.alarm(w._player_pos)
		var before: int = w.get_bull_shots()
		w.step(DT)
		if w.get_bull_shots() > before and not (hero.rifle.visible and hold.ride_right >= 1.0 and hold.ride_draw >= 1.0):
			bad.append("t%.2f vis %s right %.2f draw %.2f" % [i * DT, hero.rifle.visible, hold.ride_right, hold.ride_draw])
		await get_tree().process_frame
	check("ride fire in the chamber: a bear beside the quad draws fire, and every round leaves a drawn rifle in his hand (%d rounds)" % (w.get_bull_shots() - shots0),
		w.get_bull_shots() > shots0 and bad.is_empty(), str(bad))
	w.queue_free()
	await get_tree().process_frame


## Founder 2026-12-01 ("yes"): the Winchester never pops into its fender boot or out of it - he sits down with it in his hands and puts it in
## the boot (woods mount, town ride-off), and takes it out into both hands before he swings off (town). Every frame the rifle is visible and
## either in a palm or in the boot, and its grip never jumps.
func _ride_boot() -> void:
	var w: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(w)
	w.setup(0, [], 0)
	w.set_physics_process(false)
	w.debug_invulnerable = true
	await get_tree().process_frame
	Ep2SpatialFit.attach_tap(w._bull)
	w._bull.position = w.QUAD_POS + Vector3(1.4, 0.0, 0.0)
	for i in 30:
		w.step(DT)
		await get_tree().process_frame
	var acc: Dictionary = _boot_acc()
	w._bull_swing_on()
	for i in 60 * 3:
		w.step(DT)
		await get_tree().process_frame
		_sample_boot(w._bull, w._quad, acc)
	check("rifle boot, woods mount: from his hands into the fender boot as he sits - always in a palm or the boot, never hidden (%s)" % _boot_note(acc), _boot_ok(acc), str(acc.get("bad", [])))
	w.queue_free()
	await get_tree().process_frame
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	await get_tree().process_frame
	town._quad_comes_back()
	Ep2SpatialFit.attach_tap(town._bull)
	var tacc: Dictionary = _boot_acc()
	var ridden: int = 0
	for i in 60 * 12:
		if i == 180:
			town._quad.park_here()             # stops where it is (as it does when Lil Blunt stands in the lane): the headless street is not stepped
		town._tick_bull_back(DT)
		town._bull.step(DT)
		await get_tree().process_frame
		if town._quad.is_parked or ridden > 0:
			ridden += 1
			_sample_boot(town._bull, town._quad, tacc)
		if town._bull_task != "riding" and ridden > 0:
			ridden += 100
		if ridden > 160:
			break
	check("rifle boot, town dismount: out of the boot into both hands before he swings off - always in a palm or the boot, never hidden (%s)" % _boot_note(tacc),
		_boot_ok(tacc) and town._bull_task != "riding", str(tacc.get("bad", [])))
	var oacc: Dictionary = _boot_acc()
	town._ride_off()
	for i in 60 * 2:
		town._tick_ride_off(DT)
		town._bull.step(DT)
		await get_tree().process_frame
		_sample_boot(town._bull, town._quad, oacc)
	check("rifle boot, town ride-off: back in the saddle, from his hands into the boot (%s)" % _boot_note(oacc), _boot_ok(oacc))
	town.queue_free()
	await get_tree().process_frame


func _boot_acc() -> Dictionary:
	return {"n": 0, "held": 0, "boot": 0, "palm": 0.0, "drift": 0.0, "jump": 0.0, "hidden": 0, "bad": [], "last": Vector3.INF, "clip": "", "cls": ""}


func _boot_note(a: Dictionary) -> String:
	return "%d frames: %d held, worst palm %.1f cm; %d in the boot, drift %.1f cm; %d hidden; fastest grip move %.1f cm a frame" % [int(a.n), int(a.held), float(a.palm), int(a.boot), float(a.drift), int(a.hidden), float(a.jump)]


func _boot_ok(a: Dictionary) -> bool:
	return int(a.n) > 30 and int(a.held) > 10 and int(a.boot) > 10 and int(a.hidden) == 0 and (a.bad as Array).is_empty() and float(a.palm) <= Ep2SpatialFit.HAND_TOL_CM \
		and float(a.drift) < 0.5 and float(a.jump) < 10.0


## One drawn frame: the rifle is in his right palm (the standing hold, or a ride hand on it) or sitting in the quad's boot.
func _sample_boot(bull: Ep2Actor, quad: Node3D, a: Dictionary) -> void:
	var hero: Ep2BullHero = bull.get_node_or_null("BullHero") as Ep2BullHero
	var hold: Ep2BullHipFire = Ep2BullHipFire.of(bull)
	if hero == null or hold == null or hero.rifle == null or not bull.is_visible_in_tree():
		return
	var rifle: Node3D = hero.rifle
	a.n = int(a.n) + 1
	if not rifle.is_visible_in_tree():
		a.hidden = int(a.hidden) + 1
		return
	var g: Vector3 = rifle.global_transform * Ep2BullHipFire.WRIST_GRIP
	var gl: Vector3 = quad.global_transform.affine_inverse() * g        # on the quad's frame: the quad's own roll is not the rifle's move
	var riding: bool = hold.bars >= 0.999
	var cls: String = "boot" if riding and hold.ride_draw <= 0.0 and hold.ride_right < 1.0 else "hand"
	# the one frame his clip switches stand <-> sit is an instant body change older than the boot (woods_quad._bull_mount, the town's seat
	# and dismount spot): a rifle still in his hands goes with them on that frame, so that frame is left out of the glide measure (the palm
	# is still measured on it) - but a rifle that changes between his hands and the boot is measured on EVERY frame (no snap into the boot)
	if (a.last as Vector3).is_finite() and (bull.current_clip() == str(a.clip) or cls != str(a.cls)):
		a.jump = maxf(float(a.jump), gl.distance_to(a.last) * 100.0)
	a.last = gl
	a.clip = bull.current_clip()
	a.cls = cls
	if cls == "boot":
		a.boot = int(a.boot) + 1
		var bl: Transform3D = Ep2TownQuad.boot_local(hold.rifle_scale)
		a.drift = maxf(float(a.drift), gl.distance_to(bl * Ep2BullHipFire.WRIST_GRIP) * 100.0)
	elif (riding and hold.ride_right >= 1.0) or (not riding and hold.hold >= 0.999):
		a.held = int(a.held) + 1
		var h: float = bull.height_m / 2.4
		a.palm = maxf(float(a.palm), Ep2SpatialFit.hand_contact_cm(bull, "right", g, Ep2BullHipFire.RIGHT_GRIP_M * h))
	elif (a.bad as Array).size() < 5:
		(a.bad as Array).append("neither: bars %.2f hold %.2f right %.2f draw %.2f" % [hold.bars, hold.hold, hold.ride_right, hold.ride_draw])


func _sample_bars(bull: Ep2Actor, quad: Node3D, acc: Dictionary, stretch: bool) -> void:
	var hold: Ep2BullHipFire = Ep2BullHipFire.of(bull)
	if bull == null or quad == null or hold == null or not bull.is_visible_in_tree():
		return
	var h: float = bull.height_m / 2.4
	# a hand that has left its bar for the rifle (founder 2026-12-01: he draws and fires from the saddle) is measured on the rifle instead
	# (_ride_fire); every other frame it must be on its grip
	if hold.ride_right <= 0.0:
		acc.r = maxf(float(acc.r), Ep2SpatialFit.hand_contact_cm(bull, "right", Ep2TownQuad.grip_world(quad, "Right"), Ep2BullHero.RIGHT_PALM_M * h))
	if hold.ride_left <= 0.0:
		acc.l = maxf(float(acc.l), Ep2SpatialFit.hand_contact_cm(bull, "left", Ep2TownQuad.grip_world(quad, "Left"), Ep2BullHero.LEFT_PALM_M * h))
	acc.n = int(acc.n) + 1
	if stretch:
		acc.stretch = maxf(float(acc.stretch), Ep2SpatialFit.skin_stretch_cm(bull, PackedStringArray(ARM_BONES)))


## Both palms against the rifle prop's measured grip markers (Ep2BullHipFire.WRIST_GRIP / FORE_GRIP), on the final drawn pose, on every frame
## the rifle is visible (B1).
func _sample_grip(bull: Ep2Actor, rifle: Node3D, acc: Dictionary) -> void:
	if bull == null or rifle == null or not rifle.is_visible_in_tree():
		return
	var hold: Ep2BullHipFire = Ep2BullHipFire.of(bull)
	var h: float = bull.height_m / 2.4
	var r: float = Ep2SpatialFit.hand_contact_cm(bull, "right", rifle.global_transform * Ep2BullHipFire.WRIST_GRIP, Ep2BullHipFire.RIGHT_GRIP_M * h)
	var l: float = Ep2SpatialFit.hand_contact_cm(bull, "left", rifle.global_transform * Ep2BullHipFire.FORE_GRIP, Ep2BullHipFire.LEFT_GRIP_M * h)
	acc.n = int(acc.n) + 1
	if l > float(acc.left) and hold != null:
		acc.left_note = "solver %.1f cm hold %.2f w %.2f" % [hold.left_error * 100.0, hold.hold, hold.weight]
	acc.right = maxf(float(acc.right), r)
	acc.left = maxf(float(acc.left), l)


## Which bones lie outside `box` (world), worst first - names the arm or prop that pokes through a wall.
func _bones_outside(actor: Node, box: AABB) -> String:
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(actor)
	var out: Array = []
	for b in sk.get_bone_count():
		var p: Vector3 = Ep2SpatialFit.bone_world(sk, b).origin
		var o: Vector3 = Ep2SpatialFit.overflow_cm(AABB(p, Vector3.ZERO), box)
		var m: float = maxf(o.x, maxf(o.y, o.z))
		if m > 0.0:
			out.append([m, sk.get_bone_name(b)])
	out.sort()
	out.reverse()
	return str(out.slice(0, 5))


## Lowest point of an actor's meshes in world space, from its skinned bones (bone cloud) and unskinned mesh boxes.

## Lowest point of an actor's meshes in world space, from its skinned bones (bone cloud) and unskinned mesh boxes.
func _lowest_mesh_y(actor: Node3D) -> float:
	var low: float = INF
	for mi in actor.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		if m.skin == null:
			low = minf(low, (m.global_transform * m.mesh.get_aabb()).position.y)
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(actor)
	if sk != null:
		# skinned: the mesh box at bind pose rotated with the model (headless does not deform skins)
		for mi in sk.find_children("*", "MeshInstance3D", true, false):
			var m2: MeshInstance3D = mi
			if m2.mesh != null:
				low = minf(low, (m2.global_transform * m2.mesh.get_aabb()).position.y)
	return low


## The skinned vertex with the smallest x, with its dominant bone (diagnosis for a containment failure).

## The skinned vertex with the smallest x, with its dominant bone (diagnosis for a containment failure).
func _extreme_vertex(actor: Node) -> String:
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(actor)
	var best := Vector3(INF, 0, 0)
	var best_bone: String = ""
	for mi in sk.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.skin == null:
			continue
		for si in m.mesh.get_surface_count():
			var arr: Array = m.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var w: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per: int = bones.size() / maxi(v.size(), 1)
			for i in range(0, v.size(), 3):
				var p := Vector3.ZERO
				var ws: float = 0.0
				var top: float = 0.0
				var top_b: int = -1
				for k in per:
					var wk: float = w[i * per + k]
					if wk <= 0.0:
						continue
					var bi: int = bones[i * per + k]
					var bb: int = m.skin.get_bind_bone(bi)
					if bb < 0:
						bb = sk.find_bone(m.skin.get_bind_name(bi))
					p += (Ep2SpatialFit.bone_world(sk, bb) * m.skin.get_bind_pose(bi) * v[i]) * wk
					ws += wk
					if wk > top:
						top = wk
						top_b = bb
				if ws > 0.0 and p.x / ws < best.x:
					best = p / ws
					best_bone = sk.get_bone_name(top_b) + " w%.2f" % top
	return "%s %s" % [str(best.snapped(Vector3.ONE * 0.01)), best_bone]


## B6: Rich's motion over the Sharps intro at the lit case (image12) and 10 s at his counter: per-bone angular velocity from the
## final drawn pose. Jitter = a bone whose turn direction reverses at speed (frame-to-frame), the signature of a look-at or
## blend fighting the clip. Prints the worst bones so the cause can be named; the gate is "no reversal spikes".
## A reversal faster than this on BOTH frames (10 degrees a frame each way at 60 fps) is a twitch a player sees. Baseline 2026-11-29: his
## hands flipped 134 degrees in one frame (8037 deg/s); after the fix the worst reversal is 12 then 4.6 degrees (733 -> 279 deg/s).
const RICH_SPIKE_DPS := 600.0
func _rich_motion() -> void:
	var c: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate() as GoldTownChamber
	add_child(c)
	c.set_physics_process(false)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var rich: Ep2TownFolk = c._rich
	check("B6 Rich is in the Armory", rich != null and c._rich_brain != null)
	if rich == null or c._rich_brain == null:
		c.queue_free()
		return
	var ap: AnimationPlayer = rich.anim_player()
	if ap:
		ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(rich)
	Ep2SpatialFit.attach_tap(rich)
	c._beat = GoldTownChamber.Beat.ARMORY
	c._show_active = false
	c._hold = 0.0
	c._player_pos = c._rich_brain.world("player")
	var prev: Array = []
	var prev_axis: Array = []
	var spikes: Dictionary = {}
	var peak: Dictionary = {}
	var pops: Array = []
	var spike_log: Array = []
	var frames: int = 0
	# his right hand ON the Sharps whenever it is out of its rest (the hand-over to the held clip must not take the hand off it)
	var grip_frames: int = 0
	var grip_worst: float = 0.0
	var grip_at: String = ""
	var hand_bone: int = -1
	var swap_from: Vector3 = Vector3.INF          # the free rifle's last drawn place before it goes onto his hand bone
	var swap_jump: float = -1.0
	var swap_org: Vector3 = Vector3.INF
	if c._case != null and c._case._ik.has("Right"):
		hand_bone = sk.find_bone((c._case._ik["Right"] as Ep2ArmIK).bone_names[2])
	for i in int(25.0 / DT):
		c.step(DT)
		if ap:
			ap.advance(DT)
		await get_tree().process_frame
		if c._case != null and c._case.rifle != null:
			# the first drawn frame with the rifle on his hand bone, against the free rifle's last drawn place
			var held: Node3D = rich.held_prop("Sharps")
			if held != null and swap_jump < 0.0 and swap_from.is_finite():
				swap_jump = swap_from.distance_to(held.global_transform * RICH_POSE.wrist_on_rifle("Right")) * 100.0
				print("  B6 swap: free grip %s held grip %s | free origin %s held origin %s" % [str(swap_from), str(held.global_transform * RICH_POSE.wrist_on_rifle("Right")), str(swap_org), str(held.global_position)])
			if c._case.rifle.visible:
				swap_from = c._case.rifle.global_transform * RICH_POSE.wrist_on_rifle("Right")
				swap_org = c._case.rifle.global_position
		if hand_bone >= 0 and c._case.rifle != null and c._case.rifle.visible \
				and c._case.rifle.global_position.distance_to(c._case.rest_point()) > 0.01:
			var want: Vector3 = c._case.rifle.global_transform * RICH_POSE.wrist_on_rifle("Right")
			var gap: float = Ep2SpatialFit.bone_world(sk, hand_bone).origin.distance_to(want) * 100.0
			grip_frames += 1
			if gap > grip_worst:
				grip_worst = gap
				grip_at = "t %.2f stage %s st %.2f" % [i * DT, str(c._intro.stage if c._intro else -1), c._intro.stage_time() if c._intro else -1.0]
		var cur: Array = []
		for b in sk.get_bone_count():
			cur.append(Ep2SpatialFit.bone_world(sk, b).basis.get_rotation_quaternion())
		if prev.size() == cur.size():
			frames += 1
			var axes: Array = []
			for b in cur.size():
				var qa: Quaternion = prev[b]
				var qb: Quaternion = cur[b]
				if qa.dot(qb) < 0.0:
					qb = -qb                                  # q and -q are the same turn: measure the short way round
				var dq: Quaternion = qb * qa.inverse()
				var ang: float = rad_to_deg(2.0 * acos(clampf(absf(qa.dot(qb)), 0.0, 1.0))) / DT
				var ax: Vector3 = dq.get_axis() if dq.get_angle() > 1e-4 else Vector3.ZERO
				axes.append([ax, ang])
				var n: String = sk.get_bone_name(b)
				peak[n] = maxf(float(peak.get(n, 0.0)), ang)
				if prev_axis.size() == cur.size():
					var pa: Array = prev_axis[b]
					if ang > RICH_SPIKE_DPS and float(pa[1]) > RICH_SPIKE_DPS and (pa[0] as Vector3).dot(ax) < -0.5:
						spikes[n] = int(spikes.get(n, 0)) + 1
						if spike_log.size() < 6 and not n.contains("Index") and not n.contains("Middle") and not n.contains("Ring") and not n.contains("Pinky") and not n.contains("Thumb"):
							spike_log.append("t %.2f stage %s st %.2f clip %s %s %.0f->%.0f deg/s" % [i * DT, str(c._intro.stage if c._intro else -1), c._intro.stage_time() if c._intro else -1.0, rich.current_clip(), n, float(pa[1]), ang])
			prev_axis = axes
			for b in cur.size():
				var degf: float = float(axes[b][1]) * DT
				if degf > 30.0 and pops.size() < 12:
					var ikd: String = ""
					if c._case != null:
						for sd in c._case._ik:
							var ik: Ep2ArmIK = c._case._ik[sd]
							ikd += " %s inf %.2f short %.2f tgt %s" % [sd, ik.influence, ik.shortfall, str(ik.target_world.snapped(Vector3.ONE * 0.01))]
					pops.append("t %.2f stage %s st %.2f clip %s %s %.0f deg |%s" % [i * DT, str(c._intro.stage if c._intro else -1), c._intro.stage_time() if c._intro else -1.0, rich.current_clip(), sk.get_bone_name(b), degf, ikd])
					break
		prev = cur
	var top: Array = []
	for n in peak:
		top.append([float(peak[n]), n])
	top.sort()
	top.reverse()
	print("  B6 rich peak deg/s: ", str(top.slice(0, 8)))
	print("  B6 rich reversal spikes: ", str(spikes), " stage ", str(c._intro.stage if c._intro else -1), " frames ", frames)
	print("  B6 rich pops (> 30 deg in one frame): ", "\n    ".join(pops))
	print("  B6 rich reversals: ", "\n    ".join(spike_log))
	check("B6 Rich: his right hand stays on the Sharps' grip whenever it is out of the case (within 3 cm, %d frames)" % grip_frames,
		Ep2SpatialFit.report("armory_intro", "rich", "hand_contact_right", grip_worst, grip_frames > 30 and grip_worst <= 3.0), "worst %.1f cm at %s" % [grip_worst, grip_at])
	check("B6 Rich: the Sharps goes onto his hand bone where it is, no jump (within 1.5 cm)",
		Ep2SpatialFit.report("armory_intro", "rich", "swap_jump", swap_jump, swap_jump >= 0.0 and swap_jump <= 1.5), "%.1f cm" % swap_jump)
	check("B6 Rich: no bone snaps more than 30 degrees in one frame (a pop the eye reads as a twitch)",
		Ep2SpatialFit.report("rich_intro", "rich", "pops", float(pops.size()), pops.is_empty()), "%d pops" % pops.size())
	var total: int = 0
	for n in spikes:
		total += int(spikes[n])
	check("B6 Rich: no twitch (bone reversing at > %d deg/s) over 25 s of the lit-case intro" % int(RICH_SPIKE_DPS),
		Ep2SpatialFit.report("rich_intro", "rich", "reversal_spikes", float(total), total == 0), "%d spikes %s" % [total, str(spikes)])
	c.queue_free()
	await get_tree().process_frame


## B10 (2026-11-29 brief: "check the woods floor and the road for any leaves or foliage that still hover"): every scattered fern in the
## wood (the builder's own placement records: MultiMesh transforms read back as identity headless) has its lowest point on or in the
## forest floor under it - never above. Measured 2026-11-30: 12149 ferns, all 5 cm into the ground; nothing hovered.
func _woods_foliage() -> void:
	var wood: WoodsQuadChamber = load("res://src/episode2/chamber/woods_quad.tscn").instantiate()
	add_child(wood)
	wood.setup()
	await get_tree().process_frame
	var fern: Mesh = wood._kit_meshes.get("Fern")
	check("B10 the forest kit's fern is loaded", fern != null)
	if fern == null:
		wood.queue_free()
		return
	var bb: AABB = fern.get_aabb()
	var n: int = 0
	var worst: float = -INF
	var worst_at: String = ""
	for cell in wood._fern_cells.values():
		for f in cell:
			var xf: Transform3D = f[5]
			var low: float = INF
			for i in 8:
				low = minf(low, (xf * bb.get_endpoint(i)).y)
			var gap: float = (low - wood._obstacles.ground_at(Vector3(xf.origin.x, 0.0, xf.origin.z))) * 100.0
			n += 1
			if gap > worst:
				worst = gap
				worst_at = str(xf.origin.snapped(Vector3.ONE * 0.01))
	check("B10 the wood has its ferns (%d placed)" % n, n > 1000)
	check("B10 no fern hovers: every one's lowest point is on or in the floor (worst %.1f cm at %s)" % [worst, worst_at],
		Ep2SpatialFit.report("woods", "fern", "ground_contact", worst, worst <= 0.5))
	wood.queue_free()
	await get_tree().process_frame


## B8: the horse walks INTO the lake to drink - its forefeet stand on the lake bed under the water (not on the bank), its hind feet on the
## ground behind, its muzzle on the surface, ripples running - and it can still be mounted (E) from the bank.
func _horse_drinks() -> void:
	var c: LogansLakeChamber = load("res://src/episode2/chamber/logans_lake.tscn").instantiate() as LogansLakeChamber
	c.handoff = {"arrived_mounted": true}
	add_child(c)
	c.set_physics_process(false)
	c.bind_armory(Ep2ArmoryState.post_hideout())
	c.setup(0, [], 0)
	await get_tree().process_frame
	var horse: Node3D = c.get_horse_node()
	Ep2SpatialFit.attach_tap(horse)
	for i in 60 * 14:
		c.step(DT)
		await get_tree().process_frame
		if c.get_horse_state() == "drink" and i > 60 * 4:
			break
	for i in 60 * 3:
		c.step(DT)
		await get_tree().process_frame
	check("B8 the horse is drinking", c.get_horse_state() == "drink" and c.get_horse_clip() == "horse_graze", c.get_horse_state())
	print("  B8 horse at %s rot %s forefeet %s ground there %.3f" % [str(horse.position), str(horse.rotation), str(c.horse_forefeet()), c._hoof_ground(c.horse_forefeet())])
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(horse)
	var water: float = Ep2LoganSkiff.WATER_Y
	var fore_depth: float = INF
	var fore_gap: float = 0.0
	var hind_gap: float = 0.0
	for side in ["FL_ho", "FR_ho", "HL_ho", "HR_ho"]:
		var b: int = sk.find_bone(side)
		if b < 0:
			continue
		var p: Vector3 = Ep2SpatialFit.bone_world(sk, b).origin
		var sole: float = p.y - Ep2SpatialFit.sole_offset(horse)
		var gap: float = (sole - c._hoof_ground(p)) * 100.0
		if side.begins_with("F"):
			fore_depth = minf(fore_depth, (water - c._hoof_ground(p)) * 100.0)
			fore_gap = gap if absf(gap) > absf(fore_gap) else fore_gap
		else:
			hind_gap = gap if absf(gap) > absf(hind_gap) else hind_gap
	check("B8 both forefeet stand IN the water (the bed under them is >= 8 cm below the surface)",
		Ep2SpatialFit.report("lake_drink", "horse", "forefeet_depth", fore_depth, fore_depth >= 8.0), "%.1f cm deep" % fore_depth)
	check("B8 ...on the lake bed, not floating or sunk in it (within 3 cm)",
		Ep2SpatialFit.report("lake_drink", "horse", "forefeet_ground", fore_gap, absf(fore_gap) <= 3.0), "%.1f cm" % fore_gap)
	check("B8 ...hind feet on the ground behind (within 3 cm)",
		Ep2SpatialFit.report("lake_drink", "horse", "hind_ground", hind_gap, absf(hind_gap) <= 3.0), "%.1f cm" % hind_gap)
	var neck: Ep2HorseDrinkNeck = c.get_horse_neck()
	var mz: float = neck.error_m * 100.0 if neck != null else NAN
	check("B8 the muzzle is ON the surface (within 3 cm)",
		Ep2SpatialFit.report("lake_drink", "horse", "muzzle_surface", mz, not is_nan(mz) and absf(mz) <= 3.0), "%.1f cm, neck weight %.2f" % [mz, neck.weight if neck else -1.0])
	var rip: Ep2WaterRipples = c.find_child("HorseRipples", true, false) as Ep2WaterRipples
	check("B8 rings spread where hooves and muzzle meet the water", rip != null and rip.live_count() > 0, str(rip.live_count() if rip else -1))
	# mountable from the bank path's water edge
	c._player_pos = Vector3(-4.1, Ep2LakeLandform.path_height(5.0), 5.0)
	c._beat = LogansLakeChamber.Beat.STAGE if c._beat == LogansLakeChamber.Beat.INVESTIGATE else c._beat
	check("B8 ...and E still mounts him from the bank", c.can_mount_horse(), "dist %.2f" % Vector2(c._player_pos.x - horse.position.x, c._player_pos.z - horse.position.z).length())
	c.queue_free()
	await get_tree().process_frame


## B7 (founder 2026-11-29: "I want the bartender to be able to move his arms and I want the man Lil Blunt stands off to also be able
## to move his arms better"). Every contact is measured on the CPU-skinned HAND VERTICES (Ep2SpatialFit.skinned_bone_points), not on a
## bone: the barman's palms lie on the bar top and never in it, he holds the glass by its rim, his bottle's mouth is over the glass
## when it tips; the stranger's hand hovers over the holstered Borchardt, closes on its grip before the gun moves, carries it to where
## the founder's baked Draw mesh aimed it, kicks up on the shot and flies up as he falls. Clip time is driven by hand (manual
## AnimationPlayer) so every sample is exactly where the clip says.
## Measured 2026-11-30 (branch claude/new-fixes-b7-arms): palms on the bar within 0.4 cm, 0 skin points in the bar, rim on his skin within 0.6 cm,
## bottle mouth 3.8 cm off the glass's axis; stranger hovers 3.0-4.7 cm over the grip, skin 0.8 cm from it at the grip and aimed, gun 0.0 cm
## from the baked aim. On master's gold_town.gd all 15 of these checks FAIL (no clips, no rig).
const BAR_SAMPLES := 48
const BAR_STRETCH_CM := 13.0     # fused hands webbed 60-87 cm before _cut_webs; noisy arm weights tore his elbow 20+ cm before _smooth_arm_weights (now ~11)
const DUEL_STRETCH_CM := 11.0    # least-squares weights tore the elbow 25-27 cm; a hard arm/torso line stretched the shoulder 17 (now ~9)
const BAR_TOP_Y := 1.2          # the saloon bar's top (Twn_Bar's flat top, measured 2026-11-30)
func _duel_and_bar_arms() -> void:
	var town: GoldTownChamber = load("res://src/episode2/chamber/gold_town.tscn").instantiate() as GoldTownChamber
	add_child(town)
	town.set_physics_process(false)
	town.setup(0, [], 0)
	await get_tree().process_frame
	await _bar_arms(town)
	await _duel_arms(town)
	town.queue_free()
	await get_tree().process_frame


func _hand_low(actor: Node, bone: String, near: Vector3 = Vector3.INF, r: float = 0.0) -> float:
	var low: float = INF
	for p in Ep2SpatialFit.skinned_bone_points(actor, bone, 0.5, 1):
		if near != Vector3.INF and Vector2(p.x - near.x, p.z - near.z).length() > r:
			continue
		low = minf(low, p.y)
	return low


func _bar_arms(town) -> void:            # untyped: the same checks run (and fail) on a build without B7
	var bt: Ep2TownFolk = town.get_bartender()
	var ap: AnimationPlayer = bt.anim_player()
	var clips_ok: bool = ap != null
	for clip in ["Wipe", "Lean", "Pour", "Slide"]:
		clips_ok = clips_ok and ap.has_animation(clip)
	check("B7 bar: the barman has work clips built from his own rig (Wipe, Lean, Pour, Slide)", clips_ok, str(ap.get_animation_list() if ap else []))
	var bar_box := AABB()
	for n in town.find_children("Twn_Bar_geo", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n
		bar_box = m.global_transform * m.get_aabb()
	var top: float = BAR_TOP_Y
	if not clips_ok or bar_box.size == Vector3.ZERO:
		for what in ["hands on the bar top", "the rag hand wipes", "no skin torn", "no hand in the bar (clips)", "glass held by the rim, bottle over it",
				"no hand in the bar (serve, idle round)", "the glass is served and slides"]:
			check("B7 bar: %s - NOT MEASURABLE: he has no arm clips" % what, false)
		return
	# the bar's body up to its top (the box of Twn_Bar_geo also holds the bottles standing on it): skin more than 1.5 cm inside it
	var inside := AABB(bar_box.position, Vector3(bar_box.size.x, top - bar_box.position.y, bar_box.size.z)).grow(-0.015)
	# Wipe + Lean: both hands' lowest skin on the bar top at every sample, the rag hand moving
	var worst: float = 0.0
	var worst_at: String = ""
	var through: int = 0
	var through_at: String = ""
	var rag_min := Vector3.INF
	var rag_max := -Vector3.INF
	for clip in ["Wipe", "Lean", "Pour", "Slide"]:
		var anim: Animation = ap.get_animation(clip)
		ap.stop()
		ap.play(clip)
		for i in BAR_SAMPLES + 1:
			var t: float = anim.length * float(i) / float(BAR_SAMPLES)
			ap.seek(t, true)
			for side in ["LeftHand", "RightHand"]:
				var pts: PackedVector3Array = Ep2SpatialFit.skinned_bone_points(bt, side, 0.5, 1)
				for p in pts:
					if inside.has_point(p):
						through += 1
						through_at = "%s %s t%.2f %s" % [clip, side, t, str(p.snapped(Vector3.ONE * 0.01))]
				if clip in ["Wipe", "Lean"]:
					var gap: float = (_hand_low(bt, side) - top) * 100.0
					if absf(gap) > absf(worst):
						worst = gap
						worst_at = "%s %s t%.2f" % [clip, side, t]
					if clip == "Wipe" and side == "RightHand":
						var c: Vector3 = Ep2SpatialFit.centroid(pts)
						rag_min = rag_min.min(c)
						rag_max = rag_max.max(c)
	check("B7 bar: wiping and leaning, both hands lie ON the bar top at every sample (lowest skin within 1.5 cm; worst %.1f cm %s)" % [worst, worst_at],
		Ep2SpatialFit.report("bar", "bartender", "palm_on_bar", worst, absf(worst) <= 1.5))
	var travel: float = Vector2(rag_max.x - rag_min.x, rag_max.z - rag_min.z).length() * 100.0
	check("B7 bar: the rag hand really wipes - it travels %.0f cm over the bar in a loop (>= 8)" % travel, travel >= 8.0)
	var bar_st: float = 0.0
	var bar_st_at: String = ""
	for clip in ["Wipe", "Lean", "Pour", "Slide"]:
		ap.stop()
		ap.play(clip)
		for i in 7:
			ap.seek(ap.get_animation(clip).length * i / 6.0, true)
			var st2: float = Ep2SpatialFit.skin_stretch_cm(bt)
			if st2 > bar_st:
				bar_st = st2
				bar_st_at = "%s %d/6" % [clip, i]
	check("B7 bar: no skin torn or webbed in any of his work clips - the worst edge grows %.1f cm (%s), <= %.0f" % [bar_st, bar_st_at, BAR_STRETCH_CM],
		Ep2SpatialFit.report("bar", "bartender", "skin_stretch", bar_st, bar_st <= BAR_STRETCH_CM))
	check("B7 bar: no hand is ever inside the bar in any clip (%d skin points through%s)" % [through, (": " + through_at) if through > 0 else ""],
		Ep2SpatialFit.report("bar", "bartender", "hand_in_bar", float(through), through == 0))
	# Pour: the glass held by the rim at the set-down, the bottle's mouth over it when tipped
	var bm = town.call("get_barman")
	var spot: Vector3 = bm.pour_spot()
	var anim_p: Animation = ap.get_animation("Pour")
	ap.play("Pour")
	ap.seek(bm.SET_T, true)
	var rim: float = (_hand_low(bt, "LeftHand", spot, 0.05) - (spot.y + bm.GLASS_H)) * 100.0
	ap.seek(1.8, true)
	bm.bottle.visible = true
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(bt)
	var bxf: Transform3D = sk.global_transform * sk.get_bone_global_pose(sk.find_bone("RightHand")) * bm.bottle.transform
	var axis: Vector3 = bxf.basis.y.normalized()
	var mouth: Vector3 = bxf * Vector3(0, bm.BOTTLE_H * 0.5 / bxf.basis.y.length(), 0)
	var tilt: float = rad_to_deg(axis.angle_to(Vector3.UP))
	var off: float = Vector2(mouth.x - spot.x, mouth.z - spot.z).length() * 100.0
	var above: float = (mouth.y - (spot.y + bm.GLASS_H)) * 100.0
	check("B7 bar: he sets the glass down holding it by the rim (the skin over it %.1f cm from the rim) and pours with the bottle tipped %.0f deg, its mouth %.1f cm off the glass's axis and %.1f cm over the rim" % [rim, tilt, off, above],
		absf(rim) <= 1.5 and tilt >= 60.0 and off <= 5.0 and above > 0.0 and above <= 20.0 and anim_p.length > 2.0)
	# the serve, run as in the game (the barman's own step and the clip advancing together): the glass rides his hand, is pushed, slides
	bt.hold_clip("Lean")
	var glass: Node3D = town._glass
	var target: Vector3 = Ep2GoldTown.local_to_world("Bldg_Saloon", Vector3(-0.6, 1.2, -8.7))
	glass.visible = false
	town.call("_serve", glass, target)
	var carry_gap: float = 0.0
	var below: float = 0.0
	var steps: int = 0
	var serve_through: int = 0
	var serve_through_at: String = ""
	while bm.is_serving() and steps < 60 * 8:
		bm.step(DT)                                     # advances his clip, then places the glass on that pose
		steps += 1
		for side in ["LeftHand", "RightHand"]:            # every frame, blends between clips included
			for q in Ep2SpatialFit.skinned_bone_points(bt, side, 0.5, 2):
				if inside.has_point(q):
					serve_through += 1
					if serve_through == 1:
						serve_through_at = "first at %s t%.2f %s %s" % [bm._phase, bm._t, side + " " + str(ap.current_animation) + "@%.2f" % ap.current_animation_position, str(q.snapped(Vector3.ONE * 0.01))]
		var gp: Vector3 = glass.position
		# the glass's foot (radius 5 cm) over the bar's footprint: its base must not be below the top
		for k in 8:                                                     # its foot's rim (radius 5 cm), wherever it is over the bar
			var foot: Vector3 = glass.global_transform * Vector3(0.05 * cos(TAU * k / 8.0), 0.0, 0.05 * sin(TAU * k / 8.0))
			if foot.x >= bar_box.position.x and foot.x <= bar_box.end.x and foot.z >= bar_box.position.z and foot.z <= bar_box.end.z:
				below = minf(below, (foot.y - top) * 100.0)
		if (bm._phase == "pour" and bm._t >= bm.FETCH_T and bm._t < bm.SET_T) or (bm._phase == "slide" and bm._t < bm.SLIDE_RELEASE):
			# his hand ON the glass: the skin over its mouth rests on the rim (as the set-down was solved)
			# measured in the glass's own frame (held by the rim it tips with his hand): the skin over its mouth vs the rim
			var to_g: Transform3D = glass.global_transform.affine_inverse()
			var lowg: float = INF
			for q in Ep2SpatialFit.skinned_bone_points(bt, "LeftHand", 0.5, 1):
				var lq: Vector3 = to_g * q
				if Vector2(lq.x, lq.z).length() <= 0.05:
					lowg = minf(lowg, lq.y)
			var cg: float = (lowg - bm.GLASS_H) * 100.0
			if OS.has_environment("B7_DEBUG"):
				print("    serve %s t%.2f glass %s rim gap %.1f" % [bm._phase, bm._t, str(gp.snapped(Vector3.ONE * 0.001)), cg])
			if absf(cg) > absf(carry_gap):
				carry_gap = cg
	var end_off: float = glass.position.distance_to(target) * 100.0
	# ...and a whole idle round after it (lean -> wipe -> lean, the blends between them), every third frame
	var idle_steps: int = int((bm.WIPE_S + bm.LEAN_S + 1.0) / DT)
	for f in idle_steps:
		bm.step(DT)
		if f % 3 != 0:
			continue
		for side in ["LeftHand", "RightHand"]:
			for q in Ep2SpatialFit.skinned_bone_points(bt, side, 0.5, 3):
				if inside.has_point(q):
					serve_through += 1
					if serve_through == 1:
						serve_through_at = "first at idle %s@%.2f %s %s" % [str(ap.current_animation), ap.current_animation_position, side, str(q.snapped(Vector3.ONE * 0.01))]
	check("B7 bar: through a whole serve and an idle round, clip blends included, neither hand goes into the bar (%d skin points through%s)" % [serve_through, (": " + serve_through_at) if serve_through > 0 else ""],
		Ep2SpatialFit.report("bar_serve", "bartender", "hand_in_bar", float(serve_through), steps > 0 and serve_through == 0))
	check("B7 bar: served in %.1f s - while his hand carries or pushes the glass his skin rests on its rim (worst %.1f cm, <= 2), it never sinks into the bar (%.1f cm), and it slides to the customer's place (%.1f cm off)" % [steps * DT, carry_gap, below, end_off],
		steps > 60 * 3 and not bm.is_serving() and absf(carry_gap) <= 2.0 and below >= -0.5 and end_off <= 1.0 and glass.visible)


## The skin of the stranger's whole gun hand: palm, fingers and thumb each have a bone.
func _gun_hand_skin(opp: Node3D) -> PackedVector3Array:
	var out := PackedVector3Array()
	for bone in ["RightHand", "RightFingers", "RightFingerTips", "RightThumb"]:
		out.append_array(Ep2SpatialFit.skinned_bone_points(opp, bone, 0.5, 1))
	return out


func _duel_arms(town) -> void:
	var opp: Ep2TownFolk = town.get_opponent()
	var ap: AnimationPlayer = opp.anim_player()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(opp)
	var rigged: bool = ap != null and sk != null and sk.find_bone("RightHand") >= 0
	for clip in ["Hover", "Draw", "Recoil", "Fall"]:
		rigged = rigged and ap.has_animation(clip)
	check("B7 duel: the stranger is rigged with arm clips (Hover, Draw, Recoil, Fall)", rigged, str(ap.get_animation_list() if ap else "no rig"))
	if not rigged:
		for what in ["hand hovers over the holster", "hand on the grip before the gun moves", "gun in his hand, aimed", "recoil", "arms fly up as he falls",
				"no skin torn"]:
			check("B7 duel: %s - NOT MEASURABLE: he has no arm rig" % what, false)
		return
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	opp.position = GoldTownChamber.OPP_MARK
	town._face_folk(opp, GoldTownChamber.DUEL_MARK)
	town._holster_revolver()
	await get_tree().process_frame
	var gun: Node3D = town.get_revolver()
	var holster_grip: Vector3 = gun.global_transform * GoldTownChamber.OPP_GUN_GRIP
	ap.play("Hover")
	var hover_min: float = INF
	var hover_max: float = 0.0
	for i in 9:
		ap.seek(ap.current_animation_length * i / 8.0, true)
		var d: float = Ep2SpatialFit.nearest_cm(_gun_hand_skin(opp), holster_grip)
		hover_min = minf(hover_min, d)
		hover_max = maxf(hover_max, d)
	check("B7 duel: waiting, his gun hand hovers over the holstered Borchardt - %.1f..%.1f cm off its grip (2..12: ready, not on it)" % [hover_min, hover_max],
		hover_min >= 2.0 and hover_max <= 12.0)
	# the bell: his own draw, as the town runs it
	town._opp_draws()
	var t: float = 0.0
	var grip_gap: float = NAN
	var held_early: bool = false
	while t < town.OPP_GRIP_T - 0.5 * DT:
		ap.advance(DT)
		town._tick_opp_draw(DT)
		t += DT
		held_early = held_early or gun.get_parent() != opp
	ap.seek(town.OPP_GRIP_T, true)
	grip_gap = Ep2SpatialFit.nearest_cm(_gun_hand_skin(opp), holster_grip)
	check("B7 duel: at the bell his hand comes down ONTO the holstered gun's grip (skin %.1f cm from it) before the gun leaves the holster" % grip_gap,
		not held_early and grip_gap <= 2.0 and gun.position.distance_to(GoldTownChamber.OPP_HOLSTER) < 0.01)
	for i in 30:
		ap.advance(DT)
		town._tick_opp_draw(DT)
	await get_tree().process_frame
	var aim_ref: Vector3 = opp.global_transform * GoldTownChamber.opp_gun_in_hand()
	var gun_off: float = gun.global_position.distance_to(aim_ref) * 100.0
	var g_grip: Vector3 = gun.global_transform * GoldTownChamber.OPP_GUN_GRIP
	var aim_grip: float = Ep2SpatialFit.nearest_cm(_gun_hand_skin(opp), g_grip)
	check("B7 duel: aimed, the Borchardt is IN his hand (parented to it) where the founder's Draw mesh held it (%.1f cm off) with his skin on its grip (%.1f cm)" % [gun_off, aim_grip],
		gun.get_parent() == town.get_opp_hand() and gun_off <= 2.0 and aim_grip <= 2.0)
	# his shot: the muzzle kicks up and comes back
	var muzzle0: float = (gun.global_transform * Vector3(0, 0, 0.223)).y
	town._opp_fires()
	var peak: float = muzzle0
	for i in 30:
		ap.advance(DT)
		await get_tree().process_frame
		peak = maxf(peak, (gun.global_transform * Vector3(0, 0, 0.223)).y)
	var back: float = absf((gun.global_transform * Vector3(0, 0, 0.223)).y - muzzle0) * 100.0
	check("B7 duel: his shot kicks the muzzle up %.0f cm and he brings it back down (%.1f cm from the aim)" % [(peak - muzzle0) * 100.0, back],
		peak - muzzle0 >= 0.06 and back <= 1.0)
	# shot: his arms fly up as he goes over
	var hands0: float = Ep2SpatialFit.centroid(Ep2SpatialFit.skinned_bone_points(opp, "LeftHand", 0.5, 2)).y
	opp.hold_clip("Fall")
	ap.seek(ap.current_animation_length, true)
	var hands1: float = Ep2SpatialFit.centroid(Ep2SpatialFit.skinned_bone_points(opp, "LeftHand", 0.5, 2)).y
	check("B7 duel: shot, his free arm flies up as he falls (left hand +%.0f cm)" % ((hands1 - hands0) * 100.0), hands1 - hands0 >= 0.2)
	# his skin holds together in every clip (a left hand weighted half to the hips tore into a fan, 2026-11-30)
	var worst_s: float = 0.0
	var worst_at: String = ""
	for clip in ["Idle", "Strut", "Hover", "Draw", "Recoil", "Fall"]:
		ap.stop()
		ap.play(clip)
		for i in 5:
			ap.seek(ap.get_animation(clip).length * i / 4.0, true)
			var st: float = Ep2SpatialFit.skin_stretch_cm(opp)
			if st > worst_s:
				worst_s = st
				worst_at = "%s %d/4" % [clip, i]
	check("B7 duel: no skin torn in any of his clips - the worst edge grows %.1f cm (%s), <= %.0f" % [worst_s, worst_at, DUEL_STRETCH_CM],
		Ep2SpatialFit.report("duel", "stranger", "skin_stretch", worst_s, worst_s <= DUEL_STRETCH_CM))
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE
