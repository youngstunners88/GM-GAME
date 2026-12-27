class_name Ep2SeatPose
extends RefCounted
## Sitting on a chair for a townsperson whose rig has no sitting clip: SitIdle, StandUp and SitDown, posed from his own standing pose with
## his feet planted where he stands. The chair is behind him, its seat centre CHAIR_BACK behind his mark.

const SEAT_TOP := 0.46                           # Twn_Chair's seat over the floor it stands on
const CHAIR_BACK := 0.36
const HIPS_BACK := 0.385                         # his hip joints behind his mark, seated
const HIPS_OVER_SEAT := 0.102                    # and over the seat: the flesh he sits on
const MOVE_S := 1.05                             # StandUp and SitDown (one motion, played either way)
const HOLD_S := 1.0                               # the last pose is held past the end, so the next clip always has something to blend from
const STEPS := 24
const BREATH_S := 3.2
const IDLE_BREATHS := 3                          # SitIdle: this many breaths, with one slow shift of his weight and back
const RECLINE := 6.0                             # degrees his back rests against the chair's
const LAP := Vector3(0.030, 0.066, 0.240)        # his folded hands from the middle of his hip joints: to the side, up, ahead
const LEAN := 36.0                               # degrees he leans forward to get his weight over his feet
const FOOT_AHEAD := Vector2(-0.06, 0.16)         # his ankles ahead of his mark, seated: least and most
const ON_BENCH := "OnBench"
const CLIPS := ["SitIdle", "StandUp", "SitDown"]
const PARTS := {"hips": ["hips"], "spine": ["spine"], "chest": ["chest", "spine1", "spine01"], "head": ["head"], "neck": ["neck"],
	"thigh_l": ["thigh_l", "leftupleg"], "shin_l": ["shin_l", "leftleg"], "foot_l": ["foot_l", "leftfoot"],
	"thigh_r": ["thigh_r", "rightupleg"], "shin_r": ["shin_r", "rightleg"], "foot_r": ["foot_r", "rightfoot"],
	"arm_l": ["upperarm_l", "leftarm"], "fore_l": ["forearm_l", "leftforearm"], "hand_l": ["hand_l", "lefthand"],
	"arm_r": ["upperarm_r", "rightarm"], "fore_r": ["forearm_r", "rightforearm"], "hand_r": ["hand_r", "righthand"]}


## Add the three clips to `folk` (standing, Idle playing). False when his rig lacks a bone: he then stays on his feet.
## `seat_top`: the seat over the floor his feet are on. `over`: his hip joints over the seat (the depth of the body under them).
## `prefix` names a second set of clips for another seat (ON_BENCH: Ep2TownFolk keeps those soles on the floor).
static func install(folk: Ep2TownFolk, seat_top: float = SEAT_TOP, over: float = HIPS_OVER_SEAT, prefix: String = "") -> bool:
	var ap: AnimationPlayer = folk.anim_player()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(folk)
	if ap == null or sk == null or not ap.has_animation("Idle"):
		return false
	var idx: Dictionary = bones(sk)
	if idx.is_empty():
		return false
	ap.play("Idle", 0.0)
	ap.seek(0.0, true)
	ap.advance(0.0)
	var stand: Dictionary = {}
	for b in sk.get_bone_count():
		stand[b] = sk.get_bone_pose_rotation(b)
	stand["hips"] = sk.get_bone_pose_position(idx.hips)
	var hip_y: float = seat_top + over
	if prefix == ON_BENCH:                           # the soles come down (or up) onto the floor under this pose, and the hips with them
		var to_folk: Transform3D = Ep2SpatialFit.to_actor(sk, folk)
		var low: float = INF
		for b in Ep2SpatialFit.foot_bones(sk):
			low = minf(low, (to_folk * sk.get_bone_global_pose(b)).origin.y)
		if low != INF:
			hip_y += low - Ep2SpatialFit.sole_offset(sk)
	var up_poses: Array = []
	for k in STEPS + 1:
		up_poses.append(_pose(sk, folk, idx, stand, float(k) / float(STEPS), 0.0, 0.0, hip_y))
	var breath: Array = []
	var keys: int = 8 * IDLE_BREATHS
	for k in keys + 1:
		var shift: float = 0.5 - 0.5 * cos(TAU * float(k) / float(keys))
		breath.append(_pose(sk, folk, idx, stand, 0.0, sin(TAU * float(k) / 8.0), shift * shift, hip_y))
	var path: String = str(ap.get_node(ap.root_node).get_path_to(sk))
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
	ap.stop(true)                                    # nobody may play a clip while it is replaced; Idle starts again below
	var down: Array = up_poses.duplicate()
	down.reverse()
	for row in [["StandUp", up_poses, MOVE_S], ["SitDown", down, MOVE_S], ["SitIdle", breath, BREATH_S * IDLE_BREATHS]]:
		Ep2TownFolk.put_clip(lib, prefix + str(row[0]), _clip(sk, path, idx.hips, row[1], row[2], row[0] == "SitIdle"))
	_put(sk, idx.hips, stand)
	folk.set_meta("stand_pose", stand)
	if not folk.looping_clips.has(prefix + "SitIdle"):
		folk.looping_clips.append(prefix + "SitIdle")
	folk.play_clip("Idle")
	return true


