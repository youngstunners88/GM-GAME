class_name Ep2SharpsCase
extends Node3D
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const Stage := Ep2ArmoryIntro.Stage
## Rich opens the lit case, takes the Sharps out and locks it back. ONE authored take owns the whole performance (CaseOut, CaseBack:
## tools/ep2_blender/author_rich_case.py, built into rich_case.res): his body, the lid and the rifle are samples of the same frame, so nothing
## runs on a clock of its own. No reach solver, lean spring or head keep-out runs while a take plays; change the motion in the take.
const TAKES := "res://src/episode2/extras/people/clips/rich_case.res"
## Building-local frame of the Armory (tools/ep2_blender/build_armory2.py): a low flat case, 0.5 x 0.195 x 1.7 m centred on (2.6, -5.2).
const FELT_Y := 0.925
const CASE_CENTRE := Vector3(2.6, 0.0, -5.2)
const CASE_TOP := 1.10                   # the glass top (kept in step with build_armory2.py CASE_TOP)
const LID_NEAR_X := 2.35
const LID_OPEN := 1.2
const PULL := Vector3(2.36, CASE_TOP + 0.005, -5.45)
const REACH_SPOT := Vector3(2.12, 0.0, -5.20)     # the take is authored from exactly here, square to the case
const SETDOWN_LEAN := 0.2
## The takes' beats (seconds into SHARPS_REACH / SHARPS_BACK): his left hand has the pull, the lid stops, the rifle leaves / meets the felt.
const OUT := {"to_pull": 0.82, "lid": 1.66, "lift": 2.36}
const BACK := {"down": 2.36, "to_pull": 3.34, "lid": 4.12}
const SEAT_S := 0.06                     # the rifle passes between the felt and his drawn hand over this (they agree to a few mm)
const HANDOVER_S := 0.1
const CLOCK_SLACK_S := 0.12             # the clip starts a frame or two behind the stage; only a real gap (stepped without frames) is seeked
const SUPPORT_OFF_S := 0.22             # the talk's support-hand grip lets the take have the left arm over this

var rifle: Node3D = null                 # the rifle while it is not in his hand (in the case, or moving)
var lid: Node3D = null
var lid_angle: float = 0.0
var _xf: Transform3D = Transform3D.IDENTITY      # building -> world
var _hinge: Vector3 = Vector3(2.85, CASE_TOP, -5.2)
var _rest: Transform3D = Transform3D.IDENTITY    # the rifle's grip frame in the case (world)
var _rich: Ep2TownFolk = null
var _ik: Dictionary = {}                 # "Right"/"Left" -> Ep2ArmIK
enum { SEAT_NONE, SEAT_SLIDE, SEAT_HAND }     # SLIDE: carried in his drawn hand by `_seat_w`, the rest by the plan
var _seat: int = SEAT_NONE
var _seat_w: float = 0.0
var _planned: Transform3D = Transform3D.IDENTITY
var _in_hand: Transform3D = Transform3D.IDENTITY   # the rifle in his right hand at this frame of the take
var _takes: AnimationLibrary = null
var _playing: String = ""                # the take now on his body
var _sk: Skeleton3D = null
var _drawn_hand: Vector3 = Vector3.INF   # his right wrist on the last drawn pose
var _drawn_hand_xf: Transform3D = Transform3D.IDENTITY   # ... and its whole frame
var _drawn_hand_ok: bool = false
var _ticks_since_drawn: int = 99
var _hand: int = -1

## Lay the rifle in the case and find the lid; `kit_rifle` (the building's procedural rifle) is hidden. False when the streamed rifle is
## missing (or his takes are): the room then keeps the kit rifle.
func setup(building: Transform3D, rich: Ep2TownFolk, lid_node: Node3D, kit_rifle: Node3D) -> bool:
	_xf = building
	_rich = rich
	rifle = POSE.make_rifle()
	_takes = load(TAKES) as AnimationLibrary if ResourceLoader.exists(TAKES) else null
	if rifle == null or _takes == null:
		if rifle != null: rifle.free()
		rifle = null
		return false
	add_child(rifle)
	if kit_rifle != null:
		kit_rifle.visible = false
	lid = lid_node
	if lid != null:
		var hinge: Node3D = lid.find_child("Hinge_case", true, false) as Node3D
		if hinge != null:
			_hinge = hinge.position
	# it lies on its side, scope away from him, muzzle to the BACK wall: the way he will hold it, so it never has to be turned end for end
	_rest = _xf * _unflat(_takes.get_meta("rest"), 0)
	rifle.global_transform = _rest
	if rich != null:
		_install_ik(rich)
	return true

