extends Node
## Details of the weapons in Lil Blunt's hands that a glance misses.
## Thompson: both wrists wear his own glove's studded bracer, closed all the way round, its leaf medallion turned to his eye.
## MP18 and Thompson, aimed: front sight and barrel on the crosshair, the gun upright, nothing of it over the crosshair.
## Winchester 1887: the muzzle flash sits on the end of the barrel.
## Pickaxe: his bare forearm comes out of the bracer, no sleeve, and its far end never shows at rest or through the four cuts.
## Winchester 1886: the medallion carries the leaf of the founder's picture; aimed, what shows of the hand is a thumb in whole olive leather.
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
	_winchester()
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


# --- the hand on the Winchester 1886 -------------------------------------------------------------------------------------------

## The medallion on the rifle (model metres: middle, outward, down the arm, radius) and in his picture (pixels).
const LEAF_AT := Vector3(0.2092, 0.1276, -0.1270)
const LEAF_OUT := Vector3(0.319, 0.546, -0.775)
const ARM_ALONG := Vector3(0.693, -0.686, -0.223)
const LEAF_R := 0.026
const PICTURE := "res://design/ep2/lil_blunt/refs/founder_sharps_hold_behind.jpg"
const HIS_LEAF := Vector2(722.0, 793.0)
const HIS_LEAF_SCALE := 90.0 / 0.031
## The thumb beside the rifle, model metres.
const THUMB := [Vector3(0.1010, 0.2580, 0.0660), Vector3(0.0662, 0.2776, 0.1268), Vector3(0.0450, 0.3056, 0.1721), Vector3(0.0450, 0.3080, 0.1990)]
const THUMB_NEAR := 0.03


func _winchester() -> void:
	_take(Ep2ArmoryState.WIN)
	var gun := _vm.rifle.get_node("Hands/HandsModel").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	_leaf(gun)
	_vm.set_aim(true)
	_run(1.5)
	_thumb(gun)
	_vm.set_aim(false)


func _picture(m: Material) -> Image:
	var tex: Image = (m as BaseMaterial3D).albedo_texture.get_image()
	if tex.is_compressed():
		tex.decompress()
	return tex


func _texel(tex: Image, uv: Vector2) -> Color:
	return tex.get_pixelv(Vector2i(uv.posmod(1.0) * Vector2(tex.get_size() - Vector2i.ONE)))


## Points spread over the faces of a surface that satisfy `near` (by the face's middle): [place, colour, face normal].
func _samples(gun: MeshInstance3D, s: int, each: int, near: Callable) -> Array:
	var a: Array = gun.mesh.surface_get_arrays(s)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var tex: Image = _picture(gun.get_active_material(s))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var out: Array = []
	for t in range(0, idx.size(), 3):
		var p: Array = [v[idx[t]], v[idx[t + 1]], v[idx[t + 2]]]
		if not near.call((p[0] + p[1] + p[2]) / 3.0):
			continue
		for k in each:
			var x: float = sqrt(rng.randf())
			var y: float = rng.randf()
			var w := Vector3(1.0 - x, x * (1.0 - y), x * y)
			out.append([p[0] * w.x + p[1] * w.y + p[2] * w.z, _texel(tex, uv[idx[t]] * w.x + uv[idx[t + 1]] * w.y + uv[idx[t + 2]] * w.z)])
	return out


func _leaf(gun: MeshInstance3D) -> void:
	var his := Image.load_from_file(ProjectSettings.globalize_path(PICTURE))
	var out: Vector3 = LEAF_OUT.normalized()
	var down: Vector3 = (ARM_ALONG - out * ARM_ALONG.dot(out)).normalized()
	var right: Vector3 = down.cross(out)
	var here := PackedFloat32Array()
	var there := PackedFloat32Array()
	for s: Array in _samples(gun, 0, 24, func(p: Vector3) -> bool: return p.distance_to(LEAF_AT) < 0.045):
		var p: Vector3 = (s[0] as Vector3) - LEAF_AT
		var on := Vector2(p.dot(right), p.dot(down))
		if on.length() < LEAF_R and absf(p.dot(out)) < 0.012:
			here.append((s[1] as Color).get_luminance())
			there.append(his.get_pixelv(Vector2i(HIS_LEAF + on * HIS_LEAF_SCALE)).get_luminance())
	var mine: Array = _spread(here)
	var own: Array = _spread(there)
	var both := 0.0
	for i in here.size():
		both += (here[i] - mine[0]) * (there[i] - own[0])
	var alike: float = both / maxf(here.size() * mine[1] * own[1], 1e-9)
	check("Winchester 1886, hip: the medallion shows the leaf of his picture", here.size() > 500 and alike > 0.6, "%.2f alike (1.0 is the same picture), %d points" % [alike, here.size()])
	check("Winchester 1886, hip: the leaf stands out from its ground as in his picture", mine[1] > 0.7 * own[1], "contrast %.3f, his picture %.3f" % [mine[1], own[1]])


func _spread(of: PackedFloat32Array) -> Array:
	var mean := 0.0
	for x in of:
		mean += x
	mean /= maxf(of.size(), 1.0)
	var sum := 0.0
	for x in of:
		sum += (x - mean) * (x - mean)
	return [mean, sqrt(sum / maxf(of.size(), 1.0))]


