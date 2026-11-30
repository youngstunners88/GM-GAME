class_name Ep2HorseDrinkNeck
extends SkeletonModifier3D
## The drinking horse's muzzle ON the water (founder 2026-11-29 B8). The graze clip lowers the head to the grass under the forefeet; with the
## forefeet standing in the shallows that would put the muzzle under water (or, on the bank, over it). This turns the neck about the horse's
## own side axis, after the clip, until the muzzle tip is at `target_y` (world): the surface. Runs only while `weight` > 0.
## Bones of the town horse rig (horse.glb): neck1 -> neck2 -> head; the muzzle is MUZZLE_M along the head bone's own +Y (toward its tail).

const MUZZLE_M := 0.40
var weight: float = 0.0
var target_y: float = 0.0
## Last frame's muzzle tip (world) and its height error (m) after the correction.
var muzzle_world: Vector3 = Vector3.ZERO
var error_m: float = NAN


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	error_m = NAN
	if sk == null:
		return
	var n1: int = sk.find_bone("neck1")
	var hd: int = sk.find_bone("head")
	if n1 < 0 or hd < 0:
		return
	var xf: Transform3D = sk.global_transform
	if weight > 0.001:
		# neck1 first, then neck2 and the head take what it cannot reach: with the head already hanging under the neck root, one joint's
		# arc bottoms out above the water; straightening the chain down gives the rest
		var chain: Array[int] = [n1]
		for bn in ["neck2", "head"]:
			var bi: int = sk.find_bone(bn)
			if bi >= 0:
				chain.append(bi)
		for i in 8:
			for j in chain:
				_turn(sk, xf, j, hd)
	muzzle_world = _tip(sk, hd)
	error_m = muzzle_world.y - target_y


## One step of turning bone `j` about the horse's side axis so the muzzle tip comes toward `target_y`.
func _turn(sk: Skeleton3D, xf: Transform3D, j: int, hd: int) -> void:
	var tip: Vector3 = _tip(sk, hd)
	var pivot: Vector3 = xf * sk.get_bone_global_pose(j).origin
	var arm: Vector3 = tip - pivot
	var horiz: float = Vector2(arm.x, arm.z).length()
	var want: float = (target_y - tip.y) * clampf(weight, 0.0, 1.0)
	if horiz < 0.02 or absf(want) < 0.004:
		return
	var ang: float = atan2(arm.y + want, horiz) - atan2(arm.y, horiz)
	if is_nan(ang):
		return
	# the rig's side-axis sign is not known up front: try both turns, keep the one that lands nearer the target
	var side_w: Vector3 = Vector3(arm.x, 0.0, arm.z).normalized().cross(Vector3.UP)
	var side_s: Vector3 = (xf.basis.inverse() * side_w).normalized()
	var g: Basis = sk.get_bone_global_pose(j).basis.orthonormalized()
	var parent: int = sk.get_bone_parent(j)
	var pb: Basis = sk.get_bone_global_pose(parent).basis.orthonormalized() if parent >= 0 else Basis.IDENTITY
	var aim: float = tip.y + want
	var best_q: Quaternion = sk.get_bone_pose_rotation(j)
	var best_e: float = absf(want)
	for sgn in [-1.0, 1.0]:
		var q: Quaternion = (pb.inverse() * (Basis(side_s, sgn * ang) * g)).get_rotation_quaternion()
		sk.set_bone_pose_rotation(j, q)
		var e: float = absf(aim - _tip(sk, hd).y)
		if e < best_e:
			best_e = e
			best_q = q
	sk.set_bone_pose_rotation(j, best_q)


func _tip(sk: Skeleton3D, hd: int) -> Vector3:
	var hp: Transform3D = sk.global_transform * sk.get_bone_global_pose(hd)
	return hp.origin + hp.basis.y.normalized() * MUZZLE_M * hp.basis.get_scale().y
