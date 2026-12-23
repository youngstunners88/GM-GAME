extends Node
## Rich's and Utah's legs as drawn: no knee ever bends backwards (every clip, every fade between clips, and a minute of their real work on
## both floors), the leg comes close to straight in each stride, planted boots stay where they land, stair boots land on the treads, and
## Utah walks at a brisk pace. The knee is measured as the shin's turn against the thigh from the model's own standing rest pose, so it is
## what the skin shows whatever the rig's joints are.
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")
const DT := 1.0 / 60.0
const BACK_LIMIT := -0.5            # degrees
var failed := 0
var rest_turn := {}                 # man -> side -> [thigh basis inverse, shin basis inverse]


func check(label: String, ok: bool, detail: String = "") -> void:
	if not ok: failed += 1
	print(("  [PASS] " if ok else "  [FAIL] ") + label + ("  " + detail if detail != "" else ""))


func _ready() -> void:
	print("-- EP2 TRUE KNEES")
	var c: GoldTownChamber = preload("res://src/episode2/chamber/gold_town.tscn").instantiate()
	add_child(c)
	c.setup(0, [], 0)
	await get_tree().process_frame
	c.process_mode = Node.PROCESS_MODE_DISABLED
	var men: Array = [c.get_utah(), c.get_rich()]
	for man in men: _clips(man)
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(men[0].model)
	_work(c, men, sk)
	print("EP2_TRUE_KNEES: ALL PASS" if failed == 0 else "EP2_TRUE_KNEES: %d FAIL" % failed)
	get_tree().quit(mini(failed, 1))


## Forward bend of the drawn knee in degrees (0 = the standing leg the model was made with).
func knee(man: Ep2TownFolk, sk: Skeleton3D, side: String) -> float:
	var t: int = SOLVE._find(sk, side + "UpLeg")
	var s: int = SOLVE._find(sk, side + "Leg")
	var thigh: Basis = sk.get_bone_global_pose(t).basis.orthonormalized() * sk.get_bone_global_rest(t).basis.orthonormalized().inverse()
	var shin: Basis = sk.get_bone_global_pose(s).basis.orthonormalized() * sk.get_bone_global_rest(s).basis.orthonormalized().inverse()
	var turn: Basis = thigh.inverse() * shin
	var down: Vector3 = turn * Vector3.DOWN
	return rad_to_deg(atan2(-down.z, -down.y))


func _clips(man: Ep2TownFolk) -> void:
	var ap: AnimationPlayer = man.anim_player()
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(man.model)
	var worst := INF
	var at := ""
	for clip in ap.get_animation_list():
		if clip == "RESET": continue
		ap.play(clip, 0.0)
		for f in 40:
			ap.seek(ap.get_animation(clip).length * f / 40.0, true)
			sk.force_update_all_bone_transforms()
			for side in ["Left", "Right"]:
				var k: float = knee(man, sk, side)
				if k < worst:
					worst = k
					at = "%s %s %.0f%%" % [clip, side, f / 0.4]
	check("%s: no knee bends backwards in any of his %d clips" % [man.name, ap.get_animation_list().size()], worst > BACK_LIMIT, "worst %.1f deg (%s)" % [worst, at])
	worst = INF
	var walks: Array = ["GroundedWalk", "GroundedCarry", "GroundedStairsUp", "GroundedStairsDown", "StairsUp"]
	for from in ap.get_animation_list():
		for to in ap.get_animation_list():
			if from == to or not (from in walks or to in walks): continue
			for start in 3:
				ap.play(from, 0.0)
				ap.seek(ap.get_animation(from).length * start / 3.0, true)
				ap.play(to, 0.25)
				for f in 5:
					ap.advance(0.05)
					sk.force_update_all_bone_transforms()
					for side in ["Left", "Right"]:
						var k: float = knee(man, sk, side)
						if k < worst:
							worst = k
							at = "%s > %s %s" % [from, to, side]
	check("%s: nor in any fade into or out of a walk" % man.name, worst > BACK_LIMIT, "worst %.1f deg (%s)" % [worst, at])
	ap.play("GroundedWalk", 0.0)
	var least := INF
	var most := -INF
	for f in 64:
		ap.seek(ap.get_animation("GroundedWalk").length * f / 64.0, true)
		sk.force_update_all_bone_transforms()
		least = minf(least, knee(man, sk, "Left"))
		most = maxf(most, knee(man, sk, "Left"))
	check("%s: his leg comes close to straight in each stride and folds in the swing (no crouch)" % man.name, least < 10.0 and most > 45.0 and most < 80.0, "%.0f to %.0f deg" % [least, most])


