class_name Ep2SharpsCase
extends Node3D
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const Stage := Ep2ArmoryIntro.Stage
## Building-local frame of the Armory (tools/ep2_blender/build_armory2.py): the case is a LOW FLAT display case, 0.5 x 0.195 x 1.7 m centred on
## (2.6, -5.2), felt top y 0.92, glass top CASE_TOP.
const FELT_Y := 0.925
const CASE_CENTRE := Vector3(2.6, 0.0, -5.2)
const CASE_TOP := 1.10                   # the glass top (kept in step with build_armory2.py CASE_TOP)
const NEAR_PANE := 2.362                 # x of the inner face of the case's glass on Rich's side
const REST_ROLL := -PI / 2.0             # about its length (+z, muzzle): its top (+y) to the far side (+x), its right side (-x) up
const NEAR_GAP := 0.015                  # m between the rifle and the near pane
const LIFT := 0.22                       # how far the rifle rises before it turns to his chest: its lowest point clears the case top by 2 cm
const LID_OPEN := 1.45                    # radians the lid stands open (about 57 degrees): the pull must stay in his hand all the way up - at
const PULL := Vector3(2.36, CASE_TOP + 0.005, -5.45) # the brass pull on Rich's edge of the lid (closed); kept in step with build_armory2.py
const REACH_SPOT := Vector3(2.20, 0.0, -5.40)
const LEAN_MAX := 0.75
## Seconds in SHARPS_REACH (out) and SHARPS_BACK (back). Ep2ArmoryIntro owns the stage lengths and the moments the rifle changes hands.
const OUT := {"to_pull": 0.7, "lid": 1.15, "to_grip": 1.6, "lift": 2.1, "to_chest": 3.2}
const BACK := {"to_case": 1.95, "down": 2.55, "to_pull": 3.15, "lid": 3.75, "let_go": 4.73}
const BODY_OUT := "SharpsOut"

var rifle: Node3D = null                 # the rifle while it is not in his hand (in the case, or moving)
var lid: Node3D = null
var lid_angle: float = 0.0
var _xf: Transform3D = Transform3D.IDENTITY      # building -> world
var _hinge: Vector3 = Vector3(2.85, CASE_TOP, -5.2)
var _rest: Transform3D = Transform3D.IDENTITY    # the rifle's grip frame in the case (world)
var _rich: Ep2TownFolk = null
var _stage_t: float = -1.0               # the lift's / put-back's stage second this frame (-1: neither) - the lid's look-ahead
var _stage_back: bool = false
var _ik: Dictionary = {}                 # "Right"/"Left" -> Ep2ArmIK
var _from_hand: Transform3D = Transform3D.IDENTITY   # where the rifle was when he let go of it (the put-back starts there)
var _played: String = ""
## The lift take's position per second of the lift as it actually played (the folk keeps a standing man's clips at speed 1, so the take ran
## 1:1 and not at its length / REACH_S): the put-back scrubs it at the same rate, so each put-back moment shows the lift's matching pose.
var _take_rate: float = 1.0
enum { SEAT_NONE, SEAT_SLIDE, SEAT_HAND }
var _seat: int = SEAT_NONE
var _seat_w: float = 0.0
var _seat_u: float = 0.0                 # SEAT_HAND: 0 = the offset it had at the chest, 1 = the held clip's offset
var _seat_from: Transform3D = Transform3D.IDENTITY   # SEAT_HAND: the rifle in the hand's frame when the hand-over began
var _seat_started: bool = false
var _planned: Transform3D = Transform3D.IDENTITY
var _drawn_fix: Transform3D = Transform3D.IDENTITY   # last drawn rifle * plan^-1: the left hand's fore-end target follows the drawn rifle
var _sk: Skeleton3D = null
var _drawn_hand: Vector3 = Vector3.INF   # his right wrist on the last drawn pose
var _drawn_hand_xf: Transform3D = Transform3D.IDENTITY   # ... and its whole frame
var _drawn_hand_ok: bool = false
var _ticks_since_drawn: int = 99         # update() ticks since the last drawn pass (a stale hand is never used: a room stepped without passes)
var _let_go_at: Vector3 = Vector3.INF    # after the hand-over: where the wrist was when the rifle went onto the bone
var _hand: int = -1


func setup(building: Transform3D, rich: Ep2TownFolk, lid_node: Node3D, kit_rifle: Node3D) -> bool:
	_xf = building
	_rich = rich
	rifle = POSE.make_rifle()
	if rifle == null:
		return false
	add_child(rifle)
	if kit_rifle != null:
		kit_rifle.visible = false
	lid = lid_node
	if lid != null:
		var hinge: Node3D = lid.find_child("Hinge_case", true, false) as Node3D
		if hinge != null:
			_hinge = hinge.position
	# it lies ON ITS SIDE (REST_ROLL) along the case, muzzle to the shop front, just inside the near pane: its grip in his reach as he bends
	# over (Ep2ArmIK.lean_max), the low lid closed over it
	var roll := Basis(Vector3(0, 0, 1), REST_ROLL)
	var bb: AABB = Transform3D(roll, Vector3.ZERO) * Ep2ArmoryShop._bounds(rifle)
	var grip := Vector3(NEAR_PANE + NEAR_GAP - bb.position.x, FELT_Y - bb.position.y, CASE_CENTRE.z - bb.get_center().z)
	_rest = _xf * Transform3D(roll, grip)
	_butt = Vector3(0.0, 0.0, Ep2ArmoryShop._bounds(rifle).position.z)
	rifle.global_transform = _rest
	if rich != null:
		_install_ik(rich)
	return true


## Where the rifle's grip lies in the case (world): the intro has Rich look at it while he works there.
func rest_point() -> Vector3:
	return _rest.origin


