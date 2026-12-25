extends Node
## The guns whose scan includes the hands (both Winchesters, the MP18, the Thompson) wear his own muscled forearm, the one on the Sharps:
## none of the scan's stub is drawn, the wrist fills the bracer, the arm swells past it, and its far end is never on screen, wide screens included.
## Run: godot --headless --path . res://tests/ep2_long_gun_arms_test.tscn -> "EP2_LONG_GUN_ARMS: ALL PASS"
const ARMS := {Ep2ArmoryState.WIN: 1, Ep2ArmoryState.SHOT: 1, Ep2ArmoryState.MP18: 1, Ep2ArmoryState.TOMMY: 2}
## The bracer's inside radius on each arm, measured on the scan (model metres).
const BRACER := {Ep2ArmoryState.WIN: [0.091], Ep2ArmoryState.SHOT: [0.082], Ep2ArmoryState.MP18: [0.068], Ep2ArmoryState.TOMMY: [0.065, 0.047]}
const WIDEST := 21.0 / 9.0
var failures: int = 0
var checks: int = 0
var _cam: Camera3D
var _vm: Ep2Viewmodel
var _st: Ep2ArmoryState


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok:
		failures += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "  ", detail)


func _run(seconds: float, each: Callable = Callable()) -> void:
	for i in int(seconds * 60.0):
		_vm.step(1.0 / 60.0, false, false, 0.0)
		if each.is_valid():
			each.call()


func _forearms() -> Array:
	return _vm.rifle.find_children("ForearmSkin*", "MeshInstance3D", true, false)


func _ready() -> void:
	_cam = Camera3D.new()
	add_child(_cam)
	_vm = Ep2Viewmodel.new()
	add_child(_vm)
	_st = Ep2ArmoryState.post_hideout()
	_vm.bind_armory(_st)
	_vm.attach(_cam)
	_vm.set_exposure(0.8)                 # as the town does
	_st.acquire(Ep2ArmoryState.BUFF)
	_st.select(Ep2ArmoryState.BUFF)
	_run(1.0)
	var sharps := _forearms()[0] as MeshInstance3D
	var his: Material = sharps.get_active_material(0)
	for id: String in ARMS:
		_st.acquire(id)
		_st.firearm(id).reserve = 20
		_st.select(id)
		_run(1.0)
		var stub := 0
		for n in _vm.rifle.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			for s in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
				if mi.mesh.surface_get_material(s) != null and mi.mesh.surface_get_material(s).resource_name == "LilBluntScanArm":
					stub += 1
			if mi.mesh != null and mi.mesh.get_surface_count() > 1:
				var apart: Array = _switches_apart(mi)
				check("%s: glove and gun share one shader, so the steel keeps its light" % id, apart.is_empty(), str(apart))
		var arms: Array = _forearms()
		check("%s: he holds it on his own forearm%s, none of the scan's" % [id, "s" if ARMS[id] > 1 else ""], arms.size() == ARMS[id] and stub == 0,
			"%d of %d arms, %d stubs drawn" % [arms.size(), ARMS[id], stub])
		check("%s: the skin is the Sharps arm's, colour and all" % id, not arms.is_empty() and arms.all(func(a: MeshInstance3D) -> bool:
			return a.get_active_material(0) == his and a.layers == sharps.layers))
		for k in arms.size():
			var arm: MeshInstance3D = arms[k]
			var r: Array = _radii(arm)
			var fit: float = r[0] / BRACER[id][k]
			check("%s: arm %d fills its bracer without a step" % [id, k + 1], fit > 0.78 and fit < 1.02, "wrist %.3f m in a bracer of %.3f m" % [r[0], BRACER[id][k]])
			var under: float = _under_the_cuff(arm)
			check("%s: arm %d comes out from under the glove's cuff" % [id, k + 1], under > 0.004, "starts %.1f cm inside it" % (under * 100.0))
			check("%s: arm %d swells into muscle" % [id, k + 1], r[1] > 1.35 * r[0], "belly %.2f times the wrist (an even stub is 1.0)" % (r[1] / r[0]))
		var seen := {"ends": 0, "frames": 0}
		var look := func() -> void:
			seen["frames"] += 1
			for a in _forearms():
				seen["ends"] += 1 if _end_shows(a) else 0
		_run(0.1, look)
		_vm.fire()
		_run(1.5, look)
		_vm.reload()
		_run(1.5, look)
		_run(4.0)
		_vm.set_aim(true)
		_run(1.0, look)
		_vm.fire()
		_run(1.0, look)
		_vm.set_aim(false)
		_run(1.0, look)
		check("%s: no arm's end shows at the hip, fired, reloading or aimed" % id, not arms.is_empty() and seen["ends"] == 0, "%d of %d frames, up to 21:9" % [seen["ends"], seen["frames"]])
	print("%d checks, %d failed" % [checks, failures])
	print("EP2_LONG_GUN_ARMS: ALL PASS" if failures == 0 else "EP2_LONG_GUN_ARMS: %d FAILED" % failures)
	get_tree().quit(1 if failures > 0 else 0)


