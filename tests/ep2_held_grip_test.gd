extends Node
## His hold on the guns, measured in centimetres of his own hand. The Borchardt: first finger inside the trigger guard, palm on the wood, web of
## the hand under the frame, the wood showing below his little finger, nothing of another gun in the fist, front sight at the crosshair.
## Every gun: each bracer and forearm is as big, in metres before his eye, as the ones he holds the Borchardt with.
## Run: godot --headless --path . res://tests/ep2_held_grip_test.tscn -> "EP2_HELD_GRIP: ALL PASS"
## Measured on borchardt_c93.glb, in its own frame: the trigger's face, the middle of the guard's opening, the wood's centre line, the underside
## of the frame behind the grip, the butt and the front sight's tip.
const TRIGGER := Vector3(0.0, -0.042, 0.049)
const GUARD := Vector3(0.0, -0.040, 0.063)
const GUARD_R := 0.018
const WOOD := [Vector3(0.0, -0.065, 0.004), Vector3(0.0, -0.150, -0.007)]
const FRAME_UNDER := Vector3(0.0, -0.028, -0.035)
const BUTT := Vector3(0.0, -0.165, -0.006)
const FRONT_SIGHT := Vector3(0.0, 0.0234, 0.212)
## The underside of his little finger, in the glove's own frame.
const LITTLE_FINGER := Vector3(-0.09, 0.150, 0.03)
const SAME_SIZE := 0.05
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok:
		failures += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "  ", detail)


func _ready() -> void:
	if Ep2ArmoryGunView.meshy(Ep2ArmoryState.BORCH) and Ep2Extras.has(Ep2Extras.GUN_HAND):
		_borchardt()
		_one_size()
	else:
		check("the Borchardt and his glove are in the pack", false)
	print("EP2_HELD_GRIP: ALL PASS (%d checks)" % checks if failures == 0 else "EP2_HELD_GRIP: %d FAIL of %d checks" % [failures, checks])
	get_tree().quit(0 if failures == 0 else 1)


func _borchardt() -> void:
	var view: Node3D = Ep2ArmoryGunView.make(Ep2ArmoryState.BORCH)
	add_child(view)
	var gun: Node3D = view.get_node("Gun")
	var hand: Node3D = view.get_node("Hands/GunHand")
	var cm: float = 100.0 / hand.global_basis.get_scale().x
	var finger: Array = Ep2LilBluntArms.FIRST_FINGER.map(func(p: Vector3) -> Vector3: return hand.global_transform * p)
	var to_trigger: float = INF
	var in_guard: float = INF
	for i in finger.size() - 1:
		var at: Vector3 = gun.global_transform * TRIGGER
		to_trigger = minf(to_trigger, at.distance_to(Geometry3D.get_closest_point_to_segment(at, finger[i], finger[i + 1])) * cm)
		var a: Vector3 = gun.global_transform.affine_inverse() * (finger[i] as Vector3)
		var b: Vector3 = gun.global_transform.affine_inverse() * (finger[i + 1] as Vector3)
		if a.x * b.x <= 0.0 and a.x != b.x:
			var through: Vector3 = a.lerp(b, a.x / (a.x - b.x))
			in_guard = minf(in_guard, Vector2(through.y - GUARD.y, through.z - GUARD.z).length())
	check("the first finger is at the trigger", to_trigger <= 4.0, "%.1f cm from it" % to_trigger)
	check("the first finger goes through the trigger guard, not under it", in_guard <= GUARD_R, "%.3f from the middle of an opening %.3f in radius" % [in_guard, GUARD_R])
	var fist: Vector3 = hand.global_transform * Ep2ArmoryGunView.HAND_FIST
	var palm: float = fist.distance_to(Geometry3D.get_closest_point_to_segment(fist, gun.global_transform * WOOD[0], gun.global_transform * WOOD[1])) * cm
	check("the fist is closed round the wood", palm <= 3.0, "palm centre %.1f cm from the wood's centre" % palm)
	var glove: Mesh = (hand.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	var under: Vector3 = gun.global_transform * FRAME_UNDER
	var web: float = INF
	for v in glove.get_faces():
		web = minf(web, under.distance_to(hand.global_transform * v) * cm)
	check("the frame rests on the web of his hand", web <= 2.5, "%.1f cm between them" % web)
	var below: float = ((hand.global_transform * LITTLE_FINGER).y - (gun.global_transform * BUTT).y) * cm
	check("the wood shows below his little finger", below >= 1.0, "by %.1f cm" % below)
	var arrays: Array = glove.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var up: PackedInt32Array = Ep2LilBluntArms._loose_pieces(points, arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size())))
	var own := {}
	var drawn := {}
	for i in points.size():
		if points[i].x > Ep2LilBluntArms.GUN_LEFT_TO: own[Ep2LilBluntArms._root(up, i)] = true
	for i: int in (arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(points.size()))):
		drawn[Ep2LilBluntArms._root(up, i)] = true
	var strange: int = drawn.keys().filter(func(r: int) -> bool: return not own.has(r)).size()
	check("no piece of another gun is left in the fist", strange == 0, "%d loose pieces" % strange)
	# aimed as Ep2Viewmodel holds it: a half turn, the eye on the camera less the sight drop
	var eye: Vector3 = view.get_meta("ads_cam")
	var seen: Vector3 = Basis(Vector3.UP, PI) * (gun.global_transform * FRONT_SIGHT - eye) * Ep2Viewmodel.VM_SCALE - Vector3(0.0, Ep2Viewmodel.VM_ADS_SIGHT_DROP, 0.0)
	var off := Vector2(rad_to_deg(atan2(seen.x, -seen.z)), rad_to_deg(atan2(seen.y, -seen.z)))
	check("aimed, the front sight stands just under the crosshair", absf(off.x) < 0.2 and off.y < 0.0 and off.y > -4.0, "%s degrees" % off)


