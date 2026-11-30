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


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [%s] %s%s" % ["PASS" if ok else "FAIL", label, ("  (" + detail + ")") if detail != "" else ""])
	if not ok:
		failures += 1


func _ready() -> void:
	await get_tree().process_frame
	print("EP2 SPATIAL FIT:")
	# Sections ship with their fixes (2026-11-30: B8, then B5, then B3/B4, then B10, then B6). Still on branch new-fixes-b-characters: the B1 two-hand grip
	# samples inside the hideout walk (Ep2BullHipFire.WRIST_GRIP / FORE_GRIP); on master's Bull they would only measure the fault B1 repairs.
	await _doorway_and_lift("player-leads")
	await _doorway_and_lift("inferno-leads")
	await _doorway_and_lift("player-waits-in-door")
	await _town_ground()
	await _rich_motion()
	await _woods_foliage()
	await _horse_drinks()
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
		var pen: float = Ep2SpatialFit.point_penetration_cm(hf._bull, hf._player_pos, PLAYER_R, PLAYER_H)
		if pen > worst_door:
			worst_door = pen
			worst_at = "player z %.2f inferno z %.2f" % [hf._player_pos.z, hf._bull.position.z]
	check("%s: the walk reaches the lift" % tag, root.get_active() == pl)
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
