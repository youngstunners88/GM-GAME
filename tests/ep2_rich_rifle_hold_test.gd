extends Node
## H10 (FIX THE SHIT 3, founder 2026-12-12): "Rich is still spastic the way he holds the rifle." (4th+ time.)
## Measured on master with tools/ep2_shots/sharps_lesson_frames.tscn (every drawn frame of the Armory Sharps lesson, Rich's own frame):
## his right hand and the rifle were inside the bar, but his LEFT hand slid 3-5 cm off the fore-end and back at every clip change while
## he held it (the start of the talk, "reach", "counter": 0.7 s each, 60 frames over 2 cm). The case let both arms go to the clips for the
## whole talk; the clips' left hands meet the fore-end only once each clip has settled. Now the left arm is solved onto the fore-end of
## the rifle in his hand from the moment it reaches his chest until he lets go of it at the put-back.
## Every frame Rich holds the Sharps (on his hand bone), through the whole lesson:
##  - his right hand on the grip and his left hand on the fore-end, each within 2 cm on every frame (the left hand follows the rifle on his
##    right hand bone as it stands at solve time, Ep2ArmIK.follow_bone: chasing last frame's rifle it trembled 0.5-2 cm);
##  - the rifle never turns more than 4 deg in a frame (in Rich's own frame, his turn left out);
##  - neither elbow straightens past 178 deg or bends 8 deg or more in a single frame.
## Run: godot --headless --fixed-fps 30 --path . res://tests/ep2_rich_rifle_hold_test.tscn -> "EP2_RICH_RIFLE_HOLD: N checks, 0 FAIL"
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")

var failures: int = 0
var checks: int = 0
var _l_over_1: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "" if ok or detail.is_empty() else "  (" + detail + ")")
	if not ok:
		failures += 1


