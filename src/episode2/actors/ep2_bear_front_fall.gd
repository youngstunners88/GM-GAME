extends RefCounted
## A bear struck from behind goes down on his face: his back arches from the blow, his knees give, he throws his paws out and lands flat.
## Built on his own skeleton from his standing pose; every key is set on the ground by the lowest point of his hide.

const CLIP := "Bear_Fall_Front"
const LENGTH := 1.5
const STEPS := 30
const SKIN := preload("res://src/episode2/fx/ep2_body_strike.gd")
## time: [tip of the whole body (deg), bend of the back, thigh forward, knee, paws from hanging (0) to reaching past his head (1), ankle, head back]
const KEYS: Array = [
	[0.00, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0], [0.14, 6.0, -16.0, -6.0, 14.0, 0.10, -4.0, 20.0], [0.42, 20.0, 4.0, 34.0, 84.0, 0.45, 18.0, 6.0],
	[0.66, 48.0, 8.0, 30.0, 78.0, 0.85, 34.0, 14.0], [0.88, 82.0, 0.0, 6.0, 26.0, 1.0, 55.0, 26.0], [0.98, 91.0, -3.0, -2.0, 6.0, 0.96, 62.0, 30.0],
	[1.10, 87.5, 1.0, 1.0, 12.0, 0.93, 60.0, 24.0], [1.24, 90.0, 0.0, 0.0, 6.0, 0.92, 62.0, 26.0], [1.50, 90.0, 0.0, 0.0, 5.0, 0.92, 62.0, 26.0]]

static var _made: Dictionary = {}             # model scene -> its clip


## Adds the clip to this bear. False when his rig is not the one it is made for.
static func install(b: Ep2Actor) -> bool:
	if b.anim == null or b.skeleton == null or b.skeleton.find_bone("Hips") < 0:
		return false
	var lib: AnimationLibrary = b.anim.get_animation_library("")
	if lib.has_animation(CLIP):
		return true
	var path: String = str(b.anim.get_node(b.anim.root_node).get_path_to(b.skeleton))
	if not _made.has(path):
		_made[path] = _build(b, path)
	lib.add_animation(CLIP, _made[path])
	return true


static func _at(t: float) -> Array:
	for i in range(1, KEYS.size()):
		if t <= float(KEYS[i][0]):
			var a: Array = KEYS[i - 1]
			var c: Array = KEYS[i]
			var k: float = smoothstep(0.0, 1.0, (t - float(a[0])) / (float(c[0]) - float(a[0])))
			return range(1, a.size()).map(func(j: int) -> float: return lerpf(float(a[j]), float(c[j]), k))
	return KEYS[-1].slice(1)


static func _build(b: Ep2Actor, path: String) -> Animation:
	var sk: Skeleton3D = b.skeleton
	var kept: Array = []
	for i in sk.get_bone_count():
		kept.append([sk.get_bone_pose_position(i), sk.get_bone_pose_rotation(i)])
	var stand: Array = kept.duplicate(true)
	var idle: Animation = b.anim.get_animation(Ep2BearKit.IDLE)
	for track in idle.get_track_count():
		var bone: int = sk.find_bone(str(idle.track_get_path(track)).get_slice(":", 1))
		if bone < 0:
			continue
		if idle.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			stand[bone][1] = idle.rotation_track_interpolate(track, 0.0)
		elif idle.track_get_type(track) == Animation.TYPE_POSITION_3D:
			stand[bone][0] = idle.position_track_interpolate(track, 0.0)
	var into: Basis = sk.global_basis.orthonormalized().inverse() * b.global_basis.orthonormalized()
	var fwd: Vector3 = (into * Vector3.BACK).normalized()
	var up: Vector3 = (into * Vector3.UP).normalized()
	var left: Vector3 = up.cross(fwd).normalized()
	var hips: int = sk.find_bone("Hips")
	var toes: Array = [sk.find_bone("LeftToeBase"), sk.find_bone("RightToeBase")]
	var skin: Array = _skin_of(b)
	_pose(sk, stand, KEYS[0].slice(1), fwd, up, left)
	var floor_at: float = _lowest(sk, skin, up)
	var toes_at: Vector3 = _mean(sk, toes)
	var out := Animation.new()
	out.length = LENGTH
	out.loop_mode = Animation.LOOP_NONE
	for i in sk.get_bone_count():
		out.track_set_path(out.add_track(Animation.TYPE_ROTATION_3D), NodePath("%s:%s" % [path, sk.get_bone_name(i)]))
	var moved: int = out.add_track(Animation.TYPE_POSITION_3D)
	out.track_set_path(moved, NodePath("%s:%s" % [path, sk.get_bone_name(hips)]))
	for s in STEPS + 1:
		var t: float = LENGTH * float(s) / float(STEPS)
		_pose(sk, stand, _at(t), fwd, up, left)
		var slip: Vector3 = _mean(sk, toes) - toes_at
		var at: Vector3 = sk.get_bone_pose_position(hips) - fwd * slip.dot(fwd) - left * slip.dot(left)
		sk.set_bone_pose_position(hips, at)
		at += up * (floor_at - _lowest(sk, skin, up))
		for i in sk.get_bone_count():
			out.rotation_track_insert_key(i, t, sk.get_bone_pose_rotation(i))
		out.position_track_insert_key(moved, t, at)
	for i in sk.get_bone_count():
		sk.set_bone_pose_position(i, kept[i][0])
		sk.set_bone_pose_rotation(i, kept[i][1])
	return out