## Each glove as Ep2Viewmodel draws it, at the hip.
func _one_size() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	var vm := Ep2Viewmodel.new()
	add_child(vm)
	var state := Ep2ArmoryState.post_hideout()
	vm.bind_armory(state)
	vm.attach(cam)
	var his: float = 0.0
	for id: String in [Ep2ArmoryState.BORCH, Ep2ArmoryState.REM, Ep2ArmoryState.BUFF, Ep2ArmoryState.WIN, Ep2ArmoryState.SHOT, Ep2ArmoryState.MP18, Ep2ArmoryState.TOMMY]:
		state.acquire(id)
		state.select(id)
		for i in 60:
			vm.step(1.0 / 60.0, false, false, 0.0)
		for wrist: Dictionary in _wrists(vm.rifle, id):
			var wide: float = _bracer_radius(wrist) * 200.0
			if his == 0.0:
				his = wide
				print("  the Borchardt's bracer is %.1f cm wide" % wide)
				continue
			check("%s: the %s bracer is the Borchardt's size" % [id, wrist["side"]], absf(wide / his - 1.0) <= SAME_SIZE, "%.1f cm wide, %.2f of it" % [wide, wide / his])
			if wrist.has("arm"):
				var arm: float = wrist["arm"] / Ep2Viewmodel.VM_SCALE
				check("%s: the %s forearm is his own thickness" % [id, wrist["side"]], arm >= 0.90 and arm <= 1.05, "%.2f of it" % arm)
	vm.queue_free()
	cam.queue_free()


## Where each bracer is, in his camera: its mouth, the way it opens, its size against his glove's, and the meshes it is part of.
func _wrists(view: Node3D, id: String) -> Array:
	var out: Array = []
	if not Ep2LilBluntArms.SCAN_ARMS.has(id):
		for node: String in ["Hands/GunHand", "Hands/GunHandLeft", "FounderRevolver"]:
			var hand: Node3D = view.get_node_or_null(node)
			if hand != null:
				var left: bool = node.ends_with("Left")
				out.append({"side": "left" if left else "right", "at": hand.global_transform * Ep2LilBluntArms.mouth(left), "size": hand.global_basis.get_scale().x,
					"along": (hand.global_basis * Ep2ArmoryGunView._side(Ep2LilBluntArms.MOUTH_OUT, left)).normalized(), "of": [hand]})
		return out
	var model: Node3D = view.get_node_or_null("Gun") if view.has_node("Gun") else view.get_node("Hands/HandsModel")
	var bands: Array = view.find_children("Bracer*", "MeshInstance3D", true, false)
	for i in Ep2LilBluntArms.SCAN_ARMS[id].size():
		var spec: Dictionary = Ep2LilBluntArms.SCAN_ARMS[id][i]
		var scale: float = model.global_basis.get_scale().x
		out.append({"side": "left" if i == 0 else "right", "at": model.global_transform * Vector3(spec.get("bracer", spec["mouth"])), "size": scale * float(spec["size"]),
			"along": (model.global_basis * Vector3(spec["along"])).normalized(), "arm": scale * float(spec["size"]), "of": [bands[i]] if bands.size() > i else [model]})
	return out


## Half the bracer's width: the farthest leather from the arm's middle, the middle value of sixteen directions round it.
func _bracer_radius(wrist: Dictionary) -> float:
	var along: Vector3 = wrist["along"]
	var x: Vector3 = along.cross(Vector3(0.3, 1.0, 0.0)).normalized()
	var y: Vector3 = along.cross(x)
	var far := PackedFloat32Array()
	far.resize(16)
	for root: Node3D in wrist["of"]:
		for n in root.find_children("*", "MeshInstance3D", true, false) + ([root] if root is MeshInstance3D else []):
			var mi: MeshInstance3D = n
			if mi.mesh == null or not mi.visible or mi.name.begins_with("ForearmSkin"):
				continue
			for v in mi.mesh.get_faces():
				var p: Vector3 = (mi.global_transform * v - Vector3(wrist["at"])) / float(wrist["size"])
				var t: float = p.dot(along)
				var r: float = (p - along * t).length()
				if t > -0.16 and t < 0.02 and r < 0.22:
					var k: int = posmod(int(floor(atan2(p.dot(x), p.dot(y)) / TAU * 16.0)), 16)
					far[k] = maxf(far[k], r)
	far.sort()
	return (far[7] + far[8]) * 0.5 * float(wrist["size"])
