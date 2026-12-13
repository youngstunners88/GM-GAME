extends Node
## FIX THE SHIT 3 H11 (founder 2026-12-12: "I want Lil Blunt's arms to be proper when he hold the bow and arrow and when he pushes the
## shipment into the river. The poles on his arms are unacceptable."). The poles were grown sleeves that ran dead straight for 0.95-2.05 m
## from the glove: from his eye, a pole from the hand to the corner of the frame. Every grown arm of these two poses must now be a
## forearm that turns at an elbow: the sleeve reaches at most 0.40 m along the forearm's line past the elbow (the poles reached 0.6-1.75 m
## past where an elbow belongs), and the elbow bends by
## at least 40 degrees (the upper arm heads for the shoulder).
## 2026-12-13 founder lock (design/ep2/lil_blunt/HANDS_AND_ARMS_design.md): his ONE pair of gloves on every pose, no sleeves ever, his
## own forearm skin at his own thickness.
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


## Founder 2026-12-13: "lil Blunt has never had sleeves ever!! ... So just extend that text he already has" and "Why are you changing the
## texture and thickness and complexion". The grown arm is his own forearm skin in his glove's own material (Ep2LilBluntArms.skin_material:
## the gun hand's material with the baked forearm tile), and it is exactly as thick as the glove's forearm at the cut: no vertex nearer to
## or farther from the arm's centre line than the cut's radius (the first try flared the upper arm to 2.4x).
func _same_skin(label: String, arm: MeshInstance3D) -> void:
	var m := arm.mesh.surface_get_material(0) as StandardMaterial3D
	check("%s is his bare forearm skin, one surface (no sleeve, no cuff)" % label, arm.mesh.get_surface_count() == 1 and m == Ep2LilBluntArms.skin_material()
		and m.albedo_texture != null and m.albedo_texture.resource_path == Ep2LilBluntArms.SKIN_ALBEDO and arm.material_override == null
		and arm.get_surface_override_material(0) == null)
	var meta: Dictionary = arm.get_meta("arm_cut")
	var axis: Vector3 = (meta["axis"] as Vector3).normalized()
	var e: Dictionary = Ep2BowView._elbow(meta["at"], axis, meta["bend"])
	var centre: Array = []
	var d := 0.0
	while d <= float(meta["len"]) + 0.001:
		centre.append(Ep2BowView._ring_at(e, d)[0] if not e.is_empty() else Vector3(meta["at"]) + axis * d)
		d += 0.004
	var worst := 0.0
	var least := INF
	for v in arm.mesh.get_faces():
		var near := INF
		for c in centre:
			near = minf(near, v.distance_to(c))
		worst = maxf(worst, near)
		least = minf(least, near)
	print("    %s: radius %.3f..%.3f, the glove's forearm at the cut %.3f" % [label, least, worst, float(meta["r"])])
	check("%s keeps his forearm's thickness (no flare, no taper)" % label, worst <= float(meta["r"]) * 1.01 and least >= float(meta["r"]) * 0.93)


## No cloth anywhere on him: none of the materials of the old sleeves, the bow's own Tripo gloves or the build's grown pole.
func _no_cloth(label: String, top: Node) -> void:
	var bad: Array = []
	for mi in top.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		if mm.mesh == null or not mm.is_visible_in_tree():
			continue
		for i in mm.mesh.get_surface_count():
			var mat: Material = mm.mesh.surface_get_material(i)
			if mat != null and str(mat.resource_name) in ["ForearmCloth", "ForearmCuff", "SleeveCloth"]:
				bad.append("%s/%s" % [mm.name, mat.resource_name])
	check("%s wears no sleeve anywhere %s" % [label, str(bad)], bad.is_empty())


## His gloves are the guns' gloves: the gun hand's own mesh (or its mirror) and its own material resource, nothing re-tinted.
func _his_gloves(label: String, top: Node, want: int) -> void:
	var gun_mat: Material = null
	var src := (load(Ep2Extras.GUN_HAND) as PackedScene).instantiate()
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		gun_mat = (mi as MeshInstance3D).mesh.surface_get_material(0)
	src.free()
	var found: int = 0
	var same := true
	for n in top.find_children("GunHand*", "Node3D", true, false):
		if not n.has_meta("his_own") or n is MeshInstance3D:
			continue                                                      # the glove's own inner mesh is also called GunHand
		found += 1
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var mm := mi as MeshInstance3D
			if mm.name == "ForearmSkin":
				continue
			same = same and mm.mesh.surface_get_material(0) == gun_mat and mm.get_surface_override_material(0) == null and mm.material_override == null
	check("%s: %d of his gloves (the guns' gloves, untouched)" % [label, want], found == want and same)


func _ready() -> void:
	# the bow (both arms)
	if Ep2BowView.has_founder():
		var bow: Node3D = Ep2BowView.make_founder()
		add_child(bow)
		Ep2BowView.update(bow, 1.0, true)                                 # full draw: the string hand is out
		_his_gloves("bow", bow, 2)
		_no_cloth("bow", bow)
		check("bow: the bow's own Tripo string glove is gone", (bow.get_node("RightHand") as MeshInstance3D).mesh == null)
		for nm in ["GunHandLeft", "GunHand"]:
			var g: Node = null
			for n in bow.find_children(nm, "Node3D", true, false):
				if n.has_meta("his_own") and not (n is MeshInstance3D):
					g = n                          # the glove root (its inner mesh is unowned, so not matched)
			var mi := g.find_child("ForearmSkin", true, false) as MeshInstance3D if g != null else null
			if mi == null and g != null:
				mi = g.get_node_or_null("ForearmSkin") as MeshInstance3D
			check("bow: %s has his forearm grown" % nm, mi != null and mi.has_meta("arm_cut"))
			if mi == null or not mi.has_meta("arm_cut"):
				continue
			var m: Dictionary = _measure(mi)
			print("    %s along the forearm %.2f m (elbow %.2f), far end %.2f m off its line, elbow bent %.0f deg" % [nm, m["along"], m["elbow"], m["off"], m["bend"]])
			check("bow: %s turns at an elbow a forearm from the glove (<= 0.45; the poles ran 1-2 m straight)" % nm, float(m["elbow"]) <= 0.45)
			check("bow: %s bends at the elbow (>= 40 deg)" % nm, float(m["bend"]) >= 40.0)
			_same_skin("bow: " + nm, mi)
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
			var mi := hand.get_node_or_null("ForearmSkin") as MeshInstance3D
			var m: Dictionary = _measure(mi)
			print("    push %s along the forearm %.2f m (elbow %.2f), far end %.2f m off its line, elbow bent %.0f deg" % ["left" if left else "right", m["along"], m["elbow"], m["off"], m["bend"]])
			check("push: the %s arm stops running along the forearm at the elbow (was a 2.05 m pole)" % ("left" if left else "right"), float(m["along"]) < float(m["elbow"]) + 0.40)
			check("push: the %s elbow bends toward the shoulder (>= 40 deg)" % ("left" if left else "right"), float(m["bend"]) >= 40.0)
			check("push: the %s arm ends at his shoulder, not past it into the lens" % ("left" if left else "right"), float(m["far"]) < 0.95)
			_same_skin("push: the %s arm" % ("left" if left else "right"), mi)
			_no_cloth("push: the %s arm" % ("left" if left else "right"), hand)
	else:
		print("  SKIP push: no gun hand in this pack")
	print("EP2_ARM_ELBOW: %s (%d checks, %d failures)" % ["ALL PASS" if failures == 0 and checks > 0 else "FAIL", checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