func _install_ik(rich: Ep2TownFolk) -> void:
	var ap: AnimationPlayer = rich.anim_player()
	if ap != null:
		ap.deterministic = true
		_give_takes_hands(ap)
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
		var head: int = SOLVE._find(sk, "Head")
		if head >= 0:
			ik.head_bone = sk.get_bone_name(head)
			ik.keep_out_points = PackedVector3Array(HAT_HULL)
		ik.influence = 0.0
		ik.reach_weight = 0.0
		ik.coherent = true                       # F4: no twist flips (see Ep2ArmIK.coherent)
		sk.add_child(ik)
		_ik[side] = ik
	_sk = sk
	Ep2PoseInertia.install(sk, (sk.global_basis.inverse() * rich.global_basis.z).normalized())
	rich.max_turn_deg_s = 200.0                     # and his body never whips round (the folk's walking pivot is ~1000 deg/s)
	_hand = sk.find_bone((_ik["Right"] as Ep2ArmIK).bone_names[2])
	if not sk.skeleton_updated.is_connected(_on_drawn):
		sk.skeleton_updated.connect(_on_drawn)


## The final drawn pose (after both arm solves): seat the free rifle on the right hand as `_seat` says (see `_seat`).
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
	var at: Transform3D = _planned
	if _seat == SEAT_SLIDE:
		at = _planned.translated(( hand.origin - _planned * POSE.wrist_on_rifle("Right")) * _seat_w)
	else:
		if not _seat_started:
			_seat_started = true
			_seat_from = hand.affine_inverse() * _drawn_fix * _planned
		var held: Transform3D = _rich.get_meta("sharps_hand_transform") if _rich != null and _rich.has_meta("sharps_hand_transform") else _seat_from
		# F4: its WORLD turn goes from the planned carry's to the held one's (blending the offset in the hand's frame added the hand's own
		# turn to the blend's: 37 deg in a frame, measured), and its grip stays in the drawn hand; at u = 1 it is exactly the held rifle
		var end: Transform3D = hand * held
		var b: Basis = _planned.basis.orthonormalized().slerp(end.basis.orthonormalized(), _seat_u)
		var sc: Vector3 = end.basis.get_scale()
		b = b * Basis.from_scale(sc) if absf(sc.x - 1.0) > 1e-4 else b
		var grip_end: Vector3 = end * POSE.wrist_on_rifle("Right")
		var tmp := Transform3D(b, Vector3.ZERO)
		at = Transform3D(b, grip_end - tmp * POSE.wrist_on_rifle("Right"))
	rifle.global_transform = at
	_drawn_fix = at * _planned.affine_inverse()


## The rifle is his now (the intro's sharps_lifted): onto the hand bone, out of the world.
func give_to_hand() -> Node3D:
	if _rich == null:
		return null
	var held: Node3D = POSE.attach_rifle(_rich)
	if held != null and _drawn_hand_ok and _ticks_since_drawn <= 2 and held.get_parent() is BoneAttachment3D:
		(held.get_parent() as BoneAttachment3D).global_transform = _drawn_hand_xf
		held.visible = true
	if held != null and rifle != null:
		# F4: the case's rifle goes on the same skeleton pass the held one appears on (Ep2TownFolk.attach_prop), never a frame of two or none
		var sks: Array = _rich.model.find_children("*", "Skeleton3D", true, false)
		if sks.is_empty():
			rifle.visible = false
		else:
			(sks[0] as Skeleton3D).skeleton_updated.connect(func() -> void:
				if is_instance_valid(rifle) and _rich.held_prop("Sharps") != null: rifle.visible = false, CONNECT_ONE_SHOT)
	return held


## He lets go (the intro's sharps_lifted(false)): the rifle stays exactly where his hand had it, then this node moves it home.
func take_from_hand() -> void:
	if _rich != null:
		var held: Node3D = _rich.held_prop("Sharps")
		_from_hand = held.global_transform if held != null else _chest()
		var att: BoneAttachment3D = held.get_parent() as BoneAttachment3D if held != null else null
		if att != null and _sk != null and _sk.find_bone(att.bone_name) >= 0:
			_from_hand = _sk.global_transform * _sk.get_bone_global_pose(_sk.find_bone(att.bone_name)) * held.transform
		_rich.drop_prop("Sharps")
	else:
		_from_hand = _rest
	if rifle != null:
		rifle.visible = true
		rifle.global_transform = _from_hand


## Everything home at once: rifle on the felt, lid shut, arms his own (the beat was cancelled, or a room is being left).
func settle() -> void:
	_carry_from_set = false
	_back_from_set = false
	if rifle != null:
		rifle.visible = true
		rifle.global_transform = _rest
	_set_lid(0.0)
	for ik in _ik.values():
		(ik as Ep2ArmIK).influence = 0.0
		(ik as Ep2ArmIK).reach_weight = 0.0
		(ik as Ep2ArmIK).hand_weight = 0.0
		(ik as Ep2ArmIK).reaching = false
	_played = ""


## Pose everything for `stage` at `t` seconds into it (called after the intro has stepped).
func update(stage: int, t: float) -> void:
	if rifle == null:
		return
	# the rifle is in his hand: the case's copy is gone (give_to_hand hides it on the held one's first drawn pass; this also covers a room
	# stepped without skeleton passes)
	if rifle.visible and _rich != null and _rich.held_prop("Sharps") != null:
		rifle.visible = false
	var was_hand: bool = _seat == SEAT_HAND
	_seat = SEAT_NONE
	_update_stage(stage, t)
	if _seat != SEAT_HAND or not was_hand:
		_seat_started = false              # a new hand-over reads the rifle's place in the hand afresh
	if _seat == SEAT_NONE:
		_drawn_fix = Transform3D.IDENTITY
	elif rifle.visible and _drawn_hand_ok and _ticks_since_drawn <= 2:
		_apply_seat(_drawn_hand_xf)          # never leave the bare plan on screen (see _apply_seat); two ticks: a 30 fps frame runs two
	_ticks_since_drawn += 1