static func _pose(sk: Skeleton3D, stand: Array, v: Array, fwd: Vector3, up: Vector3, left: Vector3) -> void:
	for i in sk.get_bone_count():
		sk.set_bone_pose_position(i, stand[i][0])
		sk.set_bone_pose_rotation(i, stand[i][1])
	_turn(sk, "Hips", left, float(v[0]))
	for bone in ["Spine02", "Spine01", "Spine"]:
		_turn(sk, bone, left, float(v[1]) / 3.0)
	var tip := Basis(left, deg_to_rad(float(v[0])))
	for side in [["Left", 1.0], ["Right", -1.0]]:
		var n: String = side[0]
		var s: float = side[1]
		_turn(sk, n + "UpLeg", left, -float(v[2]) * (1.0 if s > 0.0 else 0.8))
		_turn(sk, n + "Leg", left, float(v[3]) * (1.0 if s > 0.0 else 0.9))
		# flat on his belly his legs lie straight out behind him, toes down
		var down: float = smoothstep(55.0, 88.0, float(v[0]))
		var back: Vector3 = (-(tip * up) + left * s * 0.20).normalized()
		_ease(sk, n + "UpLeg", n + "Leg", (back - up * 0.02).normalized(), down)
		_ease(sk, n + "Leg", n + "Foot", (back + up * (0.05 if s > 0.0 else 0.16)).normalized(), down)
		_turn(sk, n + "Foot", left, float(v[5]) * (1.0 - down))
		_ease(sk, n + "Foot", n + "ToeBase", (back * 0.75 - up * 0.65 + left * s * 0.35).normalized(), down)
		# paws: from hanging, flung out and forward, to lying either side of his head
		var k: float = float(v[4])
		var hang: Vector3 = -up + left * s * 0.30
		var flung: Vector3 = fwd * 0.9 + left * s * 0.55 - up * 0.1
		var past: Vector3 = tip * (up * 0.62 + left * s * 0.78 + fwd * 0.10)
		var arm: Vector3 = hang.normalized().slerp(flung.normalized(), smoothstep(0.0, 0.5, k)).slerp(past.normalized(), smoothstep(0.5, 1.0, k))
		_aim(sk, n + "Arm", n + "ForeArm", arm)
		_aim(sk, n + "ForeArm", n + "Hand", arm.slerp((tip * (up * 0.95 - left * s * 0.15)).normalized(), 0.75 * k))
	_turn(sk, "neck", left, -float(v[6]) * 0.5)
	_turn(sk, "Head", left, -float(v[6]) * 0.5)
	_turn(sk, "Head", tip * up, 38.0 * smoothstep(0.6, 0.95, float(v[4])))             # his cheek, not his muzzle, on the ground


static func _turn(sk: Skeleton3D, bone: String, axis: Vector3, degrees: float) -> void:
	var i: int = sk.find_bone(bone)
	if i < 0 or absf(degrees) < 0.01:
		return
	_apply(sk, i, Quaternion(axis.normalized(), deg_to_rad(degrees)))


static func _aim(sk: Skeleton3D, bone: String, child: String, dir: Vector3) -> void:
	var i: int = sk.find_bone(bone)
	var c: int = sk.find_bone(child)
	if i < 0 or c < 0:
		return
	_apply(sk, i, Quaternion((sk.get_bone_global_pose(c).origin - sk.get_bone_global_pose(i).origin).normalized(), dir.normalized()))


static func _ease(sk: Skeleton3D, bone: String, child: String, dir: Vector3, w: float) -> void:
	var i: int = sk.find_bone(bone)
	var c: int = sk.find_bone(child)
	if w > 0.0 and i >= 0 and c >= 0:
		var now: Vector3 = (sk.get_bone_global_pose(c).origin - sk.get_bone_global_pose(i).origin).normalized()
		_apply(sk, i, Quaternion.IDENTITY.slerp(Quaternion(now, dir), w))


static func _apply(sk: Skeleton3D, i: int, q: Quaternion) -> void:
	var parent: int = sk.get_bone_parent(i)
	var over: Quaternion = sk.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(i, (over.inverse() * q * over * sk.get_bone_pose_rotation(i)).normalized())


static func _mean(sk: Skeleton3D, bones: Array) -> Vector3:
	return (sk.get_bone_global_pose(bones[0]).origin + sk.get_bone_global_pose(bones[1]).origin) * 0.5


static func _skin_of(b: Ep2Actor) -> Array:
	for node in b.model.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node
		if mi.skin != null and mi.mesh is ArrayMesh:
			return [mi, SKIN._thin(mi)]
	return []


static func _lowest(sk: Skeleton3D, skin: Array, up: Vector3) -> float:
	var low: float = INF
	if skin.is_empty():
		return 0.0
	for group in skin[1]:
		var bone: int = SKIN._bone_of((skin[0] as MeshInstance3D).skin, sk, int(group[0]))
		if bone < 0:
			continue
		var pts: PackedVector3Array = sk.get_bone_global_pose(bone) * (skin[0] as MeshInstance3D).skin.get_bind_pose(int(group[0])) * (group[1] as PackedVector3Array)
		for p in pts:
			low = minf(low, p.dot(up))
	return low