func _off_thumb(p: Vector3) -> float:
	var d := INF
	for i in THUMB.size() - 1:
		d = minf(d, p.distance_to(Geometry3D.get_closest_point_to_segment(p, THUMB[i], THUMB[i + 1])))
	return d


func _thumb(gun: MeshInstance3D) -> void:
	var to_cam: Transform3D = _cam.global_transform.affine_inverse() * gun.global_transform
	var eye: Vector3 = to_cam.affine_inverse() * Vector3.ZERO
	var half: float = tan(deg_to_rad(Ep2Interlude.FPS_ADS_FOV * 0.5))
	var solid: PackedVector3Array = _between(gun, eye)
	var light := PackedFloat32Array()
	var colour := Vector3.ZERO
	for s in gun.mesh.get_surface_count():
		if not Ep2LilBluntArms.is_glove(gun.mesh.surface_get_material(s)):
			continue
		for q: Array in _samples(gun, s, 10, func(p: Vector3) -> bool: return _off_thumb(p) < THUMB_NEAR):
			var p: Vector3 = q[0]
			var c: Vector3 = to_cam * p
			if c.z > -_cam.near or absf(c.y / c.z) > half or absf(c.x / c.z) > half * 16.0 / 9.0:
				continue
			if _in_sight(eye, p, solid):
				light.append((q[1] as Color).get_luminance())
				colour += Vector3(q[1].r, q[1].g, q[1].b)
	var sorted := light.duplicate()
	sorted.sort()
	check("Winchester 1886, aimed: his hand shows beside the rifle", light.size() > 300, "%d points of it in view" % light.size())
	if light.size() < 300:
		return
	var middle: float = sorted[sorted.size() / 2]
	var torn := 0
	for x in light:
		torn += 1 if x < middle * 0.6 else 0
	var share: float = 100.0 * torn / light.size()
	check("Winchester 1886, aimed: whole leather, no torn black texels", share < 4.0, "%.1f%% of what shows is far darker than the leather" % share)
	colour /= light.size()
	check("Winchester 1886, aimed: the leather is olive", colour.y > colour.x * 0.97 and colour.y > colour.z * 1.4, "rgb %.0f,%.0f,%.0f" % [colour.x * 255, colour.y * 255, colour.z * 255])
	_joint(gun, eye)
	var sight: Vector3 = to_cam * Ep2ViewHands.FRONT_SIGHT
	var at := Vector2(sight.x, -sight.y) / -sight.z / half * 270.0
	check("Winchester 1886, aimed: the front sight stays on the crosshair", absf(at.x) < 4.0 and at.y > 0.0 and at.y < 24.0, "%.1f right, %.1f below, of 540 lines" % [at.x, at.y])


## The faces that can stand between the eye and the thumb.
func _between(gun: MeshInstance3D, eye: Vector3) -> PackedVector3Array:
	var box := AABB(eye, Vector3.ZERO)
	for p: Vector3 in THUMB:
		box = box.expand(p)
	box = box.grow(THUMB_NEAR)
	var f: PackedVector3Array = gun.mesh.get_faces()
	var out := PackedVector3Array()
	for t in range(0, f.size(), 3):
		if AABB(f[t], Vector3.ZERO).expand(f[t + 1]).expand(f[t + 2]).intersects(box):
			out.append_array([f[t], f[t + 1], f[t + 2]])
	return out


func _in_sight(eye: Vector3, p: Vector3, solid: PackedVector3Array) -> bool:
	var short: Vector3 = p.move_toward(eye, 0.0015)
	for t in range(0, solid.size(), 3):
		if Geometry3D.segment_intersects_triangle(eye, short, solid[t], solid[t + 1], solid[t + 2]) != null:
			return false
	return true


## The thumb's upper outline from the aimed eye: past the joint it dips, then the tip swells out again.
func _joint(gun: MeshInstance3D, eye: Vector3) -> void:
	var base: Vector3 = THUMB[0]
	var axis: Vector3 = (THUMB[2] - base).normalized()
	var view: Vector3 = (THUMB[1] - eye).normalized()
	var aside: Vector3 = axis.cross(view).normalized()
	if aside.x < 0.0:
		aside = -aside
	var reach := {}
	for s in gun.mesh.get_surface_count():
		if not Ep2LilBluntArms.is_glove(gun.mesh.surface_get_material(s)):
			continue
		for q: Array in _samples(gun, s, 12, func(p: Vector3) -> bool: return _off_thumb(p) < 0.045):
			var k: int = roundi(((q[0] as Vector3) - base).dot(axis) / 0.006)
			reach[k] = maxf(reach.get(k, -INF), ((q[0] as Vector3) - base).dot(aside))
	var waist := INF
	var tip := -INF
	for k in range(14, 19):
		waist = minf(waist, reach.get(k, INF))
	for k in range(20, 23):
		tip = maxf(tip, reach.get(k, -INF))
	var swell: float = (tip - waist) * 1000.0
	check("Winchester 1886, aimed: it is a thumb, narrow at the joint and round at the tip", swell > 2.0, "the tip stands %.1f mm out past the joint" % swell)
