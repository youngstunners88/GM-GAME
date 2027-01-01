class_name Ep2StableHand
extends RefCounted
## Dude's stable hand. He brushes the horses with the brush on the coat, and carries bales one at a time between the BuilDeFi shelter,
## the stack and the manger. Every bale is a thing that stays where it was put: he bends, grips it, lifts it, sets it down, and the
## horse at the manger eats it away. Each action is a pure function of its own clock, so a hand-over resumes it mid-movement.
const TRACK := preload("res://src/episode2/actors/ep2_motion_track.gd")
const WALK := 0.85
const LADEN := 0.72
const STRIDE_MPS := 0.88                     # ground speed of his walk clip at speed_scale 1
const NEAR := 0.52                           # his feet to the middle of a bale he is gripping
const STEP_BACK := 0.40
const LIFT_SECONDS := 2.9
const HANDS_ON := 1.15                       # the clock at which the bale leaves (or, setting down, touches) its place
const CARRY_AT := Vector3(0.0, 0.76, 0.33)   # the bale's underside, in his own space
const GRIP := Vector3(0.385, 0.13, -0.02)
const TAKE := 1.0
const STROKE := 1.45
const STROKES := 3
const SHIFT := 1.0
const SPOTS: Array = [0.06, -0.34, -0.74]    # along the horse: shoulder, barrel, rump
const STAND_OFF := 0.37
const BRUSH_ORDER: Array = [2, 7, 6, 1, 3]
const STACK_MAX := 6
const STORE_MAX := 9
const EAT_SECONDS := 170.0
const EATER := 7
const SETTLE := 0.4
const CELL := 0.4
const FIELD := Rect2(-36.0, 1202.4, 32.0, 36.8)
const BODY := 0.32

var yard: Ep2StableYard
var folk: Ep2TownFolk
var rig: Ep2ContactRig
var task: String = ""                        # "walk", "lift", "set", "brush"
var clock: float = 0.0
var came_from: Array = [Vector3.ZERO, 0.0]   # where he stopped walking: he settles from there into the job in SETTLE seconds
var goal: Dictionary = {}
var carrying: bool = false
var stack: int = 4
var store: int = STORE_MAX
var manger: Array = [0.7, 0.0]
var round_no: int = 0
var next_horse: int = 0
var strokes_done: int = 0
var held_up: float = 0.0
var going_round: float = 0.0
var brush: Node3D
var bale: Node3D
var _heap: Node3D
var _nodes: Dictionary = {"stack": [], "store": [], "manger": []}
var _frames: Dictionary = {}
var _still: PackedByteArray = PackedByteArray()
var _grid := AStarGrid2D.new()


static func hire(where: Ep2StableYard, who: Ep2TownFolk) -> Ep2StableHand:
	var h := Ep2StableHand.new()
	h.yard = where
	h.folk = who
	h.rig = Ep2ContactRig.of(who)
	if h.rig == null or not Ep2StableKit.ready(): return null
	who.walk_clip_speed = STRIDE_MPS
	who.max_turn_deg_s = 270.0
	h.brush = Ep2StableKit.piece("Brush")
	h.brush.name = "GroomingBrush"
	who.add_child(h.brush)
	h.bale = Ep2StableKit.piece("HayBale")
	h.bale.name = "CarriedHay"
	who.add_child(h.bale)
	h.bale.visible = false
	for i in STACK_MAX: h._bale_node("stack", i)
	for i in STORE_MAX: h._bale_node("store", i)
	for i in 2: h._bale_node("manger", i)
	h._heap = Ep2StableKit.piece("LooseHay")
	where.add_child(h._heap)
	h._heap.position = Ep2StableYard.MANGER + Vector3(0.0, 0.405, -0.02)
	h._show_hay()
	return h


func _bale_node(place: String, i: int) -> void:
	var n: MeshInstance3D = Ep2StableKit.piece("HayBale")
	n.name = "%sBale%d" % [place.capitalize(), i]
	yard.add_child(n)
	n.transform = slot(place, i)
	(_nodes[place] as Array).append(n)