func _update_stage(stage: int, t: float) -> void:
	_stage_t = -1.0
	_follow_held(false)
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
	var base: Vector3 = _rich.global_position + fwd * 0.42
	var surface: float = (_xf * Vector3(0.0, FELT_Y, 0.0)).y + 0.05
	var right_at: Vector3 = Vector3(base.x, surface, base.z) + side * 0.16
	var left_at: Vector3 = Vector3(base.x, surface, base.z) - side * 0.16
	var rel: float = Ep2ArmoryIntro.SETDOWN_RELEASE_AT
	var w: float
	if t < rel:
		w = _ease(t / rel)
	else:
		# (F4: over the rest of the stage less a beat, not until the turn: his left hand went back to his side 60 cm in 0.4 s, 8 cm a frame)
		w = 1.0 - _ease((t - rel) / maxf(Ep2ArmoryIntro.SETDOWN_S - 0.25 - rel, 0.01))
		_release_held(right_at)
	_arms(w, right_at, w, left_at)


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


## The lid's angle at stage second `t` of the stage now playing (the lift or the put-back), as _out / _back set it.
func _lid_planned(t: float) -> float:
	if _stage_back:
		if t < BACK["to_pull"]:
			return LID_OPEN
		if t < BACK["lid"]:
			return LID_OPEN * (1.0 - _lid_close_progress((t - BACK["to_pull"]) / (BACK["lid"] - BACK["to_pull"])))
		return 0.0
	if t < OUT["to_pull"]:
		return 0.0
	if t < OUT["lid"]:
		return LID_HAND * _ease((t - OUT["to_pull"]) / (OUT["lid"] - OUT["to_pull"]))
	var u: float = clampf((t - OUT["lid"]) / LID_SWING_S, 0.0, 1.0)
	return lerpf(LID_HAND, LID_OPEN, 1.0 - (1.0 - u) * (1.0 - u))     # swinging on by itself, slowing to its rest


## Integrate a smooth speed ramp, a plateau, and a smooth stop. Same zero-speed
## endpoints and duration as before, with a lower maximum angular speed.
static func _lid_close_progress(t: float) -> float:
	const ACCEL := 0.16
	const DECEL := 0.16
	const AREA := 1.0 - (ACCEL + DECEL) * 0.5
	var x: float = clampf(t, 0.0, 1.0)
	if x < ACCEL:
		var u: float = x / ACCEL
		return ACCEL * u * u * u * (1.0 - 0.5 * u) / AREA
	if x > 1.0 - DECEL:
		var v: float = (1.0 - x) / DECEL
		return 1.0 - DECEL * v * v * v * (1.0 - 0.5 * v) / AREA
	return (x - ACCEL * 0.5) / AREA


