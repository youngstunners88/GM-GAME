extends Node
## Prints, for every clip and for the fades between clips, how far each knee sits ahead of (+) or behind (-) the hip-to-ankle line.
##   godot --headless --path . res://tools/ep2_shots/knee_probe.tscn
const POSE := preload("res://src/episode2/actors/ep2_armory_pose.gd")
const SOLVE := preload("res://src/episode2/actors/ep2_ranch_pose.gd")

func _ready() -> void:
	for row in [["Utah", Ep2Extras.UTAH, GoldTownChamber.UTAH2_HEIGHT], ["Rich", Ep2Extras.RICH, GoldTownChamber.RICH2_HEIGHT]]:
		var folk := Ep2TownFolk.new()
		folk.name = row[0]
		add_child(folk)
		folk.setup(row[1], row[2])
		POSE.install(folk)
		Ep2StrideWalk.install(folk, GoldTownChamber.RICH2_WALK if row[0] == "Rich" else GoldTownChamber.UTAH2_WALK, GoldTownChamber.ARMORY_STEP)
		if row[0] == "Rich": POSE.install_rifle(folk)
		var ap: AnimationPlayer = folk.anim_player()
		var sk: Skeleton3D = folk.model.find_children("*", "Skeleton3D", true, false)[0]
		print("== %s scale=%.4f rest %s" % [folk.name, sk.global_basis.get_scale().y, _rest(sk, folk)])
		for clip in ap.get_animation_list():
			ap.stop()
			ap.play(clip, 0.0)
			var n: int = 60
			var lo := [INF, INF]
			var hi := [-INF, -INF]
			for f in n:
				ap.seek(ap.get_animation(clip).length * f / n, true)
				ap.advance(0.0)
				sk.force_update_all_bone_transforms()
				for i in 2:
					var v: float = bend(sk, folk, ["Left", "Right"][i])
					lo[i] = minf(lo[i], v)
					hi[i] = maxf(hi[i], v)
			print("CLIP %-5s %-22s len=%.2f loop=%d L %+.1f..%+.1f  R %+.1f..%+.1f cm" % [folk.name, clip, ap.get_animation(clip).length, ap.get_animation(clip).loop_mode, lo[0], hi[0], lo[1], hi[1]])
		for pair in [["Idle", "GroundedWalk"], ["GroundedWalk", "Idle"], ["GroundedStairsUp", "GroundedWalk"], ["GroundedWalk", "GroundedStairsUp"], ["GroundedWalk", "GroundedStairsDown"], ["GroundedStairsDown", "GroundedWalk"], ["GroundedWalk", "Counter"], ["Carry", "GroundedCarry"], ["PickUp", "GroundedCarry"]]:
			if not ap.has_animation(pair[0]) or not ap.has_animation(pair[1]): continue
			var worst := INF
			for start in 12:
				ap.stop()
				ap.play(pair[0], 0.0)
				ap.advance(start / 12.0 * ap.get_animation(pair[0]).length)
				ap.play(pair[1], 0.25)
				for f in 12:
					ap.advance(1.0 / 30.0)
					sk.force_update_all_bone_transforms()
					for s in ["Left", "Right"]: worst = minf(worst, bend(sk, folk, s))
			print("FADE %-5s %s>%s worst %+.1f cm" % [folk.name, pair[0], pair[1], worst])
		folk.free()
	get_tree().quit()

func _rest(sk: Skeleton3D, folk: Node3D) -> String:
	for b in sk.get_bone_count(): sk.reset_bone_pose(b)
	sk.force_update_all_bone_transforms()
	var toes := ""
	for s in ["Left", "Right"]:
		var a: Vector3 = (sk.global_transform * sk.get_bone_global_pose(SOLVE._find(sk, s + "Foot"))).origin
		var t: int = SOLVE._find(sk, s + "ToeBase")
		if t >= 0: toes += " toe%s=%s" % [s[0], (folk.global_basis.inverse() * ((sk.global_transform * sk.get_bone_global_pose(t)).origin - a)).snapped(Vector3.ONE * 0.001)]
	return "L %+.1f R %+.1f cm%s" % [bend(sk, folk, "Left"), bend(sk, folk, "Right"), toes]

static func bend(sk: Skeleton3D, folk: Node3D, side: String) -> float:
	var h: Vector3 = (sk.global_transform * sk.get_bone_global_pose(SOLVE._find(sk, side + "UpLeg"))).origin
	var k: Vector3 = (sk.global_transform * sk.get_bone_global_pose(SOLVE._find(sk, side + "Leg"))).origin
	var a: Vector3 = (sk.global_transform * sk.get_bone_global_pose(SOLVE._find(sk, side + "Foot"))).origin
	var d: Vector3 = (a - h).normalized()
	var off: Vector3 = (k - h) - d * (k - h).dot(d)
	return off.dot(folk.global_basis.z) * 100.0
