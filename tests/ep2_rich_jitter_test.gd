extends Node
## FIX THE SHIT F4 (founder 2026-12-06, image2: "Rich ... spastic as fuck"): the bone-jitter gate (skill ep2-bone-jitter-probe).
## The REAL armory intro (walk up to the counter, the lit case, the Sharps talk, the put-back) runs on real frames at a fixed 30 fps
## (run with --fixed-fps 30), and every frame records Rich's root yaw and his hips / chest / head / hands / rifle in his own frame.
## Fails on any per-frame pop (angle or position) and on a root yaw faster than a natural turn; checks he squares up to Lil Blunt
## (chest and head within 20 deg of the direction to him) while he presents the rifle, with an eased turn.

const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const LID_GAP_MIN_CM := 1.5
const BONES := ["Hips", "Spine2", "Head", "LeftHand", "RightHand", "RightForeArm", "RightArm"]
## Per-frame limits at 30 fps (the skill's starting numbers): a hand or the head may turn 8 deg a frame (240 deg/s), hips 5.
## A POP: a frame's turn/move SPIKE_K times the median of its four neighbours' and over the floor (smooth fast motion is not a pop).
const SPIKE_K := 3.0
const POP_FLOOR_DEG := 6.0
const POP_FLOOR_CM := 3.0
## CEILINGS at 30 fps, whatever the neighbours do (a hand at 10 cm a frame is 3 m/s, a flick no chill man makes; the body slower).
const CEIL_DEG := {"Hips": 6.0, "Spine2": 8.0, "Head": 12.0, "LeftHand": 20.0, "RightHand": 20.0, "RightForeArm": 20.0, "RightArm": 15.0, "Sharps": 20.0}
const CEIL_CM := {"Hips": 4.0, "Spine2": 5.0, "Head": 6.0, "LeftHand": 10.0, "RightHand": 10.0, "RightForeArm": 10.0, "RightArm": 4.0, "Sharps": 10.0}
const MAX_YAW_DEG := 9.0             # root yaw per frame (270 deg/s: a brisk but human turn; a snap is a whole turn in a frame)
const FACE_TOL_DEG := 20.0
const SETTLE_S := 1.5                # the turn from the case to Lil Blunt, eased, before the facing is judged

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
	if OS.get_environment("RICH_TRACKS") != "":
		var ap: AnimationPlayer = rich.anim_player()
		for an in ap.get_animation_list():
			var a: Animation = ap.get_animation(an)
			var hands: Array = []
			for ti in a.get_track_count():
				var tp: String = str(a.track_get_path(ti))
				if "Hand" in tp and not ("Thumb" in tp or "Index" in tp or "Middle" in tp or "Ring" in tp or "Pinky" in tp): hands.append(tp.get_slice(":", tp.get_slice_count(":") - 1) + "/" + str(a.track_get_type(ti)))
			print("TRACKS ", an, " len=%.2f n=%d hands=%s" % [a.length, a.get_track_count(), str(hands)])
		get_tree().quit(0)
		return
	var S := Ep2ArmoryIntro.Stage
	var case_rifle: Node3D = null
	for n in c.find_children("*", "Node3D", true, false):
		if n is Ep2SharpsCase: case_rifle = (n as Ep2SharpsCase).rifle
	# the rifle as DRAWN: sampled after every handler of his skeleton pass (the case seats its free rifle on the drawn hand there, and the
	# held one's bone attachment follows the bone there) - read after process_frame instead, the case rifle is still at its plan
	var drawn_gun := {}
	sk.skeleton_updated.connect(func() -> void:
		var g: Node3D = rich.held_prop("Sharps")
		if g == null or not g.is_visible_in_tree(): g = case_rifle if case_rifle != null and case_rifle.is_visible_in_tree() else null
		drawn_gun.clear()
		if g != null:
			drawn_gun["node"] = g.get_instance_id(); drawn_gun["c"] = _mesh_centre(g); drawn_gun["b"] = g.global_basis.orthonormalized(),
		CONNECT_DEFERRED)
	var back_take_worst: float = 0.0
	var back_take_n: int = 0
	var lid_gap_min: float = INF                 # founder 2026-12-10: his head / hat vs the open glass lid, cm
	var lid_gap_at: String = ""
	var lid_frames: int = 0
	var head_skin: PackedVector3Array = []       # his head's and hat's skin, head-bone frame (the brim reaches 19 cm round the bone)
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
		var rec := {"t": t, "stage": intro.stage, "st": intro.stage_time(), "yaw": rich.rotation.y, "cap": tap.captures, "pos": rich.global_position, "skb": tap.skeleton_at_capture.basis.orthonormalized(), "bones": {}}
		for b in BONES: rec.bones[b] = inv * tap.world(idx[b])
		# the ONE rifle the player sees, in WORLD space (it lies still in the case while he walks): in his hand, else the case's, so the
		# hand-over itself is measured - its mesh's centre, and its turn while the same node carries it
		if not drawn_gun.is_empty():
			rec["gun_node"] = drawn_gun["node"]
			rec["gun_c"] = drawn_gun["c"]
			rec["gun_b"] = drawn_gun["b"]
		rec["player"] = c._player_pos
		var iks := ""
		for ch in sk.get_children():
			if ch is Ep2ArmIK: iks += "%s%.2f/lean%.3f" % [(ch as Ep2ArmIK).side[0], float(ch.get("reach_weight")) if ch.get("reach_weight") != null and float(ch.get("reach_weight")) >= 0.0 else (ch as Ep2ArmIK).influence, (ch as Ep2ArmIK).lean_used]
		rec["ik"] = iks
		rec["clip"] = rich.current_clip() + "/" + str(rich.anim_player().current_animation) + "@%.3f" % (rich.anim_player().current_animation_position if rich.anim_player().is_playing() or rich.anim_player().current_animation != "" else -1.0)
		rec["unit"] = sk.global_basis.get_scale().y
		var pin: Node = sk.get_node_or_null("PoseInertia")
		if pin != null:
			var offs: PackedVector3Array = pin.get("_off")
			var worst: float = 0.0
			for o in offs: worst = maxf(worst, rad_to_deg(o.length()))
			rec["clip"] += " inertia=%.1fdeg/w%.2f" % [worst, float(pin.get("_omega"))]
		# the put-back's body is its own take (CaseBack; it was the lift take scrubbed at speed 0): what the skeleton holds must BE that take (a crossfade at speed 0 never
		# moved, and his body stood frozen in the held counter pose through the whole put-back, 3-6 deg off the take: measured 2026-12-10)
		if intro.stage == S.SHARPS_BACK:
			var apx: AnimationPlayer = rich.anim_player()
			var an: Animation = apx.get_animation(apx.current_animation) if apx.current_animation != "" else null
			var sbi: int = sk.find_bone("mixamorig_Spine1")
			if sbi < 0: sbi = sk.find_bone("mixamorig:Spine1")
			if an != null and sbi >= 0 and str(apx.current_animation) == "CaseBack" and intro.stage_time() > 0.5:      # past the fade-in
				for ti in an.get_track_count():
					if an.track_get_type(ti) == Animation.TYPE_ROTATION_3D and str(an.track_get_path(ti)).ends_with("Spine1"):
						var off: float = rad_to_deg(an.rotation_track_interpolate(ti, apx.current_animation_position).angle_to(sk.get_bone_pose_rotation(sbi)))
						back_take_worst = maxf(back_take_worst, off)
						back_take_n += 1
						rec["clip"] += " sp1_vs_take=%.1fdeg" % off
		# his head and his hat's crown against the glass lid as it stands (bent in for the grip his hat went through the open lid, and drawing
		# it shut swept its edge through his head: 0.0 cm, measured 2026-12-10 - Ep2ArmIK's keep-out caps his lean)
		var cs = c.get("_case")
		if cs != null and (intro.stage == S.SHARPS_REACH or intro.stage == S.SHARPS_BACK) and float(cs.lid_angle) > 0.01:
			if head_skin.is_empty():
				head_skin = Ep2SpatialFit.bone_local_points(rich.model, sk.get_bone_name(idx["Head"]), 0.5)
			var gap: float = _head_lid_cm(cs, tap.world(idx["Head"]), head_skin)
			lid_frames += 1
			if gap < lid_gap_min:
				lid_gap_min = gap
				lid_gap_at = "%s %.2f s, lid %.2f rad" % ["lift" if intro.stage == S.SHARPS_REACH else "put-back", intro.stage_time(), float(cs.lid_angle)]
		frames.append(rec)
		if intro.stage == S.SHARPS_BACK and intro.stage_time() > Ep2ArmoryIntro.BACK_S - 0.1: break
		if intro.stage >= S.GATLING_WALK: break
	var dump: String = OS.get_environment("RICH_DUMP")
	if dump != "":
		var fa := FileAccess.open(dump, FileAccess.WRITE)
		for r in frames:
			var line: String = "%.3f %s yaw=%.1f cap=%d clip=%s" % [r.t, S.keys()[r.stage], rad_to_deg(r.yaw), r.cap, r.get("clip", "")]
			for n in r.bones:
				var o: Vector3 = (r.bones[n] as Transform3D).origin * r.get("unit", 1.0)
				line += " %s=(%.3f,%.3f,%.3f)" % [n, o.x, o.y, o.z]
			if r.has("gun_c"): line += " gun=%s node=%d z=%s" % [str(r.gun_c), r.gun_node % 1000, str((r.gun_b as Basis).z.snapped(Vector3.ONE * 0.01))]
			line += " ik=%s" % r.get("ik", "")
			var rh: Basis = (r.bones["RightHand"] as Transform3D).basis.orthonormalized()
			line += " rhY=%s rhX=%s" % [str(rh.y.snapped(Vector3.ONE * 0.01)), str(rh.x.snapped(Vector3.ONE * 0.01))]
			var rf: Basis = (r.bones["RightForeArm"] as Transform3D).basis.orthonormalized()
			var ra: Basis = (r.bones["RightArm"] as Transform3D).basis.orthonormalized()
			line += " rfX=%s raX=%s" % [str(rf.x.snapped(Vector3.ONE * 0.01)), str(ra.x.snapped(Vector3.ONE * 0.01))]
			fa.store_line(line)
	check("the intro ran on real frames from the counter to the put-back", frames.size() > 30 * 8, "%d frames" % frames.size())
	check("his head and hat (their skin) stay clear of the open glass lid (>= %.1f cm, lift and put-back)" % LID_GAP_MIN_CM, lid_frames > 20 and lid_gap_min >= LID_GAP_MIN_CM,
		"%d frames with the lid open, nearest %.1f cm (%s)" % [lid_frames, lid_gap_min, lid_gap_at])
	check("the put-back body follows its take (CaseBack, not a frozen pose)", back_take_n > 30 and back_take_worst < 1.0, "%d frames, worst %.2f deg off the take" % [back_take_n, back_take_worst])
	# ---- per-frame deltas, per bone (and the rifle in world space), then POPS: a frame whose turn or move is several times its
	# neighbours' (the skill's definition - a snap, a flip, a cut), over a small floor; and a hard ceiling no motion of his may pass
	var series := {}                    # key -> {"deg": [], "cm": []} indexed by frame (index 0 unused)
	var yaw_worst := {"deg": 0.0, "fdeg": 0}
	for i in range(1, frames.size()):
		var a: Dictionary = frames[i - 1]
		var b: Dictionary = frames[i]
		var keys: Array = BONES.duplicate()
		keys.append("Sharps")
		for n in keys:
			if not series.has(n): series[n] = {"deg": [0.0], "cm": [0.0]}
			var deg := 0.0
			var cm := 0.0
			if n == "Sharps":
				if a.has("gun_c") and b.has("gun_c"):
					cm = (a.gun_c as Vector3).distance_to(b.gun_c) * 100.0
					if a.gun_node == b.gun_node: deg = rad_to_deg((a.gun_b as Basis).get_rotation_quaternion().angle_to((b.gun_b as Basis).get_rotation_quaternion()))
			else:
				var A: Transform3D = a.bones[n]
				var B: Transform3D = b.bones[n]
				deg = rad_to_deg(A.basis.orthonormalized().get_rotation_quaternion().angle_to(B.basis.orthonormalized().get_rotation_quaternion()))
				cm = A.origin.distance_to(B.origin) * 100.0
			series[n].deg.append(deg)
			series[n].cm.append(cm)
		var dy: float = rad_to_deg(absf(wrapf(b.yaw - a.yaw, -PI, PI)))
		if dy > yaw_worst.deg: yaw_worst = {"deg": dy, "fdeg": i}
	var worst := {"yaw": yaw_worst}
	for n in series:
		for kind in ["deg", "cm"]:
			var arr: Array = series[n][kind]
			var floor_v: float = POP_FLOOR_DEG if kind == "deg" else POP_FLOOR_CM
			var ceil_v: float = (CEIL_DEG if kind == "deg" else CEIL_CM).get(n, 1e9)
			var pop_at := -1
			var pop_v := 0.0
			var top_at := 0
			for i in range(1, arr.size()):
				if arr[i] > float(arr[top_at]): top_at = i
				var nb: Array = []
				for j in [i - 2, i - 1, i + 1, i + 2]:
					if j >= 1 and j < arr.size(): nb.append(arr[j])
				nb.sort()
				var med: float = (float(nb[(nb.size() - 1) / 2]) + float(nb[nb.size() / 2])) * 0.5 if not nb.is_empty() else 0.0
				if float(arr[i]) > floor_v and float(arr[i]) > SPIKE_K * med and float(arr[i]) - med > pop_v:
					pop_v = float(arr[i]) - med
					pop_at = i
			var unit: String = "deg" if kind == "deg" else "cm"
			if pop_at >= 0:
				var fp: Dictionary = frames[pop_at]
				check("%s never pops (%s): no frame %.1fx its neighbours over %.0f %s" % [n, unit, SPIKE_K, floor_v, unit], false,
					"%.1f %s over neighbours at %.2f s (stage %s +%.2f s)" % [pop_v, unit, fp.t, S.keys()[fp.stage], float(fp.get("st", 0.0))])
			else:
				check("%s never pops (%s): no frame %.1fx its neighbours over %.0f %s" % [n, unit, SPIKE_K, floor_v, unit], true)
			var ft: Dictionary = frames[top_at]
			check("%s stays under %.0f %s a frame" % [n, ceil_v, unit], float(arr[top_at]) <= ceil_v,
				"worst %.1f at %.2f s (stage %s +%.2f s)" % [float(arr[top_at]), ft.t, S.keys()[ft.stage], float(ft.get("st", 0.0))])
	var fy: Dictionary = frames[maxi(worst.yaw.fdeg, 0)]
	check("his body never snaps round: root yaw <= %.0f deg a frame" % MAX_YAW_DEG, worst.yaw.deg <= MAX_YAW_DEG,
		"%.1f deg at %.2f s (stage %s)" % [worst.yaw.deg, fy.t, S.keys()[fy.stage]])
	# ---- jitter (vibration): the bone moving, then straight back, then forward again within a few frames, while he stands at the case
	# (the walk's own gait reverses at every footfall; the founder's "spastic" is the standing beat)
	for n in ["Spine2", "Head", "RightHand", "LeftHand"]:
		var shakes := 0
		var last_rev := -100
		for i in range(2, frames.size()):
			if frames[i].stage == S.RICH_WALK or frames[i - 2].stage == S.RICH_WALK: continue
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
	var talk_t0: float = -1.0
	var off_chest := 0.0
	var off_head := 0.0
	for r in frames:
		if r.stage != S.SHARPS_TALK: continue
		if talk_t0 < 0.0: talk_t0 = r.t
		if r.t - talk_t0 < SETTLE_S: continue          # he turns from the case to Lil Blunt first (an eased turn, not a snap)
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