## Where the rifle's grip lies in the case (world): the grip he reaches for.
func rest_point() -> Vector3:
	return _rest.origin

## Straight ahead of him as he stands at the case (world): facing this he is square to it, as the takes are authored.
func face_point() -> Vector3:
	return _xf * (REACH_SPOT + Vector3(1.0, 0.0, 0.0))

func _install_ik(rich: Ep2TownFolk) -> void:
	var ap: AnimationPlayer = rich.anim_player()
	if ap != null:
		ap.deterministic = true
		_give_takes_hands(ap)
		var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
		for walk in ["GroundedWalk", "GroundedCarry"]:
			if lib.has_animation(walk): _soften_hips(lib.get_animation(walk))
		for take in _takes.get_animation_list():
			if not lib.has_animation(take): lib.add_animation(take, _takes.get_animation(take))
	var found: Array = rich.model.find_children("*", "Skeleton3D", true, false) if rich.model != null else []
	if found.is_empty():
		return
	var sk: Skeleton3D = found[0]
	for side in ["Right", "Left"]:
		var ik := Ep2ArmIK.new()
		ik.name = "CaseReach" + side
		ik.side = side
		var names := PackedStringArray()
		for part in [side + "Arm", side + "ForeArm", side + "Hand", "Hips"]:
			var b: int = SOLVE._find(sk, part)
			if b < 0:
				ik.free()
				return
			names.append(sk.get_bone_name(b))
		ik.bone_names = names
		ik.influence = 0.0
		ik.reach_weight = 0.0
		ik.coherent = true
		sk.add_child(ik)
		_ik[side] = ik
	_sk = sk
	Ep2PoseInertia.install(sk, (sk.global_basis.inverse() * rich.global_basis.z).normalized())
	rich.max_turn_deg_s = 200.0                     # and his body never whips round (the folk's walking pivot is ~1000 deg/s)
	_hand = sk.find_bone((_ik["Right"] as Ep2ArmIK).bone_names[2])
	if not sk.skeleton_updated.is_connected(_on_drawn):
		sk.skeleton_updated.connect(_on_drawn)

## The final drawn pose: the free rifle goes where his right hand has it.
func _on_drawn() -> void:
	if _sk == null or _hand < 0:
		return
	var hand: Transform3D = _sk.global_transform * _sk.get_bone_global_pose(_hand)
	_drawn_hand = hand.origin
	_drawn_hand_xf = hand
	_drawn_hand_ok = true
	_ticks_since_drawn = 0
	if _seat == SEAT_NONE or rifle == null or not rifle.visible:
		return
	_apply_seat(hand)

func _apply_seat(hand: Transform3D) -> void:
	var held := Transform3D(hand.basis.orthonormalized(), hand.origin) * _in_hand
	rifle.global_transform = _planned.interpolate_with(held, _seat_w) if _seat_w < 0.999 else held

## The rifle is his now (the intro's sharps_lifted): onto the hand bone, out of the world.
func give_to_hand() -> Node3D:
	if _rich == null:
		return null
	var held: Node3D = POSE.attach_rifle(_rich)
	if held != null and _drawn_hand_ok and _ticks_since_drawn <= 2 and held.get_parent() is BoneAttachment3D:
		(held.get_parent() as BoneAttachment3D).global_transform = _drawn_hand_xf
		held.visible = true
	if held != null and rifle != null:
		var sks: Array = _rich.model.find_children("*", "Skeleton3D", true, false)
		if sks.is_empty():
			rifle.visible = false
		else:
			(sks[0] as Skeleton3D).skeleton_updated.connect(func() -> void:
				if is_instance_valid(rifle) and _rich.held_prop("Sharps") != null: rifle.visible = false, CONNECT_ONE_SHOT)
	return held

