class_name Ep2HeadTrack
extends SkeletonModifier3D
## Turns a townsperson's head (and a little of the neck) toward a point in the world, after the playing clip has posed the body, so a
## person who has noticed Lil Blunt keeps looking at him while the clip goes on (FIX THE SHIT 4 J4, founder 2026-12-14: the Grand Hotel's
## women at the windows "notice him ... heads track him"). The turn is limited to what a neck does (yaw +-70 deg, pitch +-35 deg) and
## eased (LOOK_RATE), so it never snaps; with `tracking` off it eases back to the clip's own head.
##
## Applied in skeleton space like Ep2BearHeadDown: the rotation is built in WORLD space (yaw about world up, pitch about the head's
## horizontal side axis), carried into the skeleton's frame and laid onto the head bone's global pose, then written back as the bone's
## local rotation.

## Where to look (world space). Read every modification pass.
var target_world: Vector3 = Vector3.ZERO
## Look at the target (true) or let the clip's head come back (false).
var tracking: bool = false
var head_bone_name: String = "Head"
var neck_bone_name: String = "neck"
## The body's forward in world space (horizontal), set by the owner each frame: the yaw is measured from it.
var body_forward: Vector3 = Vector3.FORWARD
var max_yaw: float = deg_to_rad(70.0)
var max_pitch: float = deg_to_rad(35.0)
## Of the turn, this share goes into the neck and the rest into the head.
var neck_share: float = 0.35
## How fast the eased angles follow (1/s).
const LOOK_RATE := 5.0
## The angles drawn on the last pass (radians), for tests and captures.
var yaw_drawn: float = 0.0
var pitch_drawn: float = 0.0
var _last_us: int = -1


func _process_modification() -> void:
	var sk: Skeleton3D = get_skeleton()
	if sk == null:
		return
	var h: int = sk.find_bone(head_bone_name)
	var n: int = sk.find_bone(neck_bone_name)
	if h < 0:
		return
	var now: int = Time.get_ticks_usec()
	var dt: float = clampf(float(now - _last_us) / 1e6, 0.0, 0.1) if _last_us >= 0 else 0.016
	_last_us = now
	var want_yaw: float = 0.0
	var want_pitch: float = 0.0
	var head_world: Vector3 = sk.global_transform * sk.get_bone_global_pose(h).origin
	if tracking:
		var to: Vector3 = target_world - head_world
		var flat := Vector3(to.x, 0.0, to.z)
		var fwd := Vector3(body_forward.x, 0.0, body_forward.z)
		if flat.length() > 0.05 and fwd.length() > 0.01:
			want_yaw = clampf(fwd.normalized().signed_angle_to(flat.normalized(), Vector3.UP), -max_yaw, max_yaw)
			want_pitch = clampf(atan2(to.y, flat.length()), -max_pitch, max_pitch)
	var k: float = clampf(LOOK_RATE * dt, 0.0, 1.0)
	yaw_drawn = lerpf(yaw_drawn, want_yaw, k)
	pitch_drawn = lerpf(pitch_drawn, want_pitch, k)
	if absf(yaw_drawn) < 1e-4 and absf(pitch_drawn) < 1e-4:
		return
	var side: Vector3 = Vector3.UP.cross(Quaternion(Vector3.UP, yaw_drawn) * Vector3(body_forward.x, 0.0, body_forward.z).normalized())
	if n >= 0:
		_turn(sk, n, yaw_drawn * neck_share, pitch_drawn * neck_share, side)
	_turn(sk, h, yaw_drawn * (1.0 - neck_share if n >= 0 else 1.0), pitch_drawn * (1.0 - neck_share if n >= 0 else 1.0), side)


## Rotate bone `b` by `yaw` about world up and `pitch` (up = positive) about the world `side` axis, in its parent's frame.
func _turn(sk: Skeleton3D, b: int, yaw: float, pitch: float, side: Vector3) -> void:
	var skb: Basis = sk.global_transform.basis.orthonormalized()
	var world_rot: Basis = Basis(Vector3.UP, yaw)
	if side.length() > 0.01:
		world_rot = Basis(side.normalized(), -pitch) * world_rot
	var rot_sk: Basis = skb.inverse() * world_rot * skb
	var gb: Basis = sk.get_bone_global_pose(b).basis.orthonormalized()
	var new_basis: Basis = rot_sk * gb
	var p: int = sk.get_bone_parent(b)
	var pb: Basis = sk.get_bone_global_pose(p).basis.orthonormalized() if p >= 0 else Basis()
	sk.set_bone_pose_rotation(b, (pb.inverse() * new_basis).get_rotation_quaternion())
