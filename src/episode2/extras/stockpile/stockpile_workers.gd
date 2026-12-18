extends Node3D
## Five members of the stockpile crew: one shovels, one works the scale, one
## tends the fire, and two move ore. They keep the town's live collision circles
## and the Reserve's one inspect. Their wardrobe and work clips are depot-only.

const SITE := preload("res://src/episode2/extras/stockpile/stockpile_site.gd")
const FOLK := preload("res://src/episode2/extras/folk_mpfb/mpfb_folk.gd")
const MOTION := preload("res://src/episode2/extras/stockpile/stockpile_motion.gd")

const BODY_R := 0.42
const BARROW_R := 0.5
const DANGER_HOLD := 7.0
const PUSH_SPEED := 0.9                  # m/s on a straight, reduced at corners and stops
const LEAD := 1.65                       # from his feet to the barrow's axle along the path: the grips just ahead of his hips
const WHEEL_R := 0.22
const LOAD_HOLD := 4.0
const TIP_HOLD := 3.0
const RESERVE_REACH := 1.9
const RESERVE_LINE := "THE RESERVE. Stone and iron, sealed shut - what the town puts by is kept back here until it is needed."

## The wheelbarrow loop in the Stockpile's frame (x along the front, +z out into the yard; the back-lot miners are at x ~ -24..-30).
## Loaded from the ore pile (A) up the near lane to the yard (E, tipped there), back by the outer lane. Checked against every wall,
## blocker and worker by tests/ep2_stockpile_test.
## The U-turn is on the yard's west side: the fallen rail lies east of it, the fire pit south of the near lane.
const LOOP_LOCAL: Array = [Vector2(-23.6, 4.2), Vector2(-16.0, 5.8), Vector2(-8.0, 5.8), Vector2(-4.4, 5.8), Vector2(-3.8, 7.0),
	Vector2(-6.0, 8.4), Vector2(-16.0, 8.4), Vector2(-23.0, 6.6)]
const LOAD_AT := 0
const TIP_AT := 3
## [id, height, station (local x, z), work point (local), clip, tool]
const STATIONS: Array = [
	["sp_shovel_a", 1.78, Vector2(2.55, 5.15), Vector2(3.6, 6.0), "DepotShovel", "shovel"],
	["sp_weigher", 1.70, Vector2(-3.2, 3.56), Vector2(-3.2, 2.25), "DepotScale", "scale"],
	["sp_fire", 1.68, Vector2(-7.2, 2.75), Vector2(-6.05, 3.97), "DepotFire", "poker"],
]
const BARROWS: Array = [["sp_barrow_a", 1.80, 0.0], ["sp_barrow_b", 1.76, 0.5]]      # [id, height, start phase along the loop]
const HEAP := Vector2(3.6, 6.0)
const CRATES: Array = [Vector2(4.95, 5.0), Vector2(2.35, 7.0)]

class Worker:
	var folk: Ep2TownFolk
	var id: String = ""
	var clip: String = "Idle"
	var work: Vector3 = Vector3.ZERO
	var tool: Node3D = null
	var stowed: Transform3D = Transform3D.IDENTITY
	var job_frame: Transform3D = Transform3D.IDENTITY
	var work_weight: float = 0.0
	var phase: float = 0.0
	var pace: float = 0.0
	var grip_side: Dictionary = {}
	var support: float = 1.28
	var circle: Array = []                       # the live [Vector2, r] entry in the town's props list
	var alert_t: float = 0.0
	var danger: Vector3 = Vector3.ZERO
	var skel: Skeleton3D = null
	var hand_l: int = -1
	var hand_r: int = -1
	# a barrow pusher
	var barrow: Node3D = null
	var wheel: Node3D = null
	var load_node: Node3D = null
	var grips: Array = []
	var ik: Dictionary = {}
	var s: float = 0.0
	var hold: float = 0.0
	var loaded: bool = false
	var unloading: bool = false
	var lift: float = 0.0
	var spin: float = 0.0
	var barrow_circle: Array = []
	var axle: Vector3 = Vector3.ZERO             # where the wheel stands (kept while the barrow rests on its legs)
	var grip_mid: Vector3 = Vector3.ZERO         # the grips' midpoint in the barrow's frame, standing on its legs
	var shoulder_h: float = 1.4                  # his shoulder joint above his feet, and his arm's reach (from his own rest pose)
	var reach: float = 0.55