## World centre of every mesh under `n` (the rifle's visible body, whatever its node's own origin).
func _mesh_centre(n: Node3D) -> Vector3:
	var acc := Vector3.ZERO
	var k := 0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		if mi.mesh == null: continue
		acc += mi.global_transform * mi.get_aabb().get_center()
		k += 1
	return acc / float(k) if k > 0 else n.global_position


## How near his head and hat (their real skin, `skin` in the head bone's frame) are to the case's glass lid as it stands, cm (0 = in it):
## the lid's slab in its own frame (build_armory2.py: 2.35..2.85 across, 1.4 cm thick, 1.7 m long, hinged on the far edge).
func _head_lid_cm(cs: Object, head: Transform3D, skin: PackedVector3Array) -> float:
	var hinge: Vector3 = cs.get("_hinge")
	var to_b: Transform3D = (cs.get("_xf") as Transform3D).affine_inverse()
	var lid_inv: Transform3D = (Transform3D(Basis(Vector3(0, 0, 1), -float(cs.get("lid_angle"))), hinge) * Transform3D(Basis.IDENTITY, -hinge)).affine_inverse()
	var cz: float = Ep2SharpsCase.CASE_CENTRE.z
	var lo := Vector3(Ep2SharpsCase.LID_NEAR_X, hinge.y - 0.014, cz - 0.85)
	var hi := Vector3(hinge.x, hinge.y, cz + 0.85)
	var best: float = INF
	var step: int = maxi(1, skin.size() / 800)
	for i in range(0, skin.size(), step):
		var l: Vector3 = lid_inv * (to_b * (head * skin[i]))
		best = minf(best, (l - l.clamp(lo, hi)).length())
	return best * 100.0
