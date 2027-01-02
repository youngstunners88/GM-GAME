extends Node
## What Lil Blunt holds has no holes: each held model is one closed skin (few edges with a face on one side only, counted with the UV seams
## closed), drawn from both sides, and never swapped for a decimated distance copy that opens its seams.
## Aimed, both Winchesters are solid to his eye too: the near plane cuts nothing open, no black patch lies on the steel in front of the eye,
## and the 1886's front sight stays on the crosshair.
## Run: godot --headless --path . res://tests/ep2_held_solid_test.tscn -> "EP2_HELD_SOLID: ALL PASS"
const GRID := 20000.0                 # corners closer than 0.05 mm are one point
## path, most open edges allowed per hundred triangles
const HELD := [
	["res://src/episode2/assets/weapons/winchester_1886_founder.glb", 8.0],
	["res://src/episode2/assets/weapons/armory/golden_revolver_founder.glb", 8.0],
	["res://src/episode2/extras/armory/lil_blunt_gun_hand.glb", 20.0],          # open where the pistol was taken out of the fist
	["res://src/episode2/extras/armory/sharps_scoped.glb", 8.0],
	["res://src/episode2/extras/bow/founder_bow.glb", 12.0],                    # the feathers are open blades
]
const VIEW := Vector2i(960, 540)
const BLACK := 32.0 / 255.0            # paint darker than this reads as a hole; the steel round it is 0.23 to 0.35
## The Winchester 1887's front sight, and the middle of its barrel at two places (circles fitted to the model).
const SIGHT_1887 := Vector3(-0.0328, 0.0293, 0.501)
const BARREL_1887 := [Vector3(-0.0217, 0.0092, 0.28), Vector3(-0.0428, 0.0088, 0.50)]
const RAY_SCALE := 100.0
var failures: int = 0
var checks: int = 0


func check(label: String, ok: bool, detail: String = "") -> void:
	checks += 1
	if not ok:
		failures += 1
	print("  [PASS] " if ok else "  [FAIL] ", label, "  ", detail)


func _ready() -> void:
	for row in HELD:
		var path: String = row[0]
		var label: String = path.get_file().get_basename()
		check(label + " is in the build", ResourceLoader.exists(path))
		if not ResourceLoader.exists(path):
			continue
		var top: Node = (load(path) as PackedScene).instantiate()
		var open := 0
		var tris := 0
		var one_sided := 0
		for n in top.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (n as MeshInstance3D).mesh
			var edges := {}
			var f: PackedVector3Array = mesh.get_faces()
			for t in range(0, f.size(), 3):
				var k: Array = [Vector3i(f[t] * GRID), Vector3i(f[t + 1] * GRID), Vector3i(f[t + 2] * GRID)]
				if k[0] == k[1] or k[1] == k[2] or k[0] == k[2]:
					continue
				tris += 1
				for i in 3:
					var a: Vector3i = k[i]
					var b: Vector3i = k[(i + 1) % 3]
					var key: Array = [a, b] if a < b else [b, a]
					edges[key] = int(edges.get(key, 0)) + 1
			for c in edges.values():
				if int(c) == 1:
					open += 1
			for i in mesh.get_surface_count():
				var m := mesh.surface_get_material(i) as BaseMaterial3D
				if m != null and m.cull_mode != BaseMaterial3D.CULL_DISABLED and label != "founder_bow":
					one_sided += 1
		var rate: float = 100.0 * float(open) / maxf(1.0, float(tris))
		check(label + " is a closed skin", tris > 1000 and rate <= float(row[1]), "%d open edges, %d triangles, %.1f per hundred" % [open, tris, rate])
		check(label + " is drawn from both sides", one_sided == 0)
		var cfg := ConfigFile.new()
		if label != "founder_bow" and cfg.load(path + ".import") == OK:
			check(label + " has no distance copies", cfg.get_value("params", "meshes/generate_lods", true) == false)
		top.free()
	_aimed()
	print("EP2_HELD_SOLID: ALL PASS (%d checks)" % checks if failures == 0 else "EP2_HELD_SOLID: %d FAIL of %d checks" % [failures, checks])
	get_tree().quit(0 if failures == 0 else 1)


