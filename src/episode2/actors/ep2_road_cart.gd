class_name Ep2RoadCart
extends Node3D
## Articulated road encounter. All motion is advanced by the chamber simulation,
## so pause/retry, deterministic tests and browser playback use the same clock.
const DIR := "res://src/episode2/extras/road_cart/"
const STRIDE := 1.5
const WALK_SECONDS := 0.625
const WHEEL_RADIUS := 0.62
const SEAT := Vector3(0.0, 1.33322, -0.77)
var ready_art: bool = false
var distance_m: float = 0.0
var greeting_time: float = -1.0
var _time: float = 0.0
var parked: bool = false
## J5 (founder 2026-12-14, "the donkey should keep dunking its head in the trough to drink"): set by Ep2FarmerTrip while the cart
## stands nose-to at the town trough. Parked anywhere else (the woods road) the donkey just stands.
var drink_at_trough: bool = false
var _fallback: Node3D
var _donkey: Node3D
var _farmer: Node3D
var _wagon: Node3D
var _walk: AnimationPlayer
var _driver: AnimationPlayer
var _walk_clip: StringName
var _drive_clip: StringName
var _greet_clip: StringName
var _donkey_skeleton: Skeleton3D
var _farmer_skeleton: Skeleton3D
var _wheels: Array[Node3D] = []
var _reins: Array[MeshInstance3D] = []
var _rein_mat: StandardMaterial3D


func build(fallback_path: String, fallback_scale: float) -> void:
	name = "DonkeyCart"
	if ResourceLoader.exists(fallback_path):
		_fallback = (load(fallback_path) as PackedScene).instantiate() as Node3D
		_fallback.scale = Vector3.ONE * fallback_scale
		_fallback.rotation.y = -PI * 0.5
		add_child(_fallback)
	_try_upgrade()


func _try_upgrade() -> void:
	if ready_art or not (Ep2Extras.has(DIR + "donkey.glb") and Ep2Extras.has(DIR + "farmer.glb") and Ep2Extras.has(DIR + "cart.glb")):
		return
	_donkey = (load(DIR + "donkey.glb") as PackedScene).instantiate() as Node3D
	_farmer = (load(DIR + "farmer.glb") as PackedScene).instantiate() as Node3D
	_wagon = (load(DIR + "cart.glb") as PackedScene).instantiate() as Node3D
	_donkey.name = "WalkingDonkey"
	_farmer.name = "SeatedFarmer"
	_wagon.name = "ArticulatedCart"
	_donkey.position.z = 1.60
	_farmer.position = SEAT
	_wagon.position.z = -1.30
	add_child(_donkey)
	add_child(_farmer)
	add_child(_wagon)
	_walk = _animation_player(_donkey)
	_driver = _animation_player(_farmer)
	_donkey_skeleton = _donkey.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_farmer_skeleton = _farmer.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_walk_clip = _clip(_walk, "donkey_walk")
	_drive_clip = _clip(_driver, "seated_drive")
	_greet_clip = _clip(_driver, "seated_greet")
	for side in ["L", "R"]:
		var wheel := _wagon.find_child("Wheel_" + side, true, false) as Node3D
		if wheel != null:
			_wheels.append(wheel)
	Ep2Pbr.dress(_wagon, {}, [], true)
	_rein_mat = StandardMaterial3D.new()
	_rein_mat.albedo_color = Color(0.16, 0.075, 0.025)
	_rein_mat.roughness = 0.88
	for side in ["L", "R"]:
		var mi := MeshInstance3D.new()
		mi.name = "Rein_" + side
		mi.material_override = _rein_mat
		add_child(mi)
		_reins.append(mi)
	if _fallback != null:
		_fallback.queue_free()
		_fallback = null
	ready_art = true
	_pose()


func _animation_player(root: Node) -> AnimationPlayer:
	var ap := root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	return ap


func _clip(ap: AnimationPlayer, suffix: String) -> StringName:
	for n in ap.get_animation_list():
		if str(n).ends_with(suffix):
			return n
	push_error("Road cart missing clip: " + suffix)
	return &""


func greet() -> void:
	greeting_time = 0.0


## A round at the donkey (common sense: a shot animal reacts). It is a working animal on a
## story trip, so it is not killed: it throws its head up and shies sideways, and the farmer
## turns on the shooter (his greet clip doubles as the protest). Advanced by advance_motion.
const STARTLE_SECONDS := 1.1
var startle_time: float = -1.0
var startles: int = 0

