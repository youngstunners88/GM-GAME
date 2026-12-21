class_name Ep2HeistGetaway
extends Node3D
## Hammer's gang leaves in the two royal carriages from out front, each driving forward on its own track.
## Wheels turn with distance, the team walks ahead, and a carriage brakes for anyone on its track.
## A child of Ep2AuctionHouse.

const ROUTES := {
	"visitor_royal_palace": [Vector3(17.9, 0, 5.0), Vector3(18.2, 0, 20.0), Vector3(18.4, 0, 33.0), Vector3(21.5, 0, 45.0),
		Vector3(30.0, 0, 61.0), Vector3(46.0, 0, 80.0), Vector3(68.0, 0, 104.0), Vector3(95.0, 0, 134.0), Vector3(118.0, 0, 160.0),
		Vector3(137.0, 0, 182.0), Vector3(152.0, 0, 196.0)],
	"visitor_royal_coach": [Vector3(9.8, 0, -12.5), Vector3(13.3, 0, -6.5), Vector3(15.4, 0, 0.0), Vector3(15.7, 0, 10.0),
		Vector3(15.9, 0, 22.0), Vector3(16.6, 0, 34.0), Vector3(20.0, 0, 46.5), Vector3(28.0, 0, 62.5), Vector3(44.0, 0, 82.0),
		Vector3(66.0, 0, 106.0), Vector3(93.0, 0, 136.0), Vector3(112.0, 0, 156.0), Vector3(128.0, 0, 172.0)],
}
## The rail stop the gang drives for (house-local): the line runs along X, the train stands at the platform, nose to -X.
const RAIL_Z := 205.0
const RAIL_X := Vector2(20.0, 320.0)
const STATION := Vector3(150.0, 0.0, 201.0)
const LOCO := "res://src/assets/models/goldmine_train/goldmine_train.glb"
const TRAIN_AT := Vector3(140.0, 0.6, RAIL_Z)
## The chase: open ground this far either side of the gang's track, and the train's yard round the station.
const CHASE_HALF := 30.0
const STATION_YARD := 45.0
const AT_TRAIN := 30.0
## Pace on open ground: they gallop when he closes in and ease off when he falls behind, so the chase stays in sight.
const CHASE_NEAR := 30.0
const CHASE_FAR := 110.0
const CHASE_FAST := 9.5
const CHASE_SLOW := 5.0
const LEFT_YARD_AT := 120.0
## Rig-local (x, height, forward) numbers from build_visitor_carriages.py: wheels [x, hub height = radius, forward], the coachman's box
## (hip points), the seats inside (hip points), the footmen's platform (where a standing man's soles go), the body's half footprint.
const RIGS := {
	"visitor_royal_palace": {"wheels": [[1.55, 0.88, 1.95], [-1.55, 0.88, 1.95], [1.55, 1.12, -1.9], [-1.55, 1.12, -1.9]], "band": 0.22,
		"half": Vector2(1.8, 3.6), "box": [Vector3(0.3, 2.87, 2.3), Vector3(-0.3, 2.87, 2.3)], "box_drop": 1.05, "box_reach": 0.62,
		"inside": [Vector3(0.0, 2.01, -0.85)], "inside_drop": 0.69, "inside_reach": 0.42,
		"platform": [Vector3(-0.36, 1.49, -2.2), Vector3(0.36, 1.49, -2.2)], "step": Vector3(-1.45, 0.0, -2.2), "cut_steps": true},
	"visitor_royal_coach": {"wheels": [[0.86, 0.6, 1.3], [-0.86, 0.6, 1.3], [0.86, 0.86, -1.25], [-0.86, 0.86, -1.25]], "band": 0.16,
		"half": Vector2(1.05, 2.6), "box": [Vector3(0.24, 2.23, 1.475), Vector3(-0.24, 2.23, 1.475)], "box_drop": 0.8, "box_reach": 0.5,
		"inside": [Vector3(0.0, 1.59, -0.55)], "inside_drop": 0.57, "inside_reach": 0.38,
		"platform": [Vector3(0.0, 1.13, -1.375)], "step": Vector3(-1.2, 0.0, 1.475), "cut_steps": false},
}
const TEAM_REACH := 7.6                             # the leaders' noses ahead of the carriage's centre
const ACCEL := 1.1
const BRAKE := 5.0
const YARD_SPEED := 3.2                             # past the hall and the people out front
const OPEN_AT := 45.0                               # metres along the track where the yard ends
const CLEAR := 0.7                                  # nobody standing closer than this to the carriage's sides on the track ahead
const FOLLOW_GAP := 9.0                             # the coach's team keeps this far behind the palace's tail
const LEAD_DELAY := 2.6                             # seconds from the hand-over to the palace moving ("Drive!")
const CLIMB_SECONDS := 0.8
const RUN_SPEED := 3.4
const FALL_SECONDS := 0.55
const HORSE_CLIP_SPEED := 1.9

