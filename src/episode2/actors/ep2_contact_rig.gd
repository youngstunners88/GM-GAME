class_name Ep2ContactRig
extends RefCounted
## Puts a mixamorig body's hands, feet and seat ON things. Advance the clip, call `begin()`, then lay contacts over the pose.
## Points are in the space of the folk's parent. Nothing is kept between frames: same clip time, same calls, same pose.

var folk: Ep2TownFolk = null
var skel: Skeleton3D = null
var unit: float = 1.0                       # metres per skeleton unit
var _b: Dictionary = {}
var _to: Transform3D = Transform3D.IDENTITY # skeleton space -> the folk's parent's space
var _rel: Transform3D = Transform3D.IDENTITY
const NEEDED: Array = ["Hips", "Spine", "Spine1", "Spine2", "Neck", "Head",
	"LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase",
	"LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]
const FINGERS: Array = ["Index", "Middle", "Ring", "Pinky"]


## `names`: this rig's own name for a bone this class calls otherwise ({"Neck": "neck"}).
static func of(who: Ep2TownFolk, names: Dictionary = {}) -> Ep2ContactRig:
	if who == null or who.model == null:
		return null
	var rig := Ep2ContactRig.new()
	rig.folk = who
	for node in who.model.find_children("*", "Skeleton3D", true, false):
		rig.skel = node
		break
	if rig.skel == null:
		return null
	for i in rig.skel.get_bone_count():
		var n: String = rig.skel.get_bone_name(i).replace("mixamorig", "").trim_prefix(":").trim_prefix("_")
		rig._b[n] = i
	var own: Dictionary = rig._b.duplicate()
	for bone in names:
		if own.has(names[bone]):
			rig._b[bone] = own[names[bone]]
	for need in NEEDED:
		if not rig._b.has(need):
			return null
	var c: Node = rig.skel
	while c != null and c != who.model:
		if c is Node3D: rig._rel = (c as Node3D).transform * rig._rel
		c = c.get_parent()
	return rig


func begin() -> void:
	_to = folk.transform * folk.model.transform * _rel
	unit = _to.basis.get_scale().y


func at(bone: String) -> Vector3:
	return (_to * skel.get_bone_global_pose(_b[bone])).origin


func _turn(bone: int, q: Quaternion) -> void:
	var up: Quaternion = (_to.basis * skel.get_bone_global_pose(skel.get_bone_parent(bone)).basis).get_rotation_quaternion() if skel.get_bone_parent(bone) >= 0 \
		else _to.basis.get_rotation_quaternion()
	skel.set_bone_pose_rotation(bone, (up.inverse() * q * up * skel.get_bone_pose_rotation(bone)).normalized())


## Swing `bone` so its child points along `dir`.
func aim(bone: String, child: String, dir: Vector3, w: float = 1.0) -> void:
	if w <= 0.0 or dir.length_squared() < 1e-9: return
	var now: Vector3 = (at(child) - at(bone)).normalized()
	var q := Quaternion(now, dir.normalized())
	_turn(_b[bone], q if w >= 1.0 else Quaternion.IDENTITY.slerp(q, w))


func turn(bone: String, axis: Vector3, angle: float) -> void:
	if absf(angle) > 1e-5: _turn(_b[bone], Quaternion(axis.normalized(), angle))


## Bones set to fixed local rotations (bone name -> Quaternion), blended by `w` from the clip's.
func carry(turns: Dictionary, w: float = 1.0) -> void:
	for bone in turns:
		skel.set_bone_pose_rotation(_b[bone], skel.get_bone_pose_rotation(_b[bone]).slerp((turns[bone] as Quaternion).normalized(), w))


## The pelvis at `point`, blended by `w` from where the clip has it.
func seat(point: Vector3, w: float = 1.0) -> void:
	var hips: int = _b["Hips"]
	var goal: Vector3 = at("Hips").lerp(point, w)
	var parent: int = skel.get_bone_parent(hips)
	var up: Transform3D = _to * skel.get_bone_global_pose(parent) if parent >= 0 else _to
	skel.set_bone_pose_position(hips, up.affine_inverse() * goal)


## Swing the pelvis so his left hip lies along `left` from the right one (square to where he faces).
func square(left: Vector3, w: float = 1.0) -> void:
	aim_between("Hips", "RightUpLeg", "LeftUpLeg", left, w)


## Turn `bone` until the line from `a` to `b` (both under it) runs along `dir`.
func aim_between(bone: String, a: String, b: String, dir: Vector3, w: float) -> void:
	if w <= 0.0: return
	var q := Quaternion((at(b) - at(a)).normalized(), dir.normalized())
	_turn(_b[bone], q if w >= 1.0 else Quaternion.IDENTITY.slerp(q, w))


## Bend the back by `angle` about `axis`, shared over the three spine bones.
func lean(axis: Vector3, angle: float) -> void:
	for bone in ["Spine", "Spine1", "Spine2"]: turn(bone, axis, angle / 3.0)


## Straighten the trunk to stand along `up` (a rider sits upright whatever slouch the clip has).
func upright(up: Vector3, w: float = 1.0) -> void:
	aim("Spine", "Neck", up, w)


func _limb(a: String, m: String, e: String, goal: Vector3, pole: Vector3) -> void:
	var s: Vector3 = at(a)
	var la: float = s.distance_to(at(m))
	var lb: float = at(m).distance_to(at(e))
	var to: Vector3 = goal - s
	var d: float = clampf(to.length(), absf(la - lb) + 0.01, (la + lb) * 0.998)
	var dir: Vector3 = to.normalized()
	var ca: float = clampf((la * la + d * d - lb * lb) / (2.0 * la * d), -1.0, 1.0)
	var side: Vector3 = pole - dir * pole.dot(dir)
	side = side.normalized() if side.length_squared() > 1e-8 else Vector3.UP
	aim(a, m, dir * ca + side * sqrt(1.0 - ca * ca))
	aim(m, e, s + dir * d - at(m))


## The ankle at `goal`, the knee toward `pole` (a direction), the sole pointing along `toes`: level when `toes` is level.
func foot(side: String, goal: Vector3, pole: Vector3, toes: Vector3, w: float = 1.0) -> void:
	if w <= 0.0: return
	var was: Vector3 = (at(side + "ToeBase") - at(side + "Foot")).normalized()
	var hint: Vector3 = _bend(side + "UpLeg", side + "Leg", side + "Foot").lerp(pole.normalized(), w)
	_limb(side + "UpLeg", side + "Leg", side + "Foot", at(side + "Foot").lerp(goal, w), hint)
	aim(side + "Foot", side + "ToeBase", was.lerp(_toe_line(side, toes.normalized()), w))


## The wrist at `goal`, the elbow toward `pole`, the knuckles along `fingers`; `palm` is where the palm faces; `grip` curls the fingers.
func hand(side: String, goal: Vector3, pole: Vector3, fingers: Vector3, palm: Vector3 = Vector3.ZERO, w: float = 1.0, grip: float = 0.0) -> void:
	if w <= 0.0: return
	var tip: String = side + "HandMiddle1"
	var has_tip: bool = _b.has(tip)
	var was: Vector3 = (at(tip) - at(side + "Hand")).normalized() if has_tip else fingers
	var hint: Vector3 = _bend(side + "Arm", side + "ForeArm", side + "Hand").lerp(pole.normalized(), w)
	_limb(side + "Arm", side + "ForeArm", side + "Hand", at(side + "Hand").lerp(goal, w), hint)
	if not has_tip: return
	aim(side + "Hand", tip, was.lerp(fingers.normalized(), w))
	if palm != Vector3.ZERO:
		var along: Vector3 = (at(tip) - at(side + "Hand")).normalized()
		var now: Vector3 = palm_normal(side)
		var want: Vector3 = (palm - along * palm.dot(along)).normalized()
		_turn(_b[side + "Hand"], Quaternion(along, now.signed_angle_to(want, along) * w))
	# the fingers curl from straight toward the palm, whatever the clip had them doing
	var across: Vector3 = (at(tip) - at(side + "Hand")).cross(palm_normal(side)).normalized()
	for f in FINGERS:
		for k in [1, 2, 3]:
			var bone: String = "%sHand%s%d" % [side, f, k]
			if not _b.has(bone): continue
			var i: int = _b[bone]
			skel.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i).slerp(skel.get_bone_rest(i).basis.get_rotation_quaternion(), w))
			turn(bone, across, grip * (0.7 if k == 1 else 0.95) * w)


