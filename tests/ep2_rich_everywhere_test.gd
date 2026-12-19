extends Node
## G2 (FIX THE SHIT 2, founder 2026-12-09: "Rich is still spastic"). F4 gated only the Sharps intro and F10 the dock carry. This gate
## records Rich on EVERY frame of the rest of his time in the town, on real frames (run with --fixed-fps 30):
##   work   - his own routine in the Armory (Ep2ArmoryBrain: the counter, the case, the rack, the gallery stair), Lil Blunt outside;
##   greet  - Lil Blunt walks in through the door to the counter (the brain's turn-and-greet reaction);
##   intro  - the Sharps intro (F4's beat, kept here so one gate holds every Rich frame in the town);
##   after  - released back to work with Lil Blunt standing in the shop.
## Bones are read through Ep2SpatialTap (the DRAWN pose after every modifier) in his skeleton's own frame, so his walk and turn cannot leak
## into a bone's delta; his root yaw is measured on its own. Fails on any bone over the F4 per-frame ceilings, any root snap, and any
## standing shake (back-and-forth within 0.1 s). Prints EP2_RICH_EVERYWHERE: N checks, M FAIL.
const TOWN := preload("res://src/episode2/chamber/gold_town.tscn")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const BONES := ["Hips", "Spine2", "Head", "LeftHand", "RightHand", "RightForeArm", "RightArm", "LeftForeArm", "LeftArm"]
const CEIL_DEG := {"Hips": 6.0, "Spine2": 8.0, "Head": 12.0, "LeftHand": 20.0, "RightHand": 20.0, "RightForeArm": 20.0, "RightArm": 15.0, "LeftArm": 15.0, "LeftForeArm": 20.0}
const CEIL_CM := {"Hips": 4.0, "Spine2": 5.0, "Head": 6.0, "LeftHand": 10.0, "RightHand": 10.0, "RightForeArm": 10.0, "RightArm": 4.0, "LeftArm": 4.0, "LeftForeArm": 10.0}
const MAX_YAW_DEG := 9.0
const PHASES := ["work", "greet", "intro", "after"]
## G2 round 2 (founder 2026-12-09: "the Armory, the Sharps lesson was never fixed"): the intro is held to the same per-frame ceilings and the
## same no-shake rule as every other phase. Until then it was exempt (F4's own gate, tests/ep2_rich_jitter_test, passed) and this gate only
## printed master's two defects: a 4.6 cm shoulder step at SHARPS_SETDOWN and a head reversal at SHARPS_BACK. Both now fail it.
## Diagnostics: RICH_TRACE=1 (every over-step), RICH_CHAIN=1 (the spine chain at an arm step), RICH_DUMP=1 (every set-down / talk / put-back
## frame: stage clock, clip, arm-solve weights, the pose-inertia layer's hold and offset).
## ROUND 2 (founder 2026-12-09: "the Armory, the Sharps lesson Was never fixed"): the intro is no longer exempt. Its bones and shakes are held
## to the same ceilings as every other Rich frame, and the RIFLE is gated too, because the defects he saw were the rifle's: on master the hands
## left it by up to 31 cm while it was seated on them, it vanished for a frame at the hand-over, and it whipped ~15 deg a frame up to port arms.
## Mutation-checked: fails on the pre-round-2 ep2_sharps_case.gd / ep2_pose_inertia.gd / ep2_armory_intro.gd, passes on the fix.
const RIFLE_STAGES := ["SHARPS_REACH", "SHARPS_TALK", "SHARPS_BACK"]
const RIFLE_CARRY_MIN_TILT := 25.0           # founder 2026-12-11 ("upright in front of his face"): carried between the case and his hand, the
                                             # Sharps is never more upright than port arms (30 deg off vertical); the old roll went to 8 deg, over his hat
const RIFLE_MAX_DEG := 12.0                  # the rifle's own turn a frame (in Rich's frame), held or carried
const RIFLE_MAX_CM := 6.0
const RIFLE_GRIP_CM := 5.0                   # its grip to his drawn right wrist while it is seated on his hand
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")