## Part -> bone of `sk`; empty when one is missing.
static func bones(sk: Skeleton3D) -> Dictionary:
	var idx: Dictionary = {}
	for part in PARTS:
		for i in sk.get_bone_count():
			if Ep2TownFolk._bone_key(sk.get_bone_name(i)).replace(".", "_").trim_prefix("mixamorig_") in PARTS[part]:
				idx[part] = i
				break
		if not idx.has(part):
			return {}
	return idx


const PAT_S := 2.6
const PATS := [0.70, 1.05, 1.40]                 # s: the palm comes down
const PAT_AT := Vector3(0.36, 0.055, 0.10)       # the palm on the seat beside her: to her left, over the seat, ahead of her hip joints


## PatBed: she leans a little to her left and pats the bed beside her three times. After `install`. False when the rig will not take it.
static func install_pat(folk: Ep2TownFolk) -> bool:
	var ap: AnimationPlayer = folk.anim_player()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(folk)
	if ap == null or sk == null or not folk.has_meta("stand_pose") or not ap.has_animation("SitIdle"):
		return false
	var idx: Dictionary = bones(sk)
	ap.play("SitIdle", 0.0)                              # she pats from the way she sits
	ap.seek(0.0, true)
	ap.advance(0.0)
	var sat: Dictionary = _read(sk, idx.hips)
	var to_sk: Transform3D = Ep2SpatialFit.to_actor(sk, folk).affine_inverse()
	var unit: float = to_sk.basis.get_scale().x
	var up: Vector3 = (to_sk.basis * Vector3.UP).normalized()
	var fwd: Vector3 = (to_sk.basis * Vector3.BACK).normalized()
	var left: Vector3 = up.cross(fwd).normalized()
	var poses: Array = []
	var n: int = int(PAT_S * 24.0)
	for k in n + 1:
		var t: float = PAT_S * float(k) / float(n)
		var on: float = smoothstep(0.05, 0.6, t) - smoothstep(1.85, 2.5, t)
		var lift: float = 0.0
		for p in PATS:
			lift = maxf(lift, 0.0) + 0.075 * maxf(0.0, 1.0 - absf(t - p + 0.17) / 0.15)
		_put(sk, idx.hips, sat)
		var tip: Basis = Basis(fwd, -deg_to_rad(5.0) * on)
		_turn(sk, idx.spine, tip)
		_turn(sk, idx.chest, tip)
		_turn(sk, idx.neck, tip.inverse())
		var hips_at: Vector3 = (sk.get_bone_global_pose(idx.thigh_l).origin + sk.get_bone_global_pose(idx.thigh_r).origin) * 0.5
		var was: Array = [idx.arm_l, idx.fore_l, idx.hand_l].map(func(b: int) -> Quaternion: return sk.get_bone_pose_rotation(b))
		var hand_was: Basis = sk.get_bone_global_pose(idx.hand_l).basis.orthonormalized()
		var along_was: Vector3 = (sk.get_bone_global_pose(idx.hand_l).origin - sk.get_bone_global_pose(idx.fore_l).origin).normalized()
		var at: Vector3 = hips_at + (left * PAT_AT.x + up * (PAT_AT.y - HIPS_OVER_SEAT + 0.02 + lift) + fwd * PAT_AT.z) * unit
		Ep2ArmIK.solve_two_bone(sk, idx.arm_l, idx.fore_l, idx.hand_l, at, (left * 0.6 - fwd * 0.8 + up * 0.1).normalized())
		var along: Vector3 = (left * 0.75 + fwd * 0.62 - up * 0.08).normalized()
		var palm_was: Vector3 = (-up - along_was * along_was.dot(-up)).normalized()
		var palm: Vector3 = (-up - along * along.dot(-up)).normalized()
		_set_global(sk, idx.hand_l, Basis(along, palm, along.cross(palm)) * Basis(along_was, palm_was, along_was.cross(palm_was)).inverse() * hand_was)
		for i in 3:
			var b: int = [idx.arm_l, idx.fore_l, idx.hand_l][i]
			sk.set_bone_pose_rotation(b, (was[i] as Quaternion).slerp(sk.get_bone_pose_rotation(b), on))
		poses.append(_read(sk, idx.hips))
	_put(sk, idx.hips, folk.get_meta("stand_pose"))
	_put_new_clip(folk, sk, idx, "PatBed", poses, PAT_S, false)
	return true