func _out(t: float) -> void:
	_stage_t = t
	_stage_back = false
	var grip_wrist: Vector3 = _rest * POSE.wrist_on_rifle("Right")
	if t < OUT["lift"]:
		_play_body(BODY_OUT, Ep2ArmoryIntro.REACH_S)
		var ap: AnimationPlayer = _rich.anim_player() if _rich != null else null
		if t > 0.5 and ap != null and str(ap.current_animation).to_lower().ends_with(BODY_OUT.to_lower()):
			_take_rate = clampf(ap.current_animation_position / t, 0.5, 2.0)
	else:
		_play("SharpsCounter")
	if t < OUT["lift"]:
		_carry_from_set = false
	if t < OUT["to_pull"]:
		_set_lid(0.0)
		_arms(_ease(t / OUT["to_pull"]), _pull_wrist(0.0), 0.0, Vector3.ZERO)
	elif t < OUT["lid"]:
		_set_lid(_lid_planned(t))
		_arms(1.0, _pull_wrist(lid_angle), 0.0, Vector3.ZERO)
	elif t < OUT["to_grip"]:
		_set_lid(_lid_planned(t))                       # let go at LID_HAND, it swings on to rest at LID_OPEN
		var k: float = _ease((t - OUT["lid"]) / (OUT["to_grip"] - OUT["lid"]))
		_arms(1.0, _pull_wrist(LID_HAND).lerp(grip_wrist, k), 0.0, Vector3.ZERO, k, _rest)
	elif t < OUT["lift"]:
		_set_lid(_lid_planned(t))
		var u: float = (t - OUT["to_grip"]) / (OUT["lift"] - OUT["to_grip"])
		var k: float = _ease(u)
		_carry_from_set = false
		# the grip is in his hand from the moment he closes it: with his lean held back by the open lid (his hat) his hand can stop a few
		# cm short of the grip, and the rifle left where it lay was 3.3-3.7 cm off his hand on CI's uneven frames (ep2_spatial_fit B6;
		# easing the grip in over the first fifth still failed there)
		_place(Transform3D(_rest.basis, _rest.origin.lerp(_raised().origin, k)), 0.0, 1.0)
	elif t < OUT["to_chest"]:
		_set_lid(LID_OPEN)
		var k: float = _ease((t - OUT["lift"]) / (OUT["to_chest"] - OUT["lift"]))
		_place(_carry(k), k, 1.0)
	else:
		_set_lid(LID_OPEN)
		_play("SharpsCounter")
		var chest: Transform3D = _chest()
		# F4: where the held clip will SETTLE his hand (the clip's own keys), not its hand this frame: the cut into SharpsCounter lands at
		# the start of this window and the pose-inertia layer eases it over ~0.4 s, so the moving clip hand turned the carried rifle 33 deg
		# and his hand 59 deg in a frame (measured)
		var in_hand: Transform3D = chest
		if t < Ep2ArmoryIntro.IN_HAND_AT:
			_let_go_at = Vector3.INF
			var u: float = _ease((t - OUT["to_chest"]) / (Ep2ArmoryIntro.IN_HAND_AT - OUT["to_chest"]))
			var at: Transform3D = chest.interpolate_with(in_hand, u)
			rifle.visible = true
			rifle.global_transform = at
			_planned = at
			# seated in the DRAWN hand's own frame, its offset blending to the held clip's: at the bone hand-over the drawn hand is the clip's
			# and the offset is the held one, so the swap moves nothing (sliding the planned rifle kept its own turn, 19 deg off the hand's,
			# and the rifle jumped 20 cm at the swap, measured)
			_seat = SEAT_HAND
			_seat_u = u
			var a: float = 1.0 - _arm_fade(t)
			# H10 (FIX THE SHIT 3, "Rich is still spastic the way he holds the rifle"): his left hand stays ON the fore-end from here until he
			# lets go at the put-back. Faded to the clips, it slid 3-5 cm off the rifle and back at every clip change while he held it
			# (inspect, reach, counter: 0.7 s each, measured with the lesson log's lgrip); at full weight it is already full at to_chest.
			_arms(a, at * POSE.wrist_on_rifle("Right"), 1.0, (_drawn_fix * at) * POSE.wrist_on_rifle("Left"), 1.0, at)
		else:
			# the rifle is on his hand bone and the arms are his clip's; the hand lets go of the held turn over the rest of the stage, so the
			# clip's (still easing) hand takes it over gradually
			var hold: float = 1.0 - _ease((t - Ep2ArmoryIntro.IN_HAND_AT) / maxf(Ep2ArmoryIntro.REACH_S - Ep2ArmoryIntro.IN_HAND_AT, 0.01))
			var a: float = 1.0 - _arm_fade(t)
			# the support hand stays on the fore-end of the rifle as it is drawn in his hand (the planned chest point is up to 12 cm off it:
			# a 9 deg one-frame pop of the left hand at the hand-over, measured)
			# (the rifle on the last drawn hand, exactly as the seat put it there before the hand-over)
			var on: Transform3D = _drawn_hand_xf * (_rich.get_meta("sharps_hand_transform") as Transform3D) if _drawn_hand_ok and _rich != null and _rich.has_meta("sharps_hand_transform") else chest
			_arms(a, chest * POSE.wrist_on_rifle("Right"), 1.0, on * POSE.wrist_on_rifle("Left"), hold, chest)      # H10: left stays on
			_follow_held(true)


## How far his arms have handed back to the held clip at `t` (SHARPS_REACH seconds): from the chest to the end of the stage. Round 2: over
## the 0.3 s to the hand-over alone, with the hand's turn held, his forearm wrung round 17-24 deg a frame to meet the clip's (measured);
## the rifle is on his hand bone from IN_HAND_AT, so the arms may keep easing after it.
static func _arm_fade(t: float) -> float:
	return _ease((t - OUT["to_chest"]) / maxf(Ep2ArmoryIntro.REACH_S - OUT["to_chest"], 0.01))


## Where the rifle will sit once it is on his hand bone (Ep2ArmoryPose.attach_rifle's offset on the clip's right hand, read before the
## solve); `fallback` when the rig or the offset is missing.
func _in_hand(fallback: Transform3D) -> Transform3D:
	if _rich == null or not _rich.has_meta("sharps_hand_transform") or not _ik.has("Right"):
		return fallback
	var ik: Ep2ArmIK = _ik["Right"]
	if not ik.has_clip_hand:
		return fallback
	# the clip's own hand (before the solve), so the rifle goes to where the held clip grips it and not after the solved hand
	return ik.clip_hand_world * (_rich.get_meta("sharps_hand_transform") as Transform3D)


const HEAD_CLEAR := 0.03
## Head and hat support samples from the replacement mesh in Head-bone space, from the skin's
## inverse bind matrix and vertices with at least 50% Head weight. Not the former Rich hull.
const HAT_HULL: Array = [
	Vector3(-0.0942, -0.0716, -0.1528), Vector3(-0.1229, -0.1053, -0.0779), Vector3(-0.0610, -0.1057, 0.1571),
	Vector3(-0.0462, 0.2189, -0.0565), Vector3(-0.0596, 0.2268, 0.0078), Vector3(-0.0356, 0.2111, 0.0644),
	Vector3(-0.0195, -0.0639, -0.1763), Vector3(-0.1114, -0.1131, -0.0118), Vector3(-0.0351, -0.0789, 0.1735),
	Vector3(0.1192, 0.2548, -0.0617), Vector3(0.0890, 0.2649, -0.0360), Vector3(0.0094, 0.2316, 0.0547),
	Vector3(0.1848, 0.0278, -0.1037), Vector3(0.1170, -0.0589, 0.0560), Vector3(0.0847, -0.0787, 0.1390),
	Vector3(0.1891, 0.0420, -0.1085), Vector3(0.1941, 0.0348, -0.1007), Vector3(0.1293, 0.2417, -0.0673),
	Vector3(0.1275, 0.2605, -0.0251), Vector3(0.1427, 0.2396, -0.0021)
]
const HEAD_AHEAD_S := 0.36               # preview the lid early enough to ease the whole shoulder back
const HEAD_AHEAD_N := 9
const LID_HAND := 1.0
const LID_SWING_S := 0.35
const LID_THICK := 0.014                # the lid slab's thickness (build_armory2.py)
const LID_NEAR_X := 2.35                 # the lid's near (Rich's) edge, building frame, closed (build_armory2.py: the lid slab 2.35..2.85)
const PULL_ARC := 0.18                   # m: how far out in front of him the hand's way up to the lid bows