## He lets go (the intro's sharps_lifted(false)): the case's rifle takes over exactly where his hand has it, and the take carries it home.
func take_from_hand() -> void:
	var at: Transform3D = _rest
	if _rich != null:
		var held: Node3D = _rich.held_prop("Sharps")
		var att: BoneAttachment3D = held.get_parent() as BoneAttachment3D if held != null else null
		if att != null and _sk != null and _sk.find_bone(att.bone_name) >= 0:
			at = _sk.global_transform * _sk.get_bone_global_pose(_sk.find_bone(att.bone_name)) * held.transform
		elif held != null:
			at = held.global_transform
		_rich.drop_prop("Sharps")
	if rifle != null:
		rifle.visible = true
		rifle.global_transform = at.orthonormalized()

## Everything home at once: rifle on the felt, lid shut, arms his own (the beat was cancelled, or a room is being left).
func settle() -> void:
	if rifle != null:
		rifle.visible = true
		rifle.global_transform = _rest
	_set_lid(0.0)
	for ik in _ik.values():
		(ik as Ep2ArmIK).influence = 0.0
		(ik as Ep2ArmIK).reach_weight = 0.0
		(ik as Ep2ArmIK).hand_weight = 0.0
		(ik as Ep2ArmIK).reaching = false
	_playing = ""

## Pose everything for `stage` at `t` seconds into it (called after the intro has stepped).
func update(stage: int, t: float) -> void:
	if rifle == null:
		return
	# the rifle is in his hand: the case's copy is gone (give_to_hand hides it on the held one's first drawn pass; this also covers a room
	# stepped without skeleton passes)
	if rifle.visible and _rich != null and _rich.held_prop("Sharps") != null:
		rifle.visible = false
	_seat = SEAT_NONE
	_update_stage(stage, t)
	if _seat != SEAT_NONE and rifle.visible and _drawn_hand_ok and _ticks_since_drawn <= 2:
		_apply_seat(_drawn_hand_xf)
	_ticks_since_drawn += 1

func _update_stage(stage: int, t: float) -> void:
	_follow_held(false)
	var in_take: bool = stage == Stage.SHARPS_REACH or stage == Stage.SHARPS_BACK
	if not in_take:
		_playing = ""
	var inertia: Ep2PoseInertia = _sk.get_node_or_null("PoseInertia") as Ep2PoseInertia if _sk != null else null
	if inertia != null:
		inertia.authored = in_take and t > HANDOVER_S      # it still eases the change INTO the take
	match stage:
		Stage.SHARPS_SETDOWN:
			_setdown(t)
		Stage.SHARPS_REACH:
			_out(t)
		Stage.SHARPS_TALK:
			_set_lid(LID_OPEN)
			_arms(0.0, Vector3.ZERO, 1.0, _held_fore_end())          # H10: his support hand on the rifle he holds, through every gesture
			_follow_held(true)
		Stage.SHARPS_BACK:
			_back(t)
		_:
			# out of the beat (it ended, or was cancelled mid-way): whatever is not in his hand goes home
			if rifle.visible and (lid_angle != 0.0 or not rifle.global_transform.is_equal_approx(_rest)):
				settle()
			_arms(0.0, Vector3.ZERO, 0.0, Vector3.ZERO)