class Carriage:
	var rig: Node3D
	var kind: String
	var spec: Dictionary
	var path: Curve3D
	var length: float = 0.0
	var s: float = 0.0
	var speed: float = 0.0
	var moving: bool = false
	var gone: bool = false
	var wheels: Array = []                          # [pivot, radius]
	var horses: Array = []                          # [node, rest local transform]
	var players: Array = []                         # the team's AnimationPlayers
	var start: Transform3D
	var hooves: AudioStreamPlayer3D
	var dust: Array = []
	var solids: Array = []                          # the parked footprints (removed while it drives)
	var moving_rects: Array = []                    # the footprints this frame
	var spun: float = 0.0

var house: Node3D
var carriages: Array = []                           # Carriage: [0] palace, [1] state coach
var riders: Array = []                              # Dictionary per rider (see board())
var released: bool = false
var gone: bool = false                              # both carriages have reached the train
var left_yard: bool = false                         # both carriages are out past the grounds
var train: Node3D
var events: Array = []                                 # gate-readable: [seconds, event]
var min_clearance: float = INF                      # gate-readable: closest any standing person came to a moving carriage's side
var max_slip_deg: float = 0.0                       # gate-readable: worst angle between a carriage's heading and its motion
var _t: float = 0.0
var _split_done: bool = false


func setup(owner_house: Node3D, rigs: Array) -> void:
	house = owner_house
	name = "HeistGetaway"
	for r in rigs:
		var rig: Node3D = r
		var kind: String = _kind_of(rig)
		if not RIGS.has(kind):
			continue
		var c := Carriage.new()
		c.rig = rig
		c.kind = kind
		c.spec = RIGS[kind]
		c.start = rig.transform
		c.solids = rig.get_meta("solids", []) if rig.has_meta("solids") else []
		c.path = _route(rig.transform, ROUTES[kind])
		c.length = c.path.get_baked_length()
		for h in rig.get_children():
			if str(h.name).begins_with("TeamHorse"):
				c.horses.append([h, (h as Node3D).transform])
				c.players.append_array(h.find_children("*", "AnimationPlayer", true, false))
		carriages.append(c)
	carriages.sort_custom(func(a: Carriage, b: Carriage) -> bool: return a.kind == "visitor_royal_palace" and b.kind != a.kind)
	_build_station()


## The rail line, the platform and the train standing at it with steam up: visible from the porch so he knows where they run.
func _build_station() -> void:
	train = Node3D.new()
	train.name = "HeistTrain"
	add_child(train)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.22, 0.2, 0.2)
	dark.roughness = 0.7
	var bed := StandardMaterial3D.new()
	bed.albedo_color = Color(0.36, 0.33, 0.30)
	bed.roughness = 1.0
	var length: float = RAIL_X.y - RAIL_X.x
	var mid: float = (RAIL_X.x + RAIL_X.y) * 0.5
	_box(train, Vector3(length, 0.36, 3.6), Vector3(mid, 0.18, RAIL_Z), bed)
	for side in [-0.78, 0.78]:
		_box(train, Vector3(length, 0.14, 0.14), Vector3(mid, 0.48, RAIL_Z + float(side)), dark)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.40, 0.27, 0.16)
	wood.roughness = 0.95
	_box(train, Vector3(26.0, 0.55, 4.2), STATION + Vector3(0, 0.275, 0), wood)
	_box(train, Vector3(6.0, 3.0, 3.0), STATION + Vector3(-8.0, 1.5, -3.6), wood)
	_box(train, Vector3(6.6, 0.25, 3.6), STATION + Vector3(-8.0, 3.1, -3.6), dark)
	var engine := Node3D.new()
	engine.name = "Train"
	engine.position = TRAIN_AT
	train.add_child(engine)
	if ResourceLoader.exists(LOCO):
		engine.add_child((load(LOCO) as PackedScene).instantiate() as Node3D)
	var cars := [Color(0.42, 0.17, 0.12), Color(0.30, 0.22, 0.14), Color(0.36, 0.14, 0.10)]
	for i in cars.size():
		var m := StandardMaterial3D.new()
		m.albedo_color = cars[i]
		m.roughness = 0.95
		_box(engine, Vector3(8.8, 2.6, 2.4), Vector3(12.4 + float(i) * 9.6, 1.95, 0.0), m)
		_box(engine, Vector3(9.1, 0.2, 2.7), Vector3(12.4 + float(i) * 9.6, 3.35, 0.0), dark)
		_box(engine, Vector3(9.0, 0.3, 2.2), Vector3(12.4 + float(i) * 9.6, 0.62, 0.0), dark)
	var steam := CPUParticles3D.new()
	steam.name = "Steam"
	var puff := SphereMesh.new()
	puff.radius = 0.6
	puff.height = 1.2
	puff.radial_segments = 8
	puff.rings = 4
	var pm := StandardMaterial3D.new()
	pm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pm.vertex_color_use_as_albedo = true
	puff.material = pm
	steam.mesh = puff
	steam.amount = 40
	steam.lifetime = 7.0
	steam.direction = Vector3.UP
	steam.spread = 10.0
	steam.initial_velocity_min = 2.0
	steam.initial_velocity_max = 3.2
	steam.gravity = Vector3(0.8, 0.6, 0.0)
	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.6))
	grow.add_point(Vector2(1.0, 3.4))
	steam.scale_amount_curve = grow
	var fade := Gradient.new()
	fade.set_color(0, Color(0.85, 0.84, 0.82, 0.8))
	fade.set_color(1, Color(0.95, 0.94, 0.92, 0.0))
	steam.color_ramp = fade
	steam.position = Vector3(-4.85, 3.95, 0.0)
	engine.add_child(steam)