var workers: Array = []
var circles: Array = []                          # every live circle this node owns (all also in the town's props list)
var _loop: PackedVector3Array = PackedVector3Array()
var _cum: PackedFloat32Array = PackedFloat32Array()
var _loop_len: float = 0.0
var _town: Node = null
var _prompt_shown: bool = false
var inspected: int = 0


## Build the workers into this node (already in the tree). `props` is the town's collision list; `town` the chamber (player position,
## HUD, player control) or null in a test. Returns how many workers stand.
func build(props: Array, town: Node = null) -> int:
	_town = town
	for c in get_children():
		c.queue_free()
	workers.clear()
	circles.clear()
	if not SITE.stockpile_drawn:
		return 0
	_build_loop()
	var kit: Node3D = (load(SITE.KIT) as PackedScene).instantiate() as Node3D if ResourceLoader.exists(SITE.KIT) else null
	if kit != null:
		var heap: Node3D = _copy(kit, "NuggetHeap")
		if heap != null:
			heap.position = _w(HEAP)
			heap.rotation.y = 0.7
			add_child(heap)
		props.append([_xz(_w(HEAP)), 0.75])
	for c in CRATES:
		var cr: Node3D = Ep2GoldTown._glb(self, Ep2GoldTown.CRATE, _w(c), float(c.x), 1.0)
		if cr != null:
			props.append([_xz(_w(c)), 0.5])
	props.append([_xz(_w(Vector2(SITE.FIRE_PIT.x, SITE.FIRE_PIT.z))), 1.05])      # the pit ring is too low to be in the model's blockers
	for row in STATIONS:
		var w := _make(str(row[0]), float(row[1]), _w(row[2]), props)
		if w == null:
			continue
		w.work = _w(row[3])
		w.folk.face_point(w.work)
		w.folk.rotation.y = w.folk.facing
		w.clip = str(row[4])
		MOTION.install(w.folk, w.clip)
		w.folk.hold_clip(w.clip)
		w.phase = [0.08, 0.46, 0.24][workers.size() - 1]
		w.folk.anim_player().seek(w.phase * float(MOTION.CLIPS[w.clip]), true)
		w.job_frame = Transform3D(Basis(Vector3.UP, w.folk.facing), w.folk.position)
		w.ik = _working_arms(w.folk)
		if str(row[5]) == "shovel" and kit != null:
			w.tool = _copy(kit, "Shovel")
		elif str(row[5]) == "poker":
			w.tool = _poker()
		elif str(row[5]) == "scale":
			w.tool = _assay_pan()
		if w.tool != null:
			add_child(w.tool)
			w.stowed = _tool_pose(w.job_frame * Vector3(-.38, .02, .40), (w.job_frame.basis * Vector3(.16, 1, -.08)).normalized(), w.job_frame.basis.x)
			if w.clip == "DepotScale":
				# Set it beside the balance (top of the existing scale housing).
				w.stowed = w.job_frame * Transform3D(Basis.IDENTITY, Vector3(-.06, .40, .76))
			w.tool.global_transform = w.stowed

	for row in BARROWS:
		var start: float = float(row[2]) * _loop_len
		var w := _make(str(row[0]), float(row[1]), _at(start), props)
		if w == null:
			continue
		w.s = start
		w.loaded = start < _tip_s()
		if kit != null:
			w.barrow = _copy(kit, "Wheelbarrow")
		if w.barrow != null:
			add_child(w.barrow)
			w.wheel = w.barrow.find_child("Wheel", true, false) as Node3D
			w.load_node = w.barrow.find_child("Load", true, false) as Node3D
			for g in ["Grip_L", "Grip_R"]:
				w.grips.append(w.barrow.find_child(g, true, false))
			w.ik = _working_arms(w.folk)
			if w.grips.size() == 2 and w.grips[0] != null and w.grips[1] != null:
				w.grip_mid = ((w.grips[0] as Node3D).position + (w.grips[1] as Node3D).position) * 0.5
			_measure_arm(w)
			w.barrow_circle = [Vector2.ZERO, BARROW_R]
			props.append(w.barrow_circle)
			circles.append(w.barrow_circle)
		Ep2GroundedWalk.install(w.folk)
		MOTION.install(w.folk, "")
		w.folk.face_point(_at(start + LEAD))
		w.folk.rotation.y = w.folk.facing
		w.folk.hold_clip("DepotRest")
		_place_barrow(w, true)
		w.grip_side = _grips_by_side(w)
	if kit != null:
		kit.free()
	return workers.size()


