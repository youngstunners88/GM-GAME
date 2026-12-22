extends Node
## F10 gate, the dock beat (founder 2026-12-06, FIX THE SHIT 1): run on REAL drawn frames (--fixed-fps 30) so the arm IK and the clips
## are what is measured.
##  1. Rich and Utah are on the dock together from the start of the last gate, waiting side by side.
##  2. Each faces the Shipment as it comes in.
##  3. They carry it together: BOTH hands each on their end's bail bar (palm centre within 2 cm, the spatial-fit measure), at one pace.
##  4. G4 (FIX THE SHIT 2, founder 2026-12-09, replaces F10's "THEN they speak"): they speak AS THEY TAKE HOLD - Rich's first word within
##     0.3 s of every palm landing on the bars, Utah after Rich, both while the crate is in their hands; then they let go and face Lil Blunt.
##  5. Rich's walk has no root snap; both replacement rigs keep their upper arms and forearms inside the F4 limits.
const RIVER := preload("res://src/episode2/chamber/river_cover.tscn")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const BONES := ["Hips", "Spine2", "Head", "LeftHand", "RightHand"]
const CEIL_DEG := {"Hips": 6.0, "Spine2": 8.0, "Head": 12.0, "LeftHand": 20.0, "RightHand": 20.0}
const CEIL_CM := {"Hips": 4.0, "Spine2": 5.0, "Head": 6.0, "LeftHand": 10.0, "RightHand": 10.0}
const MAX_YAW_DEG := 9.0
const FACE_TOL_DEG := 25.0
const ARM_LIMITS := {"LeftArm": [15.0, 4.0], "RightArm": [15.0, 4.0], "LeftForeArm": [20.0, 10.0], "RightForeArm": [20.0, 10.0]}
var failures: int = 0
var previous_arms: Dictionary = {}
var upper_peaks: Dictionary = {}
var upper_samples: Dictionary = {}



func check(label: String, ok: bool, detail: String = "") -> void:
	print("  [%s] %s %s" % ["PASS" if ok else "FAIL", label, detail])
	if not ok:
		failures += 1


func _facing_err(folk: Node3D, at: Vector3) -> float:
	var f: Vector3 = folk.global_basis.z
	var to: Vector3 = at - folk.global_position
	return rad_to_deg(Vector2(f.x, f.z).angle_to(Vector2(to.x, to.z))) if Vector2(to.x, to.z).length() > 0.2 else 0.0