## Where bale `i` of a place lies (middle of its underside, length along x). Stacks are filled from the ground up.
static func slot(place: String, i: int) -> Transform3D:
	match place:
		"stack":
			var tilt: float = [0.03, -0.05, -0.04, 0.05, 0.06, -0.03][i]
			return Transform3D(Basis(Vector3.UP, tilt), Ep2StableYard.HAY_STACK + Vector3(-0.38 if i % 2 == 0 else 0.38, (i / 2) * Ep2StableKit.BALE.y, 0.0))
		"store":
			var wob: float = [0.02, -0.04, 0.03, -0.03, 0.05, -0.02, 0.04, -0.05, 0.02][i]
			return Transform3D(Basis(Vector3.UP, PI * 0.5 + wob), Ep2StableYard.SHELTER + Vector3(-1.98, (i / 3) * Ep2StableKit.BALE.y, 2.3 + (i % 3) * 0.77))
	return Transform3D(Basis(Vector3.UP, 0.0), Ep2StableYard.MANGER + Vector3(-0.78 if i == 0 else 0.78, 0.405, 0.0))


## The way he faces to work at a place.
static func facing_at(place: String) -> float:
	return PI if place in ["stack", "manger"] else -PI * 0.5


func _show_hay() -> void:
	for i in STACK_MAX: (_nodes["stack"][i] as Node3D).visible = i < stack
	for i in STORE_MAX: (_nodes["store"][i] as Node3D).visible = i < store
	var left: float = 0.0
	for i in 2:
		var v: float = float(manger[i])
		left += v
		var n: Node3D = _nodes["manger"][i]
		n.visible = v > 0.004
		if not n.visible: continue
		# eaten from the middle of the manger outward, so its far end stays put
		var long: float = minf(1.0, v * 1.25)
		var size := Vector3(maxf(0.02, long), clampf(v * 3.0, 0.05, 1.0), clampf(v * 4.0, 0.05, 1.0))
		var at: Transform3D = slot("manger", i)
		var out: float = -1.0 if i == 0 else 1.0
		n.transform = Transform3D(at.basis * Basis.from_scale(size), at.origin + at.basis.x * out * Ep2StableKit.BALE.x * 0.5 * (1.0 - size.x))
	_heap.scale = Vector3.ONE * clampf(0.25 + left * 2.5, 0.25, 0.95)


## The horse at the manger eats, whatever its keeper is doing.
func eat(delta: float) -> void:
	if not yard._horse_alive(EATER) or yard.is_taken(EATER): return
	for i in 2:
		if float(manger[i]) > 0.0:
			manger[i] = maxf(0.0, float(manger[i]) - delta / EAT_SECONDS)
			break
	_show_hay()


func step(delta: float, player: Vector3, quiet: bool, seen: bool) -> void:
	if quiet:
		if task == "walk" or task == "":
			folk.stop()
			folk.walk_clip_speed = STRIDE_MPS
			yard._advance_folk(folk, delta)
			_carry_pose()
		return
	eat(delta)
	var doing: String = task
	match task:
		"walk": _tick_walk(delta, player)
		"lift", "set": _tick_bale(delta, seen)
		"brush": _tick_brush(delta, seen)
		_:
			_decide()
			yard._advance_folk(folk, delta)
	if doing in ["walk", ""]: _carry_pose()
	if doing != "brush": _hang_brush()


func _decide() -> void:
	round_no += 1
	var room: int = 0 if float(manger[0]) <= 0.0 else (1 if float(manger[1]) <= 0.0 else -1)
	if round_no % 2 == 0 and room >= 0 and stack > 0:
		_go({"do": "lift", "place": "stack", "slot": stack - 1, "then": "manger", "into": room})
		return
	if (round_no % 4 == 0 or stack == 0) and stack < STACK_MAX - 1 and store > 0:
		_go({"do": "lift", "place": "store", "slot": store - 1, "then": "stack", "into": stack})
		return
	for _i in BRUSH_ORDER.size():
		var i: int = BRUSH_ORDER[next_horse % BRUSH_ORDER.size()]
		next_horse += 1
		if can_brush(i):
			_go({"do": "brush", "horse": i, "side": near_side(i), "both": true})
			return


func can_brush(i: int) -> bool:
	return yard._horse_alive(i) and not yard.is_taken(i) and not yard._leads.has(i) and yard.horses[i].visible and not (yard.work != null and yard.work.has(i))


