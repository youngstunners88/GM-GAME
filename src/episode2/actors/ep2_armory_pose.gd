extends RefCounted
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")

static func install(folk: Ep2TownFolk) -> bool:
	var ap: AnimationPlayer = folk.anim_player()
	if ap == null: return false
	var rigs: Array = folk.model.find_children("*", "Skeleton3D", true, false)
	if rigs.is_empty(): return false
	var sk: Skeleton3D = rigs[0]
	var idx: Dictionary = {}
	for n in ["Hips", "Head", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]:
		idx[n] = SOLVE._find(sk, n)
		if idx[n] < 0: return false
	var up: Vector3 = (sk.global_basis.inverse() * Vector3.UP).normalized()
	var fwd: Vector3 = (sk.global_basis.inverse() * folk.global_basis.z).normalized()
	var right: Vector3 = fwd.cross(up).normalized()
	var unit: float = sk.global_basis.get_scale().y
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
	ap.stop()
	# a counter lean recorded for a rig that faced another way tips this man over SIDEWAYS (Rich: 33 deg), and every change to an upright
	# clip then lurches him: he stands at the counter as he idles instead
	if lib.has_animation("Counter") and lib.has_animation("Idle"):
		var tip: float = _side_lean_deg(ap, sk, lib.get_animation("Counter"), right, up)
		if tip > SIDE_LEAN_MAX_DEG:
			lib.remove_animation("Counter")
			lib.add_animation("Counter", _calm(lib.get_animation("Idle")))
	for clip in ["Idle", "Counter", "Greet", "Talk", "Walk", "StairsUp", "Carry"]:
		if not lib.has_animation(clip): continue
		var old: Animation = lib.get_animation(clip)
		var anim: Animation = old.duplicate(true)
		var path: String = str(ap.get_node(ap.root_node).get_path_to(sk))
		var tracks: Dictionary = {}
		for n in idx:
			if n == "Hips": continue
			var b: int = idx[n]
			var bp := NodePath("%s:%s" % [path, sk.get_bone_name(b)])
			var t: int = anim.find_track(bp, Animation.TYPE_ROTATION_3D)
			if t >= 0: anim.remove_track(t)
		for n in idx:
			if n == "Hips": continue
			var t: int = anim.add_track(Animation.TYPE_ROTATION_3D)
			anim.track_set_path(t, NodePath("%s:%s" % [path, sk.get_bone_name(idx[n])]))
			tracks[n] = t
		for frame in 49:
			var phase: float = float(frame) / 48.0 * TAU
			var rot: Dictionary = SOLVE._rest_rotations(sk)
			var hp: Vector3 = sk.get_bone_rest(idx.Hips).origin
			var G: Callable = func(b: int) -> Transform3D: return SOLVE._global(sk, b, rot, hp, idx.Hips)
			for side in ["Left", "Right"]:
				var shoulder: Vector3 = (G.call(idx[side + "Arm"]) as Transform3D).origin
				var sign_side: float = -1.0 if side == "Left" else 1.0
				var arm_length: float = sk.get_bone_rest(idx[side + "ForeArm"]).origin.length() + sk.get_bone_rest(idx[side + "Hand"]).origin.length()
				var swing: float = sin(phase) * (0.045 if clip in ["Walk", "StairsUp"] else 0.008) * sign_side
				var target: Vector3 = shoulder - up * arm_length * 0.92 + right * sign_side * 0.07 / unit + fwd * (0.035 + swing) / unit
				if clip == "Greet" and side == "Right":
					var gesture: float = pow(sin(phase * 0.5), 2.0)
					target += (up * 0.25 + fwd * 0.15) * gesture / unit
				if clip == "Carry": target = hp + up * 0.12 / unit + fwd * 0.32 / unit + right * sign_side * 0.22 / unit
				var pole: Vector3 = shoulder + right * sign_side * 0.35 / unit - up * 0.24 / unit
				SOLVE._reach_arm(sk, idx, rot, G, side, target, pole, -up + fwd * 0.12)
			SOLVE._rotate_global(sk, idx.Head, rot, G, up, 0.035 * sin(phase))
			for n in tracks: anim.rotation_track_insert_key(tracks[n], float(frame) / 48.0 * anim.length, rot[idx[n]])
		lib.remove_animation(clip)
		lib.add_animation(clip, anim)
	folk.procedural_bob = false
	return true