func _make(id: String, h: float, at: Vector3, props: Array) -> Worker:
	var f: Ep2TownFolk = FOLK.make(self, id, h, Ep2GoldTown.ground_y)
	if f == null:
		return null
	f.clip_blend = 0.46
	f.max_turn_deg_s = 165.0
	f.procedural_bob = false
	f.place(at)
	var w := Worker.new()
	w.id = id
	w.folk = f
	w.skel = FOLK.skeleton(f)
	w.hand_l = FOLK.bone(f, "LeftHand")
	w.hand_r = FOLK.bone(f, "RightHand")
	w.circle = [_xz(at), BODY_R]
	props.append(w.circle)
	circles.append(w.circle)
	workers.append(w)
	return w


var _shouted: Dictionary = {}
var last_shout: String = ""
## A shot or a fight near the depot: everyone stops, sets down what he carries and looks toward it, then goes back to work.
func notify_danger(where: Vector3, radius: float = 40.0) -> void:
	for w in workers:
		if Vector2(w.folk.position.x - where.x, w.folk.position.z - where.z).length() > radius:
			continue
		w.alert_t = DANGER_HOLD
		w.danger = where
	last_shout = Ep2TownPeople.shout_from(workers.map(func(w) -> Node3D: return w.folk), where, "shot", _shouted)   # P3-E


func _process(delta: float) -> void:
	for w in workers:
		if not is_instance_valid(w.folk):
			continue
		if w.barrow != null:
			_step_barrow(w, delta)
		else:
			_step_station(w, delta)
		w.circle[0] = Vector2(w.folk.position.x, w.folk.position.z)
	_step_reserve()


