class_name Ep2TownQuad
extends Node3D
## INFERNO'S FLAME QUAD COMING BACK INTO TOWN (founder 2026-10-25, PROMPT_EPISODE2_CAD_TRANSITIONS_DRAW_REWRITE section 4.3: "After testing
## the Gatling, Inferno returns on his bike and parks outside Rich's"). The same model the woods ride uses (WoodsQuadChamber.QUAD_MODEL),
## driven along a path: a cruise that eases off into the park, the wheels turning with the road, the engine loop heard on the approach
## (3D, fading with distance) and cut when he parks. The chamber seats Inferno with `seat_position()` every frame while it rolls.
## Pure logic + light visuals: `step(delta)` is called by the chamber, so a test can drive it headless.
signal parked

const CRUISE := 8.5                    # m/s up the street (the woods ride's quad does 11 flat out)
const ACCEL := 6.0                     # m/s^2 either way
const BRAKE_DIST := 10.0               # starts easing off this far from the park
const MIN_V := 0.7
## New Fixes C5: the road from Blondie's is ~2.5x the old one (over Inferno's bridge, round the Reserve), so out on the open road -
## outside the walkable town (z > 1495 or |x| > 45) - he rides at the woods ride's pace; inside the town nothing changes.
const OPEN_ROAD := 12.0
const ENGINE := "res://src/assets/sounds/ep2_quad_loop.mp3"
const START := "res://src/assets/sounds/ep2_quad_start.mp3"

var path: Array = []
var yaw: float = 0.0
var is_parked: bool = false
var speed: float = 0.0
var _s: float = 0.0
var _len: float = 0.0
var _seg: int = 0                      # index of the path point it last passed (it is between path[_seg] and path[_seg + 1])
var _wheels: Array = []
var _modelled: bool = false
var _engine: AudioStreamPlayer3D = null


## FIX THE SHIT 7 M1 (founder 2026-12-18: "I dont like the way Inferno is so crouched when he's on the bike. I understand when he's
## driving through the forest with the bears but afterwards he should relax."). How Inferno sits the quad. His seated clip
## (WoodsQuadChamber.BULL_SIT_CLIP, Chair_Sit_Idle_M) was frozen at 4.0 s everywhere: the part of it where he folds forward over his knees
## (torso 45 deg off upright, head below his shoulders - measured 2026-12-18 with the motion layer off). The same clip sits back up from
## RELAX_FROM (still the fold) to upright by ~9 s, so the relaxed seat is a later frame of the SAME clip, reached by playing it forward:
##   ALERT   the woods ride while bears hold the road: the fold (ALERT_AT), low behind the bars
##   CRUISE  once the road is clear, and every ride in town: sat up (CRUISE_AT; torso ~17 deg with the bars hold), hands on the grips
## The room that seats him owns the value (WoodsQuadChamber.quad_posture; the town always rides CRUISE).
enum QuadPosture {ALERT, CRUISE}
const ALERT_AT := 4.0
const RELAX_FROM := 7.6
const CRUISE_AT := 9.0


## The seated clip's frame for posture `p`.
static func sit_at(p: int) -> float:
	return ALERT_AT if p == QuadPosture.ALERT else CRUISE_AT


## Move Inferno's frozen seated clip toward posture `p` (call every frame he rides). ALERT drops straight into the fold (a threat:
## he gets down); CRUISE plays the clip's own sit-back-up at real speed from RELAX_FROM, so he straightens in about a second.
static func settle_posture(bull: Ep2Actor, p: int, delta: float) -> void:
	if bull == null or bull.anim == null or bull.anim.assigned_animation != WoodsQuadChamber.BULL_SIT_CLIP:
		return
	var at: float = bull.anim.current_animation_position
	var goal: float = sit_at(p)
	if absf(at - goal) < 0.001:
		return
	if p == QuadPosture.CRUISE and at < goal:
		at = minf(maxf(at, RELAX_FROM) + delta, goal)
	else:
		at = goal
	bull.anim.seek(at, true)