## The side of horse `i` he is already nearest to.
func near_side(i: int) -> float:
	return -1.0 if (yard.horses[i].transform.affine_inverse() * folk.position).z < 0.0 else 1.0


## Where he stands for a job, and the way he faces there: [position, yaw].
func post(job: Dictionary) -> Array:
	if str(job["do"]) == "brush":
		var h: Node3D = yard.horses[int(job["horse"])]
		return [h.transform * brush_stand(float(job["side"]), 0), h.rotation.y + (0.0 if float(job["side"]) < 0.0 else PI)]
	var at: Vector3 = slot(str(job["place"]), int(job["slot"])).origin
	var yaw: float = facing_at(str(job["place"]))
	var off: float = NEAR + (STEP_BACK if str(job["do"]) == "set" else 0.0)
	return [Vector3(at.x, 0.0, at.z) - Vector3(sin(yaw), 0.0, cos(yaw)) * off, yaw]


static func brush_stand(side: float, spot: int) -> Vector3:
	var x: float = SPOTS[spot]
	var deep: float = 0.235 if side < 0.0 else 0.325
	return Vector3(x + (0.10 if side < 0.0 else -0.10), 0.0, side * (deep + STAND_OFF))


func _go(job: Dictionary) -> void:
	goal = job
	task = "walk"
	clock = 0.0
	held_up = 0.0
	folk.hold_clip("idle")
	_set_off(Vector3.INF)


func _set_off(round_player: Vector3) -> void:
	var p: Array = post(goal)
	var at: Vector3 = p[0]
	var back: Vector3 = at - Vector3(sin(float(p[1])), 0.0, cos(float(p[1]))) * 0.45
	var points: Array = plan(folk.position, back, round_player)
	points.append(at)
	folk.walk_path(points, 0.3)


func _tick_walk(delta: float, player: Vector3) -> void:
	if str(goal["do"]) == "brush" and not can_brush(int(goal["horse"])):
		_drop_job()
		yard._advance_folk(folk, delta)
		return
	var p: Array = post(goal)
	going_round = maxf(0.0, going_round - delta)
	if folk.is_walking():
		if _in_the_way(player):
			folk.stop()
			held_up = 0.0
		else:
			var top: float = LADEN if carrying else WALK
			folk._speed = minf(minf(top, folk._speed + 1.4 * delta), 0.28 + 1.5 * _to_go())
	elif folk.position.distance_to(Vector3(p[0].x, folk.position.y, p[0].z)) < 0.10:
		folk.facing = float(p[1])
		if absf(wrapf(folk.rotation.y - folk.facing, -PI, PI)) < 0.05: _begin_job()
	else:
		# he waits a moment for whoever it is to move on, then goes round
		held_up += delta
		if held_up > 1.6:
			held_up = 0.0
			going_round = 4.0
			_set_off(player)
	yard._advance_folk(folk, delta)


func _to_go() -> float:
	var d: float = Vector2(folk._goal.x - folk.position.x, folk._goal.z - folk.position.z).length()
	var last: Vector3 = folk._goal
	for q in folk._path:
		d += (q as Vector3).distance_to(last)
		last = q
	return d


## Does the next metre of `who`'s way pass within `room` of `p`?
func crosses(who: Ep2TownFolk, p: Vector3, room: float) -> bool:
	return who.is_walking() and _gap(_flat(who.position), _next_metre(who), [_flat(p), _flat(p), 0.0]) < room \
		and _flat(who.position).distance_to(_flat(p)) > _next_metre(who).distance_to(_flat(p))


static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)


static func _next_metre(who: Ep2TownFolk) -> Vector2:
	return _flat(who.position).move_toward(_flat(who._goal), 1.0)


## Somebody is standing (or riding) where he is about to put his feet. After waiting he goes round them, so only a real touch stops him.
func _in_the_way(player: Vector3) -> bool:
	if crosses(folk, player, 0.55 if going_round > 0.0 else 0.80): return true
	if yard.actors.size() > 1 and crosses(folk, yard.actors[0].position, 0.50 if going_round > 0.0 else 0.56): return true
	if yard._ride_state != "ride": return false
	var h: Transform3D = yard.horses[0].transform
	var nose: Vector2 = _flat(h * Vector3(1.0 if going_round > 0.0 else 2.2, 0.0, 0.05))
	return _gap(_flat(folk.position), _next_metre(folk), [_flat(h * Vector3(-1.0, 0.0, 0.05)), nose, 0.29]) < 0.24