func _aimed() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	var vm := Ep2Viewmodel.new()
	add_child(vm)
	vm.attach(cam)
	vm.set_aim(true)
	for i in 90:
		vm.step(1.0 / 60.0, false, false, 0.0)
	var model := vm.rifle.get_node("Hands/HandsModel") as Node3D
	var gun: MeshInstance3D = null
	for n in model.find_children("*", "MeshInstance3D", true, false):
		if n.name != &"ArmSleeve":
			gun = n
	var to_cam: Transform3D = cam.global_transform.affine_inverse() * gun.global_transform
	check("1886: no part of it is cut by the near plane", _cut(gun, to_cam, cam.near) == 0, "%d triangles cut" % _cut(gun, to_cam, cam.near))
	_paint("1886", gun, to_cam, Rect2i(440, 340, 180, 200), 10, 5.0, Ep2Viewmodel.reach(vm.rifle))
	var sight: Vector3 = to_cam * Vector3(0.0, 0.334, 0.58)
	var px: Vector2 = Vector2(sight.x, -sight.y) / -sight.z / _half() * float(VIEW.y) * 0.5
	check("1886: the front sight is on the crosshair", absf(px.x) <= 4.0 and px.y > 0.0 and px.y <= 20.0, "%.1f right, %.1f below, of 540 lines" % [px.x, px.y])
	vm.fire()
	var worst := 0
	for i in 60:
		vm.step(1.0 / 60.0, false, false, 0.0)
		worst = maxi(worst, _cut(gun, cam.global_transform.affine_inverse() * gun.global_transform, cam.near))
	print("  (through one shot and its lever: at most %d triangles cut)" % worst)
	_shotgun(vm, cam)


func _shotgun(vm: Ep2Viewmodel, cam: Camera3D) -> void:
	if not Ep2ArmoryGunView.meshy(Ep2ArmoryState.SHOT):
		check("the Winchester 1887 is in the pack", false)
		return
	vm.set_aim(false)
	var state := Ep2ArmoryState.post_hideout()
	vm.bind_armory(state)
	state.acquire(Ep2ArmoryState.SHOT)
	state.select(Ep2ArmoryState.SHOT)
	for i in 60:
		vm.step(1.0 / 60.0, false, false, 0.0)
	vm.set_aim(true)
	for i in 90:
		vm.step(1.0 / 60.0, false, false, 0.0)
	var gun := vm.rifle.get_node("Gun").find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var to_cam: Transform3D = cam.global_transform.affine_inverse() * gun.global_transform
	check("1887: no part of it is cut by the near plane", _cut(gun, to_cam, cam.near) == 0, "%d triangles cut" % _cut(gun, to_cam, cam.near))
	_paint("1887", gun, to_cam, Rect2i(461, 349, 36, 20), 2, 1.5, Ep2Viewmodel.reach(vm.rifle))
	var sight: Vector3 = to_cam * SIGHT_1887
	var px: Vector2 = Vector2(sight.x, -sight.y) / -sight.z / _half() * float(VIEW.y) * 0.5
	check("1887: the front sight is on the crosshair", absf(px.x) <= 4.0 and px.y > 0.0 and px.y <= 20.0, "%.1f right, %.1f below, of 540 lines" % [px.x, px.y])
	var barrel: Vector3 = to_cam.basis * (BARREL_1887[1] - BARREL_1887[0])
	var aside: float = rad_to_deg(atan2(barrel.x, -barrel.z))
	var up: float = rad_to_deg(atan2(barrel.y, -barrel.z))
	check("1887: its barrel points at the crosshair", absf(aside) < 1.0 and up > -0.5 and up < 4.0, "%.1f degrees aside, %.1f up" % [aside, up])
	var over: Vector3 = to_cam.basis * (SIGHT_1887 - BARREL_1887[1])
	var lean: float = rad_to_deg(atan2(over.x, over.y))
	check("1887: it stands upright, the sight over the barrel", absf(lean) < 6.0, "leans %.1f degrees" % lean)