## The handlebar grips of flame_quad_ai.glb in the quad's own frame (+X = his left, +Z = forward): the outer bar sections (x 0.55-0.72),
## measured in Blender 2026-12-01 (B2). Shared by the woods ride (WoodsQuadChamber) and the town quad.
const GRIP_LOCAL := Vector3(0.63, 1.70, 0.43)


## Inferno's Winchester rides in a boot along the RIGHT front fender (founder 2026-12-01: he draws it to fire from the saddle): the wrist of
## the stock (Ep2BullHipFire.WRIST_GRIP) at BOOT_GRIP, 25 cm below and outboard of the right bar so the hand drops to it; the barrel runs
## forward and down over the fender (fender top y 1.06-1.26 at x -0.75..-0.95, z 0.6-1.3; footwell 0.55 under the stock: measured on
## flame_quad_ai.glb 2026-12-01).
const BOOT_GRIP := Vector3(-0.88, 1.52, 0.05)
const BOOT_AXIS := Vector3(0.0, -0.19, 1.0)


## The rifle-in-its-boot transform in the quad's frame for a rifle prop of scale `s` (GLB: muzzle +Z, origin centred).
static func boot_local(s: float) -> Transform3D:
	var axis: Vector3 = BOOT_AXIS.normalized()
	var lift: Vector3 = (Vector3.UP - axis * axis.y).normalized()
	var b := Basis(lift.cross(axis).normalized(), lift, axis)
	return Transform3D(b.scaled(Vector3.ONE * s), BOOT_GRIP - b * (Ep2BullHipFire.WRIST_GRIP * s))


## World point of the `side` ("Left" / "Right") handlebar grip of a quad node (its transform carries yaw, steering lean and sway).
static func grip_world(quad: Node3D, side: String) -> Vector3:
	var g: Vector3 = GRIP_LOCAL
	if side == "Right":
		g.x = -g.x
	return quad.global_transform * g


## Put Inferno's palms on `quad`'s handlebar grips this frame (weight `w`; 0 lets go). B2.
static func hands_on_bars(bull: Ep2Actor, quad: Node3D, w: float = 1.0) -> void:
	var hold: Ep2BullHipFire = Ep2BullHipFire.of(bull)
	if hold == null:
		return
	hold.bars = w if quad != null else 0.0
	hold.boot_valid = quad != null and w > 0.0
	hold.bar_quad = quad if w > 0.0 else null     # G1: re-read every frame from the quad itself
	if quad != null:
		hold.bar_left = grip_world(quad, "Left")
		hold.bar_right = grip_world(quad, "Right")
		hold.boot_xf = quad.global_transform * boot_local(hold.rifle_scale)


## Load the quad (the woods ride's model; a plain stand-in body only guards a stripped build) and its engine.
func build() -> void:
	if ResourceLoader.exists(WoodsQuadChamber.QUAD_MODEL):
		var m: Node3D = (load(WoodsQuadChamber.QUAD_MODEL) as PackedScene).instantiate() as Node3D
		m.name = "QuadModel"
		add_child(m)
		_modelled = true
		for wn in m.find_children("Wheel_*", "Node3D", true, false):
			if String(wn.name).count("_") == 1:                     # Wheel_FL ... Wheel_RR, not their rims / nuts
				_wheels.append(wn)
	else:
		var body := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.7, 0.8, 3.4)
		body.mesh = bm
		body.position.y = 0.8
		add_child(body)
	if ResourceLoader.exists(ENGINE):
		var st: AudioStream = load(ENGINE) as AudioStream
		if st is AudioStreamMP3:
			st = (st as AudioStreamMP3).duplicate() as AudioStreamMP3
			(st as AudioStreamMP3).loop = true
		_engine = AudioStreamPlayer3D.new()
		_engine.name = "Engine"
		_engine.stream = st
		_engine.unit_size = 14.0
		_engine.max_distance = 220.0
		_engine.volume_db = -3.0
		_engine.position = Vector3(0.0, 0.9, 0.3)
		add_child(_engine)