func _drop_job() -> void:
	task = ""
	goal = {}
	clock = 0.0
	folk.stop()
	folk.hold_clip("idle")


func _begin_job() -> void:
	task = str(goal["do"])
	clock = 0.0
	came_from = [Vector3(folk.position.x, 0.0, folk.position.z), folk.rotation.y]
	strokes_done = 0
	folk.stop()
	folk.hold_clip("idle")


# --- bales ---------------------------------------------------------------------------------------------------------------------


func _tick_bale(delta: float, seen: bool) -> void:
	var was: float = clock
	clock = minf(clock + delta, LIFT_SECONDS)
	folk._t += delta
	folk.play_clip("idle")
	folk.anim_player().advance(delta)
	var touch: float = HANDS_ON if task == "lift" else LIFT_SECONDS - HANDS_ON
	if was < touch and clock >= touch: _bale_changes_hands()
	_bale_pose(seen)
	if clock < LIFT_SECONDS: return
	if task == "lift":
		_go({"do": "set", "place": goal["then"], "slot": goal["into"]})
	else:
		_drop_job()


func _bale_changes_hands() -> void:
	var place: String = str(goal["place"])
	var i: int = int(goal["slot"])
	carrying = task == "lift"
	if place == "stack": stack = i if carrying else i + 1
	elif place == "store": store = i
	else:
		manger[i] = 1.0
		yard.hay_bales_moved += 1
	bale.visible = carrying
	_show_hay()
	yard._sfx3d("hay_rustle", folk.position + Vector3(0, 0.8, 0), -16.0, 18.0)


## Setting down is lifting run backward: `u` is the lift's clock either way.
func _bale_pose(seen: bool) -> void:
	var u: float = clock if task == "lift" else LIFT_SECONDS - clock
	var at: Transform3D = slot(str(goal["place"]), int(goal["slot"]))
	var yaw: float = facing_at(str(goal["place"]))
	var turn := Basis(Vector3.UP, yaw)
	var fwd: Vector3 = turn.z
	var near: Vector3 = Vector3(at.origin.x, 0.0, at.origin.z) - fwd * NEAR
	var back: float = smoothstep(1.85, 2.6, u) * STEP_BACK
	var root: Vector3 = _settle(near - fwd * back, yaw)
	# his bale: from its place up into his arms
	var mine := Transform3D(folk.basis.orthonormalized(), root + folk.basis.orthonormalized() * CARRY_AT)
	var there := Transform3D(Basis(Vector3.UP, yaw + _nearest_turn(at.basis, yaw)), at.origin)
	var k: float = smoothstep(HANDS_ON, 2.15, u)
	var held := Transform3D(there.basis.slerp(mine.basis, k), there.origin.lerp(mine.origin, k) + Vector3.UP * 0.05 * sin(PI * k))
	if carrying: bale.transform = folk.transform.affine_inverse() * held
	if not seen: return
	var bend: float = smoothstep(0.05, 0.95, u) * (1.0 - smoothstep(1.2, 2.05, u))
	var low: float = 1.0 - clampf(at.origin.y / 0.70, 0.0, 1.0)
	var legs: float = smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(2.6, LIFT_SECONDS, u))
	var arms: float = smoothstep(0.1, 0.9, u)
	rig.begin()
	rig.seat(root + Vector3(0.0, 0.82 - bend * lerpf(0.10, 0.40, low), 0.0) - fwd * bend * lerpf(0.02, 0.14, low), legs)
	rig.square(turn.x, legs)
	rig.upright(Vector3.UP + fwd * lerpf(-0.10, lerpf(0.35, 1.45, low), bend), maxf(legs, arms))
	for side in [-1.0, 1.0]:
		var from: float = 1.85 if side < 0.0 else 2.2
		var s: float = clampf((u - from) / 0.38, 0.0, 1.0)
		var sole: Vector3 = near + turn.x * side * 0.13 - fwd * STEP_BACK * smoothstep(0.0, 1.0, s) + Vector3.UP * (0.095 + 0.07 * sin(PI * s))
		rig.foot("Left" if side > 0.0 else "Right", sole, fwd + turn.x * side * 0.45, fwd + turn.x * side * 0.15, legs)
	_hold_bale(held, arms)
	rig.look(held.origin + Vector3.UP * 0.2 + fwd * 0.3, maxf(bend, 0.0) * 0.7, 0.6)