func _half() -> float:
	return tan(deg_to_rad(Ep2Interlude.FPS_ADS_FOV * 0.5))


## Triangles that cross the near plane inside the picture, up to a 21:9 screen.
func _cut(gun: MeshInstance3D, to_cam: Transform3D, near: float) -> int:
	var f: PackedVector3Array = to_cam * gun.mesh.get_faces()
	var high: float = near * _half()
	var wide: float = high * 21.0 / 9.0
	var cut := 0
	for t in range(0, f.size(), 3):
		var pts := PackedVector2Array()
		for i in 3:
			var a: Vector3 = f[t + i]
			var b: Vector3 = f[t + (i + 1) % 3]
			if (a.z < -near) != (b.z < -near):
				var p: Vector3 = a.lerp(b, (-near - a.z) / (b.z - a.z))
				pts.append(Vector2(p.x, p.y))
		if pts.size() == 2 and maxf(pts[0].y, pts[1].y) > -high and minf(pts[0].y, pts[1].y) < high and maxf(pts[0].x, pts[1].x) > -wide and minf(pts[0].x, pts[1].x) < wide:
			cut += 1
	return cut


## The paint his eye meets on the steel inside `area` of the picture (960 x 540), one sight line every `step` pixels.
func _paint(gun_name: String, gun: MeshInstance3D, to_cam: Transform3D, area: Rect2i, step: int, most: float, reach: float) -> void:
	var mat := gun.mesh.surface_get_material(0) as BaseMaterial3D
	var img: Image = mat.albedo_texture.get_image()
	if img.is_compressed():
		img.decompress()
	var arrays: Array = gun.mesh.surface_get_arrays(0)
	# scaled up: the engine's ray test skips triangles of a few millimetres
	var v: PackedVector3Array = to_cam.scaled(Vector3.ONE * RAY_SCALE) * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var near_tris: Array[int] = []
	for t in range(0, idx.size(), 3):
		var c: Vector3 = (v[idx[t]] + v[idx[t + 1]] + v[idx[t + 2]]) / 3.0
		if c.z < 0.0 and c.z > -0.35 * RAY_SCALE * reach and absf(c.x) < 0.1 * RAY_SCALE * reach:
			near_tris.append(t)
	var rays := 0
	var black := 0
	for y in range(area.position.y, area.end.y, step):
		for x in range(area.position.x, area.end.x, step):
			var d := Vector3((x + 0.5 - 480.0) / 270.0 * _half(), -(y + 0.5 - 270.0) / 270.0 * _half(), -1.0).normalized()
			var best := INF
			var at := Vector2.ZERO
			for t in near_tris:
				var a: Vector3 = v[idx[t]]
				var b: Vector3 = v[idx[t + 1]]
				var c: Vector3 = v[idx[t + 2]]
				var hit = Geometry3D.ray_intersects_triangle(Vector3.ZERO, d, a, b, c)
				if hit != null and (hit as Vector3).length() < best:
					best = (hit as Vector3).length()
					var w: Vector3 = Geometry3D.get_triangle_barycentric_coords(hit, a, b, c)
					at = uv[idx[t]] * w.x + uv[idx[t + 1]] * w.y + uv[idx[t + 2]] * w.z
			if best < INF:
				rays += 1
				var px := Vector2i(at.posmod(1.0) * Vector2(img.get_size()))
				black += 1 if img.get_pixelv(px.clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE)).get_luminance() < BLACK else 0
	var share: float = 100.0 * float(black) / maxf(1.0, float(rays))
	check(gun_name + ": no black patch on the steel in front of his eye", rays > 100 and share <= most, "%.1f%% of %d sight lines meet black paint" % [share, rays])