func _back(t: float) -> void:
	_stage_t = t
	_stage_back = true
	_set_lid(LID_OPEN if t < BACK["to_pull"] else lid_angle)
	var out_t: float = _back_to_out_time(t)
	if t >= BACK["lid"]:
		_play("Counter")
	elif out_t <= OUT["lift"] and not _scrub_body(BODY_OUT, out_t):
		_play("Counter")
	if t < Ep2ArmoryIntro.OUT_OF_HAND_AT:
		_back_from_set = false
		_arms(0.0, Vector3.ZERO, 1.0, _held_fore_end())          # H10: still holding it with both hands until he lets go
		_follow_held(true)
		return
	if t < BACK["to_case"]:
		var k: float = _ease((t - Ep2ArmoryIntro.OUT_OF_HAND_AT) / (BACK["to_case"] - Ep2ArmoryIntro.OUT_OF_HAND_AT))
		# F4: the solve takes his arms over from the clip GRADUALLY (it switched on at full strength in one frame: both hands jumped 5-16 cm
		# and turned 26-47 deg, measured); meanwhile the rifle's grip stays in the drawn hand
		var r: float = _ease((t - Ep2ArmoryIntro.OUT_OF_HAND_AT) / BACK_TAKE_S)
		_place(_carry_back(k), 1.0 - k, 1.0, r)     # seated on the drawn hand the whole way; H10: the left hand comes off as it goes down
	elif t < BACK["down"]:
		var k: float = _ease((t - BACK["to_case"]) / (BACK["down"] - BACK["to_case"]))
		# straight down into the case, level (the lift in reverse)
		_place(Transform3D(_rest.basis, _raised().origin.lerp(_rest.origin, k)), 0.0, 1.0 - k)
	elif t < BACK["to_pull"]:
		rifle.global_transform = _rest
		var k: float = _ease((t - BACK["down"]) / (BACK["to_pull"] - BACK["down"]))
		# F4: up to the lid's pull in an arc out in front of him - the straight line passed 11 cm from his shoulder, where the folded arm's
		# elbow jumped 14 cm and turned 31 deg in a frame (measured)
		var fwd: Vector3 = Vector3(_rich.global_basis.z.x, 0.0, _rich.global_basis.z.z).normalized() if _rich != null else Vector3.ZERO
		var path: Vector3 = (_rest * POSE.wrist_on_rifle("Right")).lerp(_pull_wrist(LID_OPEN), k) + fwd * (PULL_ARC * sin(PI * k))
		_arms(1.0, path, 0.0, Vector3.ZERO, 1.0 - k, _rest)
	elif t < BACK["lid"]:
		rifle.global_transform = _rest
		_set_lid(_lid_planned(t))
		_arms(1.0, _pull_wrist(lid_angle), 0.0, Vector3.ZERO)
	else:
		rifle.global_transform = _rest
		_set_lid(0.0)
		var k: float = 1.0 - _ease((t - BACK["lid"]) / (BACK["let_go"] - BACK["lid"]))
		_arms(k, _pull_wrist(0.0), 0.0, Vector3.ZERO)


## The rifle at `at`, with his right hand on its grip and (weight `left`) his left on its fore-end; on the drawn pose it slides by
## weight `seat` to keep its grip in the hand (SEAT_SLIDE).
## H10: the left hand follows the rifle on his right hand bone as it stands at solve time (Ep2ArmIK.follow_bone), not a frame behind it.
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


## H10: where his left wrist goes on the rifle in his right hand (the drawn hand bone's copy); his chest point when he holds none.
func _held_fore_end() -> Vector3:
	var held: Node3D = _rich.held_prop("Sharps") if _rich != null else null
	if held != null and held.is_inside_tree():
		return held.global_transform * POSE.wrist_on_rifle("Left")
	return _chest() * POSE.wrist_on_rifle("Left")


func _place(at: Transform3D, left: float = 0.0, seat: float = 0.0, reach: float = 1.0, hold: float = 1.0) -> void:
	rifle.visible = true
	rifle.global_transform = at
	_planned = at
	_seat = SEAT_SLIDE
	_seat_w = clampf(seat, 0.0, 1.0)
	_arms(reach, at * POSE.wrist_on_rifle("Right"), left, (_drawn_fix * at) * POSE.wrist_on_rifle("Left"), hold * reach, at)


func _carry(k: float) -> Transform3D:
	var body: Transform3D = _body()
	if not _carry_from_set:
		_carry_from_set = true
		_carry_from = body.affine_inverse() * _raised()
	var to: Transform3D = body.affine_inverse() * _chest()
	# the muzzle swings round low through his front first, then rises to port arms at his left (_low_turn)
	# planned in the ROOM: the muzzle holds its bearing while he turns under it (in his frame it swung 160 deg on top of his own fast turn
	# and the rifle whipped 22 deg a frame, ep2_rich_everywhere), so only the ~40 deg his turn leaves is the hands' work
	var r: Basis = _low_turn(_raised().basis, _chest().basis, k, clampf((k - OUT_RISE_FROM) / (1.0 - OUT_RISE_FROM), 0.0, 1.0), k, true)   # k is eased already: a second ease doubled the peak turn
	return body * _butt_path(_carry_from, to, 0.0, k, smoothstep(BUTT_HOLD, 1.0, k), body.basis.orthonormalized().inverse() * r)