## Put him at his work, easing out of the spot where he stopped walking.
func _settle(at: Vector3, yaw: float) -> Vector3:
	var k: float = smoothstep(0.0, SETTLE, clock)
	var root: Vector3 = (came_from[0] as Vector3).lerp(at, k)
	folk.position = root + Vector3.UP * folk._sole_fix
	folk.rotation.y = lerp_angle(float(came_from[1]), yaw, k)
	folk.facing = folk.rotation.y
	return root


func _nearest_turn(b: Basis, yaw: float) -> float:
	var off: float = wrapf(b.get_euler().y - yaw, -PI, PI)
	return off if absf(off) < PI * 0.5 else wrapf(off + PI, -PI, PI)


## A hand flat on each end of the bale, thumbs up, elbows out and down.
func _hold_bale(at: Transform3D, w: float) -> void:
	var b: Basis = at.basis
	for side in [-1.0, 1.0]:
		rig.hand("Left" if side > 0.0 else "Right", at * Vector3(GRIP.x * side, GRIP.y, GRIP.z - 0.05), b.x * side * 0.8 - Vector3.UP * 0.7 - b.z * 0.5,
			b.z * 0.9 - Vector3.UP * 0.15 - b.x * side * 0.12, -b.x * side, w, 0.3)


func _carry_pose() -> void:
	if not carrying: return
	rig.begin()
	rig.upright(Vector3.UP - folk.basis.z * 0.10, 1.0)
	# the bale rides on his chest: it rises and sways with his stride
	var bob: Vector3 = rig.at("Spine2") - folk.transform * Vector3(0.0, 1.075, -0.05)
	var at := Transform3D(folk.basis.orthonormalized(), folk.transform * CARRY_AT + Vector3.UP * clampf(bob.y, -0.05, 0.05) + folk.basis.x * bob.dot(folk.basis.x) * 0.6)
	bale.transform = folk.transform.affine_inverse() * at
	_hold_bale(at, 1.0)


# --- brushing ------------------------------------------------------------------------------------------------------------------


static func brush_seconds() -> float:
	return TAKE + SPOTS.size() * STROKES * STROKE + (SPOTS.size() - 1) * SHIFT + TAKE


func _frame(i: int) -> Ep2HorseFrame:
	if not _frames.has(i): _frames[i] = Ep2HorseFrame.of(yard.horses[i])
	return _frames[i]


func _tick_brush(delta: float, seen: bool) -> void:
	if not can_brush(int(goal["horse"])):
		_drop_job()
		yard._advance_folk(folk, delta)
		return
	clock = minf(clock + delta, brush_seconds())
	folk._t += delta
	folk.play_clip("idle")
	folk.anim_player().advance(delta)
	_brush_pose(seen)
	if clock < brush_seconds(): return
	if bool(goal["both"]):
		_go({"do": "brush", "horse": goal["horse"], "side": -float(goal["side"]), "both": false})
	else:
		_drop_job()


## Where the brush's bristles are on the coat at stroke position `u` (0..1): on the hair from head to tail and down, then lifted
## clear and brought back. Returns [point, outward, how far off the coat] in the horse's rest space.
func stroke_at(f: Ep2HorseFrame, side: float, spot: int, n: int, u: float) -> Array:
	var x0: float = float(SPOTS[spot]) + 0.19
	var y0: float = 1.29 - 0.085 * n
	var on: float = 0.64
	var k: float = smoothstep(0.0, 1.0, u / on) if u < on else 1.0 - smoothstep(0.0, 1.0, (u - on) / (1.0 - on))
	var next: float = 0.0 if u < on else smoothstep(0.0, 1.0, (u - on) / (1.0 - on))
	var y: float = lerpf(y0 - 0.12 * k, y0 - 0.085 * next, next)
	var lift: float = 0.0 if u < on else 0.085 * sin(PI * (u - on) / (1.0 - on))
	return [f.coat(side, x0 - 0.38 * k, y), f.out(side, y), lift]