## The switches (every yes/no and every choice of a material) that differ between the surfaces of one mesh: each makes another shader.
func _switches_apart(mi: MeshInstance3D) -> Array:
	var gun: Material = mi.get_active_material(0)
	var apart: Array = []
	for p in gun.get_property_list():
		if p["usage"] & PROPERTY_USAGE_STORAGE == 0 or not p["type"] in [TYPE_BOOL, TYPE_INT] or p["name"] == "render_priority":
			continue
		for s in range(1, mi.mesh.get_surface_count()):
			if mi.get_active_material(s).get(p["name"]) != gun.get(p["name"]):
				apart.append(p["name"])
	return apart


## How far the arm's first ring lies inside the glove round it, in the gun's metres.
func _under_the_cuff(arm: MeshInstance3D) -> float:
	var to_arm: Transform3D = arm.global_transform.affine_inverse()
	var first := Vector3.ZERO
	var n := 0
	for v: Vector3 in arm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if v.y < 0.001:
			first += v
			n += 1
	first /= float(n)
	var ends := PackedFloat32Array()
	for node in _vm.rifle.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for s in (mi.mesh.get_surface_count() if mi.mesh != null and mi.is_visible_in_tree() else 0):
			if not Ep2LilBluntArms.is_glove(mi.mesh.surface_get_material(s)):
				continue
			var a: Array = mi.mesh.surface_get_arrays(s)
			for i: int in a[Mesh.ARRAY_INDEX]:
				var p: Vector3 = to_arm * mi.global_transform * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i] - first
				if Vector2(p.x, p.z).length() < 0.14 and absf(p.y) < 0.1:
					ends.append(p.y)
	ends.sort()
	return ends[int(ends.size() * 0.9)] * arm.transform.basis.get_scale().x if ends.size() > 0 else -1.0


## The arm's mean radius at the bracer's mouth and at its thickest, in the gun's metres.
func _radii(arm: MeshInstance3D) -> Array:
	var size: float = arm.transform.basis.get_scale().x
	var from: float = float(arm.get_meta("arm_cut").get("inside", Ep2LilBluntArms.ARM_INSIDE))
	var sum := {}
	for v: Vector3 in arm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		var k: int = roundi(v.y * 50.0)
		var had: Array = sum.get(k, [Vector2(INF, INF), Vector2(-INF, -INF)])
		sum[k] = [had[0].min(Vector2(v.x, v.z)), had[1].max(Vector2(v.x, v.z))]
	var wide := func(k: int) -> float:
		var s: Vector2 = sum[k][1] - sum[k][0]
		return (s.x + s.y) * 0.25 * size
	var most := 0.0
	for k: int in sum:
		if k / 50.0 >= from and k / 50.0 < Ep2LilBluntArms.ARM_LEN:
			most = maxf(most, wide.call(k))
	return [wide.call(roundi(from * 50.0)), most]


## Is any of the arm's last ring in front of the lens and inside the picture?
func _end_shows(arm: MeshInstance3D) -> bool:
	var ads: float = _vm.gun.ads * _vm.gun.ads * (3.0 - 2.0 * _vm.gun.ads)
	var half: float = tan(deg_to_rad(Ep2ArmoryState.aimed_fov(_st, ads, Ep2Interlude.FPS_FOV, Ep2Interlude.FPS_ADS_FOV) * 0.5))
	var to_cam: Transform3D = _cam.global_transform.affine_inverse() * arm.global_transform
	var last: float = float(arm.get_meta("arm_cut")["len"])
	for v: Vector3 in arm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if v.y < last - 0.001:
			continue
		var p: Vector3 = to_cam * v
		if p.z < -_cam.near and absf(p.y / p.z) < half and absf(p.x / p.z) < half * WIDEST:
			return true
	return false