func _ready() -> void:
	var st := Ep2ArmoryState.post_hideout()
	st.purchase_river_gear("btc")
	st.mark_day88_outflow_started()
	st.purchase_sniper("btc")
	st.purchase_sniper_ammo(10, "btc")
	var c: RiverCoverChamber = RIVER.instantiate() as RiverCoverChamber
	add_child(c)
	c.set_physics_process(false)
	c.debug_no_ranged = true
	c.bind_armory(st)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var rich: Ep2TownFolk = c.get_rich()
	var utah: Ep2TownFolk = c._utah
	if rich == null or utah == null or rich.model == null or utah.model == null:
		check("Rich and Utah are built with their rigs", false)
		_end()
		return
	# Warm prebuilds keep the same rigs. Simulate a cold prebuild by staging only
	# the base-pack models, then use the real gate entry with streamed assets available.
	c._refresh_hidden_dock_cast()
	check("warm dock keeps both replacement actors", c.get_rich() == rich and c._utah == utah
		and rich.model.scene_file_path == Ep2Extras.RICH and utah.model.scene_file_path == Ep2Extras.UTAH)
	c._visuals.remove_child(rich)
	c._visuals.remove_child(utah)
	rich.queue_free()
	utah.queue_free()
	c._build_rich(false)
	c._build_utah(false)
	var cold_rich: Ep2TownFolk = c.get_rich()
	var cold_utah: Ep2TownFolk = c._utah
	check("cold prebuild stages the two old models out of sight",
		not cold_rich.visible and not cold_utah.visible
		and cold_rich.model.scene_file_path != Ep2Extras.RICH and cold_utah.model.scene_file_path != Ep2Extras.UTAH)
	# the last gate begins (the dock run in river_cover_shot's "dock" mode): both come out together, the Shipment on its last stretch
	c._crate_s = c.river_s_of(RiverCoverChamber.DOCK_POINT) - 6.0
	c._gate = 2
	c._player_pos = RiverCoverChamber.OVERLOOKS[2]
	c._ground_y = c._player_pos.y
	c._rich_to_dock()
	rich = c.get_rich()
	utah = c._utah
	check("late assets replace both hidden fallbacks before the crew walks out", rich != cold_rich and utah != cold_utah
		and rich.model.scene_file_path == Ep2Extras.RICH and utah.model.scene_file_path == Ep2Extras.UTAH)
	check("the last gate begins: Rich AND Utah come out onto the dock together", rich.visible and utah.visible, "rich %s utah %s" % [rich.visible, utah.visible])
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(rich.model)
	var tap: Ep2SpatialTap = Ep2SpatialFit.attach_tap(rich.model)
	var utap: Ep2SpatialTap = Ep2SpatialFit.attach_tap(utah.model)
	var usk: Skeleton3D = Ep2SpatialFit.skeleton_of(utah.model)
	var idx: Dictionary = {}
	for b in BONES: idx[b] = SOLVE._find(sk, b)
	if int(idx.Spine2) < 0: idx.Spine2 = SOLVE._find(sk, "Spine1")
	var hand_bones: Dictionary = {"rich:Right": Ep2SpatialFit.hand_bone(sk, "Right"), "rich:Left": Ep2SpatialFit.hand_bone(sk, "Left"),
		"utah:Right": Ep2SpatialFit.hand_bone(usk, "Right"), "utah:Left": Ep2SpatialFit.hand_bone(usk, "Left")}
	var together_worst: float = 0.0
	var waited: int = 0
	var face_worst: Dictionary = {"rich": 0.0, "utah": 0.0}
	var palm_worst: float = 0.0
	var palm_frames: int = 0
	var palm_note: String = ""
	var rich_walked: float = 0.0
	var utah_walked: float = 0.0
	var prev_r: Vector3 = rich.global_position
	var prev_u: Vector3 = utah.global_position
	var carry_pace_worst: float = 0.0
	var crate_hid_at: float = -1.0
	var rich_line_at: float = -1.0
	var utah_line_at: float = -1.0
	var face_him_worst: float = 0.0
	var lines_prev: int = 0
	var prev_bones: Dictionary = {}
	var prev_yaw: float = rich.rotation.y
	var jump_deg: Dictionary = {}
	var jump_cm: Dictionary = {}
	var yaw_worst: float = 0.0
	var docked: bool = false
	var t: float = 0.0
	for f in 30 * 120:
		c.step(1.0 / 30.0)
		await get_tree().process_frame
		t += 1.0 / 30.0
		if not docked and t >= 6.0:                       # they have walked out and waited together; the dock approach is clear
			c._advance_to(RiverCoverChamber.Beat.DOCK)
			c._dock_t = 0.0
			c._utah_arrives()
			docked = true
		var crate: Node3D = c.get_crate()
		# 1 + 2: waiting together, each facing the Shipment
		if c.rich_state() == "watch" and c._utah_state == "crane" and c.hoist_state() in ["", "lower", "latch", "lift"]:
			waited += 1
			together_worst = maxf(together_worst, Vector2(rich.global_position.x - utah.global_position.x, rich.global_position.z - utah.global_position.z).length())
			if waited > 30:
				face_worst["rich"] = maxf(face_worst["rich"], _facing_err(rich, crate.global_position))
				face_worst["utah"] = maxf(face_worst["utah"], _facing_err(utah, crate.global_position))
		# 3: on the bars, both hands each, one pace
		var holding: bool = c.rich_state() == "carry" or (c.rich_state() == "lift" and c._carry_lift > 0.0) or (c.rich_state() == "set" and c._squat_t < float(Ep2LitterCarry.config.set.down_s))
		if holding and tap.captures > 0 and utap.captures > 0:
			palm_frames += 1
			for key in hand_bones:
				var who: String = str(key).get_slice(":", 0)
				var hand: String = str(key).get_slice(":", 1)
				var tp: Ep2SpatialTap = tap if who == "rich" else utap
				var folk: Ep2TownFolk = rich if who == "rich" else utah
				var palm: Vector3 = tp.world(int(hand_bones[key])) * c._palm_of(folk, who, hand)
				var miss: float = palm.distance_to(c._grip(-1.0 if who == "rich" else 1.0, hand))
				if miss > palm_worst: palm_note = "%s %s, %s %.2f s, %.1f m walked" % [who, hand, c.rich_state(), c._squat_t, c._carry_distance]
				palm_worst = maxf(palm_worst, miss)
			var dr: float = rich.global_position.distance_to(prev_r)
			var du: float = utah.global_position.distance_to(prev_u)
			rich_walked += dr
			utah_walked += du
			carry_pace_worst = maxf(carry_pace_worst, absf(dr - du))
		prev_r = rich.global_position
		prev_u = utah.global_position
		# 4: the lines after the carry
		if crate_hid_at < 0.0 and c._crate_carried and not crate.visible:
			crate_hid_at = t
		if c._lines_said != lines_prev:
			if c._lines_said == 1: rich_line_at = t
			if c._lines_said == 2: utah_line_at = t
			lines_prev = c._lines_said
		if c.rich_state() == "talk" and c._talk_t >= 3.2:     # let go, turned (release 0.7 s + the turn), before Rich goes in
			face_him_worst = maxf(face_him_worst, maxf(_facing_err(rich, c._player_pos), _facing_err(utah, c._player_pos)))
		# 5: Rich's bones in his own frame, frame to frame (the drawn pose after every modifier)
		if rich.visible and tap.captures > 0:
			var inv: Transform3D = tap.skeleton_at_capture.affine_inverse()
			var unit: float = sk.global_basis.get_scale().y
			for b in BONES:
				if int(idx[b]) < 0: continue
				var xf: Transform3D = inv * tap.world(int(idx[b]))
				if prev_bones.has(b):
					var pxf: Transform3D = prev_bones[b]
					var dd: float = rad_to_deg(pxf.basis.orthonormalized().get_rotation_quaternion().angle_to(xf.basis.orthonormalized().get_rotation_quaternion()))
					var dc: float = pxf.origin.distance_to(xf.origin) * unit * 100.0
					jump_deg[b] = maxf(float(jump_deg.get(b, 0.0)), dd)
					jump_cm[b] = maxf(float(jump_cm.get(b, 0.0)), dc)
					if OS.has_environment("DOCK_TRACE") and str(b).ends_with("Hand") and (dd > 20.0 or dc > 10.0):
						print(("    JUMP t=%.2f %s %.1f deg %.1f cm rich=%s hoist=%s beat=%s walking=%s" % [t, b, dd, dc, c.rich_state(), c.hoist_state(), c.get_beat_name(), rich.is_walking()]), " rw=", [c._ik_carry["richRight"].reach_weight if c._ik_carry.has("richRight") else -1, c._ik_carry["richLeft"].reach_weight if c._ik_carry.has("richLeft") else -1, c._carry_lift])
				prev_bones[b] = xf
			yaw_worst = maxf(yaw_worst, absf(rad_to_deg(angle_difference(prev_yaw, rich.rotation.y))))
			prev_yaw = rich.rotation.y
		_record_arms("Rich", rich, sk, tap, c, t)
		_record_arms("Utah", utah, usk, utap, c, t)
		if c.get_beat_name() == "DONE":
			break
	check("they wait side by side at the crane (within 2 m, %d frames)" % waited, waited > 30 and together_worst <= 2.0, "%.2f m apart" % together_worst)
	check("each faces the Shipment as it comes (within %d deg)" % int(FACE_TOL_DEG), face_worst["rich"] <= FACE_TOL_DEG and face_worst["utah"] <= FACE_TOL_DEG,
		"Rich %.1f, Utah %.1f deg" % [face_worst["rich"], face_worst["utah"]])
	check("they carry it with BOTH hands each: every palm on its bar within 2 cm, from the lift to the set-down (%d frames)" % palm_frames,
		palm_frames > 60 and palm_worst <= RiverCoverChamber.PALM_CONTACT, "worst %.1f cm (%s)" % [palm_worst * 100.0, palm_note])
	check("...at one pace (same distance walked, per frame within 2 cm)", absf(rich_walked - utah_walked) < 0.15 and carry_pace_worst < 0.02,
		"Rich %.2f m, Utah %.2f m, worst frame %.1f cm" % [rich_walked, utah_walked, carry_pace_worst * 100.0])
	var first_word: float = c.voice_rich_at - c.voice_contact_at
	check("G4: Rich speaks as they take hold: first word within 0.3 s of every palm on the bars", c.voice_contact_at >= 0.0 and first_word >= 0.0
		and first_word <= 0.3 and rich_line_at > 0.0 and (crate_hid_at < 0.0 or rich_line_at < crate_hid_at), "%.2f s after contact (dock %.1f s)" % [first_word, c.voice_contact_at])
	check("G4: ...Utah after Rich, both lines begun while they carry it (no wait for the door)", utah_line_at > rich_line_at and c.lines_while_carrying == 2,
		"Rich %.1f s, Utah %.1f s, crate in at %.1f s, %d of 2 in hand" % [rich_line_at, utah_line_at, crate_hid_at, c.lines_while_carrying])
	check("...then they let go and face Lil Blunt (within %d deg)" % int(FACE_TOL_DEG), face_him_worst <= FACE_TOL_DEG, "%.1f deg" % face_him_worst)
	var spastic: Array = []
	for b in BONES:
		if jump_deg.has(b) and (float(jump_deg[b]) > float(CEIL_DEG[b]) or float(jump_cm[b]) > float(CEIL_CM[b])):
			spastic.append("%s %.1f deg %.1f cm" % [b, jump_deg[b], jump_cm[b]])
	check("Rich's walk on the dock is not spastic: every bone under the F4 per-frame ceilings", spastic.is_empty(), str(spastic) if not spastic.is_empty() else str(jump_deg))
	check("...and his body never whips round (root yaw <= %d deg a frame)" % int(MAX_YAW_DEG), yaw_worst <= MAX_YAW_DEG, "%.1f deg" % yaw_worst)
	check("the beat completes (the Shipment is in, the run moves on)", c.get_beat_name() == "DONE" and c.crate_collected(), c.get_beat_name())
	check("the test sampled all eight arm bones", upper_peaks.size() == 8, str(upper_peaks.keys()))
	for key in upper_peaks:
		var b: String = str(key).get_slice(" ", 1)
		var p: Array = upper_peaks[key]
		var lim: Array = ARM_LIMITS[b]
		check("dock arms: " + key, p[0] <= lim[0] and p[1] <= lim[1] and int(upper_samples[key]) > 150, "%.2f deg (%s), %.2f cm (%s), %d frames" % [p[0], p[2], p[1], p[3], upper_samples[key]])
	_end()