func _brush_pose(seen: bool) -> void:
	var f: Ep2HorseFrame = _frame(int(goal["horse"]))
	var side: float = goal["side"]
	var ground: Transform3D = f.horse.transform
	var spell: float = STROKES * STROKE
	var t: float = clampf(clock - TAKE, 0.0, SPOTS.size() * spell + (SPOTS.size() - 1) * SHIFT - 0.0001)
	var spot: int = mini(int(t / (spell + SHIFT)), SPOTS.size() - 1)
	var into: float = t - spot * (spell + SHIFT)
	var shift: float = clampf((into - spell) / SHIFT, 0.0, 1.0)
	var n: int = mini(int(into / STROKE), STROKES - 1)
	var u: float = into / STROKE - n
	var count: int = spot * STROKES + n
	if into >= spell: count += 1
	if count > strokes_done:
		yard.brush_strokes += count - strokes_done
		strokes_done = count
		yard._sfx3d("hay_rustle", folk.position + Vector3(0, 1.1, 0), -21.0, 14.0)
	var a: Vector3 = brush_stand(side, spot)
	var b: Vector3 = brush_stand(side, mini(spot + 1, SPOTS.size() - 1))
	var yaw: float = f.horse.rotation.y + (0.0 if side < 0.0 else PI)
	var root: Vector3 = _settle(ground * a.lerp(b, smoothstep(0.12, 0.88, shift)), yaw)
	if not seen: return
	var turn := Basis(Vector3.UP, yaw)
	var fwd: Vector3 = turn.z
	var on: Transform3D = f.on("spine")
	var w: float = smoothstep(0.0, 0.45, clock) * (1.0 - smoothstep(brush_seconds() - 0.45, brush_seconds(), clock))
	var reach: float = smoothstep(0.45, TAKE, clock) * (1.0 - smoothstep(brush_seconds() - TAKE, brush_seconds() - 0.45, clock))
	# bristles on the hair; between two spots they glide clear of it while he side-steps
	var s: Array = stroke_at(f, side, spot, n if into < spell else STROKES - 1, u if into < spell else 1.0)
	var skin: Vector3 = s[0]
	var out: Vector3 = s[1]
	var lift: float = s[2]
	if shift > 0.0:
		var e: Array = stroke_at(f, side, mini(spot + 1, SPOTS.size() - 1), 0, 0.0)
		skin = skin.lerp(e[0], smoothstep(0.0, 1.0, shift))
		out = out.lerp(e[1], shift).normalized()
		lift = 0.10 * sin(PI * shift)
	var n_y: Vector3 = (on.basis * out).normalized()
	var along: Vector3 = (on.basis * Vector3(-1.0, -0.25, 0.0)).normalized()
	along = (along - n_y * along.dot(n_y)).normalized()
	var work := Transform3D(Basis(along, n_y, along.cross(n_y)), on * skin + n_y * (0.032 + lift))
	rig.begin()
	var push: float = sin(PI * clampf(u / 0.64, 0.0, 1.0)) if into < spell else 0.0
	rig.seat(root + Vector3(0.0, 0.805, 0.0) + fwd * (0.02 + 0.02 * push) + (on.basis * Vector3(0.07 - 0.16 * smoothstep(0.0, 0.64, u) * (1.0 - smoothstep(0.64, 1.0, u)), 0.0, 0.0) if into < spell else Vector3.ZERO), w)
	rig.square(turn.x, w)
	rig.upright(Vector3.UP + fwd * (0.20 + 0.07 * push), w)
	for sd in [-1.0, 1.0]:
		# the foot on the side he is moving to goes first
		var first: bool = (b - a).x * sd * (1.0 if side < 0.0 else -1.0) > 0.0
		var g: float = clampf((shift - (0.0 if first else 0.5)) / 0.5, 0.0, 1.0)
		var sole: Vector3 = ground * a.lerp(b, smoothstep(0.0, 1.0, g)) + turn.x * sd * 0.13 + Vector3.UP * (0.095 + 0.055 * sin(PI * g))
		rig.foot("Left" if sd > 0.0 else "Right", sole, fwd + turn.x * sd * 0.4, fwd + turn.x * sd * 0.2, w)
	var rest: Vector3 = f.coat(side, float(SPOTS[spot]) + (0.27 if side < 0.0 else -0.27), 1.30)
	var rest_b: Vector3 = f.coat(side, float(SPOTS[mini(spot + 1, SPOTS.size() - 1)]) + (0.27 if side < 0.0 else -0.27), 1.30)
	var pat: Vector3 = on * rest.lerp(rest_b, smoothstep(0.0, 1.0, shift)) + n_y * (0.035 + 0.05 * sin(PI * shift))
	var up: Vector3 = (Vector3.UP - n_y * Vector3.UP.dot(n_y)).normalized()
	rig.hand("Left", pat - up * 0.07, turn.x * 0.8 - Vector3.UP, up + turn.x * -0.35, -n_y, w * reach, 0.08)
	var fingers: Vector3 = (up * 0.8 + turn.x * 0.6).normalized()
	var palm: Vector3 = work.origin + n_y * 0.042
	var belt: Transform3D = _belt()
	var wrist: Vector3 = (belt.origin + turn.x * -0.05 + Vector3.UP * 0.07).lerp(palm - fingers * 0.085, reach)
	rig.hand("Right", wrist, -turn.x * 0.8 - Vector3.UP * 0.8 - fwd * 0.2, (-Vector3.UP).lerp(fingers, reach), turn.x.lerp(-n_y, reach), w, 0.35)
	var hung: Transform3D = belt
	var held: Transform3D = hung.interpolate_with(work, reach) if reach > 0.0 else hung
	brush.transform = folk.transform.affine_inverse() * held
	rig.look(on * skin, w * 0.45, 0.5)