func _box(parent: Node3D, size: Vector3, at: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


## True where he may ride during the chase (house-local): along the gang's track and round the station.
func in_chase_lane(l: Vector3) -> bool:
	var flat := Vector3(l.x, 0.0, l.z)
	if flat.distance_to(STATION) < STATION_YARD:
		return true
	if carriages.is_empty():
		return false
	var c: Carriage = carriages[0]
	var near: Vector3 = c.path.get_closest_point(flat)
	return Vector2(near.x - flat.x, near.z - flat.z).length() < CHASE_HALF


## He has caught up with them at the train (house-local).
func at_train(l: Vector3) -> bool:
	return Vector2(l.x - STATION.x, l.z - STATION.z).length() < AT_TRAIN


static func _kind_of(rig: Node3D) -> String:
	var n: String = str(rig.name)
	for k in RIGS:
		if n.begins_with("Visitor_" + str(k)):
			return k
	return ""


## The carriage's track: straight out along its own heading for a team's length (so the parked team is already on it), then the route.
static func _route(start: Transform3D, way: Array) -> Curve3D:
	var fwd: Vector3 = (start.basis * Vector3(0, 0, 1)) * Vector3(1, 0, 1)
	fwd = fwd.normalized()
	var pts: Array = [start.origin, start.origin + fwd * 4.0, start.origin + fwd * 8.0]
	pts.append_array(way)
	var c := Curve3D.new()
	c.bake_interval = 0.2
	for i in pts.size():
		var prev: Vector3 = pts[maxi(i - 1, 0)]
		var next: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var handle: Vector3 = (next - prev) / 6.0
		if i <= 2:
			handle = fwd * 4.0 / 3.0
		c.add_point(pts[i], -handle, handle)
	return c


## Where the track is `s` metres along it, and its heading there (past either end: straight on).
func track(c: Carriage, s: float) -> Array:
	var p: Vector3
	var t: Vector3
	if s <= 0.0:
		t = (c.path.sample_baked(0.3) - c.path.sample_baked(0.0)).normalized()
		p = c.path.sample_baked(0.0) + t * s
	elif s >= c.length:
		t = (c.path.sample_baked(c.length) - c.path.sample_baked(c.length - 0.3)).normalized()
		p = c.path.sample_baked(c.length) + t * (s - c.length)
	else:
		p = c.path.sample_baked(s)
		t = (c.path.sample_baked(minf(s + 0.3, c.length)) - c.path.sample_baked(maxf(s - 0.3, 0.0))).normalized()
	p.y = 0.0
	t.y = 0.0
	return [p, t.normalized() if t.length() > 0.001 else Vector3(0, 0, 1)]


# --- the crew boards --------------------------------------------------------------------------------------------------------------

## Put `folk` on carriage `ci` at a `role` ("drive", "bench", "inside", "stand") seat `slot`. `walk_from`: house-local point he runs from
## and climbs aboard (null: he is already aboard - the film gave him the time to get there).
func board(folk: Ep2TownFolk, ci: int, role: String, slot: int, walk_from: Variant = null) -> void:
	if folk == null or ci >= carriages.size():
		return
	var c: Carriage = carriages[ci]
	var at: Vector3
	var hip_y: float = 0.0
	if role == "stand":
		at = c.spec["platform"][slot % (c.spec["platform"] as Array).size()]
	else:
		var seats: Array = c.spec["inside" if role == "inside" else "box"]
		at = seats[slot % seats.size()]
		var drop: float = float(c.spec["inside_drop" if role == "inside" else "box_drop"])
		var reach: float = float(c.spec["inside_reach" if role == "inside" else "box_reach"])
		hip_y = seat_clip(folk, drop, reach, role == "drive", "Getaway" + role.capitalize())
	var r := {"folk": folk, "ci": ci, "role": role, "at": at, "hip_y": hip_y, "aboard": walk_from == null, "climb": -1.0,
		"from": Vector3.ZERO, "fall": -1.0, "fell_from": Vector3.ZERO, "land": Vector3.ZERO, "outside": folk.get_parent() != house,
		"home": folk.global_transform, "visible": folk.visible}
	folk.visible = true
	folk.set_meta("aboard", true)
	if folk.has_meta("cowering"):
		folk.remove_meta("cowering")
	riders.append(r)
	if walk_from != null:
		var step: Vector3 = c.rig.transform * (c.spec["step"] as Vector3)
		folk.place(walk_from)
		folk.walk_clip = "Run"
		folk.walk_path(_walk_way(walk_from, step), RUN_SPEED)
		r["step"] = step
	else:
		_seat_pose(r)
		_place(r, c)


## A runner's way from the porch to the carriage's step: round the lamp posts on the near side of the road, beside the team, never through it.
func _walk_way(from: Vector3, step: Vector3) -> Array:
	var way: Array = []
	if from.x < 6.5 and step.z < -12.0:
		way.append(Vector3(7.4, 0.0, -6.0))
		way.append(Vector3(7.5, 0.0, step.z + 6.5))
	way.append(step)
	return way


## A seated clip from this rider's own rig; returns the seated hips' height over his root (0 when the rig cannot sit).
static func seat_clip(f: Ep2TownFolk, drop: float, reach: float, reins: bool, clip: String) -> float:
	if f == null or f.model == null:
		return 0.0
	var sks: Array = f.model.find_children("*", "Skeleton3D", true, false)
	var ap: AnimationPlayer = f.anim_player()
	if sks.is_empty() or ap == null:
		return 0.0
	var sk: Skeleton3D = sks[0]
	var rel: Transform3D = Transform3D.IDENTITY
	var c: Node = sk
	while c != null and c != f.model:
		if c is Node3D:
			rel = (c as Node3D).transform * rel
		c = c.get_parent()
	var inverse: Basis = rel.basis.inverse()
	var unit: float = maxf(0.0001, f.model.scale.y * rel.basis.get_scale().y)
	var fwd: Vector3 = (inverse * Vector3.BACK).normalized()
	var up: Vector3 = (inverse * Vector3.UP).normalized()
	if not Ep2RanchPose.install_bench(ap, sk, fwd, up, unit, drop, reach, reins, 0.14, 0.1, clip):
		return 0.0
	var anim: Animation = ap.get_animation(clip)
	var hips: int = Ep2RanchPose._find(sk, "Hips")
	if anim == null or hips < 0:
		return 0.0
	for t in anim.get_track_count():
		if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and NodePath(anim.track_get_path(t)).get_concatenated_subnames() == sk.get_bone_name(hips):
			var bone_pos: Vector3 = anim.position_track_interpolate(t, 0.0)
			var parent_xf: Transform3D = sk.get_bone_global_rest(sk.get_bone_parent(hips)) if sk.get_bone_parent(hips) >= 0 else Transform3D.IDENTITY
			return ((f.model.transform * rel) * (parent_xf * bone_pos)).y
	return 0.0


func _seat_pose(r: Dictionary) -> void:
	var f: Ep2TownFolk = r["folk"]
	f.stop()
	match str(r["role"]):
		"drive": f.hold_clip("GetawayDrive" if float(r["hip_y"]) > 0.0 else "Idle")
		"bench": f.hold_clip("GetawayBench" if float(r["hip_y"]) > 0.0 else "Idle")
		"inside": f.hold_clip("GetawayInside" if float(r["hip_y"]) > 0.0 else "Idle")
		_: pass                                     # a standing man keeps his own hold (a guard's long gun stays in his hands)


## The rider where his seat (or the platform) is now.
func _place(r: Dictionary, c: Carriage) -> void:
	var f: Ep2TownFolk = r["folk"]
	var at: Vector3 = r["at"]
	var hip_y: float = float(r["hip_y"])
	var local: Vector3 = at - Vector3(0, hip_y if str(r["role"]) != "stand" else 0.0, 0)
	if str(r["role"]) != "stand" and hip_y <= 0.0:
		local = at - Vector3(0, f.height_m * 0.53, 0)
	var house_p: Vector3 = c.rig.transform * local
	var yaw: float = c.rig.rotation.y
	if bool(r["outside"]):
		f.global_position = house.to_global(house_p)
		f.global_rotation = Vector3(0, house.global_rotation.y + yaw, 0)
	else:
		f.position = house_p
		f.set("_floor_y", house_p.y)
		f.facing = yaw
		f.rotation.y = yaw


# --- the drive --------------------------------------------------------------------------------------------------------------------

## The film is over: the last men run for the coach, and the palace carriage pulls out on Jack's word.
func release() -> void:
	if released:
		return
	released = true
	_t = 0.0
	split_wheels()
	events.append([0.0, "released"])


## The rigs' wheels as their own meshes (they are one fused mesh as built). Once.
func split_wheels() -> void:
	if _split_done:
		return
	_split_done = true
	for c in carriages:
		(c as Carriage).wheels = _split((c as Carriage).rig, (c as Carriage).spec)
		_dress_drive(c)


func tick(delta: float, p: Vector3) -> void:
	if not released or gone:
		return
	_t += delta
	for r in riders:
		_tick_rider(r, delta)
	for i in carriages.size():
		var c: Carriage = carriages[i]
		if c.gone:
			continue
		if not c.moving and _ready_to_go(i):
			c.moving = true
			_unpark(c)
			events.append([_t, "%s moves" % c.kind])
		if c.moving:
			_drive(c, i, delta, p)
	for r in riders:
		var c: Carriage = carriages[int(r["ci"])]
		if bool(r["aboard"]) and float(r["fall"]) < 0.0 and float(r["climb"]) < 0.0:
			if (r["folk"] as Ep2TownFolk).dead:
				_fall(r, c)
			else:
				_place(r, c)
	if not left_yard and carriages.all(func(c: Carriage) -> bool: return c.gone or c.s >= LEFT_YARD_AT):
		left_yard = true
		events.append([_t, "left the yard"])
	if not gone and carriages.all(func(c: Carriage) -> bool: return c.gone):
		gone = true
		events.append([_t, "gone"])


func _ready_to_go(i: int) -> bool:
	var c: Carriage = carriages[i]
	for r in riders:
		if int(r["ci"]) == i and not bool(r["aboard"]) and not (r["folk"] as Ep2TownFolk).dead:
			return false
	if i == 0:
		return _t >= LEAD_DELAY
	var lead: Carriage = carriages[0]
	return lead.moving and _t >= LEAD_DELAY + 1.5


func _drive(c: Carriage, i: int, delta: float, p: Vector3) -> void:
	var top: float = YARD_SPEED
	if c.s >= OPEN_AT:
		var lead: float = Vector2(c.rig.position.x - p.x, c.rig.position.z - p.z).length()
		top = lerpf(CHASE_FAST, CHASE_SLOW, clampf(inverse_lerp(CHASE_NEAR, CHASE_FAR, lead), 0.0, 1.0))
	var blocked: bool = _blocked(c, i, p)
	if blocked:
		c.speed = maxf(0.0, c.speed - BRAKE * delta)
	else:
		c.speed = minf(top, c.speed + ACCEL * delta) if c.speed < top else maxf(top, c.speed - BRAKE * delta)
	var before: Vector3 = c.rig.position
	var ds: float = c.speed * delta
	c.s += ds
	_pose(c)
	var moved: Vector3 = (c.rig.position - before) * Vector3(1, 0, 1)
	if moved.length() > 0.02:
		var head: Vector3 = c.rig.transform.basis * Vector3(0, 0, 1)
		max_slip_deg = maxf(max_slip_deg, rad_to_deg(head.angle_to(moved)))
	c.spun += ds
	for w in c.wheels:
		(w[0] as Node3D).rotation.x = c.spun / float(w[1])
	_set_team(c)
	if c.hooves != null:
		if c.speed > 0.2 and not c.hooves.playing and c.hooves.stream != null:
			c.hooves.play()
		elif c.speed <= 0.2 and c.hooves.playing:
			c.hooves.stop()
		c.hooves.pitch_scale = clampf(0.7 + c.speed / 7.0, 0.7, 1.8)
	for d in c.dust:
		(d as CPUParticles3D).emitting = c.speed > 1.5
	_track_clearance(c, p)
	if c.s >= c.length:
		c.gone = true
		c.moving = false
		c.speed = 0.0
		if c.hooves != null:
			c.hooves.stop()
		for d in c.dust:
			(d as CPUParticles3D).emitting = false
		_set_team(c)
		events.append([_t, "%s at the train" % c.kind])


## Rig and team on the track: the carriage at `s`, each horse at its own point further along (the team leads, the carriage follows).
func _pose(c: Carriage) -> void:
	var at: Array = track(c, c.s)
	var t: Vector3 = at[1]
	c.rig.transform = Transform3D(Basis(Vector3.UP, atan2(t.x, t.z)), at[0])
	for h in c.horses:
		var node: Node3D = h[0]
		var rest: Transform3D = h[1]
		var on: Array = track(c, c.s + rest.origin.z)
		var ht: Vector3 = on[1]
		var side: Vector3 = Vector3(ht.z, 0, -ht.x)
		var local_p: Vector3 = (on[0] as Vector3) + side * rest.origin.x
		var g: Transform3D = house.global_transform * Transform3D(Basis(Vector3.UP, atan2(ht.x, ht.z)) * rest.basis, local_p)
		node.global_transform = g
	var half: Vector2 = c.spec["half"]
	var body_c: Vector3 = at[0]
	var team_c: Vector3 = (track(c, c.s + 5.4)[0] as Vector3)
	_set_rects(c, [_rect_around(body_c, t, half), _rect_around(team_c, (track(c, c.s + 5.4)[1] as Vector3), Vector2(0.95, 2.2))])


static func _rect_around(centre: Vector3, heading: Vector3, half: Vector2) -> Rect2:
	var side := Vector3(heading.z, 0, -heading.x)
	var ex: float = absf(side.x) * half.x + absf(heading.x) * half.y
	var ez: float = absf(side.z) * half.x + absf(heading.z) * half.y
	return Rect2(centre.x - ex, centre.z - ez, ex * 2.0, ez * 2.0)


func _set_rects(c: Carriage, rects: Array) -> void:
	var all: Array = house.get("_rects")
	for r in c.moving_rects:
		all.erase(r)
	c.moving_rects = rects
	all.append_array(rects)


## The parked footprints come off the yard when it pulls out.
func _unpark(c: Carriage) -> void:
	var all: Array = house.get("_rects")
	for r in c.solids:
		all.erase(r)


## Someone (or the carriage in front) on the track ahead within stopping distance.
func _blocked(c: Carriage, i: int, p: Vector3) -> bool:
	var half: Vector2 = c.spec["half"]
	var ahead: float = TEAM_REACH + 1.0 + c.speed * c.speed / (2.0 * BRAKE) + 1.5
	var people: Array = _standing(p)
	var d: float = 0.0
	while d <= ahead:
		var on: Array = track(c, c.s + d)
		var centre: Vector3 = on[0]
		var t: Vector3 = on[1]
		var width: float = (half.x if d < half.y else 0.75) + CLEAR
		for q in people:
			var rel: Vector3 = (q as Vector3) - centre
			rel.y = 0.0
			if absf(rel.dot(t)) < 1.0 and absf(rel.dot(Vector3(t.z, 0, -t.x))) < width:
				return true
		d += 1.0
	if i > 0:
		var lead: Carriage = carriages[0]
		if not lead.gone:
			var tail: Vector3 = (track(lead, lead.s - (lead.spec["half"] as Vector2).y)[0] as Vector3)
			var nose: Vector3 = (track(c, c.s + TEAM_REACH)[0] as Vector3)
			if nose.distance_to(tail) < FOLLOW_GAP:
				return true
	return false


## Everyone standing in the yard who is not riding: the player, and the house's people outside the hall.
func _standing(p: Vector3) -> Array:
	var out: Array = [p]
	for f in house.find_children("*", "Ep2TownFolk", false, false):
		var folk: Ep2TownFolk = f
		if folk.dead or not folk.visible or folk.has_meta("aboard"):
			continue
		if not bool(house.call("inside", folk.position)):
			out.append(folk.position)
	return out


func _track_clearance(c: Carriage, p: Vector3) -> void:
	var half: Vector2 = c.spec["half"]
	var head: Vector3 = c.rig.transform.basis * Vector3(0, 0, 1)
	for q in _standing(p):
		var rel: Vector3 = (q as Vector3) - c.rig.position
		rel.y = 0.0
		var along: float = rel.dot(head)
		if along > -half.y and along < half.y:
			min_clearance = minf(min_clearance, absf(rel.dot(Vector3(head.z, 0, -head.x))) - half.x)


func _set_team(c: Carriage) -> void:
	for ap in c.players:
		var player: AnimationPlayer = ap
		var clip: String = "horse_walk" if c.speed > 0.05 else "horse_stand"
		if c.speed > 4.2 and player.has_animation("horse_gallop"):
			clip = "horse_gallop"
		if player.has_animation(clip) and player.current_animation != clip:
			player.play(clip, 0.3)
		player.speed_scale = (clampf(c.speed / HORSE_CLIP_SPEED, 0.4, 3.4) if clip == "horse_walk" else clampf(c.speed / 6.6, 0.6, 1.5)) \
			if c.speed > 0.05 else 0.85


func _tick_rider(r: Dictionary, delta: float) -> void:
	var f: Ep2TownFolk = r["folk"]
	var c: Carriage = carriages[int(r["ci"])]
	if float(r["fall"]) >= 0.0:
		r["fall"] = minf(1.0, float(r["fall"]) + delta / FALL_SECONDS)
		var k: float = float(r["fall"])
		var at: Vector3 = (r["fell_from"] as Vector3).lerp(r["land"], k)
		at.y = lerpf((r["fell_from"] as Vector3).y, 0.0, k * k)
		f.position = at
		f.set("_floor_y", at.y)
		return
	if bool(r["aboard"]):
		if float(r["climb"]) >= 0.0:
			r["climb"] = minf(1.0, float(r["climb"]) + delta / CLIMB_SECONDS)
			var k: float = float(r["climb"])
			var target: Vector3 = c.rig.transform * ((r["at"] as Vector3) - Vector3(0, float(r["hip_y"]), 0))
			var from: Vector3 = r["from"]
			var at: Vector3 = from.lerp(target, k)
			at.y = lerpf(from.y, target.y, sin(k * PI * 0.5))
			f.position = at
			f.set("_floor_y", at.y)
			f.facing = c.rig.rotation.y
			if k >= 1.0:
				r["climb"] = -1.0
				_seat_pose(r)
				events.append([_t, "%s aboard" % f.name])
		return
	if f.dead:
		r["aboard"] = true
		r["fall"] = 1.0
		return
	if not f.is_walking() and (f.position * Vector3(1, 0, 1)).distance_to((r["step"] as Vector3) * Vector3(1, 0, 1)) < 0.6:
		r["aboard"] = true
		r["climb"] = 0.0
		r["from"] = f.position
		f.stop()
		f.face_yaw(c.rig.rotation.y)


func _fall(r: Dictionary, c: Carriage) -> void:
	var f: Ep2TownFolk = r["folk"]
	var at: Vector3 = r["at"]
	var out: Vector3 = c.rig.transform.basis * Vector3(signf(at.x) if absf(at.x) > 0.01 else -1.0, 0, 0) * ((c.spec["half"] as Vector2).x + 0.6)
	r["fell_from"] = f.position
	var land: Vector3 = c.rig.transform * Vector3(at.x, 0, at.z) + out
	land.y = 0.0
	r["land"] = land
	r["fall"] = 0.0
	f.remove_meta("aboard")
	events.append([_t, "%s shot off" % f.name])


# --- rig dressing for the drive ---------------------------------------------------------------------------------------------------

func _dress_drive(c: Carriage) -> void:
	c.hooves = AudioStreamPlayer3D.new()
	c.hooves.name = "GetawayHooves"
	c.hooves.bus = "SFX"
	c.hooves.unit_size = 10.0
	c.hooves.max_distance = 160.0
	c.hooves.position = Vector3(0, 1.0, 4.0)
	var path: String = "res://src/episode2/extras/audio/town/horse_hooves_loop.ogg"
	if ResourceLoader.exists(path):
		var s: AudioStream = (load(path) as AudioStream).duplicate()
		if s is AudioStreamOggVorbis:
			(s as AudioStreamOggVorbis).loop = true
		c.hooves.stream = s
	c.rig.add_child(c.hooves)
	var half: Vector2 = c.spec["half"]
	for x in [-half.x * 0.8, half.x * 0.8]:
		var d := CPUParticles3D.new()
		d.name = "GetawayDust"
		d.amount = 30
		d.lifetime = 1.8
		d.emitting = false
		d.local_coords = false
		d.position = Vector3(x, 0.1, -half.y * 0.6)
		d.direction = Vector3(0, 0.5, -1)
		d.spread = 35.0
		d.initial_velocity_min = 0.4
		d.initial_velocity_max = 1.2
		d.gravity = Vector3(0, 0.25, 0)
		d.scale_amount_min = 0.6
		d.scale_amount_max = 1.5
		var q := QuadMesh.new()
		q.size = Vector2(1.0, 1.0)
		var m := StandardMaterial3D.new()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(0.66, 0.55, 0.4, 0.35)
		var puff := GradientTexture2D.new()
		puff.fill = GradientTexture2D.FILL_RADIAL
		puff.fill_from = Vector2(0.5, 0.5)
		puff.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		puff.gradient = g
		m.albedo_texture = puff
		q.material = m
		d.mesh = q
		c.rig.add_child(d)
		c.dust.append(d)


## Every triangle wholly inside a wheel's disc moves into that wheel's own mesh, centred on its hub, so it can turn. The palace's unfolded
## door steps and carpet runner (they lie on the road beside it while parked) are folded away: left out of the driving body.
static func _split(rig: Node3D, spec: Dictionary) -> Array:
	var wheels_spec: Array = spec["wheels"]
	var band: float = float(spec["band"])
	var body: MeshInstance3D = null
	for mi in rig.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = mi
		if m.mesh == null or m.mesh.get_surface_count() < 2:
			continue
		var top: Node = m
		var in_team := false
		while top != null and top != rig:
			if str(top.name).begins_with("TeamHorse"):
				in_team = true
			top = top.get_parent()
		if not in_team and m.get_meta("wheel", false) == false:
			body = m
			break
	if body == null:
		return []
	var to_rig: Transform3D = Transform3D.IDENTITY
	var n: Node = body
	while n != null and n != rig:
		to_rig = (n as Node3D).transform * to_rig
		n = n.get_parent()
	var from_rig: Transform3D = to_rig.affine_inverse()
	var src: Mesh = body.mesh
	var kept := ArrayMesh.new()
	var wheel_meshes: Array = []
	for w in wheels_spec:
		wheel_meshes.append(ArrayMesh.new())
	var cut_steps: bool = bool(spec.get("cut_steps", false))
	for s in src.get_surface_count():
		var arrays: Array = src.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if idx.is_empty():
			idx.resize(verts.size())
			for i in verts.size():
				idx[i] = i
		var where := PackedInt32Array()
		where.resize(verts.size())
		for v in verts.size():
			var p: Vector3 = to_rig * verts[v]
			where[v] = 0
			for wi in wheels_spec.size():
				var w: Array = wheels_spec[wi]
				if absf(p.x - float(w[0])) < band and Vector2(p.y - float(w[1]), p.z - float(w[2])).length() < float(w[1]) + 0.03:
					where[v] = wi + 1
					break
		var buckets: Array = []
		for i in wheels_spec.size() + 1:
			buckets.append(PackedInt32Array())
		for t in range(0, idx.size(), 3):
			if cut_steps:
				var cen: Vector3 = (to_rig * verts[idx[t]] + to_rig * verts[idx[t + 1]] + to_rig * verts[idx[t + 2]]) / 3.0
				if cen.x < -1.2 and absf(cen.z) < 0.5 and cen.y < 1.2:
					continue
			var a: int = where[idx[t]]
			var b: int = a if a != 0 and where[idx[t + 1]] == a and where[idx[t + 2]] == a else 0
			var bucket: PackedInt32Array = buckets[b]
			bucket.append(idx[t])
			bucket.append(idx[t + 1])
			bucket.append(idx[t + 2])
			buckets[b] = bucket
		var mat: Material = body.get_active_material(s)
		for bi in buckets.size():
			if (buckets[bi] as PackedInt32Array).is_empty():
				continue
			var out: Array = arrays.duplicate()
			out[Mesh.ARRAY_INDEX] = buckets[bi]
			if bi > 0:
				var w: Array = wheels_spec[bi - 1]
				var hub_local: Vector3 = from_rig * Vector3(float(w[0]), float(w[1]), float(w[2]))
				var moved := PackedVector3Array(verts)
				for v in moved.size():
					moved[v] -= hub_local
				out[Mesh.ARRAY_VERTEX] = moved
			var target: ArrayMesh = kept if bi == 0 else wheel_meshes[bi - 1]
			target.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
			target.surface_set_material(target.get_surface_count() - 1, mat)
	if kept.get_surface_count() == 0:
		return []
	rig.set_meta("parked_mesh", [body, src])
	body.mesh = kept
	for si in kept.get_surface_count():
		body.set_surface_override_material(si, null)
	var made: Array = []
	for wi in wheels_spec.size():
		var wm: ArrayMesh = wheel_meshes[wi]
		if wm.get_surface_count() == 0:
			continue
		var w: Array = wheels_spec[wi]
		var pivot := Node3D.new()
		pivot.name = "GetawayWheel%d" % wi
		rig.add_child(pivot)
		pivot.position = Vector3(float(w[0]), float(w[1]), float(w[2]))
		var wheel := MeshInstance3D.new()
		wheel.name = "Wheel"
		wheel.mesh = wm
		wheel.set_meta("wheel", true)
		pivot.add_child(wheel)
		wheel.transform = Transform3D(to_rig.basis, Vector3.ZERO)
		made.append([pivot, float(w[1])])
	return made


## Back to the parked yard (a retry): the carriages where they stood, whole again, the riders where they were.
func reset() -> void:
	for c in carriages:
		var car: Carriage = c
		car.s = 0.0
		car.speed = 0.0
		car.moving = false
		car.gone = false
		car.spun = 0.0
		car.rig.transform = car.start
		car.rig.visible = true
		for h in car.horses:
			(h[0] as Node3D).transform = h[1]
		for ap in car.players:
			if (ap as AnimationPlayer).has_animation("horse_stand"):
				(ap as AnimationPlayer).play("horse_stand")
		_set_rects(car, [])
		var all: Array = house.get("_rects")
		for r in car.solids:
			if not all.has(r):
				all.append(r)
		for w in car.wheels:
			(w[0] as Node).queue_free()
		car.wheels.clear()
		if car.rig.has_meta("parked_mesh"):
			var pm: Array = car.rig.get_meta("parked_mesh")
			(pm[0] as MeshInstance3D).mesh = pm[1]
			car.rig.remove_meta("parked_mesh")
		for n in [car.hooves] + car.dust:
			if n != null and is_instance_valid(n):
				(n as Node).queue_free()
		car.hooves = null
		car.dust.clear()
	for r in riders:
		var f: Ep2TownFolk = r["folk"]
		if not is_instance_valid(f):
			continue
		if f.has_meta("aboard"):
			f.remove_meta("aboard")
		if bool(r["outside"]):
			f.global_transform = r["home"]
			f.visible = bool(r["visible"])
	riders.clear()
	released = false
	gone = false
	left_yard = false
	_split_done = false
	_t = 0.0
	events.clear()
	min_clearance = INF
	max_slip_deg = 0.0
