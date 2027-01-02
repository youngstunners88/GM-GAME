extends SkeletonModifier3D
## A body's answer to a blow, laid over whatever clip it is in: the struck part is driven along the force, the trunk bends and twists
## about the struck side, the head comes after, and all of it springs back. Each bone is a damped spring.

const STIFF := 11.0                           # rad/s: the blow peaks about 0.1 s after it lands
const DAMP := 0.50
const PEAK := 0.55                            # share of the starting swing a spring of this damping reaches
const REST := 0.0015
const MOST := 0.85                            # radians one bone is ever bent by a blow
## Bones that carry the whole body: turning them would swing the feet.
const ROOTS: Array = ["hips", "pelvis", "root"]
const TRUNK: Array = ["spine", "chest", "torso"]
const HEAD: Array = ["head", "neck"]
const LIMB_LINKS := 2

var _springs: Dictionary = {}                 # bone -> [bend, speed] in the skeleton's own axes
var hits: int = 0


## Strike `skel` at `at` (world) on `bone`, along `dir`. `force` is the bend in radians a square hit on the chest gives the trunk.
static func strike(skel: Skeleton3D, bone: int, at: Vector3, dir: Vector3, force: float) -> Node:
	var layer: Node = skel.get_node_or_null("ImpactPose")
	if layer == null:
		layer = (load("res://src/episode2/actors/ep2_impact_pose.gd") as GDScript).new()
		layer.name = "ImpactPose"
		skel.add_child(layer)
	layer.call("take", bone, at, dir, force)
	return layer


func take(bone: int, at: Vector3, dir: Vector3, force: float) -> void:
	var sk: Skeleton3D = get_parent() as Skeleton3D
	if sk == null or bone < 0:
		return
	hits += 1
	active = true
	set_process(true)
	var into: Basis = sk.global_basis.orthonormalized().inverse()
	var push: Vector3 = into * dir.normalized()
	var p: Vector3 = sk.global_transform.affine_inverse() * at
	var metre: float = 1.0 / maxf(sk.global_basis.get_scale().y, 1e-5)
	# the limb that was struck goes with the blow, from its tip up to where it joins the trunk
	var b: int = bone
	var links: int = 0
	while b >= 0 and not _is(sk, b, TRUNK) and not _is(sk, b, ROOTS):
		if links < LIMB_LINKS:
			_kick(b, _turn(sk, b, p, push, metre, 0.22), force * (1.5 if links == 0 else 0.9))
		links += 1
		b = sk.get_bone_parent(b)
	# the trunk bends away from the blow and twists about the struck side
	var trunk: Array[int] = []
	var heads: Array[int] = []
	for i in sk.get_bone_count():
		if _is(sk, i, TRUNK):
			trunk.append(i)
		elif _is(sk, i, HEAD):
			heads.append(i)
	if not trunk.is_empty():
		var low: int = trunk[0]
		for i in trunk:
			if _depth(sk, i) < _depth(sk, low):
				low = i
		var bend: Vector3 = _turn(sk, low, p, push, metre, 0.34)
		for i in trunk:
			_kick(i, bend, force / float(trunk.size()))
		for i in heads:
			_kick(i, -bend if not _is(sk, bone, HEAD) else bend, force * 0.30 / float(heads.size()))


## The axis and share (length 0..1.3) by which a push at `p` turns what hangs on `bone`; `arm` metres is a full lever.
func _turn(sk: Skeleton3D, bone: int, p: Vector3, push: Vector3, metre: float, arm: float) -> Vector3:
	var lever: Vector3 = (p - sk.get_bone_global_pose(bone).origin) / (arm * metre)
	return lever.cross(push).limit_length(1.3)


func _kick(bone: int, bend: Vector3, force: float) -> void:
	var s: Array = _springs.get(bone, [Vector3.ZERO, Vector3.ZERO])
	s[1] = (s[1] as Vector3) + bend * (force * STIFF / PEAK)
	_springs[bone] = s


static func _depth(sk: Skeleton3D, bone: int) -> int:
	var n: int = 0
	while bone >= 0:
		bone = sk.get_bone_parent(bone)
		n += 1
	return n


static func _is(sk: Skeleton3D, bone: int, kinds: Array) -> bool:
	var n: String = sk.get_bone_name(bone).to_lower()
	return kinds.any(func(k: String) -> bool: return k in n)


## True while the body is still moving from a blow.
func is_moving() -> bool:
	return not _springs.is_empty()


## How far `bone` is bent right now (radians about each of the skeleton's axes).
func bend_of(bone: int) -> Vector3:
	return _springs[bone][0] if _springs.has(bone) else Vector3.ZERO


func step(delta: float) -> void:
	for bone in _springs.keys():
		var s: Array = _springs[bone]
		var left: float = minf(delta, 0.1)
		while left > 0.0:
			var dt: float = minf(left, 1.0 / 120.0)
			left -= dt
			s[1] += (-(s[0] as Vector3) * STIFF * STIFF - (s[1] as Vector3) * 2.0 * DAMP * STIFF) * dt
			s[0] = ((s[0] as Vector3) + (s[1] as Vector3) * dt).limit_length(MOST)
		if (s[0] as Vector3).length() < REST and (s[1] as Vector3).length() < REST * STIFF:
			_springs.erase(bone)


func _process(delta: float) -> void:
	step(delta)
	if _springs.is_empty():
		set_process(false)
	active = not _springs.is_empty()


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	var order: Array = _springs.keys()
	order.sort()                                  # a parent is always numbered before its children
	for bone in order:
		var bend: Vector3 = _springs[bone][0]
		var angle: float = bend.length()
		if angle < 1e-4:
			continue
		var parent: int = sk.get_bone_parent(bone)
		var up: Quaternion = sk.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
		sk.set_bone_pose_rotation(bone, (up.inverse() * Quaternion(bend / angle, angle) * up * sk.get_bone_pose_rotation(bone)).normalized())