## Pushing: progress along the loop unless someone (Lil Blunt, another worker or barrow) stands in the way of the wheel; dwell at the
## ore pile (loaded) and in the yard (tipped). On alert he stops where he is, sets the barrow down, lets go and looks.
func _step_barrow(w: Worker, delta: float) -> void:
	var available: bool = w.alert_t <= 0.0 and w.hold <= 0.0
	var before: float = w.s
	var next_stop: float = minf(fposmod(_load_s() - w.s, _loop_len), fposmod(_tip_s() - w.s, _loop_len))
	if next_stop < .001:
		next_stop = _tip_s() if w.s < .001 else _loop_len - _tip_s()
	if w.alert_t > 0.0:
		w.alert_t -= delta
		# Lower the handles before looking away from the cart.
		if w.lift < .29:
			w.folk.face_point(w.danger)
	elif w.hold > 0.0:
		w.hold = maxf(0.0, w.hold - delta)
		if w.unloading and w.hold < TIP_HOLD - .71:
			w.loaded = false
		elif not w.unloading and w.hold < LOAD_HOLD * .55:
			w.loaded = true
	else:
		w.folk.face_point(_at(w.s + LEAD))
	var heading_error: float = absf(wrapf(w.folk.facing - w.folk.rotation.y, -PI, PI))
	var blocked: bool = _blocked(w, _at(w.s + LEAD + .9))
	var goal: float = 0.0
	if available and not blocked and w.lift >= _lift_for(w) * .88:
		goal = minf(PUSH_SPEED, maxf(.19, sqrt(2.0 * 1.45 * next_stop))) * maxf(.28, cos(heading_error))
	w.pace = move_toward(w.pace, goal, delta * (1.05 if goal > w.pace else 1.75))
	if not available or blocked:
		w.pace = 0.0
	var advance: float = minf(w.pace * delta, next_stop)
	w.s = fposmod(w.s + advance, _loop_len)
	if advance > 0.0 and next_stop - advance < .0001:
		var loading: bool = _crossed(before, before + advance + .0001, _load_s())
		w.hold = LOAD_HOLD if loading else TIP_HOLD
		w.unloading = not loading
		w.pace = 0.0
	w.spin -= advance / WHEEL_R
	var holding: bool = w.alert_t <= 0.0 and w.hold <= 0.0
	var desired_lift: float = _lift_for(w)
	var want_lift: float = desired_lift if holding else 0.0
	if w.alert_t <= 0.0 and w.unloading and w.hold > 0.0:
		var elapsed: float = TIP_HOLD - w.hold
		var tip: float = smoothstep(0., .64, elapsed) * (1.0 - smoothstep(.79, 1.60, elapsed))
		want_lift = desired_lift * (1.0 - smoothstep(.88, 1.82, elapsed)) + tip * .19
	w.lift = move_toward(w.lift, want_lift, delta * .56)
	var at: Vector3 = _at(w.s)
	w.folk.position.x = at.x
	w.folk.position.z = at.z
	w.folk.hold_clip(w.folk.walk_clip if advance > 0.0001 else "DepotRest")
	w.folk.step(delta)
	if advance > .0001:
		w.folk.anim_player().speed_scale = advance / (delta * maxf(.01, w.folk.walk_clip_speed))
	_place_barrow(w, advance > .0001 or (holding and heading_error < .11 and w.lift >= desired_lift * .99))
	var grip_weight: float = smoothstep(0.03, 0.79, w.lift / maxf(desired_lift, .05))
	for side in w.ik:
		var g: Node3D = w.grip_side.get(side)
		if g != null:
			_reach(w.ik[side], g.global_position, grip_weight)
	w.barrow_circle[0] = _xz(w.barrow.position)


## THE BARROW FOLLOWS HIS HANDS: its grips go where his arms naturally hold them (a little ahead of him, arms angled down), the wheel
## stays on the ground, so the lift angle and the axle's place follow from that. Set down, it rests on its legs where it stopped.
func _place_barrow(w: Worker, follow: bool) -> void:
	if w.barrow == null:
		return
	var dir: Vector3 = w.folk.global_basis.z if follow or w.axle == Vector3.ZERO else w.barrow.global_basis.z
	dir.y = 0.0
	dir = dir.normalized()
	if follow or w.axle == Vector3.ZERO:
		var hold_at: Vector3 = w.folk.global_position + dir * (w.reach * .51)
		var back: float = w.grip_mid.y * sin(w.lift) + w.grip_mid.z * cos(w.lift)
		w.axle = hold_at - dir * back

	var yaw: float = atan2(dir.x, dir.z)
	var y: float = Ep2GoldTown.ground_y(w.axle) + WHEEL_R
	w.barrow.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, w.lift), Vector3(w.axle.x, y, w.axle.z))
	if w.wheel != null:
		w.wheel.rotation.x = w.spin
	if w.load_node != null:
		w.load_node.visible = w.loaded


## Each hand takes the grip on ITS OWN side of him (founder 2026-11-25, "the wheelbarrow workers' arms are folded"): the kit's
## Grip_L / Grip_R are named from the barrow's front, so taken by name the left hand reached for the right grip and the forearms crossed
## in front of his belly (tools/ep2_shots/arm_fold_probe: hands 7 cm apart, a forearm 9 cm through the other, 393 of 451 frames).
## Decided by geometry - which grip lies further toward his left shoulder - so a renamed or mirrored barrow cannot cross them again.
func _grips_by_side(w: Worker) -> Dictionary:
	if w.grips.size() != 2 or w.grips[0] == null or w.grips[1] == null:
		return {}
	var a: Node3D = w.grips[0]
	var b: Node3D = w.grips[1]
	var across: Vector3 = FOLK.across(w.folk)
	if (a.global_position - b.global_position).dot(across) >= 0.0:
		return {"Left": a, "Right": b}
	return {"Left": b, "Right": a}