func _setdown(t: float) -> void:
	if _rich == null:
		return
	var fwd: Vector3 = Vector3(_rich.global_transform.basis.z.x, 0.0, _rich.global_transform.basis.z.z).normalized()
	var side: Vector3 = Vector3(fwd.z, 0.0, -fwd.x)
	var base: Vector3 = _rich.global_position + fwd * 0.30
	var surface: float = (_xf * Vector3(0.0, FELT_Y, 0.0)).y + 0.05
	var right_at: Vector3 = Vector3(base.x, surface, base.z) + side * 0.16
	var left_at: Vector3 = Vector3(base.x, surface, base.z) - side * 0.16
	var rel: float = Ep2ArmoryIntro.SETDOWN_RELEASE_AT
	var w: float
	if t < rel:
		w = _ease(t / rel)
	else:
		w = 1.0 - _ease((t - rel) / maxf(Ep2ArmoryIntro.SETDOWN_S - 0.25 - rel, 0.01))
		_release_held(right_at)
	_arms(w, right_at, w, left_at)
	# the takes start from exactly REACH_SPOT: he walked to within a few cm of it, the turn to the case takes up the rest
	if t >= Ep2ArmoryIntro.SETDOWN_TURN_AT:
		_stand_on_spot(_ease((t - Ep2ArmoryIntro.SETDOWN_TURN_AT) / (Ep2ArmoryIntro.SETDOWN_S - Ep2ArmoryIntro.SETDOWN_TURN_AT)))

func _stand_on_spot(k: float) -> void:
	if _rich == null:
		return
	var spot: Vector3 = _xf * REACH_SPOT
	_rich.position.x = lerpf(_rich.position.x, spot.x, k)
	_rich.position.z = lerpf(_rich.position.z, spot.z, k)

func _out(t: float) -> void:
	var stage_t: float = t
	t = _play_take("CaseOut", t)
	# once the rifle is his, the support hand eases onto it for the talk that follows
	var hold: float = _ease((stage_t - Ep2ArmoryIntro.IN_HAND_AT) / maxf(Ep2ArmoryIntro.REACH_S - Ep2ArmoryIntro.IN_HAND_AT - 0.05, 0.01))
	_arms(0.0, Vector3.ZERO, hold, _held_fore_end() if hold > 0.0 else Vector3.ZERO)
	if t < OUT["lift"]:
		rifle.global_transform = _rest
	elif stage_t < Ep2ArmoryIntro.IN_HAND_AT:
		_carry("CaseOut", t, (t - OUT["lift"]) / SEAT_S)
	else:
		_follow_held(true)

func _back(t: float) -> void:
	var stage_t: float = t
	t = _play_take("CaseBack", t)
	# he was talking with it in both hands: the support hand stays on while the take fades in
	var keep: float = 1.0 - _ease(t / SUPPORT_OFF_S)
	_arms(0.0, Vector3.ZERO, keep, _held_fore_end() if keep > 0.0 else Vector3.ZERO)
	_follow_held(keep > 0.0)
	if stage_t < Ep2ArmoryIntro.OUT_OF_HAND_AT:
		return
	if t < BACK["down"]:
		_carry("CaseBack", t, (BACK["down"] - t) / SEAT_S)
	else:
		rifle.global_transform = _rest

## The free rifle at second `t` of `take`: in his drawn hand as the take has it there.
func _carry(take: String, t: float, w: float) -> void:
	rifle.visible = true
	_planned = _body() * _sample_xf(take, "gun", t)
	_in_hand = _sample_xf(take, "gun_in_hand", t)
	_seat = SEAT_SLIDE
	_seat_w = clampf(w, 0.0, 1.0)
	rifle.global_transform = _planned

## `take` on his body at second `t`, and the lid where the same frame has it. The player runs the take itself (the change into it is eased by Ep2PoseInertia); it is
## only put right when the stage clock and the engine clock have parted. Returns the second of the take he is at.
func _play_take(take: String, t: float) -> float:
	if _rich == null:
		_set_lid(_sample(take, "lid", t))
		return t
	_stand_on_spot(1.0)
	var ap: AnimationPlayer = _rich.anim_player()
	if ap == null:
		_set_lid(_sample(take, "lid", t))
		return t
	if _playing != take:
		_playing = take
		var inertia: Ep2PoseInertia = _sk.get_node_or_null("PoseInertia") as Ep2PoseInertia if _sk != null else null
		if inertia != null:
			inertia.wake()
		var keep: float = _rich.clip_blend
		var keep_default: float = ap.playback_default_blend_time
		_rich.clip_blend = 0.0                    # a clean cut, eased by Ep2PoseInertia: any engine crossfade here (even 1 ms) draws one frame
		ap.playback_default_blend_time = 0.0      # ~100 deg off, which the inertia then carries (measured)
		_rich.hold_clip(take)
		_rich.play_clip(take)
		ap.playback_default_blend_time = keep_default
		_rich.clip_blend = keep
	# ONE clock: the lid and the rifle read the clip that is on his body (a nudge to the stage's clock is a jump in every joint: 13 cm, measured)
	if str(ap.current_animation) == take:
		if absf(ap.current_animation_position - minf(t, ap.current_animation_length)) > CLOCK_SLACK_S:
			ap.seek(minf(t, ap.current_animation_length), true)
		t = ap.current_animation_position
	_set_lid(_sample(take, "lid", t))
	return t