## Both brains at their work for 70 s, then the numbers of the walk itself.
func _work(c: GoldTownChamber, men: Array, _sk: Skeleton3D) -> void:
	var xf: Transform3D = Ep2GoldTown.building_xform(Ep2GoldTown.entry("Bldg_Armory"))
	var inv: Transform3D = xf.affine_inverse()
	var away: Vector3 = xf * Vector3(0, 0, 30)
	var brains: Array = [c._utah_brain, c._rich_brain]
	brains[0].direct("gallery_bench", "Idle")
	brains[1].direct("shelves", "Idle")
	var sent := [0, 0]
	var goals := [["gallery_bench", "kegs", "gallery_left", "door", "gallery_crates"], ["shelves", "counter_rich", "rack_back"]]
	for i in 2:
		var man: Ep2TownFolk = men[i]
		var sk: Skeleton3D = Ep2SpatialFit.skeleton_of(man.model)
		var ap: AnimationPlayer = man.anim_player()
		var points: Array = []
		for side in ["Left", "Right"]:
			var foot: int = SOLVE._find(sk, side + "Foot")
			var toe: int = SOLVE._find(sk, side + "ToeBase")
			var fr: Transform3D = sk.get_bone_global_rest(foot)
			var ball: Vector3 = sk.get_bone_global_rest(toe).origin
			points.append([foot, fr.affine_inverse() * Vector3(fr.origin.x, 0, fr.origin.z - 0.05), side])
			points.append([foot, fr.affine_inverse() * Vector3(ball.x, 0, ball.z), side])
		var track: Array = [[], [], [], []]      # each boot point: [height over what is under it, x, z] while he walks steadily
		var worst_knee := INF
		var slides: Array = []
		var sunk := 0.0
		var floated := 0.0
		var dist := 0.0
		var secs := 0.0
		var steady := 0.0
		for f in int(100.0 / DT):
			var before: Vector3 = man.position
			brains[i].step(DT, away)
			if brains[i].state == "work":
				sent[i] += 1
				if sent[i] >= goals[i].size() : break
				brains[i].direct(goals[i][sent[i]], "Idle")
			ap.advance(DT)
			man.force_update_transform()
			sk.force_update_all_bone_transforms()
			for side in ["Left", "Right"]: worst_knee = minf(worst_knee, knee(man, sk, side))
			var moved: float = Vector2(man.position.x - before.x, man.position.z - before.z).length()
			var stair: bool = "stairs" in man.current_clip()
			if moved > 0.0001 and not stair:
				dist += moved
				secs += DT
			var turning: bool = absf(wrapf(man.facing - man.rotation.y, -PI, PI)) > 0.03
			steady = steady + DT if moved > 0.0001 and not turning else 0.0
			var lowest := INF
			for k in 4:
				var w: Vector3 = sk.global_transform * sk.get_bone_global_pose(points[k][0]) * (points[k][1] as Vector3)
				var l: Vector3 = inv * w
				var ground: float = man.floor_y()      # on a tread; a centimetre of its edge is no tread yet
				if stair and l.z < Ep2ArmoryUpstairs.STAIR_Z.y and l.z > Ep2ArmoryUpstairs.STAIR_Z.x: ground = clampf(ceilf((Ep2ArmoryUpstairs.STAIR_Z.y - 0.01 - l.z) / GoldTownChamber.ARMORY_STEP.x), 0.0, float(Ep2ArmoryUpstairs.RISERS)) * GoldTownChamber.ARMORY_STEP.y
				elif stair: ground = 0.0 if l.z > -5.0 else 3.8
				var down: bool = absf(w.y - ground) < 0.006
				lowest = minf(lowest, absf(w.y - ground))
				if steady > 0.35: sunk = maxf(sunk, ground - w.y)
				track[k].append([down and steady > 0.35, w.x, w.z])
			if steady > 0.35: floated = maxf(floated, lowest)
		# planted = down for three frames either side: the frames where a boot is only just landing or leaving are not a stand
		for k in 4:
			for f in range(3, track[k].size() - 3):
				if range(f - 3, f + 4).all(func(n: int) -> bool: return track[k][n][0]):
					slides.append(Vector2(track[k][f][1] - track[k][f - 1][1], track[k][f][2] - track[k][f - 1][2]).length() * 100.0)
		slides.sort()
		var p95: float = slides[int(slides.size() * 0.95)] if slides.size() > 100 else INF
		check("%s: no knee bends backwards in his real work, both ways on the stair included" % man.name, worst_knee > BACK_LIMIT, "worst %.1f deg" % worst_knee)
		check("%s: a planted boot stays put" % man.name, p95 < 0.25, "95%% of %d planted frames move under %.2f cm" % [slides.size(), p95])
		check("%s: boots never sink through a floor or a tread" % man.name, sunk < 0.03, "%.1f cm" % (sunk * 100.0))
		check("%s: nor walk on air" % man.name, floated < 0.03, "%.1f cm" % (floated * 100.0))
		if i == 0:
			check("Utah went up and came down again", sent[0] >= 3, "%d of %d errands" % [sent[0], goals[0].size()])
			check("Utah walks briskly", dist / maxf(secs, 0.01) > 1.05 and brains[0].walk_speed >= 1.25, "%.2f m/s over every start, turn and stop" % (dist / maxf(secs, 0.01)))