const WASH_S := 3.4
const BASIN := Vector3(0.0, 0.94, 0.50)          # the water before her: up, ahead of her mark


## WashFace (a loop): bent over a basin, both hands go down for water and up to her face.
static func install_wash(folk: Ep2TownFolk) -> bool:
	var ap: AnimationPlayer = folk.anim_player()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(folk)
	if ap == null or sk == null:
		return false
	if ap.has_animation("WashFace"):
		return true
	var idx: Dictionary = bones(sk)
	if idx.is_empty() or not ap.has_animation("Idle"):
		return false
	ap.play("Idle", 0.0)
	ap.seek(0.0, true)
	ap.advance(0.0)
	var stand: Dictionary = _read(sk, idx.hips)
	var to_sk: Transform3D = Ep2SpatialFit.to_actor(sk, folk).affine_inverse()
	var up: Vector3 = (to_sk.basis * Vector3.UP).normalized()
	var fwd: Vector3 = (to_sk.basis * Vector3.BACK).normalized()
	var left: Vector3 = up.cross(fwd).normalized()
	var unit: float = to_sk.basis.get_scale().x
	var poses: Array = []
	var n: int = int(WASH_S * 24.0)
	for k in n + 1:
		var t: float = WASH_S * float(k) / float(n)
		var up_: float = smoothstep(0.5, 1.1, t) - smoothstep(2.6, 3.2, t)             # 0 = hands in the water, 1 = on her face
		var rub: float = sin((t - 1.1) * TAU * 1.9) * smoothstep(1.05, 1.3, t) * (1.0 - smoothstep(2.35, 2.6, t))
		_put(sk, idx.hips, stand)
		var bow: float = deg_to_rad(lerpf(34.0, 26.0, up_))
		_turn(sk, idx.spine, Basis(left, bow * 0.55))
		_turn(sk, idx.chest, Basis(left, bow * 0.45))
		_turn(sk, idx.head, Basis(left, deg_to_rad(lerpf(4.0, 14.0, up_))))
		var head: Transform3D = sk.get_bone_global_pose(idx.head)
		var face: Vector3 = head.origin + (head.basis.orthonormalized() * sk.get_bone_global_rest(idx.head).basis.orthonormalized().inverse() * (up * 0.05 + fwd * 0.13)) * unit
		for s in ["l", "r"]:
			var out: Vector3 = left if s == "l" else -left
			var water: Vector3 = to_sk * BASIN + out * 0.07 * unit
			var at: Vector3 = water.lerp(face + (out * 0.055 + up * (0.025 * rub - 0.07)) * unit, up_)
			var h: int = idx["hand_" + s]
			var hand_was: Basis = sk.get_bone_global_pose(h).basis.orthonormalized()
			var hang: Vector3 = (sk.get_bone_global_pose(h).origin - sk.get_bone_global_pose(idx["fore_" + s]).origin).normalized()
			var palm_was: Vector3 = (-out - hang * hang.dot(-out)).normalized()
			Ep2ArmIK.solve_two_bone(sk, idx["arm_" + s], idx["fore_" + s], h, at, (out * 0.8 - up * 0.7).normalized())
			var along: Vector3 = (fwd * 0.8 - up * 0.6).normalized().slerp((up * 0.95 - out * 0.2).normalized(), up_)
			var want: Vector3 = (up * 0.8 - out * 0.4).normalized().slerp(-fwd, up_)
			want = (want - along * want.dot(along)).normalized()
			_set_global(sk, h, Basis(along, want, along.cross(want)) * Basis(hang, palm_was, hang.cross(palm_was)).inverse() * hand_was)
		poses.append(_read(sk, idx.hips))
	_put(sk, idx.hips, stand)
	_put_new_clip(folk, sk, idx, "WashFace", poses, WASH_S, true)
	return true


static func _read(sk: Skeleton3D, hips: int) -> Dictionary:
	var out: Dictionary = {}
	for b in sk.get_bone_count():
		out[b] = sk.get_bone_pose_rotation(b)
	out["hips"] = sk.get_bone_pose_position(hips)
	return out