const SIDE_LEAN_MAX_DEG := 10.0
const CALM_S := 0.4                      # each frame of a calmed clip is the mean of this much time either side

## A copy of a standing clip with the recording's shiver averaged out (the raw idle threw his head 1 cm back and forth in 0.1 s, measured).
static func _calm(src: Animation) -> Animation:
	var out: Animation = src.duplicate(true)
	var n: int = maxi(int(round(src.length * 30.0)), 1)
	var half: int = int(CALM_S * 30.0)
	for t in src.get_track_count():
		if src.track_get_type(t) != Animation.TYPE_ROTATION_3D or src.track_get_key_count(t) < 3: continue
		var raw: Array[Quaternion] = []
		for f in n + 1: raw.append(src.rotation_track_interpolate(t, minf(f / 30.0, src.length)))
		for k in range(out.track_get_key_count(t) - 1, -1, -1): out.track_remove_key(t, k)
		for f in n + 1:
			var sum := Vector4.ZERO
			for d in range(-half, half + 1):
				var q: Quaternion = raw[posmod(f + d, n) if src.loop_mode != Animation.LOOP_NONE else clampi(f + d, 0, n)]
				if q.dot(raw[f]) < 0.0: q = -q
				sum += Vector4(q.x, q.y, q.z, q.w) * (1.0 + cos(PI * d / float(half + 1)))
			out.rotation_track_insert_key(t, minf(f / 30.0, src.length), Quaternion(sum.x, sum.y, sum.z, sum.w).normalized())
	return out

## How far (degrees) `anim`'s first frame tips the trunk (hips to upper spine) to either side of upright.
static func _side_lean_deg(ap: AnimationPlayer, sk: Skeleton3D, anim: Animation, right: Vector3, up: Vector3) -> float:
	var hips: int = SOLVE._find(sk, "Hips")
	var chest: int = SOLVE._find(sk, "Spine2")
	if hips < 0 or chest < 0: return 0.0
	var path: String = str(ap.get_node(ap.root_node).get_path_to(sk))
	var rot: Dictionary = SOLVE._rest_rotations(sk)
	for b in sk.get_bone_count():
		var t: int = anim.find_track(NodePath("%s:%s" % [path, sk.get_bone_name(b)]), Animation.TYPE_ROTATION_3D)
		if t >= 0: rot[b] = anim.rotation_track_interpolate(t, 0.0)
	var hp: Vector3 = sk.get_bone_rest(hips).origin
	var trunk: Vector3 = SOLVE._global(sk, chest, rot, hp, hips).origin - SOLVE._global(sk, hips, rot, hp, hips).origin
	return rad_to_deg(absf(atan2(trunk.dot(right), trunk.dot(up))))


const SHARPS := Ep2Extras.SHARPS_SCOPED
## Measured on that mesh (the bake's ANCHOR lines): the trigger hand's palm round the wrist, the support palm under the fore-end, the muzzle.
const GUN_GRIP := Vector3(0.0, -0.062, -0.11)
const GUN_SUPPORT := Vector3(0.0, -0.040, 0.15)
const GUN_MUZZLE := Vector3(0.0, 0.0, 0.7502)
const GUN_SCALE := 1.0
const RIFLE_YAW := 0.70
const HOLD_GRIP := Vector3(-0.13, 0.565, 0.27)          # x, z metres; y x height: the trigger hand's palm
const HOLD_AXIS := Vector3(0.62, 0.70, 0.10)            # the muzzle's way: up and to his left, a little out
const HOLD_SIGHT_OUT := Vector3(0.0, 0.0, 1.0)          # the scope faces out, away from his chest

static func rifle_frame(folk: Ep2TownFolk, aim: bool = false) -> Transform3D:
	if aim:
		return Transform3D(Basis(Vector3.UP, RIFLE_YAW) * Basis(Vector3.RIGHT, -0.05), Vector3(-0.20, folk.height_m * 0.70, 0.08))
	var z: Vector3 = HOLD_AXIS.normalized()
	var y: Vector3 = (HOLD_SIGHT_OUT - z * HOLD_SIGHT_OUT.dot(z)).normalized()
	var x: Vector3 = y.cross(z).normalized()
	return Transform3D(Basis(x, y, z), Vector3(HOLD_GRIP.x, folk.height_m * HOLD_GRIP.y, HOLD_GRIP.z))


