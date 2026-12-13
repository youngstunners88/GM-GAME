extends Node
## FIX THE SHIT 3 H11 (founder 2026-12-12: "I want Lil Blunt's arms to be proper when he hold the bow and arrow and when he pushes the
## shipment into the river. The poles on his arms are unacceptable."). The poles were grown sleeves that ran dead straight for 0.95-2.05 m
## from the glove: from his eye, a pole from the hand to the corner of the frame. Every grown arm of these two poses must now be a
## forearm that turns at an elbow: the sleeve reaches at most 0.40 m along the forearm's line past the elbow (the poles reached 0.6-1.75 m
## past where an elbow belongs), and the elbow bends by
## at least 40 degrees (the upper arm heads for the shoulder).
## Run: godot --headless res://tests/ep2_arm_elbow_test.tscn
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool) -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("  PASS " if ok else "  FAIL ") + label)


## Past the elbow + one turn, how far along the forearm's line the sleeve still reaches, and how far its far end leaves that line.
func _measure(mi: MeshInstance3D) -> Dictionary:
	var meta: Dictionary = mi.get_meta("arm_cut")
	var at: Vector3 = meta["at"]
	var axis: Vector3 = (meta["axis"] as Vector3).normalized()
	var along := 0.0
	var off_far := 0.0
	var far := 0.0
	for v in mi.mesh.get_faces():
		var d: Vector3 = v - at
		along = maxf(along, d.dot(axis))
		if d.length() > far:
			far = d.length()
			off_far = (d - axis * d.dot(axis)).length()
	return {"along": along, "off": off_far, "far": far, "elbow": float(meta["elbow"]), "bend": rad_to_deg(axis.angle_to(meta["to"] as Vector3))}


func _ready() -> void:
	# the bow (both arms)
	if Ep2BowView.has_founder():
		var bow: Node3D = Ep2BowView.make_founder()
		add_child(bow)
		for nm in ["BowForearm", "StringForearm"]:
			var mi := bow.find_child(nm, true, false) as MeshInstance3D
			check("bow: %s is grown" % nm, mi != null and mi.has_meta("arm_cut"))
			if mi == null or not mi.has_meta("arm_cut"):
				continue
			var m: Dictionary = _measure(mi)
			print("    %s along the forearm %.2f m (elbow %.2f), far end %.2f m off its line, elbow bent %.0f deg" % [nm, m["along"], m["elbow"], m["off"], m["bend"]])
			check("bow: %s stops running along the forearm at the elbow (no pole)" % nm, float(m["along"]) < float(m["elbow"]) + 0.40)
			check("bow: %s bends at the elbow (>= 40 deg)" % nm, float(m["bend"]) >= 40.0)
	else:
		print("  SKIP bow: the founder bow is not in this pack")
	# the Shipment push (both hands), as logans_lake builds them
	if Ep2Extras.has(Ep2Extras.GUN_HAND):
		var packed := load(Ep2Extras.GUN_HAND) as PackedScene
		var holder := Node3D.new()
		add_child(holder)
		for side in [-1.0, 1.0]:
			var left: bool = side < 0.0
			var hand: Node3D = Ep2ArmoryGunView.left_hand(packed) if left else packed.instantiate() as Node3D
			Ep2ArmoryGunView._regrip(hand, Vector3(-0.065, 0, side * 0.23), Vector3(-1, -0.40, side * 0.30), Vector3.UP, left)
			Ep2ArmoryGunView._add_sleeve(hand, left, 0.95, LogansLakeChamber.CARGO_SHOULDER * Vector3(1, 1, side))
			holder.add_child(hand)
			var mi := hand.find_child("ArmSleeve", true, false) as MeshInstance3D
			var m: Dictionary = _measure(mi)
			print("    push %s along the forearm %.2f m (elbow %.2f), far end %.2f m off its line, elbow bent %.0f deg" % ["left" if left else "right", m["along"], m["elbow"], m["off"], m["bend"]])
			check("push: the %s arm stops running along the forearm at the elbow (was a 2.05 m pole)" % ("left" if left else "right"), float(m["along"]) < float(m["elbow"]) + 0.40)
			check("push: the %s elbow bends toward the shoulder (>= 40 deg)" % ("left" if left else "right"), float(m["bend"]) >= 40.0)
			check("push: the %s arm ends at his shoulder, not past it into the lens" % ("left" if left else "right"), float(m["far"]) < 0.95)
	else:
		print("  SKIP push: no gun hand in this pack")
	print("EP2_ARM_ELBOW: %s (%d checks, %d failures)" % ["ALL PASS" if failures == 0 and checks > 0 else "FAIL", checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