## Adds a clip to a player that may be running: it is stopped first and takes up its clip again.
static func _put_new_clip(folk: Ep2TownFolk, sk: Skeleton3D, idx: Dictionary, called: String, poses: Array, length: float, loop: bool) -> void:
	var ap: AnimationPlayer = folk.anim_player()
	var now: String = folk.current_clip()
	ap.stop(true)
	Ep2TownFolk.put_clip(Ep2TownFolk.own_default_library(ap), called, _clip(sk, str(ap.get_node(ap.root_node).get_path_to(sk)), idx.hips, poses, length, loop))
	if loop and not folk.looping_clips.has(called):
		folk.looping_clips.append(called)
	folk._clip = ""
	folk.play_clip(now if now != "" else "Idle")


static func _put(sk: Skeleton3D, hips: int, pose: Dictionary) -> void:
	for b in sk.get_bone_count():
		sk.set_bone_pose_rotation(b, pose[b])
	sk.set_bone_pose_position(hips, pose["hips"])


## `u` = 0 seated .. 1 standing; `breath` -1..1; `shift` 0..1 leans him a little to one side.
static func _pose(sk: Skeleton3D, folk: Ep2TownFolk, idx: Dictionary, stand: Dictionary, u: float, breath: float, shift: float, hip_y: float) -> Dictionary:
	_put(sk, idx.hips, stand)
	var to_sk: Transform3D = Ep2SpatialFit.to_actor(sk, folk).affine_inverse()
	var unit: float = to_sk.basis.get_scale().x
	var up: Vector3 = (to_sk.basis * Vector3.UP).normalized()
	var fwd: Vector3 = (to_sk.basis * Vector3.BACK).normalized()
	var left: Vector3 = up.cross(fwd).normalized()
	var feet: Dictionary = {}
	for s in ["l", "r"]:
		var foot: Transform3D = sk.get_bone_global_pose(idx["foot_" + s])
		var from: Vector3 = to_sk.affine_inverse() * foot.origin                 # a foot he stands on too far back is drawn out from under the seat
		var out: float = 1.0 - smoothstep(0.0, 0.45, u)
		var by: float = (clampf(from.z, FOOT_AHEAD.x, FOOT_AHEAD.y) - from.z) * out
		foot.origin += to_sk.basis * Vector3(0.0, 0.025 * sin(PI * out) if absf(by) > 0.001 else 0.0, by)
		feet[s] = foot
	# --- the hips: the lean brings his weight over his feet, then they rise forward and up
	var thighs: Vector3 = (sk.get_bone_global_pose(idx.thigh_l).origin + sk.get_bone_global_pose(idx.thigh_r).origin) * 0.5
	var at: Vector3 = to_sk.affine_inverse() * thighs
	var rise: float = smoothstep(0.30, 1.0, u)
	var ahead: float = smoothstep(0.18, 0.86, u)
	var seated := Vector3(at.x, hip_y, -HIPS_BACK)
	var hip_at := Vector3(at.x, lerpf(seated.y, at.y, rise), lerpf(seated.z, at.z, ahead))
	var parent: int = sk.get_bone_parent(idx.hips)
	var moved: Vector3 = to_sk.basis * (hip_at - at)
	var pb: Basis = sk.get_bone_global_pose(parent).basis if parent >= 0 else Basis.IDENTITY
	sk.set_bone_pose_position(idx.hips, sk.get_bone_pose_position(idx.hips) + pb.inverse() * moved)
	# --- his back: a slight recline on the chair, forward over the feet, upright
	var bend: float = deg_to_rad(LEAN) * smoothstep(0.0, 0.34, u) * (1.0 - smoothstep(0.42, 0.98, u)) - deg_to_rad(RECLINE) * (1.0 - smoothstep(0.0, 0.26, u))
	var swell: float = deg_to_rad(1.3) * breath
	var side: Basis = Basis(fwd, deg_to_rad(3.0) * shift)
	_turn(sk, idx.hips, Basis(left, bend * 0.55))
	_turn(sk, idx.spine, side * Basis(left, bend * 0.3 - swell * 0.4))
	_turn(sk, idx.chest, Basis(left, bend * 0.15 - swell))
	_turn(sk, idx.neck, Basis(left, swell * 0.7) * side.inverse())
	_turn(sk, idx.neck, Basis(left, -bend * 0.35))
	_turn(sk, idx.head, Basis(left, -bend * 0.35))
	for s in ["l", "r"]:
		var out: Vector3 = left if s == "l" else -left
		Ep2ArmIK.solve_two_bone(sk, idx["thigh_" + s], idx["shin_" + s], idx["foot_" + s], (feet[s] as Transform3D).origin, (fwd + out * 0.12).normalized())
		_set_global(sk, idx["foot_" + s], (feet[s] as Transform3D).basis.orthonormalized())
	# --- his hands: folded in his lap, on his thighs to push himself up, then hanging
	var rest: float = 1.0 - smoothstep(0.34, 0.80, u)
	if rest > 0.0:
		var push: float = smoothstep(0.02, 0.24, u)
		var hips_at: Vector3 = (sk.get_bone_global_pose(idx.thigh_l).origin + sk.get_bone_global_pose(idx.thigh_r).origin) * 0.5
		for s in ["l", "r"]:
			var out: Vector3 = left if s == "l" else -left
			var a: int = idx["arm_" + s]
			var f: int = idx["fore_" + s]
			var h: int = idx["hand_" + s]
			var was: Array = [sk.get_bone_pose_rotation(a), sk.get_bone_pose_rotation(f), sk.get_bone_pose_rotation(h)]
			var hand_was: Basis = sk.get_bone_global_pose(h).basis.orthonormalized()
			var hang: Vector3 = (sk.get_bone_global_pose(h).origin - sk.get_bone_global_pose(f).origin).normalized()
			var palm: Vector3 = (-out - hang * hang.dot(-out)).normalized()        # hanging, his palms face his thighs
			var thigh: Vector3 = sk.get_bone_global_pose(idx["thigh_" + s]).origin
			var knee: Vector3 = sk.get_bone_global_pose(idx["shin_" + s]).origin
			var over: float = 0.0 if s == "l" else 1.0                             # the right hand lies on the left
			var lap: Vector3 = hips_at + (out * (LAP.x + 0.035) + up * (LAP.y + 0.035 * over + 0.004 * breath) + fwd * (LAP.z + 0.015 * over)) * unit
			var on: Vector3 = lap.lerp(thigh.lerp(knee, 0.62) + (up * HAND_OVER_THIGH + out * 0.015) * unit, push)
			Ep2ArmIK.solve_two_bone(sk, a, f, h, on, (out * lerpf(0.7, 0.9, push) - fwd * 0.8 - up * 0.5).normalized())
			var along: Vector3 = (-out * 0.95 + fwd * 0.30 - up * 0.10).normalized().slerp(((knee - thigh).normalized() - out * 0.10).normalized(), push)
			var down: Vector3 = (-up - along * along.dot(-up)).normalized()
			_set_global(sk, h, Basis(along, down, along.cross(down)) * Basis(hang, palm, hang.cross(palm)).inverse() * hand_was)
			for i in 3:
				var b: int = [a, f, h][i]
				sk.set_bone_pose_rotation(b, (was[i] as Quaternion).slerp(sk.get_bone_pose_rotation(b), rest))
	var out_pose: Dictionary = {}
	for b in sk.get_bone_count():
		out_pose[b] = sk.get_bone_pose_rotation(b)
	out_pose["hips"] = sk.get_bone_pose_position(idx.hips)
	return out_pose