## His brush hangs from the back of his belt on the right, bristles to his hip.
func _belt() -> Transform3D:
	var b: Basis = folk.basis.orthonormalized()
	return Transform3D(Basis(Vector3.DOWN, -b.x, Vector3.DOWN.cross(-b.x)), rig.at("Hips") - b.x * 0.205 - Vector3.UP * 0.03 - b.z * 0.03)


func _hang_brush() -> void:
	rig.begin()
	brush.transform = folk.transform.affine_inverse() * _belt()


# --- finding his way -----------------------------------------------------------------------------------------------------------


## Lines he cannot walk through: [from, to, thickness], in the ground plane.
func _moving_lines(round_player: Vector3, walker: int = 1) -> Array:
	var out: Array = []
	for i in yard.horses.size():
		var h: Node3D = yard.horses[i]
		if not h.visible or walker == 0 and yard.work != null and yard.work.has(i) and yard.work.holding: continue      # (the one he leads comes along)
		var nose: Vector3 = h.transform * Vector3(1.0, 0.0, 0.05)
		var tail: Vector3 = h.transform * Vector3(-1.0, 0.0, 0.05)
		out.append([Vector2(nose.x, nose.z), Vector2(tail.x, tail.z), 0.29])
		if h.name == Ep2StableYard.WALKING_HORSE:
			out.append([Vector2(-9.0, 1232.0), Vector2(-9.0, 1238.0), 0.7])
	if yard.actors.size() > 1 and not (walker == 1 and yard._ride_state in ["mount", "ride", "dismount"] and yard._ride_mount_t > 1.4):
		var d: Vector2 = _flat(yard.actors[1 - walker].position)
		out.append([d, d, 0.32])
	if round_player != Vector3.INF:
		var p := Vector2(round_player.x, round_player.z)
		out.append([p, p, 0.65])
	return out


static func _gap(a: Vector2, b: Vector2, line: Array) -> float:
	var q: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a, b, line[0], line[1])
	return q[0].distance_to(q[1]) - float(line[2])


func _block(lines: Array, into: PackedByteArray) -> void:
	var wide: int = _grid.region.size.x
	for line in lines:
		var r: float = float(line[2]) + BODY
		var box: Rect2 = Rect2(line[0], Vector2.ZERO).expand(line[1]).grow(r)
		for cy in range(maxi(0, int((box.position.y - FIELD.position.y) / CELL)), mini(_grid.region.size.y - 1, int((box.end.y - FIELD.position.y) / CELL)) + 1):
			for cx in range(maxi(0, int((box.position.x - FIELD.position.x) / CELL)), mini(wide - 1, int((box.end.x - FIELD.position.x) / CELL)) + 1):
				var c: Vector2 = _centre(Vector2i(cx, cy))
				if _gap(c, c, line) < BODY: into[cy * wide + cx] = 1


