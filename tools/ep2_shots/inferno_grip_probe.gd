extends Node3D
## Finds how far each of Inferno's hands should be turned round his rifle, and where the elbow should point, for the least wrist bend.
##   godot --headless --path . res://tools/ep2_shots/inferno_grip_probe.tscn
## Prints the best few per hand for the carry and the shouldered aim: turn (rad), elbow direction, wrist bend and forearm twist (deg).
const POLES := [Vector3(1, 0, 0), Vector3(0.8, -0.6, 0), Vector3(0.8, 0.5, 0), Vector3(0.7, -0.5, -0.5), Vector3(0.7, 0.0, -0.7), Vector3(0.3, -0.95, 0), Vector3(0.3, -0.7, -0.6), Vector3(0.7, -0.5, 0.5)]


func _ready() -> void:
	var bull := Ep2Actor.new()
	add_child(bull)
	bull.setup(SmeltingFacilityChamber.BULL_RIG_MODEL, 2.4, 2.9, {}, [SmeltingFacilityChamber.BULL_IDLE])
	bull.idle_clip = SmeltingFacilityChamber.BULL_IDLE
	bull.play(bull.idle_clip, 1.0, 0.0)
	var hero := Ep2BullHero.dress(bull)
	bull.step(1.0 / 60.0)
	await get_tree().process_frame
	var hip: Ep2BullHipFire = hero.hip
	var sk: Skeleton3D = bull.skeleton
	hip.easy = 0.0
	hip.has_target = true
	hip.aim_target = bull.global_position + Vector3(0.0, 1.6, 12.0)
	for w in [0.0, 1.0]:
		hip.weight = w
		for right in [true, false]:
			var best: Array = []
			for i in 36:
				var turn: float = -PI + TAU * i / 36.0
				for q in POLES.size() * 4:
					var p: Vector3 = POLES[q % POLES.size()]
					var cant: float = 0.3 * int(q / POLES.size())
					var pole: Vector3 = p if not right else Vector3(-p.x, p.y, p.z)
					if right:
						Ep2BullHipFire.right_turn = Vector2(turn, turn)
						Ep2BullHipFire.right_cant = Vector2(cant, cant)
						Ep2BullHipFire.right_pole = [pole, pole]
					else:
						Ep2BullHipFire.left_turn = Vector2(turn, turn)
						Ep2BullHipFire.left_cant = Vector2(cant, cant)
						Ep2BullHipFire.left_pole = [pole, pole]
					best.append(_measure(sk, hip, right, turn, pole, cant))
			best.sort_custom(func(a, b): return a[0] < b[0])
			for n in 5:
				print("GRIP_PROBE %s %s score %.0f turn %.2f pole %s bend %.0f twist %.0f off %.1f cm cant %.1f" % (["carry" if w == 0.0 else "aim", "right" if right else "left"] + best[n]))
			if right:
				Ep2BullHipFire.right_turn = Vector2.ONE * best[0][1]
				Ep2BullHipFire.right_pole = [best[0][2], best[0][2]]
				Ep2BullHipFire.right_cant = Vector2.ONE * best[0][6]
	# --- at ease: his left hand round the wrist of the stock
	hip.weight = 0.0
	hip.has_target = false
	hip.easy = 1.0
	var stance: Array = []
	for i in 36:
		for pole in [Vector3(0.6, -0.8, -0.3), Vector3(0.3, -0.9, -0.5), Vector3(0.9, -0.5, 0.0), Vector3(0.8, -0.4, -0.5), Vector3(0.2, -0.6, -0.9)]:
			for cant in [-0.6, -0.3, 0.0, 0.3, 0.6]:
				Ep2BullHipFire.stance_turn = -PI + TAU * i / 36.0
				Ep2BullHipFire.stance_pole = pole
				Ep2BullHipFire.stance_cant = cant
				stance.append(_measure(sk, hip, false, Ep2BullHipFire.stance_turn, pole, absf(cant)) + [cant])
	stance.sort_custom(func(a, b): return a[0] < b[0])
	for n in 8:
		print("GRIP_PROBE at ease score %.0f turn %.2f pole %s bend %.0f twist %.0f off %.1f cm cant %.1f signed %.1f" % stance[n])
	get_tree().quit()


func _measure(sk: Skeleton3D, hip: Ep2BullHipFire, right: bool, turn: float, pole: Vector3, cant: float) -> Array:
	var side: String = "Right" if right else "Left"
	for s in ["Right", "Left"]:
		for b in ["Shoulder", "Arm", "ForeArm", "Hand"]:
			var i: int = sk.find_bone(s + b)
			sk.set_bone_pose_rotation(i, sk.get_bone_rest(i).basis.get_rotation_quaternion())
	hip._process_modification()
	var f: int = sk.find_bone(side + "ForeArm")
	var h: int = sk.find_bone(side + "Hand")
	var a: int = sk.find_bone(side + "Arm")
	var along: Vector3 = sk.get_bone_rest(h).origin.normalized()
	var off: Quaternion = sk.get_bone_pose_rotation(h) * sk.get_bone_rest(h).basis.get_rotation_quaternion().inverse()
	var bend: float = rad_to_deg((off * along).angle_to(along))
	var twist: float = rad_to_deg(absf(wrapf(2.0 * atan2(Vector3(off.x, off.y, off.z).dot(along), off.w), -PI, PI))) * 2.0
	var err: float = (hip.right_error if right else hip.left_error) * 100.0
	# an elbow behind the ribs or against them costs too
	var e: Vector3 = sk.global_transform * sk.get_bone_global_pose(f).origin
	var body: float = maxf(0.0, 0.42 - absf(e.x)) * 150.0 + maxf(0.0, e.y - (sk.global_transform * sk.get_bone_global_pose(a).origin).y) * 60.0
	return [bend + twist * 0.4 + err * 10.0 + body + cant * 25.0, turn, pole, bend, twist, err, cant]
