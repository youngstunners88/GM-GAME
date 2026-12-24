extends Node
## Details of the weapons in Lil Blunt's hands that a glance misses.
## Thompson: both wrists wear his own glove's studded bracer, closed all the way round, its leaf medallion turned to his eye.
## MP18 and Thompson, aimed: front sight and barrel on the crosshair, the gun upright, nothing of it over the crosshair.
## Winchester 1887: the muzzle flash sits on the end of the barrel.
## Pickaxe: his bare forearm comes out of the bracer, no sleeve, and its far end never shows at rest or through the four cuts.
## Run: godot --headless --path . res://tests/ep2_weapon_details_test.tscn -> "EP2_WEAPON_DETAILS: ALL PASS"
const VIEW := Vector2i(960, 540)
## Front sight tip and the middle of the barrel at two places (circles fitted to the models, model metres).
const AIMED := {
	Ep2ArmoryState.MP18: {"name": "MP18", "sight": Vector3(0.0006, 0.0187, 0.4027), "barrel": [Vector3(-0.0096, 0.0090, 0.26), Vector3(-0.0202, -0.0035, 0.38)]},
	Ep2ArmoryState.TOMMY: {"name": "Thompson", "sight": Vector3(-0.0392, 0.0225, 0.3824), "barrel": [Vector3(-0.0365, 0.0001, 0.28), Vector3(-0.0440, -0.0020, 0.382)]},
}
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


func _run(seconds: float) -> void:
	for i in int(seconds * 60.0):
		_vm.step(1.0 / 60.0, false, false, 0.0)


func _take(id: String) -> void:
	_vm.set_aim(false)
	_st.acquire(id)
	if _st.firearm(id) != null:
		_st.firearm(id).reserve = 20
	_st.select(id)
	_run(1.0)


func _ready() -> void:
	_cam = Camera3D.new()
	add_child(_cam)
	_vm = Ep2Viewmodel.new()
	add_child(_vm)
	_st = Ep2ArmoryState.post_hideout()
	_vm.bind_armory(_st)
	_vm.attach(_cam)
	_bracers()
	for id: String in AIMED:
		_aimed(id)
	_flash()
	_pickaxe()
	print("EP2_WEAPON_DETAILS: ALL PASS (%d checks)" % checks if failures == 0 else "EP2_WEAPON_DETAILS: %d FAILED of %d" % [failures, checks])
	get_tree().quit(1 if failures > 0 else 0)