## The lift angle that puts the grips at his hands' natural height (shoulder less 0.78 of his reach), wheel on the ground.
func _lift_for(w: Worker) -> float:
	var want: float = w.shoulder_h - w.reach * 0.78 - WHEEL_R
	var lo: float = -0.1
	var hi: float = 0.7
	for i in 18:
		var mid: float = (lo + hi) * 0.5
		if w.grip_mid.y * cos(mid) - w.grip_mid.z * sin(mid) < want:
			lo = mid
		else:
			hi = mid
	return (lo + hi) * 0.5


## His shoulder height and arm reach, from his own rest pose (the MPFB figures differ in build).
func _measure_arm(w: Worker) -> void:
	var sk: Skeleton3D = w.skel
	var arm: int = FOLK.bone(w.folk, "RightArm")
	if sk == null or arm < 0 or w.hand_r < 0:
		return
	var a: Vector3 = (sk.global_transform * sk.get_bone_global_rest(arm)).origin
	var h: Vector3 = (sk.global_transform * sk.get_bone_global_rest(w.hand_r)).origin
	w.shoulder_h = a.y - w.folk.global_position.y
	w.reach = a.distance_to(h) * 0.97


## Someone in the way of the wheel: Lil Blunt, any other worker, any other barrow.
func _blocked(w: Worker, nose: Vector3) -> bool:
	var p := Vector2(nose.x, nose.z)
	if _town != null and "_player_pos" in _town:
		var pp: Vector3 = _town.get("_player_pos")
		if Vector2(pp.x, pp.z).distance_to(p) < 1.1:
			return true
	for o in workers:
		if o == w:
			continue
		if Vector2(o.folk.position.x, o.folk.position.z).distance_to(p) < 1.2:
			return true
		if o.barrow != null and _xz(o.barrow.position).distance_to(p) < 1.3:
			return true
	return false