func _sample(take: String, what: String, t: float) -> float:
	var an: Animation = _takes.get_animation(take)
	var v: PackedFloat32Array = an.get_meta(what)
	var f: float = clampf(t * float(an.get_meta("fps")), 0.0, v.size() - 1.0)
	return lerpf(v[int(f)], v[mini(int(f) + 1, v.size() - 1)], f - floorf(f))

func _sample_xf(take: String, what: String, t: float) -> Transform3D:
	var an: Animation = _takes.get_animation(take)
	var v: PackedFloat32Array = an.get_meta(what)
	var last: int = v.size() / 12 - 1
	var f: float = clampf(t * float(an.get_meta("fps")), 0.0, last)
	return _unflat(v, int(f)).interpolate_with(_unflat(v, mini(int(f) + 1, last)), f - floorf(f))

static func _unflat(v: PackedFloat32Array, i: int) -> Transform3D:
	var o: int = i * 12
	return Transform3D(Basis(Vector3(v[o], v[o + 1], v[o + 2]), Vector3(v[o + 3], v[o + 4], v[o + 5]), Vector3(v[o + 6], v[o + 7], v[o + 8])).orthonormalized(),
		Vector3(v[o + 9], v[o + 10], v[o + 11]))

## Rich's body as a rigid frame (his position, his turn).
func _body() -> Transform3D:
	return Transform3D(_rich.global_basis.orthonormalized(), _rich.global_position) if _rich != null else _xf

## Set everything in his hands except the rifle on the counter (kept where it lands: it is the shop's stock, not a prop of this beat).
func _release_held(at: Vector3) -> void:
	if _rich == null or _rich.model == null:
		return
	for a in _rich.model.find_children("Hold_*", "BoneAttachment3D", true, false):
		if str(a.name) == "Hold_Sharps" or a.get_child_count() == 0:
			continue
		var prop: Node3D = a.get_child(0) as Node3D
		a.remove_child(prop)
		a.get_parent().remove_child(a)
		a.queue_free()
		add_child(prop)
		prop.scale = Vector3.ONE
		prop.global_position = at
		prop.global_rotation = Vector3.ZERO
		prop.set_meta("set_down", true)


func _follow_held(on: bool) -> void:
	var ik: Ep2ArmIK = _ik.get("Left")
	if ik == null:
		return
	var right: Ep2ArmIK = _ik.get("Right")
	var held: Node3D = _rich.held_prop("Sharps") if on and _rich != null else null
	var bone: String = ""
	if held != null and held.get_parent() is BoneAttachment3D:
		bone = (held.get_parent() as BoneAttachment3D).bone_name
	elif held != null and right != null and right.bone_names.size() == 4:
		bone = right.bone_names[2]
	if bone == "":
		ik.follow_bone = ""
		return
	ik.follow_bone = bone
	ik.follow_local = held.transform * POSE.wrist_on_rifle("Left")

## H10: where his left wrist goes on the rifle in his right hand (the drawn hand bone's copy) (ZERO when he holds none).
func _held_fore_end() -> Vector3:
	var held: Node3D = _rich.held_prop("Sharps") if _rich != null else null
	if held != null and held.is_inside_tree():
		return held.global_transform * POSE.wrist_on_rifle("Left")
	return Vector3.ZERO