var checks := 0
var failed := 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok: failed += 1
	print(("  [PASS] " if ok else "  [FAIL] ") + label + ("  " + detail if detail != "" else ""))


func _ready() -> void:
	print("-- EP2 RICH EVERYWHERE (every Rich frame in the town, real frames)")
	var c: GoldTownChamber = TOWN.instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	var rich: Ep2TownFolk = c.get_rich()
	var brain: Ep2ArmoryBrain = c._rich_brain
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(rich.model) if rich != null else null
	check("Rich, his rig and his work brain are there", rich != null and sk != null and brain != null)
	if sk == null or brain == null:
		_end()
		return
	var tap: Ep2SpatialTap = Ep2SpatialFit.attach_tap(rich.model)
	var idx: Dictionary = {}
	for b in BONES: idx[b] = SOLVE._find(sk, b)
	if int(idx.Spine2) < 0: idx.Spine2 = SOLVE._find(sk, "Spine1")
	var door: Vector3 = brain.world("door")
	var outside: Vector3 = door + (door - brain.world("front_mid")).normalized() * 6.0
	outside.y = door.y
	var counter: Vector3 = Ep2GoldTown.local_to_world("Bldg_Armory", GoldTownChamber.ARMORY_SPOT)
	var worst: Dictionary = {}          # phase -> bone -> [deg, cm, at, why]
	var yaw_worst: Dictionary = {}
	var shakes: Dictionary = {}
	var frames: Dictionary = {}
	var prev: Dictionary = {}
	var hist: Dictionary = {}           # bone -> last 3 origins (standing shake)
	var prev_yaw: float = rich.rotation.y
	var prev_yaw_t: float = 0.0
	var prev_cap: int = -1
	var phase := "work"
	var t := 0.0
	var phase_t := 0.0
	var intro: Ep2ArmoryIntro = null
	var intro_started := false
	var chain_prev: Dictionary = {}
	var chain_prev_next: Dictionary = {}
	var case_node: Ep2SharpsCase = null
	var rifle_prev: Variant = null
	var rifle_frames := 0
	var rifle_gone: Array = []
	var carry_upright := [90.0, ""]   # the carried rifle's least tilt from vertical (deg), at
	var rifle_worst := [0.0, 0.0, "", "", 0.0, ""]   # deg, cm, at(deg), at(cm), grip cm, at(grip)
	c._player_pos = outside
	for f in 30 * 240:
		await get_tree().process_frame
		t += 1.0 / 30.0
		phase_t += 1.0 / 30.0
		# ---- the player's path through the phases
		match phase:
			"work":
				c._player_pos = outside
				if phase_t >= 50.0:
					phase = "greet"; phase_t = 0.0; prev.clear(); hist.clear()
			"greet":
				var k: float = clampf(phase_t / 8.0, 0.0, 1.0)
				c._player_pos = outside.lerp(counter, k)
				if phase_t >= 20.0:
					phase = "intro"; phase_t = 0.0; prev.clear(); hist.clear()
					c._player_pos = counter
					c._advance_to(GoldTownChamber.Beat.ARMORY)
					intro = c.get_intro()
					for n in c.find_children("*", "", true, false):
						if n is Ep2SharpsCase: case_node = n
			"intro":
				if intro != null and intro.is_busy(): intro_started = true
				if intro == null or (phase_t > 5.0 and intro_started and not intro.is_busy()) or (phase_t > 20.0 and not intro_started) or (intro.stage >= Ep2ArmoryIntro.Stage.GATLING_WALK and phase_t > 2.0) or phase_t > 100.0:
					phase = "after"; phase_t = 0.0; prev.clear(); hist.clear()
			"after":
				c._player_pos = counter + (brain.world("front_mid") - counter) * 0.5
				if phase_t >= 50.0:
					break
		if not rich.is_visible_in_tree() or tap.captures == prev_cap:
			continue
		prev_cap = tap.captures
		frames[phase] = int(frames.get(phase, 0)) + 1
		var why: String = "%s/%s/%s" % [brain.state, brain.spot, rich.current_clip()]
		if phase == "intro" and intro != null: why = "%s/%s" % [Ep2ArmoryIntro.Stage.keys()[intro.stage], rich.current_clip()]
		var inv: Transform3D = tap.skeleton_at_capture.affine_inverse()
		var unit: float = sk.global_basis.get_scale().y
		if not worst.has(phase): worst[phase] = {}
		if OS.has_environment("RICH_CHAIN"):
			var keep: Dictionary = {}
			for cb in ["Hips", "Spine", "Spine1", "Spine2", "RightShoulder", "Head"]:
				var ci: int = SOLVE._find(sk, cb)
				if ci >= 0: keep[cb] = inv * tap.world(ci)
			chain_prev_next = keep
		for b in BONES:
			if int(idx[b]) < 0: continue
			var xf: Transform3D = inv * tap.world(int(idx[b]))
			if prev.has(b):
				var p: Transform3D = prev[b]
				var dd: float = rad_to_deg(p.basis.orthonormalized().get_rotation_quaternion().angle_to(xf.basis.orthonormalized().get_rotation_quaternion()))
				var dc: float = p.origin.distance_to(xf.origin) * unit * 100.0
				if OS.has_environment("RICH_CHAIN") and b == "RightArm" and dc > 3.0:
					var line := "    CHAIN %.2f %s" % [t, why]
					for cb in ["Hips", "Spine", "Spine1", "Spine2", "RightShoulder"]:
						var ci: int = SOLVE._find(sk, cb)
						if ci < 0: continue
						var cx: Transform3D = inv * tap.world(ci)
						if chain_prev.has(cb):
							var cp: Transform3D = chain_prev[cb]
							line += " %s %.1fdeg/%.1fcm" % [cb, rad_to_deg(cp.basis.orthonormalized().get_rotation_quaternion().angle_to(cx.basis.orthonormalized().get_rotation_quaternion())), cp.origin.distance_to(cx.origin) * unit * 100.0]
					var pi: Node = sk.get_node_or_null("PoseInertia")
					line += " inertia=%s rot=%.1f" % [str(pi != null), rad_to_deg(angle_difference(prev_yaw, rich.rotation.y))]
					print(line)
				if OS.has_environment("RICH_TRACE") and (dc > 3.0 or dd > 8.0):
					var ap: AnimationPlayer = rich.anim_player()
					print("    TRACE %.2f %s %s %.1f deg %.1f cm anim=%s pos=%.2f/%.2f" % [t, why, b, dd, dc, ap.current_animation, ap.current_animation_position, ap.current_animation_length])
				var w: Array = worst[phase].get(b, [0.0, 0.0, 0.0, "", 0.0, ""])
				if dd > float(w[0]): w[0] = dd; w[2] = t; w[3] = why
				if dc > float(w[1]): w[1] = dc; w[4] = t; w[5] = why
				worst[phase][b] = w
			prev[b] = xf
			# standing shake: back-and-forth within 0.1 s, >= 4 mm a frame, while he is not walking
			if b in ["Spine2", "Head", "RightHand", "LeftHand"]:
				var hs: Array = hist.get(b, [])
				hs.append([xf.origin * unit, rich.is_walking(), f])
				if hs.size() > 3: hs.pop_front()
				hist[b] = hs
				if hs.size() == 3 and not hs[0][1] and not hs[2][1]:
					var v0: Vector3 = hs[1][0] - hs[0][0]
					var v1: Vector3 = hs[2][0] - hs[1][0]
					if v0.length() >= 0.004 and v1.length() >= 0.004 and v0.normalized().dot(v1.normalized()) < -0.3:
						var key: String = phase + ":" + b
						var last: int = int(shakes.get(key + "#last", -100))
						if f - last <= 3:
							shakes[key] = int(shakes.get(key, 0)) + 1
							if not shakes.has(key + "@"): shakes[key + "@"] = "%.2f s %s" % [t, why]
						shakes[key + "#last"] = f
		if OS.has_environment("RICH_DUMP") and ((phase == "intro" and intro != null and intro.stage in [Ep2ArmoryIntro.Stage.SHARPS_SETDOWN, Ep2ArmoryIntro.Stage.SHARPS_BACK, Ep2ArmoryIntro.Stage.SHARPS_TALK]) or (phase == "after" and int(frames.get("after", 0)) < 90)):
			var ikr: Ep2ArmIK = sk.get_node_or_null("CaseReachRight") as Ep2ArmIK
			var ap2: AnimationPlayer = rich.anim_player()
			var dl := "    DUMP %.2f %s st=%.2f anim=%s@%.2f spd=%.2f why=%s" % [t, Ep2ArmoryIntro.Stage.keys()[intro.stage] if intro != null else "-", intro.stage_time() if intro != null else -1.0, ap2.current_animation, ap2.current_animation_position, ap2.speed_scale, why]
			if ikr != null: dl += " rw=%.2f inf=%.1f lean=%.2f" % [ikr.reach_weight, ikr.influence, ikr.spine_lean]
			var pin: Ep2PoseInertia = sk.get_node_or_null("PoseInertia") as Ep2PoseInertia
			if pin != null: dl += " cut=%s own=%d off=%.1f@%s" % [str(pin.dbg_cut), pin.dbg_own, pin.dbg_off_deg, pin.dbg_off_bone]
			for cb in ["Spine1", "Spine2", "RightShoulder", "Head"]:
				var ci: int = SOLVE._find(sk, cb)
				if ci >= 0 and chain_prev.has(cb) and chain_prev_next.has(cb):
					var cp: Transform3D = chain_prev[cb]
					var cx: Transform3D = chain_prev_next[cb]
					dl += " %s %.1f/%.1f" % [cb, rad_to_deg(cp.basis.orthonormalized().get_rotation_quaternion().angle_to(cx.basis.orthonormalized().get_rotation_quaternion())), cp.origin.distance_to(cx.origin) * unit * 100.0]
			var hi: int = SOLVE._find(sk, "Head")
			if hi >= 0: dl += " headpos=%s" % str((inv * tap.world(hi)).origin * unit * 100.0)
			print(dl)
		chain_prev = chain_prev_next
		# ---- the rifle (round 2): always in sight while it is out, never whips, never leaves the hand it is seated on
		var stg: String = Ep2ArmoryIntro.Stage.keys()[intro.stage] if phase == "intro" and intro != null else ""
		if stg in RIFLE_STAGES:
			rifle_frames += 1
			var held: Node3D = rich.held_prop("Sharps")
			var gun: Node3D = held if held != null and held.is_visible_in_tree() else null
			var seated := gun != null
			if gun == null and case_node != null and case_node.rifle != null and case_node.rifle.is_visible_in_tree():
				gun = case_node.rifle
				seated = case_node._seat != Ep2SharpsCase.SEAT_NONE and case_node._seat_w >= 0.99
			if gun == null:
				if rifle_gone.size() < 4: rifle_gone.append("%.2f s %s" % [t, why])
				rifle_prev = null
			else:
				var gl: Transform3D = rich.global_transform.affine_inverse() * gun.global_transform
				if rifle_prev != null:
					var pg: Transform3D = rifle_prev
					var gd: float = rad_to_deg(pg.basis.orthonormalized().get_rotation_quaternion().angle_to(gl.basis.orthonormalized().get_rotation_quaternion()))
					var gc: float = pg.origin.distance_to(gl.origin) * 100.0
					if gd > float(rifle_worst[0]): rifle_worst[0] = gd; rifle_worst[2] = "%.2f s %s" % [t, why]
					if gc > float(rifle_worst[1]): rifle_worst[1] = gc; rifle_worst[3] = "%.2f s %s" % [t, why]
				rifle_prev = gl
				if gun == case_node.rifle if case_node != null else false:
					var tilt: float = rad_to_deg(acos(clampf(absf(gun.global_transform.basis.z.normalized().y), 0.0, 1.0)))
					if tilt < float(carry_upright[0]): carry_upright[0] = tilt; carry_upright[1] = "%.2f s %s" % [t, why]
				if seated and int(idx.RightHand) >= 0:
					var grip: float = (gun.global_transform * POSE.wrist_on_rifle("Right")).distance_to(tap.world(int(idx.RightHand)).origin) * 100.0
					if grip > float(rifle_worst[4]): rifle_worst[4] = grip; rifle_worst[5] = "%.2f s %s" % [t, why]
		else:
			rifle_prev = null
		# per 1/30 s frame: a frame with no skeleton capture is skipped above, so two captures can be 1.5-2 frames apart
		var dy: float = absf(rad_to_deg(angle_difference(prev_yaw, rich.rotation.y))) * (1.0 / 30.0) / maxf(t - prev_yaw_t, 1.0 / 30.0)
		if dy > float((yaw_worst.get(phase, [0.0, ""]) as Array)[0]): yaw_worst[phase] = [dy, "%.2f s %s" % [t, why]]
		prev_yaw = rich.rotation.y
		prev_yaw_t = t
	for ph in PHASES:
		check("%s: Rich drawn on real frames" % ph, int(frames.get(ph, 0)) > 120, "%d frames" % int(frames.get(ph, 0)))
		var over: Array = []
		var tops: Array = []
		for b in BONES:
			var w: Array = (worst.get(ph, {}) as Dictionary).get(b, [0.0, 0.0, 0.0, "", 0.0, ""])
			tops.append("%s %.1f/%.1f" % [b, w[0], w[1]])
			if float(w[0]) > float(CEIL_DEG[b]): over.append("%s %.1f deg at %.2f s (%s)" % [b, w[0], w[2], w[3]])
			if float(w[1]) > float(CEIL_CM[b]): over.append("%s %.1f cm at %.2f s (%s)" % [b, w[1], w[4], w[5]])
		check("%s: every bone under the F4 per-frame ceilings" % ph, over.is_empty(), str(over) if not over.is_empty() else ", ".join(tops))
		var yw: Array = yaw_worst.get(ph, [0.0, ""])
		check("%s: his body never snaps round (root yaw <= %d deg a frame)" % [ph, int(MAX_YAW_DEG)], float(yw[0]) <= MAX_YAW_DEG, "%.1f deg %s" % [yw[0], yw[1]])
		var sh: Array = []
		for b in ["Spine2", "Head", "RightHand", "LeftHand"]:
			if int(shakes.get(ph + ":" + b, 0)) > 0: sh.append("%s %d (first %s)" % [b, shakes[ph + ":" + b], shakes[ph + ":" + b + "@"]])
		check("%s: nothing shakes while he stands" % ph, sh.is_empty(), str(sh))
	check("intro: the Sharps lesson was recorded with the rifle out", rifle_frames > 300, "%d frames" % rifle_frames)
	check("intro: the rifle never vanishes while it is out", rifle_gone.is_empty(), str(rifle_gone))
	check("intro: the rifle never whips (<= %d deg and %d cm a frame)" % [int(RIFLE_MAX_DEG), int(RIFLE_MAX_CM)], float(rifle_worst[0]) <= RIFLE_MAX_DEG and float(rifle_worst[1]) <= RIFLE_MAX_CM, "%.1f deg at %s, %.1f cm at %s" % [rifle_worst[0], rifle_worst[2], rifle_worst[1], rifle_worst[3]])
	check("intro: the carried Sharps is never more upright than port arms (>= %d deg off vertical)" % int(RIFLE_CARRY_MIN_TILT), float(carry_upright[0]) >= RIFLE_CARRY_MIN_TILT, "%.1f deg at %s" % [carry_upright[0], carry_upright[1]])
	check("intro: his hand stays on the rifle seated on it (grip <= %d cm)" % int(RIFLE_GRIP_CM), float(rifle_worst[4]) <= RIFLE_GRIP_CM, "%.1f cm at %s" % [rifle_worst[4], rifle_worst[5]])
	_end()


func _end() -> void:
	print("EP2_RICH_EVERYWHERE: %d checks, %d FAIL" % [checks, failed])
	get_tree().quit(1 if failed > 0 else 0)