## Frozen neutral feet, eased weight shifts, and fixed physical contacts.
func _step_station(w: Worker, delta: float) -> void:
	var alarm: bool = w.alert_t > 0.0
	if alarm:
		w.alert_t -= delta
		if w.work_weight < .62:
			w.folk.face_point(w.danger)
			w.folk.hold_clip("DepotRest")
	else:
		w.folk.face_point(w.work)
		w.folk.hold_clip(w.clip)
	var heading: float = absf(wrapf(w.folk.facing - w.folk.rotation.y, -PI, PI))
	w.work_weight = move_toward(w.work_weight, 0.0 if alarm or heading > .35 else 1.0, delta * 1.55)
	w.folk.step(delta)
	var ap: AnimationPlayer = w.folk.anim_player()
	if ap.current_animation == w.clip:
		w.phase = fposmod(ap.current_animation_position / float(MOTION.CLIPS[w.clip]), 1.0)
	var p: float = w.phase
	var weight: float = smoothstep(0.0, 1.0, w.work_weight)
	var frame: Transform3D = w.job_frame
	match w.clip:
		"DepotShovel":
			if w.tool == null:
				return
			var cue: Array = MOTION.scoop(p)
			var right: Vector3 = frame * (cue[0] as Vector3)
			var axis: Vector3 = (frame.basis * (cue[1] as Vector3)).normalized()
			var toss: float = smoothstep(.49, .61, p) * (1.0 - smoothstep(.67, .88, p))
			var work_pose: Transform3D = _tool_pose(right - axis * 1.54, axis, frame.basis.x.rotated(axis, toss * 1.05))
			w.tool.global_transform = w.stowed.interpolate_with(work_pose, weight)
			_reach(w.ik.get("Right"), w.tool.global_transform * Vector3(0, 1.54, 0), weight)
			# The support hand slides up the same shaft on the return, as a real
			# grip does, rather than stretching a short arm to a fixed mark.
			var shoulder: int = FOLK.bone(w.folk, "LeftArm")
			var left: Vector3 = w.skel.global_transform * w.skel.get_bone_global_pose(shoulder).origin
			var on_shaft: float = (left - work_pose.origin).dot(work_pose.basis.y)
			w.support = move_toward(w.support, clampf(on_shaft, 1.16, 1.39), delta * .26)
			_reach(w.ik.get("Left"), w.tool.global_transform * Vector3(0, w.support, 0), weight)
		"DepotScale":
			# Lift a shallow ore pan, examine the sample, then ease it back.
			var examine: float = smoothstep(.12, .32, p) * (1.0 - smoothstep(.55, .80, p))
			var center: Vector3 = Vector3(-.015, 1.02, .28).lerp(Vector3(-.04, 1.15, .40), examine)
			var pose: Transform3D = frame * Transform3D(Basis(Vector3.RIGHT, -.14 * examine), center)
			w.tool.global_transform = w.stowed.interpolate_with(pose, weight)
			for side in ["Left", "Right"]:
				var x: float = .185 if side == "Left" else -.185
				_reach(w.ik.get(side), w.tool.global_transform * Vector3(x, .01, -.02), weight)
		"DepotFire":
			var stir: float = smoothstep(.12, .28, p) * (1.0 - smoothstep(.56, .83, p))
			var hand: Vector3 = frame * Vector3(-.18 - .03 * stir, 1.16 - .07 * stir, .25 + .095 * stir)
			var tip: Vector3 = frame * Vector3(.01 + .29 * sin(p * TAU) * stir, .31 - .10 * stir, 1.40 + .13 * stir)
			var axis: Vector3 = (hand - tip).normalized()
			var work_pose: Transform3D = _tool_pose(hand - axis * 1.38, axis, frame.basis.x)
			w.tool.global_transform = w.stowed.interpolate_with(work_pose, weight)
			_reach(w.ik.get("Right"), w.tool.global_transform * Vector3(0, 1.38, 0), weight)

func _working_arms(f: Ep2TownFolk) -> Dictionary:
	var arms: Dictionary = FOLK.arm_iks(f)
	for ik: Ep2ArmIK in arms.values():
		ik.coherent = true
	return arms

func _reach(ik: Ep2ArmIK, target: Vector3, weight: float) -> void:
	if ik == null:
		return
	ik.target_world = target
	ik.reach_weight = weight
	ik.reaching = weight > .001
	ik.influence = 1.0 if ik.reaching else 0.0

func _tool_pose(origin: Vector3, up: Vector3, across: Vector3) -> Transform3D:
	var x: Vector3 = (across - up * up.dot(across)).normalized()
	return Transform3D(Basis(x, up, x.cross(up)), origin)

func _assay_pan() -> Node3D:
	var root := Node3D.new()
	root.name = "OreAssayPan"
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#695142")
	iron.roughness = .75
	_box_piece(root, Vector3.ZERO, Vector3(.34, .024, .21), iron)
	for side in [-1.0, 1.0]:
		_box_piece(root, Vector3(side * .174, .028, 0), Vector3(.026, .05, .23), iron)
		_box_piece(root, Vector3(side * .205, .009, -.02), Vector3(.048, .020, .078), iron)
		_box_piece(root, Vector3(0, .028, side * .112), Vector3(.35, .05, .021), iron)
	var ore := StandardMaterial3D.new()
	ore.albedo_color = Color("#c49a58")
	ore.roughness = .68
	for bit in [Vector3(-.07, .034, .018), Vector3(.04, .027, -.033), Vector3(.09, .030, .050)]:
		var chip: MeshInstance3D = _box_piece(root, bit, Vector3(.038, .029, .032), ore)
		chip.rotation = Vector3(bit.x * 14., bit.z * 31., .22)
	return root