func _record_arms(label: String, folk: Ep2TownFolk, bone_rig: Skeleton3D, bone_tap: Ep2SpatialTap, c: RiverCoverChamber, t: float) -> void:
	if not folk.visible or bone_tap.captures <= 0:
		return
	var inv := bone_tap.skeleton_at_capture.affine_inverse()
	var unit := bone_rig.global_basis.get_scale().y
	for b in ARM_LIMITS:
		var id := SOLVE._find(bone_rig, b)
		if id < 0:
			continue
		var key: String = label + " " + b
		var now := inv * bone_tap.world(id)
		if previous_arms.has(key):
			var prev: Transform3D = previous_arms[key]
			var deg := rad_to_deg(prev.basis.orthonormalized().get_rotation_quaternion().angle_to(now.basis.orthonormalized().get_rotation_quaternion()))
			var cm := prev.origin.distance_to(now.origin) * unit * 100.0
			var p: Array = upper_peaks.get(key, [0.0, 0.0, "", ""])
			if deg > float(p[0]):
				p[0] = deg
				p[2] = "%.2fs %s/%s %s %.3fs walking=%s" % [t, c.rich_state(), c._utah_state, folk.current_clip(), folk.anim_player().current_animation_position, folk.is_walking()]
			if cm > float(p[1]):
				p[1] = cm
				p[3] = "%.2fs %s/%s" % [t, c.rich_state(), c._utah_state]
			upper_peaks[key] = p
			upper_samples[key] = int(upper_samples.get(key, 0)) + 1
		previous_arms[key] = now


func _end() -> void:
	print("EP2_DAY88_DOCK: %s" % ("ALL PASS" if failures == 0 else "%d FAILED" % failures))
	get_tree().quit(0 if failures == 0 else 1)
