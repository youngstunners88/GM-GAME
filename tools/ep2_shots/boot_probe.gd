extends Node
## Prints the heel's and ball's height and world drift (cm) through one GroundedWalk cycle.
func _ready() -> void:
	var f := Ep2TownFolk.new()
	add_child(f)
	f.setup(Ep2Extras.UTAH, GoldTownChamber.UTAH2_HEIGHT)
	Ep2StrideWalk.install(f, 1.3, GoldTownChamber.ARMORY_STEP)
	var sk: Skeleton3D = f.model.find_children("*", "Skeleton3D", true, false)[0]
	var ap: AnimationPlayer = f.anim_player()
	var a: Animation = ap.get_animation("GroundedWalk")
	print("LEN %.3f loop %d model at %s" % [a.length, a.loop_mode, f.model.position])
	var foot: int = Ep2RanchPose._find(sk, "LeftFoot")
	var r: Transform3D = sk.get_bone_global_rest(foot)
	var ball: Vector3 = sk.get_bone_global_rest(Ep2RanchPose._find(sk, "LeftToeBase")).origin
	var last := [Vector3.ZERO, Vector3.ZERO]
	ap.play("GroundedWalk", 0.0)
	for k in 41:
		var t: float = a.length * k / 40.0
		ap.seek(fmod(t, a.length), true)
		sk.force_update_all_bone_transforms()
		var line := "P %.3f" % (k / 40.0)
		for i in 2:
			var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(foot) * (r.affine_inverse() * (Vector3(r.origin.x, 0, r.origin.z - 0.05) if i == 0 else Vector3(ball.x, 0, ball.z)))
			p.z += 1.3 * t
			line += "  %s y %+5.1f dz %+5.2f" % [["heel", "ball"][i], p.y * 100, (p.z - last[i].z) * 100]
			last[i] = p
		print(line)
	get_tree().quit()