## The put-back: from where his hand let go of it (his frame: it turns with him) to the raised rifle over the case, planned in his frame
## square to the case, while the intro turns him there on a schedule (Ep2ArmoryIntro.BACK_TURN_TO). The butt is up at the raised height
## before he is turned far enough for anything to be over the glass; the last of the way settles into the raised rifle in the world.
func _carry_back(k: float) -> Transform3D:
	var body: Transform3D = _body()
	if not _back_from_set:
		_back_from_set = true
		_back_from = body.affine_inverse() * _from_hand
	var to: Transform3D = _case_body().affine_inverse() * _raised()
	# the butt rises first (clear of the near pane by BACK_RISE_END), the rifle turns flat by BACK_FLAT_AT, and only then does it go
	# across over the case and settle into the world's raised place - while the intro turns him from Lil Blunt to the case
	# the reverse of the lift: the muzzle comes down from port arms at his left first, then swings round low through his front (_low_turn)
	var r: Basis = _low_turn(_from_hand.basis, _raised().basis, smoothstep(BACK_SWING_FROM, BACK_FLAT_AT, k), smoothstep(0.0, BACK_LOWER_END, k), smoothstep(0.1, BACK_FLAT_AT, k), true)
	var at: Transform3D = body * _butt_path(_back_from, to, 0.0, smoothstep(BACK_ACROSS_FROM, 1.0, k), smoothstep(0.0, BACK_RISE_END, k), body.basis.orthonormalized().inverse() * r)
	return at.interpolate_with(_raised(), smoothstep(BACK_SEAT_FROM, 1.0, k))


## His frame square to the case, where he stands: where the put-back's raised rifle is planned (the intro turns him to rest_point()).
func _case_body() -> Transform3D:
	var p: Vector3 = _rich.global_position if _rich != null else _xf.origin
	var d: Vector3 = rest_point() - p
	return Transform3D(Basis(Vector3.UP, atan2(d.x, d.z)), p)


## From `a` to `b` (both in his frame): turned by `kr`, the butt moved `kh` of the way across and `kv` of the way down (or up).
## `turn` (his frame), when given, is the rifle's turn instead of the slerp by `kr` (_low_turn).
func _butt_path(a: Transform3D, b: Transform3D, kr: float, kh: float, kv: float, turn: Variant = null) -> Transform3D:
	var r: Basis = Basis(_q(a).slerp(_q(b), kr)) if turn == null else (turn as Basis)
	var b0: Vector3 = a.origin + Basis(_q(a)) * _butt
	var b1: Vector3 = b.origin + Basis(_q(b)) * _butt
	var at: Vector3 = b0.lerp(b1, kh)
	at.y = lerpf(b0.y, b1.y, kv)
	return Transform3D(r, at - r * _butt)


static func _low_turn(a: Basis, b: Basis, ka: float, ke: float, kr: float, room: bool = false) -> Basis:
	a = a.orthonormalized()
	b = b.orthonormalized()
	var ma: Vector3 = a.z
	var mb: Vector3 = b.z
	var fa: float = atan2(ma.x, ma.z)        # bearing round him: +z his front, +x his left
	var fb: float = atan2(mb.x, mb.z)
	var ea: float = asin(clampf(ma.y, -1.0, 1.0))
	var eb: float = asin(clampf(mb.y, -1.0, 1.0))
	# never the long way round behind him: the bearing goes through his front (|bearing| < 180 deg both ends, no wrap)
	var span: float = wrapf(fb - fa, -PI, PI) if room else fb - fa
	var yaw: float = span * ka
	var lev: Basis = _level(a, ma, ea)       # a with its muzzle laid level
	var h: Vector3 = Vector3(ma.x, 0.0, ma.z).normalized().rotated(Vector3.UP, yaw)
	var turned: Basis = Basis(Vector3.UP, yaw) * lev
	var rise: float = lerpf(ea, eb, ke)
	var carried: Basis = Basis(h.cross(Vector3.UP).normalized(), rise) * turned
	# the roll that is left at the end (b about its own barrel), eased in by kr
	var hb: Vector3 = Vector3(ma.x, 0.0, ma.z).normalized().rotated(Vector3.UP, span)
	var end: Basis = Basis(hb.cross(Vector3.UP).normalized(), eb) * (Basis(Vector3.UP, span) * lev)
	var y0: Vector3 = (end.y - mb * end.y.dot(mb)).normalized()
	var y1: Vector3 = (b.y - mb * b.y.dot(mb)).normalized()
	var twist: float = y0.signed_angle_to(y1, mb)
	return Basis(carried.z.normalized(), twist * kr) * carried


## `x` with its muzzle (z, at elevation `e`) pitched down to level about the horizontal axis across it.
static func _level(x: Basis, m: Vector3, e: float) -> Basis:
	var h: Vector3 = Vector3(m.x, 0.0, m.z)
	if h.length() < 0.001:
		return x
	return Basis(h.normalized().cross(Vector3.UP).normalized(), -e) * x


const OUT_RISE_FROM := 0.1              # it starts up to port arms
const BACK_LOWER_END := 0.5             # of the put-back's carry: the muzzle is down level from port arms
const BACK_SWING_FROM := 0.25           # it starts round, low, through his front to his right
const BACK_FLAT_AT := 0.85              # of the put-back's carry: the rifle has turned flat
const BACK_ACROSS_FROM := 0.2           # it starts across over the case
const BACK_RISE_END := 0.6              # its butt is up at the raised height (planned on the scheduled turn, BACK_TURN_TO: glass 0, its
                                        # muzzle 34+ deg off Lil Blunt, 23+ cm from Rich's face, 9 cm a frame at most - simulated, measured below)
const BACK_SEAT_FROM := 0.75            # it settles into the world's raised place
const BUTT_HOLD := 0.3                   # of the carry the butt keeps its height over the glass (it is clear of the case by then)
var _butt: Vector3 = Vector3.ZERO        # the butt's end (its middle) in the rifle's own frame