static func _centre(c: Vector2i) -> Vector2:
	return FIELD.position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL


func _open_cell(p: Vector3, solid: PackedByteArray) -> Vector2i:
	var size: Vector2i = _grid.region.size
	var c := Vector2i(((Vector2(p.x, p.z) - FIELD.position) / CELL).floor()).clamp(Vector2i.ZERO, size - Vector2i.ONE)
	var best := c
	var near: float = INF
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			var q := c + Vector2i(dx, dy)
			if q.x < 0 or q.y < 0 or q.x >= size.x or q.y >= size.y or solid[q.y * size.x + q.x] == 1: continue
			var d: float = _centre(q).distance_to(Vector2(p.x, p.z))
			if d < near:
				near = d
				best = q
	return best


## A walkable way round everything standing in the yard, as points to walk through.
func plan(from: Vector3, to: Vector3, round_player: Vector3 = Vector3.INF, walker: int = 1) -> Array:
	if _still.is_empty():
		_grid.region = Rect2i(Vector2i.ZERO, Vector2i((FIELD.size / CELL).floor()))
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
		_still.resize(_grid.region.get_area())
		_block(yard.obstacles, _still)
	var moving: Array = _moving_lines(round_player, walker)
	var solid: PackedByteArray = _still.duplicate()
	_block(moving, solid)
	var wide: int = _grid.region.size.x
	for i in solid.size(): _grid.set_point_solid(Vector2i(i % wide, i / wide), solid[i] == 1)
	var ids: Array[Vector2i] = _grid.get_id_path(_open_cell(from, solid), _open_cell(to, solid))
	var way: Array = [Vector2(from.x, from.z)]
	for id in ids: way.append(_centre(id))
	way.append(Vector2(to.x, to.z))
	var lines: Array = yard.obstacles + moving
	var out: Array = []
	var i: int = 0
	while i < way.size() - 1:
		var j: int = way.size() - 1
		while j > i + 1 and not _clear(way[i], way[j], lines): j -= 1
		out.append(Vector3(way[j].x, 0.0, way[j].y))
		i = j
	return out


func _clear(a: Vector2, b: Vector2, lines: Array) -> bool:
	for line in lines:
		var gap: float = _gap(a, b, line)
		# (he may already be standing closer than that to something: then a way that takes him no nearer is clear)
		if gap < BODY - 0.06 and gap < _gap(a, a, line) - 0.02: return false
	return true


# --- hand-over -----------------------------------------------------------------------------------------------------------------


func snapshot() -> Dictionary:
	return {"task": task, "clock": clock, "goal": goal.duplicate(true), "carrying": carrying, "stack": stack, "store": store,
		"manger": manger.duplicate(), "round": round_no, "next_horse": next_horse, "strokes": strokes_done, "came_from": came_from.duplicate()}


func restore(d: Dictionary) -> void:
	task = str(d.get("task", ""))
	clock = float(d.get("clock", 0.0))
	goal = (d.get("goal", {}) as Dictionary).duplicate(true)
	carrying = bool(d.get("carrying", false))
	stack = clampi(int(d.get("stack", 4)), 0, STACK_MAX)
	store = clampi(int(d.get("store", STORE_MAX)), 0, STORE_MAX)
	var m: Array = d.get("manger", [0.7, 0.0])
	manger = [float(m[0]), float(m[1])]
	round_no = int(d.get("round", 0))
	next_horse = int(d.get("next_horse", 0))
	strokes_done = int(d.get("strokes", 0))
	came_from = (d.get("came_from", [folk.position, folk.rotation.y]) as Array).duplicate()
	if goal.is_empty() or not (goal.has("horse") or goal.has("place")): task = ""
	folk.stop()
	folk.hold_clip("idle")
	bale.visible = carrying
	_show_hay()
	if task == "walk": _set_off(Vector3.INF)
	elif task in ["lift", "set"]: _bale_pose(true)
	elif task == "brush": _brush_pose(true)
	if task in ["walk", ""]: _carry_pose()
	if task != "brush": _hang_brush()


## Nobody has watched the yard for a while: the hay wagon has been by.
func resupply() -> void:
	if store < STORE_MAX and task != "lift":
		store = STORE_MAX
		_show_hay()
