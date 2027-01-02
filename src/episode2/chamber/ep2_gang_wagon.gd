extends Node3D
## The gang's mud wagon: waits out on the open range, cuts in to the station road and runs beside it. A driver on the box has the reins of
## the pair, a man beside him and one inside have long guns. Wheels turn and hooves fall by the distance it really covers.

const Gait := preload("res://src/episode2/actors/ep2_horse_gait.gd")
const RideGun := preload("res://src/episode2/actors/ep2_ride_gun.gd")
const Heist := preload("res://src/episode2/chamber/auction_hall/heist.gd")
const MESHY := {"Spine": "Spine02", "Spine1": "Spine01", "Spine2": "Spine", "Neck": "neck"}
const HOOVES := "res://src/episode2/extras/audio/town/horse_hooves_loop.ogg"
## [metres along the gang's road, metres to its left]
const WAY := [[86.0, 58.0], [98.0, 43.0], [111.0, 27.0], [124.0, 14.5], [137.0, 9.4], [155.0, 8.6], [180.0, 9.4], [202.0, 12.5]]
const JOIN := 137.0                           # metres along the road where it is beside it
const GO_AT := 46.0                           # he is this far along the road when it sets off
const LEAD := 11.5
const TOP := 13.0
const ACCEL := 4.0
const BRAKE := 3.2
## [model, seat, gun, outlaw coat]: the man on the box first.
const MEN := [["townsman_rancher", Vector3(0.30, 1.97, 1.12), "", -1], ["hammer_tommy_b", Vector3(-0.32, 1.97, 1.12), Ep2ArmoryState.WIN, -1],
	["hammer_outlaw", Vector3(-0.28, 1.94, -0.75), Ep2ArmoryState.BUFF, 1]]

var way: Curve3D
var road: Curve3D
var rig: Node3D
var men: Array = []                           # Ep2TownFolk, MEN order
var arms: Array = []                          # their RideGun, null for the driver
var horses: Array = []                        # [actor, model, Ep2HorseFrame, AnimationPlayer, place in the team]
var wheels: Array = []
var s: float = 0.0
var speed: float = 0.0
var spun: float = 0.0
var moving: bool = false
var driven: bool = true
var _join_s: float = 0.0                      # JOIN on its own way
var _his_pace: float = 10.5
var _his_s: float = -1.0
var _driver: Ep2ContactRig
var _reins: ImmediateMesh
var _sound: AudioStreamPlayer3D


## `dress_man` gives a guard his chase outfit: (folk, model name, parent) -> void.
func build(track: Curve3D, place: Callable, dress_man: Callable) -> void:
	road = track
	way = Curve3D.new()
	way.bake_interval = 0.2
	var pts: Array = WAY.map(func(w: Array) -> Vector3: return place.call(float(w[0]), float(w[1])))
	for i in pts.size():
		var handle: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)) / 6.0
		way.add_point(pts[i], -handle, handle)
	_join_s = way.get_closest_offset(place.call(JOIN, 9.4))
	await Ep2Slice.warm(Heist.RIG_PATH)
	if not Ep2Extras.has(Heist.RIG_PATH):
		return
	rig = (load(Heist.RIG_PATH) as PackedScene).instantiate() as Node3D
	add_child(rig)
	Ep2CarriageLook.dress(rig)
	if Ep2Slice.due(): await Ep2Slice.next()
	for h in Ep2CarriageLook.hitch_team(rig, load(LogansLakeChamber.HORSE_MODEL) as PackedScene, ["black", "brown"], false):
		var model: Node3D = (h as Node3D).get_child(0) as Node3D
		horses.append([h, model, Ep2HorseFrame.of(model), model.find_children("*", "AnimationPlayer", true, false)[0], (h as Node3D).position])
	if Ep2Slice.due(): await Ep2Slice.next()
	wheels = await Ep2HeistGetaway._split(rig, {"wheels": Heist.WHEELS, "band": 0.16})
	for i in MEN.size():
		if Ep2Slice.due(): await Ep2Slice.next()
		await _seat_man(i, dress_man)
	_reins = ImmediateMesh.new()
	var mi := MeshInstance3D.new()
	mi.name = "DrivingReins"
	mi.mesh = _reins
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-2, 0, -1), Vector3(4, 4, 8))
	rig.add_child(mi)
	_sound = AudioStreamPlayer3D.new()
	_sound.bus = "SFX"
	_sound.unit_size = 7.0
	_sound.max_distance = 90.0
	_sound.volume_db = -5.0
	if Ep2Extras.has(HOOVES):
		var loop: AudioStream = (load(HOOVES) as AudioStream).duplicate()
		if loop is AudioStreamOggVorbis:
			(loop as AudioStreamOggVorbis).loop = true
		_sound.stream = loop
	rig.add_child(_sound)
	_pose()