## Rich's body as a rigid frame (his position, his turn).
func _body() -> Transform3D:
	if _rich == null:
		return _xf
	return Transform3D(_rich.global_basis.orthonormalized(), _rich.global_position)


static func _q(x: Transform3D) -> Quaternion:
	return x.basis.orthonormalized().get_rotation_quaternion()


var _carry_from: Transform3D = Transform3D.IDENTITY   # the raised rifle in his frame as the carry began
var _carry_from_set: bool = false
var _back_from: Transform3D = Transform3D.IDENTITY    # the rifle in his frame where his hand let go of it
var _back_from_set: bool = false


func _raised() -> Transform3D:
	return _rest.translated(Vector3.UP * LIFT)


## The rifle's place when he holds it, from where he stands now: exactly where SharpsCounter's hand holds the held rifle (that clip's
## own keys + the held offset). F4: this was POSE.rifle_frame, the install's nominal grip - 27 cm and 100-150 deg from where his hand
## really holds it, so the hand-over turned the rifle that far in 0.3 s (34 deg a frame, measured).
func _chest() -> Transform3D:
	if _rich == null:
		return _raised()
	if not _held_local_ok:
		_held_local_ok = true
		_held_local = _clip_held_local("SharpsCounter")
	return _rich.global_transform * _held_local


var _held_local: Transform3D = Transform3D.IDENTITY
var _held_local_ok: bool = false


## The held rifle in Rich's own frame when `clip` (a held clip: constant keys) plays; POSE.rifle_frame if anything is missing.
func _clip_held_local(clip: String) -> Transform3D:
	var fallback: Transform3D = POSE.rifle_frame(_rich)
	var ap: AnimationPlayer = _rich.anim_player()
	if ap == null or _sk == null or _hand < 0 or not ap.has_animation(clip) or not _rich.has_meta("sharps_hand_transform"):
		return fallback
	var anim: Animation = ap.get_animation(clip)
	var path: String = str(ap.get_node(ap.root_node).get_path_to(_sk))
	var hips: int = SOLVE._find(_sk, "Hips")
	var rot: Dictionary = {}
	for b in _sk.get_bone_count():
		var tr: int = anim.find_track(NodePath("%s:%s" % [path, _sk.get_bone_name(b)]), Animation.TYPE_ROTATION_3D)
		rot[b] = anim.rotation_track_interpolate(tr, 0.0) if tr >= 0 else _sk.get_bone_rest(b).basis.get_rotation_quaternion()
	var hp: Vector3 = _sk.get_bone_rest(hips).origin if hips >= 0 else Vector3.ZERO
	if hips >= 0:
		var pt: int = anim.find_track(NodePath("%s:%s" % [path, _sk.get_bone_name(hips)]), Animation.TYPE_POSITION_3D)
		if pt >= 0: hp = anim.position_track_interpolate(pt, 0.0)
	var hand_world: Transform3D = _sk.global_transform * SOLVE._global(_sk, _hand, rot, hp, hips)
	return _rich.global_transform.affine_inverse() * hand_world * (_rich.get_meta("sharps_hand_transform") as Transform3D)


## His wrist on the lid's pull, with the lid at `angle`.
func _pull_wrist(angle: float) -> Vector3:
	var pull: Vector3 = _hinge + Basis(Vector3(0, 0, 1), -angle) * (PULL - _hinge)
	return _xf * (pull + Vector3(-0.07, 0.05, 0.0))


func _set_lid(angle: float) -> void:
	lid_angle = angle
	if lid == null:
		return
	lid.transform = _xf * Transform3D(Basis(Vector3(0, 0, 1), -angle), _hinge) * Transform3D(Basis.IDENTITY, -_hinge)


func _arms(right: float, right_at: Vector3, left: float, left_at: Vector3, hold: float = 0.0, held_at: Transform3D = Transform3D.IDENTITY) -> void:
	for side in _ik:
		var ik: Ep2ArmIK = _ik[side]
		var w: float = right if side == "Right" else left
		# F4: the reach blends itself (reach_weight); the engine's own modifier blend stays at full while it, or the hand's held turn, is on
		ik.reach_weight = clampf(w, 0.0, 1.0)
		ik.reaching = w > 0.001
		ik.target_world = right_at if side == "Right" else left_at
		if side == "Right":
			# he leans in to it (shortfall measured 0.18-0.31 m at the open lid with the body upright)
			if ik.reaching:
				ik.lean_toward = right_at                          # kept while a lean straightens after the reach (never toward ZERO)
			ik.spine_lean = 0.0
			ik.lean_max = LEAN_MAX * ik.reach_weight
			# Once the prop clears the case, ease out of the lean while turning back to Lil Blunt.
			# Waiting for the new hat to approach the fixed lid let the keep-out clamp the torso in one frame.
			if not _stage_back and _stage_t >= OUT["lift"]:
				ik.lean_max *= 1.0 - smoothstep(OUT["lift"], OUT["to_chest"] - 0.18, _stage_t)
			ik.keep_out_clear = HEAD_CLEAR
			var segs := PackedVector3Array()
			for i in HEAD_AHEAD_N + 1:
				var ang: float = _lid_planned(_stage_t + HEAD_AHEAD_S * float(i) / float(HEAD_AHEAD_N)) if _stage_t >= 0.0 else lid_angle
				var rot := Basis(Vector3(0, 0, 1), -ang)       # the slab's inner face (toward him once it is open), LID_THICK under its top
				segs.append(_xf * (_hinge + rot * Vector3(0.0, -LID_THICK, 0.0)))
				segs.append(_xf * (_hinge + rot * (Vector3(LID_NEAR_X, _hinge.y - LID_THICK, _hinge.z) - _hinge)))
			ik.keep_out_segs = segs
			ik.keep_out_axis = _xf.basis * Vector3(0, 0, 1)
			# F4: the right hand turned as it holds the rifle at `held_at` (the held clip's own grip on it), weight `hold`
			ik.hand_weight = hold if _rich != null and _rich.has_meta("sharps_hand_transform") else 0.0
			if ik.hand_weight > 0.0:
				ik.hand_basis = (held_at * (_rich.get_meta("sharps_hand_transform") as Transform3D).affine_inverse()).basis
		ik.influence = 1.0 if ik.reaching or ik.hand_weight > 0.001 or ik.lean_used > 0.001 else 0.0


