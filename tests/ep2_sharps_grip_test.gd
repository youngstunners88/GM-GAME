extends Node
## Lil Blunt's hands on the Sharps, measured: the gloves are the Borchardt's size, the right fist is round the wrist of the stock with its
## first finger at the trigger, the left palm is under the fore-end, both leaf medallions face his eye, and each arm leaves the frame on
## its own side on a slant. Positions are the hip hold in his camera (16:9, 75 degrees).
## Run: godot --headless --path . res://tests/ep2_sharps_grip_test.tscn -> "EP2_SHARPS_GRIP: ALL PASS"
const ASPECT := 16.0 / 9.0
const FOV := 75.0
## Measured on sharps_scoped.glb, in its own frame: the centre line of the wrist and of the fore-end, and the trigger.
const WRIST := [Vector3(0.0, -0.105, -0.28), Vector3(0.0, -0.045, -0.16)]
const FORE := [Vector3(0.0, -0.028, 0.06), Vector3(0.0, -0.022, 0.28)]
const TRIGGER := Vector3(0.0, -0.12, -0.13)
## The leaf medallion's centre and face on the glove, and the first finger's last joint (tip end), in the glove's own frame (right hand).
const MEDALLION := Vector3(0.195, 0.255, 0.12)
const MEDALLION_FACE := Vector3(0.0, 0.0, 1.0)
const THUMB_PAD := Vector3(-0.12, 0.34, 0.049)
const FINGER := [Vector3(-0.12, 0.37, -0.03), Vector3(-0.23, 0.377, -0.03)]
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok:
		failures += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "  ", detail)


func _to_segment(p: Vector3, a: Vector3, b: Vector3) -> float:
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b))


## The view placed in his camera exactly as Ep2Viewmodel carries it at the hip.
func _held(id: String) -> Node3D:
	var view: Node3D = Ep2ArmoryGunView.make(id)
	add_child(view)
	view.rotation = view.get_meta("hip_rotation")
	view.position = Ep2Viewmodel.VM_HIP_POS + Vector3(view.get_meta("hip_offset"))
	view.scale = Vector3.ONE * Ep2Viewmodel.VM_SCALE * float(view.get_meta("vm_scale", 1.0))
	return view


## A strong forearm, not a pole: it swells well past the wrist's thickness and draws in again at the elbow, and its veins stand out of it.
func _muscle(side: String, arm: MeshInstance3D, meta: Dictionary) -> void:
	var at: Vector3 = meta["at"]
	var axis: Vector3 = Vector3(meta["axis"]).normalized()
	var wide := PackedFloat32Array()
	wide.resize(18)
	for v in arm.mesh.get_faces():
		var along: float = (v - at).dot(axis)
		var k: int = clampi(int(along / float(meta["len"]) * 18.0), 0, 17)
		wide[k] = maxf(wide[k], (v - at - axis * along).length())
	var belly := 0.0
	for w in wide:
		belly = maxf(belly, w)
	check("the %s forearm swells from the wrist to the muscle and in again to the elbow" % side, belly >= wide[1] * 1.45 and wide[13] <= belly * 0.93,
		"wrist %.3f, muscle %.3f, elbow %.3f" % [wide[1], belly, wide[13]])


