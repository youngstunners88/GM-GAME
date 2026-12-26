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


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok:
		failures += 1
	print(("  PASS " if ok else "  FAIL ") + label + "  " + detail)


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


## His bare forearm, never a sleeve and never an even tube: one surface of his own skin picture, narrow in the bracer, swelling into muscle, with
## veins standing out of it.
func _same_skin(label: String, arm: MeshInstance3D) -> void:
	var m := arm.mesh.surface_get_material(0) as StandardMaterial3D
	check("%s is his bare muscled forearm, one surface (no sleeve, no cuff)" % label, arm.mesh.get_surface_count() == 1 and m == Ep2LilBluntArms.forearm_material()
		and m.albedo_texture != null and m.albedo_texture.resource_path == Ep2LilBluntArms.ARM_MAPS % "albedo" and arm.material_override == null
		and arm.get_surface_override_material(0) == null)
	var meta: Dictionary = arm.get_meta("arm_cut")
	var fore: float = float(meta["elbow"])
	var wide := PackedFloat32Array()
	var thin := PackedFloat32Array()
	wide.resize(12)
	thin.resize(12)
	thin.fill(INF)
	for v in arm.mesh.get_faces():
		var k: int = int(v.y / fore * 12.0)
		if v.y >= 0.0 and k < 12:
			var r: float = Vector2(v.x, v.z).length()
			wide[k] = maxf(wide[k], r)
			thin[k] = minf(thin[k], r)
	var belly := 0.0
	var relief := 0.0
	for k in 12:
		belly = maxf(belly, wide[k])
		relief = maxf(relief, wide[k] - thin[k])
	print("    %s: wrist %.3f, muscle %.3f, skin relief and depth %.3f" % [label, wide[0], belly, relief])
	check("%s swells from the bracer into muscle, no even tube" % label, belly >= wide[0] * 1.2)
	check("%s is not a smooth round pipe" % label, relief >= 0.02)


## The middle of a grown arm's last ring, in `top`'s space.
func hand_end(top: Node3D, arm: MeshInstance3D) -> Vector3:
	var meta: Dictionary = arm.get_meta("arm_cut")
	var e: Dictionary = Ep2BowView._elbow(meta["at"], meta["axis"], meta["bend"])
	return top.global_transform.affine_inverse() * (arm.global_transform * (Ep2BowView._ring_at(e, float(meta["len"]))[0] as Vector3))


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


## The bow in a real camera, at the ready, through the draw and aimed: the braced left arm enters from the bottom-left of the frame (its
## far end never on screen), and the drawing forearm, wherever the hand is, runs out of the frame on the RIGHT (never across to the left).
func _bow_in_camera() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1600, 900)
	add_child(vp)
	var cam := Camera3D.new()
	cam.fov = 75.0
	vp.add_child(cam)
	var bow: Node3D = Ep2BowView.make_founder()
	cam.add_child(bow)
	bow.scale = Vector3.ONE * Ep2Viewmodel.VM_SCALE * float(bow.get_meta("vm_scale", 1.0))
	var bad: Array = []
	for step in 11:
		var e: float = float(step) / 10.0
		var hip: Vector3 = Ep2Viewmodel.VM_HIP_POS + Vector3(bow.get_meta("hip_offset"))
		bow.position = hip.lerp(Vector3(bow.get_meta("ads_pos")), e)
		bow.rotation = Vector3(bow.get_meta("hip_rotation")).lerp(Vector3(bow.get_meta("ads_rotation")), e)
		Ep2BowView._pose_founder(bow, e, 1.0, 9.0, e)
		Ep2BowView.solve_arms(bow)
		for nm in ["GunHandLeft", "GunHand"]:
			for g in bow.find_children(nm, "Node3D", true, false):
				if not g.has_meta("his_own") or g is MeshInstance3D or not g.is_visible_in_tree():
					continue
				var arm := g.get_node_or_null("ForearmSkin") as MeshInstance3D
				if arm == null:
					continue
				var meta: Dictionary = arm.get_meta("arm_cut")
				var xf: Transform3D = cam.global_transform.affine_inverse() * arm.global_transform
				var far: Vector3 = xf * (Vector3(meta["at"]) + Vector3(meta["axis"]).normalized() * float(meta["len"]))
				var on_screen: bool = far.z < -cam.near and cam.is_position_in_frustum(cam.global_transform * far)
				var left_arm: bool = nm == "GunHandLeft"
				var exit_ok: bool = (far.x < 0.0) if left_arm else (far.x > 0.0)
				if on_screen or not exit_ok:
					bad.append("%s draw %.1f far end %s" % [nm, e, str(far)])
	check("bow in the camera: the left arm leaves the frame bottom-left, the drawing forearm leaves it on the right, at the ready and every 10%% of the draw %s" % str(bad), bad.is_empty())
	vp.queue_free()