## The conversational pose should not use the very end of either arm's reach.
## Move the held prop as a unit, rather than separately clamping either wrist and
## making the hand slide. Keep its authored orientation and stay clear of the chest.
static func _soft_elbow_hold(gun: Transform3D, local: Transform3D, sk: Skeleton3D, idx: Dictionary, pose: Callable) -> Transform3D:
	var shift_to_actor: Transform3D = local.affine_inverse()
	var shoulder := {}
	var radius := {}
	for side in ["Left", "Right"]:
		var arm: int = idx[side + "Arm"]
		var upper: float = sk.get_bone_rest(idx[side + "ForeArm"]).origin.length()
		var lower: float = sk.get_bone_rest(idx[side + "Hand"]).origin.length()
		if upper < 0.001 or lower < 0.001:
			return gun
		shoulder[side] = (pose.call(arm) as Transform3D).origin
		radius[side] = sqrt(upper * upper + lower * lower - 2.0 * upper * lower * cos(deg_to_rad(150.0)))
	var authored_origin: Vector3 = gun.origin
	for _pass in 8:
		for side in ["Right", "Left"]:
			var center: Vector3 = shoulder[side]
			var reach: float = radius[side]
			var point: Vector3 = local * (gun * wrist_on_rifle(side))
			var from_center: Vector3 = point - center
			if from_center.length() > reach:
				var correction: Vector3 = shift_to_actor.basis * (from_center.limit_length(reach) - from_center)
				gun.origin += correction
				gun.origin.x = clampf(gun.origin.x, authored_origin.x - 0.07, authored_origin.x + 0.07)
				gun.origin.y = clampf(gun.origin.y, authored_origin.y - 0.035, authored_origin.y + 0.11)
				gun.origin.z = clampf(gun.origin.z, maxf(0.18, authored_origin.z - 0.07), authored_origin.z + 0.04)
	return gun


