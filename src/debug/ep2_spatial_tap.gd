class_name Ep2SpatialTap
extends Node
## Caches every bone's WORLD transform at the end of each skeleton update (skeleton_updated fires after all
## SkeletonModifier3D passes), so Ep2SpatialFit measures the pose the player actually sees. In Godot 4.3 modifier
## poses are restored after the pass; reading bones later returns the unmodified pose (an IK hand "elsewhere").

var _sk: Skeleton3D = null
var _pose: Array[Transform3D] = []
## The skeleton's own world transform at that capture, so a bone can be read in the skeleton's frame of the SAME update (the root may
## have moved since): Ep2RichJitter (FIX THE SHIT F4) measures per-frame bone pops without the root's walk or turn leaking in.
var skeleton_at_capture: Transform3D = Transform3D.IDENTITY
var captures: int = 0


func bind(sk: Skeleton3D) -> void:
	_sk = sk
	if not sk.skeleton_updated.is_connected(_capture):
		sk.skeleton_updated.connect(_capture)


func _capture() -> void:
	if _sk == null:
		return
	var n: int = _sk.get_bone_count()
	_pose.resize(n)
	var g: Transform3D = _sk.global_transform
	skeleton_at_capture = g
	captures += 1
	for i in n:
		_pose[i] = g * _sk.get_bone_global_pose(i)


func has_pose(bone: int) -> bool:
	return bone >= 0 and bone < _pose.size()


func world(bone: int) -> Transform3D:
	return _pose[bone]