func startle() -> void:
	startle_time = 0.0
	greeting_time = 0.0
	startles += 1


## Distance along the ray to the donkey's body or head, or -1. Cart space: the donkey walks
## at z 1.6 facing +z (body sphere, then the head ahead of it).
func ray_distance(eye: Vector3, dir: Vector3) -> float:
	var best: float = -1.0
	for s in [[Vector3(0.0, 0.95, 1.55), 0.55], [Vector3(0.0, 1.30, 2.30), 0.32]]:
		var c: Vector3 = global_transform * (s[0] as Vector3)
		var t: float = Ep2Wildlife._ray_sphere(eye, dir, c, float(s[1]))
		if t >= 0.0 and (best < 0.0 or t < best):
			best = t
	return best


func reset_motion() -> void:
	parked = false
	distance_m = 0.0
	_time = 0.0
	greeting_time = -1.0
	_pose()

func set_parked(value: bool) -> void:
	parked = value
	_pose()


func advance_motion(delta: float, travelled: float) -> void:
	_try_upgrade()
	distance_m += travelled
	_time += delta
	if greeting_time >= 0.0:
		greeting_time += delta
		if greeting_time >= 3.0 - 0.000001:
			greeting_time = -1.0
	if startle_time >= 0.0:
		startle_time += delta
		if startle_time >= STARTLE_SECONDS:
			startle_time = -1.0
	_pose()


func _sample(ap: AnimationPlayer, clip: StringName, seconds: float) -> void:
	if ap.current_animation != clip:
		ap.play(clip)
	ap.seek(seconds, true)
	ap.advance(0.0)


## J5: the drink cycle at the trough, on the cart's own clock (_time: paused with the game, saved as "clock").
## Head down over 1.1 s until the muzzle is in the water, drink 3.4 s with small sips, up over 1.0 s, stand and look about
## (left, then right on the next cycle) for 3.0 s, and down again. NECK_DIP/HEAD_DIP are measured: with the cart at
## Ep2FarmerTrip.PARK they put the muzzle tip 0.1 m under the water and 0.3 m inside the near rim, the jaw clear of the planks.
const DRINK_CYCLE := 8.5
const DRINK_DOWN := 1.1
const DRINK_HOLD := 3.4
const DRINK_UP := 1.0
const NECK_DIP := 0.34
const HEAD_DIP := 0.06
const SIP := 0.05
const LOOK_TURN := 0.32

## 0 = head up, 1 = muzzle in the water. Public so the gate reads the same curve the pose uses.
func drink_weight() -> float:
	if not (parked and drink_at_trough):
		return 0.0
	var t: float = fposmod(_time, DRINK_CYCLE)
	if t < DRINK_DOWN:
		return smoothstep(0.0, 1.0, t / DRINK_DOWN)
	if t < DRINK_DOWN + DRINK_HOLD:
		return 1.0
	if t < DRINK_DOWN + DRINK_HOLD + DRINK_UP:
		return 1.0 - smoothstep(0.0, 1.0, (t - DRINK_DOWN - DRINK_HOLD) / DRINK_UP)
	return 0.0


func _drink_pose(shy: float) -> void:
	var w: float = drink_weight() * (1.0 - shy)
	var t: float = fposmod(_time, DRINK_CYCLE)
	var neck: int = _donkey_skeleton.find_bone("neck")
	var head: int = _donkey_skeleton.find_bone("head")
	if neck < 0 or head < 0:
		return
	var sip: float = 0.0
	if t >= DRINK_DOWN and t < DRINK_DOWN + DRINK_HOLD:
		sip = SIP * 0.5 * (1.0 - cos(TAU * 1.4 * (t - DRINK_DOWN)))    # the muzzle works as it drinks
	var look_t: float = t - DRINK_DOWN - DRINK_HOLD - DRINK_UP
	var look: float = 0.0
	if look_t > 0.0:
		var side: float = -1.0 if int(floor(_time / DRINK_CYCLE)) % 2 == 0 else 1.0
		look = side * LOOK_TURN * sin(PI * clampf(look_t / (DRINK_CYCLE - DRINK_DOWN - DRINK_HOLD - DRINK_UP), 0.0, 1.0)) * (1.0 - shy)
	_donkey_skeleton.set_bone_pose_rotation(neck, _donkey_skeleton.get_bone_pose_rotation(neck) * Quaternion(Vector3.UP, look * 0.6) * Quaternion(Vector3.RIGHT, NECK_DIP * w))
	_donkey_skeleton.set_bone_pose_rotation(head, _donkey_skeleton.get_bone_pose_rotation(head) * Quaternion(Vector3.UP, look * 0.4) * Quaternion(Vector3.RIGHT, HEAD_DIP * w - sip * w))