static func install_rifle(folk: Ep2TownFolk, target: Vector3 = Vector3.INF) -> bool:
	var ap: AnimationPlayer = folk.anim_player()
	if ap == null: return false
	var sk: Skeleton3D = folk.model.find_children("*", "Skeleton3D", true, false)[0]
	var idx: Dictionary = {}
	for n in ["Hips", "LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]:
		idx[n] = SOLVE._find(sk, n)
		if idx[n] < 0: return false
	ap.play("Idle", 0.0)
	ap.seek(0.0, true)
	ap.advance(0.0)
	var rot: Dictionary = {}
	for b in sk.get_bone_count(): rot[b] = sk.get_bone_pose_rotation(b)
	var hp: Vector3 = sk.get_bone_pose_position(idx.Hips)
	var G: Callable = func(b: int) -> Transform3D: return SOLVE._global(sk, b, rot, hp, idx.Hips)
	var local: Transform3D = sk.global_transform.affine_inverse() * folk.global_transform
	var gun: Transform3D = rifle_frame(folk, target.is_finite())
	if target.is_finite():
		var heading: float = atan2(target.x - folk.global_position.x, target.z - folk.global_position.z) - RIFLE_YAW
		var direction: Vector3 = Basis(Vector3.UP, heading).inverse() * (target - folk.global_position) - gun.origin
		gun.basis = Basis.looking_at(direction.normalized(), Vector3.UP, true)
	else:
		gun = _soft_elbow_hold(gun, local, sk, idx, G)
	var support: Vector3 = gun * ((GUN_SUPPORT - GUN_GRIP) * GUN_SCALE)
	for side in ["Left", "Right"]:
		var palm: Vector3 = support if side == "Left" else gun.origin
		# A palm is distal to the wrist, not the wrist bone origin itself.
		var wrist: Vector3 = palm + gun.basis * (Vector3(0, -0.065, -0.03) if side == "Left" else Vector3(0, -0.015, -0.055))
		var pole: Vector3 = Vector3(0.39 if side == "Left" else -0.43, folk.height_m * 0.56, 0.12)
		SOLVE._reach_arm(sk, idx, rot, G, side, local * wrist, local * pole, (local.basis * gun.basis * Vector3(0, 0.3, 0.95)).normalized())
	var axis: Vector3 = (local.basis * gun.basis * Vector3.FORWARD * -1.0).normalized()
	_roll_support_palm(sk, rot, G, idx.LeftHand, local * support, axis)
	_close_fingers(sk, rot, G, "Left", local * support, axis, 0.022)
	_close_fingers(sk, rot, G, "Right", local * gun.origin, axis, 0.020)
	var anim := Animation.new()
	anim.length = 3.9
	anim.loop_mode = Animation.LOOP_LINEAR
	var path: String = str(ap.get_node(ap.root_node).get_path_to(sk))
	for b in sk.get_bone_count():
		var t: int = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(t, NodePath("%s:%s" % [path, sk.get_bone_name(b)]))
		anim.rotation_track_insert_key(t, 0, rot[b])
		anim.rotation_track_insert_key(t, anim.length, rot[b])
	var t: int = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(t, NodePath("%s:%s" % [path, sk.get_bone_name(idx.Hips)]))
	anim.position_track_insert_key(t, 0, hp)
	anim.position_track_insert_key(t, anim.length, hp)
	ap.stop()
	ap.clear_caches()
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
	if lib.has_animation("InspectRifle"): lib.remove_animation("InspectRifle")
	lib.add_animation("InspectRifle", anim)
	# Keep the solved grip during dialogue and locomotion, retaining each clip's legs.
	var clip_map: Dictionary = {}
	for source in ["Idle", "Counter", "Greet", "Talk", "Reach", "PutDown", "Walk", "GroundedWalk", "GroundedCarry"]:
		if not lib.has_animation(source): continue
		var held: Animation = lib.get_animation(source).duplicate(true)
		for b in sk.get_bone_count():
			var lower: bool = false
			var ancestor: int = b
			while ancestor >= 0:
				if ancestor in [SOLVE._find(sk, "LeftUpLeg"), SOLVE._find(sk, "RightUpLeg"), idx.Hips]:
					lower = ancestor != idx.Hips
					break
				ancestor = sk.get_bone_parent(ancestor)
			if lower or b == idx.Hips: continue
			var bp := NodePath("%s:%s" % [path, sk.get_bone_name(b)])
			var old_track: int = held.find_track(bp, Animation.TYPE_ROTATION_3D)
			if old_track >= 0: held.remove_track(old_track)
			var track: int = held.add_track(Animation.TYPE_ROTATION_3D)
			held.track_set_path(track, bp)
			held.rotation_track_insert_key(track, 0, rot[b])
			held.rotation_track_insert_key(track, held.length, rot[b])
		var held_name: String = "Sharps" + source
		if lib.has_animation(held_name): lib.remove_animation(held_name)
		lib.add_animation(held_name, held)
		clip_map[source.to_lower()] = held_name
	folk.set_meta("sharps_clip_map", clip_map)
	# Store the grip relative to the actual solved hand, including rig scale.
	var hand: Transform3D = sk.global_transform * (G.call(idx.RightHand) as Transform3D)
	folk.set_meta("sharps_hand_transform", hand.affine_inverse() * folk.global_transform * gun)
	return true


## The scoped Sharps in its grip frame (origin = the trigger hand's palm, muzzle +z, sight up, real size): the one rifle that lies in the lit case and
## sits in Rich's hand, so it can pass from one to the other without a swap (null when the streamed model is missing).
static func make_rifle() -> Node3D:
	if not ResourceLoader.exists(SHARPS): return null
	var holder := Node3D.new()
	holder.name = "Sharps"
	var model: Node3D = (load(SHARPS) as PackedScene).instantiate()
	Ep2ArmoryRacks.make_solid(model)
	holder.add_child(model)
	model.transform = Transform3D(Basis().scaled(Vector3.ONE * GUN_SCALE), -GUN_GRIP * GUN_SCALE)
	var muzzle := Marker3D.new()
	muzzle.name = "Muzzle"
	muzzle.position = (GUN_MUZZLE - GUN_GRIP) * GUN_SCALE
	holder.add_child(muzzle)
	return holder


## Where each wrist goes on the rifle (its grip frame): the palm is distal to the wrist, so these are behind and under the contact points.
static func wrist_on_rifle(side: String) -> Vector3:
	return (GUN_SUPPORT - GUN_GRIP) * GUN_SCALE + Vector3(0, -0.065, -0.03) if side == "Left" else Vector3(0, -0.015, -0.055)


static func attach_rifle(folk: Ep2TownFolk) -> Node3D:
	if not folk.has_meta("sharps_hand_transform"): return null
	var holder: Node3D = make_rifle()
	if holder == null: return null
	var sks: Array = folk.model.find_children("*", "Skeleton3D", true, false) if folk.model != null else []
	var rh: int = SOLVE._find(sks[0], "RightHand") if not sks.is_empty() else -1
	if rh < 0 or not folk.attach_prop(holder, (sks[0] as Skeleton3D).get_bone_name(rh)):
		holder.free()
		return null
	holder.transform = folk.get_meta("sharps_hand_transform")
	return holder


## Keep the independent fore-end contact after the firing wrist tracks a moving eye.
static func track_support(folk: Ep2TownFolk, weapon: Node3D) -> void:
	var sk: Skeleton3D = folk.model.find_children("*", "Skeleton3D", true, false)[0]
	var idx: Dictionary = {}
	for name in ["Hips", "LeftArm", "LeftForeArm", "LeftHand"]:
		idx[name] = SOLVE._find(sk, name)
		if idx[name] < 0: return
	var attachment: BoneAttachment3D = weapon.get_parent() as BoneAttachment3D
	var hand: int = sk.find_bone(attachment.bone_name)
	_support_in_reach(sk, hand, idx, weapon)
	var gun: Transform3D = sk.global_transform * sk.get_bone_global_pose(hand) * weapon.transform
	var target: Vector3 = gun * ((GUN_SUPPORT - GUN_GRIP) * GUN_SCALE + Vector3(0, -0.065, -0.03))
	var pole: Vector3 = folk.global_transform * Vector3(0.39, folk.height_m * 0.56, 0.12)
	var inverse: Transform3D = sk.global_transform.affine_inverse()
	var rot: Dictionary = {}
	for b in sk.get_bone_count(): rot[b] = sk.get_bone_pose_rotation(b)
	var hp: Vector3 = sk.get_bone_pose_position(idx.Hips)
	var G: Callable = func(b: int) -> Transform3D: return SOLVE._global(sk, b, rot, hp, idx.Hips)
	SOLVE._reach_arm(sk, idx, rot, G, "Left", inverse * target, inverse * pole,
		(inverse.basis * gun.basis * Vector3(0, 0.3, 0.95)).normalized())
	for name in ["LeftArm", "LeftForeArm", "LeftHand"]: sk.set_bone_pose_rotation(idx[name], rot[idx[name]])
	sk.force_update_all_bone_transforms()


static func _support_in_reach(sk: Skeleton3D, hand: int, idx: Dictionary, weapon: Node3D) -> void:
	sk.force_update_all_bone_transforms()
	var sh: Vector3 = sk.get_bone_global_pose(idx.LeftArm).origin
	var el: Vector3 = sk.get_bone_global_pose(idx.LeftForeArm).origin
	var wr: Vector3 = sk.get_bone_global_pose(idx.LeftHand).origin
	var reach: float = (sh.distance_to(el) + el.distance_to(wr)) * 0.97
	var wrist: Transform3D = sk.get_bone_global_pose(hand)
	var local_f: Vector3 = weapon.transform * wrist_on_rifle("Left")
	var fore: Vector3 = wrist * local_f
	if fore.distance_to(sh) <= reach:
		return
	var g: Vector3 = wrist.origin
	var from: Vector3 = (fore - g).normalized()
	var toward: Vector3 = (sh - g).normalized()
	var axis: Vector3 = from.cross(toward)
	if axis.length_squared() < 1e-10:
		return
	axis = axis.normalized()
	var r: float = fore.distance_to(g)
	var lo: float = 0.0
	var hi: float = from.angle_to(toward)
	for i in 12:
		var mid: float = (lo + hi) * 0.5
		if (g + from.rotated(axis, mid) * r).distance_to(sh) > reach: lo = mid
		else: hi = mid
	var turn := Basis(axis, hi)
	var parent: int = sk.get_bone_parent(hand)
	var pb: Basis = sk.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(hand, (pb.inverse() * turn * wrist.basis.orthonormalized()).get_rotation_quaternion())
	sk.force_update_all_bone_transforms()


## Roll the support hand toward the prop without changing the solved wrist position or the prop's turn.
## Infer the palm normal from this rig's actual rest joint layout instead of assuming a Mixamo bone roll.
static func _roll_support_palm(sk: Skeleton3D, rot: Dictionary, pose: Callable, hand: int, contact: Vector3, axis: Vector3) -> void:
	var index: int = SOLVE._find(sk, "LeftHandIndex1")
	var middle: int = SOLVE._find(sk, "LeftHandMiddle1")
	var pinky: int = SOLVE._find(sk, "LeftHandPinky1")
	if mini(index, mini(middle, pinky)) < 0:
		return
	var rest: Transform3D = sk.get_bone_global_rest(hand)
	var lengthwise: Vector3 = sk.get_bone_global_rest(middle).origin - rest.origin
	var across: Vector3 = sk.get_bone_global_rest(index).origin - sk.get_bone_global_rest(pinky).origin
	var palm: Vector3 = lengthwise.cross(across).normalized()
	if (sk.global_basis * palm).dot(Vector3.DOWN) < 0.0:
		palm = -palm
	var h: Transform3D = pose.call(hand)
	var forward: Vector3 = (h.basis * rest.basis.inverse() * lengthwise).normalized()
	palm = (h.basis * rest.basis.inverse() * palm).normalized()
	var palm_center: Vector3 = h.origin + forward * lengthwise.length() * 0.65
	var to_center: Vector3 = contact + axis * (palm_center - contact).dot(axis) - palm_center
	var want: Vector3 = (to_center - forward * to_center.dot(forward)).normalized()
	if want.length_squared() < 0.5 or palm.length_squared() < 0.5:
		return
	var angle: float = clampf(palm.signed_angle_to(want, forward), -0.72, 0.72)
	var parent: int = sk.get_bone_parent(hand)
	var pb: Basis = (pose.call(parent) as Transform3D).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	rot[hand] = (pb.inverse() * Basis(forward, angle) * h.basis.orthonormalized()).get_rotation_quaternion()


## Flex each phalanx toward the nearest contact point. Rotating about the prop's long axis
## alone did not curl fingers whose bones ran almost parallel to that axis.
static func _close_fingers(sk: Skeleton3D, rot: Dictionary, pose: Callable, side: String, on: Vector3, axis: Vector3, radius: float) -> void:
	for finger in ["Index", "Middle", "Ring", "Pinky", "Thumb"]:
		for joint in [1, 2, 3]:
			var b: int = SOLVE._find(sk, "%sHand%s%d" % [side, finger, joint])
			var tip_b: int = SOLVE._find(sk, "%sHand%s%d" % [side, finger, joint + 1])
			if b < 0 or tip_b < 0:
				break
			var g: Transform3D = pose.call(b)
			var tip: Vector3 = (pose.call(tip_b) as Transform3D).origin
			var off: Vector3 = tip - g.origin
			var near: Vector3 = on + axis * (tip - on).dot(axis)
			var hinge: Vector3 = off.cross(near - tip).normalized()
			if hinge.length_squared() < 0.5:
				continue
			var best: float = 0.0
			var best_err: float = INF
			var limit: float = 0.47 if finger == "Thumb" else (0.82 if joint == 1 else 1.0)
			for step in 21:
				var angle: float = limit * float(step) / 20.0
				var point: Vector3 = g.origin + off.rotated(hinge, angle)
				var rel: Vector3 = point - on
				var distance: float = (rel - axis * rel.dot(axis)).length()
				var err: float = absf(distance - (radius + 0.006)) + angle * 0.001
				if err < best_err:
					best_err = err
					best = angle
			var parent: int = sk.get_bone_parent(b)
			var pb: Basis = (pose.call(parent) as Transform3D).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
			rot[b] = (pb.inverse() * Basis(hinge, best) * g.basis.orthonormalized()).get_rotation_quaternion()