## Where the wrist of the hand on the lid's pull is, with the lid at `angle` (world; the take's own offset): tools measure the contact.
func _pull_wrist(angle: float) -> Vector3:
	var pull: Vector3 = _hinge + Basis(Vector3(0, 0, 1), -angle) * (PULL - _hinge)
	var a: float = deg_to_rad(-10.0 + 56.0 * angle / LID_OPEN)
	return _xf * (pull - Vector3(cos(a), sin(a), 0.0) * 0.092 - Vector3(sin(a), -cos(a), 0.0) * 0.018)

func _set_lid(angle: float) -> void:
	lid_angle = angle
	if lid == null:
		return
	lid.transform = _xf * Transform3D(Basis(Vector3(0, 0, 1), -angle), _hinge) * Transform3D(Basis.IDENTITY, -_hinge)

func _arms(right: float, right_at: Vector3, left: float, left_at: Vector3) -> void:
	for side in _ik:
		var ik: Ep2ArmIK = _ik[side]
		var w: float = right if side == "Right" else left
		ik.reach_weight = clampf(w, 0.0, 1.0)
		ik.reaching = w > 0.001
		ik.target_world = right_at if side == "Right" else left_at
		if side == "Right":
			if ik.reaching:
				ik.lean_toward = right_at                          # kept while a lean straightens after the reach (never toward ZERO)
			ik.spine_lean = 0.0
			ik.lean_max = SETDOWN_LEAN * ik.reach_weight
		ik.influence = 1.0 if ik.reaching or ik.lean_used > 0.001 else 0.0

static func _ease(x: float) -> float:
	var c: float = clampf(x, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)

## The grounded walk drops his hips up to 1.6 cm in a frame at a footfall; it plays on under the arrival's fade and bobbed him where he stood.
static func _soften_hips(an: Animation) -> void:
	for t in an.get_track_count():
		if an.track_get_type(t) != Animation.TYPE_POSITION_3D or an.track_get_key_count(t) < 8: continue
		var n: int = int(round(an.length * 30.0))
		var raw: PackedVector3Array = []
		for f in n: raw.append(an.position_track_interpolate(t, f / 30.0))
		for k in range(an.track_get_key_count(t) - 1, -1, -1): an.track_remove_key(t, k)
		for f in n + 1:
			var p := Vector3.ZERO
			for d in range(-3, 4): p += raw[posmod(f + d, n)] * (4 - absi(d)) / 16.0
			an.position_track_insert_key(t, minf(f / 30.0, an.length), p)

func _give_takes_hands(ap: AnimationPlayer) -> void:
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
	var hand_paths: Array = []
	var source: Dictionary = {}                  # clip -> {path: Quaternion}
	for src in ["Idle"]:
		if not lib.has_animation(src): continue
		var a: Animation = lib.get_animation(src)
		source[src] = {}
		for ti in a.get_track_count():
			var tp: String = str(a.track_get_path(ti))
			if a.track_get_type(ti) != Animation.TYPE_ROTATION_3D: continue
			var bone: String = tp.get_slice(":", tp.get_slice_count(":") - 1).to_lower()
			if not (bone.ends_with("lefthand") or bone.ends_with("righthand")): continue
			source[src][tp] = a.rotation_track_interpolate(ti, 0.0)
			if not tp in hand_paths: hand_paths.append(tp)
	if hand_paths.is_empty():
		return
	var handed: Dictionary = {}
	for clip in lib.get_animation_list():
		var anim: Animation = lib.get_animation(clip)
		var add: Array = []
		for tp in hand_paths:
			if anim.find_track(NodePath(tp), Animation.TYPE_ROTATION_3D) < 0: add.append(tp)
		if add.is_empty(): continue
		var from: Dictionary = source.get("Idle", {})
		if from.is_empty(): continue
		var own: Animation = anim.duplicate(true)
		for tp in add:
			if not from.has(tp): continue
			var t: int = own.add_track(Animation.TYPE_ROTATION_3D)
			own.track_set_path(t, NodePath(tp))
			own.rotation_track_insert_key(t, 0.0, from[tp])
			own.rotation_track_insert_key(t, own.length, from[tp])
		handed[clip] = own
	Ep2TownFolk.put_clips(lib, handed)