## The points of a mesh's drawn faces in `to`'s frame.
func _points(mi: MeshInstance3D, to: Node3D) -> PackedVector3Array:
	return (to.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_faces()


# --- the Thompson's bracers ---------------------------------------------------------------------------------------------------

func _bracers() -> void:
	_take(Ep2ArmoryState.BUFF)
	var sharps := _vm.rifle.get_node("Hands/GunHand").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var his: Material = sharps.get_active_material(0)
	_take(Ep2ArmoryState.TOMMY)
	var worn: Array = _vm.rifle.find_children("*", "MeshInstance3D", true, false).filter(func(m: MeshInstance3D) -> bool:
		return m.mesh != null and m.mesh.get_surface_count() == 1 and m.get_active_material(0) == his)
	check("Thompson: both wrists wear his own glove's bracer, colour and all", worn.size() == 2, "%d of 2" % worn.size())
	var foreign := 0
	for n in _vm.rifle.get_node("Gun").find_children("*", "MeshInstance3D", true, false):
		for s in (n as MeshInstance3D).mesh.get_surface_count():
			var m: Material = (n as MeshInstance3D).mesh.surface_get_material(s)
			var a: Array = (n as MeshInstance3D).mesh.surface_get_arrays(s)
			if m == null or Ep2LilBluntArms.is_glove(m):
				continue
			for i: int in a[Mesh.ARRAY_INDEX]:
				# inside the scan's own bracer, clear of the gun
				foreign += 1 if (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i].distance_to(Vector3(0.064, -0.180, 0.069)) < 0.075 else 0
	check("Thompson: nothing gold is left on the left wrist", foreign < 300, "%d gilded corners there" % foreign)
	var arms: Array = _vm.rifle.find_children("ForearmSkin*", "MeshInstance3D", true, false)
	for k in arms.size():
		var arm: MeshInstance3D = arms[k]
		var side: String = ["left", "right"][k]
		var on: MeshInstance3D = null
		for w: MeshInstance3D in worn:
			if on == null or _middle(w, arm).length() < _middle(on, arm).length():
				on = w
		if on == null:
			check("Thompson: the %s bracer goes all the way round" % side, false, "no bracer")
			continue
		var skin := _points(arm, arm)
		var around := {}
		var sunk := 0
		var leather := _points(on, arm)
		for p in leather:
			around[int((atan2(p.x, p.z) + PI) / TAU * 36.0) % 36] = true
		check("Thompson: the %s bracer goes all the way round" % side, around.size() == 36, "%d of 360 degrees" % (around.size() * 10))
		# at the mouth: the leather's inner edge against the skin inside it
		var far: float = -INF
		for p in leather:
			far = maxf(far, p.y)
		var inner := PackedFloat32Array()
		for p in leather:
			if p.y > far - 0.06:
				inner.append(Vector2(p.x, p.z).length())
		inner.sort()
		var wrist := PackedFloat32Array()
		for p in skin:
			if absf(p.y - far) < 0.02:
				wrist.append(Vector2(p.x, p.z).length())
		wrist.sort()
		var size: float = arm.transform.basis.get_scale().x * _vm.rifle.scale.x * 100.0
		var gap: float = (inner[int(inner.size() * 0.05)] - wrist[int(wrist.size() * 0.5)]) * size
		check("Thompson: the arm fills the %s bracer, no step and no hole" % side, absf(gap) < 0.6, "%.2f cm between them" % gap)
		var leaf: Vector3 = _medallion(on)
		var axis: Vector3 = arm.global_basis.y.normalized()
		var away: Vector3 = leaf - (arm.global_position + axis * (leaf - arm.global_position).dot(axis))
		var eye: Vector3 = _cam.global_position - leaf
		eye -= axis * eye.dot(axis)
		var turned: float = rad_to_deg(away.angle_to(eye))
		check("Thompson: the %s leaf medallion faces his eye" % side, turned < 35.0, "%.0f degrees off" % turned)


func _middle(mi: MeshInstance3D, to: Node3D) -> Vector3:
	return (to.global_transform.affine_inverse() * mi.global_transform) * mi.get_aabb().get_center()


## The middle of the brass leaf in the world: the glove picture's brass on the broad side of the bracer.
func _medallion(band: MeshInstance3D) -> Vector3:
	var a: Array = band.mesh.surface_get_arrays(0)
	var tex: Image = (band.get_active_material(0) as BaseMaterial3D).albedo_texture.get_image()
	if tex.is_compressed():
		tex.decompress()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var brass := PackedVector3Array()
	for i: int in a[Mesh.ARRAY_INDEX]:
		var c: Color = tex.get_pixelv(Vector2i(uv[i].posmod(1.0) * Vector2(tex.get_size() - Vector2i.ONE)))
		if c.r > 0.42 and c.r - c.b > 0.18:
			brass.append(v[i])
	# the leaf is where most brass lies within the medallion's own radius
	var best := Vector3.ZERO
	var most := 0
	for k in range(0, brass.size(), maxi(1, brass.size() / 120)):
		var sum := Vector3.ZERO
		var n := 0
		for p in brass:
			if p.distance_to(brass[k]) < 0.05:
				sum += p
				n += 1
		if n > most:
			most = n
			best = sum / n
	return band.global_transform * best


# --- aimed: sight, barrel and crosshair ---------------------------------------------------------------------------------------

func _aimed(id: String) -> void:
	var gun_name: String = AIMED[id]["name"]
	_take(id)
	_vm.set_aim(true)
	_run(1.5)
	var gun := _vm.rifle.get_node("Gun").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var to_cam: Transform3D = _cam.global_transform.affine_inverse() * gun.global_transform
	var sight: Vector2 = _pixel(to_cam * (AIMED[id]["sight"] as Vector3))
	check("%s: the front sight is on the crosshair" % gun_name, absf(sight.x) <= 4.0 and sight.y > 0.0 and sight.y <= 20.0, "%.1f right, %.1f below, of 540 lines" % [sight.x, sight.y])
	var ends: Array = AIMED[id]["barrel"]
	var barrel: Vector3 = to_cam.basis * ((ends[1] as Vector3) - (ends[0] as Vector3))
	var aside: float = rad_to_deg(atan2(barrel.x, -barrel.z))
	var up: float = rad_to_deg(atan2(barrel.y, -barrel.z))
	check("%s: its barrel points at the crosshair" % gun_name, absf(aside) < 1.0 and up > -0.5 and up < 4.0, "%.1f degrees aside, %.1f up" % [aside, up])
	var line: Vector3 = ((ends[1] as Vector3) - (ends[0] as Vector3)).normalized()
	var over: Vector3 = (AIMED[id]["sight"] as Vector3) - (ends[1] as Vector3)
	over = to_cam.basis * (over - line * over.dot(line))
	var lean: float = rad_to_deg(atan2(over.x, over.y))
	check("%s: it stands upright, the sight over the barrel" % gun_name, absf(lean) < 6.0, "leans %.1f degrees" % lean)
	# how near any of the gun comes to the crosshair, and how high above it anything stands within the crosshair's own width
	var nearest := INF
	for n in _vm.rifle.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or mi.name == &"MuzzleFlash" or not mi.is_visible_in_tree():
			continue
		var f: PackedVector3Array = (_cam.global_transform.affine_inverse() * mi.global_transform) * mi.mesh.get_faces()
		for t in range(0, f.size(), 3):
			if f[t].z > -_cam.near or f[t + 1].z > -_cam.near or f[t + 2].z > -_cam.near:
				continue
			var tri: Array = [_pixel(f[t]), _pixel(f[t + 1]), _pixel(f[t + 2])]
			if Geometry2D.point_is_inside_triangle(Vector2.ZERO, tri[0], tri[1], tri[2]):
				nearest = 0.0
			for i in 3:
				nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(Vector2.ZERO, tri[i], tri[(i + 1) % 3]).length())
	check("%s: nothing of it covers the crosshair" % gun_name, nearest > 4.0, "the nearest part is %.1f lines off, of 540" % nearest)
	_vm.set_aim(false)