func _ready() -> void:
	print("EP2_RICH_RIFLE_HOLD: every frame Rich holds the Sharps in the Armory lesson")
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var rich: Ep2TownFolk = c.get_rich()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(rich.model)
	var tap: Ep2SpatialTap = Ep2SpatialFit.attach_tap(rich.model)
	var idx: Dictionary = {}
	for b in ["LeftArm", "LeftForeArm", "LeftHand", "RightArm", "RightForeArm", "RightHand"]:
		idx[b] = SOLVE._find(sk, b)
	c._player_pos = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	c._advance_to(GoldTownChamber.Beat.ARMORY)
	var intro: Ep2ArmoryIntro = c.get_intro()
	var held_frames: int = 0
	var worst := {"r": 0.0, "l": 0.0, "rot": 0.0, "elb": 0.0, "elb_step": 0.0}
	var where := {}
	var l_over_2: int = 0
	var prev_gun: Transform3D = Transform3D.IDENTITY
	var have_prev: bool = false
	var prev_elb := {}
	var talk_worst_elbow: float = 0.0
	var talk_samples: int = 0
	var prev_cap: int = -1
	var started: bool = false
	for i in 30 * 80:
		var eye: Vector3 = c._player_pos + Vector3(0.0, c.eye_height, 0.0)
		var d: Vector3 = (rich.global_position + Vector3(0.0, 1.2, 0.0)) - eye
		c._look_yaw = atan2(d.x, d.z)
		c._look_pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await get_tree().process_frame
		if intro.is_busy(): started = true
		if started and (not intro.is_busy() or intro.stage >= Ep2ArmoryIntro.Stage.GATLING_WALK):
			break
		if tap.captures == prev_cap:
			continue
		prev_cap = tap.captures
		var gun: Node3D = rich.held_prop("Sharps")
		if gun == null or not gun.is_visible_in_tree():
			have_prev = false
			prev_elb.clear()
			continue
		held_frames += 1
		var st: String = "%s %.2f s" % [Ep2ArmoryIntro.Stage.keys()[intro.stage], intro.stage_time()]
		var r: float = (gun.global_transform * POSE.wrist_on_rifle("Right")).distance_to(tap.world(int(idx.RightHand)).origin) * 100.0
		var l: float = (gun.global_transform * POSE.wrist_on_rifle("Left")).distance_to(tap.world(int(idx.LeftHand)).origin) * 100.0
		if l > 2.0: l_over_2 += 1
		if l > 1.0: _l_over_1 += 1
		var gl: Transform3D = rich.global_transform.affine_inverse() * gun.global_transform
		var rot: float = rad_to_deg(prev_gun.basis.orthonormalized().get_rotation_quaternion().angle_to(gl.basis.orthonormalized().get_rotation_quaternion())) if have_prev else 0.0
		prev_gun = gl
		have_prev = true
		for k in [["r", r], ["l", l], ["rot", rot]]:
			if float(k[1]) > float(worst[k[0]]):
				worst[k[0]] = k[1]
				where[k[0]] = st
		for side in ["Left", "Right"]:
			var sh: Vector3 = tap.world(int(idx[side + "Arm"])).origin
			var el: Vector3 = tap.world(int(idx[side + "ForeArm"])).origin
			var wr: Vector3 = tap.world(int(idx[side + "Hand"])).origin
			var e: float = rad_to_deg((sh - el).angle_to(wr - el))
			if intro.stage == Ep2ArmoryIntro.Stage.SHARPS_TALK and intro.stage_time() >= 0.8:
				talk_worst_elbow = maxf(talk_worst_elbow, e)
				talk_samples += 1
			if e > float(worst.elb):
				worst.elb = e
				where.elb = "%s %s" % [side, st]
			if prev_elb.has(side) and absf(e - float(prev_elb[side])) > float(worst.elb_step):
				worst.elb_step = absf(e - float(prev_elb[side]))
				where.elb_step = "%s %s" % [side, st]
			prev_elb[side] = e
	print("  held frames %d; worst right grip %.1f cm (%s), left %.1f cm (%s, %d frames over 2 cm), rifle %.1f deg/frame (%s), elbow %.0f deg (%s), elbow step %.1f deg (%s)" % [
		held_frames, worst.r, where.get("r", "-"), worst.l, where.get("l", "-"), l_over_2, worst.rot, where.get("rot", "-"), worst.elb, where.get("elb", "-"), worst.elb_step, where.get("elb_step", "-")])
	check("he holds the Sharps for the lesson (over 20 s of held frames)", held_frames > 600, "%d" % held_frames)
	check("right hand on the grip within 2 cm on every held frame", float(worst.r) <= 2.0, "%.1f cm" % worst.r)
	check("left hand on the fore-end within 2 cm on every held frame", float(worst.l) <= 2.0 and l_over_2 == 0, "%.1f cm at %s, %d frames over 2 cm" % [worst.l, where.get("l", "-"), l_over_2])
	check("left hand steady on it: within 1 cm on 99% of held frames", _l_over_1 * 100 <= held_frames, "%d of %d over 1 cm" % [_l_over_1, held_frames])
	check("the rifle never turns more than 4 deg in a frame", float(worst.rot) <= 4.0, "%.1f deg at %s" % [worst.rot, where.get("rot", "-")])
	check("elbows never lock, and visibly bend during the settled talk", float(worst.elb) <= 178.0 and talk_samples > 30 and talk_worst_elbow <= 162.0, "%.1f deg overall at %s, %.1f deg settled over %d samples" % [worst.elb, where.get("elb", "-"), talk_worst_elbow, talk_samples])
	check("no elbow bends 8 deg or more in one frame", float(worst.elb_step) < 8.0, "%.1f deg at %s" % [worst.elb_step, where.get("elb_step", "-")])
	print("EP2_RICH_RIFLE_HOLD: %d checks, %d FAIL" % [checks, failures])
	get_tree().quit(0 if failures == 0 else 1)