## The glove's own arm stub is gone and nothing but it: the bracer's leather rim is still there all the way round.
func _bracer_whole(side: String, hand: Node3D, left: bool) -> void:
	var source := (load(Ep2Extras.GUN_HAND) as PackedScene).instantiate()
	var before: int = (source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.get_faces().size() / 3
	source.free()
	var fist: Node3D = Ep2LilBluntArms.glove(left)
	if left:
		Ep2LilBluntArms.support_fist(fist, true)
	else:
		Ep2LilBluntArms.trigger_fist(fist, false)
	before = 0
	for n in fist.find_children("*", "MeshInstance3D", true, false):
		before += (n as MeshInstance3D).mesh.get_faces().size() / 3            # the clean fist, before its arm is cut
	fist.free()
	var after: int = int(hand.get_meta("thumb_faces_cut", 0))
	var past: float = -INF
	var out: Vector3 = Ep2ArmoryGunView._side(Ep2LilBluntArms.MOUTH_OUT, left).normalized()
	for n in hand.find_children("*", "MeshInstance3D", true, false):
		if n.name == &"ForearmSkin":
			continue
		var faces: PackedVector3Array = (n as MeshInstance3D).mesh.get_faces()
		after += faces.size() / 3
		for v in faces:
			past = maxf(past, (v - Ep2LilBluntArms.mouth(left)).dot(out))
	check("the %s bracer keeps its rim and loses the old arm stub" % side, before - after >= 1400 and before - after <= 1750 and past < 0.08,
		"%d of %d triangles cut, the farthest left is %.3f past the mouth" % [before - after, before, past])


## The share of a glove's faces that lie across the top of the barrel (left) or of the stock's wrist (right).
func _over_the_top(hand: Node3D, gun: Node3D, left: bool) -> float:
	var n := 0
	var over := 0
	for mi: MeshInstance3D in hand.find_children("*", "MeshInstance3D", true, false):
		if mi.name == &"ForearmSkin":
			continue
		var to_gun: Transform3D = gun.global_transform.affine_inverse() * mi.global_transform
		var f: PackedVector3Array = mi.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var p: Vector3 = to_gun * ((f[i] + f[i + 1] + f[i + 2]) / 3.0)
			n += 1
			over += int(absf(p.x) < 0.02 and p.y > (0.0 if left else lerpf(WRIST[0].y, WRIST[1].y, inverse_lerp(WRIST[0].z, WRIST[1].z, p.z)) + 0.03))
	return float(over) / n


func _screen(p: Vector3) -> Vector2:
	var t: float = tan(deg_to_rad(FOV * 0.5))
	return Vector2(p.x / -p.z / t / ASPECT, p.y / -p.z / t)


func _ready() -> void:
	if not (Ep2ArmoryGunView.meshy(Ep2ArmoryState.BUFF) and Ep2Extras.has(Ep2Extras.GUN_HAND)):
		check("the Sharps and his gloves are in the pack", false)
		_done()
		return
	var pistol: Node3D = _held(Ep2ArmoryState.BORCH)
	var sharps: Node3D = _held(Ep2ArmoryState.BUFF)
	var his: Node3D = pistol.get_node("Hands/GunHand")
	var gun: Node3D = sharps.get_node("Gun")
	var size: float = his.global_basis.get_scale().x
	for left in [false, true]:
		var side: String = "left" if left else "right"
		var hand: Node3D = sharps.get_node("Hands/GunHandLeft" if left else "Hands/GunHand")
		var ratio: float = hand.global_basis.get_scale().x / size
		check("the %s glove is the Borchardt's size" % side, absf(ratio - 1.0) < 0.02, "%.2f of it" % ratio)
		var line: Array = FORE if left else WRIST
		var fist: Vector3 = hand.global_transform * Ep2ArmoryGunView._side(Ep2ArmoryGunView.HAND_FIST, left)
		# in centimetres of his own hand: a smaller glove does not make a gap smaller
		var gap: float = _to_segment(fist, gun.global_transform * line[0], gun.global_transform * line[1]) / hand.global_basis.get_scale().x * 100.0
		check("the %s fist is closed round the %s" % [side, "fore-end" if left else "wrist of the stock"], gap <= 5.5, "palm centre %.1f cm from the wood's centre" % gap)
		# Check each pad in rifle space so camera angle cannot disguise a thumb over the barrel.
		var pad := gun.to_local(hand.to_global(Ep2LilBluntArms.sharps_thumb(Ep2ArmoryGunView._side(THUMB_PAD, left), left)))
		var wood := Geometry3D.get_closest_point_to_segment(pad, line[0], line[1])
		var lateral := pad.x if left else -pad.x
		check("the %s thumb rests alongside the wood" % side, lateral > 0.025 and lateral < 0.065 and absf(pad.y - wood.y) < 0.024, str(pad))
		var over := _over_the_top(hand, gun, left)
		check("nothing of the %s glove lies over the top of the rifle" % side, over < 0.02, "%.3f of its faces" % over)
		var face: Vector3 = (hand.global_basis * Ep2ArmoryGunView._side(MEDALLION_FACE, left)).normalized()
		var leaf: Vector3 = hand.global_transform * Ep2ArmoryGunView._side(MEDALLION, left)
		var turned: float = rad_to_deg(face.angle_to(-leaf))
		var at: Vector2 = _screen(leaf)
		check("the %s bracer shows him its leaf medallion" % side, turned <= 65.0 and absf(at.x) < 0.97 and absf(at.y) < 0.97, "turned %.0f degrees from his eye, on screen at %s" % [turned, at])
		var arm := hand.get_node("ForearmSkin") as MeshInstance3D
		var meta: Dictionary = arm.get_meta("arm_cut")
		var cut: Vector3 = arm.global_transform * (Vector3(meta["at"]) + Vector3(meta["axis"]).normalized() * 0.25)
		var a: Vector2 = _screen(fist)
		var run: Vector2 = (_screen(cut) - a) * Vector2(ASPECT, 1.0)
		var slant: float = rad_to_deg(atan2(-run.x if left else run.x, -run.y))
		check("the %s arm slants to its own side, no upright column" % side, slant >= 30.0 and slant <= 100.0, "%.0f degrees from upright" % slant)
		var end: Vector3 = arm.global_transform * (Vector3(meta["at"]) + Vector3(meta["axis"]).normalized() * float(meta["len"]))
		var seen: bool = end.z < -0.05 and absf(_screen(end).x) < 1.0 and absf(_screen(end).y) < 1.0
		check("the %s arm has no end in view" % side, not seen)
		_muscle(side, arm, meta)
		_bracer_whole(side, hand, left)
		if not left:
			var near_far: float = (his.global_transform * Ep2ArmoryGunView.HAND_FIST).length() / fist.length() * ratio
			check("the right glove looks the Borchardt's size from his eye", absf(near_far - 1.0) <= 0.12, "%.2f of it" % near_far)
			var near: float = _to_segment(gun.global_transform * TRIGGER, hand.global_transform * FINGER[0], hand.global_transform * FINGER[1]) / hand.global_basis.get_scale().x * 100.0
			check("the first finger is at the trigger", near <= 4.0, "%.1f cm from it" % near)
	var torn: int = 0
	for n in (sharps.get_node("Gun") as Node3D).find_children("Gun", "MeshInstance3D", true, false):
		var to_gun: Transform3D = Ep2LilBluntArms._in_hand(sharps.get_node("Gun"), n)
		for v in (n as MeshInstance3D).mesh.get_faces():
			torn += 1 if Ep2ArmoryGunView.SIGHT_CUT.has_point(to_gun * v) else 0
	check("the scan's torn rear sight is off and the barrel runs on smooth", torn == 0 and sharps.get_node("Gun").find_child("BarrelFlats", true, false) != null, "%d torn corners" % torn)
	var beyond: int = 0
	var left_hand: Node3D = sharps.get_node("Hands/GunHandLeft")
	for n in left_hand.find_children("*", "MeshInstance3D", true, false):
		if n.name == &"ForearmSkin": continue
		var to_view: Transform3D = left_hand.transform * Ep2LilBluntArms._in_hand(left_hand, n)
		for v in (n as MeshInstance3D).mesh.get_faces():
			var p: Vector3 = to_view * v
			beyond += 1 if p.x < 0.0 and p.y > 0.0 else 0
	check("no scrap of glove shows past the barrel, and the trigger finger is one whole piece", beyond == 0
		and sharps.get_node("Hands/GunHand").find_child("FingerLeather", true, false) != null, "%d corners" % beyond)
	# Ep2Viewmodel tilts the gun this much while it loads: the right arm must stay below the level
	sharps.rotation += Vector3(0.28, 0.0, float(sharps.get_meta("reload_roll", -0.55)))
	var right: Node3D = sharps.get_node("Hands/GunHand")
	var down: Vector3 = right.global_basis * Vector3((right.get_node("ForearmSkin") as MeshInstance3D).get_meta("arm_cut")["axis"])
	check("reloading, the right arm still runs down to its corner", down.y < 0.0, "%.0f degrees below level" % rad_to_deg(atan2(-down.y, absf(down.x))))
	_done()


func _done() -> void:
	print("EP2_SHARPS_GRIP: ALL PASS (%d checks)" % checks if failures == 0 else "EP2_SHARPS_GRIP: %d FAIL of %d checks" % [failures, checks])
	get_tree().quit(0 if failures == 0 else 1)
