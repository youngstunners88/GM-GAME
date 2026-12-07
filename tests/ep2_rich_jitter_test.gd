extends Node
## FIX THE SHIT F4 (founder 2026-12-06, image2: "Rich ... spastic as fuck"): the bone-jitter gate (skill ep2-bone-jitter-probe).
## The REAL armory intro (walk up to the counter, the lit case, the Sharps talk, the put-back) runs on real frames at a fixed 30 fps
## (run with --fixed-fps 30), and every frame records Rich's root yaw and his hips / chest / head / hands / rifle in his own frame.
## Fails on any per-frame pop (angle or position) and on a root yaw faster than a natural turn; checks he squares up to Lil Blunt
## (chest and head within 20 deg of the direction to him) while he presents the rifle, with an eased turn.

const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const BONES := ["Hips", "Spine2", "Head", "LeftHand", "RightHand"]
## Per-frame limits at 30 fps (the skill's starting numbers): a hand or the head may turn 8 deg a frame (240 deg/s), hips 5.
const MAX_DEG := {"Hips": 5.0, "Spine2": 6.0, "Head": 8.0, "LeftHand": 8.0, "RightHand": 8.0, "Sharps": 8.0}
const MAX_CM := 4.0                  # any of them, in his own frame, per frame
const MAX_YAW_DEG := 9.0             # root yaw per frame (270 deg/s: a brisk but human turn; a snap is a whole turn in a frame)
const FACE_TOL_DEG := 20.0

var checks := 0
var failed := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failed += 1
	print(("  [PASS] " if ok else "  [FAIL] ") + label + ("  " + detail if detail != "" else ""))


