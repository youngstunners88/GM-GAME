class_name Ep2TownQuad
extends Node3D
signal parked

const CRUISE := 8.5                    # m/s up the street (the woods ride's quad does 11 flat out)
const ACCEL := 6.0                     # m/s^2 either way
const BRAKE_DIST := 10.0               # starts easing off this far from the park
const MIN_V := 0.7
const OPEN_ROAD := 12.0
const ENGINE := "res://src/assets/sounds/ep2_quad_loop.mp3"
const ROAD := preload("res://src/episode2/actors/ep2_quad_road.gd")
const START := "res://src/assets/sounds/ep2_quad_start.mp3"

var path: Array = []
var yaw: float = 0.0
var is_parked: bool = false
var speed: float = 0.0
var _s: float = 0.0
var _len: float = 0.0
var _seg: int = 0                      # index of the path point it last passed (it is between path[_seg] and path[_seg + 1])
var _added: Array = []                 # points a way round put into its path
var _wheels: Array = []
var _modelled: bool = false
var _engine: AudioStreamPlayer3D = null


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
	if bull == null or bull.anim == null or bull.anim.assigned_animation != Ep2SharedFacts.BULL_SIT_CLIP:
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


const GRIP_LOCAL := Vector3(0.63, 1.70, 0.43)


const GUN_MOUNT := preload("res://src/episode2/art/ep2_quad_gun_mount.gd")
const GUN_AXIS := Vector3(0.0, 0.03, 1.0)


## The rifle on its handlebar mount in the quad's frame, for a rifle prop of scale `s` (GLB: muzzle +Z, origin centred): the wrist of the
## stock is the right-hand grip he steers by, the fore-end lies in the swivel cradle ahead of it.
static func gun_local(s: float) -> Transform3D:
	var axis: Vector3 = GUN_AXIS.normalized()
	var lift: Vector3 = (Vector3.UP - axis * axis.y).normalized()
	var b := Basis(lift.cross(axis).normalized(), lift, axis)
	return Transform3D(b.scaled(Vector3.ONE * s), Vector3(-GRIP_LOCAL.x, GRIP_LOCAL.y, GRIP_LOCAL.z) - b * (Ep2BullHipFire.WRIST_GRIP * s))


## World point of the `side` ("Left" / "Right") handlebar grip of a quad node (its transform carries yaw, steering lean and sway).
static func grip_world(quad: Node3D, side: String) -> Vector3:
	var g: Vector3 = GRIP_LOCAL
	if side == "Right":
		g.x = -g.x
	return quad.global_transform * g


## Put Inferno's left palm on `quad`'s handlebar grip and his right on the mounted rifle this frame (weight `w`; 0 lets go).
static func hands_on_bars(bull: Ep2Actor, quad: Node3D, w: float = 1.0) -> void:
	var hold: Ep2BullHipFire = Ep2BullHipFire.of(bull)
	if hold == null:
		return
	hold.bars = w if quad != null else 0.0
	hold.gun_valid = quad != null and w > 0.0
	hold.bar_quad = quad if w > 0.0 else null     # G1: re-read every frame from the quad itself
	if quad != null:
		hold.bar_left = grip_world(quad, "Left")
		hold.bar_right = grip_world(quad, "Right")
		hold.gun_rest = quad.global_transform * gun_local(hold.rifle_scale)


## Load the quad (the woods ride's model; a plain stand-in body only guards a stripped build) and its engine.
func build() -> void:
	if ResourceLoader.exists(Ep2SharedFacts.QUAD_MODEL):
		var m: Node3D = (load(Ep2SharedFacts.QUAD_MODEL) as PackedScene).instantiate() as Node3D
		m.name = "QuadModel"
		add_child(m)
		_modelled = true
		GUN_MOUNT.fit(self)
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


func drive(points: Array) -> void:
	path = []
	for p in points:
		path.append(p as Vector3)
	_len = 0.0
	for i in path.size() - 1:
		_len += (path[i] as Vector3).distance_to(path[i + 1])
	_s = 0.0
	_seg = 0
	_added = []
	speed = CRUISE * 0.8
	is_parked = path.size() < 2
	visible = true
	if path.size() >= 2:
		position = path[0]
		yaw = atan2((path[1] as Vector3).x - (path[0] as Vector3).x, (path[1] as Vector3).z - (path[0] as Vector3).z)
		rotation = Vector3(0.0, yaw, 0.0)
	if _engine != null and _engine.is_inside_tree():
		_engine.play()


## `room`: metres of clear road in front of it (Ep2QuadRoad.look); it eases off and stands within them.
func step(delta: float, room: float = INF) -> void:
	if is_parked or path.size() < 2 or delta <= 0.0:
		return
	var left: float = _len - _s
	var cruise: float = OPEN_ROAD if (position.z > 1495.0 or absf(position.x) > 45.0) and left > 3.0 * BRAKE_DIST else CRUISE
	var want: float = cruise if left > BRAKE_DIST else maxf(MIN_V, CRUISE * left / BRAKE_DIST)
	speed = ROAD.pace(speed, want, ACCEL, room, delta)
	var rolled: float = minf(speed * delta, minf(room, left))
	_s += rolled
	var at: Array = ROAD.pose(path, _s)
	_seg = at[2]
	var a: Vector3 = path[_seg]
	var b: Vector3 = path[_seg + 1]
	position = at[0]
	if rolled > 0.0:                                          # a standing quad does not turn on the spot
		yaw = lerp_angle(yaw, at[1], clampf(4.0 * delta, 0.0, 1.0))
	rotation = Vector3(-atan2(b.y - a.y, Vector2(b.x - a.x, b.z - a.z).length()), yaw, 0.0)    # nose up / down on the bridge's ramps (C5)
	for w in _wheels:
		(w as Node3D).rotation.x += speed * delta / Ep2SharedFacts.QUAD_WHEEL_R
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
	return path.slice(0, _seg + 1).filter(func(p: Vector3) -> bool: return not _added.has(p)).size()


## Takes the road bent round something (Ep2QuadRoad.bent): it goes on from where it is, at its own pace.
func take_road(bent: Dictionary) -> void:
	path = bent["pts"]
	_s = bent["s"]
	_len = ROAD.length(path)
	_added.append_array(bent["added"])


## Inferno's actor origin on the saddle for the quad's current pose (the woods ride's seat: WoodsQuadChamber._bull_seat_position).
func seat_position() -> Vector3:
	var f := Vector3(sin(yaw), 0.0, cos(yaw))
	if not _modelled:
		return position + f * 0.55 + Vector3(0.0, 0.62, 0.0)
	# the quad's whole orientation (yaw, and its pitch on the bridge ramps - C5), so the rider tilts with the saddle and the bars
	var b: Basis = Basis.from_euler(Vector3(rotation.x, yaw, 0.0))
	var hips_at: Vector3 = position + b * Vector3(0.0, Ep2SharedFacts.SEAT_TOP_DRIVER + 0.10, Ep2SharedFacts.BULL_SEAT_F)
	return hips_at - b * Ep2SharedFacts.BULL_HIPS


## Where Inferno stands when he swings off: beside the saddle on his left, a little behind it.
func dismount_spot() -> Vector3:
	var f := Vector3(sin(yaw), 0.0, cos(yaw))
	var r := Vector3(-f.z, 0.0, f.x)
	return position - r * 1.6 - f * 0.5


func travelled() -> float:
	return _s


func length() -> float:
	return _len