## Roll along `points` (world) from the first to the last, parking there. A point's y is the road's height there (0 on the ground; up
## on Inferno's bridge deck, New Fixes C5 - it used to be dropped, which ran the quad along the railway UNDER the bridge).
func drive(points: Array) -> void:
	path = []
	for p in points:
		path.append(p as Vector3)
	_len = 0.0
	for i in path.size() - 1:
		_len += (path[i] as Vector3).distance_to(path[i + 1])
	_s = 0.0
	_seg = 0
	speed = CRUISE * 0.8
	is_parked = path.size() < 2
	visible = true
	if path.size() >= 2:
		position = path[0]
		yaw = atan2((path[1] as Vector3).x - (path[0] as Vector3).x, (path[1] as Vector3).z - (path[0] as Vector3).z)
		rotation = Vector3(0.0, yaw, 0.0)
	if _engine != null and _engine.is_inside_tree():
		_engine.play()


func step(delta: float) -> void:
	if is_parked or path.size() < 2 or delta <= 0.0:
		return
	var left: float = _len - _s
	var cruise: float = OPEN_ROAD if (position.z > 1495.0 or absf(position.x) > 45.0) and left > 3.0 * BRAKE_DIST else CRUISE
	var want: float = cruise if left > BRAKE_DIST else maxf(MIN_V, CRUISE * left / BRAKE_DIST)
	speed = move_toward(speed, want, ACCEL * delta)
	_s = minf(_len, _s + speed * delta)
	var acc: float = 0.0
	var i: int = 0
	while i < path.size() - 2 and acc + (path[i] as Vector3).distance_to(path[i + 1]) < _s:
		acc += (path[i] as Vector3).distance_to(path[i + 1])
		i += 1
	_seg = i
	var a: Vector3 = path[i]
	var b: Vector3 = path[i + 1]
	var t: float = clampf((_s - acc) / maxf(a.distance_to(b), 0.01), 0.0, 1.0)
	position = a.lerp(b, t)
	yaw = lerp_angle(yaw, atan2(b.x - a.x, b.z - a.z), clampf(4.0 * delta, 0.0, 1.0))
	rotation = Vector3(-atan2(b.y - a.y, Vector2(b.x - a.x, b.z - a.z).length()), yaw, 0.0)    # nose up / down on the bridge's ramps (C5)
	for w in _wheels:
		(w as Node3D).rotation.x += speed * delta / WoodsQuadChamber.QUAD_WHEEL_R
	if _engine != null:
		_engine.pitch_scale = 0.85 + 0.35 * clampf(speed / CRUISE, 0.0, 1.0)
	if _s >= _len - 0.01:
		is_parked = true
		speed = 0.0
		if _engine != null:
			_engine.stop()
		parked.emit()


## Stop for good where it stands, short of the end of its path (the one he rode in to meet is standing in the road in front of him):
## the engine cuts and `parked` fires exactly as it does at the end of the path.
func park_here() -> void:
	if is_parked:
		return
	is_parked = true
	speed = 0.0
	if _engine != null:
		_engine.stop()
	parked.emit()


## How many of the path's points are behind it (passed), for a ride back out the way it came from wherever it stopped.
func points_behind() -> int:
	return mini(_seg + 1, path.size())


## Inferno's actor origin on the saddle for the quad's current pose (the woods ride's seat: WoodsQuadChamber._bull_seat_position).
func seat_position() -> Vector3:
	var f := Vector3(sin(yaw), 0.0, cos(yaw))
	if not _modelled:
		return position + f * 0.55 + Vector3(0.0, 0.62, 0.0)
	# the quad's whole orientation (yaw, and its pitch on the bridge ramps - C5), so the rider tilts with the saddle and the bars
	var b: Basis = Basis.from_euler(Vector3(rotation.x, yaw, 0.0))
	var hips_at: Vector3 = position + b * Vector3(0.0, WoodsQuadChamber.SEAT_TOP_DRIVER + 0.10, WoodsQuadChamber.BULL_SEAT_F)
	return hips_at - b * WoodsQuadChamber.BULL_HIPS


## Where Inferno stands when he swings off: beside the saddle on his left, a little behind it.
func dismount_spot() -> Vector3:
	var f := Vector3(sin(yaw), 0.0, cos(yaw))
	var r := Vector3(-f.z, 0.0, f.x)
	return position - r * 1.6 - f * 0.5


func travelled() -> float:
	return _s


func length() -> float:
	return _len