## Where the palm faces: across the knuckles by along the hand.
func palm_normal(side: String) -> Vector3:
	var along: Vector3 = (at(side + "HandMiddle1") - at(side + "Hand")).normalized()
	var across: Vector3 = (at(side + "HandIndex1") - at(side + "HandPinky1")).normalized()
	var n: Vector3 = along.cross(across) if side == "Left" else across.cross(along)
	return n.normalized()


## Ankle to toe joint when the sole runs along `dir`: the joint sits lower than the ankle by what it does at rest.
func _toe_line(side: String, dir: Vector3) -> Vector3:
	var rest: Vector3 = _rel.basis * (skel.get_bone_global_rest(_b[side + "ToeBase"]).origin - skel.get_bone_global_rest(_b[side + "Foot"]).origin)
	var drop: float = atan2(-rest.y, Vector2(rest.x, rest.z).length())
	var up: Vector3 = Vector3.UP - dir * dir.y
	return dir * cos(drop) - (up.normalized() if up.length_squared() > 1e-6 else Vector3.ZERO) * sin(drop)


func _bend(a: String, m: String, e: String) -> Vector3:
	var line: Vector3 = (at(e) - at(a)).normalized()
	var off: Vector3 = at(m) - at(a)
	off -= line * off.dot(line)
	return off.normalized() if off.length_squared() > 1e-8 else Vector3.ZERO


## Turn the face toward a point, no further than a neck goes.
func look(point: Vector3, w: float = 1.0, limit: float = 0.9) -> void:
	var fwd: Vector3 = (_to.basis * skel.get_bone_global_pose(_b["Head"]).basis * _head_forward()).normalized()
	var want: Vector3 = (point - at("Head")).normalized()
	var angle: float = clampf(fwd.angle_to(want), 0.0, limit) * w
	var axis: Vector3 = fwd.cross(want)
	if axis.length_squared() < 1e-8: return
	turn("Neck", axis, angle * 0.4)
	turn("Head", axis, angle * 0.6)


func _head_forward() -> Vector3:
	var rest: Basis = skel.get_bone_global_rest(_b["Head"]).basis.orthonormalized()
	return rest.inverse() * (_rel.basis.orthonormalized().inverse() * Vector3.BACK)