## A camera-space point in the aimed picture, lines right and below the crosshair.
func _pixel(p: Vector3) -> Vector2:
	return Vector2(p.x, -p.y) / -p.z / tan(deg_to_rad(Ep2Interlude.FPS_ADS_FOV * 0.5)) * float(VIEW.y) * 0.5


# --- the 1887's muzzle flash --------------------------------------------------------------------------------------------------

func _flash() -> void:
	_take(Ep2ArmoryState.SHOT)
	_vm.fire()
	_vm.step(1.0 / 60.0, false, false, 0.0)
	var flash := _vm.rifle.get_node("MuzzleFlash") as MeshInstance3D
	check("Winchester 1887: it flashes when fired", flash.visible)
	var gun := _vm.rifle.get_node("Gun").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var points := _points(gun, _vm.rifle)
	var tip := -INF
	for p in points:
		tip = maxf(tip, p.z)
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for p in points:
		if p.z > tip - 0.012:
			low = low.min(Vector2(p.x, p.y))
			high = high.max(Vector2(p.x, p.y))
	var bore: Vector2 = (low + high) * 0.5
	var off: float = Vector2(flash.position.x, flash.position.y).distance_to(bore) * 100.0
	check("Winchester 1887: the flash is in the middle of the bore", off < 0.5, "%.1f cm beside it" % off)
	check("Winchester 1887: the flash is at the end of the barrel", absf(flash.position.z - tip) < 0.01, "%.1f cm along" % ((flash.position.z - tip) * 100.0))


# --- the pickaxe arm ----------------------------------------------------------------------------------------------------------

const WIDEST := 21.0 / 9.0
## The bracer's inside radius at its mouth on the pickaxe model, metres.
const PICK_BRACER := 0.064


func _pickaxe() -> void:
	_take(Ep2ArmoryState.PICK)
	var view: Node3D = _vm.rifle
	check("pickaxe: no sleeve", view.find_children("*Sleeve*", "", true, false).is_empty() and view.find_children("*Cloth*", "", true, false).is_empty())
	var arms: Array = view.find_children("ForearmSkin*", "MeshInstance3D", true, false)
	check("pickaxe: one bare forearm in his own skin", arms.size() == 1 and (arms[0] as MeshInstance3D).get_active_material(0) == Ep2LilBluntArms.forearm_material(), "%d arms" % arms.size())
	if arms.is_empty():
		return
	var arm: MeshInstance3D = arms[0]
	var cut: Dictionary = arm.get_meta("arm_cut")
	var rings := {}
	for p in _points(arm, arm):
		rings.get_or_add(roundi(p.y * 50.0), PackedFloat32Array()).append(Vector2(p.x, p.z).length())
	var mean := func(k: int) -> float:
		var sum := 0.0
		for r: float in rings[k]:
			sum += r
		return sum / rings[k].size()
	var wrist: float = mean.call(roundi(float(cut["inside"]) * 50.0))
	var fit: float = wrist * arm.transform.basis.get_scale().x / PICK_BRACER
	check("pickaxe: the arm fills its bracer without a step", fit > 0.78 and fit < 1.02, "%.2f of its inside" % fit)
	var belly := 0.0
	for k: int in rings:
		belly = maxf(belly, mean.call(k) if k < 40 else 0.0)
	check("pickaxe: the arm swells into muscle", belly > 1.35 * wrist, "%.2f times the wrist (a sleeve is 1.0)" % (belly / wrist))
	var ends := 0
	var frames := 0
	for cut_n in 5:
		if cut_n > 0:
			_vm.fire()
		for i in 34:
			_vm.step(1.0 / 60.0, false, i % 2 == 0, float(i) * 0.2)
			frames += 1
			ends += 1 if _end_shows(arm, float(cut["len"])) else 0
	check("pickaxe: the arm's end never shows, at rest or swinging", ends == 0 and _vm.pickaxe_swings >= 4, "%d of %d frames, %d swings, up to 21:9" % [ends, frames, _vm.pickaxe_swings])


## Is any of the arm's last ring in front of the lens and inside the picture?
func _end_shows(arm: MeshInstance3D, last: float) -> bool:
	var half: float = tan(deg_to_rad(Ep2Interlude.FPS_FOV * 0.5))
	var to_cam: Transform3D = _cam.global_transform.affine_inverse() * arm.global_transform
	for v: Vector3 in arm.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if v.y > last - 0.001:
			var p: Vector3 = to_cam * v
			if p.z < -_cam.near and absf(p.y / p.z) < half and absf(p.x / p.z) < half * WIDEST:
				return true
	return false