func _pose() -> void:
	if not ready_art:
		return
	if parked:
		_walk.stop()
		_donkey_skeleton.reset_bone_poses()
	else:
		_sample(_walk, _walk_clip, fposmod(distance_m / STRIDE, 1.0) * WALK_SECONDS)
	_sample(_driver, _greet_clip if greeting_time >= 0.0 else _drive_clip, greeting_time if greeting_time >= 0.0 else fposmod(_time, 3.0))
	var shy: float = sin(PI * startle_time / STARTLE_SECONDS) if startle_time >= 0.0 else 0.0
	_donkey.position.x = 0.22 * shy                       # shies off the line, then steps back into the shafts
	if parked and drink_at_trough:
		_drink_pose(shy)
	var head: int = _donkey_skeleton.find_bone("head")
	if head >= 0 and shy > 0.0:                           # throws its head up
		_donkey_skeleton.set_bone_pose_rotation(head, _donkey_skeleton.get_bone_pose_rotation(head) * Quaternion(Vector3.RIGHT, -0.55 * shy))
	_donkey_skeleton.force_update_all_bone_transforms()
	_farmer_skeleton.force_update_all_bone_transforms()
	for wheel in _wheels:
		wheel.rotation.x = fposmod(distance_m / WHEEL_RADIUS, TAU)
	_update_reins()


func hand_position() -> Vector3:
	var bone: int = _farmer_skeleton.find_bone("LeftHand")
	# The Meshy skeleton retains centimetres under its 0.01 armature scale.
	# The curled fingers close 6 cm beyond the wrist along the hand bone.
	return _farmer_skeleton.global_transform * (_farmer_skeleton.get_bone_global_pose(bone) * Vector3(0.0, 6.0, 0.0))


func bridle_position(side: int) -> Vector3:
	var head := _donkey_skeleton.find_bone("head")
	# Rest-space attachment at each bridle cheek; follows animated head exactly.
	var rest := _donkey_skeleton.get_bone_global_rest(head)
	var cheek := Vector3(-0.13 if side == 0 else 0.13, 0.91, 1.04)
	return _donkey_skeleton.global_transform * (_donkey_skeleton.get_bone_global_pose(head) * (rest.affine_inverse() * cheek))


func _bone_world(sk: Skeleton3D, bone_name: String) -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone_name)).origin


func hoof_positions() -> Array[Vector3]:
	var result: Array[Vector3] = []
	if ready_art:
		for n in ["front_L", "front_R", "hind_L", "hind_R"]:
			var b: int = _donkey_skeleton.find_bone(n + "_hoof")
			var pose := _donkey_skeleton.get_bone_global_pose(b)
			# Anatomical sole landmark (.105 m ankle to the measured ground sole).
			result.append(_donkey_skeleton.global_transform * (pose.origin + Vector3(0.0, -0.105, 0.0)))
	return result


func _update_reins() -> void:
	var hand: Vector3 = to_local(hand_position())
	for side in 2:
		var cheek: Vector3 = to_local(bridle_position(side))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		# Narrow leather ribbon; double sided using explicit front/back triangles.
		for i in 16:
			var a := _rein_point(hand, cheek, float(i) / 16.0)
			var b := _rein_point(hand, cheek, float(i + 1) / 16.0)
			var width := Vector3(0.009, 0.0, 0.0)
			for p in [a - width, b - width, b + width, a - width, b + width, a + width,
					a - width, b + width, b - width, a - width, a + width, b + width]:
				st.set_normal(Vector3.UP)
				st.add_vertex(p)
		_reins[side].mesh = st.commit()


func _rein_point(a: Vector3, b: Vector3, t: float) -> Vector3:
	return a.lerp(b, t) + Vector3(0.0, -0.14 * sin(PI * t), 0.0)