func _box_piece(root: Node3D, at: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh.material = material
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.position = at
	root.add_child(piece)
	return piece

func _poker() -> Node3D:
	var root := Node3D.new()
	root.name = "FirePoker"
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#392e29")
	iron.roughness = .83
	var shaft := CylinderMesh.new()
	shaft.height = 1.40
	shaft.top_radius = .014
	shaft.bottom_radius = .011
	shaft.radial_segments = 7
	shaft.material = iron
	var handle := MeshInstance3D.new()
	handle.mesh = shaft
	handle.position.y = .705
	root.add_child(handle)
	var hook := BoxMesh.new()
	hook.size = Vector3(.105, .024, .023)
	hook.material = iron
	var tooth := MeshInstance3D.new()
	tooth.mesh = hook
	tooth.position = Vector3(.041, .012, 0)
	root.add_child(tooth)
	return root

## THE RESERVE'S ONE INSPECT: standing at its door, [E] reads the placard (one line, no numbers). The prompt is only set and cleared
## on the way in and out, so it never fights a story beat's own prompt.
func _step_reserve() -> void:
	if _town == null or not SITE.reserve_drawn or not ("_player_pos" in _town):
		return
	var pp: Vector3 = _town.get("_player_pos")
	var spot: Vector3 = SITE.reserve_xform() * SITE.RESERVE_INSPECT
	var near: bool = Vector2(pp.x - spot.x, pp.z - spot.z).length() < RESERVE_REACH and pp.y < 2.0
	if near and _town.has_method("has_player_control") and not _town.has_player_control():
		near = false
	var hud: Node = _town.get("_hud") if "_hud" in _town else null
	if near != _prompt_shown and hud != null:
		hud.set_search_prompt(("Read the placard [E]" if TouchUi.keys_shown() else "Read the placard") if near else "")
		_prompt_shown = near
	if near and Input.is_action_just_pressed("interact"):
		inspect()


func inspect() -> void:
	inspected += 1
	var hud: Node = _town.get("_hud") if _town != null and "_hud" in _town else null
	if hud != null:
		hud.toast(RESERVE_LINE, 4.5)


# ---------------------------------------------------------------- the loop as a closed polyline in world space
func _build_loop() -> void:
	_loop = PackedVector3Array()
	_cum = PackedFloat32Array()
	for p in LOOP_LOCAL:
		_loop.append(_w(p))
	_loop_len = 0.0
	for i in _loop.size():
		_cum.append(_loop_len)
		_loop_len += _loop[i].distance_to(_loop[(i + 1) % _loop.size()])


func _at(s: float) -> Vector3:
	s = fposmod(s, _loop_len)
	for i in _loop.size():
		var a: Vector3 = _loop[i]
		var b: Vector3 = _loop[(i + 1) % _loop.size()]
		var l: float = a.distance_to(b)
		if s <= _cum[i] + l or i == _loop.size() - 1:
			var p: Vector3 = a.lerp(b, clampf((s - _cum[i]) / maxf(l, 0.001), 0.0, 1.0))
			p.y = Ep2GoldTown.ground_y(p)
			return p
	return _loop[0]


func _load_s() -> float:
	return _cum[LOAD_AT]


func _tip_s() -> float:
	return _cum[TIP_AT]


func loop_points() -> PackedVector3Array:
	return _loop


func _crossed(a: float, b: float, at: float) -> bool:
	var stop: float = at if at > a else _loop_len + at
	return b >= stop


static func _w(p) -> Vector3:
	var v: Vector3 = Vector3(p.x, 0.0, p.y) if p is Vector2 else p
	return SITE.xform() * v


static func _xz(v: Vector3) -> Vector2:
	return Vector2(v.x, v.z)


func _copy(kit: Node3D, piece: String) -> Node3D:
	var src: Node3D = kit.find_child(piece, true, false) as Node3D
	if src == null:
		return null
	var n: Node3D = src.duplicate() as Node3D
	n.transform = Transform3D.IDENTITY
	SITE.dress(n)
	return n