const HAND_OVER_THIGH := 0.115                   # m: his wrist over the thigh bone (coat, thigh and half a glove)


static func _clip(sk: Skeleton3D, path: String, hips: int, poses: Array, length: float, loop: bool) -> Animation:
	var anim := Animation.new()
	anim.length = length if loop else length + HOLD_S
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for b in sk.get_bone_count():
		var t: int = anim.add_track(Animation.TYPE_ROTATION_3D)
		anim.track_set_path(t, NodePath("%s:%s" % [path, sk.get_bone_name(b)]))
		for k in poses.size():
			anim.rotation_track_insert_key(t, length * float(k) / float(poses.size() - 1), poses[k][b])
	var p: int = anim.add_track(Animation.TYPE_POSITION_3D)
	anim.track_set_path(p, NodePath("%s:%s" % [path, sk.get_bone_name(hips)]))
	for k in poses.size():
		anim.position_track_insert_key(p, length * float(k) / float(poses.size() - 1), poses[k]["hips"])
	return anim


static func _turn(sk: Skeleton3D, b: int, by: Basis) -> void:
	_set_global(sk, b, by * sk.get_bone_global_pose(b).basis.orthonormalized())


static func _set_global(sk: Skeleton3D, b: int, now: Basis) -> void:
	var p: int = sk.get_bone_parent(b)
	var pb: Basis = sk.get_bone_global_pose(p).basis.orthonormalized() if p >= 0 else Basis.IDENTITY
	sk.set_bone_pose_rotation(b, (pb.inverse() * now).get_rotation_quaternion())