func _seat_man(i: int, dress_man: Callable) -> void:
	var spec: Array = MEN[i]
	var path: String = Ep2AuctionHouse.PEOPLE + str(spec[0]) + ".glb"
	men.append(null)
	arms.append(null)
	if not Ep2Extras.has(path):
		return
	await Ep2Slice.warm(path)
	var man := Ep2TownFolk.new()
	rig.add_child(man)
	if not man.setup(path, 1.82) or not man.has_clips():
		man.free()
		return
	var seat: Vector3 = spec[1]
	await dress_man.call(man, str(spec[0]), rig)
	if int(spec[3]) >= 0:
		Ep2HammerLoadout.wear_coat(man, int(spec[3]))
	var box: bool = seat.z > 1.0
	var drop: float = seat.y - (Heist.DRIVER_FOOT + 0.06 if box else Heist.FLOOR_BOARDS)
	var reach: float = 0.34 if box else (Heist.REAR_FEET if seat.z < -0.3 else Heist.FRONT_FEET)
	var clip: String = "GangBox" if box else "GangBench"
	var hip: float = Ep2HeistGetaway.seat_clip(man, drop, reach, i == 0, clip)
	if hip <= 0.0:
		man.free()
		return
	man.hold_clip(clip)
	man.position = seat - Vector3(0.0, hip, 0.0)
	men[i] = man
	if i == 0:
		_driver = Ep2ContactRig.of(man)
		if _driver == null:
			_driver = Ep2ContactRig.of(man, MESHY)
	else:
		var arm: SkeletonModifier3D = RideGun.give(man, str(spec[2]), MESHY)
		if arm != null:
			arm.set("seat", seat)
			arm.set("boards", Heist.DRIVER_FOOT if box else Heist.FLOOR_BOARDS)
			arm.set("reach", reach)
			arm.set("roofed", not box)
		arms[i] = arm


func _pose() -> void:
	var at: Vector3 = way.sample_baked(s)
	var on: Vector3 = way.sample_baked(minf(s + 0.6, way.get_baked_length())) - way.sample_baked(maxf(minf(s, way.get_baked_length() - 0.6) - 0.6, 0.0))
	rig.transform = Transform3D(Basis(Vector3.UP, atan2(on.x, on.z)), at)
	for h in horses:
		# each horse at its own point up the way, so the pair leads round a bend and the wagon follows
		var ahead: float = s + float(h[4].z)
		var end: float = way.get_baked_length()
		var nose: Vector3 = way.sample_baked(minf(ahead + 0.4, end)) - way.sample_baked(minf(ahead, end) - 0.4)
		var yaw: float = atan2(nose.x, nose.z)
		var spot: Vector3 = way.sample_baked(minf(ahead, end)) + nose.normalized() * maxf(0.0, ahead - end)
		(h[0] as Node3D).transform = rig.transform.affine_inverse() * Transform3D(Basis(Vector3.UP, yaw), spot + Basis(Vector3.UP, yaw) * Vector3(h[4].x, 0, 0))
	for w in wheels:
		(w[0] as Node3D).rotation.x = spun / float(w[1])


## The man in place `i` is shot off it. Without its driver the pair slows down and stands.
func lose(i: int) -> void:
	men[i] = null
	arms[i] = null
	if i == 0:
		_driver = null
		driven = false


func advance(player_s: float, dt: float) -> void:
	if rig == null:
		return
	if _his_s >= 0.0 and dt > 0.0:
		_his_pace = lerpf(_his_pace, clampf((player_s - _his_s) / dt, 3.0, 12.0), minf(1.0, dt * 1.5))
	_his_s = player_s
	moving = moving or player_s >= GO_AT
	if moving:
		var left: float = way.get_baked_length() - s
		var goal: float = _his_pace + (player_s + LEAD - road.get_closest_offset(rig.position)) * 0.8
		if s < _join_s:
			# coming in: reach the road just ahead of him
			goal = (_join_s - s) / maxf((JOIN - LEAD - player_s) / _his_pace, 0.5)
		goal = minf(clampf(goal, 3.0, TOP), sqrt(maxf(0.0, 2.0 * BRAKE * left)))
		if not driven:
			goal = 0.0
		speed = move_toward(speed, goal, dt * (ACCEL if goal > speed else BRAKE * 1.6))
		var ds: float = minf(speed * dt, left)
		s += ds
		spun += ds
		_pose()
	for h in horses:
		Gait.drive(h[3], speed)
	if _sound.stream != null and _sound.is_inside_tree():
		if speed > 1.0 and not _sound.playing:
			_sound.play()
		elif speed <= 1.0 and _sound.playing:
			_sound.stop()
		_sound.pitch_scale = clampf(0.65 + speed * 0.045, 0.7, 1.2)
	for arm in arms:
		if arm != null:
			arm.call("step", dt)
	_draw_reins()


## Each hand has the rein of the horse on its side and the near rein of the other.
func _draw_reins() -> void:
	_reins.clear_surfaces()
	if _driver == null or horses.size() < 2 or DisplayServer.get_name() == "headless":
		return
	_driver.begin()
	_reins.surface_begin(Mesh.PRIMITIVE_TRIANGLES, Ep2HorseTack.leather())
	for h in horses:
		var into: Transform3D = (h[0] as Node3D).transform * (h[1] as Node3D).transform
		var frame: Ep2HorseFrame = h[2]
		for k in 2:
			var bit: Vector3 = into * (frame.inside("head") * (Ep2HorseTack.BIT[k] as Vector3))
			var hand: Vector3 = _driver.at("LeftHand" if k == 0 else "RightHand")
			var back: Vector3 = into * (frame.inside("spine") * Vector3(0.25, 1.62, -0.16 if k == 0 else 0.16))
			Ep2HorseTack.strap(_reins, [hand, hand.lerp(back, 0.6), back + Vector3.UP * 0.02, bit], Vector3.UP)
	_reins.surface_end()