## BACK seconds -> the matching SharpsOut moment (OUT seconds), piecewise linear over the two stage tables.
static func _back_to_out_time(t: float) -> float:
	var b: Array = [Ep2ArmoryIntro.OUT_OF_HAND_AT, BACK["to_case"], BACK["down"], BACK["to_pull"], BACK["lid"], BACK["let_go"]]
	var o: Array = [OUT["to_chest"], OUT["lift"], OUT["to_grip"], OUT["lid"], OUT["to_pull"], 0.0]
	if t <= b[0]: return o[0]
	for i in range(1, b.size()):
		if t <= b[i]:
			return lerpf(o[i - 1], o[i], (t - b[i - 1]) / maxf(b[i] - b[i - 1], 0.001))
	return 0.0


## Hold `clip` at the moment of the lift that is `out_t` seconds into SHARPS_REACH (at the rate the lift played it, `_take_rate`).
func _scrub_body(clip: String, out_t: float) -> bool:
	if _rich == null:
		return false
	var ap: AnimationPlayer = _rich.anim_player()
	if ap == null:
		return false
	var name: String = ""
	for a in ap.get_animation_list():
		if str(a).to_lower().ends_with(clip.to_lower()):
			name = str(a)
	if name == "":
		return false
	if _played != clip + "@scrub":
		_played = clip + "@scrub"
		var keep: float = _rich.clip_blend
		_rich.clip_blend = 0.0
		_rich.hold_clip(clip)
		_rich.play_clip(clip, 1.0)
		_rich.clip_blend = keep
		# the TAKE stands still between seeks (its own playback speed 0), not the player: at the end of the put-back he crossfades out of
		# it, and a player at speed 0 never fades (the same stuck blend as above)
		ap.play(name, 0.0, 0.0)
		var pi: Ep2PoseInertia = _sk.get_node_or_null("PoseInertia") as Ep2PoseInertia if _sk != null else null
		if pi != null:
			pi.mark_cut(CUT_EASE)
	ap.seek(clampf(out_t * _take_rate, 0.0, ap.get_animation(name).length), true)
	return true


## Play `clip` once over `seconds` (its own length scaled to fit). False when this Rich has no such clip (the v1 fallback model).
func _play_body(clip: String, seconds: float) -> bool:
	if _rich == null:
		return false
	if _played == clip:
		return true
	var ap: AnimationPlayer = _rich.anim_player()
	var len: float = 0.0
	if ap != null:
		for a in ap.get_animation_list():
			if str(a).to_lower().ends_with(clip.to_lower()):
				len = ap.get_animation(a).length
	if len <= 0.0:
		return false
	_played = clip
	# his base clip too, or the folk's idle return takes it straight back to Counter (hold_clip plays it: inside the crossfade)
	_crossfade(func() -> void:
		_rich.hold_clip(clip)
		_rich.play_clip(clip, len / maxf(seconds, 0.1)))
	return true


func _play(clip: String) -> void:
	if _rich == null or _played == clip:
		return
	_played = clip
	_crossfade(func() -> void:
		_rich.hold_clip(clip)
		_rich.play_clip(clip))


const CLIP_FADE := 0.85
const CUT_EASE := 4.5                    # round 2: the inertia spring (1/s) for the put-back's cut into the lift take (a whole-body change: at the
                                         # layer's own 8/s his hips turned 7.5 deg a frame, measured)
const BACK_TAKE_S := 0.25                 # F4: the put-back's arm solve eases in over this (from the clip's own arms)
func _crossfade(play: Callable) -> void:
	var keep: float = _rich.clip_blend
	_rich.clip_blend = CLIP_FADE
	play.call()
	_rich.clip_blend = keep


static func _ease(x: float) -> float:
	var c: float = clampf(x, 0.0, 1.0)
	return c * c * (3.0 - 2.0 * c)


func _give_takes_hands(ap: AnimationPlayer) -> void:
	var lib: AnimationLibrary = Ep2TownFolk.own_default_library(ap)
	var hand_paths: Array = []
	var source: Dictionary = {}                  # clip -> {path: Quaternion}
	for src in ["SharpsCounter", "Idle"]:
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
	for clip in lib.get_animation_list():
		var anim: Animation = lib.get_animation(clip)
		var add: Array = []
		for tp in hand_paths:
			if anim.find_track(NodePath(tp), Animation.TYPE_ROTATION_3D) < 0: add.append(tp)
		if add.is_empty(): continue
		var from: Dictionary = source.get("SharpsCounter" if str(clip) == "SharpsOut" and source.has("SharpsCounter") else "Idle", {})
		if from.is_empty(): continue
		var own: Animation = anim.duplicate(true)
		for tp in add:
			if not from.has(tp): continue
			var t: int = own.add_track(Animation.TYPE_ROTATION_3D)
			own.track_set_path(t, NodePath(tp))
			own.rotation_track_insert_key(t, 0.0, from[tp])
			own.rotation_track_insert_key(t, own.length, from[tp])
		lib.remove_animation(clip)
		lib.add_animation(clip, own)