func _ready() -> void:
	print("-- EP2 RICH JITTER (the armory intro on real frames)")
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var counter: Vector3 = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	c._player_pos = counter
	c._advance_to(GoldTownChamber.Beat.ARMORY)
	var intro: Ep2ArmoryIntro = c.get_intro()
	var rich: Ep2TownFolk = c.get_rich()
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(rich.model)
	var tap: Ep2SpatialTap = Ep2SpatialFit.attach_tap(rich.model)
	var idx: Dictionary = {}
	for b in BONES: idx[b] = SOLVE._find(sk, b)
	if idx.Spine2 < 0: idx.Spine2 = SOLVE._find(sk, "Spine1")
	# each bone's FACE direction in its own frame, from the rest pose (the rig faces model +Z at rest)
	var fwd_sk: Vector3 = (sk.global_basis.inverse() * rich.global_basis.z).normalized()
	var face_local: Dictionary = {}
	for b in ["Spine2", "Head"]: face_local[b] = (sk.get_bone_global_rest(idx[b]).basis.orthonormalized().inverse() * fwd_sk).normalized()
	check("Rich and his rig are there", rich != null and sk != null and idx.values().min() >= 0, str(idx))
	var S := Ep2ArmoryIntro.Stage
	var frames: Array = []          # per frame: {t, stage, yaw, eye, bones{name: Transform3D in his frame}}
	var t: float = 0.0
	var started := false
	for f in 30 * 90:
		await get_tree().process_frame                 # the tap now holds the pose last DRAWN (after the arm IK), with its skeleton transform
		t += 1.0 / 30.0
		if not started:
			started = intro.is_busy()
			if not started: continue
		# his body in the skeleton's own frame of the same update (the tap caches the drawn pose, after the case's arm IK), so the
		# root's walk and turn cannot leak into a bone's per-frame delta; the root yaw is measured on its own
		var inv: Transform3D = tap.skeleton_at_capture.affine_inverse()
		var rec := {"t": t, "stage": intro.stage, "yaw": tap.skeleton_at_capture.basis.get_euler().y, "pos": rich.global_position, "skb": tap.skeleton_at_capture.basis.orthonormalized(), "bones": {}}
		for b in BONES: rec.bones[b] = inv * tap.world(idx[b])
		var gun: Node3D = rich.held_prop("Sharps")
		if gun != null: rec.bones["Sharps"] = inv * gun.global_transform
		rec["player"] = c._player_pos
		rec["clip"] = rich.current_clip() + "/" + str(rich.anim_player().current_animation)
		rec["unit"] = sk.global_basis.get_scale().y
		frames.append(rec)
		if intro.stage == S.SHARPS_BACK and intro.stage_time() > Ep2ArmoryIntro.BACK_S - 0.1: break
		if intro.stage >= S.GATLING_WALK: break
	var dump: String = OS.get_environment("RICH_DUMP")
	if dump != "":
		var fa := FileAccess.open(dump, FileAccess.WRITE)
		for r in frames:
			var line: String = "%.3f %s yaw=%.1f clip=%s" % [r.t, S.keys()[r.stage], rad_to_deg(r.yaw), r.get("clip", "")]
			for n in r.bones:
				var o: Vector3 = (r.bones[n] as Transform3D).origin * r.get("unit", 1.0)
				line += " %s=(%.3f,%.3f,%.3f)" % [n, o.x, o.y, o.z]
			fa.store_line(line)
	check("the intro ran on real frames from the counter to the put-back", frames.size() > 30 * 8, "%d frames" % frames.size())
	# ---- per-frame pops
	var worst := {}
	for i in range(1, frames.size()):
		var a: Dictionary = frames[i - 1]
		var b: Dictionary = frames[i]
		for n in b.bones:
			if not a.bones.has(n): continue           # the rifle's first frame in his hand
			var A: Transform3D = a.bones[n]
			var B: Transform3D = b.bones[n]
			var deg: float = rad_to_deg(A.basis.orthonormalized().get_rotation_quaternion().angle_to(B.basis.orthonormalized().get_rotation_quaternion()))
			var cm: float = A.origin.distance_to(B.origin) * 100.0
			var w: Dictionary = worst.get(n, {"deg": 0.0, "cm": 0.0, "fdeg": 0, "fcm": 0})
			if deg > w.deg: w.deg = deg; w.fdeg = i
			if cm > w.cm: w.cm = cm; w.fcm = i
			worst[n] = w
		var dy: float = rad_to_deg(absf(wrapf(b.yaw - a.yaw, -PI, PI)))
		var wy: Dictionary = worst.get("yaw", {"deg": 0.0, "fdeg": 0})
		if dy > wy.deg: wy.deg = dy; wy.fdeg = i
		worst["yaw"] = wy
	var names: Array = BONES.duplicate()
	if worst.has("Sharps"): names.append("Sharps")
	for n in names:
		if not worst.has(n): continue
		var w: Dictionary = worst[n]
		var fa: Dictionary = frames[w.fdeg]
		check("%s never pops: worst turn per frame <= %.0f deg" % [n, MAX_DEG[n]], w.deg <= MAX_DEG[n],
			"%.1f deg at %.2f s (stage %s)" % [w.deg, fa.t, S.keys()[fa.stage]])
		var fc: Dictionary = frames[w.fcm]
		check("%s never jumps: worst move per frame <= %.0f cm (in his own frame)" % [n, MAX_CM], w.cm <= MAX_CM,
			"%.1f cm at %.2f s (stage %s)" % [w.cm, fc.t, S.keys()[fc.stage]])
	var fy: Dictionary = frames[worst.yaw.fdeg]
	check("his body never snaps round: root yaw <= %.0f deg a frame" % MAX_YAW_DEG, worst.yaw.deg <= MAX_YAW_DEG,
		"%.1f deg at %.2f s (stage %s)" % [worst.yaw.deg, fy.t, S.keys()[fy.stage]])
	# ---- jitter (vibration): the bone moving, then straight back, then forward again within a few frames, over the whole beat
	for n in ["Spine2", "Head", "RightHand", "LeftHand"]:
		var shakes := 0
		var last_rev := -100
		for i in range(2, frames.size()):
			var p0: Vector3 = (frames[i - 2].bones[n] as Transform3D).origin
			var p1: Vector3 = (frames[i - 1].bones[n] as Transform3D).origin
			var p2: Vector3 = (frames[i].bones[n] as Transform3D).origin
			var v0: Vector3 = p1 - p0
			var v1: Vector3 = p2 - p1
			if v0.length() < 0.004 or v1.length() < 0.004: continue     # under 4 mm a frame: no vote
			if v0.normalized().dot(v1.normalized()) < -0.3:
				if i - last_rev <= 3: shakes += 1                        # a second reversal within 0.1 s: a shake, not a gesture
				last_rev = i
		check("%s never shakes (back-and-forth within 0.1 s, >= 4 mm a frame)" % n, shakes == 0, "%d shakes" % shakes)
	# ---- he squares up to Lil Blunt while he presents the rifle
	var talk_frames := 0
	var off_chest := 0.0
	var off_head := 0.0
	for r in frames:
		if r.stage != S.SHARPS_TALK: continue
		talk_frames += 1
		var to_p: Vector3 = (r.player - r.pos) * Vector3(1, 0, 1)
		for n in ["Spine2", "Head"]:
			var fwd: Vector3 = (r.skb as Basis) * ((r.bones[n] as Transform3D).basis.orthonormalized() * face_local[n])
			fwd = Vector3(fwd.x, 0, fwd.z)
			var off: float = rad_to_deg(fwd.normalized().angle_to(to_p.normalized()))
			if n == "Spine2": off_chest = maxf(off_chest, off)
			else: off_head = maxf(off_head, off)
	print("   talk frames %d, chest off by up to %.1f deg, head %.1f deg" % [talk_frames, off_chest, off_head])
	check("while he presents the rifle his chest faces Lil Blunt (within %.0f deg)" % FACE_TOL_DEG, talk_frames > 0 and off_chest <= FACE_TOL_DEG, "%.1f deg" % off_chest)
	check("...and so does his head", talk_frames > 0 and off_head <= FACE_TOL_DEG, "%.1f deg" % off_head)
	print("EP2_RICH_JITTER: %s" % ("ALL PASS" if failed == 0 else "%d FAILED" % failed))
	get_tree().quit(failed)