func _ready() -> void:
	# The web build grows his arm before the streamed pack has downloaded: a map in there is null and crashes the engine.
	for path: String in [Ep2LilBluntArms.ARM_MAPS % "albedo", Ep2LilBluntArms.ARM_MAPS % "normal", Ep2LilBluntArms.ARM_MAPS % "height",
			Ep2LilBluntArms.STUB_MASK]:
		check("%s ships in the main pack" % path.get_file(), ResourceLoader.exists(path) and not path.begins_with("res://src/episode2/extras/"))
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
			# J16 (founder 2026-12-13, his archery video): the bow arm is straight and braced, the draw arm leaves the frame behind the hand;
			# nothing of either arm bends in view (the 12-13 branch bent both 53-90 degrees in front of the lens: "they bend in disarray")
			check("bow: %s is one straight arm, no elbow in view (bend %.0f deg)" % [nm, m["bend"]], float(m["bend"]) <= 8.0)
			_same_skin("bow: " + nm, mi)
		_bow_in_camera()
	else:
		print("  SKIP bow: the founder bow is not in this pack")
	# the Shipment push (both hands), as logans_lake builds them (Ep2PushArms, posed as on the rope: FIX THE SHIT 4 J16)
	if Ep2Extras.has(Ep2Extras.GUN_HAND):
		var arms := Ep2PushArms.new()
		arms.build()
		add_child(arms)
		var eye := Vector3(0, 1.62, 0)
		var yaw: float = PI * 0.5                                        # facing +x, as at the lake's cradle
		arms.pose(eye, yaw, [Vector3(0.62, 1.05, -0.20), Vector3(0.62, 1.05, 0.20)], Vector3.UP, true)
		_his_gloves("push", arms, 2)
		_no_cloth("push", arms)
		for g in arms.find_children("GunHand*", "Node3D", true, false):
			if not g.has_meta("his_own") or g is MeshInstance3D:
				continue
			var left: bool = str(g.name) == "GunHandLeft"
			var mi := g.get_node_or_null("ForearmSkin") as MeshInstance3D
			check("push: the %s arm is grown" % ("left" if left else "right"), mi != null and mi.has_meta("arm_cut"))
			if mi == null:
				continue
			var m: Dictionary = _measure(mi)
			print("    push %s along the forearm %.2f m (elbow %.2f), far end %.2f m off its line, elbow bent %.0f deg" % ["left" if left else "right", m["along"], m["elbow"], m["off"], m["bend"]])
			check("push: the %s arm stops running along the forearm at the elbow (was a 2.05 m pole)" % ("left" if left else "right"), float(m["along"]) < float(m["elbow"]) + 0.40)
			check("push: the %s elbow bends toward the shoulder (>= 40 deg)" % ("left" if left else "right"), float(m["bend"]) >= 40.0)
			var seg: Dictionary = arms.segments("left" if left else "right")
			var sh: Vector3 = Ep2PushArms.shoulder(eye, yaw, -1.0 if left else 1.0)
			check("push: the %s arm ends at his shoulder, not past it into the lens" % ("left" if left else "right"), not seg.is_empty()
				and (seg["upper"][1] as Vector3).distance_to(sh) < 0.01)
			var reach: float = hand_end(arms, mi).distance_to(sh)
			check("push: the %s arm's own skin ends at that shoulder" % ("left" if left else "right"), reach < 0.05, "%.3f m off" % reach)
			_same_skin("push: the %s arm" % ("left" if left else "right"), mi)
	else:
		print("  SKIP push: no gun hand in this pack")
	print("EP2_ARM_ELBOW: %s (%d checks, %d failures)" % ["ALL PASS" if failures == 0 and checks > 0 else "FAIL", checks, failures])
	get_tree().quit(1 if failures > 0 else 0)
